import WidgetKit
import SwiftUI
import ImageIO
import AMCore

/// On the Mac (Catalyst) another of Apple's frameworks also has a type named Picture, so the plain name was ambiguous
/// there (Mac CI run 49212361665). This file is in both the app and the widget, so the name means AMCore's in both.
typealias Picture = AMCore.Picture

// Today's picture: the entry, what the widget reads and the view. Shared by the widget and, for its screenshots in
// the UI tests, the app (`-uiTestingWidgets`), so the pictures CI takes are of this very code.

struct TodayEntry: TimelineEntry {
    var date: Date
    var title: String
    var image: UIImage?
    var pictureSize: CGSize
    var focus: Picture.Focus?
    var link: URL?

    static let placeholder = TodayEntry(date: Date(), title: "", image: nil, pictureSize: CGSize(width: 4, height: 5), focus: nil, link: nil)
}

/// Reads what the app keeps in the App Group: the index and the small pictures. With nothing kept,
/// the copies bundled with the app (Starter/) answer, so the right picture shows with no connection
/// on every day the bundled list covers.
enum WidgetData {
    static let group = "group.org.artificial-minds.shared"

    /// The app's own folder, when the app draws the widget's preview (an unsigned simulator build has no App Group).
    nonisolated(unsafe) static var supportOverride: URL?

    static var support: URL? {
        if let o = supportOverride { return o }
        return FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group)?
            .appendingPathComponent("Library/Application Support/ArtificialMinds", isDirectory: true)
    }

    static func index() -> ContentIndex? {
        if let s = support, let d = try? Data(contentsOf: s.appendingPathComponent("index/index.json")),
           let i = try? IndexDecoder.decode(d) { return i }
        if let u = Bundle.main.url(forResource: "app", withExtension: "json", subdirectory: "Starter"),
           let d = try? Data(contentsOf: u) { return try? IndexDecoder.decode(d) }
        return nil
    }

    /// The picture's small copy from what the app keeps; while the website's small sizes are missing, the original
    /// file the app keeps in their place, cut down to 700 px as it is read so the widget stays well inside its
    /// memory limit. Then the bundled copy, if the build has one.
    static func image(for p: Picture) -> UIImage? {
        if let s = support {
            let ledger = Ledger.load(from: s.appendingPathComponent("ledger.json"))
            for u in [p.smallFile, p.file] {
                if let h = ledger.files[SiteURL.key(u)] {
                    let f = s.appendingPathComponent("store/files/\(h)")
                    if let img = downsampled(f, maxPixels: 700) { return img }
                }
            }
        }
        // The small copy bundled with the app and the widget (Starter/files, named in its manifest by address): the
        // picture shows before the app has kept anything, and in a build without the App Group (blind C retest
        // R2-C-12: a blank tile; the old look-up asked for Starter/pictures, which no build has).
        if let name = bundledNames[SiteURL.key(p.smallFile)] ?? bundledNames[SiteURL.key(p.file)],
           let dir = Bundle.main.url(forResource: "files", withExtension: nil, subdirectory: "Starter") {
            return downsampled(dir.appendingPathComponent(name), maxPixels: 700)
        }
        return nil
    }

    /// Starter/files/manifest.json: address to file name, keyed as the store keys addresses.
    static let bundledNames: [String: String] = {
        guard let dir = Bundle.main.url(forResource: "files", withExtension: nil, subdirectory: "Starter"),
              let d = try? Data(contentsOf: dir.appendingPathComponent("manifest.json")),
              let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any],
              let files = o["files"] as? [String: String] else { return [:] }
        var out: [String: String] = [:]
        for (address, name) in files { if let u = URL(string: address) { out[SiteURL.key(u)] = name } }
        return out
    }()

    static func downsampled(_ url: URL, maxPixels: Int) -> UIImage? {
        guard let src = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        let opts: [CFString: Any] = [kCGImageSourceCreateThumbnailFromImageAlways: true,
                                     kCGImageSourceThumbnailMaxPixelSize: maxPixels,
                                     kCGImageSourceCreateThumbnailWithTransform: true]
        return CGImageSourceCreateThumbnailAtIndex(src, 0, opts as CFDictionary).map { UIImage(cgImage: $0) }
    }

    static func entries(count: Int) -> [TodayEntry] {
        guard let index = index() else { return [] }
        let byID = Dictionary(index.pictures.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        var last: TodayEntry?
        return TodaysPicture.timeline(index: index, count: count).compactMap { e in
            guard let p = byID[e.pictureID] else { return last.map { var x = $0; x.date = e.date; return x } }
            let img = image(for: p)
            // A picture whose file the widget lacks: the last picture shown, with no message.
            if img == nil, var l = last { l.date = e.date; return l }
            let entry = TodayEntry(date: e.date, title: p.title, image: img, pictureSize: CGSize(width: p.width, height: p.height),
                                   focus: p.focus, link: p.url)
            last = entry
            return entry
        }
    }
}

