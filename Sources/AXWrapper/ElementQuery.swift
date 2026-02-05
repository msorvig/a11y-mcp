import ApplicationServices

/// Criteria for searching the accessibility tree.
public struct ElementSearchCriteria: Sendable {
    public var role: String?
    public var title: String?
    public var titleContains: String?
    public var label: String?       // AXDescription
    public var labelContains: String?
    public var identifier: String?
    public var value: String?
    public var valueContains: String?

    public init(
        role: String? = nil,
        title: String? = nil,
        titleContains: String? = nil,
        label: String? = nil,
        labelContains: String? = nil,
        identifier: String? = nil,
        value: String? = nil,
        valueContains: String? = nil
    ) {
        self.role = role
        self.title = title
        self.titleContains = titleContains
        self.label = label
        self.labelContains = labelContains
        self.identifier = identifier
        self.value = value
        self.valueContains = valueContains
    }

    /// Check if an element matches these criteria.
    @MainActor
    func matches(element: AXUIElement) -> Bool {
        if let role = role {
            guard AXAttributes.role(of: element) == role else { return false }
        }
        if let title = title {
            guard AXAttributes.title(of: element) == title else { return false }
        }
        if let titleContains = titleContains {
            guard let t = AXAttributes.title(of: element),
                  t.localizedCaseInsensitiveContains(titleContains) else { return false }
        }
        if let label = label {
            guard AXAttributes.axDescription(of: element) == label else { return false }
        }
        if let labelContains = labelContains {
            guard let d = AXAttributes.axDescription(of: element),
                  d.localizedCaseInsensitiveContains(labelContains) else { return false }
        }
        if let identifier = identifier {
            guard AXAttributes.identifier(of: element) == identifier else { return false }
        }
        if let value = value {
            guard AXAttributes.elementValue(of: element) == value else { return false }
        }
        if let valueContains = valueContains {
            guard let v = AXAttributes.elementValue(of: element),
                  v.localizedCaseInsensitiveContains(valueContains) else { return false }
        }
        return true
    }
}

/// A search result from ElementQuery.
public struct SearchResult: Sendable {
    public let address: ElementAddress
    public let role: String
    public let title: String?
    public let description: String?
    public let identifier: String?
    public let value: String?
}

/// Search the accessibility tree for elements matching criteria.
@MainActor
public enum ElementQuery {

    /// Search the subtree rooted at the given element.
    public static func search(
        element: AXUIElement,
        address: ElementAddress,
        criteria: ElementSearchCriteria,
        maxResults: Int = 20,
        maxDepth: Int = 10
    ) -> [SearchResult] {
        var results: [SearchResult] = []
        searchRecursive(
            element: element,
            address: address,
            criteria: criteria,
            maxResults: maxResults,
            maxDepth: maxDepth,
            currentDepth: 0,
            results: &results
        )
        return results
    }

    private static func searchRecursive(
        element: AXUIElement,
        address: ElementAddress,
        criteria: ElementSearchCriteria,
        maxResults: Int,
        maxDepth: Int,
        currentDepth: Int,
        results: inout [SearchResult]
    ) {
        guard results.count < maxResults else { return }
        guard currentDepth <= maxDepth else { return }

        if criteria.matches(element: element) {
            let role = AXAttributes.role(of: element) ?? "unknown"
            let title = AXAttributes.title(of: element)
            let desc = AXAttributes.axDescription(of: element)
            let identifier = AXAttributes.identifier(of: element)
            let value = AXAttributes.elementValue(of: element)
            results.append(SearchResult(
                address: address,
                role: role,
                title: title,
                description: desc,
                identifier: identifier,
                value: value
            ))
        }

        guard results.count < maxResults else { return }

        let children = AXAttributes.children(of: element)
        for (index, child) in children.enumerated() {
            guard results.count < maxResults else { return }
            let childRole = AXAttributes.role(of: child) ?? "unknown"
            let childAddress = address.appending(childIndex: index, role: childRole)
            searchRecursive(
                element: child,
                address: childAddress,
                criteria: criteria,
                maxResults: maxResults,
                maxDepth: maxDepth,
                currentDepth: currentDepth + 1,
                results: &results
            )
        }
    }
}
