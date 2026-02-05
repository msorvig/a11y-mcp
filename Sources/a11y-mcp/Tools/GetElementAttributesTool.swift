import AXWrapper
import Foundation
import MCP

@MainActor
struct GetElementAttributesTool {
    static let name = "get_element_attributes"
    static let description = "Get all accessibility attributes of a specific element. Returns attribute names and their values, including which ones are settable."

    static let inputSchema: Value = [
        "type": "object",
        "properties": [
            "element_address": [
                "type": "string",
                "description": "Element address (e.g. 'pid:1234/0:AXWindow')",
            ] as Value,
        ],
        "required": ["element_address"],
    ]

    static func execute(arguments: [String: Any]?) throws -> String {
        guard let addressStr = arguments?["element_address"] as? String else {
            throw AccessibilityError.invalidAddress("missing element_address parameter")
        }

        let address = try ElementAddress.parse(addressStr)
        let resolved = try AXElement.resolve(address: address)

        let values = try AXAttributes.allValues(of: resolved.element, parentPID: address.pid)
        let names = try AXAttributes.listAttributes(of: resolved.element)

        var result: [String: Any] = [
            "element_address": resolved.address.description,
        ]

        var attributes: [String: Any] = [:]
        for name in names {
            var attrDict: [String: Any] = [:]
            if let val = values[name] {
                attrDict["value"] = val.toJSONObject()
            }
            attrDict["settable"] = AXAttributes.isSettable(element: resolved.element, attribute: name)
            attributes[name] = attrDict
        }
        result["attributes"] = attributes

        let data = try JSONSerialization.data(withJSONObject: result, options: [.prettyPrinted, .sortedKeys])
        return String(data: data, encoding: .utf8) ?? "{}"
    }
}