struct TodayView: View {
    @Environment(\.widgetFamily) private var systemFamily
    #if targetEnvironment(macCatalyst)
    /// False on the Mac's desktop while another window is in front: the system takes the container's white away and
    /// draws the widget dimmed over the wallpaper, so the view's own white goes too, or it would stand as a bright plate.
    /// UNCHECKED (Mac): not built, and not yet seen on a Mac desktop.
    @Environment(\.showsWidgetContainerBackground) private var showsBackground
    #endif
    var entry: TodayEntry
    /// Set only by the app's preview of the widget (the environment's family cannot be set outside WidgetKit).
    var familyOverride: WidgetFamily? = nil
    private var family: WidgetFamily { familyOverride ?? systemFamily }

    var body: some View {
        GeometryReader { g in
            let fit = WidgetFit.fit(pictureWidth: entry.pictureSize.width, pictureHeight: entry.pictureSize.height,
                                    boxWidth: g.size.width, boxHeight: g.size.height, focus: entry.focus)
            ZStack {
                #if targetEnvironment(macCatalyst)
                if showsBackground { Color.white }
                #else
                Color.white
                #endif
                if let image = entry.image {
                    switch fit {
                    case .fill(_, let ox, let oy):
                        // Cut about the focus point: scale to cover, then move the visible part's origin to the corner.
                        let scale = max(g.size.width / entry.pictureSize.width, g.size.height / entry.pictureSize.height)
                        let w = entry.pictureSize.width * scale, h = entry.pictureSize.height * scale
                        Image(uiImage: image)
                            .resizable()
                            .widgetAccentedRenderingMode(.fullColor)   // a gallery picture keeps its colours
                            .frame(width: w, height: h)
                            .offset(x: -ox * w, y: -oy * h)
                            .frame(width: g.size.width, height: g.size.height, alignment: .topLeading)
                            .clipped()
                    case .whole:
                        // The title is written only into white the picture leaves (medium only, choice 1).
                        if family == .systemMedium && !entry.title.isEmpty {
                            HStack(spacing: 12) {
                                Image(uiImage: image).resizable().widgetAccentedRenderingMode(.fullColor).aspectRatio(contentMode: .fit)
                                Text("\u{201C}\(entry.title)\u{201D}")
                                    .font(.custom("Iowan Old Style", size: 15).italic())
                                    .foregroundStyle(Color(red: 0.067, green: 0.067, blue: 0.067))
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(.trailing, 16)
                            }
                        } else {
                            Image(uiImage: image).resizable().widgetAccentedRenderingMode(.fullColor).aspectRatio(contentMode: .fit)
                        }
                    }
                } else {
                    // Placeholder: a plain warm grey shape, no logo, no words (decision 12).
                    Color(red: 0.93, green: 0.92, blue: 0.90)
                }
            }
        }
        .accessibilityElement()
        .accessibilityLabel(entry.title.isEmpty ? Text(Words.todaysPicture) : Text("\(Words.todaysPicture): \(entry.title)"))
    }
}
