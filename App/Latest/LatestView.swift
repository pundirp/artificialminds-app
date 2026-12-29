import SwiftUI
import AMCore

private struct LatestLayout: Equatable {
    let width: CGFloat
    let typeSize: DynamicTypeSize
}

private struct LatestOrigin {
    let pieceID: String
    let layout: LatestLayout
    /// How far the list was scrolled past the row's top.
    let past: CGFloat?
}

/// Separate row IDs from month headings and the tab's back-to-top marker.
private struct LatestTarget: Hashable {
    let pieceID: String
}

/// Latest: every piece by date under month headings, "New" since the last visit, undated last.
/// On a phone, rows ruled by hairlines. From 700 points wide (an iPad, a wide window), the rows are the website's cards
/// (sitting 13's card look, as on the Experiments tab), two or three to a line under each month, in a column no wider
/// than 1100 points, so a title and its drawing stay together (blind B-12: phone rows stretched across 1032 points).
struct LatestView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(AppModel.self) private var model
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var origin: LatestOrigin?
    @State private var list = ListHandle()
    @AppStorage("latestLastVisit") private var lastVisitText = ""
    @State private var sections: [LatestSection] = []
    @State private var needsConnection = false

    var body: some View {
        GeometryReader { g in
            let width = g.size.width.rounded()
            let layout = LatestLayout(width: width, typeSize: typeSize)
            let visible = model.tab == .latest && model.readerPath.isEmpty
                && model.presentedExperiment == nil && model.presentedPicture == nil
            let wide = width >= 700
            let columns = typeSize.isAccessibilitySize ? 1 : width >= 1100 ? 3 : 2
            ScrollViewReader { proxy in
                ScrollView {
                    // A plain stack, one view per month keyed by its heading, with the rows inside it (hunt ui-matrix-1:
                    // on iOS 27.0 the LazyVStack, whose months were keyed by their place and spilled a heading and rows
                    // each into it, left out a month that holds one piece: "August 2026" and the Canon on the SE, the row
                    // under "July 2026" on the iPad mini). The list is a few dozen rows, as Experiments' and Home's are.
                    VStack(alignment: .leading, spacing: 0) {
                        Color.clear.frame(height: 0).id(BackToTop.anchor)
                        TabOfflineNotice(listInset: CGFloat(Layout.side))
                        ForEach(sections, id: \.key) { section in
                            LatestMonth(section: section, wide: wide, columns: columns, needsConnection: $needsConnection) { id in
                                origin = LatestOrigin(pieceID: id, layout: layout, past: list.past(id))
                            }
                        }
                    }
                    .frame(maxWidth: wide ? CGFloat(1100) : CGFloat.infinity, alignment: .leading)
                    .padding(.horizontal, Layout.side)
                    .padding(.bottom, 24)
                    .frame(maxWidth: .infinity)
                    .knownTo(list)
                }
                .remembersScroll(LastPlace.latestOffset)
                // A cover can hide Latest while the layout changes. Only reposition after reflow:
                // a normal Back keeps the exact offset, and cold launches still use remembersScroll.
                .task(id: visible ? layout : nil) {
                    guard visible, width > 0, let saved = origin else { return }
                    await Task.yield()
                    guard !Task.isCancelled, origin?.pieceID == saved.pieceID else { return }
                    guard sections.contains(where: { $0.rows.contains { $0.piece.id == saved.pieceID } }) else {
                        origin = nil
                        return
                    }
                    // Back can reveal the old dimensions one frame before a size change arrives.
                    // Leave that row in place until the new layout or the reader's next scroll. After a turn there and back the
                    // dimensions are the old ones too, and the list has lost its place: the row goes back to where it stood.
                    guard saved.layout != layout else {
                        if let past = saved.past { list.stand(past, past: saved.pieceID) }
                        return
                    }
                    origin = nil
                    proxy.scrollTo(LatestTarget(pieceID: saved.pieceID), anchor: .top)
                }
                .onScrollPhaseChange { _, phase in
                    if phase == .interacting || phase == .animating { origin = nil }
                }
                .whenAtItsTop { origin = nil }       // a tap on the clock: a turn must not bring the row of the last visit back
                .onChange(of: model.tab) { _, tab in
                    if tab != .latest { origin = nil }
                }
                .onChange(of: model.backToTop) { _, r in
                    guard r.tab == .latest else { return }
                    origin = nil
                    withAnimation(reduceMotion ? nil : .default) { proxy.scrollTo(BackToTop.anchor, anchor: .top) }
                }
            }
        }
        .onAppear {
            guard let index = model.index else { return }
            sections = LatestList.sections(index, lastVisit: PieceDate(lastVisitText))
        }
        // A newer index while Latest is on screen (a refresh, a pull, the connection back) reaches the list, with "New"
        // still reckoned from the visit before this one (review S-13).
        .onChange(of: model.index?.pieces.map { "\($0.id) \($0.url)" }) { _, _ in
            guard let index = model.index else { return }
            sections = LatestList.sections(index, lastVisit: PieceDate(lastVisitText))
        }
        .onDisappear {
            lastVisitText = TodaysPicture.localDay(Date(), calendar: .current).description
        }
        // A set-back piece (offline, not kept) says why it does not open (blind C-07), in the app's words for it.
        .alert(Words.needsConnection, isPresented: $needsConnection) {
            Button(Words.ok, role: .cancel) {}
        }
    }
}

