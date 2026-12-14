import Foundation

/// Send a message: the checks and lines of the website's About page form (site/about/about.html, form#msg and its
/// script), as the mock's round 9 form copies them, word for word.
public enum MessageCheck {
    /// nil when the address will do; otherwise the line to show under the field.
    ///
    /// Worked in UTF-16 units, as the website's script does: its trim() and \s, its /^[^\s@]+@[^\s@.]+(\.[^\s@.]+)+$/,
    /// its ".." test and its length limits (254 in all, 64 before the @) all see UTF-16 units, so an "@" or "." followed
    /// by a combining mark still counts, and an emoji counts as two.
    public static func email(_ raw: String) -> String? {
        let v = jsTrim(Array(raw.utf16))
        if v.isEmpty { return "Enter an email address, so Pundir can reply." }
        let at: UInt16 = 0x40, dot: UInt16 = 0x2E
        var ok = v.count <= 254 && !v.contains(where: jsSpace.contains)
        if ok, let i = v.firstIndex(of: at), i > 0, i <= 64, !v[(i + 1)...].contains(at) {
            // the domain: at least two dot-separated labels, none empty
            let labels = v[(i + 1)...].split(separator: dot, omittingEmptySubsequences: false)
            ok = labels.count >= 2 && labels.allSatisfy { !$0.isEmpty }
        } else {
            ok = false
        }
        ok = ok && !zip(v, v.dropFirst()).contains { $0 == dot && $1 == dot }
        return ok ? nil : "This does not look like an email address. An example: name@example.com"
    }

    /// JavaScript's \s and String.prototype.trim(): its WhiteSpace and LineTerminator code units.
    static let jsSpace: Set<UInt16> = Set([0x09, 0x0A, 0x0B, 0x0C, 0x0D, 0x20, 0xA0, 0x1680, 0x2028, 0x2029, 0x202F, 0x205F, 0x3000, 0xFEFF]
                                          + (0x2000...0x200A).map { UInt16($0) })

    static func jsTrim(_ u: [UInt16]) -> [UInt16] {
        guard let a = u.firstIndex(where: { !jsSpace.contains($0) }), let b = u.lastIndex(where: { !jsSpace.contains($0) }) else { return [] }
        return Array(u[a...b])
    }

    public struct Phone: Equatable, Sendable {
        /// "+15551234567", or "" when no number was given.
        public var e164: String
        /// The number as the field shows it after the check ("(555) 123-4567" for +1).
        public var shown: String
    }

    /// The phone number with its calling code (`cc`, digits only). `.failure` carries the line to show.
    public static func phone(_ raw: String, callingCode cc: String) -> Result<Phone, LineError> {
        let r = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if r.isEmpty { return .success(Phone(e164: "", shown: "")) }
        let allowed = CharacterSet(charactersIn: "0123456789 ().-").union(.whitespaces)
        if r.unicodeScalars.contains(where: { !allowed.contains($0) }) {
            return .failure(LineError("Use digits only. The country code +\(cc) is already added."))
        }
        var d = r.filter(\.isASCII).filter(\.isNumber)
        if cc == "1" {
            if d.count == 11 && d.first == "1" { d.removeFirst() }
            guard d.count == 10 else { return .failure(LineError("A +1 number has ten digits: the area code and the number.")) }
            let a = Array(d)
            return .success(Phone(e164: "+1" + d, shown: "(\(String(a[0..<3]))) \(String(a[3..<6]))-\(String(a[6...]))"))
        }
        if d.count < 4 || d.count > 14 || (cc + d).count > 15 {
            return .failure(LineError("This number is too \(d.count < 4 ? "short" : "long") for +\(cc)."))
        }
        return .success(Phone(e164: "+" + cc + d, shown: r))
    }

    public static func message(_ raw: String) -> String? {
        raw.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Write a message first." : nil
    }

    public struct LineError: Error, Equatable, Sendable {
        public var line: String
        public init(_ line: String) { self.line = line }
    }

    public static let couldNotSend = "The message could not be sent. Please check your connection and try again."
    public static let thanks = "Thank you. Your message is on its way to Pundir."
}
