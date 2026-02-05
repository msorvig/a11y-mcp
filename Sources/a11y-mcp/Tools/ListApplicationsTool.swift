import AXWrapper
import Foundation
import MCP

@MainActor
struct ListApplicationsTool {
    static let name = "list_applications"
    static let description = "List running applications with their PIDs. Use these PIDs to construct element addresses (e.g. 'pid:1234') for other tools."

    static let inputSchema: Value = [
        "type": "object",
        "properties": [
            "include_background": [
                "type": "boolean",
                "description": "Include background-only processes (default: false)",
            ] as Value,
        ],
    ]

    static func execute(arguments: [String: Any]?) throws -> String {
        let includeBackground = (arguments?["include_background"] as? Bool) ?? false
        let apps = AXApplication.listApplications(includeBackground: includeBackground)

        let result = apps.map { app -> [String: Any] in
            var dict: [String: Any] = [
                "name": app.name,
                "pid": app.pid,
                "activation_policy": app.activationPolicy,
            ]
            if let bundleId = app.bundleIdentifier {
                dict["bundle_id"] = bundleId
            }
            if app.isActive { dict["is_active"] = true }
            if app.isHidden { dict["is_hidden"] = true }
            return dict
        }

        let data = try JSONSerialization.data(withJSONObject: result, options: [.prettyPrinted, .sortedKeys])
        return String(data: data, encoding: .utf8) ?? "[]"
    }
}
