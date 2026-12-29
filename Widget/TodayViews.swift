import WidgetKit
import SwiftUI
import AMCore

// The Still Point widget: the entry, what the widget reads and the view. Shared by the widget and, for its screenshots in
// the UI tests, the app (`-uiTestingWidgets`), so the pictures CI takes are of this very code. Widget/README.md says where
// the posters come from.

struct TodayEntry: TimelineEntry {
    var date: Date
    /// The title as it stands on the poster.
    var title = ""
    var poster: WidgetPosters.Poster?
    var design: WidgetPosters.Design?
    var image: UIImage?
    /// The words as a picture, for a clear or tinted Home Screen: there the system turns text white.
    var words: UIImage?
    var link: URL?

    static let placeholder = TodayEntry(date: Date())
}

/// Reads the index that the app keeps in the folder it shares with the widget, and the posters that the build carries. With
/// nothing kept, the index bundled with the widget answers. The posters need no connection.
enum WidgetData {
    static func index() -> ContentIndex? {
        if let s = SharedFolder.support, let d = try? Data(contentsOf: s.appendingPathComponent("index/index.json")),
           let i = try? IndexDecoder.decode(d) { return i }
        // The widget carries app.json alone. The app, for its preview, has it in Starter/.
        for folder in [nil, "Starter"] {
            if let u = Bundle.main.url(forResource: "app", withExtension: "json", subdirectory: folder),
               let d = try? Data(contentsOf: u), let i = try? IndexDecoder.decode(d) { return i }
        }
        return nil
    }

    static func kind(_ family: WidgetFamily) -> WidgetPosters.Kind {
        switch family {
        case .systemMedium: .medium
        case .systemLarge: .large
        case .systemExtraLarge: .wide
        default: .small
        }
    }

    /// A finished poster at its full size, as its file is. The system decodes it when it draws it.
    static func image(_ poster: WidgetPosters.Poster) -> UIImage? {
        guard let home = WidgetPosters.home else { return nil }
        return NSDataAsset(name: poster.asset, bundle: home).flatMap { UIImage(data: $0.data) }
    }

    /// The next days for a widget of this size in points: seven, or three for the large ones. `posters`: the pictures that
    /// have posters, and the preview leaves one out.
    static func entries(_ kind: WidgetPosters.Kind, size: CGSize, count: Int? = nil, posters ids: Set<String>? = WidgetPosters.bundledIDs) -> [TodayEntry] {
        guard let index = index() else { return [] }
        let links = Dictionary(index.pictures.compactMap { p in p.url.map { (p.id, $0) } }, uniquingKeysWith: { a, _ in a })
        var last: TodayEntry?
        return TodaysPicture.timeline(index: index, count: count ?? kind.days, posters: ids).map { day in
            guard let entry = entry(day.pictureID, kind, size: size, date: day.date, link: links[day.pictureID]) else { return kept(last, on: day.date) }
            last = entry
            return entry
        }
    }

    /// What stands in the list where people add widgets, and where the system waits for the first days: Before It Falls. When
    /// that has left the gallery, today's picture.
    static func opening(_ kind: WidgetPosters.Kind, size: CGSize) -> TodayEntry {
        let picture = index().flatMap { TodaysPicture.openingPicture(index: $0) }
        return picture.flatMap { entry($0.id, kind, size: size, date: Date(), link: $0.url) } ?? entries(kind, size: size, count: 1).first ?? .placeholder
    }

    private static func entry(_ id: String, _ kind: WidgetPosters.Kind, size: CGSize, date: Date, link: URL?) -> TodayEntry? {
        guard let posters = WidgetPosters.bundled, let of = posters.pictures[id] else { return nil }
        // The wide posters are for the iPad alone, and an iPhone's download leaves them out. Where the size is asked for all
        // the same, the medium one, which has nearly the same shape, stands in.
        let tries: [WidgetPosters.Kind] = kind == .wide ? [.wide, .medium] : [kind]
        for kind in tries {
            guard let image = image(of[kind]) else { continue }
            let poster = of[kind], design = posters.design[kind]
            return TodayEntry(date: date, title: of.title, poster: poster, design: design, image: image,
                              words: PosterWords.picture(poster, layout(poster, design: design, size: size)), link: link)
        }
        return nil
    }

