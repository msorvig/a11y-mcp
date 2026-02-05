import ApplicationServices

/// List and perform actions on an AXUIElement.
@MainActor
public enum AXActions {

    /// List all action names supported by an element.
    public static func listActions(of element: AXUIElement) throws -> [String] {
        var names: CFArray?
        let err = AXUIElementCopyActionNames(element, &names)
        try err.throwIfError(context: "listActions")
        return (names as? [String]) ?? []
    }

    /// Get the description of an action.
    public static func actionDescription(of element: AXUIElement, action: String) -> String? {
        var desc: CFString?
        let err = AXUIElementCopyActionDescription(element, action as CFString, &desc)
        guard err == .success else { return nil }
        return desc as String?
    }

    /// Perform an action on an element.
    public static func perform(action: String, on element: AXUIElement) throws {
        let err = AXUIElementPerformAction(element, action as CFString)
        try err.throwIfError(context: action)
    }
}
