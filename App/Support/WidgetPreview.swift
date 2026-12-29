import SwiftUI
import WidgetKit
import AMCore

/// Scratch, never merge: every poster in the widget's own view (Widget/TodayViews.swift), at any size, page after page.
/// `-duetSheet small:170x170`: a tap turns the page. The words at the foot say which posters stand here and how wide their titles are.
struct WidgetPreview: View {
    private struct Tile: Identifiable { var id: String; var entry: TodayEntry }
    @State private var page = 0
    private let kind: WidgetPosters.Kind, size: CGSize, ids: [String]

    init() {
        let a = ProcessInfo.processInfo.arguments
        let words = (a.firstIndex(of: "-duetSheet").map { a[$0 + 1] } ?? "small:170x170").split(separator: ":")
        kind = WidgetPosters.Kind(rawValue: String(words[0])) ?? .small
        let s = words[1].split(separator: "x").compactMap { Double($0) }
        size = CGSize(width: s[0], height: s[1])
        ids = (WidgetPosters.bundled?.pictures.keys).map { $0.sorted() } ?? []
    }

    private func tile(_ id: String) -> Tile? {
        guard let of = WidgetPosters.bundled?.pictures[id], let design = WidgetPosters.bundled?.design[kind] else { return nil }
        let poster = of[kind], image = WidgetData.image(poster)
        return Tile(id: id, entry: TodayEntry(date: Date(), title: of.title, poster: poster, design: design, image: image, words: nil, link: nil))
    }

    var body: some View {
        GeometryReader { g in
            let across = max(1, Int((g.size.width - 8) / (size.width + 10))), down = max(1, Int((g.size.height - 26) / (size.height + 18)))
            let per = across * down, pages = (ids.count + per - 1) / per
            let here = ids.dropFirst(page * per).prefix(per).compactMap(tile)
            VStack(alignment: .leading, spacing: 6) {
                ForEach(0..<down, id: \.self) { row in
                    HStack(alignment: .top, spacing: 10) {
                        ForEach(here.dropFirst(row * across).prefix(across)) { t in
                            let shape = RoundedRectangle(cornerRadius: 26, style: .continuous)
                            VStack(spacing: 1) {
                                TodayView(entry: t.entry).frame(width: size.width, height: size.height)
                                    .background(TodayView.gray).clipShape(shape).containerShape(shape)
                                Text(verbatim: t.id).font(.system(size: 8)).lineLimit(1).frame(width: size.width, height: 11)
                            }
                        }
                    }
                }
                Text(verbatim: "\(kind.rawValue) \(Int(size.width))x\(Int(size.height)) page \(page + 1) of \(pages) "
                     + here.map { "\($0.id)=\($0.entry.image == nil ? "NOPICTURE" : "")\(String(format: "%.3f", PosterWords.lineWidth($0.entry.poster?.lines ?? [])))" }.joined(separator: ",")
                     + (page + 1 >= pages ? " END" : ""))
                    .font(.system(size: 1)).opacity(0.01).accessibilityIdentifier("duet-sheet")
            }
            .padding(6)
            .contentShape(Rectangle())
            .frame(width: g.size.width, height: g.size.height, alignment: .topLeading)
            .contentShape(Rectangle())
            .onTapGesture { if page + 1 < pages { page += 1 } }
        }
        .background(Color(red: 0.60, green: 0.63, blue: 0.68).ignoresSafeArea())
    }
}
