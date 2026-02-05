import ApplicationServices
import AXWrapper
import Foundation
import MCP

@MainActor
struct GetFocusedElementTool {
    static let name = "get_focused_element"
    static let description = "Get the currently focused accessibility element system-wide. Returns the element's address, role, title, and other basic attributes."

    static let inputSchema: Value = [
        "type": "object",
        "properties": [:],
    ]

    static func execute(arguments: [String: Any]?) throws -> String {
        let systemWide = AXElement.systemWide()

        var focusedAppRef: CFTypeRef?
        let appErr = AXUIElementCopyAttributeValue(systemWide, kAXFocusedApplicationAttribute as CFString, &focusedAppRef)
        try appErr.throwIfError(context: kAXFocusedApplicationAttribute)

        guard let focusedApp = focusedAppRef, CFGetTypeID(focusedApp) == AXUIElementGetTypeID() else {
            return "{\"error\": \"No focused application\"}"
        }

        let appElement = focusedApp as! AXUIElement
        var pid: pid_t = 0
        AXUIElementGetPid(appElement, &pid)

        var focusedRef: CFTypeRef?
        let focErr = AXUIElementCopyAttributeValue(appElement, kAXFocusedUIElementAttribute as CFString, &focusedRef)

        var result: [String: Any] = [
            "focused_application_pid": pid,
        ]

        if let appName = AXAttributes.title(of: appElement) {
            result["focused_application_name"] = appName
        }

        if focErr == .success, let focused = focusedRef, CFGetTypeID(focused) == AXUIElementGetTypeID() {
            let focusedElement = focused as! AXUIElement
            let role = AXAttributes.role(of: focusedElement) ?? "unknown"
            let title = AXAttributes.title(of: focusedElement)
            let desc = AXAttributes.axDescription(of: focusedElement)
            let value = AXAttributes.elementValue(of: focusedElement)
            let identifier = AXAttributes.identifier(of: focusedElement)

            var elemDict: [String: Any] = [
                "role": role,
                "app_pid": pid,
            ]
            if let title = title { elemDict["title"] = title }
            if let desc = desc { elemDict["description"] = desc }
            if let value = value { elemDict["value"] = value }
            if let identifier = identifier { elemDict["identifier"] = identifier }
            result["focused_element"] = elemDict

            result["hint"] = "Use find_elements with the role and title/identifier to get the full element_address for this element."
        } else {
            result["focused_element"] = NSNull()
            result["message"] = "No focused UI element in the application"
        }

        let data = try JSONSerialization.data(withJSONObject: result, options: [.prettyPrinted, .sortedKeys])
        return String(data: data, encoding: .utf8) ?? "{}"
    }
}
