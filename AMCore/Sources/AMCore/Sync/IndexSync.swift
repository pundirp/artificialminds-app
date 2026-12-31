import Foundation

/// What changed between two indexes: drives the store, Spotlight and the widget reload.
public struct IndexDiff: Sendable, Equatable {
    public var added: [String] = []
    public var changed: [String] = []
    /// Gone from the app: withdrawn, held, or no longer listed.
    public var removed: [String] = []
    public var picturesAdded: [String] = []
    public var picturesRemoved: [String] = []
    public var rotationChanged = false
    /// Something else the app reads changed: moves, the gallery's data, retired pictures, Home's words, or the hashes of
    /// other files (schema 1.1 `files`: About, the privacy policy, pictures). Without it, an index that changed only
    /// About's hash was kept on disk but never put in front of the reader until the next launch.
    public var otherChanged = false

    public var isEmpty: Bool {
        added.isEmpty && changed.isEmpty && removed.isEmpty && picturesAdded.isEmpty && picturesRemoved.isEmpty && !rotationChanged
            && !otherChanged
    }

    public init(old: ContentIndex?, new: ContentIndex) {
        let before = Dictionary((old?.pieces ?? []).filter { $0.status.isShown }.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        let after = Dictionary(new.pieces.filter { $0.status.isShown }.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        added = new.pieces.map(\.id).filter { after[$0] != nil && before[$0] == nil }
        changed = new.pieces.map(\.id).filter { id in
            guard let a = before[id], let b = after[id] else { return false }
            return a != b
        }
        removed = (old?.pieces ?? []).map(\.id).filter { before[$0] != nil && after[$0] == nil }
        let pb = Set((old?.pictures ?? []).map(\.id)), pa = Set(new.pictures.map(\.id))
        picturesAdded = new.pictures.map(\.id).filter { !pb.contains($0) }
        picturesRemoved = (old?.pictures ?? []).map(\.id).filter { !pa.contains($0) }
        rotationChanged = old?.rotation != new.rotation || picturesAdded.count + picturesRemoved.count > 0
        if let old {
            otherChanged = old.moved != new.moved || old.gallery != new.gallery || old.retired != new.retired
                || old.home != new.home || old.files != new.files || old.pictures != new.pictures
        }
    }
}

public enum RefreshOutcome: Sendable, Equatable {
    /// Asked too recently (under 10 minutes); nothing sent.
    case skipped
    /// 304, the same bytes, or a list that is older than the one in use.
    case unchanged
    case updated(IndexDiff)
    /// The file arrived but failed its checks; the last good copy stays.
    case rejected(IndexError)
    case failed(NetError)
}

/// Keeps the last good index on the device and refreshes it with conditional requests
/// (technical design, section 2). A new copy replaces the old one only after it decodes and passes
/// its checks. Files: `index.json` (the bytes as served) and `index-meta.json` (ETag, times).
public actor IndexSync {
    public static let address = URL(string: "https://artificial-minds.org/app.json")!

    struct Meta: Codable, Equatable {
        var etag: String?
        var lastAttempt: Date?
        var lastSuccess: Date?
    }

    let client: HTTPClient
    let folder: URL
    let address: URL
    var meta: Meta
    public private(set) var current: ContentIndex?
    /// True when `current` came from the copy bundled with the app.
    public private(set) var fromStarter = false
    /// Refreshes can overlap (launch, the scene becoming active, the connection coming back, pull to refresh), and
    /// their answers can arrive in any order. Each request is numbered; `settled` is the newest whose answer was kept
    /// or confirmed the kept copy (200 or 304). An answer to an older request than that is ignored, so an older index
    /// never replaces a newer one (SAN-2).
    var sent = 0
    var settled = 0
    /// The newest request got no answer for want of a connection: the list is still to be asked for (SiteWatch). An answer of the site's ends it.
    public private(set) var owed = false

    public init(client: HTTPClient, folder: URL, address: URL = IndexSync.address) {
        self.client = client
        self.folder = folder
        self.address = address
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let m = (try? Data(contentsOf: folder.appendingPathComponent("index-meta.json")))
            .flatMap { try? JSONDecoder().decode(Meta.self, from: $0) }
        meta = m ?? Meta()
    }

    var dataURL: URL { folder.appendingPathComponent("index.json") }

    /// The index to draw at once: the last good copy, else the starter bundled with the app.
    /// Nil only when neither can be read: the first visit needs a connection.
    /// After an update of the app its own list can be newer than the kept one. Then it is taken: the kept one would hide an essay that the app
    /// carries until the website has answered.
    @discardableResult
    public func loadStored(starter: Data?) -> ContentIndex? {
        if let d = try? Data(contentsOf: dataURL), !Self.isNewer(starter, than: d), let i = try? IndexDecoder.decode(d) {
            current = i; fromStarter = false
        } else if let s = starter, let i = try? IndexDecoder.decode(s) {
            current = i; fromStarter = true
        }
        return current
    }

    /// Whether this list was made later than that one, by the moment that each names (`generated`), and can be read.
    static func isNewer(_ list: Data?, than kept: Data) -> Bool {
        func words(_ d: Data) -> String? {
            // Found in the bytes: this runs at each start, before the first screen, and nothing else of the second list is needed.
            guard let key = d.range(of: Data("\"generated\"".utf8)) else { return nil }
            let words = String(decoding: d[key.upperBound...].prefix(60), as: UTF8.self).split(separator: "\"", omittingEmptySubsequences: false)
            guard words.count > 2, words[0].allSatisfy({ $0 == ":" || $0.isWhitespace }) else { return nil }
            return String(words[1])
        }
        guard let list, let new = moment(words(list)), let old = moment(words(kept)), new > old else { return false }
        return (try? IndexDecoder.decode(list)) != nil
    }

    /// The moment that a list names, "2026-12-31T13:51:46Z". Any other form, a fraction of a second too, is no moment (Contract/app-json-v1.md).
    static func moment(_ generated: String?) -> Date? { generated.flatMap { ISO8601DateFormatter().date(from: $0) } }

    /// Whether the list in use was made later than the one that came. A list of more than an hour from now has a wrong clock: it keeps nothing out,
    /// or no later list could ever take its place. `now` is the site's own (siteClock), since a phone's clock can be behind.
    static func isOlder(_ came: ContentIndex, than used: ContentIndex?, now: Date) -> Bool {
        guard let new = moment(came.generated), let old = moment(used?.generated) else { return false }
        return new < old && old <= now.addingTimeInterval(3600)
    }

    /// The moment in the Date line of the site's answer, "Thu, 31 Dec 2026 18:00:00 GMT", and the seconds in its Age line, which an answer has that
    /// was kept on the way.
    static func siteClock(_ response: HTTPResponse) -> Date? {
        let form = DateFormatter()
        form.locale = Locale(identifier: "en_US_POSIX")
        form.timeZone = TimeZone(identifier: "GMT")
        form.dateFormat = "EEE, dd MMM yyyy HH:mm:ss 'GMT'"
        return response.headers["date"].flatMap(form.date(from:))?.addingTimeInterval(max(0, response.headers["age"].flatMap(TimeInterval.init) ?? 0))
    }

    /// Asks the website for a newer index, at most every 10 minutes unless `force`.
    public func refresh(now: Date = Date(), force: Bool = false) async -> RefreshOutcome {
        if !force, let last = meta.lastAttempt, now.timeIntervalSince(last) < FetchPolicy.indexInterval, now >= last {
            return .skipped
        }
        meta.lastAttempt = now
        saveMeta()
        sent += 1
        let number = sent
        var headers: [String: String] = ["Accept": "application/json"]
        // The ETag is only worth sending when the copy it describes is still on the device.
        if let e = meta.etag, !fromStarter, current != nil { headers["If-None-Match"] = e }
        let request = HTTPRequest(url: address, headers: headers), response: HTTPResponse
        do {
            response = try await client.send(request)
        } catch let e as NetError {
            if number > settled, e == .offline || e == .timeout { owed = true }
            return .failed(e)
        } catch {
            return .failed(.other(String(describing: error)))
        }
        // A newer request has already settled the index: this older answer says nothing newer.
        if number < settled, response.status == 200 || response.status == 304 { return .unchanged }
        // The site has answered. A broken list, or one that finds no room here, does not get better by asking on: the next one is asked for in its
        // time. The sign-in page of a hotel's Wi-Fi is no answer of the site's, and the list is still to come after it.
        if SiteSignal.ends(request, response) { owed = false }
        if response.status == 304 {
            settled = number
            meta.lastSuccess = now; saveMeta()
            return .unchanged
        }
        guard response.status == 200 else { return .failed(.status(response.status)) }
        let fresh: ContentIndex
        do { fresh = try IndexDecoder.decode(response.body) } catch let e as IndexError {
            return .rejected(e)
        } catch { return .rejected(.notJSON) }
        // The website's list can be older than the one in use: the app carries a newer one, or an old file was published again. The one in use
        // stays, with its own ETag, so the next question brings the site's list as it is then.
        if Self.isOlder(fresh, than: current, now: Self.siteClock(response) ?? now) {
            settled = number
            meta.lastSuccess = now; saveMeta()
            return .unchanged
        }
        // A file that takes away more than half of what the app shows now is a half-built file, not an edit: refused,
        // and the last good copy stays (step "follow the site": every installed copy follows app.json at once).
        if let old = current {
            let shownNow = old.pieces.filter { $0.status.isShown }.count
            let gone = IndexDiff(old: old, new: fresh).removed.count
            if shownNow > 0, gone * 2 > shownNow { return .rejected(.tooManyRemoved(gone)) }
        }

        let old = current
        if let oldData = try? Data(contentsOf: dataURL), oldData == response.body, !fromStarter {
            settled = number
            meta.etag = response.headers["etag"]; meta.lastSuccess = now; saveMeta()
            return .unchanged
        }
        do { try response.body.write(to: dataURL, options: .atomic) } catch {
            return .failed(.other("could not keep the index"))
        }
        settled = number
        current = fresh
        fromStarter = false
        meta.etag = response.headers["etag"]
        meta.lastSuccess = now
        saveMeta()
        let diff = IndexDiff(old: old, new: fresh)
        return diff.isEmpty ? .unchanged : .updated(diff)
    }

    func saveMeta() {
        if let d = try? JSONEncoder().encode(meta) {
            try? d.write(to: folder.appendingPathComponent("index-meta.json"), options: .atomic)
        }
    }
}
