import Foundation

/// The open Canon detail is subordinate to its shelf position. No extra store or history.
public struct CanonBookPlace: Codable, Sendable, Equatable {
    public let id: String
    public let title: String
    public let block: String
    public let fraction: Double
    public let progress: Double

    public init?(id: String, title: String, block: String, fraction: Double, progress: Double) {
        guard !id.isEmpty, id.utf8.count <= 64, !title.isEmpty, title.utf8.count <= 512,
              block.utf8.count <= 8, (0...1).contains(fraction), (0...1).contains(progress) else { return nil }
        self.id = id; self.title = title; self.block = block
        self.fraction = fraction; self.progress = progress
    }
}

/// Where a reader is in a page: a block found by its text, never pixels (technical design, section 7).
/// Survives rotation, folding, text size and edits to the page.
public struct ReadingPlace: Codable, Sendable, Equatable {
    /// The piece's address (its key): ids are not yet stable on the website (w6 notes, F1), the
    /// address survives a renumbering and is followed through `was` and `moved`.
    public var url: String
    public var pageHash: String?
    /// `PlaceKey.key` of the block's text.
    public var key: String
    /// Child indexes from the article root to the block, valid only for the same page hash.
    public var path: [Int]
    /// The block's first 40 characters.
    public var quote: String
    /// The nearest heading above, by id.
    public var headingID: String?
    /// The part of the page with an id of its own around the block (reader.js `anchorAt`), and how far down it the reading
    /// line is, 0 to 1. Nil in places saved before 24 December 2026, and where the page has no such part.
    public var anchorID: String?
    public var anchorFraction: Double?
    /// Where the reading line sits, in heights of the block from its top: 0 to 1 within it, below 0 when the block starts
    /// under the line (the words under a picture at the top of the screen).
    public var fraction: Double
    /// How far through the page, 0 to 1, for the progress line and Continue reading.
    public var progress: Double
    /// In an appendix or the sources: the saved place is left alone (bridge `place.inBack`).
    public var inBack: Bool
    /// The end of the essay's own text was on the screen (reader.js `atEnd`): the appendix, the sources and the rows
    /// under the essay come after it. Nil in places saved before it was sent.
    public var atEnd: Bool?
    /// The Canon's Next 50 subset. Missing in older places and for All 50.
    public var canonFilter: String?
    public var canonBook: CanonBookPlace?
    public var savedAt: Date

    /// A tall drawing over one short line is some fifty of its heights.
    static let farthest = -1000.0

    public init(url: String, pageHash: String?, key: String, path: [Int], quote: String, headingID: String?,
                fraction: Double, progress: Double, inBack: Bool = false, savedAt: Date, canonFilter: String? = nil) {
        self.url = url; self.pageHash = pageHash; self.key = key; self.path = path; self.quote = quote
        self.headingID = headingID; self.fraction = fraction.isNaN ? 0 : min(1, max(Self.farthest, fraction)); self.progress = min(1, max(0, progress))
        self.inBack = inBack; self.savedAt = savedAt
        self.canonFilter = canonFilter == "fiction" || canonFilter == "nonfiction" ? canonFilter : nil
    }
}

/// The block key. The same function is in `Contract/reader.js` (`placeKey`); the tests hold vectors
/// made by running that script, so both sides agree.
///
/// Text is folded (lower case, marks removed, letters and digits only, fixed English rules), the first
/// 80 such characters are hashed with 32-bit FNV-1a over their UTF-8 bytes, written as 8 hex digits.
public enum PlaceKey {
    public static let letters = 80
    public static let quoteLength = 40

    public static func normalise(_ text: String) -> String {
        var out = String.UnicodeScalarView()
        for ch in text.decomposedStringWithCanonicalMapping.unicodeScalars {
            let p = ch.properties
            if p.generalCategory == .nonspacingMark { continue }
            if p.isAlphabetic || p.numericType != nil {
                for l in String(ch).lowercased().unicodeScalars { out.append(l) }
            }
            if out.count >= letters { break }
        }
        return String(String(out).unicodeScalars.prefix(letters))
    }

