import SwiftUI
import Network
import WidgetKit
import AMCore

#if AM_ISOLATED_MIRROR && !AM_ISOLATED_REGRESSION
#error("A mirror requires the isolated simulator configuration")
#endif
#if AM_ISOLATED_REGRESSION
#if !DEBUG || !targetEnvironment(simulator)
#error("Isolated regression requires a Debug simulator build")
#endif

// Never fall through to a real HTTP client, including when the system relaunches
// the app without arguments. Only the explicit mirror build defaults to a server.
enum IsolatedTransport {
    static func port(_ args: [String], offline: Bool) -> UInt16? {
        guard !offline else { return nil }
        let keys = args.indices.filter { args[$0] == "-uiTestingSiteAt" }
        if let i = keys.first {
            guard keys.count == 1, i + 1 < args.count,
                  let value = UInt16(args[i + 1]), value >= 1024,
                  String(value) == args[i + 1] else { return nil }
            return value
        }
        #if AM_ISOLATED_MIRROR
        return 49173
        #else
        return nil
        #endif
    }
}
#endif
/// The app's one model: the index, the store, the places, the connection and where to go next.
/// Every screen reads from here; nothing below the SwiftUI layer decides content rules (those are
/// in AMCore, tested on every build).
@MainActor
@Observable
final class AppModel {
    // Content
    private(set) var index: ContentIndex?
    private(set) var search: SearchEngine?
    @ObservationIgnored private var searchSourceURLs: [URL] = []
    private(set) var launch: LaunchState = .loadingName { didSet { if launch == .firstVisitNeedsConnection { Opening.shared.skip() } } }
    var places = PlaceBook()

    /// What the app carries for reading (Pages/: every essay and experiment with every file they load), read once at launch.
    var carriedBytes: Int = 0
    /// Settings' switch: whether the reader wants the gallery's pictures kept. Nil until the ledger has been read.
    private(set) var galleryWanted: Bool?
    /// Every picture of the gallery that the reader wants kept has arrived.
    private(set) var galleryKept = false
    private(set) var essaysKept = false
    /// Nothing is left to keep, so the offline line has nothing to offer.
    var everythingKept: Bool { galleryKept && (carriedBytes > 0 || essaysKept) }
    /// Kept sets whose files did not all arrive in the last pass: it is run again by itself (keepAgainLater).
    var incompleteSets: Set<KeepSet> = []
    /// The last pass stopped because the device is full: Settings says "Not enough space on this device." (S-04).
    var storeFull = false
    /// The gallery's pictures were too much for the device, so their switch went back to off. The line that says so stays
    /// until the reader turns it on again.
    @ObservationIgnored private var galleryDidNotFit = false
    /// The reader has just turned the switch on and the pictures are not all there yet.
    @ObservationIgnored private var galleryIsFilling = false
    /// UI tests only: the bytes in the store, so that a test sees what the switch takes and frees.
    private(set) var storedBytes = 0

    /// Today in the device's calendar and time zone. Views that show today's picture read it, so they redraw at
    /// midnight and after a time zone change; the widget's timelines are reloaded then too (review app-review-9).
    private(set) var today: PieceDate = TodaysPicture.localDay(Date(), calendar: .current)

    // Connection: "No connection. What is kept still opens." at the top of every tab.
    private(set) var online = true
    private(set) var lowData = false
    /// The system's path and the site's own answer, kept apart (step 4, F3: one flag written by both lost the site's
    /// failure whenever the system repeated that the path was up). `online` follows `link.online`.
    @ObservationIgnored private var link = Connectivity()
    private func setLink(_ change: (inout Connectivity) -> Void) {
        change(&link)
        if online != link.online { online = link.online }
    }

    // Navigation
    var tab: AppTab = .home
    var readerPath: [ReaderTarget] = [] { didSet { readerMoved(from: oldValue) } }
    /// Continue reading counts the time an essay is on screen (PlaceBook), so it is told when a page closes, when
    /// another covers it, and when Back uncovers it. A page tells it by itself that it has opened (ReaderView).
    private func readerMoved(from old: [ReaderTarget]) {
        guard old.last != readerPath.last else { return }
        if let gone = old.last { places.closed(atLine: gone.fragment != nil, covered: readerPath.count > old.count) }
        if readerPath.count < old.count, let id = readerPath.last?.pieceID, let p = piece(id) { places.opened(p) }
        if !old.isEmpty { saveState() }
        // The reader took its Settings down with it. Closed first, SwiftUI has two dismissals to run, one inside the other.
        if readerPath.isEmpty, readerSettings { later(after: .reader) { self.readerSettings = false } }
    }
    /// The time the app is away is not reading time.
    func readingPaused() { places.paused() }
    func readingResumed() { places.resumed() }
    var presentedPicture: PictureTarget?
    var presentedExperiment: ExperimentTarget?
    /// An experiment or picture opened from a link inside the reader: presented over the reader, so Close returns to
    /// the essay (review R-02: one presenter at the root could not show a second screen over the first).
    var readerExperiment: ExperimentTarget?
    var readerPicture: PictureTarget?
    /// An address that arrived before the index was loaded (a cold start from a link, the widget or Spotlight):
    /// opened once the index is in (review R-03, S-01).
    @ObservationIgnored private var pendingURL: URL?
    var showSearch = false
    /// A screen opened from Search (the reader, an experiment, a picture) is presented by the search sheet, over it, as
    /// it is presented over a tab from Latest (step 6, F1). Before, the sheet went first and the screen came only once
    /// its dismissal had ended: about a second of empty paper (the curtain) between them. Set as such a screen opens
    /// with nothing else up (`hostNewCover`); it matters only while one is up.
    var coversOverSearch = false
    /// `-uiTestingOld F1S` (and F1) keeps the step 4 way: the sheet goes, then the screen comes over the tabs.
    static let searchHostsCovers = !TestSwitch.old("F1S") && !TestSwitch.old("F1")
    var readerIsOverSearch: Bool { coversOverSearch && !readerPath.isEmpty }
    var experimentIsOverSearch: Bool { coversOverSearch && presentedExperiment != nil }
    var pictureIsOverSearch: Bool { coversOverSearch && presentedPicture != nil }
    /// A screen is up over the search sheet.
    var coverIsOverSearch: Bool { readerIsOverSearch || experimentIsOverSearch || pictureIsOverSearch }
    /// A screen opens with none up: the search sheet presents it if Search is up.
    private func hostNewCover() {
        if !coverUp { coversOverSearch = showSearch && !showSettings && Self.searchHostsCovers }
    }
    /// The Gallery stands more than one screen down (GalleryView notes it as it scrolls, ReadingBar reads it as the Menu opens).
    @ObservationIgnored var galleryFarDown = false
    /// Paper over the tabs between a sheet going and a screen coming (R2-a-02).
    var curtain = false
    var showSettings = false
    /// Settings over a page of the reader, and the row it comes back to (ReaderStack).
    var readerSettings = false
    var readerSettingsRow: SettingsView.Page?
    /// Set by those Settings just before they open a page over the one under them.
    @ObservationIgnored var nextFromSettings: SettingsView.Page?
    // SearchView is recreated after Done. Keep submission intent with the in-memory
    // query, clearing it immediately on edit even if the same words are retyped.
    var searchSubmitted = false
    var searchQuery = "" {
        didSet { if searchQuery != oldValue { searchSubmitted = false } }
    }
    /// The row of the Menu's search that was opened, by which its results come back in Search where the reader left them.
    struct SearchPlace { var words: String, row: String, expanded: Set<String> }
    @ObservationIgnored var searchPlace: SearchPlace?
    /// One-shot target for an excerpt in the Gallery introduction. GalleryView consumes it after navigation.
    var gallerySearchLine: String?
    /// The Home card open when the reader left, so Back returns to it.
    var openHomeCard: String?
    /// The Home band at the top of the screen, kept across a turn of the phone, which swaps Home's layout (tester A04).
    /// Not observed: scrolling writes it, and nothing redraws because of it.
    @ObservationIgnored var homeTopCard: String? { didSet { LastPlace.save(homeTopCard, LastPlace.homeTop) } }
    /// A tap on the tab already shown: that tab goes back to its top (blind A09).
    var backToTop = BackToTop(tab: .home, count: 0) {
        didSet {
            #if DEBUG
            if TestSwitch.force("ASKONTHEWAY") { Task { try? await Task.sleep(for: .milliseconds(100)); await refresh(force: true) } }
            #endif
        }
    }

