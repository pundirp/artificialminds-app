import SwiftUI
import AMCore

/// The Still Point Gallery tab, as the mock draws it: Today's picture at the top with its name, then "The
/// Collection" and every picture in rows in the curator's order, each row filling the width at one height, never
/// cropped; an even number of columns so the Duo's fold falls between two (mock round 8). Each picture carries its
/// model's name in its lower right corner, as the website's catalogue does.
struct GalleryView: View {
    @Environment(AppModel.self) private var model
    @State private var restored = false
    @State private var openedPicture: String?

    private func rowID(_ row: GalleryGrid.Row) -> String { "row-" + (row.pictureIDs.first ?? "") }

    var body: some View {
        let pictures = model.index?.pictures.filter { $0.retired == nil } ?? []
        let byID = Dictionary(pictures.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        let today = model.index.flatMap { TodaysPicture.today(index: $0) }
        // Width from a GeometryReader, not from state (see HomeView: that feedback hung the iPhone).
        GeometryReader { g in
            let side = CGFloat(Layout.side)
            let inner = max(100, g.size.width.rounded() - side * 2)
            let rows = GalleryGrid.rows(pictures, width: Double(inner), gap: 10)
            // The row that holds a picture: the viewer's last picture is where the gallery comes back to (C-21).
            let rowOf: (String?) -> String? = { id in
                guard let id, let k = rows.firstIndex(where: { $0.pictureIDs.contains(id) }) else { return nil }
                return rowID(rows[k])
            }
            ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Color.clear.frame(height: 0).id(BackToTop.anchor)
                    if let today {
                        TodayBlock(picture: today, width: inner)
                            .padding(.top, 20)
                    }
                    HStack(alignment: .firstTextBaseline) {
                        Text("The Collection")
                            .font(Theme.serif(24, relativeTo: .title2))
                            .foregroundStyle(Theme.ink)
                            .accessibilityAddTraits(.isHeader)
                        Spacer(minLength: 12)
                        SmallCapsLabel(text: "All \(pictures.count) AI artworks")
                    }
                    .padding(.top, 28)
                    LazyVStack(alignment: .leading, spacing: 10) {
                        ForEach(Array(rows.enumerated()), id: \.offset) { k, row in
                            HStack(alignment: .top, spacing: 10) {
                                ForEach(row.pictureIDs, id: \.self) { id in
                                    if let p = byID[id] {
                                        Button { model.presentedPicture = PictureTarget(pictureID: id) } label: {
                                            GalleryPicture(picture: p)
                                                .frame(width: CGFloat(row.height * p.aspect), height: CGFloat(row.height))
                                        }
                                        .buttonStyle(.plain)
                                        .accessibilityLabel(p.title)
                                    }
                                }
                            }
                            .id(rowID(row))
                        }
                    }
                    .scrollTargetLayout()
                    .padding(.top, 12)
                    .padding(.bottom, 28)
                }
                .padding(.horizontal, side)
            }
            // The row at the top is noted as its first picture's id, so it means the same place at any column count
            // (review S-08). Noted, not driven: nothing here moves the scroll.
            .onScrollTargetVisibilityChange(idType: String.self) { ids in
                let ks = ids.compactMap { id in rows.firstIndex { rowID($0) == id } }
                guard let k = ks.min() else { return }
                LastPlace.save(rows[k].pictureIDs.first, LastPlace.galleryRow)
            }
            // A scroll by the reader wins over the picture last viewed (review S-08).
            .onScrollPhaseChange { _, phase in
                if phase == .interacting { LastPlace.save(nil, LastPlace.galleryPicture) }
            }
            .onAppear {
                // Back at the row the reader left (C-21): the picture last viewed, else the row last at the top.
                if !restored, let r = rowOf(LastPlace.read(LastPlace.galleryPicture)) ?? rowOf(LastPlace.read(LastPlace.galleryRow)),
                   r != rows.first.map(rowID) {
                    DispatchQueue.main.async { proxy.scrollTo(r, anchor: .top) }
                }
                restored = true
            }
            .onChange(of: model.presentedPicture?.pictureID) { _, id in if let id { openedPicture = id } }
            .onChange(of: model.presentedPicture == nil) { _, closed in
                // Back from the viewer at the row of the picture last shown, which may not be the one first tapped.
                // Only when the viewer ended on another picture than the one tapped: a look at one picture moves nothing.
                if closed, let last = LastPlace.read(LastPlace.galleryPicture), last != openedPicture, let r = rowOf(last) {
                    proxy.scrollTo(r, anchor: .center)
                }
            }
            .onChange(of: model.backToTop) { _, r in
                if r.tab == .gallery { withAnimation { proxy.scrollTo(BackToTop.anchor, anchor: .top) } }
            }
            }
        }
    }
}