    public static func key(_ text: String) -> String {
        var h: UInt32 = 0x811c9dc5
        for b in normalise(text).utf8 {
            h ^= UInt32(b)
            h = h &* 0x01000193
        }
        let s = String(h, radix: 16)
        return String(repeating: "0", count: 8 - s.count) + s
    }

    /// reader.js `quote`: `text.replace(/\s+/g, ' ').trim().slice(0, 40)`, so worked in UTF-16 units with
    /// JavaScript's white space, as the script counts them.
    public static func quote(_ text: String) -> String {
        var u: [UInt16] = []
        for c in text.utf16 {
            if MessageCheck.jsSpace.contains(c) {
                if u.last != 0x20 { u.append(0x20) }
            } else {
                u.append(c)
            }
        }
        if u.first == 0x20 { u.removeFirst() }
        if u.last == 0x20 { u.removeLast() }
        var cut = Array(u.prefix(quoteLength))
        // slice(0, 40) can end on the first half of a surrogate pair, which a Swift string cannot hold. Dropping it
        // keeps the quote a prefix of the script's, which is how reader.js matches a quote (indexOf(...) === 0).
        if let l = cut.last, UTF16.isLeadSurrogate(l) { cut.removeLast() }
        return String(decoding: cut, as: UTF16.self)
    }
}

/// The ladder for putting a reader back: first that works (technical design, section 7).
public enum RestoreStep: Sendable, Equatable {
    case path([Int], fraction: Double)
    case key(String, fraction: Double)
    case quote(String, fraction: Double)
    /// The part of the page around the words, when the words themselves are gone.
    case anchor(String, fraction: Double)
    case heading(String)
    /// As far down the page as the reader was: 0 to 1 of the way to its end, so never past it.
    case progress(Double)
    case top

    public static func ladder(for place: ReadingPlace, currentPageHash: String?) -> [RestoreStep] {
        var steps: [RestoreStep] = []
        if let a = place.pageHash, let b = currentPageHash, a == b, !place.path.isEmpty {
            steps.append(.path(place.path, fraction: place.fraction))
        }
        steps.append(.key(place.key, fraction: place.fraction))
        if !place.quote.isEmpty { steps.append(.quote(place.quote, fraction: place.fraction)) }
        if let a = place.anchorID, !a.isEmpty { steps.append(.anchor(a, fraction: min(1, max(0, place.anchorFraction ?? 0)))) }
        if let h = place.headingID, !h.isEmpty { steps.append(.heading(h)) }
        if place.progress > 0 { steps.append(.progress(min(1, place.progress))) }
        steps.append(.top)
        return steps
    }

    /// The ladder as reader.js takes it (`goto`, `steps`). A page can hold the same words many times, so each search for
    /// them also says where they stood; a heading also says how far down the page the reader was.
    public static func messages(for place: ReadingPlace, currentPageHash: String?) -> [[String: any Sendable]] {
        var stood: [String: any Sendable] = ["progress": min(1, max(0, place.progress)), "depth": place.path.count]
        if let a = place.anchorID, !a.isEmpty { stood["anchor"] = a }
        if let h = place.headingID, !h.isEmpty { stood["heading"] = h }
        func words(_ own: [String: any Sendable]) -> [String: any Sendable] { own.merging(stood) { mine, _ in mine } }
        return ladder(for: place, currentPageHash: currentPageHash).map { s in
            switch s {
            case .path(let p, let f): ["kind": "path", "path": p, "fraction": f]
            case .key(let k, let f): words(["kind": "key", "key": k, "fraction": f])
            case .quote(let q, let f): words(["kind": "quote", "quote": q, "fraction": f])
            case .anchor(let a, let f): ["kind": "anchor", "id": a, "fraction": f]
            case .heading(let h): ["kind": "heading", "id": h, "progress": min(1, max(0, place.progress))]
            case .progress(let p): ["kind": "progress", "progress": p]
            case .top: ["kind": "top"]
            }
        }
    }

    /// When to apply the ladder again after a load or a change of size, unless the reader has scrolled.
    public static let reapplyAfterMilliseconds = [60, 200, 500]
}