    /// UI tests only (launch argument `-uiTesting`): what the reader's web view did, shown in a
    /// hidden label the tests read, because CI has no other window into WebKit (sitting 2).
    static let uiTesting = TestSwitch.uiTesting
    /// The trace is on under -uiTesting, and under -uiTestingTrace alone (the app with its motions running).
    static let tracing = TestSwitch.uiTesting || TestSwitch.trace
    private(set) var readerTrace: [String] = []
    /// When the last reader or experiment was asked for: every trace line carries the milliseconds since then.
    @ObservationIgnored private var traceZero = Date.distantPast
    func trace(_ line: String) {
        guard Self.tracing else { return }
        let stamped = (traceZero == .distantPast ? "" : "[\(Int(Date().timeIntervalSince(traceZero) * 1000)) ms] ") + line
        readerTrace.append(stamped)
        TraceFile.write(line)   // the whole trace, with the clock, for a test's video (step 7)
        if let w = TestSwitch.watchFile, line.hasPrefix("served \(w) ") { watchedFile = line }
        if readerTrace.count > 60 { readerTrace.removeFirst(readerTrace.count - 60) }
        // The start watch's lines kept apart (step 7e): a page's file lines push them out of the 60 above.
        if ["load not started", "load started", "forced:", "cover lifted", "cover back", "killing", "gave up", "no blank page", "has not answered"].contains(where: { line.contains($0) }) {
            startTrace.append(stamped)
            if startTrace.count > 12 { startTrace.removeFirst(startTrace.count - 12) }
        }
        if ["screen kept", "address in by", "goes before the address"].contains(where: { line.contains($0) }) {
            returnTrace.append(stamped)
            if returnTrace.count > 12 { returnTrace.removeFirst(returnTrace.count - 12) }
        }
    }
    /// UI tests only (`-uiTestingWatchFile`): the last line saying how the watched file was served (follow the site).
    private(set) var watchedFile = ""
    /// UI tests only: the start watch's lines and the cover's lift, newest last (step 7e).
    private(set) var startTrace: [String] = []
    /// UI tests only: what came back at launch and the addresses from outside, newest last (fix/f18-address).
    private(set) var returnTrace: [String] = []
    /// A dry run of the visit counter (AppVisitCounter): every count a page asked to send, read back from its address
    /// and dropped, oldest first. Kept apart from the trace, which keeps only its last 60 lines.
    private(set) var countTrace: [String] = []
    /// How often the scheme handler served the app's copy of count.js (traced runs only).
    private(set) var counterScriptServed = 0
    func noteCount(_ line: String) {
        countTrace.append(line)
        trace(line)
    }
    func noteCounterScriptServed() { counterScriptServed += 1 }
    /// Traced runs only: WebKit compiled the rule list of each counter mode, or did not (SiteWebView.checkRuleLists).
    private(set) var ruleCheck: [String] = []
    func noteRuleCheck(_ line: String) { ruleCheck.append(line) }
    /// A reader or experiment was asked for (the tap): the trace's clock starts again.
    func traceOpen(_ what: String) {
        guard Self.tracing else { return }
        // Asked for once by the tap's route and again when the screen appears: the first one counts.
        if Date().timeIntervalSince(traceZero) < 1.5 { return }
        traceZero = Date()
        trace("open \(what)")
    }

    // Reading: the text step (ReadingSize), kept in the app's own defaults
    // (UserDefaults, reason CA92.1 in PrivacyInfo.xcprivacy).
    private(set) var textStep = ReadingSize.kept(UserDefaults.standard.double(forKey: "textStep"))

    /// One of Settings' four sizes, whatever the system's text size is.
    func chooseSize(_ size: Double, scale: Double) {
        textStep = ReadingSize.step(for: size, scale: scale)
        UserDefaults.standard.set(textStep, forKey: "textStep")
    }

    // Services
    @ObservationIgnored let store: FileStore?
    @ObservationIgnored let fetcher: Fetcher?
    @ObservationIgnored let sync: IndexSync
    @ObservationIgnored let client: any HTTPClient
    static let noNetwork = TestSwitch.offline || TestSwitch.siteDown
    @ObservationIgnored private let monitor = NWPathMonitor()
    @ObservationIgnored private var keeping: Task<Void, Never>?
    @ObservationIgnored let spotlight = SpotlightIndexer()
    /// Home's pictures, framing and title lines (Starter/home-art.json) until the index carries them.
    @ObservationIgnored let homeArt = AppPaths.homeArt
    /// Where each essay's page sets its title and picture (Starter/covers.json), for the reader's cover.
    /// The keep sets' sizes measured on the live site (Starter/keep-sizes.json, sitting 7), for Settings.
    @ObservationIgnored let measuredKeepSizes: [KeepSet: Int] = Bundle.main.url(forResource: "keep-sizes", withExtension: "json", subdirectory: "Starter")
        .flatMap { try? Data(contentsOf: $0) }.map(OfflinePolicy.measuredSizes) ?? [:]
    @ObservationIgnored let coverPlan: CoverPlan = Bundle.main.url(forResource: "covers", withExtension: "json", subdirectory: "Starter")
        .flatMap { try? Data(contentsOf: $0) }.flatMap { try? CoverPlan.decode($0) } ?? CoverPlan()

    var router: LinkRouter? { index.map { LinkRouter(index: $0) } }

    init() {
        // UI tests: `-uiTestingOffline` makes every request fail as with no connection, so what opens comes from
        // the store alone.
        #if AM_ISOLATED_REGRESSION
        var c: any HTTPClient = NoNetworkClient()
        if let port = IsolatedTransport.port(ProcessInfo.processInfo.arguments, offline: Self.noNetwork) {
            c = LocalSiteClient(port: port)
        }
        #else
        var c: any HTTPClient = Self.noNetwork ? NoNetworkClient() : URLSessionHTTPClient()
        #if DEBUG
        // UI tests only: the site is a test server on 127.0.0.1 (follow the site, FollowTheSiteTests).
        if let port = TestSwitch.siteAt, !Self.noNetwork { c = LocalSiteClient(port: port) }
        if TestSwitch.force("PICTURESLATE") || TestSwitch.force("PICTURESMISS") { c = RoughPicturesClient(inner: c) }
        #endif
        #endif
        if TestSwitch.picturesSlow { c = SlowPicturesClient(inner: c) }
        if let at = TestSwitch.cutAt { c = CutClient(inner: c, from: Date().addingTimeInterval(at), for: TestSwitch.cutFor) }
        // Every request tells the connection state what it found (step 6, F3 on the iPads: a cut that begins while the
        // app runs showed no offline line, because only the index and a page's own load were ever counted).
        let signals = SiteSignals()
        c = ReportingHTTPClient(inner: c, report: { signal in signals.send(signal) })
        let s = try? FileStore(root: AppPaths.store)
        client = c
        store = s
        fetcher = s.map { Fetcher(client: c, store: $0, ledger: Ledger.load(from: AppPaths.ledger), ledgerURL: AppPaths.ledger,
                                  bundle: AppPaths.bundledPages) }
        sync = IndexSync(client: c, folder: AppPaths.index)
        if let d = try? Data(contentsOf: AppPaths.places), let p = try? JSONDecoder().decode(PlaceBook.self, from: d) {
            places = p
        }
        if TestSwitch.offline { online = false; link.path(false) }
        signals.target = { [weak self] signal in self?.siteSaid(signal) }
        #if DEBUG
        KeyCatcher.KeyView.report = { [weak self] line in MainActor.assumeIsolated { self?.trace(line) } }
        #endif
        if Self.tracing { StallWatch.start() }
        if Self.tracing { ShareAnchor.report = { [weak self] line in MainActor.assumeIsolated { self?.trace(line) } } }
    }

    @ObservationIgnored private var keptReads = 0
    /// Reads what is wanted and what has arrived, from the ledger and the store.
    func readKept() {
        guard let store, let fetcher, let index else { return }
        let incomplete = incompleteSets
        keptReads += 1
        let turn = keptReads
        Task.detached(priority: .utility) {
            let ledger = await fetcher.currentLedger()
            let asked = ledger.keep.contains(.galleryPictures)
            let whole = asked && KeepPass.galleryComplete(index: index, ledger: ledger, stored: store.has, carries: { fetcher.carries($0, hash: nil) })
            let essays = ledger.keep.contains(.essaysAndExperiments) && !incomplete.contains(.essaysAndExperiments)
            await MainActor.run {
                guard turn == self.keptReads else { return }   // a later reading is on its way
                if self.galleryWanted == nil { self.galleryWanted = asked }     // after that the switch is ahead of the ledger
                self.galleryKept = whole; self.essaysKept = essays
                if whole { self.galleryIsFilling = false }
                if Self.tracing { self.storedBytes = store.size() }
            }
        }
    }

    // MARK: Start and refresh

    /// start() runs once per launch: the scene's `.task` runs again when iOS reconnects the scene (an iPad window
    /// closed and opened again), and a second run started the path monitor twice and indexed Spotlight again
    /// (review app-review-7). Try again on the first-visit screen has its own path, `retryFirstVisit()`.
    @ObservationIgnored private var started = false

