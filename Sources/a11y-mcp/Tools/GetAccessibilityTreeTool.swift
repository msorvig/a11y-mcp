import AXWrapper
import Foundation
import MCP

@MainActor
struct GetAccessibilityTreeTool {
    static let name = "get_accessibility_tree"
    static let description = "Get the accessibility tree starting from an element. Returns a hierarchical snapshot with roles, titles, and element addresses for navigation. Use max_depth to control how deep to traverse (default 3)."

    static let inputSchema: Value = [
        "type": "object",
        "properties": [
            "element_address": [
                "type": "string",
                "description": "Element address (e.g. 'pid:1234' for app root, 'pid:1234/0:AXWindow' for first window)",
            ] as Value,
            "max_depth": [
                "type": "integer",
                "description": "Maximum depth to traverse (default: 3)",
            ] as Value,
        ],
        "required": ["element_address"],
    ]

    static func execute(arguments: [String: Any]?) throws -> String {
        guard let addressStr = arguments?["element_address"] as? String else {
            throw AccessibilityError.invalidAddress("missing element_address parameter")
        }

        let maxDepth = (arguments?["max_depth"] as? Int) ?? 3
        let address = try ElementAddress.parse(addressStr)
        let resolved = try AXElement.resolve(address: address)

        let snapshot = AXTreeWalker.walk(
            element: resolved.element,
            address: resolved.address,
            maxDepth: maxDepth
        )

        return snapshot.toJSONString()
    }
}
