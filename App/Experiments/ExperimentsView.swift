import SwiftUI
import AMCore

private struct ExperimentsLayout: Equatable {
    let width: CGFloat
    let height: CGFloat
    let typeSize: DynamicTypeSize
}

private struct ExperimentCardID: Hashable {
    let pieceID: String
}

private struct ExperimentOrigin {
    let card: ExperimentCardID
    let layout: ExperimentsLayout
    /// How far the list was scrolled past the card's top.
    let past: CGFloat?
}

/// Experiments: the essay they come from, then each experiment with its number, title, line and sketch.
/// One column of the website's cards at every width (blind B-28, B-30): five cards never fall into uneven rows (2 + 2 + 1,
/// 3 + 2) or into one row of five small cards over an empty iPad. Each card is the site's card look (white, 1-pt border,
/// 13-pt corners, the drawing on its pale tile), its drawing at the left, larger as the window grows; the essay's card
/// above them is drawn the same way, so its drawing is no thumbnail beside a full-width row.
struct ExperimentsView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(AppModel.self) private var model
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var origin: ExperimentOrigin?
    @State private var list = ListHandle()

    var body: some View {
        let groups = model.index.map(ExperimentList.groups) ?? []
        GeometryReader { g in
            let layout = ExperimentsLayout(width: g.size.width.rounded(), height: g.size.height.rounded(),
                                           typeSize: typeSize)
            let visible = model.tab == .experiments && model.readerPath.isEmpty
                && model.presentedExperiment == nil && model.presentedPicture == nil
            let column = min(760, max(100, g.size.width - 2 * CGFloat(Layout.side)))
            // The drawing's tile: 4:3, about a third of the card on a phone, up to 240 points on an iPad.
            let tile = min(240, max(112, column * 0.32))
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        Color.clear.frame(height: 0).id(BackToTop.anchor)
                        TabOfflineNotice(listInset: CGFloat(Layout.side))
                        ForEach(Array(groups.enumerated()), id: \.offset) { _, grp in
                            if let essay = grp.essay {
                                SmallCapsLabel(text: Words.fromTheEssay).padding(.top, 18).padding(.bottom, 8)
                                let card = ExperimentCardID(pieceID: essay.id)
                                Button {
                                    origin = ExperimentOrigin(card: card, layout: layout, past: list.past(card.pieceID))
                                    model.go(.reader(pieceID: essay.id, fragment: nil))
                                } label: {
                                    ExperimentRowCard(piece: essay, number: nil, tile: tile)
                                }
                                .buttonStyle(.plain)
                                .id(card)
                                .listRow(essay.id)
                                .accessibilityLabel(Text("\(Words.fromTheEssay): \(essay.title)"))
                            }
                            SmallCapsLabel(text: grp.experiments.count == 5 ? Words.fiveExperiments : Words.Tab.experiments)
                                .padding(.top, 26).padding(.bottom, 8)
                            VStack(spacing: 12) {
                                ForEach(Array(grp.experiments.enumerated()), id: \.element.id) { i, e in
                                    let card = ExperimentCardID(pieceID: e.id)
                                    Button {
                                        origin = ExperimentOrigin(card: card, layout: layout, past: list.past(card.pieceID))
                                        model.presentedExperiment = ExperimentTarget(pieceID: e.id)
                                    } label: {
                                        ExperimentRowCard(piece: e, number: i + 1, tile: tile)
                                    }
                                    .buttonStyle(.plain)
                                    .id(card)
                                    .listRow(e.id)
                                    .accessibilityLabel(Text("\(i + 1). \(e.title)" + (e.subtitle.map { ". \($0)" } ?? "")))   // the line too (S-19)
                                    .accessibilityIdentifier("experiment-" + e.id)
                                }
                            }
                        }
                    }
                    .frame(width: column, alignment: .leading)
                    .padding(.bottom, 24)
                    .frame(maxWidth: .infinity)
                    .knownTo(list)
                }
                .remembersScroll(LastPlace.experimentsOffset)
                // Height matters even when both iPad orientations use the same capped column.
                // A late resize, including one during the transition from an experiment into its essay, still knows the card. In the
                // layout in which it was tapped the card goes back to where it stood: after a normal Close it stands there, and after
                // a turn there and back the list has lost its place.
                .task(id: visible ? layout : nil) {
                    guard visible, layout.width > 0, layout.height > 0, let saved = origin else { return }
                    await Task.yield()
                    guard !Task.isCancelled, origin?.card == saved.card else { return }
                    let id = saved.card.pieceID
                    guard groups.contains(where: { group in
                        group.essay?.id == id || group.experiments.contains { $0.id == id }
                    }) else {
                        origin = nil
                        return
                    }
                    if saved.layout == layout, let past = saved.past { list.stand(past, past: id) }
                    else if saved.layout != layout { proxy.scrollTo(saved.card, anchor: .top) }
                }
                .onScrollPhaseChange { _, phase in
                    if phase == .interacting || phase == .animating { origin = nil }
                }
                .whenAtItsTop { origin = nil }       // a tap on the clock: a turn must not bring the row of the last visit back
                .onChange(of: model.tab) { _, tab in
                    if tab != .experiments { origin = nil }
                }
                .onChange(of: model.backToTop) { _, r in
                    guard r.tab == .experiments else { return }
                    origin = nil
                    withAnimation(reduceMotion ? nil : .default) { proxy.scrollTo(BackToTop.anchor, anchor: .top) }
                }
            }
        }
    }
}

