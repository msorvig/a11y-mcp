# a11y-mcp

A macOS Accessibility MCP server that exposes the AXUIElement API over the Model Context Protocol. This lets LLMs inspect and interact with any running application's UI through the native accessibility tree.

Also works with iOS Simulator — the Simulator bridges iOS accessibility elements into its macOS AX tree, so you can inspect and interact with iOS apps.

## Requirements

- macOS 13+
- Swift 6 toolchain
- Accessibility permission granted in System Settings > Privacy & Security > Accessibility

## Build

```
swift build
```

The binary is at `.build/debug/a11y-mcp`.

## Usage with Claude Code

```
claude mcp add a11y /path/to/a11y-mcp/.build/debug/a11y-mcp
```

## Tools

### Inspection

| Tool | Purpose |
|------|---------|
| `check_accessibility_permission` | Check if the process has AX trust |
| `list_applications` | List running apps with PIDs |
| `get_accessibility_tree` | Dump the element tree from a given root |
| `get_element_attributes` | Get all attributes of a single element |
| `find_elements` | Search by role, title, label, or identifier |
| `get_focused_element` | Get the system-wide focused element |

### Actions

| Tool | Purpose |
|------|---------|
| `perform_action` | Press buttons, raise windows, increment sliders |
| `set_attribute_value` | Set text field values, focus, position, size |

## Element Addressing

AXUIElement references can't be serialized across tool calls. Instead, elements are addressed by role-annotated paths:

```
pid:1234                                — app root
pid:1234/0:AXWindow                     — first child (must be AXWindow)
pid:1234/0:AXWindow/3:AXGroup/1:AXButton — nested element
```

The child index navigates; the role validates. If the role doesn't match (because the UI changed), the server returns an error describing the mismatch, prompting a re-query.

## Typical Workflow

1. `check_accessibility_permission` — confirm AX trust
2. `list_applications` — find the target app's PID
3. `get_accessibility_tree` with `pid:<PID>` — see the UI structure
4. `find_elements` — locate a specific button, text field, etc.
5. `perform_action` / `set_attribute_value` — interact with the element

## Project Structure

```
Sources/
  AXWrapper/          # Library: AXUIElement wrappers, no MCP dependency
  a11y-mcp/           # Executable: MCP server, tool handlers
    Tools/            # One file per tool
```
