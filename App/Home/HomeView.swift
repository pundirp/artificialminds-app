import SwiftUI
import AMCore

struct HomeView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let cards = model.index.map(HomeList.cards) ?? []
        GeometryReader { g in
            SpringHome(cards: cards, width: g.size.width, height: g.size.height)
        }
        .refreshable { await model.pullToRefresh() }
    }
}

// MARK: - Shared pieces

struct HomeIntro: View {
    var copy: HomeCopy
    var large = false
    var compact = false
    var headingSize: CGFloat = 26
    var body: some View {
        VStack(alignment: .leading, spacing: compact ? 7 : 12) {
            Text(copy.heading)
                .font(Theme.serif(headingSize, relativeTo: .title))
                .foregroundStyle(Theme.ink)
                .accessibilityAddTraits(.isHeader)
                .padding(.trailing, 40)
            if large && !compact { Spacer(minLength: 16) }
            ForEach(copy.intro, id: \.self) { p in
                Text(p).font(Theme.serif(compact ? 15 : 17)).lineSpacing(compact ? 1 : 4.5).foregroundStyle(Theme.inkSoft)
            }
        }
        // The introduction grows no further than XXXL, as the bands do: at AX1 it still took about two screens of the
        // SE before the first card (blind A28, still in the A retest).
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }
}

struct ContinueStrip: View {
    var compact = true
    @Environment(AppModel.self) private var model
    var body: some View {
        if let c = model.homeStrip {
            Button {
                // Offered to read, it opens at its top, also when it was once read to its end.
                model.nextReaderAtTop = c.isNext
                model.go(.reader(pieceID: c.piece.id, fragment: nil))
                model.nextReaderAtTop = false
            } label: {
                let axis = compact ? AnyLayout(VStackLayout(alignment: .leading, spacing: 5)) : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 16))
                axis {
                    SmallCapsLabel(text: Words.continueReading)
                    VStack(alignment: .leading, spacing: 5) {
                        Text(c.piece.title).font(Theme.serif(17)).foregroundStyle(Theme.ink).multilineTextAlignment(.leading)
                        if !c.isNext {
                            GeometryReader { g in
                                ZStack(alignment: .leading) {
                                    Rectangle().fill(Theme.hair)
                                    Rectangle().fill(Theme.ink).frame(width: g.size.width * c.progress)
                                }
                            }
                            .frame(height: 2)
                            .accessibilityHidden(true)
                        }
                    }
                    .fixedSize(horizontal: !compact, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 12)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("\(Words.continueReading), \(c.piece.title)"))
            .accessibilityIdentifier("continue-reading")
            .accessibilityHint(c.isNext ? Text("") : Text("\(Int(c.progress * 100)) percent read"))
            // UI tests only (step 6, A28): an option measured for the owner; the shipped strip grows with the text.
            .dynamicTypeSize(...(TestSwitch.a28CapContinue ? DynamicTypeSize.xxxLarge : .accessibility5))
        }
    }
}

/// The date line under an open card: "December 2026" (the website shows months on Home).
func monthLine(_ d: PieceDate?) -> String? {
    guard let d, d.precision != .year else { return d.map { String($0.year) } }
    let months = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
    return "\(months[d.month - 1]) \(d.year)"
}

private struct FoldPress: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.background {
            Theme.ink.opacity(configuration.isPressed ? 0.06 : 0).padding(.horizontal, -10)
        }
    }
}

/// The selected card keeps its place. Selecting it again folds it. Read enters the article.
struct OpenCardPanel: View {
    @Environment(AppModel.self) private var model
    var card: HomeCard
    var titleSize: CGFloat = 26
    var horizontal = false
    var drawingHeight: CGFloat = .infinity
    var room: CGFloat = .infinity
    var margins = EdgeInsets()
    var drag: DragGuard
    var close: () -> Void
    /// Goes up with each tap: the chevron beside Read moves once.
    @State private var plays = 0

