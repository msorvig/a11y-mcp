import AXWrapper
import Foundation
import MCP

@MainActor
struct SetAttributeValueTool {
    static let name = "set_attribute_value"
    static let description = "Set an accessibility attribute value on an element. Common settable attributes: AXValue (text field content), AXFocused (focus an element), AXSelected, AXMinimized, AXPosition, AXSize."

    static let inputSchema: Value = [
        "type": "object",
        "properties": [
            "element_address": [
                "type": "string",
                "description": "Element address (e.g. 'pid:1234/0:AXWindow/2:AXTextField')",
            ] as Value,
            "attribute": [
                "type": "string",
                "description": "Attribute name (e.g. 'AXValue', 'AXFocused', 'AXSelected')",
            ] as Value,
            "value": [
                "description": "New value — string, number, boolean, or object with x/y for position or width/height for size",
            ] as Value,
        ],
        "required": ["element_address", "attribute", "value"],
    ]

    static func execute(arguments: [String: Any]?) throws -> String {
        guard let addressStr = arguments?["element_address"] as? String else {
            throw AccessibilityError.invalidAddress("missing element_address parameter")
        }
        guard let attribute = arguments?["attribute"] as? String else {
            throw AccessibilityError.attributeUnsupported("missing attribute parameter")
        }
        guard let value = arguments?["value"] else {
            throw AccessibilityError.noValue
        }

        let address = try ElementAddress.parse(addressStr)
        let resolved = try AXElement.resolve(address: address)

        let cfValue: CFTypeRef
        if let dict = value as? [String: Any] {
            if let x = dict["x"] as? Double, let y = dict["y"] as? Double {
                cfValue = makeCGPointValue(x: x, y: y)
            } else if let w = dict["width"] as? Double, let h = dict["height"] as? Double {
                cfValue = makeCGSizeValue(width: w, height: h)
            } else {
                throw AccessibilityError.invalidAddress("unsupported value object — expected {x,y} or {width,height}")
            }
        } else if let converted = swiftValueToCFType(value) {
            cfValue = converted
        } else {
            throw AccessibilityError.invalidAddress("cannot convert value to accessibility type")
        }

        try AXAttributes.setValue(of: resolved.element, attribute: attribute, value: cfValue)

        let result: [String: Any] = [
            "success": true,
            "attribute": attribute,
            "element_address": resolved.address.description,
        ]

        let data = try JSONSerialization.data(withJSONObject: result, options: [.prettyPrinted, .sortedKeys])
        return String(data: data, encoding: .utf8) ?? "{}"
    }
}
