import AXWrapper
import Foundation
import MCP

@MainActor
struct PerformActionTool {
    static let name = "perform_action"
    static let description = "Perform an accessibility action on an element. Common actions: AXPress (click buttons), AXRaise (bring window to front), AXShowMenu (show context menu), AXIncrement/AXDecrement (adjust sliders), AXConfirm, AXCancel, AXPick."

    static let inputSchema: Value = [
        "type": "object",
        "properties": [
            "element_address": [
                "type": "string",
                "description": "Element address (e.g. 'pid:1234/0:AXWindow/3:AXGroup/1:AXButton')",
            ] as Value,
            "action": [
                "type": "string",
                "description": "Action name (e.g. 'AXPress', 'AXRaise', 'AXShowMenu', 'AXIncrement')",
            ] as Value,
        ],
        "required": ["element_address", "action"],
    ]

    static func execute(arguments: [String: Any]?) throws -> String {
        guard let addressStr = arguments?["element_address"] as? String else {
            throw AccessibilityError.invalidAddress("missing element_address parameter")
        }
        guard let action = arguments?["action"] as? String else {
            throw AccessibilityError.actionUnsupported("missing action parameter")
        }

        let address = try ElementAddress.parse(addressStr)
        let resolved = try AXElement.resolve(address: address)

        try AXActions.perform(action: action, on: resolved.element)

        let result: [String: Any] = [
            "success": true,
            "action": action,
            "element_address": resolved.address.description,
        ]

        let data = try JSONSerialization.data(withJSONObject: result, options: [.prettyPrinted, .sortedKeys])
        return String(data: data, encoding: .utf8) ?? "{}"
    }
}