    func start() async {
        guard !started else { return }
        started = true
        #if DEBUG
        TryKill.listen(self)
        #endif
        watchTheClock()
        store?.sweepTemporary()
        // Check the saved catalog before restoring artwork. A partial store still needs its
        // bundled pictures, but an updated catalog may have retired or replaced them.
        let initialIndex = await sync.loadStored(starter: AppPaths.starterIndex)
        if let fetcher, let initialIndex, !AppPaths.firstLaunch {
            let ledger = await fetcher.currentLedger()
            let fresh = await sync.fromStarter && ledger.files.isEmpty
            let art = homeArt
            let files = await Task.detached(priority: .userInitiated) {
                if fresh { return AppPaths.starterFiles() }
                return StarterRecovery.images(index: initialIndex, art: art, ledger: ledger) { keys in
                    AppPaths.starterFiles(only: keys)
                }
            }.value
            if !files.isEmpty { await fetcher.seed(files) }
        }
        Task.detached(priority: .utility) {
            let n = AppPaths.carriedBytes()
            await MainActor.run { self.carriedBytes = n }
        }
        monitor.pathUpdateHandler = { [weak self] path in
            let ok = path.status == .satisfied
            let constrained = path.isConstrained
            Task { @MainActor in
                guard let self else { return }
                if TestSwitch.offline { return }
                // A path that was up and is still up changes nothing (F3); one that comes back after being down gets a
                // new try of the site, a forced one if the site had failed.
                let siteHadFailed = self.link.siteFailed
                var cameBack = false
                self.setLink { cameBack = $0.path(ok) }
                // Each keep pass captured the previous network policy. Stop its remaining
                // prefetches on a constrained path and resume when the constraint lifts.
                if self.lowData != constrained {
                    self.lowData = constrained
                    if constrained { self.keeping?.cancel() }
                    await self.fetcher?.setLowDataMode(constrained)
                    self.planKeeping()
                }
                if cameBack { await self.refresh(force: siteHadFailed) }
            }
        }
        monitor.start(queue: DispatchQueue(label: "am.path"))

        // The site can have answered already: the scene asks it as soon as it is active, before this has read what is stored. On a first start,
        // which takes longer, that was so each time, and the old list went over the new one and stayed until the next start.
        if let initialIndex, index == nil { apply(initialIndex) }
        trace("launch: stored index in")
        // Home's pictures, so that they stand in its first frame: decoded there they passed the main thread's limit, and
        // most rows of the iPad's list were grey boxes for 0.2 s. Only what is on the device; nothing is fetched.
        let homePictures = fetcher.map { f in
            DecodedPictures.warm(homeArt.cards.flatMap(\.pics).map { ($0.url, listedHash($0.url)) }, f)
        } ?? []
        // WebKit's page process and the rule list, ready before the first page is asked for (sitting 14).
        SiteWebView.prewarm(model: self)
        loadSearch()
        for picture in homePictures { await picture.value }
        trace("launch: Home's pictures in, \(homePictures.count)")
        #if DEBUG
        if TestSwitch.force("SLOWSTART") { try? await Task.sleep(for: .seconds(8)) }
        #endif
        launch = LaunchState.resolve(hasIndex: index != nil, online: online, loading: true)
        openPending()
        #if DEBUG
        if TestSwitch.force("SLOWCOVERS") {
            for case let scene as UIWindowScene in UIApplication.shared.connectedScenes {
                for window in scene.windows { window.layer.speed = 0.2 }
            }
        }
        #endif
        if let late = TestSwitch.lateAddress {
            DispatchQueue.main.asyncAfter(deadline: .now() + 4) { [weak self] in self?.openFromOutside(late, via: "a test's late address") }
        }
        await refresh(force: true)
        launch = LaunchState.resolve(hasIndex: index != nil, online: online, loading: false)
        openPending()
        #if DEBUG
        if let later = TestSwitch.askAgainAt {
            try? await Task.sleep(for: .seconds(later))
            await refresh(force: true)
        }
        #endif
    }

    /// Try again on "The first visit needs a connection.": the index is asked for again, and nothing else of start().
    func retryFirstVisit() async {
        guard started else { await start(); return }
        guard !retrying else { return }
        // A sign that it tries (step 4, F20): the button gives way to a spinner in its place, for at least 0.8 s. Before,
        // the screen did not change at all, because `online` was already false after the first failure.
        retrying = true
        trace("first visit: trying")
        let began = Date()
        await refresh(force: true)
        let left = 0.8 - Date().timeIntervalSince(began)
        if left > 0 { try? await Task.sleep(for: .seconds(left)) }
        retrying = false
        trace(String(format: "first visit: tried for %.1f s", Date().timeIntervalSince(began)))
        launch = LaunchState.resolve(hasIndex: index != nil, online: online, loading: false)
        openPending()
    }
    /// Try again on the first-visit screen is under way (its spinner).
    private(set) var retrying = false

    /// Midnight, a time zone change, or the clock set: today's picture is another, in the app and in the widget, and
    /// the widget's next pictures to keep are others (review app-review-9). Also checked on every return to the app.
    private func watchTheClock() {
        let names: [Notification.Name] = [.NSCalendarDayChanged, .NSSystemTimeZoneDidChange,
                                          UIApplication.significantTimeChangeNotification]
        for name in names {
            NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { [weak self] n in
                let zone = n.name == .NSSystemTimeZoneDidChange
                MainActor.assumeIsolated { self?.clockChanged(zone: zone) }
            }
        }
    }

    /// `zone`: the time zone itself changed, so the widget's day boundaries move even if the date does not.
    func clockChanged(zone: Bool = true) {
        if zone { NSTimeZone.resetSystemTimeZone() }
        let now = TodaysPicture.localDay(Date(), calendar: .current)
        let newDay = now != today
        guard newDay || zone else { return }
        if newDay { today = now }
        WidgetCenter.shared.reloadAllTimelines()
        planKeeping()
    }

    /// An address that came in at launch opens once the tabs are on screen, not over the name screen they replace: a
    /// picture opened from the widget on a cold start was in the tree but the screen still showed the name (blind C
    /// retest R2-C-13).
    private func openPending() {
        guard launch == .ready, router != nil else { return }
        guard let u = pendingURL else { reopenLastScreen(); return }
        trace("launch: ready, the address waiting opens: \(u.absoluteString)")
        pendingURL = nil
        Opening.shared.skip()
        reopened = true   // an address that came in wins over the screen left open
        _ = screenReturn.ready(kept: nil)
        // The screen left open is not coming back, so it is forgotten: a quit later on a tab comes back to the tab, and
        // never to that old screen (fix/ci-417334c; `-uiTestingOld F18L` keeps it, as before).
        if !TestSwitch.old("F18L") { LastPlace.save(nil, LastPlace.openScreen) }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { [weak self] in self?.open(u) }
    }

    /// An address from outside the app: a link in Messages, Safari or Mail, the widget, Spotlight, a suggested essay.
    /// It wins over the screen left open at the last quit in whatever order iOS hands the two over (ScreenReturn): an
    /// address that comes in the pause before the kept screen returns stops it, and one that comes once it is back
    /// closes it first (fix/f18-address: on iOS 27.3 a cold start's address came in that pause, and the old essay
    /// opened over Home). Links inside the app use `open(_:)`. `-uiTestingOld F18R` keeps the way before this fix.
    func openFromOutside(_ url: URL, via: String) {
        trace("address in by \(via): \(url.absoluteString)")
        Opening.shared.skip()
        if TestSwitch.old("F18R") { open(url); return }
        #if DEBUG
        if TestSwitch.force("BUSY") { Self.holdMain(until: Date().addingTimeInterval(6)) }
        #endif
        let onScreen = openScreenKey
        switch screenReturn.address(onScreen: onScreen) {
        case .open:
            open(url)
        case .closeKeptThenOpen:
            trace("the screen brought back goes before the address: \(onScreen ?? "none")")
            let going: Presenter = !readerPath.isEmpty ? .reader : presentedExperiment != nil ? .experiment : .picture
            if readerExperiment != nil || readerPicture != nil || showSearch || showSettings {
                open(url)   // something else is over it: the address's own route decides, as before
                return
            }
            if TestSwitch.old("F7R") {
                closeCovers()
                later(after: going) { self.open(url) }
                return
            }
            // One essay follows another in the reader that is up: no cover goes down and comes back, so none can be lost.
            // Closed while still on its way up, the old essay went and the asked-for page never came: the tabs stood
            // there (main c1eb05f, run 50965419029, on slow simulators; 22 December).
            if going == .reader, readerPath.count == 1, let page = readerTarget(for: url) {
                if let id = page.pieceID, let p = piece(id) { markOpened(p) }
                traceOpen("reader \(page.pieceID ?? "page"), in the reader that is up")
                readerPath = [page]
                return
            }
            whenCoversRest { [weak self] in
                guard let self else { return }
                // The reader may have closed it in the meantime.
                guard self.openScreenKey == onScreen else { self.open(url); return }
                self.closeCovers()
                self.later(after: going) { self.open(url) }
            }
        }
    }