    /// A day whose file cannot be read keeps the picture before it, so the widget is not empty.
    private static func kept(_ last: TodayEntry?, on date: Date) -> TodayEntry {
        var entry = last ?? .placeholder
        entry.date = date
        return entry
    }

    static func layout(_ poster: WidgetPosters.Poster, design: WidgetPosters.Design, size: CGSize) -> PosterLayout {
        PosterLayout(poster, design: design, widgetWidth: size.width, widgetHeight: size.height, lineWidth: PosterWords.lineWidth(poster.lines))
    }
}

/// The label on the poster: the title, line by line, and "Still Point" under it.
struct PosterWords: View {
    static let face = "Iowan Old Style"
    var poster: WidgetPosters.Poster
    var layout: PosterLayout

    /// The width of the widest line at a size of one point.
    nonisolated static func lineWidth(_ lines: [String]) -> Double {
        lines.map { ($0 as NSString).size(withAttributes: [.font: letters(100)]).width / 100 }.max() ?? 0
    }

    nonisolated private static func letters(_ size: Double) -> UIFont { UIFont(name: "IowanOldStyle-Roman", size: size) ?? .systemFont(ofSize: size) }

    /// Where the picture of the label stands, from the label's own corner. Letters may run over the label (on an iPad mini they are
    /// larger than its width allows), and a picture cuts what is outside it. So it is as wide as its widest line, and has some
    /// points more on each side for a letter that leans out.
    nonisolated static func frame(_ poster: WidgetPosters.Poster, _ layout: PosterLayout, spare: Double = 4) -> CGRect {
        if spare == 4 { return CGRect(x: 0, y: 0, width: layout.label.width, height: layout.label.height) }        // as it was
        let longest = max(lineWidth(poster.lines) * layout.titleSize, lineWidth([Words.stillPoint]) * layout.stillPointSize * 1.1)
        let width = max(layout.label.width, longest).rounded(.up), height = layout.label.height.rounded(.up)
        return CGRect(x: poster.align == "center" ? (layout.label.width - width) / 2 : 0, y: 0, width: width, height: height)
            .insetBy(dx: -spare, dy: -spare)
    }

    /// The same label as a picture, each line in the middle of its height as in `body`. The widget's provider makes it away from
    /// the main thread, where a view cannot be drawn.
    nonisolated static func picture(_ poster: WidgetPosters.Poster, _ layout: PosterLayout, spare: Double = 4) -> UIImage? {
        let frame = Self.frame(poster, layout, spare: spare)
        guard layout.label.width > 0, layout.label.height > 0 else { return nil }
        let format = UIGraphicsImageRendererFormat()
        format.scale = 3
        format.opaque = false
        let color = UIColor(Color(poster: poster.color))
        return UIGraphicsImageRenderer(size: frame.size, format: format).image { _ in
            func write(_ line: String, _ letters: UIFont, tracking: Double, top: Double, height: Double) {
                let text = NSAttributedString(string: line, attributes: [.font: letters, .foregroundColor: color, .kern: tracking])
                let box = text.size()
                text.draw(at: CGPoint(x: (poster.align == "center" ? (layout.label.width - box.width) / 2 : 0) - frame.minX,
                                      y: top + (height - box.height) / 2 - frame.minY))
            }
            for (n, line) in poster.lines.enumerated() {
                write(line, Self.letters(layout.titleSize), tracking: 0, top: Double(n) * layout.titleLine, height: layout.titleLine)
            }
            write(Words.stillPoint, Self.letters(layout.stillPointSize), tracking: 0.02 * layout.stillPointSize,
                  top: Double(poster.lines.count) * layout.titleLine + 1, height: layout.stillPointLine)
        }
    }