    var body: some View {
        let art = model.homeArt.card(for: card.piece.url)
        Group {
            if horizontal {
                HStack(alignment: .top, spacing: 18) {
                    drawingButton(art)
                    wordsColumn(art)
                }
            } else {
                DrawingOverWords(room: room - margins.top - margins.bottom) {
                    VStack(alignment: .leading, spacing: 0) { drawingButton(art) }
                    wordsColumn(art)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(margins)
    }

    private func wordsColumn(_ art: HomeArt.Card?) -> some View {
        VStack(alignment: .leading, spacing: 0) { words(art) }
            .fixedSize(horizontal: false, vertical: true)
    }

    private func drawingButton(_ art: HomeArt.Card?) -> some View {
        Button { drag.tap { close() } } label: {
            drawing(art).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Words.close)
        .accessibilityIdentifier("card-close")
    }

    @ViewBuilder private func drawing(_ art: HomeArt.Card?) -> some View {
        if let art, !art.pics.isEmpty {
            ArtDrawing(card: art, playOnOpen: model.tab == .home && model.readerPath.isEmpty
                       && model.openHomeCard == card.id && !model.showSearch && !model.showSettings
                       && model.presentedExperiment == nil && model.presentedPicture == nil)
                .frame(maxWidth: drawingHeight * CGFloat(art.far > 0 ? art.far : 1.5))
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityHidden(true)
        } else if let pic = card.picture {
            StoredImage(url: pic.url, contentMode: .fit, alt: pic.alt)
                .aspectRatio(pic.aspect ?? 1.4, contentMode: .fit)
                .frame(maxWidth: .infinity)
        }
    }

    @ViewBuilder private func words(_ art: HomeArt.Card?) -> some View {
        Button { drag.tap { close() } } label: {
            Text(openTitle(art))
                .padding(.top, horizontal ? 0 : titleSize * 0.875)
                .padding(.bottom, titleSize * 0.375)
                .frame(minHeight: 44).contentShape(Rectangle())
        }
            .buttonStyle(FoldPress()).multilineTextAlignment(.leading)
            .accessibilityIdentifier("open-card-title")
            .font(Theme.serif(titleSize, relativeTo: .title2))
            .lineSpacing(titleSize * 0.12)
            .foregroundStyle(Theme.red)
            .accessibilityAddTraits(.isHeader)
            .modifier(OpeningWords())
        if let line = card.piece.card?.line ?? card.piece.description {
            Text(line).font(Theme.serif(16)).lineSpacing(16 * 0.6 - 4).foregroundStyle(Theme.inkSoft)
                .accessibilityIdentifier("open-card-line")
                .contentShape(Rectangle()).onTapGesture { drag.tap { close() } }
                .modifier(OpeningWords())
        }
        foot(art).padding(.top, 10)
            .background {
                Button { drag.tap { close() } } label: {
                    Color.clear.contentShape(Rectangle())
                }
                .buttonStyle(.plain).accessibilityHidden(true)
            }
            .modifier(OpeningWords())
    }

    /// The date and the minutes at the left, Read at the right end of the same line. "Open the gallery" is longer and
    /// keeps a line of its own, as Read does where large text leaves no room for both.
    @ViewBuilder private func foot(_ art: HomeArt.Card?) -> some View {
        if let when = whenLine(art) {
            let date = Text(when).font(Theme.serif(16)).foregroundStyle(Theme.grey).accessibilityIdentifier("open-card-date").allowsHitTesting(false)
            let stacked = VStack(alignment: .leading, spacing: 6) { date; wayIn }
            if card.opensGallery {
                stacked
            } else {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline, spacing: 0) {
                        date.lineLimit(1).fixedSize()
                        Spacer(minLength: 12)
                        wayIn.fixedSize()
                    }
                    stacked
                }
            }
        } else {
            wayIn
        }
    }

    private var wayIn: some View {
        Button { drag.tap { open() } } label: {
            HStack(spacing: 4) {
                Text(card.opensGallery ? Words.openGallery : Words.read).font(Theme.sans(17, weight: .semibold))
                MovingInk("am-chevron-right", size: 16, plays: plays)
            }.frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(Theme.ink)
        .accessibilityLabel(Text("\(card.opensGallery ? Words.openGallery : Words.read), \(card.piece.title)"))
        .accessibilityIdentifier("open-card-read")
    }

    /// "September 2026 · 21 min"; the date alone where the piece has no minutes.
    private func whenLine(_ art: HomeArt.Card?) -> String? {
        let parts = [art?.when ?? monthLine(card.piece.date), ReadingMinutes.of(card.piece).map(Words.minutes)].compactMap { $0 }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    /// The open card's title in the website's lines ("Same Camera, New Lens" / "LoRA Fine-Tuning").
    private func openTitle(_ art: HomeArt.Card?) -> String {
        if card.opensGallery { return card.piece.title }
        guard let art, art.lines.count > 1 else { return card.piece.title }
        return art.lines.map(\.text).joined(separator: "\n")
    }

    func open() {
        plays += 1
        model.openHomeCard = card.id
        model.go(card.opensGallery ? .gallery : .reader(pieceID: card.piece.id, fragment: nil))
    }
}

/// The drawing, then the words. Where the two are taller than `room`, the drawing gives way, in the middle of the card and
/// down to 120 points; a card that is still taller, at the largest text, keeps its whole drawing.
private struct DrawingOverWords: SwiftUI.Layout {
    var room: CGFloat
    private let least: CGFloat = 120

    private func sizes(_ width: CGFloat?, _ views: LayoutSubviews) -> (drawing: CGSize, words: CGSize) {
        let words = views[1].sizeThatFits(ProposedViewSize(width: width, height: nil))
        let whole = views[0].sizeThatFits(ProposedViewSize(width: width, height: nil))
        let left = room - words.height
        guard whole.height > left, left >= least, whole.height > 0 else { return (whole, words) }
        return (views[0].sizeThatFits(ProposedViewSize(width: whole.width * left / whole.height, height: nil)), words)
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: LayoutSubviews, cache: inout ()) -> CGSize {
        let s = sizes(proposal.width, subviews)
        return CGSize(width: proposal.width ?? max(s.drawing.width, s.words.width), height: s.drawing.height + s.words.height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: LayoutSubviews, cache: inout ()) {
        let s = sizes(bounds.width, subviews)
        subviews[0].place(at: CGPoint(x: bounds.midX, y: bounds.minY), anchor: .top, proposal: ProposedViewSize(s.drawing))
        subviews[1].place(at: CGPoint(x: bounds.minX, y: bounds.minY + s.drawing.height), proposal: ProposedViewSize(width: bounds.width, height: nil))
    }
}

// MARK: A card opens

/// A card that opens. Its picture is there at full strength from the first frame, in the window the growing band leaves it
/// (the owner, 22 December 2026: no picture comes up from under white); its words fade in after (OpeningWords).
private struct CardOpening: Transition {
    /// The height the card grows from; nil where it does not grow (beside the iPad's list).
    var from: CGFloat?
    func body(content: Content, phase: TransitionPhase) -> some View {
        content
            .environment(\.cardWordsShown, phase.isIdentity)
            .clipShape(GrowingWindow(from: from ?? 0, share: from == nil || phase.isIdentity ? 1 : 0))
    }
}

/// A card that closes shows no more than its shrinking place, so its words never lie under the bands that rise.
private struct CardClosing: Transition {
    var to: CGFloat
    func body(content: Content, phase: TransitionPhase) -> some View {
        content.clipShape(GrowingWindow(from: to, share: phase.isIdentity ? 1 : 0))
    }
}

/// The card's top part, from `from` points high (share 0) to the whole of it (share 1).
private struct GrowingWindow: Shape {
    var from: CGFloat
    var share: CGFloat
    var animatableData: CGFloat { get { share } set { share = newValue } }
    func path(in r: CGRect) -> Path {
        // Whole, and a little more, once open: nothing a drawing's motion shows past its edge is cut.
        guard share < 1 else { return Path(r.insetBy(dx: -200, dy: -200)) }
        return Path(CGRect(x: r.minX, y: r.minY, width: r.width, height: from + (r.height - from) * share))
    }
}

private struct CardWordsShown: EnvironmentKey { static let defaultValue = true }
private extension EnvironmentValues {
    var cardWordsShown: Bool { get { self[CardWordsShown.self] } set { self[CardWordsShown.self] = newValue } }
}

/// The words of a card that opens fade in once it has begun to grow.
private struct OpeningWords: ViewModifier {
    @Environment(\.cardWordsShown) private var shown
    func body(content: Content) -> some View {
        content.animation(.easeOut(duration: HomeMotion.open - HomeMotion.wordsDelay).delay(HomeMotion.wordsDelay)) {
            $0.opacity(shown ? 1 : 0)
        }
    }
}

/// A band's closed title as the website sets it (its own breaks for cards 7 and 12).
func closedTitle(_ card: HomeCard, _ art: HomeArt.Card?) -> String {
    if card.opensGallery { return card.piece.title }
    guard let art, !art.closed.isEmpty else { return card.piece.title }
    return art.closed.joined(separator: "\n")
}

/// A closed band: number, title, and the picture's slice at the right, cropped as the website crops it.
/// The title is never cut and never shrunk: it wraps as the website's does (`.c-title`, line height 1.18), and a band
/// whose title needs more lines than the band has room for grows just enough to hold it (blind A05, B-15, C-05: "Who
/// Killed Aldous Finch? / A Transformer Explainer" on the SE, the iPad mini and the Duo; B-16, B-17 at large text).
/// A band is a compact label (the open card and the reader carry the reading): its number and title follow the text
/// size up to the largest standard size (XXXL) and stop there, so at the accessibility sizes a title still wraps by
/// whole words beside its slice instead of being cut to "3 Who…" (blind A24).
struct BandRow: View {
    @Environment(\.springHighlight) private var highlighted
    @Environment(AppModel.self) private var model
    var card: HomeCard
    var height: CGFloat
    var sliceWidth: CGFloat
    var titleSize: CGFloat
    var numbered = false
    var isOpen = false
    /// First paint: the slice is drawn from the top down once `unrolled` turns true, after `unrollDelay`.
    var unrolled = true
    var unrollDelay: Double = 0
    /// The height the number and the title need at this width and text size (measured; it never depends on the
    /// band's own height, so measuring it cannot feed back into the layout).
    @State private var wordsHeight: CGFloat = 0
    /// The row's whole width, when the caller knows it: the slice then gives way so the longest word of the title fits.
    var rowWidth: CGFloat? = nil
    /// The width the number and the longest word of the title need side by side (measured at the current text size).
    @State private var wordsFloor: CGFloat = 0

    var body: some View {
        let art = model.homeArt.card(for: card.piece.url)
        let rowHeight = max(height, ceil(wordsHeight))
        // The slice is narrowed when the words would otherwise break inside a word (blind B retest R2-B-07, B-16, B-17:
        // "Still / Point / Galler / y" on the iPad mini in a 628-point window at the default size, and full screen at
        // XXXL and AX3). The picture strip is cropped a little more; a word is never broken.
        let shownSlice = rowWidth.map { max(0, min(sliceWidth, $0 - ceil(wordsFloor))) } ?? sliceWidth
        // The title is centred beside its picture, so one line does not sit high in the row (Duet's B34).
        HStack(alignment: .center, spacing: 0) {
            words(art)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { wordsHeight = $0 }
                .background(alignment: .topLeading) { wordsFloorProbe(art) }
            slice(art, rowHeight: rowHeight, width: shownSlice)
        }
        .onChange(of: wordsFloor) { _, need in
            // UI tests only: what the words need and what they have, read by the tests (R2-B-07).
            if AppModel.uiTesting, let rowWidth {
                model.trace("band \(card.number) words need \(Int(need.rounded(.up))) have \(Int((rowWidth - shownSlice).rounded(.down)))")
            }
        }
        .frame(height: rowHeight, alignment: .top)
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("\(card.piece.title)"))
        .accessibilityAddTraits(isOpen ? [.isButton, .isSelected] : .isButton)   // the open band is not shown by red alone (S-18)
        .accessibilityIdentifier("band-\(card.number)")
    }

    private func words(_ art: HomeArt.Card?) -> some View {
        HStack(alignment: .top, spacing: 0) {
            if numbered {
                Text(card.number).font(Theme.serif(titleSize)).foregroundStyle(highlighted ? Theme.red : Theme.ink).frame(width: 42)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(closedTitle(card, art))
                    .font(Theme.serif(titleSize).leading(.tight))
                    .foregroundStyle(isOpen || highlighted ? Theme.red : Theme.ink)
                    .accessibilityIdentifier("band-title-\(card.number)")
                if numbered, let date = art?.when ?? monthLine(card.piece.date) {
                    SmallCapsLabel(text: date, color: highlighted ? Theme.red : Theme.grey)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 10)
            .padding(.leading, numbered ? 0 : 12)
            .padding(.trailing, 10)
        }
        .fixedSize(horizontal: false, vertical: true)
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }

    /// Hidden: the number and each word of the title, unwrapped, in the same fonts and spacing as `words`; its width is
    /// the narrowest the words column can be without breaking a word.
    private func wordsFloorProbe(_ art: HomeArt.Card?) -> some View {
        let longest = closedTitle(card, art).split(whereSeparator: { $0 == " " || $0 == "\n" }).map(String.init)
        return HStack(alignment: .top, spacing: 0) {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(longest.enumerated()), id: \.offset) { _, w in
                    Text(w).font(Theme.serif(titleSize).leading(.tight)).fixedSize()
                }
            }
            .padding(.trailing, 10)
        }
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .fixedSize()
        .hidden()
        .accessibilityHidden(true)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { wordsFloor = $0 + (numbered ? 43 : 13) }
    }

    private func slice(_ art: HomeArt.Card?, rowHeight: CGFloat, width sliceWidth: CGFloat) -> some View {
        Group {
            if let art, !art.pics.isEmpty {
                ArtSlice(card: art)
            } else if let pic = card.picture {
                StoredImage(url: pic.url, alt: "")
            }
        }
        .frame(width: sliceWidth, height: rowHeight)
        .clipped()
        .mask(alignment: .top) {
            Rectangle().frame(height: unrolled ? rowHeight : 0)
                .animation(.timingCurve(0.2, 0.7, 0.1, 1, duration: HomeMotion.unroll).delay(unrollDelay), value: unrolled)
        }
        .accessibilityHidden(true)
    }
}

/// The slice of a band: one picture placed as the website's frameB places it, or the gallery's six cells.
struct ArtSlice: View {
    @Environment(\.springZoom) private var zoom
    var card: HomeArt.Card

    var body: some View {
        GeometryReader { g in
            let w = g.size.width, h = g.size.height
            if card.kind == .mosaic {
                let n = min(6, card.pics.count)
                let cw = max(1, (w - CGFloat(n - 1)) / CGFloat(max(1, n)))
                HStack(spacing: 1) {
                    ForEach(0..<n, id: \.self) { i in
                        PlacedPicture(pic: card.pics[i], placement: SliceFrame.cell(card, index: i, w: Double(cw), h: Double(h), hover: zoom),
                                      box: CGSize(width: cw, height: h))
                            .clipped()
                    }
                }
                .background(Theme.paper)
            } else {
                PlacedPicture(pic: card.pics[0], second: card.kind == .layers && card.pics.count > 1 ? card.pics[1] : nil,
                              placement: SliceFrame.single(card, w: Double(w), h: Double(h), hover: zoom), clip: card.frame?.bclip,
                              box: CGSize(width: w, height: h))
                    .clipped()
            }
        }
    }
}

/// A picture drawn at a placement inside its box (scale and top left corner), on its tint. `second` is drawn over
/// it at the same place (card 4's two layers); `clip` keeps only that part of the picture ([l, t, r, b]).
struct PlacedPicture: View {
    var pic: HomeArt.Pic
    var second: HomeArt.Pic? = nil
    var placement: SlicePlacement?
    var clip: [Double]? = nil
    /// The window the picture is placed in. A fixed frame with top-leading alignment, so the picture's corner is the
    /// window's corner before the offset (a flexible frame took the picture's size and was centred: CI, sitting 3).
    var box: CGSize

    var body: some View {
        let tint = Color(css: pic.tint) ?? Theme.tint
        if let pl = placement {
            let w = CGFloat(pl.width), h = CGFloat(pl.height)
            ZStack(alignment: .topLeading) {
                StoredImage(url: pic.url, tint: .clear, alt: "")
                if let second { StoredImage(url: second.url, tint: .clear, alt: "") }
            }
            .frame(width: w, height: h)
            .mask(alignment: .topLeading) {
                if let c = clip, c.count == 4 {
                    Rectangle()
                        .frame(width: w * CGFloat(c[2] - c[0]), height: h * CGFloat(c[3] - c[1]))
                        .offset(x: w * CGFloat(c[0]), y: h * CGFloat(c[1]))
                } else {
                    Rectangle()
                }
            }
            .offset(x: CGFloat(pl.x), y: CGFloat(pl.y))
            .frame(width: box.width, height: box.height, alignment: .topLeading)
            // A drawing narrower than its slice stands on paper: the tint showed as a grey bar at each side of its
            // white sheet (the Law and Attention rows, as B18 in the Menu).
            .background(pl.x > 0.5 || CGFloat(pl.x) + w < box.width - 0.5 ? Theme.paper : tint.opacity(0.25))
        } else {
            StoredImage(url: pic.url, tint: tint.opacity(0.25), alt: "")
                .frame(width: box.width, height: box.height)
        }
    }
}

/// The open card's drawing: one picture; the gallery's six as the website's grid (a large picture, one beside it,
/// three under them; the sixth only shows as a slice); the pair side by side; the two layers one over the other.
struct ArtDrawing: View {
    var card: HomeArt.Card
    /// The card's motion plays while the card is open (the website's CardFX).
    var playOnOpen = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var phase
    @State private var visible = false
    @State private var testTimeUp = false
    private var playing: Bool { playOnOpen && visible && phase == .active && !testTimeUp }

    var body: some View {
        let far = CGFloat(card.far > 0 ? card.far : 1.5)
        Color.clear
            .onScrollVisibilityChange(threshold: 0.01) { visible = $0 }
            .task(id: card.address) {
                // Only automation needs the view to become idle for UI queries.
                guard AppModel.uiTesting else { return }
                testTimeUp = false
                do { try await Task.sleep(for: .seconds(8)) } catch { return }
                testTimeUp = true
            }
            .aspectRatio(far, contentMode: .fit)
            .overlay {
                GeometryReader { g in
                    let h = g.size.height
                    switch card.kind {
                    case .mosaic where card.pics.count >= 5:
                        GalleryTurn(card: card, playing: playing && !reduceMotion)
                    case .pair where card.pics.count >= 2:
                        HStack(spacing: 0) {
                            StoredImage(url: card.pics[0].url, tint: .clear, contentMode: .fit, alt: card.pics[0].alt).frame(width: h, height: h)
                            Spacer(minLength: 0)
                            StoredImage(url: card.pics[1].url, tint: .clear, contentMode: .fit, alt: card.pics[1].alt)
                                .overlay { if card.address.lastPathComponent == "a-talking-machine-of-your-own.html" && playing { LatticeFlashes(url: card.pics[1].url, still: reduceMotion) } }
                                .frame(width: h, height: h)
                        }
                    case .layers where card.pics.count >= 2:
                        ZStack {
                            StoredImage(url: card.pics[0].url, tint: .clear, contentMode: .fit, alt: "")
                            // Card 4: the machine hand writes (CardMotion.hand), unless motion is reduced.
                            MovingHand(url: card.pics[1].url, playing: playing && card.address.lastPathComponent == "a-likely-story.html" && !reduceMotion)
                        }
                    default:
                        StoredImage(url: card.pics[0].url, tint: (Color(css: card.pics[0].tint) ?? Theme.tint).opacity(0.25),
                                    contentMode: .fit, alt: card.pics[0].alt)
                            .overlay {
                                // Card 6: the lamp in the manor's window breathes; with Reduce Motion it stays lit.
                                if card.address.lastPathComponent == "who-killed-aldous-finch.html" && playing { Lamp(still: reduceMotion) }
                                if card.address.lastPathComponent == "can-artificial-minds-feel.html" && playing { PhoneGlow(still: reduceMotion) }
                                if card.address.lastPathComponent == "who-learns-faster-a-toddler-or-a-chatbot.html" && playing { RootPulses(still: reduceMotion) }
                                if card.address.lastPathComponent == "ai-future-canon.html" && playing { ReaderFoot(drawing: card.pics[0].url, still: reduceMotion) }
                                if card.address.lastPathComponent == "same-camera-new-lens.html" && playing { LensGreeting(drawing: card.pics[0].url, still: reduceMotion) }
                                if card.address.lastPathComponent == "folding-a-protein-folding-a-shirt.html" && playing { ArmShake(drawing: card.pics[0].url, still: reduceMotion) }
                                if card.address.lastPathComponent == "your-order-is-on-the-truck.html" && playing { TruckGust(drawing: card.pics[0].url, still: reduceMotion) }
                            }
                    }
                }
            }
            // The drawings and their motions keep their colours under Smart Invert (hunt app-review-5).
            .accessibilityIgnoresInvertColors()
    }

}

/// Five visible windows and one waiting picture. Move the windows, keeping each
/// image at its natural aspect ratio throughout the change of size.
private struct GalleryTurn: View {
    let card: HomeArt.Card
    let playing: Bool
    @State private var turn = 0

    var body: some View {
        GeometryReader { frame in
            let w = max(0, (frame.size.width-4)/3), h = max(0, (frame.size.height-4)/3)
            let slots = [
                CGRect(x: 0, y: 0, width: 2*w+2, height: 2*h+2),
                CGRect(x: 2*w+4, y: 0, width: w, height: 2*h+2),
                CGRect(x: 0, y: 2*h+4, width: w, height: h),
                CGRect(x: w+2, y: 2*h+4, width: w, height: h),
                CGRect(x: 2*w+4, y: 2*h+4, width: w, height: h)
            ]
            ZStack(alignment: .topLeading) {
                ForEach(0..<min(6, card.pics.count), id: \.self) { index in
                    let station = (index + turn) % 6
                    let rect = slots[min(station, 4)]
                    let pic = card.pics[index]
                    StoredImage(url: pic.url, tint: (Color(css: pic.tint) ?? Theme.tint).opacity(0.25),
                                contentMode: .fill, alt: "")
                        .frame(width: rect.width, height: rect.height)
                        .clipped()
                        .offset(x: rect.minX, y: rect.minY)
                        .animation(station > 0 && station < 5 ? Theme.change(2) : nil, value: turn)
                        .opacity(station < 5 ? 1 : 0)
                        .animation(.easeInOut(duration: 1.2), value: turn)
                }
            }
            .frame(width: frame.size.width, height: frame.size.height, alignment: .topLeading)
            .background(Theme.paper)
            .clipped()
        }
        .task(id: playing) {
            guard playing, card.pics.count >= 6 else { return }
            do {
                try await Task.sleep(for: .seconds(HomeMotion.open))
                while !Task.isCancelled {
                    turn = (turn+1) % 6
                    try await Task.sleep(for: .seconds(Double.random(in: 14...18)))
                }
            } catch { return }
        }
    }
}

/// The width of a band's slice, as the website's `--tz`: the band's height times the picture's share, and for the
/// gallery's six at most what leaves the words `minWords` points.
func sliceWidth(_ card: HomeCard, rowWidth: CGFloat, band: CGFloat, pr: Double, pr1: Double, minWords: CGFloat) -> CGFloat {
    if card.opensGallery { return max(0, rowWidth - max(rowWidth - band * CGFloat(pr1), minWords)) }
    return min(band * CGFloat(pr), max(0, rowWidth - minWords))
}

// MARK: - One Home, with a single selection and a separate, explicit preference

private struct SpringHome: View {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    let cards: [HomeCard]
    let width: CGFloat
    let height: CGFloat
    @AppStorage("introDismissed") private var introDismissed = false
    @State private var unrolled = false
    @State private var arrival: Date?
    @State private var drag = DragGuard()
    @State private var list = ListHandle()

    private var open: String? { cards.first { $0.id == model.openHomeCard }?.id }
    private var tucked: Bool { introDismissed || open != nil }
    private var bandHeight: CGFloat { model.homeArt.bandHeight(width: width) }
    private var layout: HomeGeometry {
        HomeGeometry(width: width, height: height, count: cards.count, largeText: typeSize > .large,
                     tucked: tucked, selected: open != nil, folder: !model.usesPhoneTabs)
    }

    var body: some View {
        Group {
            if layout.columns {
                VStack(spacing: 0) {
                    TabOfflineNotice()
                    ContinueStrip(compact: false)
                    GeometryReader { g in
                        shelf(height: max(1, g.size.height))
                    }
                }
                .padding(.horizontal, layout.margin)
                .padding(.vertical, 16)
            } else {
                rows
            }
        }
        .onAppear { unrolled = true }
        .onChange(of: tucked) { _, value in arrival = value ? Date() : nil }
        .onChange(of: model.backToTop) { _, r in
            guard r.tab == .home else { return }
            if r.collapse { model.openHomeCard = nil }
            model.homeTopCard = nil
            if !layout.columns {
                list.go(to: .top, reduceMotion ? .atOnce : r.collapse ? .withACard : .usual) { model.homeTopCard = nil }
            }
        }
    }

    private func introduction(side: Bool, compact: Bool = false) -> some View {
        HomeIntro(copy: model.index?.home ?? .fallback, large: side, compact: compact,
                  headingSize: compact ? 22 : height >= 760 && width >= 700 && layout.introduction >= 340 ? 40 : 26)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, side ? 18 : 10)
            .padding(.vertical, 16)
            .overlay(alignment: .topTrailing) {
                SpringClose {
                    withAnimation(reduceMotion ? nil : Theme.change(HomeMotion.open)) { introDismissed = true }
                }
                .padding(.trailing, side ? 6 : 0).padding(.top, side ? 6 : 10)
                .accessibilityLabel(Words.close)
                .accessibilityIdentifier("intro-close")
            }
    }

    private func tab(side: Bool) -> some View {
        IntroductionTab(side: side, arrival: arrival) {
            withAnimation(reduceMotion ? nil : Theme.change(HomeMotion.open)) {
                model.openHomeCard = nil
                model.homeTopCard = nil
                introDismissed = false
            }
            if !side { list.go(to: .top, .atOnce) }
        }
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }

    private var rows: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Color.clear.frame(height: 0).id(BackToTop.anchor)
                    TabOfflineNotice()
                    ContinueStrip(compact: width < 740 || typeSize > .large).padding(.horizontal, width < 600 ? Layout.side : layout.margin)
                    if !tucked {
                        introduction(side: false).padding(.horizontal, layout.margin)
                    } else if !model.usesPhoneTabs {
                        tab(side: false).padding(.leading, layout.margin + 18).padding(.top, 8).zIndex(1)
                    }
                    VStack(spacing: 0) {
                        ForEach(Array(cards.enumerated()), id: \.element.id) { i, card in
                            VStack(spacing: 0) {
                                if i > 0 { Rectangle().fill(Theme.hair).frame(height: 1) }
                                if open == card.id {
                                    expanded(card, room: height, side: false).transition(openTransition)
                                } else {
                                    closedBand(card, index: i).transition(closedTransition)
                                }
                            }
                            .geometryGroup().id(card.id).listRow(card.id)
                        }
                    }
                    .scrollTargetLayout()
                    .paperDeck()
                    .padding(.horizontal, layout.margin)
                    .padding(.bottom, 24)
                }
                .watchesDrags(drag).knownTo(list)
            }
            .modifier(NoteHomeTop(cards: cards, list: list))
            .task(id: width) {
                // A nil anchor means the reader chose the top, even with a low article open.
                let id = model.homeTopCard
                await Task.yield()
                guard !Task.isCancelled, id == model.homeTopCard else { return }
                if let id { proxy.scrollTo(id, anchor: .top) }
                else { proxy.scrollTo(BackToTop.anchor, anchor: .top) }
            }
        }
    }

    private func shelf(height: CGFloat) -> some View {
        let size = layout
        return HStack(alignment: .top, spacing: 0) {
            if tucked && !model.usesPhoneTabs { tab(side: true).padding(.top, 33).zIndex(1) }
            HStack(spacing: 0) {
                if !tucked {
                    ScrollView {
                        introduction(side: true, compact: height < 505).frame(minHeight: height, alignment: .top)
                    }
                    .scrollBounceBehavior(.basedOnSize)
                    .frame(width: size.introduction)
                }
                ForEach(cards) { card in
                    Group {
                        if card.id == open {
                            ScrollView {
                                expanded(card, room: height, side: true)
                            }
                            .scrollBounceBehavior(.basedOnSize)
                            .frame(width: size.expanded)
                        } else {
                            Button { toggle(card) } label: {
                                BookSpine(unrolled: unrolled || reduceMotion, card: card, width: size.book, height: height)
                            }
                            .buttonStyle(SpringCardStyle())
                            .accessibilityIdentifier("band-\(card.number)")
                        }
                    }
                    .overlay(alignment: .leading) { Rectangle().fill(Theme.hair).frame(width: 1).allowsHitTesting(false) }
                }
            }
            .frame(height: height)
            .paperDeck()
        }
        .watchesDrags(drag)
    }

    private func expanded(_ card: HomeCard, room: CGFloat, side: Bool) -> some View {
        let short = !side && height < 450 && width >= 600
        let pad: CGFloat = side ? 22 : 16
        return OpenCardPanel(card: card, titleSize: short ? 22 : 26, horizontal: short,
                             drawingHeight: side ? room * 0.58 : short ? height * 0.64 : min(510, height * 0.52),
                             room: room, margins: EdgeInsets(top: width >= 600 ? 32 : 16, leading: pad, bottom: 16, trailing: pad),
                             drag: drag, close: { toggle(card) })
            .frame(minHeight: side ? room : nil)
            .overlay(alignment: .top) { Rectangle().fill(Theme.red).frame(height: 2).allowsHitTesting(false) }
            .overlay(alignment: .topLeading) {
                if width >= 600 {
                    Text(card.number).font(Theme.serif(22)).foregroundStyle(Theme.red)
                        .frame(height: 44).padding(.top, 6).padding(.leading, 12)
                        .allowsHitTesting(false)
                }
            }
    }

    /// The card opens with its picture there and its words after; closing, it goes at once, inside its shrinking place.
    private var openTransition: AnyTransition {
        if reduceMotion { return .identity }
        let out = Animation.easeOut(duration: HomeMotion.sliceFade)
        return .asymmetric(insertion: AnyTransition(CardOpening(from: bandHeight)), removal: AnyTransition.opacity.animation(out).combined(with: AnyTransition(CardClosing(to: bandHeight))))
    }

    /// The band gives way to its card at once: the card's picture is already there.
    private var closedTransition: AnyTransition {
        reduceMotion ? .identity : .asymmetric(insertion: AnyTransition.opacity.animation(.easeOut(duration: HomeMotion.sliceFade)), removal: .identity)
    }

    private func closedBand(_ card: HomeCard, index i: Int) -> some View {
        let slice = sliceWidth(card, rowWidth: layout.deck, band: bandHeight,
                               pr: model.homeArt.pr, pr1: model.homeArt.pr1, minWords: width >= 600 ? 280 : 140)
        let title = width >= 600 ? 21 : max(13.09, min(width * 0.041, 15.98))
        return Button { toggle(card) } label: {
            BandRow(card: card, height: bandHeight, sliceWidth: slice, titleSize: title, numbered: width >= 600,
                    unrolled: unrolled || reduceMotion, unrollDelay: HomeMotion.unrollDelay(index: i), rowWidth: layout.deck)
        }
        .buttonStyle(SpringCardStyle())
        .accessibilityIdentifier("band-\(card.number)")
    }

    private func toggle(_ card: HomeCard) {
        let id = card.id, closing = open == id
        let destination = closing ? nil : id
        withAnimation(reduceMotion ? nil : Theme.change(HomeMotion.open)) {
            model.openHomeCard = destination
        }
        let top = id == cards.first?.id ? nil : id
        model.homeTopCard = top
        if !layout.columns {
            list.go(to: .row(id), reduceMotion ? .atOnce : .withACard, after: 0.05) {
                if open == destination { model.homeTopCard = top }
            }
        }
    }
}

