import Foundation

/// Send a message: the checks and lines of the website's About page form (site/about/about.html, form#msg and its
/// script), as the mock's round 9 form copies them, word for word.
public enum MessageCheck {
    /// nil when the address will do; otherwise the line to show under the field.
    public static func email(_ raw: String) -> String? {
        let v = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if v.isEmpty { return "Enter an email address, so Pundir can reply." }
        let parts = v.split(separator: "@", omittingEmptySubsequences: false)
        var ok = v.count <= 254 && parts.count == 2 && !v.contains("..") && parts[0].count <= 64 && !parts[0].isEmpty
        ok = ok && !v.contains(where: { $0.isWhitespace })
        if ok {
            // the domain: at least two dot-separated labels, none empty
            let labels = parts[1].split(separator: ".", omittingEmptySubsequences: false)
            ok = labels.count >= 2 && labels.allSatisfy { !$0.isEmpty }
        }
        return ok ? nil : "This does not look like an email address. An example: name@example.com"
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