    var body: some View {
        let centered = poster.align == "center"
        VStack(alignment: centered ? .center : .leading, spacing: 0) {
            ForEach(Array(poster.lines.enumerated()), id: \.offset) { _, line in
                Text(verbatim: line)
                    .font(.custom(Self.face, fixedSize: layout.titleSize))
                    .lineLimit(1).fixedSize()
                    .frame(height: layout.titleLine)
            }
            Text(verbatim: Words.stillPoint)
                .font(.custom(Self.face, fixedSize: layout.stillPointSize))
                .tracking(0.02 * layout.stillPointSize)
                .lineLimit(1).fixedSize()
                .frame(height: layout.stillPointLine)
                .padding(.top, 1)
        }
        .foregroundStyle(Color(poster: poster.color))
        .frame(width: layout.label.width, height: layout.label.height, alignment: centered ? .top : .topLeading)
    }
}

struct TodayView: View {
    /// The gray of the border: `border_color` in posters.json.
    static let gray = Color(poster: "#d3d5d7")
    @Environment(\.widgetRenderingMode) private var mode
    var entry: TodayEntry

    var body: some View {
        GeometryReader { g in
            if let poster = entry.poster, let design = entry.design, let image = entry.image {
                let layout = WidgetData.layout(poster, design: design, size: g.size)
                ZStack(alignment: .topLeading) {
                    shadow
                    picture(image, layout)
                    words(poster, layout)
                        .offset(x: layout.label.x, y: layout.label.y)
                }
                .frame(width: layout.width, height: layout.height, alignment: .topLeading)
                .padding(layout.border)
            } else {
                // When there is nothing to read at all: a plain shape, no logo, no words (decision 12). On a clear or
                // tinted Home Screen it would be a white block, so there it is faint.
                ContainerRelativeShape().fill(Color(red: 0.93, green: 0.92, blue: 0.90).opacity(mode == .accented ? 0.15 : 1)).padding(7)
            }
        }
        .accessibilityElement()
        .accessibilityLabel(entry.title.isEmpty ? Text(Words.todaysPicture) : Text("\(Words.todaysPicture): \(entry.title)"))
    }

    /// One shadow, of two parts, each with its own shape under the poster. It is made of a black picture: on a clear or tinted
    /// Home Screen the system turns a shape's shadow white, and a picture keeps its color.
    private var shadow: some View {
        ZStack {
            shade(0.60, blur: 3.5, down: 2)
            shade(0.70, blur: 1, down: 1)
        }
    }

    private func shade(_ opacity: Double, blur: Double, down: Double) -> some View {
        Image(uiImage: Self.black)
            .resizable()
            .widgetAccentedRenderingMode(.fullColor)
            .clipShape(ContainerRelativeShape())
            .opacity(opacity)
            .blur(radius: blur)
            .offset(y: down)
    }

    private static let black = UIGraphicsImageRenderer(size: CGSize(width: 1, height: 1)).image { c in
        UIColor.black.setFill()
        c.fill(CGRect(x: 0, y: 0, width: 1, height: 1))
    }

    private func picture(_ image: UIImage, _ layout: PosterLayout) -> some View {
        Image(uiImage: image)
            .resizable()
            .widgetAccentedRenderingMode(.fullColor)   // a gallery picture keeps its colours
            .frame(width: layout.picture.width, height: layout.picture.height)
            .offset(x: layout.picture.x, y: layout.picture.y)
            .frame(width: layout.width, height: layout.height, alignment: .topLeading)
            .clipShape(ContainerRelativeShape())
    }

    @ViewBuilder private func words(_ poster: WidgetPosters.Poster, _ layout: PosterLayout) -> some View {
        if mode == .accented, let words = entry.words {
            let frame = PosterWords.frame(poster, layout)
            Image(uiImage: words)
                .resizable()
                .widgetAccentedRenderingMode(.fullColor)
                .frame(width: frame.width, height: frame.height)
                .offset(x: frame.minX, y: frame.minY)
        } else {
            PosterWords(poster: poster, layout: layout)
        }
    }
}

extension Color {
    /// A color as posters.json writes it, "#e6a94f".
    init(poster hex: String) {
        let n = UInt32(hex.dropFirst(), radix: 16) ?? 0
        self.init(.sRGB, red: Double(n >> 16 & 0xff) / 255, green: Double(n >> 8 & 0xff) / 255, blue: Double(n & 0xff) / 255)
    }
}
