import SwiftUI
import AMCore

/// The reader, over the tabs. Links between essays push onto its own stack. The logo in the bar goes Home from any
/// depth; the arrow before it, the edge swipe, Escape and VoiceOver's scrub pop one page, and at the first essay they return to the screen
/// it came from (Home with the same card open).
struct ReaderStack: View {
    @Environment(AppModel.self) private var model
    /// The pages, kept while the cover slides away after Back or the logo: either empties the path at once, and the
    /// cover went down empty, with no bars and no page (step 7, S7-firstrun-01: a white screen for 0.3 to 0.7 s on the
    /// iPad before the search came back). All of them, so the page on screen leaves and not the first one under it.
    /// `-uiTestingOld S701` keeps the old way.
    @State private var held: [ReaderTarget] = []
    private var pages: [ReaderTarget] { model.readerPath.isEmpty && !TestSwitch.old("S701") ? held : model.readerPath }

    var body: some View {
        @Bindable var model = model
        NavigationStack(path: Binding(get: { Array(pages.dropFirst()) },
                                      set: { new in
                                          guard !model.readerPath.isEmpty else { return }   // on its way out: nothing opens again
                                          model.readerPath = Array(model.readerPath.prefix(1)) + new
                                      })) {
            Group {
                // One view per page: a page that follows another in the same cover starts with nothing of the last one's.
                if let first = pages.first { ReaderView(target: first).id(first) }
            }
            .navigationDestination(for: ReaderTarget.self) { ReaderView(target: $0) }
        }
        .onChange(of: model.readerPath, initial: true) { _, path in if !path.isEmpty { held = path } }
        // A reader opened again before the last one's cover was gone: what its Back asked for no longer holds.
        .onAppear { ReaderDismissal.then = nil }
        // An experiment or picture opened from a link in the page shows over the reader; Close returns to the essay
        // (review R-02).
        .fullScreenCover(item: $model.readerExperiment, onDismiss: { model.dismissed(.readerExperiment) }) { t in
            ExperimentScreen(pieceID: t.pieceID).environment(model)
        }
        .fullScreenCover(item: $model.readerPicture, onDismiss: { model.dismissed(.readerPicture) }) { t in
            PictureViewer(startID: t.pictureID).environment(model)
        }
        // Settings over a page belongs to the stack and not to that page's bar: Back from About leads here again as About goes.
        .sheet(isPresented: $model.readerSettings, onDismiss: {
            model.readerSettingsRow = nil
            model.dismissed(.readerSettings)
        }) {
            SettingsView(returningTo: $model.readerSettingsRow) { model.nextFromSettings = $0 }.environment(model)
        }
    }
}

/// The open essay as the user sees it, also offered to the system for search and prediction.
enum ReaderActivity {
    static let type = "org.artificial-minds.app.reading"
}