/// Today's picture: the picture at the width of the column, "Today's picture" and its name in quotes.
struct TodayBlock: View {
    @Environment(AppModel.self) private var model
    var picture: Picture
    var width: CGFloat

    var body: some View {
        // From 600 points the words sit beside the picture (mock: .sp-today as a row).
        let wide = width >= 560
        let picWidth = wide ? min(width * 0.6, 520) : width
        Button { model.presentedPicture = PictureTarget(pictureID: picture.id) } label: {
            Group {
                if wide {
                    HStack(alignment: .bottom, spacing: 28) {
                        GalleryPicture(picture: picture, large: true)
                            .frame(width: picWidth, height: picWidth / CGFloat(picture.aspect))
                        words.padding(.bottom, 4)
                        Spacer(minLength: 0)
                    }
                } else {
                    VStack(alignment: .leading, spacing: 0) {
                        GalleryPicture(picture: picture, large: true)
                            .frame(width: picWidth, height: picWidth / CGFloat(picture.aspect))
                        words.padding(.top, 12)
                    }
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        // One element, read once: the button's own label replaces what is inside it (tester A11).
        .accessibilityLabel(Text("\(Words.todaysPicture): \(picture.title)"))
        .accessibilityIdentifier("gallery-today")
    }

    private var words: some View {
        VStack(alignment: .leading, spacing: 6) {
            SmallCapsLabel(text: Words.todaysPicture)
            Text("\u{201C}\(picture.title)\u{201D}")
                .font(Theme.serif(21, relativeTo: .title3).italic())
                .foregroundStyle(Theme.ink)
                .multilineTextAlignment(.leading)
        }
    }
}

/// One gallery picture in its tint, with the model's name drawn in its lower right corner (the website's
/// catalogue: 8.5 px with 0.1 em tracking in the grid, a little larger for Today's picture).
struct GalleryPicture: View {
    var picture: Picture
    var large = false

    var body: some View {
        StoredImage(url: picture.smallFile, tint: Color(css: picture.colour)?.opacity(0.12) ?? Theme.tint,
                    alt: picture.title, fallback: picture.file)
            .overlay(alignment: .bottomTrailing) {
                if let maker = picture.maker, !maker.isEmpty {
                    MakerMark(text: maker, size: large ? 10.5 : 8.5, style: GalleryMarks.style(for: picture.id))
                        .padding(.trailing, large ? 12 : 10)
                        .padding(.bottom, large ? 10 : 8)
                }
            }
    }
}

/// The colour of the model's name on each picture and its shadow, as the website's data.js sets them
/// (Starter/gallery-marks.json, tools/gallery-marks.py) until app.json carries them.
enum GalleryMarks {
    struct Style { var colour: Color; var darkShadow: Bool }
    static let all: [String: Style] = {
        guard let u = Bundle.main.url(forResource: "gallery-marks", withExtension: "json", subdirectory: "Starter"),
              let d = try? Data(contentsOf: u),
              let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any],
              let marks = o["marks"] as? [String: [String: String]] else { return [:] }
        var out: [String: Style] = [:]
        for (id, m) in marks {
            out[id] = Style(colour: Color(css: m["mark"]) ?? Color(hex: 0xDDD8CF), darkShadow: m["lbl"] != "l")
        }
        return out
    }()
    static func style(for id: String) -> Style { all[id] ?? Style(colour: Color(hex: 0xDDD8CF), darkShadow: true) }
}

/// The model's name on a picture, in fixed points, with the website's colour and shadow for that picture.
struct MakerMark: View {
    var text: String
    var size: CGFloat
    var style = GalleryMarks.Style(colour: Color(hex: 0xDDD8CF), darkShadow: true)

    var body: some View {
        Text(text)
            .font(.system(size: size))
            .tracking(size * 0.1)
            .foregroundStyle(style.colour)
            .shadow(color: style.darkShadow ? .black.opacity(0.4) : .white.opacity(0.45), radius: 1.5, x: 0, y: 1)
            .multilineTextAlignment(.trailing)
            .lineLimit(2)
            .accessibilityHidden(true)
    }
}