/// An experiment (or the essay) as the website's card laid on its side: the drawing on its pale 4:3 tile at the left,
/// then the number, the title and the line in the grey of `.xc-o`. At the accessibility sizes the drawing goes above
/// the words, so the title keeps the card's width.
struct ExperimentRowCard: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    var piece: Piece
    var number: Int?
    var tile: CGFloat

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10)) : AnyLayout(HStackLayout(alignment: .center, spacing: 16))
        layout {
            ZStack {
                RoundedRectangle(cornerRadius: SiteCard.tileCorner).fill(SiteCard.tile)
                StoredImage(url: SiteCard.drawing(for: piece), tint: .clear, contentMode: .fit, alt: "", fallback: piece.card?.url)
                    .padding(tile * 0.12)
            }
            .frame(width: tile, height: tile * 0.75)
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                if let number {
                    Text("\(number)").font(Theme.serif(20)).foregroundStyle(Theme.ink)
                }
                Text(piece.title)
                    .font(Theme.serif(tile > 180 ? 22 : 18, relativeTo: .headline))
                    .foregroundStyle(Theme.ink)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                if number != nil, let line = piece.subtitle {
                    Text(line)
                        .font(Theme.serif(tile > 180 ? 16 : 14, relativeTo: .footnote))
                        .foregroundStyle(Theme.grey)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .siteCard()
    }
}

/// An experiment, full screen, under the app's own bar: the logo (Home), its name where there is room, Share (the address
/// only), Close.
/// The page gets no bridge at all (mock round 9, item 4; Guideline 4.7.2).
struct ExperimentScreen: View {
    /// The reader's states and timings (AMCore's ReaderStateMachine; step 4, F2: a page whose bytes have come is never
    /// left under "This did not load.").
    /// Whether the screen behind is another than Home, kept while this one leaves.
    @State private var behind: Bool?
    @State private var machine = ReaderStateMachine(openedAt: Date())
    @State private var attempt = 0
    @State private var sideRail = false
    /// While the page is not yet drawn, its card's drawing on paper stands over it, with the reader's spinner from 1 s
    /// (step 7, S7-firstrun-02: 2 to 3 s of an empty white body under the bar). `-uiTestingOld S702`: none, as before.
    @State private var coverGone = TestSwitch.old("S702")
    @State private var spinnerDue = false
    /// How often the system ended this page's process: its cover then stands again until the page is back.
    @State private var endings = 0
    @Environment(AppModel.self) private var model
    @ScaledMetric(relativeTo: .body) private var bodySize: CGFloat = 17
    @Environment(\.dismiss) private var dismiss
    @Environment(\.horizontalSizeClass) private var hSize
    var pieceID: String