    #if DEBUG
    private static func holdMain(until end: Date) {
        guard Date() < end else { return }
        Thread.sleep(forTimeInterval: 0.45)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.03) { holdMain(until: end) }
    }
    #endif

    /// The page an address opens in the reader, or nil when it leads elsewhere (a tab, an experiment, a picture).
    private func readerTarget(for url: URL) -> ReaderTarget? {
        guard let router, launch == .ready else { return nil }
        switch router.route(url) {
        case .reader(let id, let fragment): return ReaderTarget(pieceID: id, url: nil, fragment: fragment)
        default: return nil
        }
    }

    /// Runs `f` when no screen is on its way up or down. SwiftUI drops a change asked for in the middle of one. After
    /// 5 s it runs in any case.
    private func whenCoversRest(tries: Int = 100, _ f: @escaping @MainActor () -> Void) {
        guard tries > 0, Self.coversMove else { f(); return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { [weak self] in self?.whenCoversRest(tries: tries - 1, f) }
    }

    private static var coversMove: Bool {
        for case let scene as UIWindowScene in UIApplication.shared.connectedScenes {
            for window in scene.windows {
                var c = window.rootViewController
                while let v = c {
                    if v.isBeingPresented || v.isBeingDismissed { return true }
                    c = v.presentedViewController
                }
            }
        }
        return false
    }

    /// What covered the tabs, kept across a quit as "reader:<id>", "picture:<id>" or "experiment:<id>" (RootView saves
    /// it). Step 4, F18: a quit in an essay came back to the list it was opened from, and a quit in the viewer to the
    /// gallery; now the essay (at its kept place) or the picture comes back over the tab it was opened from.
    var openScreenKey: String? {
        if let id = readerPath.last?.pieceID { return "reader:" + id }
        if let page = readerPath.last?.url { return "page:" + page.absoluteString }
        if let p = presentedPicture { return "picture:" + p.pictureID }
        if let x = presentedExperiment { return "experiment:" + x.pieceID }
        return nil
    }
    @ObservationIgnored private var reopened = false
    /// The kept screen against an address from outside, this launch (fix/f18-address).
    @ObservationIgnored private var screenReturn = ScreenReturn()
    /// The pause before the kept screen comes back. `-uiTestingReopenPause 6` widens it, so a UI test can hand the app
    /// an address inside it on demand (Debug only).
    private static let reopenPause = TestSwitch.reopenPause ?? 0.35

    private func reopenLastScreen() {
        guard !reopened else { return }
        reopened = true
        let kept = LastPlace.read(LastPlace.openScreen)
        // Read once: the screen saves its key again when it opens (RootView). A screen that cannot come back (its
        // piece gone, a sheet or an address first) leaves no key behind to come back on a later launch.
        if kept != nil, !TestSwitch.old("F18L") { LastPlace.save(nil, LastPlace.openScreen) }
        let eligible = kept.flatMap { keptRoute($0) == nil ? nil : $0 }
        let old = TestSwitch.old("F18R")
        guard let key = old ? eligible : screenReturn.ready(kept: eligible) else {
            trace(kept == nil ? "launch: ready, no address, no screen kept"
                  : "launch: ready; screen kept \(kept ?? "") does not come back (an address came first, or it is gone)")
            if tab == .home { Opening.shared.homeComes() } else { Opening.shared.skip() }
            return
        }
        trace(String(format: "launch: ready, no address; screen kept %@ comes back in %.2f s", key, Self.reopenPause))
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.reopenPause) { [weak self] in
            guard let self else { return }
            guard !self.coverUp, !self.showSearch, !self.showSettings, self.pendingURL == nil else {
                if !old { self.screenReturn.reopenSkipped() }
                self.trace("screen kept \(key): not reopened, something else is up")
                return
            }
            // A launch refresh may replace the stored index while the tabs settle.
            guard let route = self.keptRoute(key) else {
                if !old { self.screenReturn.reopenSkipped() }
                self.trace("screen kept \(key): unavailable in the current index")
                return
            }
            guard old || self.screenReturn.reopenNow(key, restoring: route) else {
                self.trace("screen kept \(key): not reopened, an address came in the pause")
                return
            }
            self.trace("screen kept \(key): reopened")
            self.go(route)
        }
    }

    /// The route of a kept screen ("reader:<id>" and the rest), or nil if it cannot come back.
    private func keptRoute(_ key: String) -> Route? {
        router?.keptScreen(key, lastPicture: LastPlace.read(LastPlace.galleryPicture))
    }

    /// A page or experiment failed to load although the system says the network is there (a dead Wi-Fi, a captive
    /// portal: tester C-08). The app then counts as offline, so the offline line shows, and asks the site every 5 s
    /// until it answers.
    /// The asking itself, with its growing pause, is AMCore's SiteWatch.
    @ObservationIgnored private let watch = SiteWatch()
    func noteNetworkFailure(_ error: Error? = nil) {
        guard !TestSwitch.offline else { return }
        // Only a failure of the connection counts: not a 404, not a load the reader cancelled (review R-04).
        if let error, !Self.isConnectionFailure(error) { return }
        // Offline at once, even while the watch already runs (a path that came back may have cleared the failure).
        setLink { $0.siteDidNotAnswer() }
        probedOffline = true
        watch.begin(.init(
            // Online only when the site's own icon comes back: a captive portal's login page answers 200 too.
            answers: { [client] in
                guard let r = try? await client.send(HTTPRequest(url: SiteURL.root.appendingPathComponent("favicon-brain.ico"))), r.status == 200 else { return false }
                let type = r.headers["content-type"] ?? ""
                return type.contains("icon") || type.hasPrefix("image/")
            },
            isThere: { self.setLink { $0.siteAnswered() }; self.probedOffline = false },
            askForTheList: { await self.refresh(force: $0) },
            owes: { let list = await self.sync.owed; return list || self.searchOwed },
            isGone: { self.link.siteFailed },
            pause: { try? await Task.sleep(for: .seconds($0)) }))
    }
    /// What a request found (ReportingHTTPClient): the first that got no answer puts the offline line up, the first
    /// the site answered takes it down (step 6, F3).
    private func siteSaid(_ signal: SiteSignal) {
        switch signal {
        case .noAnswer:
            if link.online { trace("a request got no answer: offline") }
            noteNetworkFailure(NetError.offline)
        case .answered:
            guard link.siteFailed else { return }
            trace("the site answered: online")
            setLink { $0.siteAnswered() }
            probedOffline = false
        }
    }

    /// Marked offline by the probe, not by the system's path: the probe starts again when the app comes back.
    @ObservationIgnored private var probedOffline = false

    static func isConnectionFailure(_ error: Error) -> Bool {
        if let n = error as? NetError {
            switch n { case .offline, .timeout: return true; default: return false }
        }
        if let u = error as? URLError {
            switch u.code {
            case .cancelled, .fileDoesNotExist, .badURL, .unsupportedURL, .resourceUnavailable: return false
            default: return true
            }
        }
        let ns = error as NSError
        if ns.domain == NSURLErrorDomain { return ns.code != NSURLErrorCancelled }
        if ns.domain == "WebKitErrorDomain" { return false }   // a navigation WebKit stopped (frame load interrupted)
        return true
    }

    func refresh(force: Bool) async {
        if TodaysPicture.localDay(Date(), calendar: .current) != today { clockChanged(zone: false) }
        guard !TestSwitch.offline else { return }
        if probedOffline && !watch.runs { noteNetworkFailure() }   // back in the app: ask the site again (review R-10)
        let outcome = await sync.refresh(force: force)
        var changed = false
        switch outcome {
        case .updated:
            changed = true
            searchOwed = true
            await ListHandle.rest()
            // Another refresh can have put the same list in while this one waited.
            if let i = await sync.current, i != index { apply(i) }
            await refreshSearchIndex()
            // The first visit's index came later (the probe found the site again): the tabs come (F20).
            if launch == .firstVisitNeedsConnection, index != nil { launch = .ready; openPending() }
        case .failed(let e):
            // The site did not answer although the system says the network is there (the site cut, a dead Wi-Fi): the
            // offline line says so (blind C-08, still in the C retest: with every page in the app nothing else fails
            // in front of the reader, so nothing ever said it). A 404 or a refused file is not a lost connection.
            if Self.isConnectionFailure(e) { noteNetworkFailure(e) }
        case .rejected, .skipped, .unchanged:
            // The connection can go between the list and the words for Search, and the list then says "unchanged" from there on.
            if searchOwed { await refreshSearchIndex() }
        }
        // With nothing new, a pass that is running finishes rather than starting again on every return to the app.
        planKeeping(restart: changed)
    }

    /// Pull to refresh on Home: at least 0.9 s of the system spinner, then nothing if nothing is new.
    func pullToRefresh() async {
        let start = Date()
        await refresh(force: true)
        let left = 0.9 - Date().timeIntervalSince(start)
        if left > 0 { try? await Task.sleep(for: .seconds(left)) }
    }

    /// The hashes the index lists, by address (pages, the files they load, and schema 1.1's top-level `files`), for the
    /// app's own screens that draw a picture from the site. Built again when the index changes.
    @ObservationIgnored private var listedHashes = IndexHashes()

    /// The hash the index lists for this address, or nil: with a hash, a file replaced on the site under the same name
    /// is fetched behind the copy on the device; with none, that copy answers (follow the site, 1b).
    func listedHash(_ url: URL) -> String? { listedHashes.expected(for: url, in: index) }

    private func apply(_ i: ContentIndex) {
        let old = index
        if old != nil { ListHandle.holdAll(Set(i.pieces.filter { $0.status.isShown }.map(\.id) + [GalleryView.grid])) }
        index = i
        let router = LinkRouter(index: i)
        places.reconcile(router: router)
        // Content and search are fetched separately. Drop removed pages before the next
        // request can suspend or fail, and restore pages when the catalog admits them again.
        if let search, search.pages.map(\.url) != searchSourceURLs.filter({ Self.searchable($0, router: router) }) {
            loadSearch()
        }
        #if !AM_ISOLATED_REGRESSION
        var report: (@Sendable (String) -> Void)?
        if Self.tracing {
            report = { line in
                Task { @MainActor [weak self] () -> Void in self?.trace(line) }
                return
            }
        }
        spotlight.update(old: old, new: i, report: report)
        #endif
        openPending()
        WidgetCenter.shared.reloadAllTimelines()
        // Offline no keep pass runs at launch: what is kept is read here, so the offline line knows.
        readKept()
    }

    // Search page IDs differ from piece IDs. Resolve addresses exactly as a tap would,
    // including old names and moves. The site's error page also routes to Home.
    private static func searchable(_ url: URL, router: LinkRouter) -> Bool {
        switch router.route(url) {
        case .home: return SiteURL.relativePath(url) != "404.html"
        case .reader, .experiment, .picture, .gallery, .sitePage: return true
        default: return false
        }
    }

    private func installSearch(_ source: SearchIndex) {
        guard let router else { return }
        searchSourceURLs = source.pages.map(\.url)
        var searchable = source
        searchable.pages.removeAll { !Self.searchable($0.url, router: router) }
        for i in searchable.pages.indices {
            let page = searchable.pages[i]
            if page.id == "stillpoint" {
                // Only the native introduction can receive a passage link. The website also
                // indexes a teaser, artist tooltip, credits and controls absent from the grid.
                searchable.pages[i].sentences.removeAll { !GalleryView.hasIntroductionPassage($0.text) }
                if let card = page.card, !GalleryView.hasIntroductionPassage(card) {
                    searchable.pages[i].card = nil
                }
            } else if page.kind == "pictures", page.id == "collection" {
                // The web collection's introductory and download controls have no native
                // destination. Keep the artwork headings and all lines under them.
                searchable.pages[i].sentences.removeAll { $0.heading < 0 }
            } else if page.kind == "experiment" {
                searchable.pages[i].omitQuizReveal()
                searchable.pages[i].preparePanelResults()
                // The live meter replaces its three zero estimates before a reader can
                // follow them. Later static paragraphs also share the mLost anchor.
                if page.id == "c09-stitched-movie" {
                    searchable.pages[i].sentences.removeAll { line in
                        page.anchors.indices.contains(line.anchor) && page.anchors[line.anchor] == "mLost"
                            && line.text.split(whereSeparator: { $0.isWhitespace }).contains { $0 == "0" || $0 == "0:00." }
                    }
                }
            }
        }
        search = SearchEngine(index: searchable)
    }

    private func loadSearch() {
        // A kept file that no longer reads falls back to the bundled one (review R-09).
        let kept = (try? Data(contentsOf: AppPaths.index.appendingPathComponent("search-index.json"))).flatMap { try? SearchIndex.decode($0) }
        guard let source = kept ?? AppPaths.starterSearch.flatMap({ try? SearchIndex.decode($0) }) else {
            searchSourceURLs = []
            search = nil
            return
        }
        installSearch(source)
    }

    /// The words for Search that belong to the newest list are still to come. Kept beside them, since the app can be quit in between, and the
    /// site then says of its list alone that nothing is new.
    private var searchOwed: Bool {
        get { FileManager.default.fileExists(atPath: Self.searchDebt.path) }
        set { if newValue { try? Data().write(to: Self.searchDebt) } else { try? FileManager.default.removeItem(at: Self.searchDebt) } }
    }
    private static let searchDebt = AppPaths.index.appendingPathComponent("search-owed")

    private func refreshSearchIndex() async {
        guard let index else { return }
        let r: HTTPResponse
        do {
            r = try await client.send(HTTPRequest(url: SiteURL.root.appendingPathComponent("search-index.json")))
        } catch {
            if Self.isConnectionFailure(error) { noteNetworkFailure(error) } else { searchOwed = false }
            return
        }
        guard self.index == index else { return }
        searchOwed = false
        guard r.status == 200, let s = try? SearchIndex.decode(r.body) else { return }
        await ListHandle.rest()                  // results can stand in a list too
        guard self.index == index else { return }
        try? r.body.write(to: AppPaths.index.appendingPathComponent("search-index.json"), options: .atomic)
        installSearch(s)
    }

    /// Fetches what the app keeps by itself, in the background, unless in Low Data Mode. With `restart` false (a return
    /// to the app with nothing new, an essay opened) a pass that is running is left to finish, not started again, and
    /// "Not enough space on this device." stays until a pass ends without filling the device (review extras: every
    /// return to the app restarted the pass and cleared that line).
    func planKeeping(restart: Bool = true) {
        guard let index, let fetcher, let store else { return }
        if !restart, keeping != nil { return }
        keeping?.cancel()
        keepGeneration += 1
        keepLater?.cancel()
        let generation = keepGeneration
        let online = self.online, lowData = self.lowData
        // Kept always: the search text, and Home's own pictures (Starter/home-art.json) until the index lists them.
        let baseExtra = [SiteURL.root.appendingPathComponent("search-index.json")] + homeArt.cards.flatMap { $0.pics.map(\.url) }
        let galleryFiles = index.pictures.map { SiteURL.key($0.file) }
        // The widget's next seven pictures, so it has them with no connection: the small copy, and the original only
        // while the site is missing the small copy (hunt live-site-4).
        let byID = Dictionary(index.pictures.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        let widgetPictures = TodaysPicture.timeline(index: index, count: 7).compactMap { byID[$0.pictureID] }
        let alwaysExtra = baseExtra + KeepPass.widgetFiles(widgetPictures, missing: MissingPictures.urls)
        // Which Keep row a file belongs to: a gallery picture (either size) or else the essays and experiments.
        let galleryKeys = Set(galleryFiles + index.pictures.map { SiteURL.key($0.smallFile) })
        let rowOf: @Sendable (Want) -> KeepSet? = { w in
            w.reason == .kept ? (galleryKeys.contains(SiteURL.key(w.url)) ? .galleryPictures : .essaysAndExperiments) : nil
        }
        keeping = Task.detached(priority: .utility) {
            // A page's pictures, style sheets and fonts are learnt when the page is stored, so a second pass
            // fetches what the first pass's pages load, and a third what their style sheets load.
            var tried = Set<String>()
            var plan: KeepPlan?
            var missed = Set<KeepSet>()
            // A site that is there and fails is not asked for all 99 pictures again and again: five failures in a row end
            // the pass, and it is run again later.
            var inARow = 0, originalsMissed = 0
            passes: for _ in 0..<3 {
                let ledger = await fetcher.currentLedger()
                let learnt = KeepPass.learnt(ledger)
                let p = OfflinePolicy.plan(index: index, ledger: ledger, stored: store.allHashes(),
                                           alwaysExtra: alwaysExtra, lowData: lowData, online: online)
                plan = p
                // What the app carries (Pages/) is never fetched (sitting 14).
                let todo = p.prefetch.filter { !fetcher.carries($0.url, hash: $0.hash) && tried.insert(SiteURL.key($0.url)).inserted }
                if todo.isEmpty { break }
                for w in todo {
                    if Task.isCancelled { await self.keepEnded(generation); return }
                    do {
                        // The Fetcher now serves a file it could not keep and says so in notKept (hunt app-review-4):
                        // a full device ends the pass here as before.
                        if TestSwitch.force("STOREFULL"), rowOf(w) == .galleryPictures { throw StoreError.full }
                        let got = try await fetcher.file(w.url, expected: w.hash)
                        if case .full? = got.notKept { throw StoreError.full }
                        inARow = 0
                    } catch StoreError.full {
                        // An unrelated download can hit a full disk while Remove is trying to
                        // free space. Finish the planned cleanup against the current choices.
                        guard !Task.isCancelled else { await self.keepEnded(generation); return }
                        await KeepPass.finish(p, index: index, alwaysExtra: alwaysExtra, fetcher: fetcher, store: store)
                        // The device is full: say so (review S-04). The gallery's switch goes back to off, which frees
                        // what had arrived.
                        await MainActor.run {
                            guard self.keepGeneration == generation else { return }
                            self.storeFull = true
                        }
                        await self.keepEnded(generation)
                        if todo.contains(where: { rowOf($0) == .galleryPictures }) { await self.galleryDoesNotFit(generation) }
                        return
                    } catch {
                        // A file only learnt from a page that the site does not have is not owed (hunt live-site-2).
                        if KeepPass.leavesIncomplete(error, want: w, learnt: learnt), let set = rowOf(w) { missed.insert(set) }
                        if rowOf(w) == .galleryPictures { originalsMissed += 1 }
                        // "Not here" is an answer: the site works.
                        if let n = error as? NetError, case .status(let s) = n, s == 404 || s == 410 { inARow = 0 } else { inARow += 1 }
                        if inARow == KeepPass.failuresThatEndAPass {
                            missed.formUnion(todo.compactMap(rowOf))
                            originalsMissed = index.pictures.count
                            break passes
                        }
                    }
                }
            }
            // A newer pass replaced this one: it owns the state and the drop (hunt SAN-1).
            if Task.isCancelled { await self.keepEnded(generation); return }
            let incomplete = missed, mostlyThere = online && !lowData && originalsMissed * 2 < index.pictures.count
            await MainActor.run {
                guard self.keepGeneration == generation else { return }
                self.incompleteSets = incomplete; self.storeFull = self.galleryDidNotFit
                // One picture that never comes does not leave the switch "just turned on" for good.
                if mostlyThere { self.galleryIsFilling = false }
            }
            if let plan, !Task.isCancelled {
                // Deleted only what is still unwanted now, checked inside the Fetcher: an essay opened or stored since
                // the plan stays (hunt SAN-1).
                await KeepPass.finish(plan, index: index, alwaysExtra: alwaysExtra, fetcher: fetcher, store: store)
            }
            await self.keepEnded(generation)
            if !incomplete.isEmpty { await self.keepAgainLater(generation) } else { await self.keepIsDone(generation) }
        }
    }

    @ObservationIgnored private var keepGeneration = 0

    /// The pass that asks again for what did not arrive, and how many passes in a row have left something out.
    @ObservationIgnored private var keepLater: Task<Void, Never>?
    @ObservationIgnored private var keepMisses = 0
    /// The same since the launch, for the tests.
    private(set) var keepBreaks = 0

    /// Settings' switch. On: the pictures come in the background, now or once there is a connection, and nothing is said
    /// about it. Off: they go. The choice is written down before anything is fetched, so a quit loses nothing.
    func keepGallery(_ on: Bool) {
        guard let fetcher, let was = galleryWanted, was != on else { return }
        galleryWanted = on
        galleryIsFilling = on
        if on { galleryDidNotFit = false; storeFull = false }
        keepMisses = 0
        guard !writingChoice else { return }
        writingChoice = true
        Task {
            // The last word counts when the switch is turned again meanwhile.
            var written: Bool?
            while let want = galleryWanted, want != written {
                await fetcher.updateLedger { l in if want { l.keep.insert(.galleryPictures) } else { l.keep.remove(.galleryPictures) } }
                written = want
            }
            writingChoice = false
            planKeeping()
        }
    }
    @ObservationIgnored private var writingChoice = false

    /// Only a switch that was just turned on goes back. When the device fills up later, for one new picture of the site's, the
    /// pictures that the reader has kept for weeks stay.
    private func galleryDoesNotFit(_ generation: Int) {
        guard generation == keepGeneration, galleryWanted == true, galleryIsFilling else { return }
        keepGallery(false)
        galleryDidNotFit = true
        Spoken.shared.say(Words.deviceFull)          // the switch moved by itself
    }

    /// To make room the reader has to leave the app. Back in it, the line that the device is full is gone. Where there is still
    /// no room, the next try says so again.
    func cameBackFromAway() {
        guard wasAway else { return }
        wasAway = false
        galleryDidNotFit = false; storeFull = false
    }
    @ObservationIgnored var wasAway = false

    private func keepIsDone(_ generation: Int) { if generation == keepGeneration { keepMisses = 0 } }

    /// Something did not arrive although there is a connection: asked again after a while, by itself. Without a connection
    /// the app starts a pass as soon as there is one (`refresh`).
    private func keepAgainLater(_ generation: Int) {
        guard generation == keepGeneration else { return }
        let pause = KeepPass.pause(afterMisses: keepMisses)
        keepMisses += 1
        keepBreaks += 1
        keepLater = Task { [weak self] in
            try? await Task.sleep(for: .seconds(pause))
            if !Task.isCancelled { self?.planKeeping(restart: false) }
        }
    }

    /// A pass ended (done, cancelled, or stopped by a full device). Unless a newer pass replaced it, the next return to the
    /// app may start a pass again.
    private func keepEnded(_ generation: Int) {
        guard generation == keepGeneration else { return }
        keeping = nil
        readKept()
    }

    /// Where Back from the reader returns when it closes: the search with its query, or Settings (testers C-20, A19).
    enum ReaderReturn { case none, search, settings }
    @ObservationIgnored var readerReturn = ReaderReturn.none

    /// The reading place as the reader reads, at most every 2 s, so a quit in the reader keeps it (tester C-22).
    @ObservationIgnored private var lastPlaceWrite = Date.distantPast
    func placesChanged() {
        guard Date().timeIntervalSince(lastPlaceWrite) > 2 else { return }
        lastPlaceWrite = Date()
        saveState()
    }

    func saveState() {
        UserDefaults.standard.set(textStep, forKey: "textStep")
        if let d = try? JSONEncoder().encode(places) { try? d.write(to: AppPaths.places, options: .atomic) }
    }

    // MARK: Going places

    func open(_ url: URL) { openResult(url, galleryLine: nil, fromSearch: false) }

    func openResult(_ url: URL, galleryLine: String?, fromSearch: Bool = true) {
        guard let router, launch == .ready else { trace("address waits for the tabs"); pendingURL = url; return }
        trace("address opens now")
        // Route.experiment carries the piece ID only. Keep the selected result on
        // its presentation, including during a deferred sheet dismissal.
        let fragment = fromSearch ? URLComponents(url: url, resolvingAgainstBaseURL: true)?.percentEncodedFragment : nil
        navigate(router.route(url), galleryLine: galleryLine, experimentFragment: fragment)
    }

    /// The screen under a page of the reader is another page, a list of results, Settings or a tab that is not Home.
    func behindIsNotHome(_ t: ReaderTarget) -> Bool {
        // The same article can stand twice in the stack: a page over another is the last one as it comes.
        if readerPath.count > 1, readerPath.first != t || readerPath.last == t { return true }
        return readerIsOverSearch || readerReturn != .none || tab != .home
    }

    /// The same for an experiment, which can stand over an article too.
    var behindExperimentIsNotHome: Bool { !readerPath.isEmpty || experimentIsOverSearch || readerReturn != .none || tab != .home }

    /// A result chosen in the Menu over a tab. One step back leads to the results again, which then stand in Search.
    func openFromTheMenu(_ url: URL, galleryLine: String?, passage: Bool, words: String, submitted: Bool) {
        searchQuery = words
        searchSubmitted = submitted
        if passage { openResult(url, galleryLine: galleryLine) } else { open(url) }
        if coverUp { readerReturn = .search }
    }

    /// "About Still Point" in the Menu over the Gallery: its introduction, open and at the top of the screen (GalleryView).
    func showStillPointStory() { gallerySearchLine = GalleryView.storyLine }

    /// An experiment or a picture over a tab has gone. Unless a page follows it, the results that it came from come back.
    func backToTheResults() {
        guard readerReturn == .search, !coverUp, afterDismissal.isEmpty else { return }
        readerReturn = .none
        showSearch = true
    }

    func go(_ route: Route) { navigate(route, galleryLine: nil) }

    /// The logo in every bar: Home as it is when the app is new, every card closed and the list at its top, in one step
    /// from any depth. Nothing under it comes back on the way (Search, Settings, the essay before).
    func goHome() {
        trace("the logo: home")
        saveState()
        readerReturn = .none
        ReaderDismissal.then = nil
        gallerySearchLine = nil
        openHomeCard = nil
        homeTopCard = nil
        backToTop = BackToTop(tab: .home, count: backToTop.count + 1, collapse: true)
        tab = .home
        if coverIsOverSearch {
            // The sheet takes what stands over it down with it, in one movement; `searchGone` then forgets those screens.
            showSearch = false
        } else if !readerPath.isEmpty && (readerExperiment != nil || readerPicture != nil) {
            // As above: the reader takes the experiment or picture over it. Asked to close both at once, SwiftUI has two
            // dismissals to run, one inside the other.
            later(after: .reader) { self.readerExperiment = nil; self.readerPicture = nil }
            readerPath = []
        } else {
            closeCovers()
        }
    }

    private func navigate(_ route: Route, galleryLine: String?, experimentFragment: String? = nil) {
        SharePanel.close(now: true)      // a link from outside: nothing opens over the panel
        gallerySearchLine = nil
        if readerSettings, !readerPath.isEmpty {
            switch route {
            case .reader, .sitePage, .withdrawn: readerSettings = false       // the page is there as they go
            case .experiment, .picture:
                readerSettings = false
                later(after: .readerSettings) { self.navigate(route, galleryLine: galleryLine, experimentFragment: experimentFragment) }
                return
            default: break
            }
        }
        // Back belongs to the reader stack. A picture or experiment presented over
        // that stack leaves it intact. A standalone cover has no reader to return from.
        switch route {
        case .reader, .sitePage, .withdrawn: break
        case .experiment, .picture:
            if readerPath.isEmpty { readerReturn = .none }
        default: readerReturn = .none
        }
        // A screen asked for while Search or Settings is up (an outside address, a result, About from Settings): the
        // sheet goes first, then the screen comes (S-02, review R-02).
        switch route {
        case .reader, .sitePage, .withdrawn, .experiment, .picture, .home, .latest, .gallery, .experiments:
            // A page asked for from Search (a result, or a link in a screen already over Search) opens over the sheet,
            // with no wait for it to go (step 6, F1). A tab goes as before: the sheet goes first.
            let overSearch: Bool
            switch route {
            case .reader, .sitePage, .withdrawn, .experiment, .picture: overSearch = showSearch && !showSettings && Self.searchHostsCovers
            default: overSearch = false
            }
            if (showSearch || showSettings) && !overSearch {
                // A tab asked for from a screen over Search: the screen goes first, then Search, then the tab.
                if coverIsOverSearch {
                    let going: Presenter = !readerPath.isEmpty ? .reader : presentedExperiment != nil ? .experiment : .picture
                    closeCovers()
                    later(after: going) { self.navigate(route, galleryLine: galleryLine, experimentFragment: experimentFragment) }
                    return
                }
                // Paper over the tabs while the sheet goes and the screen comes, so no unrelated screen shows between
                // them (tester A retest R2-a-02: Home for half a second before a search result's reader).
                switch route {
                case .reader, .sitePage, .withdrawn, .experiment, .picture: curtain = true
                default: break
                }
                let going: Presenter = showSearch ? .search : .settings
                showSearch = false; showSettings = false
                later(after: going) {
                    self.navigate(route, galleryLine: galleryLine, experimentFragment: experimentFragment)
                    Task { @MainActor in try? await Task.sleep(for: .milliseconds(700)); self.curtain = false }
                }
                return
            }
        default: break
        }
        switch route {
        case .home: closeCovers(); tab = .home
        case .latest: closeCovers(); tab = .latest
        case .gallery:
            closeCovers()
            tab = .gallery
            gallerySearchLine = galleryLine
        case .experiments: closeCovers(); tab = .experiments
        case .search(let q):
            searchSubmitted = false
            searchQuery = q ?? ""
            if coverUp {
                let going: Presenter = !readerPath.isEmpty ? .reader : presentedExperiment != nil ? .experiment : .picture
                closeCovers(); later(after: going) { self.showSearch = true }
            } else { showSearch = true }
        case .reader(let id, let fragment):
            traceOpen("reader \(id)")
            pushReader(ReaderTarget(pieceID: id, url: nil, fragment: fragment))
        case .sitePage(let url):
            // The text link stays with the page (About, Privacy: review R-11).
            var bare = URLComponents(url: url, resolvingAgainstBaseURL: false)
            let fragment = bare?.percentEncodedFragment
            bare?.fragment = nil
            pushReader(ReaderTarget(pieceID: nil, url: bare?.url ?? url, fragment: fragment))
        case .withdrawn(let title):
            pushReader(ReaderTarget(pieceID: nil, url: nil, fragment: nil, withdrawn: true, withdrawnTitle: title))
        case .experiment(let id):
            traceOpen("experiment \(id)")
            let x = ExperimentTarget(pieceID: id, searchFragment: experimentFragment)
            if !readerPath.isEmpty {
                // Over the reader, so Close returns to the essay (review R-02: "The Mirror Search" in essay 2a).
                if readerExperiment != nil || readerPicture != nil {
                    let going: Presenter = readerExperiment != nil ? .readerExperiment : .readerPicture
                    readerExperiment = nil; readerPicture = nil; later(after: going) { self.readerExperiment = x }
                }
                else { readerExperiment = x }
            } else if presentedExperiment != nil || presentedPicture != nil {
                let going: Presenter = presentedExperiment != nil ? .experiment : .picture
                presentedExperiment = nil; presentedPicture = nil
                later(after: going) { self.hostNewCover(); self.presentedExperiment = x }
            } else { hostNewCover(); presentedExperiment = x }
        case .picture(let id):
            let p = PictureTarget(pictureID: id)
            if !readerPath.isEmpty {
                if readerExperiment != nil { readerExperiment = nil; later(after: .readerExperiment) { self.readerPicture = p } } else { readerPicture = p }
            } else if presentedExperiment != nil {
                presentedExperiment = nil
                later(after: .experiment) { self.hostNewCover(); self.presentedPicture = p }
            } else { hostNewCover(); presentedPicture = p }
        case .samePage: break
        #if AM_ISOLATED_REGRESSION
        case .outside: break
        #else
        case .outside(let url): UIApplication.shared.open(url)
        #endif
        case .ignore: break
        }
    }

    /// The reader, its experiment or picture, and an experiment or picture shown on their own.
    private var coverUp: Bool { !readerPath.isEmpty || presentedExperiment != nil || presentedPicture != nil }

    private func closeCovers() {
        readerExperiment = nil; readerPicture = nil
        presentedExperiment = nil; presentedPicture = nil
        readerPath = []
    }

    /// The search sheet has gone (its onDismiss). A reader it still held, if the sheet went some other way than Back
    /// (a key), is forgotten, so the next reader is not pushed onto a stack nobody shows (step 6, F1).
    func searchGone() {
        if coverIsOverSearch { closeCovers() }
        coversOverSearch = false
        dismissed(.search)
    }

    /// What presents a screen. SwiftUI presents one screen at a time from a view (review R-02), and drops a
    /// presentation asked for while a dismissal is still animating.
    enum Presenter: Hashable { case reader, experiment, picture, readerExperiment, readerPicture, readerSettings, search, settings }
    private struct AfterDismissal { var id: Int; var presenter: Presenter; var run: @MainActor () -> Void }
    @ObservationIgnored private var afterDismissal: [AfterDismissal] = []
    @ObservationIgnored private var afterDismissalCount = 0

    /// Runs `f` once the screen shown by `presenter` has gone: when its dismissal has finished (`dismissed`, from the
    /// presenter's onDismiss), not after a fixed 450 ms, which a slow device could outlast (review app-review-6). If
    /// SwiftUI never reports the dismissal, `f` still runs after 1.5 s, once nothing moves.
    func later(after presenter: Presenter, _ f: @escaping @MainActor () -> Void) {
        afterDismissalCount += 1
        let id = afterDismissalCount
        afterDismissal.append(AfterDismissal(id: id, presenter: presenter, run: f))
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(1500))
            guard !TestSwitch.old("F7R") else { self.runAfterDismissal { $0.id == id }; return }
            // On a slow device the screen can still be moving: a screen asked for now would be dropped.
            self.whenCoversRest { self.runAfterDismissal { $0.id == id } }
        }
    }

    /// The screen shown by `presenter` has gone (its onDismiss): what waited for it comes now, one turn of the main
    /// loop later so the presenter has settled.
    func dismissed(_ presenter: Presenter) {
        if !afterDismissal.isEmpty { trace("what goes before the address: \(presenter) has gone") }
        DispatchQueue.main.async { [weak self] in self?.runAfterDismissal { $0.presenter == presenter } }
    }

    private func runAfterDismissal(_ which: (AfterDismissal) -> Bool) {
        let due = afterDismissal.filter(which)
        guard !due.isEmpty else { return }
        trace("what goes before the address: now what waited for it")
        afterDismissal.removeAll(where: which)
        for d in due { d.run() }
    }

    /// Opens a page in the reader from wherever the reader's link came. From an experiment or picture shown over the
    /// reader, the link to the essay under it ("From the essay …") just closes it; another page closes it, then opens.
    /// Set by a page's link just before `go`: the reader it opens starts at the top (R2-a-07).
    @ObservationIgnored var nextReaderAtTop = false

    private func pushReader(_ t: ReaderTarget) {
        var t = t
        if nextReaderAtTop { t.atTop = true; nextReaderAtTop = false }
        t.fromSettings = nextFromSettings
        nextFromSettings = nil
        // Opened as the reader starts, before its page is fetched, so a keep pass that plans meanwhile keeps the page
        // (hunt SAN-1: marked only once the page had loaded, a pass planned in between removed it).
        if let id = t.pieceID, let p = piece(id) { markOpened(p) }
        if readerExperiment != nil || readerPicture != nil {
            let under = readerPath.last?.pieceID
            let going: Presenter = readerExperiment != nil ? .readerExperiment : .readerPicture
            // Both return links in the fifth experiment name its subsection. Only the link
            // from the page over this essay should dismiss without pushing another copy.
            let returningFromLight = t.atTop && readerExperiment?.pieceID == "where-the-light-begins"
                && t.fragment == "s4-5"
            readerExperiment = nil; readerPicture = nil
            if t.pieceID != nil, t.pieceID == under,
               t.fragment == nil || t.fragment?.hasPrefix("experiments") == true || returningFromLight { return }
            later(after: going) { self.readerPath.append(t) }
        } else if presentedExperiment != nil || presentedPicture != nil {
            let going: Presenter = presentedExperiment != nil ? .experiment : .picture
            presentedExperiment = nil; presentedPicture = nil
            later(after: going) { self.hostNewCover(); self.readerPath.append(t) }
        } else {
            // A new reader is presented by the search sheet when Search is up (step 6, F1), else over the tabs.
            hostNewCover()
            readerPath.append(t)
        }
    }

    /// The reader opened a piece: it is kept as an opened essay (technical design, section 8). Called when the
    /// reader is asked for and again when its page has loaded; the time is brought up to date either way. A keep pass
    /// is started only if none is running: the pass's end checks the ledger again before it deletes (hunt SAN-1).
    func markOpened(_ piece: Piece) {
        guard let fetcher else { return }
        let id = piece.id, bytes = piece.bytes ?? 0
        Task {
            await fetcher.updateLedger { $0.opened[id] = Ledger.Opened(at: Date(), bytes: bytes) }
            planKeeping(restart: false)
        }
    }

    func piece(_ id: String) -> Piece? { index?.pieces.first { $0.id == id } }

    /// Whether a piece opens with no connection. Every page the app carries (Pages/) does, the index's copy or an
    /// older one, as the Fetcher serves it; so does the gallery, a screen of the app's own. Checking the store alone
    /// set back nearly every row of Latest offline on a fresh install (hunt app-review-1).
    func isKept(_ piece: Piece) async -> Bool {
        if let router, case .gallery = router.route(piece.url) { return true }
        if let fetcher, fetcher.carries(piece.url, hash: nil) { return true }
        guard let store else { return false }
        if let h = piece.hash, store.has(h) { return true }
        let ledger = await fetcher?.currentLedger()
        return ledger?.files[SiteURL.key(piece.url)].map { store.has($0) } ?? false
    }

    var homeStrip: PlaceBook.Strip? { router.flatMap { places.strip(router: $0) } }

    /// The text factor for a page: the Aa step times Dynamic Type's body scale, capped by the page's
    /// measured ceiling (technical design, section 6).
    func textFactor(for piece: Piece?, dynamicTypeScale: Double) -> Double {
        ReadingSize.factor(step: textStep, scale: dynamicTypeScale, ceiling: piece?.textCeiling ?? ReadingSize.largest)
    }
}