/// Places kept on the device, and the Continue reading rule.
///
/// The rule: Continue reading shows the essay most recently read for a meaningful time and not finished. A glance at
/// another essay (a search result looked at and closed) does not take its place. Once that essay is finished, the
/// strip offers the unfinished one read before it, and if there is none, the next essay the reader has not opened, in
/// the site's order (`strip`). Until any essay has been read for that long, it shows the essay opened last. (The
/// owner's decision, 22 December 2026: Home always shows the strip.)
public struct PlaceBook: Codable, Sendable, Equatable {
    public var places: [String: ReadingPlace] = [:]
    // Opening a page changes recency without manufacturing a restore target.
    private var openedURL: String?
    /// The essays read for a meaningful time. Optional: a file saved before this rule has none.
    private var read: [String: Reading]?
    /// Every essay ever opened, by address.
    private var seen: Set<String>?
    /// The page on screen now. Never written to disk.
    private var visit: Visit?
    /// What a page's first post replaced, when it came before the page was said to be open.
    private var early: Early?
    /// The page just closed: its script can still post one last place while the reader slides away.
    private var closing: Closing?
    public init() {}

    private enum CodingKeys: String, CodingKey { case places, openedURL, read, seen }
    /// What is kept on the device; the page on screen is not part of it.
    public static func == (a: PlaceBook, b: PlaceBook) -> Bool {
        a.places == b.places && a.openedURL == b.openedURL && a.read == b.read && a.seen == b.seen
    }


    private struct Reading: Codable, Sendable, Equatable {
        /// The last moment it was being read.
        var at: Date
        var finished: Bool
        /// How far down the page the text ended, when it was finished.
        var end: Double?
    }
    private struct Visit: Sendable, Equatable {
        var url: String
        var last: Date
        var seconds: Double = 0
        var finished: Bool
        var end: Double?
        /// The place kept before this visit, put back if the visit was a glance at a line.
        var before: ReadingPlace?
        /// The last place in the essay's own text in this visit.
        var inText: Double?
    }
    private struct Early: Sendable, Equatable { var url: String; var before: ReadingPlace? }
    private struct Closing: Sendable, Equatable { var url: String; var at: Date; var putBack: Bool }

    /// A place is finished when the reader has passed this share of the page. A page that says where its text ends
    /// (`ReadingPlace.atEnd`) is finished there, before this share: the closed list of its appendix and Continue reading come after it. An open part
    /// of the appendix does not count in a place's share (reader.js `share`).
    public static let finished = 0.97
    /// An essay open this many seconds in one visit has been read, not glanced at.
    public static let meaningfulSeconds = 20.0
    /// A first visit shorter than this, in seconds, is too short to read anything: it leaves no place.
    public static let shortestVisit = 5.0
    /// Between two signs of the reader (a scroll, a close), at most this many seconds count.
    static let longestPause = 60.0

    /// The essay's page is on screen.
    public mutating func opened(_ piece: Piece, at date: Date = Date()) {
        guard piece.kind == .essay, piece.status.isShown else { return }
        let key = SiteURL.key(piece.url)
        begin(key, at: date)
        seen = (seen ?? []).union([key])
        if places[key] != nil {
            places[key]?.savedAt = date
            openedURL = nil
        } else {
            openedURL = key
        }
    }

    /// The page on screen was closed, or covered by another page (`covered`), from which Back returns to it.
    /// `atLine`: it had been opened at a line of its own (a search result, a chapter's address). A glance there leaves the
    /// place kept before it, or none: the essay later opens at its start, and never at the line of an old search. The same
    /// goes for a look at the sources of an essay not opened before, and for any first visit too short to read a line.
    public mutating func closed(atLine: Bool = false, covered: Bool = false, at date: Date = Date()) {
        tick(date)
        guard let v = visit else { return }
        visit = nil
        // The last lines of an essay read before can take less than the meaningful time.
        if v.finished, !atLine { read?[v.url]?.finished = true; read?[v.url]?.end = v.end }
        var putBack = false
        if atLine, v.seconds < Self.meaningfulSeconds, let before = v.before {
            if let now = places[v.url], abs(now.progress - before.progress) > 0.1 {
                places[v.url] = before
                putBack = true
            }
        } else if v.before == nil, places[v.url] != nil,
                  atLine ? v.seconds < Self.meaningfulSeconds : !covered && v.seconds < Self.shortestVisit {
            places[v.url] = nil
            if read?[v.url] == nil { openedURL = v.url }
            putBack = true
        } else if atLine || !covered, places[v.url]?.inBack == true {
            // The one place of this essay is a line in its sources or appendix: a search result looked at before the
            // essay was ever opened. Chosen from the Menu later, the essay opened at source 68 of 123, with no title
            // (second walk, 1). It has no place, and opens at its start.
            places[v.url] = nil
            if read?[v.url] == nil { openedURL = v.url }
            putBack = true
        }
        closing = Closing(url: v.url, at: date, putBack: putBack)
    }

