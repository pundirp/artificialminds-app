import Foundation

/// The website's publish step checks its app.json with the app's own code before it goes live (Contract/SITE-SIDE.md,
/// "Checks before publishing"). Given the new app.json, a way to read a published file by address, and optionally the
/// app.json live now, it says what an installed app would do with the file and what is wrong with it.
/// `swift run --package-path AMCore am-index-check SITE_FOLDER [--previous LIVE_APP_JSON]` runs it.
public enum SiteCheck {
    public struct Report: Sendable, Equatable {
        /// Faults: the publish must stop.
        public var failures: [String] = []
        /// Worth reading, not faults.
        public var notes: [String] = []
        public var ok: Bool { failures.isEmpty }
    }

    /// `read` gives the bytes of a published file by its address on the site, or nil when the folder has none.
    public static func run(index data: Data, previous: Data? = nil, read: (URL) -> Data?) -> Report {
        var r = Report()
        let index: ContentIndex
        do { index = try IndexDecoder.decode(data) } catch {
            r.failures.append("the app refuses this app.json: \(error)")
            return r
        }
        r.notes.append("read as schema \(index.schema): \(index.pieces.count) pieces (\(index.pieces.filter { $0.status.isShown }.count) shown), \(index.pictures.count) pictures, \(index.files.count) other files")
        for w in index.warnings { r.failures.append("skipped by the app: \(w)") }

        // Every page a shown piece names is in the published folder (a page not yet live costs a reader
        // "This did not load.").
        for p in index.pieces where p.status.isShown && p.kind != .gallery {
            if read(p.url) == nil { r.failures.append("\(p.id): \(p.url.absoluteString) is not in the published folder") }
        }
        // Every hash and size the app will check, from the bytes as published.
        var sizes: [String: Int] = [:]
        for p in index.pieces {
            if let b = p.bytes { sizes[SiteURL.key(p.url)] = b }
            for f in p.files { if let b = f.bytes { sizes[SiteURL.key(f.url)] = b } }
            if let c = p.companion, let b = c.bytes { sizes[SiteURL.key(c.url)] = b }
        }
        for f in index.files { if let b = f.bytes { sizes[SiteURL.key(f.url)] = b } }
        let table = IndexHashes.table(for: index)
        var listed: [(String, String)] = table.map { ($0.key, $0.value) }
        listed.sort { $0.0 < $1.0 }
        for (key, hash) in listed {
            guard let u = URL(string: key), let d = read(u) else {
                r.failures.append("\(key): listed with a hash, not in the published folder")
                continue
            }
            let real = SHA256Hex.hash(d)
            if real != hash { r.failures.append("\(key): hash \(hash.prefix(12)) listed, \(real.prefix(12)) published (built before the last change)") }
            if let b = sizes[key], b != d.count { r.failures.append("\(key): \(b) bytes listed, \(d.count) published") }
        }
        r.notes.append("\(listed.count) hashes checked against the published bytes")
        for issue in IndexAudit.check(index, pages: [:]) {
            if case .partOfUnknown = issue { r.failures.append(issue.description) } else { r.notes.append(issue.description) }
        }
        for path in ["about/about.html", "privacy/privacy.html"] {
            let u = SiteURL.root.appendingPathComponent(path)
            if table[SiteURL.key(u)] == nil { r.notes.append("\(path) has no hash (schema 1.1 files): installed apps keep their copy") }
        }

        // What an installed app holding the live file would do with this one.
        if let previous {
            guard let old = try? IndexDecoder.decode(previous) else {
                r.notes.append("the previous app.json does not read; no comparison")
                return r
            }
            let diff = IndexDiff(old: old, new: index)
            let shownNow = old.pieces.filter { $0.status.isShown }.count
            if shownNow > 0, diff.removed.count * 2 > shownNow {
                r.failures.append("installed apps refuse this file: it removes \(diff.removed.count) of \(shownNow) shown pieces at once (tooManyRemoved)")
            }
            if diff.isEmpty { r.notes.append("no change an installed app would see") }
            if !diff.added.isEmpty { r.notes.append("added: \(diff.added.joined(separator: ", "))") }
            if !diff.changed.isEmpty { r.notes.append("changed: \(diff.changed.joined(separator: ", "))") }
            if !diff.removed.isEmpty { r.notes.append("removed: \(diff.removed.joined(separator: ", "))") }
            if !diff.picturesAdded.isEmpty { r.notes.append("pictures added: \(diff.picturesAdded.count)") }
            if !diff.picturesRemoved.isEmpty { r.notes.append("pictures removed: \(diff.picturesRemoved.count)") }
            if diff.otherChanged { r.notes.append("other changes: moves, gallery data, Home's words, pictures' fields or other files' hashes") }
        }
        return r
    }
}
