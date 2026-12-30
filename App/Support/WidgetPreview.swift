import SwiftUI
import WidgetKit
import AMCore

/// UI tests only (`-uiTestingWidgets`): the Still Point widget's own view (Widget/TodayViews.swift) drawn at the sizes it
/// offers, on a home-screen grey, from the posters in the widget inside the app. A test here sees what the widget would show
/// and say, and no Home Screen is needed for it.
struct WidgetPreview: View {
    private struct Tile: Identifiable {
        var id: WidgetPosters.Kind
        var entry: TodayEntry
        var size: CGSize
    }
    @State private var tiles: [Tile] = []
    @State private var told = "not read"
    /// The extra-large one is for the iPad alone, and so are its posters.
    private var kinds: [WidgetPosters.Kind] {
        UIDevice.current.userInterfaceIdiom == .pad ? [.small, .medium, .large, .wide] : [.small, .medium, .large]
    }

    var body: some View {
        GeometryReader { g in
            ScrollView {
                VStack(spacing: 22) {
                    ForEach(tiles) { tile in
                        let shape = RoundedRectangle(cornerRadius: 26 * tile.size.width / design(tile.id).width, style: .continuous)
                        TodayView(entry: tile.entry)
                            .frame(width: tile.size.width, height: tile.size.height)
                            .background(TodayView.gray)
                            .clipShape(shape)
                            .containerShape(shape)
                            .accessibilityIdentifier("widget-\(tile.id.rawValue)")
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 24)
            }
            .task { read(room: g.size.width - 24) }
        }
        .background(Color(red: 0.88, green: 0.89, blue: 0.91).ignoresSafeArea())
        .overlay(alignment: .bottom) {
            Text(told)
                .font(.system(size: 1)).opacity(0.01)
                .accessibilityIdentifier("widget-bundle-only")
        }
    }

    private func design(_ kind: WidgetPosters.Kind) -> CGSize {
        let d = WidgetPosters.bundled?.design[kind].widget ?? [170, 170]
        return CGSize(width: d[0], height: d[1])
    }

    /// Reads with nothing kept and no App Group, as a widget does whose app was never opened, and writes down for the test:
    /// today's picture with its address, the picture of tomorrow, and the one that takes today's place when that has no poster.
    /// Then a widget is added for the first time, in the app's own folder: its first day, the day after, and what the list
    /// where people add widgets shows.
    private func read(room: Double) {
        SharedFolder.support = FileManager.default.temporaryDirectory.appendingPathComponent("widget-empty-\(UUID().uuidString)")
        defer { SharedFolder.support = AppPaths.support }
        tiles = kinds.compactMap { kind in
            let d = design(kind), k = min(1, room / d.width)
            let size = CGSize(width: d.width * k, height: d.height * k)
            return WidgetData.entries(kind, size: size, count: 1).first.map { Tile(id: kind, entry: $0, size: size) }
        }
        let small = design(.small), days = WidgetData.entries(.small, size: small)
        guard let first = days.first, let link = first.link, let id = link.fragment else { told = "no entry"; return }
        let without = WidgetData.entries(.small, size: small, count: 1, posters: WidgetPosters.bundledIDs?.subtracting([id])).first
        var says = tiles.map { "\($0.id.rawValue): \($0.entry.image == nil ? "no picture" : "picture \($0.entry.title)")" }
        says += ["address: \(link.absoluteString)", "tomorrow: \(days.dropFirst().first?.title ?? "")", "without its poster: \(without?.title ?? "")"]
        SharedFolder.support = AppPaths.support
        WidgetFirstDay.begin()
        let begun = WidgetData.entries(.small, size: small)
        says += ["first day: \(begun.first?.title ?? "")", "second day: \(begun.dropFirst().first?.title ?? "")",
                 "in the list: \(kinds.map { WidgetData.opening($0, size: design($0)).title }.joined(separator: ", "))"]
        let read = says
        Task.detached {
            let words = Self.words()
            await MainActor.run { told = (read + [words]).joined(separator: "\n") }
        }
    }

    /// The widget's sizes in points on iPhones, the Duo and iPads.
    nonisolated private static let sizes: [(WidgetPosters.Kind, [CGSize])] = [
        (.small, [141, 146, 158, 164.33, 170].map { CGSize(width: $0, height: $0) }),
        (.medium, [(305.5, 141), (319, 146), (334, 158), (349.67, 164.33), (378.5, 170)].map { CGSize(width: $0.0, height: $0.1) }),
        (.large, [(305.5, 305.5), (319, 318), (334, 354), (349.67, 365), (378.5, 378.5)].map { CGSize(width: $0.0, height: $0.1) }),
        (.wide, [(634.5, 305.5), (795, 378.5), (860, 411)].map { CGSize(width: $0.0, height: $0.1) }),
    ]

    /// The words as a clear or tinted Home Screen has them, of every picture at every size: has the picture of the words all the ink
    /// that the same words have in a picture with far more room, and does the ink stay on the poster?
    nonisolated private static func words() -> String {
        guard let posters = WidgetPosters.bundled, !posters.pictures.isEmpty else { return "words: none" }
        var missed = 0, cut: [String] = [], over: [String] = []
        for (kind, sizes) in Self.sizes {
            for size in sizes {
                for (id, of) in posters.pictures {
                    autoreleasepool {
                        let poster = of[kind], layout = WidgetData.layout(poster, design: posters.design[kind], size: size)
                        guard let ink = Self.ink(PosterWords.picture(poster, layout)), let all = Self.ink(PosterWords.picture(poster, layout, spare: 16)) else { missed += 1; return }
                        if ink.size != all.size { cut.append("\(id) \(kind.rawValue) \(size.width)") }
                        let frame = PosterWords.frame(poster, layout), left = layout.label.x + frame.minX + ink.minX, top = layout.label.y + frame.minY + ink.minY
                        if left < 0 || top < 0 || left + ink.width > layout.width || top + ink.height > layout.height { over.append("\(id) \(kind.rawValue) \(size.width)") }
                    }
                }
            }
        }
        return "words: \(missed) missed, \(cut.count) cut, \(over.count) off the poster \((cut + over).prefix(5).joined(separator: ", "))"
    }

    /// The part of a picture that has ink, in points.
    nonisolated private static func ink(_ picture: UIImage?) -> CGRect? {
        guard let picture, let image = picture.cgImage else { return nil }
        let w = image.width, h = image.height
        var alpha = [UInt8](repeating: 0, count: w * h)
        let drawn = alpha.withUnsafeMutableBytes { bytes -> Bool in
            guard let c = CGContext(data: bytes.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w,
                                    space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.alphaOnly.rawValue) else { return false }
            c.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
            return true
        }
        guard drawn else { return nil }
        var left = w, right = -1, top = h, bottom = -1
        alpha.withUnsafeBufferPointer { a in
            for y in 0..<h {
                for x in 0..<w where a[y * w + x] > 40 {
                    if x < left { left = x }
                    if x > right { right = x }
                    if y < top { top = y }
                    bottom = y
                }
            }
        }
        guard right >= 0 else { return nil }
        let s = picture.scale
        return CGRect(x: Double(left) / s, y: Double(top) / s, width: Double(right - left + 1) / s, height: Double(bottom - top + 1) / s)
    }
}
