import ApplicationServices

/// Wrapper around AXUIElement providing address-based resolution.
public final class AXElement: @unchecked Sendable {
    public let element: AXUIElement
    public let address: ElementAddress

    public init(element: AXUIElement, address: ElementAddress) {
        self.element = element
        self.address = address
    }

    /// Create an AXElement for an application's root element.
    @MainActor
    public static func application(pid: pid_t) -> AXElement {
        let element = AXUIElementCreateApplication(pid)
        return AXElement(element: element, address: ElementAddress(pid: pid))
    }

    /// Create the system-wide AXUIElement.
    @MainActor
    public static func systemWide() -> AXUIElement {
        return AXUIElementCreateSystemWide()
    }

    /// Resolve an ElementAddress to a live AXElement by walking the tree.
    @MainActor
    public static func resolve(address: ElementAddress) throws -> AXElement {
        let root = AXUIElementCreateApplication(address.pid)
        var current = root
        var currentAddress = ElementAddress(pid: address.pid)

        for component in address.path {
            // Get children of current element
            var childrenRef: CFTypeRef?
            let childErr = AXUIElementCopyAttributeValue(current, kAXChildrenAttribute as CFString, &childrenRef)
            try childErr.throwIfError(context: kAXChildrenAttribute)

            guard let children = childrenRef as? [AXUIElement] else {
                throw AccessibilityError.childIndexOutOfBounds(index: component.childIndex, childCount: 0)
            }

            guard component.childIndex >= 0 && component.childIndex < children.count else {
                throw AccessibilityError.childIndexOutOfBounds(index: component.childIndex, childCount: children.count)
            }

            let child = children[component.childIndex]

            // Validate role
            var roleRef: CFTypeRef?
            let roleErr = AXUIElementCopyAttributeValue(child, kAXRoleAttribute as CFString, &roleRef)
            try roleErr.throwIfError(context: kAXRoleAttribute)

            let actualRole = roleRef as? String ?? "unknown"
            if actualRole != component.role {
                throw AccessibilityError.elementMismatch(
                    index: component.childIndex,
                    expected: component.role,
                    actual: actualRole
                )
            }

            currentAddress = currentAddress.appending(childIndex: component.childIndex, role: component.role)
            current = child
        }

        return AXElement(element: current, address: currentAddress)
    }
}
