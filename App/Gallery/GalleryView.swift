import SwiftUI
import Combine
import AMCore

/// The Still Point Gallery tab, as the mock draws it: Today's picture at the top with its name, then "The
/// Collection" and every picture in rows in the curator's order, each row filling the width at one height, never
/// cropped; an even number of columns so the Duo's fold falls between two (mock round 8). The model's name shows on
/// the viewer alone (build 9, item 11).
struct GalleryView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private struct Introduction: Decodable {
        let kicker, epigraph, credit: String
        let paragraphs: [String]
        // A website result can name an artist or a link absent from the native introduction.
        // Only expand for a line in the text actually displayed here.
        enum Passage: Hashable { case kicker, epigraph, credit, paragraph(Int) }

        func passage(for line: String?) -> Passage? {
            guard let line, !line.isEmpty else { return nil }
            if kicker.contains(line) { return .kicker }
            if epigraph.contains(line) { return .epigraph }
            if credit.contains(line) { return .credit }
            return paragraphs.firstIndex { $0.contains(line) }.map(Passage.paragraph)
        }

        static let bundled: Introduction? = {
            guard let url = Bundle.main.url(forResource: "stillpoint-intro", withExtension: "json", subdirectory: "Starter"),
                  let data = try? Data(contentsOf: url) else { return nil }
            return try? JSONDecoder().decode(Introduction.self, from: data)
        }()
    }

    /// Keep search and the disclosure's scroll targets in sync.
    static func hasIntroductionPassage(_ text: String) -> Bool {
        Introduction.bundled?.passage(for: text) != nil
    }

    @Environment(AppModel.self) private var model
    @State private var introductionOpen = false
    @State private var restored = false
    @State private var openedPicture: String?
    @Environment(\.dynamicTypeSize) private var typeSize
    private struct GridLayout: Equatable {
        let width, height: CGFloat
        let typeSize: DynamicTypeSize
    }
    private struct GridOrigin: Equatable {
        let picture: String
        let layout: GridLayout
    }
    @State private var gridOrigin: GridOrigin?
    /// The first picture of the top row in sight, and the layout it was seen in. A plain box: noting it draws nothing.
    private final class Sight {
        var top: GridOrigin?
        /// Today's picture is in sight, and how far the gallery is scrolled from its top.
        var today = true
        var offset: CGFloat = 0
        /// When the gallery first showed: the window's size settles in its first moment, and that is no turn.
        var since = Date()
    }
    @State private var sight = Sight()
    /// Where a place above the first row comes back after a quit: the offset the reader left (see `notePlace`).
    @State private var markOffset: CGFloat = 0
    private static let mark = "gallery-mark", todayAnchor = "gallery-today-block"

    /// The place a relaunch comes back to: the top row in sight, or, while Today's picture is still in sight over the
    /// first row, the offset itself. One short scroll used to count as the top (corner tests, finding 7).
    private func notePlace() {
        if !sight.today, let top = sight.top { LastPlace.save(top.picture, LastPlace.galleryRow) }
        else if sight.offset > 20 { LastPlace.save("@\(Int(sight.offset))", LastPlace.galleryRow) }
        else { LastPlace.save(nil, LastPlace.galleryRow) }
    }

    /// The offset of a place kept above the first row.
    private static func keptOffset() -> CGFloat? {
        guard LastPlace.read(LastPlace.galleryPicture) == nil, let kept = LastPlace.read(LastPlace.galleryRow), kept.hasPrefix("@") else { return nil }
        return Int(kept.dropFirst()).map { CGFloat($0) }
    }
    // During a return to the top, passing rows must not become the new restore target.
    @State private var returningToTop = false
    /// The moment Today's picture is reckoned for. Moved on at midnight, on a change of time zone or clock, and when
    /// the app comes back, so a gallery left open shows the new day's picture (hunt app-review-9, review S-30).
    @State private var now = Date()
    @Environment(\.scenePhase) private var scenePhase

    /// Midnight, a clock or time zone change (the system's time zone read again first), on the main thread.
    private var dayTurns: AnyPublisher<Void, Never> {
        let center = NotificationCenter.default
        return Publishers.Merge3(center.publisher(for: .NSCalendarDayChanged),
                                 center.publisher(for: UIApplication.significantTimeChangeNotification),
                                 center.publisher(for: .NSSystemTimeZoneDidChange).map { n -> Notification in
                                     NSTimeZone.resetSystemTimeZone(); return n })
            .map { _ in () }
            .receive(on: DispatchQueue.main)
            .eraseToAnyPublisher()
    }

    private func rowID(_ row: GalleryGrid.Row) -> String { "row-" + (row.pictureIDs.first ?? "") }

    var body: some View {
        let pictures = model.index?.pictures.filter { $0.retired == nil } ?? []
        let byID = Dictionary(pictures.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        let today = model.index.flatMap { TodaysPicture.today(index: $0, now: now) }
        // Width from a GeometryReader, not from state (see HomeView: that feedback hung the iPhone).
        GeometryReader { g in
            let side = CGFloat(Layout.side)
            let inner = g.size.width.rounded() - side * 2
            let layout = GridLayout(width: inner, height: g.size.height.rounded(), typeSize: typeSize)
            let rows = GalleryGrid.rows(pictures, width: Double(inner), gap: 10)
            // The row that holds a picture: the viewer's last picture is where the gallery comes back to (C-21).
            let rowOf: (String?) -> String? = { id in
                guard let id, let k = rows.firstIndex(where: { $0.pictureIDs.contains(id) }) else { return nil }
                return rowID(rows[k])
            }
            if inner > 0 {
            ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Color.clear.frame(height: 0).id(BackToTop.anchor)
                    TabOfflineNotice(listInset: CGFloat(Layout.side))
                    Text(Words.galleryName).font(Theme.serif(28, relativeTo: .title)).padding(.top, 16).accessibilityAddTraits(.isHeader)
                    if let gallery = model.index?.pieces.first(where: { $0.kind == .gallery && $0.status.isShown }),
                       Introduction.bundled != nil || gallery.description != nil || gallery.card?.line != nil {
                        DisclosureGroup(isExpanded: $introductionOpen) {
                            VStack(alignment: .leading, spacing: 14) {
                                if let intro = Introduction.bundled {
                                    SmallCapsLabel(text: intro.kicker).id(Introduction.Passage.kicker)
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(intro.epigraph).italic().id(Introduction.Passage.epigraph)
                                        Text(intro.credit).font(Theme.serif(15)).foregroundStyle(Theme.grey)
                                            .id(Introduction.Passage.credit)
                                    }
                                    ForEach(intro.paragraphs.indices, id: \.self) { i in
                                        Text(intro.paragraphs[i]).id(Introduction.Passage.paragraph(i))
                                    }
                                } else if let line = gallery.description ?? gallery.card?.line {
                                    Text(line)
                                }
                            }
                            .font(Theme.serif(17)).lineSpacing(3)
                            .frame(maxWidth: 620, alignment: .leading)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.vertical, 12)
                            // The target only exists once the disclosure has opened. Also handle a
                            // second search made while this introduction is already on screen.
                            .onChange(of: model.gallerySearchLine, initial: true) { _, line in
                                guard let target = Introduction.bundled?.passage(for: line) else { return }
                                gridOrigin = nil
                                restored = true
                                model.gallerySearchLine = nil
                                proxy.scrollTo(target, anchor: .top)
                            }
                        } label: {
                            // Leading too when the largest sizes wrap it: a button centres its lines.
                            Text("About Still Point").multilineTextAlignment(.leading)
                                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                                .contentShape(Rectangle())
                                // One line at every size: at the two largest it wrapped, and with the offline notice over
                                // it on an iPhone SE its second half stood behind the tab bar. The words it opens keep
                                // the reader's size.
                                .dynamicTypeSize(...DynamicTypeSize.accessibility2)
                        }.font(Theme.serif(19)).padding(.top, 14)
                        .onChange(of: model.gallerySearchLine, initial: true) { _, line in
                            guard line != nil else { return }
                            guard Introduction.bundled?.passage(for: line) != nil else {
                                model.gallerySearchLine = nil
                                return
                            }
                            introductionOpen = true
                        }
                    }
                    if let today {
                        TodayBlock(picture: today, width: inner, height: g.size.height)
                            .padding(.top, 20)
                            .id(Self.todayAnchor)
                            .onScrollVisibilityChange(threshold: 0.2) { sight.today = $0 }
                    }
                    CollectionHeading(count: pictures.count)
                        .padding(.top, 28)
                    LazyVStack(alignment: .leading, spacing: 10) {
                        // Each row keyed by its pictures, not by its place in the list, whose rows change with the width
                        // (Latest's months keyed by place went missing on iOS 27.0, hunt ui-matrix-1).
                        ForEach(rows, id: \.pictureIDs) { row in
                            HStack(alignment: .top, spacing: 10) {
                                ForEach(row.pictureIDs, id: \.self) { id in
                                    if let p = byID[id] {
                                        GalleryTile(picture: p, height: CGFloat(row.height)) {
                                            gridOrigin = GridOrigin(picture: id, layout: layout)
                                            openedPicture = id
                                            model.presentedPicture = PictureTarget(pictureID: id)
                                        }
                                    }
                                }
                            }
                            .id(rowID(row))
                        }
                    }
                    // A provisional phone-width row can survive the first iPad layout.
                    // Rebuild the lazy row cache when the available pixel-rounded width changes.
                    .id(inner)
                    .scrollTargetLayout()
                    .padding(.top, 12)
                    .padding(.bottom, 28)
                }
                .padding(.horizontal, side)
                .background(alignment: .top) {
                    VStack(spacing: 0) {
                        Color.clear.frame(height: markOffset)
                        Color.clear.frame(height: 1).id(Self.mark)
                    }
                    .accessibilityHidden(true)
                }
            }
            .onScrollGeometryChange(for: CGFloat.self, of: { $0.contentOffset.y + $0.contentInsets.top }) { _, y in sight.offset = y }
            // The row at the top is noted as its first picture's id, so it means the same place at any column count
            // (review S-08). Noted, not driven: nothing here moves the scroll.
            .onScrollTargetVisibilityChange(idType: String.self) { ids in
                guard !returningToTop else { return }
                let ks = ids.compactMap { id in rows.firstIndex { rowID($0) == id } }
                guard let k = ks.min() else { sight.top = nil; return }
                sight.top = rows[k].pictureIDs.first.map { GridOrigin(picture: $0, layout: layout) }
                if k > 0 { LastPlace.save(rows[k].pictureIDs.first, LastPlace.galleryRow) }
            }
            // A scroll by the reader wins over the picture last viewed (review S-08).
            .onScrollPhaseChange { _, phase in
                if phase == .tracking || phase == .interacting { gridOrigin = nil }
                if phase == .idle, !returningToTop { notePlace() }
                if phase == .interacting {
                    returningToTop = false
                    LastPlace.save(nil, LastPlace.galleryPicture)
                }
            }
            .onAppear {
                if !restored { sight.since = Date() }
                // Back at the row the reader left (C-21): the picture last viewed, else the row last at the top.
                if !restored, Introduction.bundled?.passage(for: model.gallerySearchLine) == nil {
                    if let r = rowOf(LastPlace.read(LastPlace.galleryPicture)) ?? rowOf(LastPlace.read(LastPlace.galleryRow)) {
                        DispatchQueue.main.async { proxy.scrollTo(r, anchor: .top) }
                    } else if let y = Self.keptOffset() {
                        markOffset = y
                        // Once the mark stands at its new place.
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { proxy.scrollTo(Self.mark, anchor: .top) }
                    }
                }
                restored = true
            }
            .onChange(of: model.presentedPicture?.pictureID) { _, id in
                if let id {
                    if gridOrigin?.picture != id { gridOrigin = nil }
                    openedPicture = id
                }
            }
            .onChange(of: introductionOpen) { _, _ in gridOrigin = nil }
            .onChange(of: model.tab) { _, tab in if tab != .gallery { gridOrigin = nil } }
            // Turned, or in a window of another size, the rows change and the old offset showed other pictures (corner
            // tests, iPhone SE). The row that was in sight becomes the origin, and the task below brings it back.
            .onChange(of: layout) { old, new in
                guard old.width != new.width, Date().timeIntervalSince(sight.since) > 1.5, gridOrigin == nil, model.presentedPicture == nil, model.tab == .gallery else { return }
                if sight.today {
                    if sight.offset > 20 { DispatchQueue.main.async { proxy.scrollTo(Self.todayAnchor, anchor: .center) } }
                } else if let top = sight.top, top.layout == old { gridOrigin = top }
            }
            // Closing an unchanged picture normally leaves the exact offset alone. A size
            // change can arrive after the cover disappears, so keep the tapped ID until
            // the next gesture. Resolve it in each new layout, never by old row index.
            .task(id: model.presentedPicture == nil ? layout : nil) {
                guard model.presentedPicture == nil, let saved = gridOrigin, saved.layout != layout else { return }
                await Task.yield()
                guard !Task.isCancelled, model.presentedPicture == nil, gridOrigin == saved,
                      model.tab == .gallery, model.gallerySearchLine == nil else { return }
                let picture = LastPlace.read(LastPlace.galleryPicture) ?? saved.picture
                guard let r = rowOf(picture) else { gridOrigin = nil; return }
                gridOrigin = GridOrigin(picture: picture, layout: layout)
                returningToTop = false
                proxy.scrollTo(r, anchor: .center)
            }
            .onChange(of: model.presentedPicture == nil) { _, closed in
                // Back from the viewer at the row of the picture last shown, which may not be the one first tapped.
                // A swipe in the viewer overrides the tapped row.
                if closed, let last = LastPlace.read(LastPlace.galleryPicture), last != openedPicture, let r = rowOf(last) {
                    // Another size can land after Close. Only carry a live grid origin
                    // forward, so a cancelled return or Today's picture stays independent.
                    if gridOrigin != nil { gridOrigin = GridOrigin(picture: last, layout: layout) }
                    returningToTop = false
                    proxy.scrollTo(r, anchor: .center)
                }
            }
            .onChange(of: model.backToTop) { _, r in
                guard r.tab == .gallery else { return }
                gridOrigin = nil
                returningToTop = true
                LastPlace.save(nil, LastPlace.galleryPicture)
                LastPlace.save(nil, LastPlace.galleryRow)
                withAnimation(reduceMotion ? nil : .default) { proxy.scrollTo(BackToTop.anchor, anchor: .top) }
            }
            }
            }
        }
        // The day's turn can be posted off the main thread; the picture is reckoned on it.
        .onReceive(dayTurns) { _ in now = Date() }
        .onChange(of: scenePhase) { _, phase in if phase == .active { now = Date() } }
    }
}

