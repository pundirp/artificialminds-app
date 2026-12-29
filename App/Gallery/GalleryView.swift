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

    /// The first line of the introduction, which stands for all of it.
    static var storyLine: String? { Introduction.bundled?.kicker }
    /// The line "About Still Point" and what it opens.
    private static let story = "about-still-point"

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
    /// The place where the reader's last scroll came to rest: a relaunch and a window of another width bring it back. A
    /// plain box: noting it draws nothing. Read from the scroll's own offset and the rows' heights, so what a new layout
    /// happens to show in passing never becomes the place.
    private final class Rest {
        enum Place: Equatable {
            /// In the rows, by the first picture of the top one, so it means the same at any column count (S-08).
            case row(String)
            /// Over the rows, at Today's picture: points from the gallery's top, and the share of the way to the rows.
            case head(CGFloat, CGFloat)
        }
        var place: Place?
        /// The finger has scrolled since the place was last noted. The scroll also reports that it rests as it first
        /// appears, at the top: noted then, a launch wiped the place it was about to bring back.
        var scrolled = false
        /// Where the rows begin, in points from the gallery's top.
        var rowsTop: CGFloat = 0
        var move: Task<Void, Never>?
    }
    @State private var rest = Rest()
    @State private var drag = DragGuard()
    @State private var list = ListHandle()
    /// The rows of the collection, all of them, as the list knows them (ListHandle): they are not made until they come near.
    static let grid = "the collection"

    /// Notes the place at this offset from the top, for this layout's rows, here and for the next launch.
    private func settle(at y: CGFloat, _ rows: [GalleryGrid.Row]) {
        if y <= 20 { rest.place = nil }
        else if y < rest.rowsTop - 40 { rest.place = .head(y, y / rest.rowsTop) }
        else if let first = GalleryGrid.place(at: Double(y - rest.rowsTop), in: rows, gap: 10) { rest.place = .row(first) }
        switch rest.place {
        case .row(let picture): LastPlace.save(picture, LastPlace.galleryRow)
        case .head(let y, _): LastPlace.save("@\(Int(y))", LastPlace.galleryRow)
        case nil: LastPlace.save(nil, LastPlace.galleryRow)
        }
    }

    /// Brings the noted place back, once the new layout stands. `height`: the scroll's height with what the bars cover, which is the one
    /// an anchor is a share of.
    private func restore(_ proxy: ScrollViewProxy, _ rowOf: @escaping (String?) -> String?, height: CGFloat, turned: Bool) {
        guard let place = rest.place else { return }
        rest.move?.cancel()
        rest.move = Task { @MainActor in
            // More than once: rows not yet drawn stand at a guessed height at first.
            for wait in [turned ? 60 : 1, 250, 500] {
                try? await Task.sleep(for: .milliseconds(wait))
                guard !Task.isCancelled else { return }
                switch place {
                case .row(let picture):
                    guard let r = rowOf(picture) else { return }
                    proxy.scrollTo(r, anchor: .top)
                    model.trace("gallery place: row \(r)")
                case .head(let y, let share):
                    // The anchor of no height at the top, set this far above the window's top edge.
                    let to = turned && share > 0 ? share * rest.rowsTop : y
                    proxy.scrollTo(BackToTop.anchor, anchor: UnitPoint(x: 0, y: -to / max(height, 1)))
                    model.trace("gallery place: offset \(Int(to))")
                }
            }
        }
    }

    /// Before the app itself goes somewhere in the gallery: the list may still glide under the Menu, and where it stood is no place any more.
    private func stopTheGlide() {
        drag.stopTheGlide()
        rest.move?.cancel()
        rest.place = nil
        rest.scrolled = false
    }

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

    /// The rows a scroll reaches next, decoded before they show.
    private func warm(around row: GalleryGrid.Row, _ rows: [GalleryGrid.Row], _ byID: [String: Picture]) {
        guard let fetcher = model.fetcher, let k = rows.firstIndex(where: { $0.pictureIDs == row.pictureIDs }) else { return }
        let near = rows[max(0, k - 5)...min(rows.count - 1, k + 5)]
        DecodedPictures.warm(near.flatMap(\.pictureIDs).compactMap { byID[$0]?.smallFile }.map { ($0, model.listedHash($0)) }, fetcher)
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
                                stopTheGlide()
                                model.gallerySearchLine = nil
                                guard target == .kicker else { return proxy.scrollTo(target, anchor: .top) }
                                // All of it from its own line on, which also closes it.
                                proxy.scrollTo(Self.story, anchor: .top)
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
                        .id(Self.story)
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
                                        GalleryTile(picture: p, height: CGFloat(row.height)) { drawn in
                                            gridOrigin = GridOrigin(picture: id, layout: layout)
                                            openedPicture = id
                                            PictureFlight.shared.open(p, from: id, drawn: drawn) {
                                                model.presentedPicture = PictureTarget(pictureID: id)
                                            }
                                        }
                                    }
                                }
                            }
                            .id(rowID(row))
                            .onAppear { warm(around: row, rows, byID) }
                        }
                    }
                    // A provisional phone-width row can survive the first iPad layout.
                    // Rebuild the lazy row cache when the available pixel-rounded width changes.
                    .id(inner)
                    .onGeometryChange(for: CGFloat.self, of: { $0.frame(in: .named("gallery")).minY }) { rest.rowsTop = $0 }
                    .listRow(Self.grid)
                    .padding(.top, 12)
                    .padding(.bottom, 28)
                }
                .padding(.horizontal, side)
                .coordinateSpace(.named("gallery"))
                .watchesDrags(drag)
                .knownTo(list)
            }
            .onScrollGeometryChange(for: Bool.self, of: { $0.contentOffset.y + $0.contentInsets.top > $0.bounds.height }) { _, far in
                model.galleryFarDown = far
            }
            // A scroll by the reader wins over the picture last viewed (review S-08).
            .onScrollPhaseChange { old, phase, context in
                if phase == .tracking || phase == .interacting { gridOrigin = nil; rest.move?.cancel() }
                // Come to rest after a finger (or a fling), never after the app's own scrolling.
                if phase == .idle, old != .animating, rest.scrolled {
                    rest.scrolled = false
                    settle(at: context.geometry.contentOffset.y + context.geometry.contentInsets.top, rows)
                }
                if phase == .interacting {
                    rest.scrolled = true
                    LastPlace.save(nil, LastPlace.galleryPicture)
                }
            }
            // A tap on the clock, as the tab's own second tap below: nothing of an older place is left.
            .whenAtItsTop {
                gridOrigin = nil
                rest.move?.cancel()
                rest.place = nil
                LastPlace.save(nil, LastPlace.galleryPicture)
                LastPlace.save(nil, LastPlace.galleryRow)
            }
            .onAppear {
                // Back at the row the reader left (C-21): the picture last viewed, else the row last at the top.
                if !restored, Introduction.bundled?.passage(for: model.gallerySearchLine) == nil {
                    let kept = LastPlace.read(LastPlace.galleryRow)
                    if let picture = LastPlace.read(LastPlace.galleryPicture) {
                        rest.place = .row(picture)
                    } else if let kept, kept.hasPrefix("@"), let y = Int(kept.dropFirst()) {
                        rest.place = .head(CGFloat(y), 0)
                    } else if let kept {
                        rest.place = .row(kept)
                    }
                    restore(proxy, rowOf, height: g.size.height + g.safeAreaInsets.top + g.safeAreaInsets.bottom, turned: false)
                }
                restored = true
            }
            .onChange(of: model.presentedPicture?.pictureID) { _, id in
                if let id {
                    if gridOrigin?.picture != id { gridOrigin = nil }
                    openedPicture = id
                }
            }
            // At a launch that comes straight back to the gallery, it can appear before the list of pictures is read.
            .onChange(of: rows.isEmpty) { _, empty in
                if !empty { restore(proxy, rowOf, height: g.size.height + g.safeAreaInsets.top + g.safeAreaInsets.bottom, turned: false) }
            }
            // The website's newer list has another picture over the one that stood at the top: the rows above are others now.
            .onChange(of: rows.map(\.pictureIDs)) { old, new in
                guard !old.isEmpty, model.presentedPicture == nil, case .row(let picture) = rest.place,
                      let was = old.firstIndex(where: { $0.contains(picture) }), new.first(where: { $0.contains(picture) }) != nil,
                      Set(old.joined()) != Set(new.joined()), !new.starts(with: old[...was]) else { return }
                restore(proxy, rowOf, height: g.size.height + g.safeAreaInsets.top + g.safeAreaInsets.bottom, turned: false)
            }
            // Turned, or in a window of another width, the rows change and the old offset showed other pictures.
            .onChange(of: layout.width) { _, _ in
                guard gridOrigin == nil, model.presentedPicture == nil else { return }
                restore(proxy, rowOf, height: g.size.height + g.safeAreaInsets.top + g.safeAreaInsets.bottom, turned: true)
            }
            .onChange(of: introductionOpen) { _, _ in gridOrigin = nil }
            .onChange(of: model.tab) { _, tab in if tab != .gallery { gridOrigin = nil } }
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
                proxy.scrollTo(r, anchor: .center)
            }
            // The viewer is about to go back to the thumbnail of this picture: its row comes into sight first, at the place
            // it has once the viewer is gone.
            .onChange(of: PictureFlight.shared.landing) { _, id in
                guard let id, id != openedPicture || (gridOrigin.map { $0.layout != layout } ?? false), let r = rowOf(id) else { return }
                proxy.scrollTo(r, anchor: .center)
            }
            .onChange(of: model.presentedPicture == nil) { _, closed in
                // Back from the viewer at the row of the picture last shown, which may not be the one first tapped.
                // A swipe in the viewer overrides the tapped row.
                if closed, let last = LastPlace.read(LastPlace.galleryPicture), last != openedPicture, let r = rowOf(last) {
                    rest.place = .row(last)
                    // Another size can land after Close. Only carry a live grid origin
                    // forward, so a cancelled return or Today's picture stays independent.
                    if gridOrigin != nil { gridOrigin = GridOrigin(picture: last, layout: layout) }
                    proxy.scrollTo(r, anchor: .center)
                }
            }
            .onChange(of: model.backToTop) { _, r in
                guard r.tab == .gallery else { return }
                gridOrigin = nil
                stopTheGlide()
                LastPlace.save(nil, LastPlace.galleryPicture)
                LastPlace.save(nil, LastPlace.galleryRow)
                withAnimation(reduceMotion ? nil : .default) { proxy.scrollTo(BackToTop.anchor, anchor: .top) }
            }
            }
            }
        }
        .overlay(alignment: .topLeading) {
            if AppModel.uiTesting {
                // UI tests only: the pictures that came from their thumbnails and went back.
                Text(model.readerTrace.filter { $0.contains("picture opens from") || $0.contains("picture closes from") }.suffix(6).joined(separator: "\n"))
                    .font(.system(size: 1)).opacity(0.01).allowsHitTesting(false).accessibilityIdentifier("gallery-trace")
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
    /// UI tests only: whether the picture has come.
    @State private var state = GalleryTileState.loading

    var body: some View {
        // On a wide screen the picture stands in the middle with its words under its left edge. Beside it, the words
        // stood alone in the far corner of an empty half (blind list B15).
        let wide = width >= 560
        let aspect = CGFloat(picture.aspect)
        let picWidth = wide ? min(width, min(760, max(300, height * 0.58)) * aspect) : width
        Button {
            let small = DecodedPictures.atHand(picture.smallFile, model.listedHash(picture.smallFile))
            PictureFlight.shared.open(picture, from: PictureFlight.today, drawn: small != nil) {
                model.presentedPicture = PictureTarget(pictureID: picture.id)
            }
        } label: {
            VStack(alignment: .leading, spacing: 0) {
                GalleryPicture(picture: picture, large: true, tileState: AppModel.uiTesting ? $state : nil)
                    .frame(width: picWidth, height: picWidth / aspect)
                    .opacity(PictureFlight.shared.away == PictureFlight.today ? 0 : 1)
                    .background { ThumbnailPlace(key: PictureFlight.today) }
                words.padding(.top, 12)
            }
            .frame(width: picWidth, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(FullStrength())
        // One element, read once: the button's own label replaces what is inside it (tester A11).
        .accessibilityLabel(Text("\(Words.todaysPicture): \(picture.title)"))
        .accessibilityIdentifier("gallery-today")
        .background(alignment: .topLeading) {
            // UI tests only: where the picture itself stands, since the button's frame holds its words too.
            if AppModel.uiTesting {
                Color.clear.frame(width: picWidth, height: picWidth / aspect)
                    .accessibilityElement()
                    .accessibilityLabel(Text(verbatim: state == .loaded ? "loaded" : state.failure.map { "failed: \($0)" } ?? "loading"))
                    .accessibilityIdentifier("app-trace-today")
            }
        }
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

extension Picture {
    /// The box that holds the picture's place while it loads: its own average colour at full strength. At 12 percent it
    /// was close to white, and the picture seemed to come from under a white film.
    var waitingColour: Color {
        Color(css: colour) ?? Theme.tint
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
        StoredImage(url: picture.smallFile, tint: picture.waitingColour,
                    alt: picture.title, fallback: picture.file, tileState: tileState)
    }
}

/// A button whose picture stays as it is under a finger: the system's plain style shows it a quarter paler.
private struct FullStrength: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View { configuration.label }
}

/// The tile stays a single button. Its tint alone means the picture is still
/// loading. Indicate a failure only when both sizes have been tried.
private struct GalleryTile: View {
    let picture: Picture
    let height: CGFloat
    /// Whether the picture is drawn when the reader taps it.
    let open: (Bool) -> Void
    @State private var state = GalleryTileState.loading
    #if DEBUG
    private static let checkDecode = AppModel.uiTesting &&
        ProcessInfo.processInfo.arguments.contains("-uiTestingGalleryDecode")
    #else
    private static let checkDecode = false
    #endif

    var body: some View {
        Button { open(state == .loaded) } label: {
            GalleryPicture(picture: picture, tileState: $state)
                .frame(width: height * CGFloat(picture.aspect), height: height)
                .opacity(PictureFlight.shared.away == picture.id ? 0 : 1)
                .background { ThumbnailPlace(key: picture.id) }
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
        .buttonStyle(FullStrength())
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
