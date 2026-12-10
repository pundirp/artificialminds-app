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

    /// https, the bare host, no port, the path as published; query and fragment kept.
    public static func canonical(_ url: URL) -> URL {
        guard isOwn(url), var c = URLComponents(url: url, resolvingAgainstBaseURL: true) else { return url }
        c.scheme = "https"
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
    /// "/" and "/index.html" made the same.
    public static func key(_ url: URL) -> String {
        guard var c = URLComponents(url: canonical(url), resolvingAgainstBaseURL: true) else { return url.absoluteString }
        c.query = nil
        c.fragment = nil
        if c.percentEncodedPath == "/index.html" { c.percentEncodedPath = "/" }
        return c.url?.absoluteString ?? url.absoluteString
    }

    /// The path below the site root, percent-decoded, without a leading slash ("stillpoint/collection.html").
    public static func relativePath(_ url: URL) -> String {
        let p = canonical(url).path
        return p.hasPrefix("/") ? String(p.dropFirst()) : p
    }
}
