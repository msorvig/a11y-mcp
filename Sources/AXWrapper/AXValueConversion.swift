import ApplicationServices
import Foundation

/// JSON-compatible value type for accessibility attributes.
public enum AXJSONValue: Sendable {
    case string(String)
    case number(Double)
    case integer(Int)
    case bool(Bool)
    case point(x: Double, y: Double)
    case size(width: Double, height: Double)
    case rect(x: Double, y: Double, width: Double, height: Double)
    case range(location: Int, length: Int)
    case elementRef(ElementAddress)
    case array([AXJSONValue])
    case dictionary([String: AXJSONValue])
    case null
    case unknown(String)

    /// Convert to a JSON-compatible dictionary/value for serialization.
    public func toJSONObject() -> Any {
        switch self {
        case .string(let s):
            return s
        case .number(let n):
            return n
        case .integer(let i):
            return i
        case .bool(let b):
            return b
        case .point(let x, let y):
            return ["x": x, "y": y]
        case .size(let w, let h):
            return ["width": w, "height": h]
        case .rect(let x, let y, let w, let h):
            return ["x": x, "y": y, "width": w, "height": h]
        case .range(let loc, let len):
            return ["location": loc, "length": len]
        case .elementRef(let address):
            return ["element_address": address.description]
        case .array(let arr):
            return arr.map { $0.toJSONObject() }
        case .dictionary(let dict):
            return dict.mapValues { $0.toJSONObject() }
        case .null:
            return NSNull()
        case .unknown(let desc):
            return "<\(desc)>"
        }
    }

    /// Convert to a JSON string.
    public func toJSONString() -> String {
        let obj = toJSONObject()
        if let data = try? JSONSerialization.data(withJSONObject: obj),
           let str = String(data: data, encoding: .utf8) {
            return str
        }
        return String(describing: obj)
    }
}

/// Convert a CFTypeRef from AXUIElementCopyAttributeValue to AXJSONValue.
@MainActor
public func convertAXValue(_ value: CFTypeRef, parentPID: pid_t? = nil) -> AXJSONValue {
    // CFString
    if let str = value as? String {
        return .string(str)
    }

    // CFNumber
    if let num = value as? NSNumber {
        // Check if it's a boolean (NSNumber wraps booleans)
        if CFGetTypeID(value) == CFBooleanGetTypeID() {
            return .bool(num.boolValue)
        }
        // Check if it's an integer
        if CFNumberIsFloatType(num) {
            return .number(num.doubleValue)
        }
        return .integer(num.intValue)
    }

    // AXValue (CGPoint, CGSize, CGRect, CFRange)
    if CFGetTypeID(value) == AXValueGetTypeID() {
        let axValue = value as! AXValue
        return convertAXValueStruct(axValue)
    }

    // AXUIElement
    if CFGetTypeID(value) == AXUIElementGetTypeID() {
        let element = value as! AXUIElement
        var pid: pid_t = 0
        AXUIElementGetPid(element, &pid)
        return .elementRef(ElementAddress(pid: pid))
    }

    // CFArray
    if let array = value as? [AnyObject] {
        return .array(array.map { convertAXValue($0 as CFTypeRef, parentPID: parentPID) })
    }

    // CFDictionary
    if let dict = value as? [String: AnyObject] {
        var result: [String: AXJSONValue] = [:]
        for (key, val) in dict {
            result[key] = convertAXValue(val as CFTypeRef, parentPID: parentPID)
        }
        return .dictionary(result)
    }

    // NSURL
    if let url = value as? URL {
        return .string(url.absoluteString)
    }

    // NSAttributedString
    if let attrStr = value as? NSAttributedString {
        return .string(attrStr.string)
    }

    return .unknown(String(describing: CFGetTypeID(value)))
}

private func convertAXValueStruct(_ axValue: AXValue) -> AXJSONValue {
    let type = AXValueGetType(axValue)
    switch type {
    case .cgPoint:
        var point = CGPoint.zero
        if AXValueGetValue(axValue, .cgPoint, &point) {
            return .point(x: Double(point.x), y: Double(point.y))
        }
    case .cgSize:
        var size = CGSize.zero
        if AXValueGetValue(axValue, .cgSize, &size) {
            return .size(width: Double(size.width), height: Double(size.height))
        }
    case .cgRect:
        var rect = CGRect.zero
        if AXValueGetValue(axValue, .cgRect, &rect) {
            return .rect(x: Double(rect.origin.x), y: Double(rect.origin.y),
                        width: Double(rect.size.width), height: Double(rect.size.height))
        }
    case .cfRange:
        var range = CFRange(location: 0, length: 0)
        if AXValueGetValue(axValue, .cfRange, &range) {
            return .range(location: range.location, length: range.length)
        }
    default:
        break
    }
    return .unknown("AXValue(\(type.rawValue))")
}

/// Convert a Swift value to a CFTypeRef for AXUIElementSetAttributeValue.
public func swiftValueToCFType(_ value: Any) -> CFTypeRef? {
    if let s = value as? String {
        return s as CFTypeRef
    }
    if let n = value as? Int {
        return n as CFTypeRef
    }
    if let n = value as? Double {
        return n as CFTypeRef
    }
    if let b = value as? Bool {
        return b as CFTypeRef
    }
    return nil
}

/// Create an AXValue (CGPoint) from x,y.
public func makeCGPointValue(x: Double, y: Double) -> CFTypeRef {
    var point = CGPoint(x: x, y: y)
    return AXValueCreate(.cgPoint, &point)! as CFTypeRef
}

/// Create an AXValue (CGSize) from width,height.
public func makeCGSizeValue(width: Double, height: Double) -> CFTypeRef {
    var size = CGSize(width: width, height: height)
    return AXValueCreate(.cgSize, &size)! as CFTypeRef
}
