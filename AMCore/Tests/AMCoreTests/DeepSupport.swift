import Foundation
import XCTest
@testable import AMCore

/// Helpers for the Deep*Tests files: a seeded generator (never unseeded randomness), a small JSON writer that keeps
/// key order and duplicate keys, and a field-by-field diff for failure lines.

/// SplitMix64: the same numbers on every platform and every run.
struct DeepRNG: RandomNumberGenerator {
    var state: UInt64
    init(_ seed: UInt64) { state = seed }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }

    /// A whole number in the range (small ranges only).
    mutating func int(_ r: ClosedRange<Int>) -> Int {
        r.lowerBound + Int(next() % UInt64(r.upperBound - r.lowerBound + 1))
    }

    mutating func chance(_ p: Double) -> Bool { Double(next() >> 11) / 9_007_199_254_740_992.0 < p }

    mutating func pick<T>(_ a: [T]) -> T { a[int(0...(a.count - 1))] }

    /// A string of `count` pieces drawn from `parts`.
    mutating func string(_ parts: [String], _ count: ClosedRange<Int>) -> String {
        var s = ""
        for _ in 0..<int(count) { s += pick(parts) }
        return s
    }

    mutating func hex(_ n: Int, upper: Bool = false) -> String {
        let digits = Array(upper ? "0123456789ABCDEF" : "0123456789abcdef")
        return String((0..<n).map { _ in digits[int(0...15)] })
    }
}

/// Text pieces for titles, notes and queries: plain letters and every kind of awkward Unicode.
let deepTextParts: [String] = [
    "a", "b", "Z", "q", "0", "7", " ", "  ", "-", ".", ",", "'", "\"", "\\", "/", "<", ">", "&", "#", "%", "+", "=", "?",
    "\u{E9}", "e\u{301}", "\u{1F600}", "\u{1F469}\u{200D}\u{1F469}\u{200D}\u{1F467}", "\u{1F1EE}\u{1F1F3}", "\u{4E2D}\u{6587}",
    "\u{5E2}\u{5D1}\u{5E8}\u{5D9}\u{5EA}", "\u{645}\u{631}\u{62D}\u{628}\u{627}", "\u{200B}", "\u{200D}", "\u{200F}", "\u{202E}",
    "\r\n", "\n", "\t", "\u{0}", "\u{1F}", "\u{7F}", "\u{2028}", "\u{FEFF}", "\u{1D54F}", "\u{FDFA}", "\u{FFFD}", "\u{A0}",
]

