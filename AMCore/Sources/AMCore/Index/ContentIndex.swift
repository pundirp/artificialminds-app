import Foundation

/// The website's one index, `https://artificial-minds.org/app.json`, decoded.
///
/// The contract (plan section 3, website notes w6): `schema` is 1 and fields are only ever added.
/// So the app ignores every field and kind it does not know, keeps a piece whose optional parts are
/// malformed, and drops only a piece that lacks what it cannot be shown without (id, kind, address,
/// title). A breaking change would come as a second file (`app-v2.json`); a file at this address
/// that says it is a newer major schema is refused and the last good copy is kept.
public struct ContentIndex: Sendable, Equatable {
    /// The major schema this build reads.
    public static let supportedSchema = 1
    /// The only host the app treats as its own.
    public static let siteHost = "artificial-minds.org"

    public var schema: Int
    public var generated: String?
    public var site: URL
    /// Every piece as published, in the website's order, including held and withdrawn ones,
    /// so the app can remove withdrawn ones from its store, Spotlight and Continue reading.
    public var pieces: [Piece]
    public var moved: [Move]
    public var gallery: GalleryData?
    public var pictures: [Picture]
    public var retired: [RetiredPicture]
    /// Today's picture order (outside/NOTES.md). Not in schema 1 yet; nil until the website adds it.
    public var rotation: Rotation?
    /// Home's heading and introduction (mock README, "What Home needs"). Not published yet.
    public var home: HomeCopy?
    /// Schema 1.1, optional: other files with their hashes, by address (Contract/app-json-v1.md, section 3a). About,
    /// the privacy policy, and any picture, style sheet or font a page or a screen loads. The app's copy of a file
    /// listed here is replaced when the hash changes, as a piece's page is. A build that predates 1.1 ignores it.
    public var files: [FileRef]
    /// What was skipped or repaired while reading the file, for the debug log and the tests.
    public var warnings: [String]

    public init(schema: Int = 1, generated: String? = nil, site: URL, pieces: [Piece], moved: [Move] = [],
                gallery: GalleryData? = nil, pictures: [Picture] = [], retired: [RetiredPicture] = [],
                rotation: Rotation? = nil, home: HomeCopy? = nil, files: [FileRef] = [], warnings: [String] = []) {
        self.schema = schema; self.generated = generated; self.site = site; self.pieces = pieces
        self.moved = moved; self.gallery = gallery; self.pictures = pictures; self.retired = retired
        self.rotation = rotation; self.home = home; self.files = files; self.warnings = warnings
    }
}

// MARK: - Pieces

public enum PieceKind: Sendable, Equatable, Hashable {
    case essay, experiment, gallery
    case unknown(String)

    public init(_ raw: String) {
        switch raw {
        case "essay": self = .essay
        case "experiment": self = .experiment
        case "gallery": self = .gallery
        default: self = .unknown(raw)
        }
    }

    public var raw: String {
        switch self {
        case .essay: return "essay"
        case .experiment: return "experiment"
        case .gallery: return "gallery"
        case .unknown(let s): return s
        }
    }
}

public enum PieceStatus: Sendable, Equatable, Hashable {
    case live, held, withdrawn
    case unknown(String)

    public init(_ raw: String?) {
        switch raw {
        case nil, "live": self = .live
        case "held": self = .held
        case "withdrawn": self = .withdrawn
        case let other?: self = .unknown(other)
        }
    }

    /// Shown in the app. An unknown status is not shown: hiding a piece by mistake is undone by
    /// the next publish, showing one by mistake cannot be undone on a reader's phone.
    public var isShown: Bool { self == .live }
}

/// A date as the website writes it: a year, a month ("2026-09") or a day ("2026-12-02").
public struct PieceDate: Sendable, Equatable, Hashable, Comparable, CustomStringConvertible {
    public enum Precision: Int, Sendable { case year = 1, month = 2, day = 3 }
    public var year: Int
    public var month: Int
    public var day: Int
    public var precision: Precision

    public init(year: Int, month: Int = 1, day: Int = 1, precision: Precision = .day) {
        self.year = year; self.month = month; self.day = day; self.precision = precision
    }

