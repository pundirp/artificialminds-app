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
        told = says.joined(separator: "\n")
    }
}