    var body: some View {
        let piece = model.piece(pieceID)
        let target = model.readerExperiment ?? model.presentedExperiment
        NavigationStack {
            Group {
                if let piece {
                    // The reader's states (tester C-02, B-23): a spinner after 2.5 s, "This did not load." with Try
                    // again on a failure, or after the wait of ReaderStateMachine (step 6, F2); never a blank page for good.
                    ZStack {
                        SiteWebView(model: model, url: piece.url, piece: piece, bridge: false,
                                    fragment: target?.pieceID == pieceID ? target?.searchFragment : nil,
                                    textFactor: model.textFactor(for: piece, dynamicTypeScale: Double(bodySize / 17)),
                                    onKey: { k in if k == "escape" { dismiss() } },
                                    onEvent: { e in
                                        switch e {
                                        case .loaded:
                                            if machine.state != .shown { model.trace("state: shown") }
                                            machine.pageReady()
                                            // Should the page never say it is drawn, the cover still goes.
                                            let a = attempt
                                            Task { try? await Task.sleep(for: .milliseconds(1200)); if a == attempt { liftCover() } }
                                        case .painted:
                                            let a = attempt
                                            Task { try? await Task.sleep(for: .milliseconds(80)); if a == attempt { liftCover() } }
                                        case .arrived:
                                            machine.arrived(now: Date())
                                        case .failed(let err):
                                            // A load stopped by Close is not a failure (review R-04).
                                            if (err as NSError).domain == NSURLErrorDomain && (err as NSError).code == NSURLErrorCancelled { break }
                                            machine.failed(.didNotLoad); model.noteNetworkFailure(err)
                                        case .processEnded:
                                            machine.retry(now: Date())
                                            coverGone = TestSwitch.old("S702"); spinnerDue = false
                                            endings += 1
                                        case .processGone: machine.failed(.didNotLoad)   // never a white page (review R-01)
                                        case .needsNewView: attempt += 1
                                        // A link in the experiment ("From the essay", "Back to the essay", another page):
                                        // the route it names (tester A retest R2-a-01: every such tap did nothing, the
                                        // event was dropped here).
                                        case .navigate(let route):
                                            model.nextReaderAtTop = true; model.go(route); model.nextReaderAtTop = false
                                        default: break
                                        }
                                    })
                            .id(attempt)
                            // To the screen's edge, as the essays; the page keeps its last lines clear of the home indicator (B20).
                            .ignoresSafeArea(.container, edges: .bottom)
                            // Never hidden, not even nearly: WebKit may not draw a view it thinks cannot be seen, and
                            // the experiment then stayed white after it loaded (run 48909812020, iPad, 8 s; testers
                            // A14, B-23, C-02). The page is white until its text comes; the spinner shows over it.
                        if !coverGone && !failedNow {
                            ExperimentCover(piece: piece, spinner: spinnerDue || machine.state == .slow)
                                .transition(.opacity)
                        }
                        switch machine.state {
                        case .slow: if coverGone { ProgressView().progressViewStyle(.circular).tint(Theme.ink) }
                        case .failed:
                            VStack(spacing: 16) {
                                Text(Words.didNotLoad).font(Theme.serif(19)).foregroundStyle(Theme.inkSoft)
                                Button(Words.tryAgain) {
                                    machine.retry(now: Date()); attempt += 1
                                    coverGone = TestSwitch.old("S702"); spinnerDue = false
                                }.buttonStyle(PillButtonStyle())
                            }
                        default: EmptyView()
                        }
                        if AppModel.tracing {
                            Text(model.readerTrace.joined(separator: "\n")).font(.system(size: 1)).opacity(0.01)
                                .allowsHitTesting(false).accessibilityIdentifier("experiment-trace")
                            // The newest lines (step 4: Share timed in an experiment).
                            Text(String(model.readerTrace.joined(separator: "\n").suffix(2000))).font(.system(size: 1)).opacity(0.01)
                                .allowsHitTesting(false).accessibilityIdentifier("experiment-trace-tail")
                            CountTraceLabel()
                        }
                    }
                    .roomForKeyboard()
                    .onAppear { model.traceOpen("experiment \(piece.id)") }
                    .task(id: [attempt, endings]) {
                        try? await Task.sleep(for: .seconds(1))
                        if !Task.isCancelled { spinnerDue = true }
                    }
                    .task(id: [attempt, endings]) {
                        while true {
                            try? await Task.sleep(for: .milliseconds(500))
                            guard !Task.isCancelled, machine.state != .shown else { return }   // Try again or Close (review R-04)
                            if case .failed = machine.state, !machine.timedOut { return }
                            let now = Date()
                            machine.tick(now: now)
                            if machine.giveUpIfDue(.didNotLoad, now: now) { model.noteNetworkFailure(URLError(.timedOut)) }
                        }
                    }
                } else {
                    Text(Words.pageWithdrawn).font(Theme.serif(19))
                }
            }
            .navigationTitle(piece?.title ?? Words.experiment)
            .navigationBarTitleDisplayMode(.inline)
            // The tab screens' bar (B-14): bare items, the title in Iowan small capitals 17.
            .toolbar {
                // Escape closes, as in the reader (review R-22, tester B-19).
                ToolbarItem(placement: .topBarLeading) {
                    logo
                }
                .sharedBackgroundVisibility(.hidden)
                ToolbarItem(placement: .principal) {
                    if wide { heading(piece) } else { Color.clear.frame(width: 1, height: 1).accessibilityHidden(true) }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    HStack(spacing: 0) {
                        shareButton(piece)
                        closeButton
                    }
                }
                .sharedBackgroundVisibility(.hidden)
            }
            // The folded Duo places trailing toolbar items in the system rail.
            // Keep Share inside the usable content area.
            .toolbarVisibility(sideRail ? .hidden : .automatic, for: .navigationBar)
            .safeAreaInset(edge: .top, spacing: 0) {
                if sideRail {
                    HStack(spacing: 6) {
                        logo.padding(.leading, 10)
                        if wide { heading(piece).frame(maxWidth: .infinity) } else { Spacer(minLength: 0) }
                        shareButton(piece).frame(width: 52)
                        closeButton.frame(minWidth: 52, minHeight: 44)
                    }.padding(.horizontal, 6).foregroundStyle(Theme.ink).background(Theme.paper)
                }
            }
            .background { KeyCatcher(escape: { dismiss() }).frame(width: 1, height: 1).accessibilityHidden(true) }   // Escape (B-19)
            .background { EdgeBack { dismiss() }.accessibilityHidden(true) }
            .onKeyPress(.escape) { dismiss(); return .handled }
            .accessibilityAction(.escape) { dismiss() }   // VoiceOver's two-finger scrub closes (hunt app-review-3)
        }
        .onGeometryChange(for: Bool.self) { g in
            g.safeAreaInsets.trailing > 20 || g.safeAreaInsets.leading > 20
        } action: { sideRail = $0 }
    }