    /// The app left the screen: the time until it returns is not reading.
    public mutating func paused(at date: Date = Date()) { tick(date) }
    public mutating func resumed(at date: Date = Date()) { visit?.last = date }

    private mutating func begin(_ url: String, at date: Date) {
        closing = nil
        if visit?.url == url { tick(date); return }
        tick(date)
        // A first post that replaced nothing leaves nothing before the visit. Taken for the place before it, a line in the
        // sources looked at for 20 seconds made an essay nobody had read a finished one.
        let before: ReadingPlace? = if let e = early, e.url == url { e.before } else { places[url] }
        early = nil
        visit = Visit(url: url, last: date, finished: read?[url]?.finished ?? false, end: read?[url]?.end, before: before)
    }

    private mutating func tick(_ date: Date) {
        guard var v = visit else { return }
        v.seconds += min(Self.longestPause, max(0, date.timeIntervalSince(v.last)))
        v.last = max(v.last, date)
        visit = v
        guard v.seconds >= Self.meaningfulSeconds else { return }
        var all = read ?? [:]
        all[v.url] = Reading(at: v.last, finished: v.finished, end: v.end)
        read = all
    }

    public mutating func save(_ place: ReadingPlace) {
        if let c = closing, c.url == place.url, visit == nil, place.savedAt.timeIntervalSince(c.at) < 2 {
            if !c.putBack, !(place.inBack && places[place.url] != nil) { places[place.url] = place }
            return
        }
        if visit?.url == place.url {
            note(place)
            tick(place.savedAt)
        } else if early?.url != place.url {
            early = Early(url: place.url, before: places[place.url])
        }
        if place.inBack, places[place.url] != nil { return }
        if openedURL == place.url { openedURL = nil }
        places[place.url] = place
    }

    /// Where the reader is while the page still moves. It is kept in case the app ends now. What a page flies past is neither read nor begun again.
    public mutating func pass(_ place: ReadingPlace) {
        guard visit?.url == place.url || early?.url == place.url || openedURL == place.url else { return }
        if !place.inBack || places[place.url] == nil { places[place.url] = place }
    }

    /// Finished: the end of the essay's own text has been on the screen, or a scroll went from the text into the
    /// appendix or the sources (a jump there from Contents is not). Started again: back in the first half of the text.
    private mutating func note(_ place: ReadingPlace) {
        guard var v = visit else { return }
        if place.inBack {
            // A page that says where its text ends has said so on the way down. What it calls the back then can be a look:
            // Sources by Contents from the last chapter lay within a tenth of the page, and finished the essay.
            // But it can say in the back alone that the end was passed: a fast throw comes to rest deep in an open part, and no place is told on
            // its way. In a look the page never says so (reader.js `looking`).
            if place.atEnd == true {
                v.finished = true
                v.end = v.end ?? v.inText ?? v.before?.progress ?? place.progress
            } else if place.atEnd == nil, let from = v.inText ?? v.before?.progress, place.progress >= from, place.progress - from < 0.1 {
                v.finished = true
                v.end = v.end ?? from
            }
        } else {
            if place.atEnd ?? (place.progress >= Self.finished) {
                v.finished = true
                v.end = place.progress
            } else if place.progress < (v.end ?? 1) / 2 {
                v.finished = false
                v.end = nil
            }
            v.inText = place.progress
        }
        visit = v
    }

    public func place(for url: URL) -> ReadingPlace? { places[SiteURL.key(url)] }

