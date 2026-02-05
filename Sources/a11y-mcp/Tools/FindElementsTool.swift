import AXWrapper
import Foundation
import MCP

@MainActor
struct FindElementsTool {
    static let name = "find_elements"
    static let description = "Search the accessibility tree for elements matching criteria. Returns matching elements with their addresses for further inspection or action."

    static let inputSchema: Value = [
        "type": "object",
        "properties": [
            "element_address": [
                "type": "string",
                "description": "Root element to search from (e.g. 'pid:1234' or 'pid:1234/0:AXWindow')",
            ] as Value,
            "criteria": [
                "type": "object",
                "description": "Search criteria — all specified fields must match",
                "properties": [
                    "role": [
                        "type": "string",
                        "description": "Exact role match (e.g. 'AXButton', 'AXTextField')",
                    ] as Value,
                    "title": [
                        "type": "string",
                        "description": "Exact title match",
                    ] as Value,
                    "title_contains": [
                        "type": "string",
                        "description": "Case-insensitive substring match on title",
                    ] as Value,
                    "label": [
                        "type": "string",
                        "description": "Exact AXDescription match",
                    ] as Value,
                    "label_contains": [
                        "type": "string",
                        "description": "Case-insensitive substring match on AXDescription",
                    ] as Value,
                    "identifier": [
                        "type": "string",
                        "description": "Exact AXIdentifier match",
                    ] as Value,
                    "value": [
                        "type": "string",
                        "description": "Exact value match",
                    ] as Value,
                    "value_contains": [
                        "type": "string",
                        "description": "Case-insensitive substring match on value",
                    ] as Value,
                ],
            ] as Value,
            "max_results": [
                "type": "integer",
                "description": "Maximum number of results (default: 20)",
            ] as Value,
        ],
        "required": ["element_address", "criteria"],
    ]

    static func execute(arguments: [String: Any]?) throws -> String {
        guard let addressStr = arguments?["element_address"] as? String else {
            throw AccessibilityError.invalidAddress("missing element_address parameter")
        }
        guard let criteriaDict = arguments?["criteria"] as? [String: Any] else {
            throw AccessibilityError.invalidAddress("missing criteria parameter")
        }

        let maxResults = (arguments?["max_results"] as? Int) ?? 20
        let address = try ElementAddress.parse(addressStr)
        let resolved = try AXElement.resolve(address: address)

        let criteria = ElementSearchCriteria(
            role: criteriaDict["role"] as? String,
            title: criteriaDict["title"] as? String,
            titleContains: criteriaDict["title_contains"] as? String,
            label: criteriaDict["label"] as? String,
            labelContains: criteriaDict["label_contains"] as? String,
            identifier: criteriaDict["identifier"] as? String,
            value: criteriaDict["value"] as? String,
            valueContains: criteriaDict["value_contains"] as? String
        )

        let results = ElementQuery.search(
            element: resolved.element,
            address: resolved.address,
            criteria: criteria,
            maxResults: maxResults
        )

        let jsonResults = results.map { result -> [String: Any] in
            var dict: [String: Any] = [
                "element_address": result.address.description,
                "role": result.role,
            ]
            if let title = result.title { dict["title"] = title }
            if let desc = result.description { dict["description"] = desc }
            if let id = result.identifier { dict["identifier"] = id }
            if let val = result.value { dict["value"] = val }
            return dict
        }

        let response: [String: Any] = [
            "count": results.count,
            "results": jsonResults,
        ]

        let data = try JSONSerialization.data(withJSONObject: response, options: [.prettyPrinted, .sortedKeys])
        return String(data: data, encoding: .utf8) ?? "{}"
    }
}