/// A JSON document written by hand, so key order, duplicate keys, escapes and odd numbers are under the test's control.
indirect enum DeepJ {
    case null
    case bool(Bool)
    case num(Double)
    case int(Int)
    /// Written exactly as given (for numbers no Double can hold, and the like).
    case raw(String)
    case str(String)
    case arr([DeepJ])
    case obj([(String, DeepJ)])

    var json: String {
        switch self {
        case .null: return "null"
        case .bool(let b): return b ? "true" : "false"
        case .num(let d): return "\(d)"
        case .int(let i): return "\(i)"
        case .raw(let s): return s
        case .str(let s): return DeepJ.quote(s)
        case .arr(let a): return "[" + a.map(\.json).joined(separator: ",") + "]"
        case .obj(let o): return "{" + o.map { DeepJ.quote($0.0) + ":" + $0.1.json }.joined(separator: ",") + "}"
        }
    }

    var data: Data { Data(json.utf8) }

    /// What JSONValue should read from this document (no duplicate keys).
    var expected: JSONValue {
        switch self {
        case .null: return .null
        case .bool(let b): return .bool(b)
        case .num(let d): return .number(d)
        case .int(let i): return .number(Double(i))
        case .raw(let s): return .number(Double(s)!)
        case .str(let s): return .string(s)
        case .arr(let a): return .array(a.map(\.expected))
        case .obj(let o):
            var d: [String: JSONValue] = [:]
            for (k, v) in o { d[k] = v.expected }
            return .object(d)
        }
    }

    subscript(key: String) -> DeepJ? {
        if case .obj(let o) = self { return o.last { $0.0 == key }?.1 }
        return nil
    }

    func removing(_ key: String) -> DeepJ {
        if case .obj(let o) = self { return .obj(o.filter { $0.0 != key }) }
        return self
    }

    func setting(_ key: String, _ v: DeepJ) -> DeepJ {
        if case .obj(var o) = self {
            if let i = o.firstIndex(where: { $0.0 == key }) { o[i].1 = v } else { o.append((key, v)) }
            return .obj(o)
        }
        return self
    }

    static func hex4(_ v: UInt32) -> String {
        let s = String(v, radix: 16)
        return String(repeating: "0", count: max(0, 4 - s.count)) + s
    }

    /// Quotes a string the way a JSON writer may: some characters raw, some as \u escapes (surrogate pairs above the
    /// first plane), decided by the character itself so the same text is always written the same way.
    static func quote(_ s: String) -> String {
        var out = "\""
        for u in s.unicodeScalars {
            switch u {
            case "\"": out += "\\\""
            case "\\": out += "\\\\"
            case "\n": out += "\\n"
            case "\r": out += "\\r"
            case "\t": out += "\\t"
            case "/": out += "\\/"
            default:
                if u.value < 0x20 || (u.value > 0x7E && u.value % 3 == 0) || u.value == 0x2028 || u.value == 0x2029 {
                    if u.value > 0xFFFF {
                        let v = u.value - 0x10000
                        out += "\\u" + hex4(0xD800 + (v >> 10)) + "\\u" + hex4(0xDC00 + (v & 0x3FF)).uppercased()
                    } else {
                        out += "\\u" + hex4(u.value)
                    }
                } else {
                    out.unicodeScalars.append(u)
                }
            }
        }
        return out + "\""
    }
}

/// The fields of two values of the same type that differ, for a one-line failure message.
func deepDiff<T>(_ a: T, _ b: T) -> String {
    let ma = Mirror(reflecting: a), mb = Mirror(reflecting: b)
    var out: [String] = []
    for (ca, cb) in zip(ma.children, mb.children) {
        let x = String(describing: ca.value), y = String(describing: cb.value)
        if x != y { out.append("\(ca.label ?? "?"): got \(x.prefix(120)) want \(y.prefix(120))") }
    }
    return out.isEmpty ? String(String(describing: a).prefix(300)) : out.joined(separator: "; ")
}

/// Shrinks a failing string: drops pieces while it still fails, so the printed input is small.
func deepShrink(_ s: String, _ fails: (String) -> Bool) -> String {
    var cur = Array(s)
    var changed = true
    while changed {
        changed = false
        var i = 0
        while i < cur.count {
            var t = cur
            t.remove(at: i)
            if fails(String(t)) { cur = t; changed = true } else { i += 1 }
        }
    }
    return String(cur)
}

/// Visible form of a string for DEEP lines: escapes for everything outside printable ASCII.
func deepShow(_ s: String) -> String {
    var out = ""
    for u in s.unicodeScalars {
        if u.value >= 0x20 && u.value < 0x7F { out.unicodeScalars.append(u) } else { out += "\\u{" + String(u.value, radix: 16) + "}" }
    }
    return "\"" + out + "\""
}

/// A lock-guarded array for results written from many threads.
final class DeepBox<T>: @unchecked Sendable {
    private let lock = NSLock()
    private var stored: T
    init(_ v: T) { stored = v }
    var value: T { lock.lock(); defer { lock.unlock() }; return stored }
    func update(_ f: (inout T) -> Void) { lock.lock(); f(&stored); lock.unlock() }
}

extension DeepBox where T == [String] {
    func set(_ i: Int, _ s: String) { update { $0[i] = s } }
}
