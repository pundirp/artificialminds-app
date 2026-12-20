import Foundation

/// The hashes the index gives for each page and each file a page loads, by address key (`SiteURL.key`), so a stored
/// copy answers without the network (technical design, section 3).
///
/// Asked with the index as it is now, every time: the table is built again when the index's pieces change. The reader's
/// warm web views are made at launch and reused for the app's whole life, and their scheme handler used to copy the
/// hashes once, so after an index update every page was checked against the launch's hashes (hunt app-review-8).
/// Asking with the same index costs one comparison of the pieces' storage.
public struct IndexHashes: Sendable {
    private var pieces: [Piece]?
    private var files: [FileRef]?
    private var table: [String: String] = [:]

    public init() {}

    /// The hash the index gives for this address, or nil when it gives none.
    public mutating func expected(for url: URL, in index: ContentIndex?) -> String? {
        let now = index?.pieces, nowFiles = index?.files
        if now != pieces || nowFiles != files {
            pieces = now
            files = nowFiles
            table = Self.table(for: index)
        }
        return table[SiteURL.key(url)]
    }

    /// Every hash the index gives: the top-level `files` (schema 1.1: About, the privacy policy, pictures, fonts.css),
    /// then each piece's page, the files it loads and its companion page. Where both name one address, the piece wins.
    public static func table(for index: ContentIndex?) -> [String: String] {
        var h: [String: String] = [:]
        for f in index?.files ?? [] { if let x = f.hash { h[SiteURL.key(f.url)] = x } }
        for p in index?.pieces ?? [] {
            if let x = p.hash { h[SiteURL.key(p.url)] = x }
            for f in p.files { if let x = f.hash { h[SiteURL.key(f.url)] = x } }
            if let c = p.companion, let x = c.hash { h[SiteURL.key(c.url)] = x }
        }
        return h
    }
}
