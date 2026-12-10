import Foundation

/// The numbers and rules of fetching, from the technical design (sections 2, 3 and 8).
public enum FetchPolicy {
    /// Seconds to the first byte before a request counts as failed.
    public static let firstByteTimeout: TimeInterval = 10
    /// Retries after a failed request (so two tries in all).
    public static let retries = 1
    /// The index is asked for at most this often (the site's cache time).
    public static let indexInterval: TimeInterval = 600
    /// The reader shows its progress line ("slow") after this long without the body.
    public static let slowAfter: TimeInterval = 2.5
    /// The three newest essays are kept by the app; pages larger than this are not.
    public static let newestCount = 3
    public static let largePage = 1_500_000
    /// Essays opened by the reader are kept; above this total the oldest opened is dropped.
    public static let openedCap = 50_000_000

    /// The address to ask when a file's hash did not match: the same file with `?h=<hash>`, which
    /// passes any cache that still holds the older copy (mid-publish, or a lagging CDN).
    public static func cacheBusting(_ url: URL, hash: String) -> URL {
        guard var c = URLComponents(url: url, resolvingAgainstBaseURL: true) else { return url }
        var items = c.queryItems ?? []
        items.removeAll { $0.name == "h" }
        items.append(URLQueryItem(name: "h", value: hash))
        c.queryItems = items
        return c.url ?? url
    }
}
