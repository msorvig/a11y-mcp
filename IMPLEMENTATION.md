# a11y-mcp Implementation Notes

## Architecture

Two SPM targets with a clean dependency boundary:

- **AXWrapper** (library) — wraps the macOS AXUIElement C API in Swift. Has no MCP dependency. Links `ApplicationServices` framework.
- **a11y-mcp** (executable) — MCP server that depends on AXWrapper and `modelcontextprotocol/swift-sdk`. Registers 8 tools and communicates over stdio JSON-RPC.

## Key Design Decisions

### Element Addressing

AXUIElement references are opaque CoreFoundation objects that can't be serialized. Since each MCP tool call is stateless, we need a way to refer to elements across calls.

Solution: role-annotated paths. Format: `pid:<PID>/<childIndex>:<role>/...`

```
pid:1234                                   — app root
pid:1234/0:AXWindow                        — first child, validated as AXWindow
pid:1234/0:AXWindow/3:AXGroup/1:AXButton   — nested element
```

The child index is used to navigate; the role is used to validate. If the element at index 3 has role `AXStaticText` but the address says `AXButton`, the server returns a descriptive error ("element at index 3 has role AXStaticText, expected AXButton — UI may have changed"). This prompts the caller to re-query the tree.

Resolution happens in `AXElement.resolve()` which walks the path from the app root, checking children and roles at each step.

### Concurrency Model

AXUIElement is not thread-safe — all calls must happen on the same thread. The implementation uses `@MainActor` for all AX operations:

- `AXAttributes`, `AXActions`, `AXTreeWalker`, `AXApplication`, `ElementQuery` are all `@MainActor`
- `ToolRegistry` is `@MainActor` so all tool dispatch happens on the main actor
- The MCP `CallTool` handler uses `MainActor.run {}` to hop from the server actor to main
- Data types that cross actor boundaries (`ElementAddress`, `ElementSnapshot`, `AppInfo`, `SearchResult`) are `Sendable`

### Swift 6 Strict Concurrency

Swift 6 treats `[String: Any]` as non-Sendable, which makes static properties of that type an error. Tool input schemas are defined directly as MCP `Value` literals (which is `Sendable`) rather than `[String: Any]` dictionaries.

The C global `kAXTrustedCheckOptionPrompt` also triggers strict concurrency errors when accessed from a `@MainActor` context. We use the string literal `"AXTrustedCheckOptionPrompt"` directly instead.

### CFType Conversion

`AXValueConversion.swift` handles bidirectional conversion between AXUIElement attribute values (CFTypeRef) and JSON-serializable Swift types:

| AX CFType | JSON |
|-----------|------|
| CFString | string |
| CFNumber (integer) | integer |
| CFNumber (float) | number |
| CFBoolean | boolean |
| AXValue(CGPoint) | `{"x": N, "y": N}` |
| AXValue(CGSize) | `{"width": N, "height": N}` |
| AXValue(CGRect) | `{"x": N, "y": N, "width": N, "height": N}` |
| AXValue(CFRange) | `{"location": N, "length": N}` |
| AXUIElement (child ref) | `{"element_address": "pid:..."}` |
| NSURL | string (absolute URL) |
| NSAttributedString | string (plain text) |

For setting values, `swiftValueToCFType()` handles strings, numbers, and booleans. Point and size values are constructed via `AXValueCreate`.

### Tool Dispatch

`ToolRegistry` keeps a flat array of tool definitions. Each tool is a struct with static properties (`name`, `description`, `inputSchema`) and a static `execute` function. The registry converts MCP `Value` arguments to `[String: Any]` before passing to tool handlers, and tools return JSON strings.

This keeps individual tool files simple — each is self-contained with its schema and handler logic, no protocol conformance required.

## File Reference

### AXWrapper

| File | Purpose |
|------|---------|
| `AXError+Extensions.swift` | `AccessibilityError` enum, `AXError` → Swift error mapping |
| `ElementAddress.swift` | Path parsing/serialization for `pid:PID/index:role` format |
| `AXElement.swift` | AXUIElement wrapper, `resolve(address:)` tree walker |
| `AXValueConversion.swift` | CFTypeRef ↔ JSON-friendly Swift types |
| `AXAttributes.swift` | Read/write/list attributes on elements |
| `AXActions.swift` | List/perform actions on elements |
| `AXApplication.swift` | App enumeration via NSWorkspace |
| `AXTreeWalker.swift` | Recursive tree traversal, `ElementSnapshot` output |
| `ElementQuery.swift` | Attribute-based search with `ElementSearchCriteria` |

### a11y-mcp

| File | Purpose |
|------|---------|
| `Main.swift` | Server creation, StdioTransport, handler registration |
| `ToolRegistry.swift` | Tool array, Value↔Any conversion, dispatch |
| `Tools/CheckPermissionTool.swift` | AXIsProcessTrustedWithOptions |
| `Tools/ListApplicationsTool.swift` | NSWorkspace app listing |
| `Tools/GetAccessibilityTreeTool.swift` | Tree dump with max_depth |
| `Tools/GetElementAttributesTool.swift` | All attributes + settable flags |
| `Tools/FindElementsTool.swift` | Multi-criteria element search |
| `Tools/GetFocusedElementTool.swift` | System-wide focused element |
| `Tools/PerformActionTool.swift` | AXPress, AXRaise, etc. |
| `Tools/SetAttributeValueTool.swift` | Set AXValue, AXFocused, AXPosition, etc. |

## MCP Tools

| Tool | Params | Returns |
|------|--------|---------|
| `check_accessibility_permission` | none | `{trusted, message}` |
| `list_applications` | `include_background?` | `[{name, pid, bundle_id, ...}]` |
| `get_accessibility_tree` | `element_address`, `max_depth?` | tree snapshot |
| `get_element_attributes` | `element_address` | `{attributes: {name: {value, settable}}}` |
| `find_elements` | `element_address`, `criteria`, `max_results?` | `{count, results}` |
| `get_focused_element` | none | `{focused_application_pid, focused_element}` |
| `perform_action` | `element_address`, `action` | `{success}` |
| `set_attribute_value` | `element_address`, `attribute`, `value` | `{success}` |
