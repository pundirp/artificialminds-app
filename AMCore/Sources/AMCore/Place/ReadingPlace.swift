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
    /// Where the reading line sits within the block, 0 to 1.
    public var fraction: Double
    /// How far through the page, 0 to 1, for the progress line and Continue reading.
    public var progress: Double
    /// In an appendix or the sources: the saved place is left alone (bridge `place.inBack`).
    public var inBack: Bool
    /// The Canon's Next 50 subset. Missing in older places and for All 50.
    public var canonFilter: String?
    public var canonBook: CanonBookPlace?
    public var savedAt: Date

    public init(url: String, pageHash: String?, key: String, path: [Int], quote: String, headingID: String?,
                fraction: Double, progress: Double, inBack: Bool = false, savedAt: Date, canonFilter: String? = nil) {
        self.url = url; self.pageHash = pageHash; self.key = key; self.path = path; self.quote = quote
        self.headingID = headingID; self.fraction = min(1, max(0, fraction)); self.progress = min(1, max(0, progress))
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
    case heading(String)
    case top

    public static func ladder(for place: ReadingPlace, currentPageHash: String?) -> [RestoreStep] {
        var steps: [RestoreStep] = []
        if let a = place.pageHash, let b = currentPageHash, a == b, !place.path.isEmpty {
            steps.append(.path(place.path, fraction: place.fraction))
        }
        steps.append(.key(place.key, fraction: place.fraction))
        if !place.quote.isEmpty { steps.append(.quote(place.quote, fraction: place.fraction)) }
        if let h = place.headingID, !h.isEmpty { steps.append(.heading(h)) }
        steps.append(.top)
        return steps
    }

    /// When to apply the ladder again after a load or a change of size, unless the reader has scrolled.
    public static let reapplyAfterMilliseconds = [60, 200, 500]
}

/// Places kept on the device, and the Continue reading rule.
public struct PlaceBook: Codable, Sendable, Equatable {
    public var places: [String: ReadingPlace] = [:]
    // Opening a page changes recency without manufacturing a restore target.
    private var openedURL: String?
    public init() {}

    public mutating func opened(_ piece: Piece, at date: Date = Date()) {
        guard piece.kind == .essay, piece.status.isShown else { return }
        let key = SiteURL.key(piece.url)
        if places[key] != nil {
            places[key]?.savedAt = date
            openedURL = nil
        } else {
            openedURL = key
        }
    }

    /// A place is finished when the reader has passed this share of the page.
    public static let finished = 0.97

    public mutating func save(_ place: ReadingPlace) {
        if place.inBack, places[place.url] != nil { return }
        if openedURL == place.url { openedURL = nil }
        places[place.url] = place
    }

    public func place(for url: URL) -> ReadingPlace? { places[SiteURL.key(url)] }

    /// The essay last read and not finished, still live, after following moves. Experiments and
    /// the gallery are never "continued".
    public func continueReading(router: LinkRouter) -> (piece: Piece, place: ReadingPlace)? {
        if let key = openedURL, let p = router.piece(forKey: key), p.kind == .essay, p.status.isShown {
            return (p, ReadingPlace(url: key, pageHash: nil, key: "", path: [], quote: "",
                                    headingID: nil, fraction: 0, progress: 0, savedAt: .distantPast))
        }
        for place in places.values.sorted(by: { $0.savedAt > $1.savedAt }) {
            guard place.progress < Self.finished, let p = router.piece(forKey: place.url),
                  p.status.isShown, p.kind == .essay || { if case .unknown = p.kind { return true }; return false }() else { continue }
            return (p, place)
        }
        return nil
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
        places = next
    }
}
