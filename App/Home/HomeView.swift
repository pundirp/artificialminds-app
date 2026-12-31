import SwiftUI
import AMCore

/// Home, drawn by the app from the index (mock round 7, "Home, drawn by the app"). Two layouts by
/// window width: bands under 600, and from 600 the titled list beside the open card.
/// The mock's columns from 1000 points are gone: on an iPad they were strips of pictures 44 points wide with no titles
/// and no introduction (Duet's B8). Every iPad now has the list with its titles, as the iPhone has.
///
/// Not yet to the mock: the slices are cropped centred, because the website's hand framing
/// (`frame`, `ink`, `bs`...) and the gallery's six-picture mosaic are not in the index yet; the
/// card motions (CardFX) are not played (mock "Not yet right").
struct HomeView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let cards = model.index.map(HomeList.cards) ?? []
        // The width comes from a GeometryReader, not from state set by onGeometryChange: on the
        // iPhone simulator that feedback re-ran this body without end and the app never went idle
        // (sitting 2, CI run 1).
        GeometryReader { g in
            let width = g.size.width.rounded()
            Group {
                switch Layout.home(width: Double(width)) {
                case .bands: HomeBands(cards: cards, width: width, height: g.size.height)
                case .split, .columns: HomeSplit(cards: cards, width: width, height: g.size.height)
                }
            }
            .frame(width: g.size.width, height: g.size.height)
        }
        .refreshable { await model.pullToRefresh() }
    }
}

// MARK: - Shared pieces

struct HomeIntro: View {
    var copy: HomeCopy
    var large = false
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(copy.heading)
                .font(Theme.serif(large ? 40 : 26, relativeTo: .title))
                .foregroundStyle(Theme.ink)
                .accessibilityAddTraits(.isHeader)
            ForEach(copy.intro, id: \.self) { p in
                Text(p).font(Theme.serif(17)).lineSpacing(17 * 0.5 - 4).foregroundStyle(Theme.inkSoft)
            }
        }
        // The introduction grows no further than XXXL, as the bands do: at AX1 it still took about two screens of the
        // SE before the first card (blind A28, still in the A retest).
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }
}

