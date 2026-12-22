import Foundation

/// What the app has kept and why: small state beside the files, saved as JSON in the App Group.
public struct Ledger: Codable, Sendable, Equatable {
    /// The address key of each kept file and the hash it was kept under.
    public var files: [String: String] = [:]
    /// Pieces the reader opened, with the last time and their kept size.
    public var opened: [String: Opened] = [:]
    /// What the reader chose to keep in Settings.
    public var keep: Set<KeepSet> = []
    /// The time Latest was last seen, for "New".
    public var lastVisit: Date?
    /// The files each stored page or style sheet loads (address key to addresses), learnt when it was stored, so
    /// they are kept with it and the page opens whole with no connection.
    public var assets: [String: [URL]] = [:]

    /// Successfully decoded image blobs, identified by content hash. Older ledgers start unverified.
    var verifiedImages: Set<String> = []

    enum CodingKeys: String, CodingKey {
        case files, opened, keep, lastVisit, assets
        // Ignore old thumbnail-only approvals. Revalidate the stored bytes once on upgrade.
        case verifiedImages = "verifiedImagesV2"
    }

    /// Every field is optional on read, so a ledger written by an older build still loads.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        verifiedImages = try c.decodeIfPresent(Set<String>.self, forKey: .verifiedImages) ?? []
        files = try c.decodeIfPresent([String: String].self, forKey: .files) ?? [:]
        opened = try c.decodeIfPresent([String: Opened].self, forKey: .opened) ?? [:]
        keep = try c.decodeIfPresent(Set<KeepSet>.self, forKey: .keep) ?? []
        lastVisit = try c.decodeIfPresent(Date.self, forKey: .lastVisit)
        assets = try c.decodeIfPresent([String: [URL]].self, forKey: .assets) ?? [:]
    }

    /// A page's files, and the files its style sheets load, as far as the ledger knows them.
    public func assets(of page: URL) -> [URL] {
        var out: [URL] = [], seen = Set<String>()
        var queue = assets[SiteURL.key(page)] ?? []
        var depth = 0
        while !queue.isEmpty && depth < 3 {
            var next: [URL] = []
            for u in queue where seen.insert(SiteURL.key(u)).inserted {
                out.append(u)
                next += assets[SiteURL.key(u)] ?? []
            }
            queue = next
            depth += 1
        }
        return out
    }

    public struct Opened: Codable, Sendable, Equatable {
        public var at: Date
        public var bytes: Int
        public init(at: Date, bytes: Int) { self.at = at; self.bytes = bytes }
    }

    public init() {}

    public static func load(from url: URL) -> Ledger {
        guard let d = try? Data(contentsOf: url), let l = try? JSONDecoder().decode(Ledger.self, from: d) else { return Ledger() }
        return l
    }

    public func save(to url: URL) throws {
        let e = JSONEncoder()
        e.outputFormatting = [.sortedKeys]
        try e.encode(self).write(to: url, options: .atomic)
    }
}

/// The two things a reader can ask to keep (Settings, "Keep for offline").
public enum KeepSet: String, Codable, Sendable, CaseIterable {
    case essaysAndExperiments
    case galleryPictures
}