enum AppTab: String, Hashable, CaseIterable { case home, latest, gallery, experiments }

struct ReaderTarget: Hashable {
    var pieceID: String?
    var url: URL?
    var fragment: String?
    var withdrawn = false
    var withdrawnTitle: String?
    /// Opened from a link in another page: at its top, as the website opens it, not at a place kept from an earlier
    /// read (tester A retest R2-a-07).
    var atTop = false
    /// Opened in Settings over another page, by this row: Back leads to Settings again.
    var fromSettings: SettingsView.Page?
}

struct PictureTarget: Identifiable, Hashable { var pictureID: String; var id: String { pictureID } }
struct ExperimentTarget: Identifiable, Hashable {
    var pieceID: String
    var searchFragment: String? = nil
    var id: String { pieceID }
}

/// UI tests only (`-uiTestingPicturesSlow`): a picture answers after 20 s, everything else as usual (step 4, F21).
struct SlowPicturesClient: HTTPClient {
    let inner: any HTTPClient
    func send(_ request: HTTPRequest) async throws -> HTTPResponse {
        if ["webp", "jpg", "jpeg", "png", "avif"].contains(request.url.pathExtension.lowercased()) {
            try await Task.sleep(for: .seconds(20))
        }
        return try await inner.send(request)
    }
}

