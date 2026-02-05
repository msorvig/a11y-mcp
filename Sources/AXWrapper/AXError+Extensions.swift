import ApplicationServices

/// Errors from accessibility operations.
public enum AccessibilityError: Error, CustomStringConvertible, Sendable {
    case notTrusted
    case invalidElement
    case attributeUnsupported(String)
    case actionUnsupported(String)
    case apiDisabled
    case noValue
    case parameterizedAttributeUnsupported
    case notificationUnsupported
    case notificationAlreadyRegistered
    case cannotComplete
    case notImplemented
    case invalidAddress(String)
    case elementMismatch(index: Int, expected: String, actual: String)
    case childIndexOutOfBounds(index: Int, childCount: Int)
    case unknown(AXError)

    public var description: String {
        switch self {
        case .notTrusted:
            return "Process is not trusted for accessibility access"
        case .invalidElement:
            return "AXUIElement is invalid (app may have quit or element destroyed)"
        case .attributeUnsupported(let attr):
            return "Attribute '\(attr)' is not supported by this element"
        case .actionUnsupported(let action):
            return "Action '\(action)' is not supported by this element"
        case .apiDisabled:
            return "Accessibility API is disabled"
        case .noValue:
            return "Attribute has no value"
        case .parameterizedAttributeUnsupported:
            return "Parameterized attribute is not supported"
        case .notificationUnsupported:
            return "Notification is not supported"
        case .notificationAlreadyRegistered:
            return "Notification is already registered"
        case .cannotComplete:
            return "Cannot complete request (app may be unresponsive)"
        case .notImplemented:
            return "Not implemented"
        case .invalidAddress(let msg):
            return "Invalid element address: \(msg)"
        case .elementMismatch(let index, let expected, let actual):
            return "Element at index \(index) has role '\(actual)', expected '\(expected)' — UI may have changed"
        case .childIndexOutOfBounds(let index, let childCount):
            return "Child index \(index) out of bounds (element has \(childCount) children)"
        case .unknown(let axError):
            return "AXError code \(axError.rawValue)"
        }
    }
}

extension AXError {
    /// Convert an AXError to an AccessibilityError, treating .success as nil.
    public func toAccessibilityError(context: String? = nil) -> AccessibilityError? {
        switch self {
        case .success:
            return nil
        case .apiDisabled:
            return .apiDisabled
        case .invalidUIElement:
            return .invalidElement
        case .attributeUnsupported:
            return .attributeUnsupported(context ?? "unknown")
        case .actionUnsupported:
            return .actionUnsupported(context ?? "unknown")
        case .noValue:
            return .noValue
        case .parameterizedAttributeUnsupported:
            return .parameterizedAttributeUnsupported
        case .notificationUnsupported:
            return .notificationUnsupported
        case .notificationAlreadyRegistered:
            return .notificationAlreadyRegistered
        case .cannotComplete:
            return .cannotComplete
        case .notImplemented:
            return .notImplemented
        case .failure:
            return .unknown(self)
        case .illegalArgument:
            return .unknown(self)
        case .notEnoughPrecision:
            return .unknown(self)
        @unknown default:
            return .unknown(self)
        }
    }

    /// Throw if this AXError is not .success.
    public func throwIfError(context: String? = nil) throws {
        if let error = toAccessibilityError(context: context) {
            throw error
        }
    }
}