struct ReaderView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    var target: ReaderTarget

    @State private var machine = ReaderStateMachine(openedAt: Date())
    @State private var headings: [(id: String, text: String, level: Int)] = []
    /// The bar slides away as the reader reads on and comes back on a small scroll up (the owner, 22 December 2026). Its
    /// room at the top stays, so the page never moves when it does.
    @State private var barsShown = true
    @State private var barHeight: CGFloat = 0
    /// The bar's room from the left edge, and where it is clear of the buttons that a small iPad window has there.
    @State private var roomLeft: CGFloat = 0
    @State private var clearOfButtons: CGFloat = 0
    /// The reader is more than one screen down the page: the Menu offers Top of page.
    @State private var farDown = false
    @State private var toTop = 0
    @State private var readerID = UUID()
    @State private var progress: Double = 0
    @State private var note: SourceNote?
    @State private var noteRoute: Route?
    @State private var showContents = false
    /// Whether the page Back goes to is another than Home, kept while this page leaves.
    @State private var behind: Bool?
    /// An experiment tapped in Contents: it opens once the sheet is gone.
    @State private var fromContents: URL?
    /// A book closes before the reader returns to the previous essay.
    @State private var bookOpen = false
    @State private var dismissBook = 0
    @State private var partOpen = false
    @State private var pageEscape = 0
    @State private var selectedChapter: String?
    /// iPad: Contents stands as a column at the left, open from the start, as in the mock (sitting 9).
    @State private var columnOpen = true
    @State private var outerWidth: CGFloat = 0
    @Environment(\.horizontalSizeClass) private var hSize
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var attempt = 0
    @State private var jump: ReaderJump?
    @State private var keyScroll = KeyScroll(page: false, down: true, token: 0)
    /// The hand-over from the cover to the page (mock round 9, "The seam"): the page is drawn under the cover once
    /// it has loaded; when it says where its title and picture are, the cover's glide there and the cover lifts.
    @State private var pageLoaded = false
    @State private var head: (title: CGRect?, picture: CGRect?)?
    @State private var landed = false
    @State private var coverGone = false
    /// How often the system ended this page's process. The cover then stands until the page is back.
    @State private var endings = 0
    /// The page was not at its top as that happened: the cover is paper with the spinner, since the title is not where the reader is.
    @State private var plainCover = false
    /// The kept place has been put back for the last time on load (SiteWebView's `.restored`).
    @State private var restoreSettled = false
    /// The page's fonts are in and it has drawn two frames (SiteWebView's `.painted`).
    @State private var painted = false
    /// The page was loaded again in a web view of its own because the first did not draw (once per screen).
    @State private var redrawn = false
    /// The page loaded and had not said it was drawn 4 s later: the cover stays until it does, or until the reader's
    /// limit puts up "This did not load." (step 7c, S7-firstrun-03d).
    @State private var waitingForDraw = false
    /// Asks the web view to nudge WebKit to draw while the reader waits (SiteWebView.drawKick).
    @State private var drawKick = 0
    /// WebKit did not start the page's load in its first web view, asked twice, so the page went to another web view
    /// (step 7e, S7-firstrun-03e). Once per attempt: the second web view only waits for the reader's limit.
    @State private var secondView = false
    @State private var webWidth: CGFloat = 0
    /// Short, wide windows (the Duo closed, a phone on its side): the controls stand on the side edge, never
    /// over the words, so they stay shown (mock README round 8, tester fault 3).
    @State private var sideBars = false
    @State private var screenSize: CGSize = .zero
    /// After a turn, until this time, the bar's bottom is measured again (review R-07).
    @State private var remeasureUntil = Date.distantPast
    @State private var systemSideBars = false
    /// The room the app's bars take at the top and bottom, measured once, so the page's padding does not move
    /// when the bars hide on scroll.
    @State private var topInset: CGFloat = 0
    @State private var stackTop: CGFloat = 0
    /// The top safe area as it is now (status bar, plus the bar when it shows; it changes on a turn), for the paper
    /// band that keeps the page's text from showing under the clock and the floating controls (tester A02, A03).
    @State private var liveSafeTop: CGFloat = 0
    /// Where the bar ends on the screen, from the screen's top, which is also the web view's top. This stack is laid
    /// out under the bar, so its top is the bar's bottom (run 48699436712: 116 points on the iPhone, where the paper's
    /// safe area said 168 and put a 52-point white band between the bar and the page). Before the first measure: the
    /// safe area's figure.
    private var barTop: CGFloat { stackTop > 0 ? stackTop : topInset }
    @State private var bottomInset: CGFloat = 0
    /// The cover title's drawn height and the slow line's or the failure's, so the line can sit under the title and
    /// still inside the window (hunt app-review-2).
    @State private var coverTitleHeight: CGFloat = 0
    @State private var coverStateHeight: CGFloat = 0
    @ScaledMetric(relativeTo: .body) private var bodySize: CGFloat = 17

    /// The article of this page as it was last listed. One that is taken off the website while it is open leaves the list, and the page
    /// that is on the device stays.
    @State private var listed: Piece?
    var piece: Piece? { target.pieceID.flatMap { model.piece($0) } ?? listed }
    /// It is in no list any more.
    private var takenOff: Bool { target.pieceID.map { model.index != nil && model.piece($0) == nil } ?? false }
    var pageURL: URL? { piece?.url ?? target.url }

    /// The column shows on an iPad at a regular width of 700 points or more, when the page has Contents.
    private var hasContents: Bool { piece?.kind == .essay && !bookOpen && contents.chapters.count >= 3 }
    private var columnFits: Bool {
        // At the accessibility text sizes the 240 to 320 point column broke words inside ("Conte" / "nts", "Ontolog" /
        // "y: write"): Contents opens as the sheet there, as in a narrow window (step 4, F16).
        UIDevice.current.userInterfaceIdiom == .pad && hSize == .regular && outerWidth >= 700 && hasContents
            && !typeSize.isAccessibilitySize
    }
    /// The mock's width: 30 percent of the window, from 240 to 320 points.
    private var columnWidth: CGFloat { max(240, min(320, outerWidth * 0.3)) }

    var body: some View {
        // The iPad's column is a leading safe-area inset, so the reader's own layout (its stack's top, the bar's
        // bottom, the web view's vertical edges) is the same with or without it (sitting 9: an HStack round the
        // reader moved the page's inset and broke the cover's seam).
        readerStack
            .safeAreaInset(edge: .leading, spacing: 0) {
                if columnFits && columnOpen {
                    ContentsSheet(piece: piece, current: selectedChapter, chapters: contents.chapters, appendix: contents.appendix, onClose: {
                        withAnimation(.easeInOut(duration: 0.25)) { columnOpen = false }
                    }, open: { model.open($0) }) { id in
                        if id.isEmpty { goToTop(); return }
                        jump = ReaderJump(id: id, token: (jump?.token ?? 0) + 1)
                    }
                    .frame(width: columnWidth)
                    .background { ColumnClock(tapped: { goToTop() }, trace: { model.trace($0) }).accessibilityHidden(true) }
                    .overlay(alignment: .trailing) { Rectangle().fill(Theme.hair).frame(width: 1) }
                    .transition(.move(edge: .leading))
                }
            }
            // A swipe in from the left edge goes back (blind C retest R2-C-11).
            .background { EdgeBack { back() }.accessibilityHidden(true) }
            // Measured outside the inset, so the column's own width never feeds back into whether it fits (run
            // 48735622610: measured inside, the column shrank the width below 700, closed, and opened again, for ever).
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { w in
                if abs(w - outerWidth) > 0.5 { outerWidth = w }
            }
            .safeAreaInset(edge: .top, spacing: 0) { header }
            // The page makes its own room for a keyboard; the bars and the Contents column need none (KeyboardRoom).
            .ignoresSafeArea(.keyboard)
    }

    private var header: some View {
        let action: (() -> Void)? = hasContents ? { toggleContents() } : nil
        // It slides up inside its own room, cut at the foot of the clock's band, and while it is away its room lets every
        // touch through to the page.
        return ReadingBar(back: { back() }, arrow: bookOpen || (behind ?? model.behindIsNotHome(target)), contents: action,
                          openContents: hasContents ? { if !(columnFits && columnOpen) { toggleContents() } } : nil,
                          piece: piece, url: target.withdrawn ? nil : pageURL,
                          // An article alone: not About or the privacy policy.
                          farDown: { piece != nil && farDown })
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { h in
                if abs(h - barHeight) > 0.5 { barHeight = h }
            }
            .offset(y: barsShown ? 0 : -barHeight)
            .clipShape(Rectangle())
            .allowsHitTesting(barsShown)
            .accessibilityHidden(!barsShown)
            // Where the bar's room is clear of the window's three buttons, asked at the bar's own place, which stays while
            // the bar is away: the page's slim bar comes up there then.
            .background {
                Color.clear
                    .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).minX } action: { x in
                        if abs(x - clearOfButtons) > 0.5 { clearOfButtons = x }
                    }
                    .containerCornerOffset(.leading, sizeToFit: true)
            }
            .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).minX } action: { x in
                if abs(x - roomLeft) > 0.5 { roomLeft = x }
            }
    }

    private var pageLayers: some View {
        ZStack(alignment: .top) {
            Theme.paper.ignoresSafeArea()
                .onGeometryChange(for: EdgeInsets.self) { $0.safeAreaInsets } action: { e in
                    // Once only: the first measure with the bars shown. Never again, so nothing feeds back.
                    if (topInset == 0 || (Date() < remeasureUntil && barsShown)) && e.top > 0 { topInset = e.top; bottomInset = e.bottom }
                    if abs(e.top - liveSafeTop) > 0.5 { liveSafeTop = e.top }
                    // The system stands its bars on a side edge (the iPhone Duo closed: 382 x 620 points, narrower
                    // than the mock's 440, sitting 6): the controls never cover the words there, so they stay shown.
                    // The iPad's Contents column is a leading inset of our own, not the system's bars (sitting 9).
                    let own = columnFits && columnOpen ? columnWidth : 0
                    let side = e.leading - own > 20 || e.trailing > 20
                    if side != systemSideBars { systemSideBars = side }
                    if side { barsShown = true }
                }
                .onGeometryChange(for: CGSize.self) { $0.size } action: { size in
                    // A turn: the bar's height changes (no status bar on its side), so where the page starts is
                    // measured again for a second, with the bars shown (review R-07).
                    if screenSize != .zero && (abs(size.width - screenSize.width) > 1 || abs(size.height - screenSize.height) > 1) {
                        remeasureUntil = Date().addingTimeInterval(1.0)
                        barsShown = true
                    }
                    // The mock's trailing column (README round 8): 440 to 999 wide and under 760 tall.
                    let side = size.width >= 440 && size.width < 1000 && size.height < 760
                    screenSize = size
                    if side != sideBars { sideBars = side }
                    if side { barsShown = true }
                }
            if target.withdrawn {
                plainLine(target.withdrawnTitle == nil ? Words.pageWithdrawn : Words.essayWithdrawn, title: target.withdrawnTitle)
            } else if let url = pageURL {
                SiteWebView(model: model, url: url, piece: piece, bridge: true, fragment: target.fragment, atTop: target.atTop,
                            textFactor: model.textFactor(for: piece, dynamicTypeScale: Double(bodySize / 17)),
                            insets: EdgeInsets(top: barTop, leading: 0, bottom: bottomInset + 16, trailing: 0),
                            dismissBook: dismissBook, pageEscape: pageEscape, jump: jump, toTop: toTop, barAway: barsShown ? 0 : barHeight,
                            corner: barsShown ? 0 : max(0, clearOfButtons - roomLeft), keyScroll: keyScroll, drawKick: drawKick,
                            askAgain: !secondView, changeView: !secondView, onKey: { k in
                                switch k {
                                case "escape":
                                    // One press can come by two ways (the web view's key command or press, and the
                                    // page's own "key" message): one Back for it.
                                    model.trace("key escape from the page")
                                    let now = Date().timeIntervalSinceReferenceDate
                                    guard now - ReaderDismissal.lastKeyBack > 0.4 else { return }
                                    ReaderDismissal.lastKeyBack = now
                                    back()
                                case "pageDown", "pageUp": keyScroll = KeyScroll(page: true, down: k == "pageDown", token: keyScroll.token + 1)
                                default: break
                                }
                            }, onEvent: handle)
                    .id(attempt)
                    // Only top and bottom: on the iPhone Duo closed, and any phone on its side, the status bar and
                    // the controls stand on a side edge, and no line of the essay may run under them (sitting 4).
                    // Not hidden at all: the cover (paper, over the whole web view) hides the page while it loads, and
                    // WebKit draws it underneath, so the page is there when the cover lifts (testers A14, C-19; run
                    // 48909812020: 6b still a spinner at 9 s on the iPad with the page at 0.011).
                    .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { webWidth = $0 }
                    .overlay(alignment: .topLeading) {
                        if !coverGone {
                            GeometryReader { g in cover(width: g.size.width, height: g.size.height) }
                                .transition(.opacity)
                        }
                    }
                    .ignoresSafeArea(edges: .vertical)
            }
            if AppModel.tracing {
                // The state first: the accessibility layer cuts a long label at about 2,200 characters (ui-matrix hunt).
                Text("state: \(String(describing: machine.state))\n" + model.readerTrace.joined(separator: "\n"))
                    .font(.system(size: 1)).opacity(0.01)
                    .accessibilityIdentifier("reader-trace")
                // The keys alone, newest last: the whole trace is cut at its start's 2,200 characters, so its newest
                // lines, the keys, were never read (B-19's test).
                Text(model.readerTrace.filter { $0.contains("key") }.suffix(8).joined(separator: "\n"))
                    .font(.system(size: 1)).opacity(0.01)
                    .accessibilityIdentifier("reader-trace-keys")
                // The start watch's lines alone (step 7e, AppModel.startTrace): a page's files push them out of the tail below.
                Text(model.startTrace.joined(separator: "\n"))
                    .font(.system(size: 1)).opacity(0.01)
                    .accessibilityIdentifier("reader-trace-start")
                CountTraceLabel()
                // The newest lines, for the tests that time the end of a load or a Share (step 4): the whole trace is
                // cut at its start's 2,200 characters, so its newest lines were never read.
                Text(String(model.readerTrace.joined(separator: "\n").suffix(2000)))
                    .font(.system(size: 1)).opacity(0.01)
                    .accessibilityIdentifier("reader-trace-tail")
                // How the watched file was served last (`-uiTestingWatchFile`; follow the site: which copy of a
                // picture the page got, and its size).
                Text(model.watchedFile)
                    .font(.system(size: 1)).opacity(0.01)
                    .accessibilityIdentifier("reader-trace-watch")
            }
            // No rule under the bar (sitting 8, the owner: "no line on top"): the bar and the page meet without a line.
            // Paper under the status bar and the floating controls, so no line of the page shows through them; a short
            // fade at its foot, no line (tester A02, A03).
            if pageLoaded && liveSafeTop > 0 {
                VStack(spacing: 0) {
                    Theme.paper.frame(height: max(0, liveSafeTop - (barsShown ? 0 : barHeight)))
                    // The fade only once the page has scrolled: at the top it would wash out the page's first 10
                    // points, the picture's or the title's top (review R-23).
                    LinearGradient(colors: [Theme.paper, Theme.paper.opacity(0)], startPoint: .top, endPoint: .bottom)
                        .frame(height: 10)
                        .opacity(progress > 0.001 ? 1 : 0)
                    Spacer(minLength: 0)
                }
                .ignoresSafeArea(edges: .top)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
                .animation(.easeInOut(duration: 0.2), value: liveSafeTop)
            }
        }
    }

    private var pageWithKeys: some View {
        pageLayers
        // Where this stack starts on the screen: right under the bar (sitting 7).
        .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).minY } action: { y in
            // QA-065. The header is persistent. A turn can deliver this measurement before the size callback
            // or after its fallback window. Dropping it leaves Contents, links and search using the old bar height.
            // The page's own scroll does not move this stack. Ignore transient offscreen frames and subpixel noise.
            guard y > 0, y < 200, abs(y - stackTop) > 0.5 else { return }
            stackTop = y
            model.trace("stack top \(Int(y)), bars \(Int(topInset))")
        }
        // Escape goes back even while the bars are hidden (tester B-04).
        .background { Button("") { KeyCatcher.KeyView.escapeOnTop() }.keyboardShortcut(.cancelAction).opacity(0).accessibilityHidden(true) }
        // The reader's keys through the second fixer's KeyCatcher (B-19): Escape and Command-[ go back, Space and
        // Shift-Space a screen, the arrows a line (reader.js `scroll`).
        .background {
            KeyCatcher(escape: { escape() }, page: { down in keyScroll = KeyScroll(page: true, down: down, token: keyScroll.token + 1) },
                       line: { down in keyScroll = KeyScroll(page: false, down: down, token: keyScroll.token + 1) })
                .frame(width: 1, height: 1).accessibilityHidden(true)
        }
    }

    private var readerStack: some View {
        pageWithKeys
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)

        .sheet(isPresented: $showContents, onDismiss: openFromContents) {
            ContentsSheet(piece: piece, current: selectedChapter, chapters: contents.chapters, appendix: contents.appendix, open: {
                fromContents = $0
                showContents = false
            }) { id in
                showContents = false
                if id.isEmpty { goToTop(); return }
                jump = ReaderJump(id: id, token: (jump?.token ?? 0) + 1)
            }
            .closesOnEscape { showContents = false }
            .ignoresSafeArea(.keyboard)        // no field here (KeyboardRoom)
            .presentationDetents([.large])
            .presentationContentInteraction(.scrolls)
        }
        .sheet(item: $note, onDismiss: followNoteLink) { n in
            ScrollView {
                Text(n.text)
                    .font(Theme.serif(17))
                    .tint(Theme.red)
                    .padding(Layout.side)
                    .environment(\.openURL, OpenURLAction { url in
                        guard note?.id == n.id, let router = model.router else { return .discarded }
                        let route = router.route(url, current: piece)
                        if case .ignore = route { return .discarded }
                        if case .outside = route, TestSwitch.offline { return .discarded }
                        noteRoute = route
                        note = nil
                        return .handled
                    })
            }
            .accessibilityIdentifier("reader-note")
            .modifier(SourceNoteChrome())
            .closesOnEscape { note = nil }
            .ignoresSafeArea(.keyboard)        // no field here (KeyboardRoom)
            .presentationDetents([.fraction(0.4), .large])
        }
        .task(id: round) { await watchSlow() }
        .onAppear {
            if behind == nil { behind = model.behindIsNotHome(target) }
            if listed == nil { listed = piece }
            model.traceOpen("reader \(piece?.id ?? pageURL?.lastPathComponent ?? "")")
            if piece == nil && !target.withdrawn && !TestSwitch.old("SPIN") { model.trace("cover with the spinner") }
            if Self.assistiveTechRunning { barsShown = true }
            ReaderTop.opened(readerID) { goToTop() }
        }
        .onDisappear { ReaderTop.closed(readerID); SharePanel.close(now: true) }
        // The bars never hide while VoiceOver or Switch Control runs (SiteWebView drops the page's "bars" messages
        // then), and when one is turned on with the bars hidden they come back, so Back is always there (hunt
        // app-review-3: turned on after a scroll, the bars stayed hidden for good).
        .onReceive(NotificationCenter.default.publisher(for: UIAccessibility.voiceOverStatusDidChangeNotification)) { _ in
            showBarsForAssistiveTech()
        }
        .onReceive(NotificationCenter.default.publisher(for: UIAccessibility.switchControlStatusDidChangeNotification)) { _ in
            showBarsForAssistiveTech()
        }
        // VoiceOver's two-finger scrub goes back, as the system's own Back does (hunt app-review-3).
        .accessibilityAction(.escape) { back() }
        #if !AM_ISOLATED_REGRESSION
        .userActivity(ReaderActivity.type, isActive: piece != nil) { activity in
            guard let piece else { return }
            activity.title = piece.title
            activity.webpageURL = piece.url
            activity.isEligibleForSearch = true
            activity.isEligibleForPrediction = true
            activity.isEligibleForHandoff = false     // Handoff waits for 1.1 (plan, section 1)
        }
        #endif
    }

    /// The piece's chapters from the index (the website's site map), or the page's own headings when the index
    /// has none.
    private var contents: (chapters: [ContentsEntry], appendix: [ContentsEntry]) {
        if let piece, !(piece.chapters.isEmpty && piece.appendix.isEmpty) {
            let entry = { (c: Chapter) in ContentsEntry(id: c.id, title: c.title, number: c.num.flatMap { $0.isEmpty ? nil : $0 }) }
            // The appendix's own heading is the small capitals over its entries, not an entry.
            var seen = Set<String>()
            let apx = piece.appendix.filter { $0.title.lowercased() != "appendix" && seen.insert($0.id).inserted }
            var ids = Set<String>()
            let chapters = piece.chapters.filter {
                !$0.id.isEmpty && !$0.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    && ids.insert($0.id).inserted
            }
            return (chapters.map(entry), apx.map(entry))
        }
        return (headings.filter { $0.level == 2 && !$0.id.isEmpty }.map { ContentsEntry(id: $0.id, title: $0.text, number: nil) }, [])
    }

    // MARK: The cover: the title and picture where the page will set them, then the page under them.

    /// The boxes the cover draws in, in the web view's points: where the page set them once it says so (`landed`),
    /// else where the mock measured the page sets them (Starter/covers.json), else a plain column.
    private func coverBoxes(width: CGFloat) -> (title: CGRect, fontSize: CGFloat, lineHeight: CGFloat, picture: CGRect?, pictureURL: URL?,
                                               tracking: CGFloat, centered: Bool, balanced: Bool, more: [(CGRect, URL)], soft: CoverPlan.Soft?) {
        let top = barTop
        let plan = pageURL.flatMap { model.coverPlan.readerPlacement(for: $0, width: Double(width)) }
        var title = CGRect(x: 16, y: top + 16, width: width - 32, height: 80)
        var fs: CGFloat = 34, lh: CGFloat = 38, ls: CGFloat = 0, centered = false, balanced = true
        var pic: CGRect?
        var more: [(CGRect, URL)] = []
        var soft: CoverPlan.Soft?
        var picURL = piece?.listPicture?.url
        if let plan, let t = plan.title.first {
            let all = plan.title.map(\.box)
            let minY = all.map(\.y).min()!, maxY = all.map { $0.y + $0.h }.max()!
            title = CGRect(x: t.box.x, y: minY + top, width: t.box.w, height: maxY - minY)
            fs = t.fontSize; lh = t.lineHeight > 0 ? t.lineHeight : fs * 1.08; ls = t.letterSpacing; centered = t.centered; balanced = t.balanced
            soft = plan.soft
            more = plan.more.map { (CGRect(x: $0.box.x, y: $0.box.y + top, width: $0.box.w, height: $0.box.h), $0.url) }
            pic = plan.picture.map { CGRect(x: $0.x, y: $0.y + top, width: $0.w, height: $0.h) }
            picURL = plan.pictureURL ?? picURL
        } else if let lp = piece?.listPicture {
            let h = (width - 32) / CGFloat(lp.aspect ?? 1.5)
            pic = CGRect(x: 16, y: top + 16, width: width - 32, height: h)
            title.origin.y = top + 16 + h + 24
        }
        if landed, let head {
            if let t = head.title { title = CGRect(x: t.minX, y: t.minY, width: t.width, height: t.height) }
            if let p = head.picture {
                if let was = pic { more = more.map { ($0.0.offsetBy(dx: p.minX - was.minX, dy: p.minY - was.minY), $0.1) } }
                pic = p
            }
        }
        return (title, fs, lh, pic, picURL, ls, centered, balanced, more, soft)
    }

    private func cover(width: CGFloat, height: CGFloat) -> some View {
        let b = coverBoxes(width: width)
        // The slow line or the failure goes under the title (sitting 8: it follows the title's real height, so on the
        // Duo a three-line title never runs into "This did not load."), but never below the window's foot: on a phone
        // on its side, or a short iPad window, the title starts 360 to 560 points down (Starter/covers.json) and the
        // spinner, the line and Try again were off the screen, with a blank-looking reader (hunt app-review-2).
        let under = plainCover ? barTop + 16 : b.title.minY + (piece != nil ? coverTitleHeight + 28 : 0)
        let foot = height - bottomInset - 16 - coverStateHeight
        let lifted = under > foot
        let stateY = max(barTop + 8, min(under, foot))
        return ZStack(alignment: .topLeading) {
            Theme.paper
            if !plainCover, let p = b.picture, let u = b.pictureURL {
                ZStack(alignment: .topLeading) {
                    StoredImage(url: u, tint: .clear, contentMode: .fit, alt: piece?.listPicture?.alt ?? "")
                        .frame(width: p.width, height: p.height)
                    ForEach(Array(b.more.enumerated()), id: \.offset) { _, m in
                        StoredImage(url: m.1, tint: .clear, contentMode: .fit, alt: "")
                            .frame(width: m.0.width, height: m.0.height)
                            .offset(x: m.0.minX - p.minX, y: m.0.minY - p.minY)
                    }
                }
                .modifier(SoftEdges(soft: b.soft))
                .offset(x: p.minX, y: p.minY)
            }
            if !plainCover, let piece {
                // Set as the page sets it: its size, line height, letter spacing and balanced lines (sitting 10).
                CoverTitle(text: pageURL.flatMap { model.coverPlan.coverTitle(for: $0) } ?? piece.title, size: b.fontSize, lineHeight: b.lineHeight, tracking: b.tracking,
                           width: b.title.width, centered: b.centered, balanced: b.balanced)
                    .frame(width: b.title.width, alignment: b.centered ? .center : .leading)
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { h in
                        if abs(h - coverTitleHeight) > 0.5 { coverTitleHeight = h }
                    }
                    .offset(x: b.title.minX, y: b.title.minY)
            }
            VStack(spacing: 16) {
                switch machine.state {
                case .slow:
                    ProgressView().progressViewStyle(.circular).tint(Theme.ink)   // a sign that moves (tester C-09)
                case .cover where (piece == nil || plainCover) && !TestSwitch.old("SPIN"):
                    // A site page (About, Privacy policy) has no title on its cover, and About no picture: plain paper read
                    // as a blank page for 1 to 4 s (step 7b, S7-firstrun-08). The spinner shows from the first frame.
                    ProgressView().progressViewStyle(.circular).tint(Theme.ink)
                case .failed(let f):
                    // The mock: the line and Try again centred under the title.
                    Text(f.message).font(Theme.serif(19)).foregroundStyle(Theme.inkSoft)
                        .multilineTextAlignment(.center)
                    Button(Words.tryAgain) { retry() }.buttonStyle(SoftPressStyle())
                default:
                    EmptyView()
                }
            }
            .frame(width: max(0, width - 32))
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { h in
                if abs(h - coverStateHeight) > 0.5 { coverStateHeight = h }
            }
            // Lifted over the picture: on paper of its own, so it reads (its size is measured without it).
            .background {
                if lifted && coverStateHeight > 0 {
                    RoundedRectangle(cornerRadius: 14).fill(Theme.paper.opacity(0.94)).padding(-12)
                }
            }
            .offset(x: 16, y: stateY)
            if AppModel.tracing && coverStateHeight > 0 {
                // UI tests only: where the line would sit under the title, and where it is placed (app-review-2).
                Text(String(format: "cover state: under the title %.0f, placed %.0f, height %.0f, window %.0f",
                            Double(under), Double(stateY), Double(coverStateHeight), Double(height)))
                    .font(.system(size: 1)).opacity(0.01)
                    .accessibilityIdentifier("cover-state-trace")
            }
        }
        .frame(width: width, alignment: .topLeading)
        // The cover fades as one sheet. Its paper and its picture each fading by itself let the paper under them through,
        // and the picture and the title went a quarter paler while the page took over.
        .compositingGroup()
        // Try again must answer on a page that loaded and never drew (step 7c).
        .allowsHitTesting(!pageLoaded || waitingForDraw)
    }

    /// The narrowest width that keeps the title in as few lines as the box allows, as CSS's text-wrap: balance.
    private func balancedWidth(_ text: String, fontSize: CGFloat, box: CGFloat) -> CGFloat {
        guard box > 0, let font = UIFont(name: "Iowan Old Style", size: fontSize) else { return box }
        let full = (text as NSString).size(withAttributes: [.font: font]).width
        let lines = max(1, ceil(full / box))
        guard lines > 1 else { return box }
        return min(box, full / lines * 1.08 + fontSize)
    }

    /// One wait for the page: it begins with each web view, and again when the page's process has ended.
    private var round: [Int] { [attempt, endings] }

    private func startsAgain() {
        bookOpen = false
        partOpen = false
        machine.retry(now: Date())
        pageLoaded = false; head = nil; landed = false; coverGone = false; restoreSettled = false; painted = false
        waitingForDraw = false
    }

    private func retry() {
        startsAgain()
        plainCover = false
        secondView = false
        attempt += 1
    }

    /// The page is drawn and has said where its title and picture are (or did not say in time): the cover's
    /// title and picture glide onto the page's own in 220 ms, and the cover lifts away. With a saved place or a
    /// fragment the page is not at its top, so there is nothing to glide to: the cover only fades.
    private func handOver(force: Bool = false) {
        guard !coverGone else { return }
        let atTop = !plainCover && target.fragment == nil && (target.atTop || piece.flatMap { model.places.place(for: $0.url) } == nil)
        // A kept place: the cover stays until the page is there, so it lifts on the place and never on the page's top
        // (step 7, S7-firstrun-05). The 1.5 s backstop after the load still lifts it.
        if !atTop && (plainCover || target.fragment == nil) && !restoreSettled && !force && !TestSwitch.old("S705") { return }
        // Never onto a page WebKit has not drawn yet (step 7, S7-firstrun-02). The 3 s backstop after the load lifts it.
        if !painted && !force && !TestSwitch.old("PAINT") { return }
        let reduce = UIAccessibility.isReduceMotionEnabled
        if atTop && head != nil && !reduce {
            withAnimation(.easeInOut(duration: 0.22)) { landed = true }
        }
        Task {
            try? await Task.sleep(for: .milliseconds(atTop && !reduce ? 240 : 0))
            // Asked twice within the glide (the page's head and its load): one lift.
            guard !coverGone else { return }
            withAnimation(.easeOut(duration: 0.15)) { coverGone = true; machine.pageReady() }
            model.trace("cover lifted")
            DrawDiag.now("at cover lifted")
        }
    }

    private func plainLine(_ line: String, title: String?) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            if let title { Text(title).font(Theme.serif(28)).foregroundStyle(Theme.ink) }
            Text(line).font(Theme.serif(19)).foregroundStyle(Theme.inkSoft)
        }
        .padding(.horizontal, Layout.side)
        .padding(.top, 72)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func watchSlow() async {
        // Nothing to wait for without a page (the withdrawn screen: review R-04).
        guard !target.withdrawn, pageURL != nil else { return }
        // Every half second until the page shows or a real error is up: the progress line at 2.5 s, and "This did not
        // load." with Try again when the wait has gone on too long (tester C-03: never a cover for good). How long is
        // ReaderStateMachine's: 30 s with nothing come, or 45 s after the page's first bytes; a load that fails puts the
        // line up itself, sooner (step 6, F2: at 15 s the line came while a slow page was still on its way).
        var halfSeconds = 0, last = Date()
        while true {
            try? await Task.sleep(for: .milliseconds(500))
            // iOS held the app still in the background, where it most often ends a page's process: that time is no wait of the reader's, and
            // must not end it in "This did not load." on the way back.
            let awake = Date()
            if awake.timeIntervalSince(last) > 5, !Task.isCancelled, !coverGone, machine.state == .cover || machine.state == .slow { machine.retry(now: awake) }
            last = awake
            // A cancelled wait (Try again, or the reader closed) ends here, never marks the new attempt or the app (R-04).
            guard !Task.isCancelled, !coverGone else { return }
            // A loaded page: the cover goes when the page says it is drawn, or at the backstop 4 s after the load.
            if pageLoaded && !waitingForDraw { continue }
            if case .failed = machine.state, !machine.timedOut { return }
            let now = Date()
            machine.tick(now: now)
            if waitingForDraw {
                // Loaded, not drawn (step 7c): the cover and its spinner stay, WebKit is nudged every second, and
                // "This did not load." with Try again ends the wait by ReaderStateMachine's rule: 30 s after the load at
                // the soonest, and never while the page is still receiving files (45 s after the last one, step 6, F2;
                // step 7d: step 7c counted 30 s from the open, and a slow page that loaded after that was failed at once).
                // A "painted" that comes later still lifts the cover onto the page.
                halfSeconds += 1
                if halfSeconds % 2 == 0 { drawKick += 1 }
                if machine.giveUpIfDue(ReaderFailure.from(URLError(.timedOut), online: model.online), now: now) {
                    model.trace("gave up waiting: the page loaded and did not draw")
                }
                continue
            }
            if machine.giveUpIfDue(ReaderFailure.from(URLError(.timedOut), online: model.online), now: now) {
                model.trace("gave up waiting")
                model.noteNetworkFailure(URLError(.timedOut))
            }
        }
    }

    private func handle(_ e: BridgeEvent) {
        switch e {
        case .ready(let h):
            showBar(true)      // a page loaded again starts with its bar
            headings = h
            // The page is parsed and its text is there: if every picture has not arrived 0.8 s later, show it anyway
            // (testers A14, B-23, C-19; sitting 14: was 3 s, a wait the owner saw as a blank page). The pages are in
            // the app now, so the full load is usually first.
            let a = round
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(800))
                // Only for the same attempt (review R-17).
                if !pageLoaded && a == round { model.trace("shown before every picture"); handle(.loaded) }
            }
        case .arrived:
            // The page's first bytes: a failure line the timer put up goes, and the progress line shows (F2).
            let was = machine.state
            machine.arrived(now: Date())
            if was != machine.state { model.trace("bytes came: the failure line goes") }
        case .loaded:
            if !pageLoaded {
                model.trace("page shown")
                if let piece, piece.kind == .essay {
                    model.places.opened(piece)
                    model.saveState()
                }
            }
            pageLoaded = true
            machine.loaded(now: Date())
            if let piece { model.markOpened(piece) }
            if head != nil { handOver() }
            // The backstop: 4 s after the load the cover lifts, whether or not the page has said where its title is or
            // that it is drawn (the same attempt only: review R-17). A loaded page is never thrown away (step 7b,
            // S7-firstrun-03 and -03b): the step 7 defence loaded a page not drawn in 4 s again in a new web view, and that
            // view needs a page process of its own, which on a busy simulator took 1 to 18 s to start and once more than
            // 23 s, under a cover with a spinner; and a "painted" that came 2 ms after the 4 s threw a drawn page away.
            // A "painted" that comes late keeps the page. `-uiTestingOld RELOAD` keeps the step 7 way.
            let a = round
            Task {
                try? await Task.sleep(for: .milliseconds(4000))
                guard a == round, !coverGone else { return }
                if TestSwitch.old("RELOAD") && !painted && !redrawn {
                    redrawn = true
                    model.trace("not drawn 4 s after the load: a new web view")
                    SiteWebView.freshNext = true
                    retry()
                    return
                }
                // Never onto a page WebKit has not drawn (step 7c, S7-firstrun-03d: the bars over a white page for 20 to
                // 35 s). `-uiTestingOld DRAW` keeps the step 7b way, which lifted it.
                if !painted && !TestSwitch.old("DRAW") {
                    guard !waitingForDraw else { return }   // the load is handled twice (before every picture, then all)
                    waitingForDraw = true
                    model.trace("not drawn 4 s after the load: the cover stays")
                    DrawDiag.now("at backstop")
                    return
                }
                model.trace(painted ? "cover lifted by the backstop" : "cover lifted by the backstop, not drawn yet")
                DrawDiag.now("at backstop")
                handOver(force: true)
            }
        case .head(let t, let p):
            head = (t, p)
            if AppModel.uiTesting, let t {
                let predicted = coverBoxes(width: webWidth).title
                model.trace(String(format: "seam: title predicted %.1f,%.1f, page %.1f,%.1f", predicted.minX, predicted.minY, t.minX, t.minY))
                // Where the cover's lines of text start (the top of their glyph box), to set beside the page's.
                let b = coverBoxes(width: webWidth)
                let ct = CoverTitle(text: pageURL.flatMap { model.coverPlan.coverTitle(for: $0) } ?? piece?.title ?? "",
                                    size: b.fontSize, lineHeight: b.lineHeight, tracking: b.tracking, width: b.title.width, centered: b.centered, balanced: b.balanced)
                let f = CoverTitle.font(b.fontSize)
                let tops = (0..<ct.lineCount).map { i in
                    b.title.minY + CGFloat(i) * b.lineHeight + (b.lineHeight - (f.ascender - f.descender)) / 2
                }
                model.trace("cover title lines: " + tops.map { String(format: "%.1f", Double($0)) }.joined(separator: ", ")
                            + String(format: " (size %.1f, line %.1f, width %.0f)", Double(b.fontSize), Double(b.lineHeight), Double(webWidth)))
            }
            if pageLoaded { handOver() }
        case .failed(let err):
            // A load WebKit stopped because the reader closed or moved on is not a failure (review R-04).
            if (err as NSError).domain == NSURLErrorDomain && (err as NSError).code == NSURLErrorCancelled { return }
            // Taken off the website, and not on the device either: Try again could never bring it.
            if takenOff { model.trace("taken off, and not on the device: back"); back(); return }
            machine.failed(ReaderFailure.from(err, online: model.online))
            model.noteNetworkFailure(err)
        case .restored:
            restoreSettled = true
            if pageLoaded && head != nil { handOver() }
        case .painted:
            painted = true
            if waitingForDraw {
                model.trace("drawn after the backstop: the cover lifts")
                handOver(force: true)
            } else if pageLoaded && head != nil { handOver() }
        case .needsNewView:
            attempt += 1
        case .notStarted:
            // Nothing of the page has come, so nothing is thrown away; the wait and its limits go on (step 7e).
            secondView = true
            attempt += 1
        case .processEnded:
            // By the page's own last word: WebKit has set its view back to the top by now.
            let atTop = progress <= 0.0005
            startsAgain()
            plainCover = !atTop
            endings += 1
            model.trace(atTop ? "cover back, as at an opening" : "cover back, plain")
            showBar(true)
        case .processGone:
            // WebKit's page process died three times in a row: the reader starts again with its cover (review R-01).
            model.trace("reader starts again")
            retry()
        case .restoredPosition(let headingID, let fraction):
            // Reflect the resolved position, including a fallback after a page edit.
            // Only a reader-selected place updates the saved history below.
            progress = fraction
            selectedChapter = headingID
        case .place(let p):
            progress = p.progress
            selectedChapter = p.headingID
            model.places.save(p)
            model.placesChanged()
        case .passing(let p):
            model.places.pass(p)
            model.placesChanged()
        case .part(let open): partOpen = open
        case .book(let open):
            bookOpen = open
            if open { showBar(true) }
        case .bars(let up): showBar(up)
        case .far(let far): farDown = far
        case .clock: goToTop()
        case .note(let t): note = t
        case .picture(let src):
            if let id = model.index?.pictures.first(where: { $0.file == SiteURL.toWeb(src) || $0.sizes.values.contains { $0 == SiteURL.toWeb(src) } })?.id {
                model.go(.picture(id: id))
            }
        case .selection: break
        // The words at the page's foot, or any link to the site's front page: as the logo in the bar.
        case .navigate(.home): model.goHome()
        case .navigate(let route): model.nextReaderAtTop = true; model.go(route); model.nextReaderAtTop = false
        }
    }

    private static var assistiveTechRunning: Bool {
        UIAccessibility.isVoiceOverRunning || UIAccessibility.isSwitchControlRunning
    }

    /// The bar never goes while VoiceOver or Switch Control runs, on a screen whose controls stand at its side, or while
    /// Contents, a note or a book of the Canon is open.
    private func showBar(_ up: Bool) {
        let stays = Self.assistiveTechRunning || sideBars || systemSideBars || showContents || (columnFits && columnOpen)
            || note != nil || bookOpen || !coverGone
        let show = up || stays
        guard show != barsShown else { return }
        model.trace(show ? "bar back" : "bar away")
        withAnimation(UIAccessibility.isReduceMotionEnabled ? nil : .easeOut(duration: 0.2)) { barsShown = show }
    }

    private func goToTop() {
        showBar(true)
        toTop += 1
    }

    private func showBarsForAssistiveTech() {
        model.trace("assistive technology changed: bars shown")
        withAnimation(.easeOut(duration: 0.2)) { barsShown = true }
    }

    private func toggleContents() {
        if columnFits { withAnimation(.easeInOut(duration: 0.25)) { columnOpen.toggle() } }
        else { showContents = true }
    }

    private func openFromContents() {
        guard let url = fromContents else { return }
        fromContents = nil
        model.open(url)
    }

    // Let the sheet finish closing before pushing or presenting its destination.
    private func followNoteLink() {
        guard let route = noteRoute else { return }
        noteRoute = nil
        if case .samePage(let fragment) = route {
            guard !fragment.isEmpty else { return }
            jump = ReaderJump(id: fragment.removingPercentEncoding ?? fragment, token: (jump?.token ?? 0) + 1)
        } else {
            handle(.navigate(route))
        }
    }

    /// Escape closes the open part of the appendix, as on the website, when the reader is at it. Else it goes back.
    private func escape() {
        if partOpen { pageEscape += 1 } else { back() }
    }

    private func back() {
        if bookOpen { dismissBook += 1; return }
        model.saveState()
        if model.readerPath.count > 1 {
            if let row = model.readerPath.removeLast().fromSettings { model.readerSettingsRow = row; model.readerSettings = true }
            return
        }
        let back = model.readerReturn
        model.readerReturn = .none
        // Search or Settings comes back once the reader's cover has gone, from the cover's onDismiss (RootView), not
        // after a fixed 450 ms: a sheet asked for while the cover is still going away is dropped, now and then on a slow
        // device (hunt app-review-6).
        // Over Search the sheet is still there under the reader (step 6, F1): nothing to bring back.
        if back != .none && !model.readerIsOverSearch {
            let model = model
            ReaderDismissal.then = { if back == .search { model.showSearch = true } else { model.showSettings = true } }
        }
        // Over Search, emptying the path closes the reader; a dismiss() after it reached the search sheet under it and
        // closed that too (step 6, run 49787082719: Search was gone after Back).
        let over = model.readerIsOverSearch
        model.readerPath = []
        if !over { dismiss() }
    }
}