/// Card 4's machine hand, sliding along the line with its pen bobbing about the nib (the website's handPose).
struct MovingHand: View {
    var url: URL
    var playing: Bool
    @State private var start = Date()

    var body: some View {
        TimelineView(.animation(paused: !playing)) { tl in
            let p = playing ? CardMotion.hand(tl.date.timeIntervalSince(start)) : CardMotion.hand(0)
            GeometryReader { g in
                StoredImage(url: url, tint: .clear, contentMode: .fit, alt: "")
                    .rotationEffect(.degrees(p.r), anchor: UnitPoint(x: CardMotion.nib.x / 100, y: CardMotion.nib.y / 100))
                    .offset(x: g.size.width * (p.px + p.bx) / 100, y: g.size.height * (p.py + p.by) / 100)
            }
        }
        .onAppear { start = Date() }
    }
}

/// Card 6's lamp: a halo, the pane's glow and the light on the snow, breathing once every 4.444 s.
struct Lamp: View {
    var still: Bool
    @State private var start = Date()

    var body: some View {
        TimelineView(.animation(paused: still)) { tl in
            let level = still ? 1 : CardMotion.lampLevel(tl.date.timeIntervalSince(start))
            GeometryReader { g in
                let w = g.size.width, h = g.size.height
                let x = w * CardMotion.lamp.x / 100, y = h * CardMotion.lamp.y / 100
                ZStack {
                    RadialGradient(colors: [Color(red: 249/255, green: 233/255, blue: 232/255).opacity(0.42),
                                            Color(red: 219/255, green: 125/255, blue: 119/255).opacity(0.22),
                                            Color(red: 219/255, green: 125/255, blue: 119/255).opacity(0)],
                                   center: .center, startRadius: 0, endRadius: w * 0.06)
                        .frame(width: w * 0.12, height: w * 0.12).position(x: x, y: y)
                    RadialGradient(colors: [Color(red: 252/255, green: 244/255, blue: 243/255).opacity(0.92),
                                            Color(red: 249/255, green: 233/255, blue: 232/255).opacity(0.55),
                                            Color(red: 249/255, green: 233/255, blue: 232/255).opacity(0)],
                                   center: .center, startRadius: 0, endRadius: w * 0.02)
                        .frame(width: w * 0.04, height: w * 0.04).position(x: x, y: y)
                    Ellipse().fill(RadialGradient(colors: [Color(red: 249/255, green: 233/255, blue: 232/255).opacity(0.3),
                                                           Color(red: 219/255, green: 125/255, blue: 119/255).opacity(0)],
                                                  center: .center, startRadius: 0, endRadius: w * 0.045))
                        .frame(width: w * 0.09, height: h * 0.0335).position(x: x, y: h * CardMotion.lamp.castY / 100)
                }
                .opacity(level)
            }
        }
        .allowsHitTesting(false)
        .onAppear { start = Date() }
    }
}