    /// Reads "YYYY", "YYYY-MM", "YYYY-MM-DD" and any longer ISO text starting with a day.
    public init?(_ text: String) {
        let head = text.prefix(10)
        let parts = head.split(separator: "-", omittingEmptySubsequences: false)
        // ASCII digits only: Int() alone would read "+026" as the year 26 and "+1" as January.
        func number(_ s: Substring, digits: Int) -> Int? {
            guard s.utf8.count == digits, s.utf8.allSatisfy({ (48...57).contains($0) }) else { return nil }
            return Int(s)
        }
        guard let first = parts.first, let y = number(first, digits: 4) else { return nil }
        year = y; month = 1; day = 1; precision = .year
        if parts.count >= 2 {
            guard let m = number(parts[1], digits: 2), (1...12).contains(m) else { return nil }
            month = m; precision = .month
        }
        if parts.count >= 3 {
            guard let d = number(parts[2], digits: 2), (1...31).contains(d) else { return nil }
            day = d; precision = .day
        }
    }

    public static func < (a: PieceDate, b: PieceDate) -> Bool {
        (a.year, a.month, a.day) < (b.year, b.month, b.day)
    }

    public var description: String {
        switch precision {
        case .year: return String(format: "%04d", year)
        case .month: return String(format: "%04d-%02d", year, month)
        case .day: return String(format: "%04d-%02d-%02d", year, month, day)
        }
    }
}

public struct ImageRef: Sendable, Equatable, Hashable {
    public var url: URL
    public var width: Int?
    public var height: Int?
    public var alt: String
    /// The card's line under the title (Home, Spotlight). Absent on share pictures.
    public var line: String?

    public init(url: URL, width: Int? = nil, height: Int? = nil, alt: String = "", line: String? = nil) {
        self.url = url; self.width = width; self.height = height; self.alt = alt; self.line = line
    }

    public var aspect: Double? {
        guard let w = width, let h = height, w > 0, h > 0 else { return nil }
        return Double(w) / Double(h)
    }
}

public struct Chapter: Sendable, Equatable, Hashable {
    public var num: String?
    public var title: String
    public var id: String
    /// Its numbered sections, as the page's own Contents has them under it (`sections`: "1.1", "1.2"). None in an index that does not say.
    public var sections: [Chapter] = []

    /// It and its sections, in the page's order.
    public var withSections: [Chapter] { [self] + sections }
}

/// A file the page loads, with its hash and size (from the website's request log). Not in the
/// file yet (w6 notes: "No textMax, no files"); the store works without it.
public struct FileRef: Sendable, Equatable, Hashable {
    public var url: URL
    public var hash: String?
    public var bytes: Int?
}

public struct Piece: Sendable, Equatable, Identifiable {
    public var id: String
    public var kind: PieceKind
    public var url: URL
    public var title: String
    public var date: PieceDate?
    public var modified: PieceDate?
    public var description: String?
    public var subtitle: String?
    public var card: ImageRef?
    public var image: ImageRef?
    public var project: String?
    public var partOf: String?
    public var label: String?
    public var status: PieceStatus
    public var lang: String?
    public var hash: String?
    public var bytes: Int?
    public var chapters: [Chapter]
    public var appendix: [Chapter]
    public var experiments: [String]
    public var was: [URL]
    public var companion: Companion?
    public var files: [FileRef]
    public var text: FileRef?
    /// The largest text factor the page stays inside 320 CSS px at (1.00 to 2.00). Nil: 1.35,
    /// today's measured ceiling (plan section 3).
    public var textMax: Double?
    /// Minutes to read the piece, whole (`minutes`, 1 to 600). Not published yet: until it is, the app shows its own
    /// count of the bundled page (Starter/reading-minutes.json).
    public var minutes: Int? = nil

    /// A second page that belongs to the piece (the gallery's collection page).
    public struct Companion: Sendable, Equatable, Hashable {
        public var url: URL
        public var title: String?
        public var hash: String?
        public var bytes: Int?
    }