/// UI tests only: the full-size pictures of the Gallery come slowly or not at first (`-uiTestingForce PICTURESLATE,PICTURESMISS`).
final class RoughPicturesClient: HTTPClient, @unchecked Sendable {
    let inner: any HTTPClient
    private let lock = NSLock()
    private var asked: [String: Int] = [:]
    init(inner: any HTTPClient) { self.inner = inner }

    func send(_ request: HTTPRequest) async throws -> HTTPResponse {
        let name = request.url.lastPathComponent
        if request.url.path.contains("/_img/"), name.hasSuffix(".jpg"), !name.hasSuffix("w.jpg") {
            if TestSwitch.force("PICTURESLATE") { try await Task.sleep(for: .milliseconds(200)) }
            // Every fourth or so, by the length of its name: refused twice, which is one pass with its second try.
            let times = lock.withLock { asked[name, default: 0] += 1; return asked[name] ?? 0 }
            if TestSwitch.force("PICTURESMISS"), name.count % 4 == 0, times <= 2 { return HTTPResponse(status: 500) }
        }
        return try await inner.send(request)
    }
}

/// Hands a request's signal to the model on the main actor; the model is set once it exists.
final class SiteSignals: @unchecked Sendable {
    @MainActor var target: ((SiteSignal) -> Void)?
    func send(_ s: SiteSignal) { Task { @MainActor in self.target?(s) } }
}