/// The mock's open band: the red line over it, its number in red, then the open card.
/// Notes which band is at the top of a Home list, for a turn of the phone and a relaunch (A04, C-21). It only notes;
/// it never drives the scroll, so nothing fights the opening of a card (review S-10). Band 1 at the top is noted as
/// the top itself, so the introduction and Continue reading come back with it (review S-09).
struct NoteHomeTop: ViewModifier {
    @Environment(AppModel.self) private var model
    var cards: [HomeCard]
    var list: ListHandle
    /// What is noted is a move that somebody made: a finger, the clock, VoiceOver, a key, a card that a tap opened. What comes into view
    /// because the layout changed is not: a turn of the phone, which gives the list a new height a moment before the other layout
    /// takes over, or that layout putting the place back. Noted, each turn moved Home by one card and the next start opened there
    /// (Duet's sixth walk). A list scrolled to the noted band but stopped short at its end did the same (blind A04 on the Pro Max in
    /// the A retest). The scroll phase alone does not tell: it stays idle when a tap on the clock brings the list to its top (Duet's
    /// seventh walk). So a move is also where the list stands elsewhere, with its window and its length as they were.
    private struct Stand: Equatable { var y: CGFloat, window: CGSize, length: CGSize }
    /// A plain box: noting it draws nothing.
    private final class Rest {
        var moves = false
        var first: String?
        /// When the list last came or changed its size, and when it last stood elsewhere without that.
        var laidOut = Date.distantFuture, moved = Date.distantPast
    }
    @State private var rest = Rest()

