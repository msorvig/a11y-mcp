import ApplicationServices

/// Read, write, and list attributes on an AXUIElement.
@MainActor
public enum AXAttributes {

    /// List all attribute names on an element.
    public static func listAttributes(of element: AXUIElement) throws -> [String] {
        var names: CFArray?
        let err = AXUIElementCopyAttributeNames(element, &names)
        try err.throwIfError(context: "listAttributes")
        return (names as? [String]) ?? []
    }

    /// Get a single attribute value as a raw CFTypeRef.
    public static func rawValue(of element: AXUIElement, attribute: String) throws -> CFTypeRef {
        var value: CFTypeRef?
        let err = AXUIElementCopyAttributeValue(element, attribute as CFString, &value)
        try err.throwIfError(context: attribute)
        guard let v = value else {
            throw AccessibilityError.noValue
        }
        return v
    }

    /// Get a single attribute value converted to AXJSONValue.
    public static func value(of element: AXUIElement, attribute: String, parentPID: pid_t? = nil) throws -> AXJSONValue {
        let raw = try rawValue(of: element, attribute: attribute)
        return convertAXValue(raw, parentPID: parentPID)
    }

    /// Get all attributes and their values as a dictionary.
    public static func allValues(of element: AXUIElement, parentPID: pid_t? = nil) throws -> [String: AXJSONValue] {
        let names = try listAttributes(of: element)
        var result: [String: AXJSONValue] = [:]
        for name in names {
            do {
                result[name] = try value(of: element, attribute: name, parentPID: parentPID)
            } catch {
                // Some attributes may fail to read; skip them
                result[name] = .unknown("error: \(error)")
            }
        }
        return result
    }

    /// Get the role of an element.
    public static func role(of element: AXUIElement) -> String? {
        var value: CFTypeRef?
        let err = AXUIElementCopyAttributeValue(element, kAXRoleAttribute as CFString, &value)
        guard err == .success else { return nil }
        return value as? String
    }

    /// Get the title of an element.
    public static func title(of element: AXUIElement) -> String? {
        var value: CFTypeRef?
        let err = AXUIElementCopyAttributeValue(element, kAXTitleAttribute as CFString, &value)
        guard err == .success else { return nil }
        return value as? String
    }

    /// Get the description of an element.
    public static func axDescription(of element: AXUIElement) -> String? {
        var value: CFTypeRef?
        let err = AXUIElementCopyAttributeValue(element, kAXDescriptionAttribute as CFString, &value)
        guard err == .success else { return nil }
        return value as? String
    }

    /// Get the identifier of an element.
    public static func identifier(of element: AXUIElement) -> String? {
        var value: CFTypeRef?
        let err = AXUIElementCopyAttributeValue(element, kAXIdentifierAttribute as CFString, &value)
        guard err == .success else { return nil }
        return value as? String
    }

    /// Get the value of an element.
    public static func elementValue(of element: AXUIElement) -> String? {
        var value: CFTypeRef?
        let err = AXUIElementCopyAttributeValue(element, kAXValueAttribute as CFString, &value)
        guard err == .success else { return nil }
        if let str = value as? String { return str }
        if let num = value as? NSNumber { return num.stringValue }
        return nil
    }

    /// Get the children of an element.
    public static func children(of element: AXUIElement) -> [AXUIElement] {
        var value: CFTypeRef?
        let err = AXUIElementCopyAttributeValue(element, kAXChildrenAttribute as CFString, &value)
        guard err == .success else { return [] }
        return (value as? [AXUIElement]) ?? []
    }

    /// Get the number of children.
    public static func childCount(of element: AXUIElement) -> Int {
        var count: CFIndex = 0
        let err = AXUIElementGetAttributeValueCount(element, kAXChildrenAttribute as CFString, &count)
        guard err == .success else { return 0 }
        return count
    }

    /// Set an attribute value.
    public static func setValue(of element: AXUIElement, attribute: String, value: CFTypeRef) throws {
        let err = AXUIElementSetAttributeValue(element, attribute as CFString, value)
        try err.throwIfError(context: attribute)
    }

    /// Check if an attribute is settable.
    public static func isSettable(element: AXUIElement, attribute: String) -> Bool {
        var settable: DarwinBoolean = false
        let err = AXUIElementIsAttributeSettable(element, attribute as CFString, &settable)
        guard err == .success else { return false }
        return settable.boolValue
    }
}
