import Foundation

/// The finished posters of the Still Point widget (WidgetPosters/, Widget/README.md): the words of each poster, their
/// places, and how they come to stand on a widget of any size. The pictures themselves are in the widget's asset catalog.
///
/// All places and sizes in posters.json are points on the poster of the design size. The rule that carries them to another
/// size is the one of `layout` in the designer's tools/phone.py, and WidgetPostersTests holds the two together.
public struct WidgetPosters: Decodable, Sendable {
    /// The names in the files. `wide` is the extra-large widget of the iPad.
    public enum Kind: String, CaseIterable, Sendable {
        case small, medium, large, wide

        /// How many days are handed to the system at a time. A large or a wide poster takes 4.5 MB as it is drawn, and the
        /// system ends a widget that needs more than 30.
        public var days: Int { self == .small || self == .medium ? 7 : 3 }
    }

    public struct Design: Decodable, Sendable, Equatable {
        /// The widget and the poster inside its border, width and height.
        public var widget: [Double], poster: [Double]
        public var border: Double
        public init(widget: [Double], poster: [Double], border: Double) { self.widget = widget; self.poster = poster; self.border = border }
    }

    public struct Poster: Decodable, Sendable, Equatable {
        public var file: String
        public var lines: [String]
        public var color: String
        /// The corner that the label belongs to: t, c or b, then l, c or r.
        public var at: String
        public var x: Double, y: Double, width: Double, room: Double
        public var titleSize: Double, titleLine: Double, stillPointSize: Double, stillPointLine: Double
        /// The edge that is never cut.
        public var hold: String
        public var align: String

        enum CodingKeys: String, CodingKey {
            case file, lines, color, at, x, y, width, room, hold, align
            case titleSize = "title_size", titleLine = "title_line", stillPointSize = "still_point_size", stillPointLine = "still_point_line"
        }

        /// The name of the picture in the asset catalog (tools/widget-posters.py).
        public var asset: String { file.hasSuffix(".jpg") ? String(file.dropLast(4)) : file }
    }

    public struct Entry: Decodable, Sendable, Equatable {
        public var title: String
        public var small: Poster, medium: Poster, large: Poster, wide: Poster

        public subscript(kind: Kind) -> Poster {
            switch kind {
            case .small: small
            case .medium: medium
            case .large: large
            case .wide: wide
            }
        }
    }

    public struct Designs: Decodable, Sendable {
        public var small: Design, medium: Design, large: Design, wide: Design

        public subscript(kind: Kind) -> Design {
            switch kind {
            case .small: small
            case .medium: medium
            case .large: large
            case .wide: wide
            }
        }
    }

    public var design: Designs
    public var pictures: [String: Entry]

    // MARK: What the build carries

    /// The bundle that holds the posters: the widget's own, and for the app the widget inside it.
    public static let home: Bundle? = {
        if Bundle.main.url(forResource: "posters", withExtension: "json") != nil { return .main }
        return Bundle.main.builtInPlugInsURL.flatMap { Bundle(url: $0.appendingPathComponent("TodaysPictureWidget.appex")) }
    }()

    private static func file() -> Data? {
        home?.url(forResource: "posters", withExtension: "json").flatMap { try? Data(contentsOf: $0) }
    }

    /// The posters of this build. None in a unit test.
    public static let bundled: WidgetPosters? = file().flatMap { try? JSONDecoder().decode(WidgetPosters.self, from: $0) }

    /// The ids of the pictures that have posters. The app asks for these alone, so it reads no more of the file. None (nil) when
    /// the build has no posters: then every picture may be the day's.
    public static let bundledIDs: Set<String>? = {
        struct Order: Decodable { var order: [String] }
        return file().flatMap { try? JSONDecoder().decode(Order.self, from: $0) }.map { Set($0.order) }
    }()
}

/// Where everything stands on a widget of one size, in points. The widget's border is around the poster, and all places but
/// `border` are on the poster, from its top left corner.
public struct PosterLayout: Sendable, Equatable {
    public struct Box: Sendable, Equatable {
        public var x: Double, y: Double, width: Double, height: Double
        public init(x: Double, y: Double, width: Double, height: Double) { self.x = x; self.y = y; self.width = width; self.height = height }
    }

    /// The widget's width against the design's.
    public var scale: Double
    public var border: Double
    public var width: Double, height: Double
    /// The picture file. It covers the poster, and what is over at the sides is cut.
    public var picture: Box
    public var label: Box
    public var titleSize: Double, titleLine: Double, stillPointSize: Double, stillPointLine: Double

    /// No letter is smaller than this, unless a title would not fit its room.
    public static let smallestLetters = 11.0

    /// `lineWidth`: the width of the title's widest line at a size of one point.
    public init(_ p: WidgetPosters.Poster, design d: WidgetPosters.Design, widgetWidth: Double, widgetHeight: Double, lineWidth: Double) {
        let k = widgetWidth / d.widget[0]
        scale = k
        border = d.border * k
        width = widgetWidth - 2 * border
        height = widgetHeight - 2 * border
        let designWidth = d.poster[0], designHeight = d.poster[1]

        let cover = max(width / designWidth, height / designHeight)
        let pw = designWidth * cover, ph = designHeight * cover
        let across = p.hold == "left" ? 0 : p.hold == "right" ? 1 : 0.5
        let down = p.hold == "top" ? 0 : p.hold == "bottom" ? 1 : 0.5
        picture = Box(x: (width - pw) * across, y: (height - ph) * down, width: pw, height: ph)

        let title = max(Self.smallestLetters, p.titleSize * k)
        stillPointSize = max(Self.smallestLetters, p.stillPointSize * k)
        titleLine = max(p.titleLine * k, 1.1 * title)
        stillPointLine = max(p.stillPointLine * k, 1.1 * stillPointSize)
        let longest = lineWidth * title
        titleSize = longest > 0 ? title * min(1, p.room * k / longest) : title

        // One point stands between the title and "Still Point", at every size.
        let lines = Double(p.lines.count)
        let labelHeight = lines * titleLine + 1 + stillPointLine
        let designLabel = lines * p.titleLine + 1 + p.stillPointLine
        let x: Double, y: Double
        switch p.at.first {
        case "t": y = p.y * k
        case "b": y = height - (designHeight - p.y - designLabel) * k - labelHeight
        default: y = (p.y + designLabel / 2) * k + (height - designHeight * k) / 2 - labelHeight / 2
        }
        switch p.at.last {
        case "l": x = p.x * k
        case "r": x = width - (designWidth - p.x) * k
        default: x = p.x * k + (width - designWidth * k) / 2
        }
        label = Box(x: x, y: y, width: p.width * k, height: labelHeight)
    }
}
