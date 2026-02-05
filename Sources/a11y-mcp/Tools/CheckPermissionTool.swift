import ApplicationServices
import Foundation
import MCP

@MainActor
struct CheckPermissionTool {
    static let name = "check_accessibility_permission"
    static let description = "Check if this process has accessibility (AX) permission. If not trusted, the user must grant access in System Settings > Privacy & Security > Accessibility."

    static let inputSchema: Value = [
        "type": "object",
        "properties": [:],
    ]

    static func execute(arguments: [String: Any]?) throws -> String {
        // kAXTrustedCheckOptionPrompt is "AXTrustedCheckOptionPrompt" but accessing
        // the C global directly triggers Swift 6 concurrency warnings.
        let options = ["AXTrustedCheckOptionPrompt": false] as CFDictionary
        let trusted = AXIsProcessTrustedWithOptions(options)

        let result: [String: Any] = [
            "trusted": trusted,
            "message": trusted
                ? "Process is trusted for accessibility access."
                : "Process is NOT trusted. Grant access in System Settings > Privacy & Security > Accessibility.",
        ]

        let data = try JSONSerialization.data(withJSONObject: result, options: [.prettyPrinted, .sortedKeys])
        return String(data: data, encoding: .utf8) ?? "{}"
    }
}