struct ContinueStrip: View {
    @Environment(AppModel.self) private var model
    var body: some View {
        if let c = model.homeStrip {
            Button {
                // Offered to read, it opens at its top, also when it was once read to its end.
                model.nextReaderAtTop = c.isNext
                model.go(.reader(pieceID: c.piece.id, fragment: nil))
                model.nextReaderAtTop = false
            } label: {
                VStack(alignment: .leading, spacing: 5) {
                    SmallCapsLabel(text: Words.continueReading)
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

/// The open card, on a phone and beside the iPad's list: the drawing, the title, the words, and one line with the date,
/// the minutes and Read at its right end (the owner, 22 December 2026; Read had a line of its own before).
/// The whole card is one button: a tap anywhere on it opens the piece, and under a finger all of it turns grey, the
/// drawing too. A finger that scrolls Home opens nothing.
struct OpenCardPanel: View {
    @Environment(AppModel.self) private var model
    var card: HomeCard
    var titleSize: CGFloat = 26
    /// The drawing's largest height, where the introduction stands over the card: Read then stays on the screen.
    var drawingHeight: CGFloat = .infinity
    /// The height the whole card may take, on a phone; none beside the iPad's list, where the card scrolls by itself.
    var room: CGFloat = .infinity
    /// The card's own margins, which take the tap and the grey too.
    var margins = EdgeInsets()
    var corner: CGFloat = 0
    /// The drags of the list the card stands in.
    var drag: DragGuard
    @State private var pressed = false
    /// Goes up with each tap: the chevron beside Read moves once.
    @State private var plays = 0

    var body: some View {
        let art = model.homeArt.card(for: card.piece.url)
        DrawingOverWords(room: room - margins.top - margins.bottom) {
            VStack(alignment: .leading, spacing: 0) { drawing(art) }
            VStack(alignment: .leading, spacing: 0) { words(art) }.fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(margins)
        .overlay {
            RoundedRectangle(cornerRadius: corner).fill(Theme.ink.opacity(pressed ? 0.07 : 0))
                .animation(.easeOut(duration: 0.12), value: pressed)
                .allowsHitTesting(false).accessibilityHidden(true)
        }
        .overlay {
            Button { drag.tap { open() } } label: { Color.clear.contentShape(Rectangle()) }
                .buttonStyle(PressTold(pressed: $pressed))
                .accessibilityHidden(true)
        }
    }

    @ViewBuilder private func drawing(_ art: HomeArt.Card?) -> some View {
        if let art, !art.pics.isEmpty {
            ArtDrawing(card: art)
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
        // The title and Read stay controls for VoiceOver, a keyboard and Voice Control; a finger meets the button
        // that lies over the whole card.
        Button { open() } label: {
            Text(openTitle(art))
                .padding(.top, titleSize * 0.875)
                .padding(.bottom, titleSize * 0.375)
                .frame(minHeight: 44).contentShape(Rectangle())
        }
            .buttonStyle(.plain).multilineTextAlignment(.leading)
            .accessibilityIdentifier(card.opensGallery ? Words.openGallery : Words.read)
            .font(Theme.serif(titleSize, relativeTo: .title2))
            .lineSpacing(titleSize * 0.12)
            .foregroundStyle(Theme.red)
            .accessibilityAddTraits([.isHeader, .isLink])
            .modifier(OpeningWords())
        if let line = card.piece.card?.line ?? card.piece.description {
            Text(line).font(Theme.serif(16)).lineSpacing(16 * 0.6 - 4).foregroundStyle(Theme.inkSoft)
                .accessibilityIdentifier("open-card-line")
                .modifier(OpeningWords())
        }
        foot(art).padding(.top, 10).modifier(OpeningWords())
    }

    /// The date and the minutes at the left, Read at the right end of the same line. "Open the gallery" is longer and
    /// keeps a line of its own, as Read does where large text leaves no room for both.
    @ViewBuilder private func foot(_ art: HomeArt.Card?) -> some View {
        if let when = whenLine(art) {
            let date = Text(when).font(Theme.serif(16)).foregroundStyle(Theme.grey).accessibilityIdentifier("open-card-date")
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
        Button { open() } label: {
            HStack(spacing: 4) {
                Text(card.opensGallery ? Words.openGallery : Words.read).font(Theme.sans(17, weight: .semibold))
                MovingInk("am-chevron-right", size: 16, plays: plays)
            }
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

/// Tells the view around a button when a finger is on it.
private struct PressTold: ButtonStyle {
    @Binding var pressed: Bool
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.onChange(of: configuration.isPressed) { _, down in pressed = down }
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
    @Environment(AppModel.self) private var model
    var card: HomeCard
    var height: CGFloat
    var sliceWidth: CGFloat
    var titleSize: CGFloat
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
            Text(closedTitle(card, art)).padding(.leading, 12)
                .font(Theme.serif(titleSize).leading(.tight))
                .foregroundStyle(isOpen ? Theme.red : Theme.ink)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 10)
                .padding(.trailing, 10)
                .accessibilityIdentifier("band-title-\(card.number)")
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
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { wordsFloor = $0 + 13 }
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
                .animation(.timingCurve(0.2, 0.7, 0.2, 1, duration: HomeMotion.unroll).delay(unrollDelay), value: unrolled)
        }
        .accessibilityHidden(true)
    }
}

/// The slice of a band: one picture placed as the website's frameB places it, or the gallery's six cells.
struct ArtSlice: View {
    var card: HomeArt.Card

    var body: some View {
        GeometryReader { g in
            let w = g.size.width, h = g.size.height
            if card.kind == .mosaic {
                let n = min(6, card.pics.count)
                let cw = max(1, (w - CGFloat(n - 1)) / CGFloat(max(1, n)))
                HStack(spacing: 1) {
                    ForEach(0..<n, id: \.self) { i in
                        PlacedPicture(pic: card.pics[i], placement: SliceFrame.cell(card, index: i, w: Double(cw), h: Double(h)),
                                      box: CGSize(width: cw, height: h))
                            .clipped()
                    }
                }
                .background(Theme.paper)
            } else {
                PlacedPicture(pic: card.pics[0], second: card.kind == .layers && card.pics.count > 1 ? card.pics[1] : nil,
                              placement: SliceFrame.single(card, w: Double(w), h: Double(h)), clip: card.frame?.bclip,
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
    /// A card's motion plays for 30 seconds after the card opens, then holds still, so an open card does not keep
    /// the screen and the GPU busy without end and nothing moves for long with no way to stop it (WCAG 2.2.2;
    /// App Review audit, item 12). Under `-uiTesting`, 8 seconds: a motion that never ends keeps the app from
    /// going idle, and every UI query waits for idle (sitting 6, run 1 timed out).
    @State private var testTimeUp = false
    private var playing: Bool { playOnOpen && !testTimeUp }

    var body: some View {
        let far = CGFloat(card.far > 0 ? card.far : 1.5)
        Color.clear
            .task {
                try? await Task.sleep(for: .seconds(AppModel.uiTesting ? 8 : 30))
                testTimeUp = true
            }
            .aspectRatio(far, contentMode: .fit)
            .overlay {
                GeometryReader { g in
                    let w = g.size.width, h = g.size.height
                    switch card.kind {
                    case .mosaic where card.pics.count >= 5:
                        let cw = (w - 4) / 3, ch = (h - 4) / 3
                        ZStack(alignment: .topLeading) {
                            tile(0).frame(width: cw * 2 + 2, height: ch * 2 + 2)
                            tile(1).frame(width: cw, height: ch * 2 + 2).offset(x: cw * 2 + 4)
                            tile(2).frame(width: cw, height: ch).offset(y: ch * 2 + 4)
                            tile(3).frame(width: cw, height: ch).offset(x: cw + 2, y: ch * 2 + 4)
                            tile(4).frame(width: cw, height: ch).offset(x: cw * 2 + 4, y: ch * 2 + 4)
                        }
                        .frame(width: w, height: h, alignment: .topLeading)
                        .background(Theme.paper)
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

    private func tile(_ i: Int) -> some View {
        StoredImage(url: card.pics[i].url, tint: (Color(css: card.pics[i].tint) ?? Theme.tint).opacity(0.25), alt: "")
            .clipped()
    }
}

/// The width of a band's slice, as the website's `--tz`: the band's height times the picture's share, and for the
/// gallery's six at most what leaves the words `minWords` points.
func sliceWidth(_ card: HomeCard, rowWidth: CGFloat, band: CGFloat, pr: Double, pr1: Double, minWords: CGFloat) -> CGFloat {
    if card.opensGallery { return max(0, rowWidth - max(rowWidth - band * CGFloat(pr1), minWords)) }
    return min(band * CGFloat(pr), max(0, rowWidth - minWords))
}

// MARK: - Phones: the website's bands, opening in place

struct HomeBands: View {
    @Environment(AppModel.self) private var model
    var cards: [HomeCard]
    var width: CGFloat
    /// The part of the screen the list has between the bar and the tab bar.
    var height: CGFloat
    @State private var open: String?
    @AppStorage("introDismissed") private var introDismissed = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// First paint: the slices unroll from the top, one after another (the website's hm-unroll).
    @State private var unrolled = false
    @State private var drag = DragGuard()
    @State private var list = ListHandle()

    var bandHeight: CGFloat { CGFloat(model.homeArt.bandHeight(width: Double(width))) }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Color.clear.frame(height: 0).id(BackToTop.anchor)
                    TabOfflineNotice()
                    if !introDismissed {
                        HStack(alignment: .top) {
                            HomeIntro(copy: model.index?.home ?? .fallback)
                            Button { introDismissed = true } label: {
                                InkIcon("am-close", size: 24).frame(width: 44, height: 44).contentShape(Rectangle())   // tester A10
                            }
                                .frame(width: 44, height: 44)
                                .accessibilityLabel(Words.close)
                                .accessibilityIdentifier("intro-close")
                        }
                        .padding(.horizontal, Layout.side)
                        .padding(.top, 16)
                    }
                    ContinueStrip().padding(.horizontal, Layout.side)
                    if !introDismissed {
                        // The mock's hairline between the introduction and the bands.
                        Rectangle().fill(Theme.hair).frame(height: 1)
                            .padding(.horizontal, Layout.side).padding(.top, 18)
                    }
                    VStack(spacing: 0) {
                        ForEach(Array(cards.enumerated()), id: \.element.id) { i, card in
                            VStack(spacing: 0) {
                                if i > 0 { Rectangle().fill(Theme.hair).frame(height: 1) }
                                if open == card.id {
                                    OpenBand(card: card, drag: drag, room: height).transition(openTransition)
                                } else {
                                    closedBand(card, index: i, proxy: proxy).transition(closedTransition)
                                }
                            }
                            // A card that opens moves with its place in the list, as the bands do. Without this it stood at
                            // its last place at once, and the bands slid over its picture.
                            .geometryGroup()
                            .id(card.id)
                            .listRow(card.id)
                        }
                    }
                    .scrollTargetLayout()
                    .background(Theme.paper)
                    .clipShape(RoundedRectangle(cornerRadius: 13))
                    .overlay(RoundedRectangle(cornerRadius: 13).stroke(Theme.hair, lineWidth: 1))
                    .padding(.horizontal, 12)
                    .padding(.top, 12)
                    .padding(.bottom, 24)
                }
                .watchesDrags(drag)
                .knownTo(list)
            }
            .modifier(NoteHomeTop(cards: cards))
            .task { await sweepNow(proxy) }
            .onAppear {
                // Back to the band that was at the top before the layout changed (a turn of the phone, a relaunch).
                if let top = model.homeTopCard { DispatchQueue.main.async { proxy.scrollTo(top, anchor: .top) } }
            }
            .onChange(of: model.backToTop) { _, r in
                guard r.tab == .home else { return }
                // The logo: every card closed, and the top. A tap on Home when Home is shown: back to the introduction (review S-29).
                if r.collapse { withAnimation(reduceMotion ? nil : Theme.change(HomeMotion.open)) { open = nil } }
                list.toTop(reduceMotion ? .atOnce : r.collapse ? .withACard : .usual)
                model.homeTopCard = nil
            }
        }
        .onAppear {
            open = model.openHomeCard
            if !unrolled { unrolled = true }
        }
        .overlay(alignment: .topLeading) { Text(sweep).font(.system(size: 1)).frame(width: 2, height: 2).accessibilityIdentifier("sweep").accessibilityLabel(sweep) }
    }
    @State private var sweep = "none"

    private func sweepNow(_ proxy: ScrollViewProxy) async {
        guard let asked = ProcessInfo.processInfo.environment["LOOK_SWEEP"], sweep == "none" else { return }
        let parts = asked.split(separator: ",").compactMap { Int($0) }, way = ProcessInfo.processInfo.environment["LOOK_WAY"] ?? ""     // card, seconds
        sweep = "began"
        try? await Task.sleep(for: .seconds(3))
        var bad: [String] = [], n = 0, short: [String] = [], paths: [String] = []
        let began = Date()
        while Date().timeIntervalSince(began) < Double(parts[1]) {
            let card = cards[n % 3 == 2 ? 9 : parts[0]], d = 40 + (n * 37) % 1110
            proxy.scrollTo(card.id, anchor: .bottom)
            try? await Task.sleep(for: .milliseconds(300))
            toggle(card, proxy)
            try? await Task.sleep(for: .milliseconds(d))
            let before = list.lookAt
            if d > 1000, let past = list.past(card.id), abs(past) > 2, before.y < before.length - before.window - 2 { short.append("\(d)ms \(Int(past)) at \(Int(before.y)) of \(Int(before.length)) in \(Int(before.window))") }
            if way == "tab" { model.backToTop = BackToTop(tab: .home, count: model.backToTop.count + 1) } else { model.goHome() }
            var path: [Int] = []
            for _ in 0..<(way == "tab" ? 13 : 11) { try? await Task.sleep(for: .milliseconds(100)); path.append(Int(list.lookAt.y)) }
            let at = list.lookAt
            n += 1
            if n % 25 == 3 { paths.append("\(d)ms \(path)") }
            if at.y > 1 { bad.append("\(d)ms: from \(Int(before.y)) to \(Int(at.y)) path \(path)") }
            if open != nil { open = nil; model.openHomeCard = nil; try? await Task.sleep(for: .milliseconds(300)) }
        }
        sweep = "done \(n) tries, \(bad.count) wrong, \(short.count) cards not reached \(short.prefix(3)): " + bad.prefix(8).joined(separator: " / ") + " PATHS " + paths.joined(separator: " ")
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

    private func closedBand(_ card: HomeCard, index i: Int, proxy: ScrollViewProxy) -> some View {
        let slice: CGFloat = sliceWidth(card, rowWidth: width - 24, band: bandHeight,
                                        pr: model.homeArt.pr, pr1: model.homeArt.pr1, minWords: 140)
        // The website's closed title: clamp(.77rem, 4.1vw, .94rem) at its phone size of 17 px (index.html `.c-title`).
        let title: CGFloat = max(13.09, min(width * 0.041, 15.98))
        return BandRow(card: card, height: bandHeight, sliceWidth: slice, titleSize: title,
                       unrolled: unrolled || reduceMotion, unrollDelay: HomeMotion.unrollDelay(index: i), rowWidth: width - 24)
            .onTapGesture { toggle(card, proxy) }
    }

    /// A tap on a closed band opens it (700 ms on the website's curve; a close starts 120 ms late). Reduce Motion:
    /// at once, with no travel.
    func toggle(_ card: HomeCard, _ proxy: ScrollViewProxy) {
        let closing = open == card.id
        list.endTheWay()
        if reduceMotion {
            open = closing ? nil : card.id
            model.openHomeCard = open
            // Once the page has its new length, as below.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { proxy.scrollTo(card.id, anchor: .top) }
            // The page has just changed its length, so NoteHomeTop does not take the jump for a move.
            model.homeTopCard = card.id == cards.first?.id ? nil : card.id
            return
        }
        let change = Theme.change(HomeMotion.open)
        model.openHomeCard = closing ? nil : card.id
        if closing {
            withAnimation(change.delay(HomeMotion.closeDelay)) { open = nil }
        } else {
            let id = card.id, touches = drag.touches, asked = model.backToTop.count
            // The whole card in view once it has opened. A scroll can go no further than the page is long at that moment,
            // so a card low in the list, tapped before the page had grown, stayed where it was, its title and Read under
            // the screen. When the card has its full height the scroll is asked for again; it moves nothing where the first
            // one reached the card, and it leaves a list alone that a finger has touched since, or that was sent to its top: the list went
            // there and came back to the card.
            withAnimation(change, completionCriteria: .logicallyComplete) { open = card.id } completion: {
                guard open == id, drag.touches == touches, model.backToTop.count == asked else { return }
                withAnimation(Theme.change(HomeMotion.sliceFade)) { proxy.scrollTo(id, anchor: .top) }
            }
            // As on the website: the scroll goes with the opening. It starts a moment later, once the new layout (one card
            // closing, another opening) is laid out, not in the same transaction: computed together, the scroll's target
            // and the two transitions fought, and once a band stood half drawn for 14 seconds (blind A01, run 4's video,
            // frames 329 to 357).
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                guard open == id, drag.touches == touches, model.backToTop.count == asked else { return }
                withAnimation(change) { proxy.scrollTo(id, anchor: .top) }
            }
        }
    }
}

// MARK: - 600 and up: the list at the left, the open card beside it

struct HomeSplit: View {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    var cards: [HomeCard]
    var width: CGFloat
    var height: CGFloat
    @State private var open: String?
    /// How often the logo has closed the card: the side beside the list starts at its top again each time.
    @State private var closed = 0
    @State private var drag = DragGuard()
    @State private var list = ListHandle()
    /// How far the open card's grey reaches past its words.
    private let reach: CGFloat = 12

    @State private var sweep = "none"

    private func sweepNow(_ proxy: ScrollViewProxy) async {
        guard let asked = ProcessInfo.processInfo.environment["LOOK_SWEEP"], sweep == "none" else { return }
        let parts = asked.split(separator: ",").compactMap { Int($0) }, way = ProcessInfo.processInfo.environment["LOOK_WAY"] ?? ""     // card, seconds
        sweep = "began"
        try? await Task.sleep(for: .seconds(3))
        var bad: [String] = [], n = 0, short: [String] = [], paths: [String] = []
        let began = Date()
        while Date().timeIntervalSince(began) < Double(parts[1]) {
            let card = cards[n % 3 == 2 ? 9 : parts[0]], d = 40 + (n * 37) % 1110
            proxy.scrollTo(card.id, anchor: .bottom)
            try? await Task.sleep(for: .milliseconds(300))
            model.openHomeCard = card.id; withAnimation(Theme.change()) { open = card.id }
            try? await Task.sleep(for: .milliseconds(d))
            let before = list.lookAt
            if d > 1000, false, let past = list.past(card.id), abs(past) > 2, before.y < before.length - before.window - 2 { short.append("\(d)ms \(Int(past)) at \(Int(before.y)) of \(Int(before.length)) in \(Int(before.window))") }
            if way == "tab" { model.backToTop = BackToTop(tab: .home, count: model.backToTop.count + 1) } else { model.goHome() }
            var path: [Int] = []
            for _ in 0..<(way == "tab" ? 13 : 11) { try? await Task.sleep(for: .milliseconds(100)); path.append(Int(list.lookAt.y)) }
            let at = list.lookAt
            n += 1
            if n % 25 == 3 { paths.append("\(d)ms \(path)") }
            if at.y > 1 { bad.append("\(d)ms: from \(Int(before.y)) to \(Int(at.y)) path \(path)") }
            if open != nil { open = nil; model.openHomeCard = nil; try? await Task.sleep(for: .milliseconds(300)) }
        }
        sweep = "done \(n) tries, \(bad.count) wrong, \(short.count) cards not reached \(short.prefix(3)): " + bad.prefix(8).joined(separator: " / ") + " PATHS " + paths.joined(separator: " ")
    }

    var body: some View {
        let listWidth = width >= 1000 ? min(520, width * 0.4) : min(400, max(300, width * 0.42))
        let band = CGFloat(width >= 1000 ? Layout.wideBandHeight : Layout.splitBandHeight)
        // Room for the introduction and a card: every iPad. A phone on its side has the introduction alone until a
        // card is chosen, and the chosen card alone after.
        let roomy = height >= 700
        // The introduction stays over the card the reader chooses where both fit (an iPad held upright).
        let bothFit = height >= 1000 && typeSize <= .xLarge
        let shown = cards.first { $0.id == open } ?? (roomy ? cards.first : nil)
        HStack(alignment: .top, spacing: 28 - reach) {
            ScrollViewReader { proxy in
            ScrollView {
                Color.clear.frame(height: 0).id(BackToTop.anchor)
                TabOfflineNotice()
                VStack(spacing: 0) {
                    ForEach(Array(cards.enumerated()), id: \.element.id) { i, card in
                        if i > 0 { Rectangle().fill(Theme.hair).frame(height: 1) }
                        BandRow(card: card, height: band,
                                sliceWidth: sliceWidth(card, rowWidth: listWidth, band: band,
                                                       pr: Layout.splitPicturePerBand, pr1: Layout.splitGalleryPicturePerBand, minWords: 112),
                                titleSize: width >= 1000 ? 18 : 15.75, isOpen: shown?.id == card.id, rowWidth: listWidth)
                            .onTapGesture {
                                guard open != card.id else { return }
                                model.openHomeCard = card.id
                                if reduceMotion { open = card.id } else { withAnimation(Theme.change()) { open = card.id } }   // S-17
                            }
                            .id(card.id)
                            .listRow(card.id)
                    }
                }
                .scrollTargetLayout()
                .clipShape(RoundedRectangle(cornerRadius: 13))
                .overlay(RoundedRectangle(cornerRadius: 13).stroke(Theme.hair, lineWidth: 1))
                .padding(.top, 16)
                .padding(.bottom, 24)
                .knownTo(list)
            }
            .modifier(NoteHomeTop(cards: cards))
            .task { await sweepNow(proxy) }
            .onAppear { if let top = model.homeTopCard { DispatchQueue.main.async { proxy.scrollTo(top, anchor: .top) } } }
            .onChange(of: model.backToTop) { _, r in
                // The logo: no card chosen, the introduction beside the list, both at their tops.
                guard r.tab == .home, r.collapse else { return }
                withAnimation(reduceMotion ? nil : Theme.change()) { open = nil; closed += 1 }
                list.toTop(reduceMotion ? .atOnce : .withACard)
                model.homeTopCard = nil
            }
            }
            .frame(width: listWidth)
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if open == nil || bothFit {
                        HomeIntro(copy: model.index?.home ?? .fallback, large: true)
                            .accessibilityElement(children: .contain)
                            .accessibilityIdentifier("home-intro")
                    }
                    ContinueStrip()
                    if let shown {
                        OpenCardPanel(card: shown, titleSize: 30, drawingHeight: open == nil || bothFit ? 330 : .infinity,
                                      margins: EdgeInsets(top: reach, leading: reach, bottom: reach, trailing: reach), corner: 10, drag: drag)
                            .padding(-reach)
                    }
                }
                .watchesDrags(drag)
                .frame(maxWidth: 640, alignment: .leading)
                .padding(.horizontal, reach)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 22)
                .padding(.bottom, 24)
            }
            // Each selection needs a fresh viewport, not just a new panel inside a
            // scrolled viewport. Keep the list and the current card stable on Back.
            .background(Theme.paper)      // one card at a time, also in the frame where they change places
            .id("\(open ?? "") \(closed)")
            // The side before goes at once. Removed with no transition of its own, its words stood under the new ones for the
            // whole change.
            .transition(reduceMotion ? .identity : .asymmetric(insertion: AnyTransition(CardOpening(from: nil)),
                                                               removal: AnyTransition.opacity.animation(.linear(duration: 0.01))))
        }
        .padding(.leading, 16)
        .padding(.trailing, 28 - reach)
        .onAppear { open = model.openHomeCard }
        .overlay(alignment: .topLeading) { Text(sweep).font(.system(size: 1)).frame(width: 2, height: 2).accessibilityIdentifier("sweep").accessibilityLabel(sweep) }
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
struct OpenBand: View {
    var card: HomeCard
    var drag: DragGuard
    /// The height of the list's window: a taller card has a smaller drawing, so that Read is on the screen with it.
    var room: CGFloat
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Rectangle().fill(Theme.red).frame(height: 2)
            OpenCardPanel(card: card, titleSize: 26, room: room - 3, margins: EdgeInsets(top: 14, leading: 16, bottom: 20, trailing: 16), drag: drag)
        }
    }
}

/// Notes which band is at the top of a Home list, for a turn of the phone and a relaunch (A04, C-21). It only notes;
/// it never drives the scroll, so nothing fights the opening of a card (review S-10). Band 1 at the top is noted as
/// the top itself, so the introduction and Continue reading come back with it (review S-09).
struct NoteHomeTop: ViewModifier {
    @Environment(AppModel.self) private var model
    var cards: [HomeCard]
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
        guard let first = rest.first else { return }
        let top = first == cards.first?.id ? nil : first
        if model.homeTopCard != top { model.homeTopCard = top }
    }
}