    public init(id: String, kind: PieceKind, url: URL, title: String, date: PieceDate? = nil,
                modified: PieceDate? = nil, description: String? = nil, subtitle: String? = nil,
                card: ImageRef? = nil, image: ImageRef? = nil, project: String? = nil, partOf: String? = nil,
                label: String? = nil, status: PieceStatus = .live, lang: String? = nil, hash: String? = nil,
                bytes: Int? = nil, chapters: [Chapter] = [], appendix: [Chapter] = [], experiments: [String] = [],
                was: [URL] = [], companion: Companion? = nil, files: [FileRef] = [], text: FileRef? = nil,
                textMax: Double? = nil) {
        self.id = id; self.kind = kind; self.url = url; self.title = title; self.date = date
        self.modified = modified; self.description = description; self.subtitle = subtitle; self.card = card
        self.image = image; self.project = project; self.partOf = partOf; self.label = label
        self.status = status; self.lang = lang; self.hash = hash; self.bytes = bytes; self.chapters = chapters
        self.appendix = appendix; self.experiments = experiments; self.was = was; self.companion = companion
        self.files = files; self.text = text; self.textMax = textMax
    }

    /// The picture a list or Spotlight shows: the card, or for an unknown kind the share picture.
    public var listPicture: ImageRef? { card ?? image }
    /// The line under the title.
    public var line: String? { card?.line ?? subtitle ?? description }
    /// The text factor ceiling to apply in the reader.
    public var textCeiling: Double { min(2.0, max(1.0, textMax ?? 1.35)) }
}

// MARK: - Pictures

public struct Picture: Sendable, Equatable, Identifiable {
    public struct Focus: Sendable, Equatable, Hashable { public var x: Double; public var y: Double }

    public var id: String
    public var title: String
    public var maker: String?
    public var note: String?
    public var file: URL
    public var width: Int
    public var height: Int
    /// Smaller copies by width (600, 1200), as published.
    public var sizes: [Int: URL]
    public var colour: String?
    /// The lasting address, `collection.html#<id>`.
    public var url: URL?
    public var was: [String]
    public var focus: Focus?
    public var added: PieceDate?
    public var retired: PieceDate?

    public init(id: String, title: String, maker: String? = nil, note: String? = nil, file: URL, width: Int,
                height: Int, sizes: [Int: URL] = [:], colour: String? = nil, url: URL? = nil, was: [String] = [],
                focus: Focus? = nil, added: PieceDate? = nil, retired: PieceDate? = nil) {
        self.id = id; self.title = title; self.maker = maker; self.note = note; self.file = file
        self.width = width; self.height = height; self.sizes = sizes; self.colour = colour; self.url = url
        self.was = was; self.focus = focus; self.added = added; self.retired = retired
    }

    /// The smallest published copy at least `width` pixels wide, else the full file.
    public func file(atLeast width: Int) -> URL {
        if let best = sizes.keys.sorted().first(where: { $0 >= width }), let u = sizes[best] { return u }
        return file
    }

    /// The small copy the app keeps for the gallery grid and the widget.
    public var smallFile: URL { sizes.keys.sorted().first.flatMap { sizes[$0] } ?? file }
    public var aspect: Double { width > 0 && height > 0 ? Double(width) / Double(height) : 1 }
}

public struct RetiredPicture: Sendable, Equatable, Hashable {
    public var id: String
    public var date: PieceDate?
}

public struct Rotation: Sendable, Equatable {
    public var start: PieceDate
    public var ids: [String]
    public init(start: PieceDate, ids: [String]) { self.start = start; self.ids = ids }
}

public struct Move: Sendable, Equatable, Hashable {
    public var old: URL
    public var new: URL
}

public struct GalleryData: Sendable, Equatable {
    public var url: URL
    public var data: URL?
    public var hash: String?
    public var bytes: Int?
}

public struct HomeCopy: Sendable, Equatable {
    public var heading: String
    public var intro: [String]
    public init(heading: String, intro: [String]) { self.heading = heading; self.intro = intro }

    /// The website's own words on its home page today (index.html), used until the index carries them.
    public static let fallback = HomeCopy(
        heading: "Getting to know the new artificial minds among us",
        intro: [
            "A machine can write a poem about rain without ever getting wet. For the first time, people share the world with new minds they built and still do not fully understand.",
            "Here are playful, shallow dives into deep topics, told through essays, stories and pictures, for anyone curious about how artificial minds work and what happens next. This space is for humans and AI both.",
        ])
}