    func body(content: Content) -> some View {
        content
            .onAppear { rest.laidOut = Date() }
            // A layout going away in the middle of a glide notes nothing more (hunt ui-matrix-2).
            .onDisappear { rest.moves = false; rest.laidOut = .distantFuture }
            .onScrollPhaseChange { _, phase in rest.moves = phase != .idle }
            .onScrollGeometryChange(for: Stand.self, of: { Stand(y: $0.contentOffset.y + $0.contentInsets.top, window: $0.containerSize, length: $0.contentSize) }) { was, now in
                guard was.window == now.window, was.length == now.length else { rest.laidOut = Date(); return }
                guard rest.moves || Date().timeIntervalSince(rest.laidOut) > 0.5 else { return }
                rest.moved = Date()
                if now.y <= 1 { rest.first = cards.first?.id }
                note()
            }
            .onScrollTargetVisibilityChange(idType: String.self) { ids in
                // No band in view at all is a list being taken down or not laid out, not a place: the place noted stays
                // (hunt ui-matrix-2). Scrolling up to the introduction passes band 1, which notes the top.
                guard let first = cards.first(where: { ids.contains($0.id) }) else { return }
                rest.first = first.id
                // It is told just before or just after the move itself.
                if rest.moves || Date().timeIntervalSince(rest.moved) < 0.1 { note() }
            }
    }

    private func note() {
        guard !list.returningToTop, let first = rest.first else { return }
        let top = first == cards.first?.id ? nil : first
        if model.homeTopCard != top { model.homeTopCard = top }
    }
}