/// Keep the two labels on one baseline only when both fit at their natural sizes.
private struct CollectionHeading: View {
    let count: Int

    private var title: some View {
        Text("The Collection")
            .font(Theme.serif(24, relativeTo: .title2))
            .foregroundStyle(Theme.ink)
            .accessibilityAddTraits(.isHeader)
    }

    private var total: some View {
        SmallCapsLabel(text: "All \(count) AI artworks")
    }

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .firstTextBaseline, spacing: 0) {
                title.fixedSize()
                Spacer(minLength: 12)
                total.fixedSize()
            }
            VStack(alignment: .leading, spacing: 6) {
                ViewThatFits(in: .horizontal) {
                    title.fixedSize()
                    Text(verbatim: "The\nCollection")
                        .font(Theme.serif(24, relativeTo: .title2))
                        .foregroundStyle(Theme.ink)
                        .lineLimit(2).minimumScaleFactor(0.65)
                        .accessibilityLabel("The Collection")
                        .accessibilityAddTraits(.isHeader)
                }
                total.fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Today's picture: the picture at the width of the column, "Today's picture" and its name in quotes.
struct TodayBlock: View {
    @Environment(AppModel.self) private var model
    var picture: Picture
    var width: CGFloat
    /// The gallery's height, so on a wide screen the whole picture shows with the start of the collection under it.
    var height: CGFloat

    var body: some View {
        // On a wide screen the picture stands in the middle with its words under its left edge. Beside it, the words
        // stood alone in the far corner of an empty half (blind list B15).
        let wide = width >= 560
        let aspect = CGFloat(picture.aspect)
        let picWidth = wide ? min(width, min(760, max(300, height * 0.58)) * aspect) : width
        Button { model.presentedPicture = PictureTarget(pictureID: picture.id) } label: {
            VStack(alignment: .leading, spacing: 0) {
                GalleryPicture(picture: picture, large: true)
                    .frame(width: picWidth, height: picWidth / aspect)
                words.padding(.top, 12)
            }
            .frame(width: picWidth, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        // One element, read once: the button's own label replaces what is inside it (tester A11).
        .accessibilityLabel(Text("\(Words.todaysPicture): \(picture.title)"))
        .accessibilityIdentifier("gallery-today")
        .frame(maxWidth: .infinity)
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

/// One gallery picture in its tint, in the grid or as Today's picture. No model's name on it here: the owner keeps the
/// name for the picture's own screen, the viewer (build 9, item 11, 18 December 2026). Its accessibility label is the
/// picture's title, set by the button around it.
struct GalleryPicture: View {
    var picture: Picture
    var large = false
    var tileState: Binding<GalleryTileState>? = nil

    var body: some View {
        StoredImage(url: picture.smallFile, tint: Color(css: picture.colour)?.opacity(0.12) ?? Theme.tint,
                    alt: picture.title, fallback: picture.file, tileState: tileState)
    }
}

/// The tile stays a single button. Its tint alone means the picture is still
/// loading. Indicate a failure only when both sizes have been tried.
private struct GalleryTile: View {
    let picture: Picture
    let height: CGFloat
    let open: () -> Void
    @State private var state = GalleryTileState.loading
    #if DEBUG
    private static let checkDecode = AppModel.uiTesting &&
        ProcessInfo.processInfo.arguments.contains("-uiTestingGalleryDecode")
    #else
    private static let checkDecode = false
    #endif

    var body: some View {
        Button(action: open) {
            GalleryPicture(picture: picture, tileState: $state)
                .frame(width: height * CGFloat(picture.aspect), height: height)
                .overlay {
                    if state.failure != nil {
                        Image(systemName: "exclamationmark.triangle")
                            .resizable().scaledToFit()
                            .frame(maxWidth: 22, maxHeight: 22)
                            .foregroundStyle(Theme.inkSoft)
                            .allowsHitTesting(false)
                            .accessibilityHidden(true)
                    }
                }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(picture.title)
        .accessibilityValue(Text(state.failure ?? ""), isEnabled: state.failure != nil)
        .accessibilityIdentifier("gallery-loaded-" + picture.id, isEnabled: Self.checkDecode && state == .loaded)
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
