import Foundation

/// Addresses on the website and their twins under the app's own scheme.
///
/// WebKit lets an app handle only schemes it does not handle itself, so pages load from
/// `amsite://artificial-minds.org/<path>` and the scheme handler serves them from the store
/// (technical design, section 3). Every https address of the site maps to exactly one amsite
/// address and back.
public enum SiteURL {
    public static let scheme = "amsite"
    public static let host = ContentIndex.siteHost
    public static let root = URL(string: "https://\(host)/")!

    /// True for http(s) and amsite addresses on the site's host, with or without "www.".
    public static func isOwn(_ url: URL) -> Bool {
        guard let s = url.scheme?.lowercased(), s == "https" || s == "http" || s == scheme,
              let h = url.host?.lowercased() else { return false }
        return h == host || h == "www." + host
    }

    /// https, the bare host, no port, no user name, the path as published; query and fragment kept.
    public static func canonical(_ url: URL) -> URL {
        guard isOwn(url), var c = URLComponents(url: url, resolvingAgainstBaseURL: true) else { return url }
        c.scheme = "https"
        c.user = nil
        c.password = nil
        c.host = host
        c.port = nil
        if c.percentEncodedPath.isEmpty { c.percentEncodedPath = "/" }
        return c.url ?? url
    }

    /// The address under the app's scheme, for the web view.
    public static func toScheme(_ url: URL) -> URL? {
        guard isOwn(url), var c = URLComponents(url: canonical(url), resolvingAgainstBaseURL: true) else { return nil }
        c.scheme = scheme
        return c.url
    }

    /// The website's https address for an amsite or https address.
    public static func toWeb(_ url: URL) -> URL? {
        guard isOwn(url) else { return nil }
        return canonical(url)
    }

    /// The key a page or file is known by: its https address without query or fragment, with
    /// "/" and "/index.html" made the same, and a percent-encoded unreserved character ("%41", "%2d")
    /// read as the character itself (RFC 3986, 6.2.2.2: the same address, and the server serves the same page).
    public static func key(_ url: URL) -> String {
        guard var c = URLComponents(url: canonical(url), resolvingAgainstBaseURL: true) else { return url.absoluteString }
        c.query = nil
        c.fragment = nil
        c.percentEncodedPath = decodingUnreserved(c.percentEncodedPath)
        if c.percentEncodedPath == "/index.html" { c.percentEncodedPath = "/" }
        return c.url?.absoluteString ?? url.absoluteString
    }

    /// Replaces each "%XX" that encodes a letter, a digit, "-", ".", "_" or "~" with that character; every other
    /// escape (and a broken one) stays as written, so the path still means what it meant.
    static func decodingUnreserved(_ path: String) -> String {
        guard path.utf8.contains(UInt8(ascii: "%")) else { return path }
        func hexValue(_ b: UInt8) -> UInt8? {
            switch b {
            case 48...57: return b - 48
            case 65...70: return b - 55
            case 97...102: return b - 87
            default: return nil
            }
        }
        func isUnreserved(_ b: UInt8) -> Bool {
            switch b {
            case 48...57, 65...90, 97...122, UInt8(ascii: "-"), UInt8(ascii: "."), UInt8(ascii: "_"), UInt8(ascii: "~"): return true
            default: return false
            }
        }
        let bytes = Array(path.utf8)
        var out: [UInt8] = []
        out.reserveCapacity(bytes.count)
        var i = 0
        while i < bytes.count {
            if bytes[i] == UInt8(ascii: "%"), i + 2 < bytes.count, let hi = hexValue(bytes[i + 1]), let lo = hexValue(bytes[i + 2]),
               isUnreserved(hi << 4 | lo) {
                out.append(hi << 4 | lo)
                i += 3
            } else {
                out.append(bytes[i])
                i += 1
            }
        }
        return String(decoding: out, as: UTF8.self)
    }

    /// The path below the site root, percent-decoded, without a leading slash ("stillpoint/collection.html").
    public static func relativePath(_ url: URL) -> String {
        let p = canonical(url).path
        return p.hasPrefix("/") ? String(p.dropFirst()) : p
    }
}
