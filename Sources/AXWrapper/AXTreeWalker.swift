import ApplicationServices
import Foundation

/// A snapshot of an accessibility element for serialization.
public struct ElementSnapshot: Sendable {
    public let address: ElementAddress
    public let role: String
    public let title: String?
    public let description: String?
    public let value: String?
    public let identifier: String?
    public let childCount: Int
    public let actions: [String]
    public let children: [ElementSnapshot]?

    /// Convert to a JSON-compatible dictionary.
    public func toJSON() -> [String: Any] {
        var dict: [String: Any] = [
            "element_address": address.description,
            "role": role,
        ]
        if let title = title { dict["title"] = title }
        if let description = description { dict["description"] = description }
        if let value = value { dict["value"] = value }
        if let identifier = identifier { dict["identifier"] = identifier }
        dict["child_count"] = childCount
        if !actions.isEmpty { dict["actions"] = actions }
        if let children = children, !children.isEmpty {
            dict["children"] = children.map { $0.toJSON() }
        }
        return dict
    }

    /// Serialize to a JSON string.
    public func toJSONString(prettyPrint: Bool = true) -> String {
        let obj = toJSON()
        let options: JSONSerialization.WritingOptions = prettyPrint
            ? [.prettyPrinted, .sortedKeys]
            : [.sortedKeys]
        guard let data = try? JSONSerialization.data(withJSONObject: obj, options: options),
              let str = String(data: data, encoding: .utf8) else {
            return "{}"
        }
        return str
    }
}

/// Walk the accessibility tree and produce snapshots.
@MainActor
public enum AXTreeWalker {

    /// Walk the tree from an element, up to maxDepth levels deep.
    public static func walk(
        element: AXUIElement,
        address: ElementAddress,
        maxDepth: Int = 3,
        currentDepth: Int = 0
    ) -> ElementSnapshot {
        let role = AXAttributes.role(of: element) ?? "unknown"
        let title = AXAttributes.title(of: element)
        let desc = AXAttributes.axDescription(of: element)
        let value = AXAttributes.elementValue(of: element)
        let identifier = AXAttributes.identifier(of: element)
        let childCount = AXAttributes.childCount(of: element)
        let actions = (try? AXActions.listActions(of: element)) ?? []

        var childSnapshots: [ElementSnapshot]? = nil

        if currentDepth < maxDepth && childCount > 0 {
            let children = AXAttributes.children(of: element)
            childSnapshots = children.enumerated().map { (index, child) in
                let childRole = AXAttributes.role(of: child) ?? "unknown"
                let childAddress = address.appending(childIndex: index, role: childRole)
                return walk(
                    element: child,
                    address: childAddress,
                    maxDepth: maxDepth,
                    currentDepth: currentDepth + 1
                )
            }
        }

        return ElementSnapshot(
            address: address,
            role: role,
            title: title,
            description: desc,
            value: value,
            identifier: identifier,
            childCount: childCount,
            actions: actions,
            children: childSnapshots
        )
    }
}