/// UI tests only (`-uiTestingCutAt`, `-uiTestingCutFor`): every request fails as with no connection during the window.
struct CutClient: HTTPClient {
    let inner: any HTTPClient
    let from: Date
    let length: Double
    init(inner: any HTTPClient, from: Date, for length: Double) { self.inner = inner; self.from = from; self.length = length }
    func send(_ request: HTTPRequest) async throws -> HTTPResponse {
        let t = Date().timeIntervalSince(from)
        #if DEBUG
        await TryKill.count(request.url.lastPathComponent)
        if TestSwitch.force("FLAP"), Int(max(0, t)) % 8 < 4 { throw NetError.offline }
        #endif
        if t >= 0 && t < length { throw NetError.offline }
        return try await inner.send(request)
    }
}

/// Every request fails as if there were no connection (UI tests only).
struct NoNetworkClient: HTTPClient {
    func send(_ request: HTTPRequest) async throws -> HTTPResponse { throw NetError.offline }
}


/// A request from the tab bar: the tab `tab` goes back to its top. `count` makes every tap a new request.
struct BackToTop: Equatable {
    var tab: AppTab
    var count: Int
    /// Home alone: its open card closes too (the logo, AppModel.goHome).
    var collapse = false
    /// The id of the empty mark at the top of a tab's list.
    static let anchor = "back-to-top"
}

