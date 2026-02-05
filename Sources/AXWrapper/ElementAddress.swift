import Foundation

/// A serializable path to an accessibility element.
///
/// Format: `pid:<PID>/<childIndex>:<role>/...`
///
/// Examples:
/// - `pid:1234` — app root
/// - `pid:1234/0:AXWindow` — first child (must have role AXWindow)
/// - `pid:1234/0:AXWindow/3:AXGroup/1:AXButton` — nested element
public struct ElementAddress: Sendable, Hashable, CustomStringConvertible {
    public let pid: pid_t
    public let path: [PathComponent]

    public struct PathComponent: Sendable, Hashable, CustomStringConvertible {
        public let childIndex: Int
        public let role: String

        public var description: String {
            "\(childIndex):\(role)"
        }
    }

    public var description: String {
        var result = "pid:\(pid)"
        for component in path {
            result += "/\(component)"
        }
        return result
    }

    /// Create an address for an app root element.
    public init(pid: pid_t) {
        self.pid = pid
        self.path = []
    }

    /// Create an address with a path.
    public init(pid: pid_t, path: [PathComponent]) {
        self.pid = pid
        self.path = path
    }

    /// Append a child step to this address.
    public func appending(childIndex: Int, role: String) -> ElementAddress {
        ElementAddress(pid: pid, path: path + [PathComponent(childIndex: childIndex, role: role)])
    }

    /// Parse an address string like `pid:1234/0:AXWindow/3:AXGroup`.
    public static func parse(_ string: String) throws -> ElementAddress {
        let parts = string.split(separator: "/", maxSplits: 1)
        guard let first = parts.first else {
            throw AccessibilityError.invalidAddress("empty address")
        }

        let pidStr = String(first)
        guard pidStr.hasPrefix("pid:") else {
            throw AccessibilityError.invalidAddress("must start with 'pid:'")
        }

        let pidValueStr = String(pidStr.dropFirst(4))
        guard let pidValue = pid_t(pidValueStr) else {
            throw AccessibilityError.invalidAddress("invalid PID '\(pidValueStr)'")
        }

        var pathComponents: [PathComponent] = []

        if parts.count > 1 {
            let remainder = String(parts[1])
            let segments = remainder.split(separator: "/")
            for segment in segments {
                let colonParts = segment.split(separator: ":", maxSplits: 1)
                guard colonParts.count == 2,
                      let index = Int(colonParts[0]) else {
                    throw AccessibilityError.invalidAddress("invalid path segment '\(segment)' — expected 'index:role'")
                }
                let role = String(colonParts[1])
                pathComponents.append(PathComponent(childIndex: index, role: role))
            }
        }

        return ElementAddress(pid: pidValue, path: pathComponents)
    }
}