    /// The strip's essay and its place (the rule is above the type), still live, after following moves. Experiments
    /// and the gallery are never "continued".
    public func continueReading(router: LinkRouter) -> (piece: Piece, place: ReadingPlace)? {
        func essay(_ key: String) -> Piece? {
            guard let p = router.piece(forKey: key), p.status.isShown else { return nil }
            if p.kind == .essay { return p }
            if case .unknown = p.kind { return p }
            return nil
        }
        func unread(_ key: String) -> ReadingPlace {
            ReadingPlace(url: key, pageHash: nil, key: "", path: [], quote: "",
                         headingID: nil, fraction: 0, progress: 0, savedAt: .distantPast)
        }
        let known = (read ?? [:]).filter { essay($0.key) != nil }
        if !known.isEmpty {
            for (key, r) in known.sorted(by: { $0.value.at != $1.value.at ? $0.value.at > $1.value.at : $0.key < $1.key }) {
                let place = places[key] ?? unread(key)
                if !r.finished, place.progress < Self.finished, let p = essay(key) { return (p, place) }
            }
            return nil
        }
        if let key = openedURL, let p = essay(key), p.kind == .essay { return (p, unread(key)) }
        for place in places.values.sorted(by: { $0.savedAt > $1.savedAt }) {
            guard place.progress < Self.finished, let p = essay(place.url) else { continue }
            return (p, place)
        }
        return nil
    }

    /// What Home's strip shows: the essay to go on with, or the next one to read.
    public struct Strip: Sendable, Equatable {
        public var piece: Piece
        public var progress: Double
        /// Not opened yet: the strip offers it.
        public var isNext: Bool
    }

    /// Never empty (the owner's rule). A first launch offers the first essay of the site's order.
    public func strip(router: LinkRouter) -> Strip? {
        if let c = continueReading(router: router) { return Strip(piece: c.piece, progress: c.place.progress, isNext: false) }
        let essays = router.index.pieces.filter { $0.kind == .essay && $0.status.isShown }
        func key(_ p: Piece) -> String { SiteURL.key(p.url) }
        // After the essay finished last, then round to the first.
        let last = (read ?? [:]).filter(\.value.finished).max { $0.value.at != $1.value.at ? $0.value.at < $1.value.at : $0.key < $1.key }
        let from = last.flatMap { l in essays.firstIndex { key($0) == l.key } }.map { $0 + 1 } ?? 0
        let order = essays[min(from, essays.count)...] + essays[..<min(from, essays.count)]
        if let p = order.first(where: { places[key($0)] == nil && read?[key($0)] == nil && seen?.contains(key($0)) != true }) {
            return Strip(piece: p, progress: 0, isNext: true)
        }
        // Every essay has been opened: one only glanced at.
        guard let p = order.first(where: { read?[key($0)]?.finished != true && (places[key($0)]?.progress ?? 0) < Self.finished }) else {
            // Every essay is finished: round again, from the one after the last.
            return order.first.map { Strip(piece: $0, progress: 0, isNext: true) }
        }
        return Strip(piece: p, progress: places[key(p)]?.progress ?? 0, isNext: false)
    }

    /// After a new index: places of withdrawn or vanished pieces go; moved pieces take their place
    /// under the new address.
    public mutating func reconcile(router: LinkRouter) {
        var next: [String: ReadingPlace] = [:]
        for (_, place) in places {
            guard let p = router.piece(forKey: place.url), p.status != .withdrawn else { continue }
            var moved = place
            moved.url = SiteURL.key(p.url)
            if let existing = next[moved.url], existing.savedAt > moved.savedAt { continue }
            next[moved.url] = moved
        }
        if let key = openedURL {
            openedURL = router.piece(forKey: key).flatMap { $0.status.isShown ? SiteURL.key($0.url) : nil }
        }
        var kept: [String: Reading] = [:]
        for (key, r) in read ?? [:] {
            guard let p = router.piece(forKey: key), p.status != .withdrawn else { continue }
            let now = SiteURL.key(p.url)
            if let existing = kept[now], existing.at > r.at { continue }
            kept[now] = r
        }
        read = kept.isEmpty ? nil : kept
        seen = seen.map { Set($0.compactMap { router.piece(forKey: $0).map { SiteURL.key($0.url) } }) }
        if let v = visit { visit?.url = router.piece(forKey: v.url).map { SiteURL.key($0.url) } ?? v.url }
        places = next
    }
}