    /// Room for the experiment's name beside the logo. On a phone the page's own heading, right under the bar, carries it.
    private var wide: Bool { hSize == .regular }

    private var logo: some View {
        HStack(spacing: 0) {
            // As in the reader's bar. The cross at the right does the same and stays.
            if behind ?? model.behindExperimentIsNotHome { BarBack(atMargin: true) { dismiss() }.padding(.trailing, 12) }
            BarLogo(label: Words.Tab.home, identifier: "reader-home", ownWidth: true).dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        }
        .onAppear { if behind == nil { behind = model.behindExperimentIsNotHome } }
    }

    @ViewBuilder private var closeButton: some View {
        // Back to the essay or the list under it.
        Button { dismiss() } label: {
            InkIcon("am-close", size: 20).foregroundStyle(Theme.ink).frame(width: 44, height: 44).contentShape(Rectangle())
        }
            .accessibilityLabel(Text(Words.close))
            .keyboardShortcut(.cancelAction)
    }

    @ViewBuilder private func heading(_ piece: Piece?) -> some View {
        SmallCapsLabel(text: piece?.title ?? Words.experiment, color: Theme.ink)
            .font(Theme.serif(17, relativeTo: .headline).lowercaseSmallCaps())
            .lineLimit(1).minimumScaleFactor(0.6)
            .accessibilityAddTraits(.isHeader)
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }

    @ViewBuilder private func shareButton(_ piece: Piece?) -> some View {
        if let piece {
            ShareIcon(piece: piece, url: piece.url).frame(width: 44, height: 44)
        }
    }

    private var failedNow: Bool { if case .failed = machine.state { return true }; return false }

    private func liftCover() {
        guard !coverGone else { return }
        model.trace("experiment cover lifted")
        withAnimation(.easeOut(duration: 0.15)) { coverGone = true }
    }
}

/// What an experiment shows while its page is not yet drawn: the drawing of its card, on the card's pale tile, in the
/// middle of the paper, and under it the reader's spinner once the wait is long enough to need one. No words: the
/// experiment's name is in the bar above.
struct ExperimentCover: View {
    var piece: Piece
    var spinner: Bool

    var body: some View {
        GeometryReader { g in
            let w = min(240, max(140, g.size.width * 0.32))
            VStack(spacing: 24) {
                ZStack {
                    RoundedRectangle(cornerRadius: SiteCard.tileCorner).fill(SiteCard.tile)
                    StoredImage(url: SiteCard.drawing(for: piece), tint: .clear, contentMode: .fit, alt: "", fallback: piece.card?.url)
                        .padding(w * 0.12)
                }
                .frame(width: w, height: w * 0.75)
                ProgressView().progressViewStyle(.circular).tint(Theme.ink)
                    .opacity(spinner ? 1 : 0)
                    .animation(.easeIn(duration: 0.2), value: spinner)
            }
            .frame(width: g.size.width)
            .padding(.top, g.size.height * 0.22)
        }
        .background(Theme.paper)
        .ignoresSafeArea(edges: .bottom)
        .accessibilityHidden(true)
    }
}