/// What Back from the first page opens once the reader's cover is gone: set by Back, run by the cover's onDismiss in
/// RootView, forgotten when a reader opens again (hunt app-review-6).
@MainActor
enum ReaderDismissal {
    static var then: (@MainActor () -> Void)?
    /// When a key from the page last went back (one Back for one press that arrives by two ways, B-19).
    static var lastKeyBack: TimeInterval = 0

    /// The cover is gone: run what Back asked for, once.
    static func run() {
        let f = then
        then = nil
        f?()
    }
}

/// A sheet can occupy the entire screen in compact height. Keep Close
/// outside the scroll view, with the full height available for the note.
private struct SourceNoteChrome: ViewModifier {
    @Environment(\.verticalSizeClass) private var height
    @Environment(\.dismiss) private var dismiss

    func body(content: Content) -> some View {
        HStack(alignment: .top, spacing: 0) {
            content
            if height == .compact {
                Button { dismiss() } label: {
                    InkIcon("am-close", size: 22).foregroundStyle(Theme.ink)
                        .frame(width: 36, height: 36)
                        .background(Circle().fill(Theme.tint))
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Words.close)
                .accessibilityIdentifier("reader-note-close")
                .padding(.trailing, CGFloat(Layout.side))
                .padding(.top, 4)
            }
        }
    }
}
