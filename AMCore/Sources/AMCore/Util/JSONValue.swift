import Foundation

/// A JSON value read without a schema, so the index can be read field by field and a malformed
/// optional field never costs the whole piece. Same behaviour on Apple platforms and Linux.
public enum JSONValue: Sendable, Equatable, Decodable {
    case null
    case bool(Bool)
    case number(Double)
    case string(String)
    case array([JSONValue])
    case object([String: JSONValue])

    public init(from decoder: Decoder) throws {
        let c = try decoder.singleValueContainer()
        if c.decodeNil() { self = .null }
        else if let b = try? c.decode(Bool.self) { self = .bool(b) }
        else if let n = try? c.decode(Double.self) { self = .number(n) }
        else if let s = try? c.decode(String.self) { self = .string(s) }
        else if let a = try? c.decode([JSONValue].self) { self = .array(a) }
        else if let o = try? c.decode([String: JSONValue].self) { self = .object(o) }
        // Valid JSON no Swift type holds (a number past Double's range, such as 1e400) reads as null, so one odd
        // field never makes the whole document unreadable.
        else { self = .null }
    }

    public subscript(key: String) -> JSONValue? {
        if case .object(let o) = self { return o[key] }
        return nil
    }

    public var string: String? { if case .string(let s) = self { return s }; return nil }
    public var double: Double? { if case .number(let n) = self { return n }; return nil }
    public var array: [JSONValue]? { if case .array(let a) = self { return a }; return nil }
    public var object: [String: JSONValue]? { if case .object(let o) = self { return o }; return nil }

    /// A whole number given as a number or as digits in a string.
    public var int: Int? {
        switch self {
        case .number(let n) where n.isFinite && n.rounded() == n && abs(n) < 1e15: return Int(n)
        // The same limit as the number form, so "bytes": "9223372036854775807" is no size either.
        case .string(let s): return Int(s).flatMap { $0.magnitude < 1_000_000_000_000_000 ? $0 : nil }
        default: return nil
        }
    }

    /// Text given as a string or as a whole number ("project": 2 or "2").
    public var text: String? {
        switch self {
        case .string(let s): return s
        case .number: return int.map(String.init)
        default: return nil
        }
    }
}