/// One month: its heading (or the undated section's rule), then its rows, ruled on a phone and in cards two or three to
/// a line from 700 points wide. The cards' lines are plain stacks, not a LazyVGrid (the grid nested in the list lost its
/// one card on iOS 27.0, hunt ui-matrix-1).
struct LatestMonth: View {
    var section: LatestSection
    var wide: Bool
    var columns: Int
    @Binding var needsConnection: Bool
    var opening: (String) -> Void = { _ in }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let h = section.heading {
                SmallCapsLabel(text: h).padding(.top, 24).padding(.bottom, wide ? 10 : 6)
                    .accessibilityAddTraits(.isHeader)
            } else {
                Rectangle().fill(Theme.hair).frame(height: 1).padding(.top, 24)
            }
            if wide {
                VStack(alignment: .leading, spacing: 12) {
                    ForEach(lines, id: \.first!.id) { line in
                        // The cards of a line share its whole width. Most months hold one piece, and a card kept to
                        // its column left the right half of a wide screen blank (Duet's item 15).
                        HStack(alignment: .top, spacing: 12) {
                            ForEach(line) { row in
                                LatestRow(row: row, card: true, alone: line.count == 1, needsConnection: $needsConnection, opening: opening)
                                    .frame(maxWidth: .infinity, alignment: .topLeading)
                            }
                        }
                        .fixedSize(horizontal: false, vertical: true)
                    }
                }
            } else {
                ForEach(Array(section.rows.enumerated()), id: \.element.id) { i, row in
                    if i > 0 { Rectangle().fill(Theme.hair).frame(height: 1) }
                    LatestRow(row: row, card: false, needsConnection: $needsConnection, opening: opening)
                }
            }
        }
    }

    /// The rows in lines of `columns`, in reading order.
    private var lines: [[LatestSection.Row]] {
        stride(from: 0, to: section.rows.count, by: max(1, columns)).map {
            Array(section.rows[$0..<min($0 + max(1, columns), section.rows.count)])
        }
    }
}

extension LatestSection {
    /// The month's own id: its heading, unique in the list (LatestList makes one section a month), or the undated one.
    var key: String { heading ?? "undated" }
}

struct LatestRow: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dynamicTypeSize) private var typeSize
    var row: LatestSection.Row
    /// The website's card (wide windows) or the phone's ruled row.
    var card: Bool
    /// The only card of its line: it has the whole width, so the piece's own line stands under the title.
    var alone = false
    @Binding var needsConnection: Bool
    var opening: (String) -> Void = { _ in }
    @State private var kept = true

    var body: some View {
        let setBack = Availability.of(isKept: kept, online: model.online) == .setBack
        Button {
            if setBack { needsConnection = true; return }
            opening(row.piece.id)
            model.go(LinkRouter(index: model.index!).route(row.piece.url))
        } label: {
            if card { cardLabel } else { rowLabel }
        }
        .id(LatestTarget(pieceID: row.piece.id))
        .listRow(row.piece.id)
        .buttonStyle(.plain)
        .opacity(setBack ? Availability.setBackOpacity : 1)
        .accessibilityHint(setBack ? Text(Words.needsConnection) : Text(""))
        .accessibilityIdentifier("latest-" + row.piece.id)
        .task(id: model.online) { kept = await model.isKept(row.piece) }
    }

    private var rowLabel: some View {
        // At the accessibility sizes the drawing goes under the title, which then has the whole width and wraps by
        // whole words (blind A25: "Artificia / l Minds" beside the drawing at AX5).
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12)) : AnyLayout(HStackLayout(alignment: .top, spacing: 16))
        return layout {
            words.frame(maxWidth: .infinity, alignment: .leading)
            if let pic = row.piece.listPicture {
                StoredImage(url: pic.url, contentMode: .fit, alt: "").frame(width: 112, height: 84).accessibilityHidden(true)
            }
        }
        .padding(.vertical, 18)
        .contentShape(Rectangle())
    }

    /// The card: the drawing on the website's pale tile at the left, the words beside it.
    private var cardLabel: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10)) : AnyLayout(HStackLayout(alignment: .top, spacing: 14))
        return layout {
            ZStack {
                RoundedRectangle(cornerRadius: SiteCard.tileCorner).fill(SiteCard.tile)
                if let pic = row.piece.listPicture {
                    // A drawing on a white sheet takes the tile's tint, as the ones with clear paper do (B18).
                    StoredImage(url: pic.url, tint: .clear, contentMode: .fit, alt: "").blendMode(.multiply)
                        .padding(8)
                }
            }
            .compositingGroup()
            .frame(width: 132, height: 99)
            .accessibilityHidden(true)
            words
                .padding(.top, 6)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(8)
        .frame(maxWidth: .infinity, minHeight: 115, maxHeight: .infinity, alignment: .topLeading)
        .siteCard()
    }

    private var words: some View {
        VStack(alignment: .leading, spacing: 4) {
            if row.isNew { SmallCapsLabel(text: Words.new, color: Theme.red) }
            else if row.isUpdated { SmallCapsLabel(text: Words.updated) }
            // The title in the website's lines: the second line in the softer ink, as the mock sets
            // "Same Camera, New Lens" over "LoRA Fine-Tuning".
            if let lines = model.homeArt.lines(for: row.piece.url) {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(Array(lines.enumerated()), id: \.offset) { i, l in
                        Text(l.text).font(Theme.serif(21, relativeTo: .title3))
                            .foregroundStyle(i == 0 ? Theme.ink : Theme.inkSoft)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .accessibilityElement(children: .combine)
            } else {
                Text(row.piece.title).font(Theme.serif(21, relativeTo: .title3)).foregroundStyle(Theme.ink)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            // As on Home's open card. Beside another card the words would be a narrow, tall column.
            if card, alone, let line = row.piece.line {
                Text(line).font(Theme.serif(16)).lineSpacing(4).foregroundStyle(Theme.inkSoft)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 2)
            }
        }
    }
}