/// Where the reader left the app, kept across a quit (blind C-21): the tab, Home's top band and open card, the
/// gallery's top row, and the essay, picture or experiment that covered the tabs (step 4, F18; until then an open
/// picture was not reopened, and three testers out of three expected it back). The reader's own place is the reader's.
enum LastPlace {
    static let tab = "lastTab", homeTop = "lastHomeTop", homeOpen = "lastHomeOpen", galleryRow = "lastGalleryRow", galleryPicture = "lastGalleryPicture"
    static let latestOffset = "lastLatestOffset", experimentsOffset = "lastExperimentsOffset"
    /// The reader, viewer or experiment over the tabs (AppModel.openScreenKey, step 4 F18).
    static let openScreen = "lastOpenScreen"
    /// Under UI tests every launch starts on Home at its top, unless the test asks for the return.
    static var enabled: Bool { _ = forgotten; return !TestSwitch.uiTesting || TestSwitch.restore }
    /// `-uiTestingForgetPlace`: a test that asks for the return starts from nothing kept, whatever an earlier test of
    /// the suite left open (a live launch keeps its place too). Debug builds only.
    private static let forgotten: Void = {
        guard TestSwitch.forgetPlace else { return }
        for k in [LastPlace.tab, LastPlace.homeTop, LastPlace.homeOpen, LastPlace.galleryRow, LastPlace.galleryPicture,
                  LastPlace.latestOffset, LastPlace.experimentsOffset, LastPlace.openScreen] {
            UserDefaults.standard.removeObject(forKey: k)
        }
    }()
    static func save(_ value: String?, _ key: String) {
        guard enabled else { return }
        UserDefaults.standard.set(value, forKey: key)
    }
    static func read(_ key: String) -> String? { enabled ? UserDefaults.standard.string(forKey: key) : nil }
}
