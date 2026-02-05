import Foundation
import MCP

/// Registry of all accessibility tools and dispatch logic.
@MainActor
enum ToolRegistry {

    struct ToolDef: Sendable {
        let name: String
        let description: String
        let inputSchema: Value
        let execute: @MainActor @Sendable ([String: Any]?) throws -> String
    }

    static let tools: [ToolDef] = [
        ToolDef(
            name: CheckPermissionTool.name,
            description: CheckPermissionTool.description,
            inputSchema: CheckPermissionTool.inputSchema,
            execute: CheckPermissionTool.execute
        ),
        ToolDef(
            name: ListApplicationsTool.name,
            description: ListApplicationsTool.description,
            inputSchema: ListApplicationsTool.inputSchema,
            execute: ListApplicationsTool.execute
        ),
        ToolDef(
            name: GetAccessibilityTreeTool.name,
            description: GetAccessibilityTreeTool.description,
            inputSchema: GetAccessibilityTreeTool.inputSchema,
            execute: GetAccessibilityTreeTool.execute
        ),
        ToolDef(
            name: GetElementAttributesTool.name,
            description: GetElementAttributesTool.description,
            inputSchema: GetElementAttributesTool.inputSchema,
            execute: GetElementAttributesTool.execute
        ),
        ToolDef(
            name: FindElementsTool.name,
            description: FindElementsTool.description,
            inputSchema: FindElementsTool.inputSchema,
            execute: FindElementsTool.execute
        ),
        ToolDef(
            name: GetFocusedElementTool.name,
            description: GetFocusedElementTool.description,
            inputSchema: GetFocusedElementTool.inputSchema,
            execute: GetFocusedElementTool.execute
        ),
        ToolDef(
            name: PerformActionTool.name,
            description: PerformActionTool.description,
            inputSchema: PerformActionTool.inputSchema,
            execute: PerformActionTool.execute
        ),
        ToolDef(
            name: SetAttributeValueTool.name,
            description: SetAttributeValueTool.description,
            inputSchema: SetAttributeValueTool.inputSchema,
            execute: SetAttributeValueTool.execute
        ),
    ]

    /// Convert MCP Value arguments to [String: Any] for tool handlers.
    static func valueToAny(_ value: Value) -> Any {
        switch value {
        case .string(let s): return s
        case .int(let i): return i
        case .double(let d): return d
        case .bool(let b): return b
        case .null: return NSNull()
        case .array(let arr): return arr.map { valueToAny($0) }
        case .object(let dict): return dict.mapValues { valueToAny($0) }
        case .data(let d, _): return d as Any
        }
    }

    /// Build MCP Tool objects for ListTools.
    static func mcpTools() -> [Tool] {
        return tools.map { tool in
            Tool(
                name: tool.name,
                description: tool.description,
                inputSchema: tool.inputSchema
            )
        }
    }

    /// Dispatch a tool call.
    static func dispatch(name: String, arguments: [String: Value]?) throws -> String {
        guard let tool = tools.first(where: { $0.name == name }) else {
            throw ToolError.unknownTool(name)
        }

        let args: [String: Any]?
        if let arguments = arguments {
            args = arguments.mapValues { valueToAny($0) }
        } else {
            args = nil
        }

        return try tool.execute(args)
    }
}

enum ToolError: Error, CustomStringConvertible {
    case unknownTool(String)

    var description: String {
        switch self {
        case .unknownTool(let name):
            return "Unknown tool: '\(name)'"
        }
    }
}
