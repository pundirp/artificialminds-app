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
