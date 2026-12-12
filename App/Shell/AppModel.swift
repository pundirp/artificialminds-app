import SwiftUI
import Network
import WidgetKit
import AMCore

/// The app's one model: the index, the store, the places, the connection and where to go next.
/// Every screen reads from here; nothing below the SwiftUI layer decides content rules (those are
/// in AMCore, tested on every build).
@MainActor
@Observable
final class AppModel {
    // Content
    private(set) var index: ContentIndex?
    private(set) var search: SearchEngine?
    private(set) var launch: LaunchState = .loadingName
    var places = PlaceBook()

    /// Keeping for offline: files done and to do in this pass, nil when idle. And what the store holds, in bytes.
    var keepProgress: (done: Int, total: Int)?
    var keptBytes: Int = 0
    /// The sets the running pass is fetching for: only their rows say "Keeping" (review S-03; the app's own passes for
    /// the newest pieces or the widget belong to no row).
    var keepingSets: Set<KeepSet> = []
    /// Kept sets whose files did not all arrive in the last pass: their row offers Keep again (review S-05).
    var incompleteSets: Set<KeepSet> = []
    /// The last pass stopped because the device is full: Settings says "Not enough space on this device." (S-04).
    var storeFull = false

    // Connection: "No connection. What is kept still opens." at the top of every tab.
    private(set) var online = true
    private(set) var lowData = false

    // Navigation
    var tab: AppTab = .home
    var readerPath: [ReaderTarget] = []
    var presentedPicture: PictureTarget?
    var presentedExperiment: ExperimentTarget?
    var showSearch = false
    var showSettings = false
    var searchQuery = ""
    /// The Home card open when the reader left, so Back returns to it.
    var openHomeCard: String?
    /// The Home band at the top of the screen, kept across a turn of the phone, which swaps Home's layout (tester A04).
    /// Not observed: scrolling writes it, and nothing redraws because of it.
    @ObservationIgnored var homeTopCard: String? { didSet { LastPlace.save(homeTopCard, LastPlace.homeTop) } }
    /// A tap on the tab already shown: that tab goes back to its top (blind A09).
    var backToTop = BackToTop(tab: .home, count: 0)

    /// UI tests only (launch argument `-uiTesting`): what the reader's web view did, shown in a
    /// hidden label the tests read, because CI has no other window into WebKit (sitting 2).
    static let uiTesting = TestSwitch.uiTesting
    private(set) var readerTrace: [String] = []
    func trace(_ line: String) {
        guard Self.uiTesting else { return }
        readerTrace.append(line)
        if readerTrace.count > 40 { readerTrace.removeFirst(readerTrace.count - 40) }
    }

    // Reading: the Aa step, 1.0 to 2.0 in steps of 0.05, kept in the app's own defaults
    // (UserDefaults, reason CA92.1 in PrivacyInfo.xcprivacy).
    var textStep: Double = UserDefaults.standard.object(forKey: "textStep") as? Double ?? 1.0

    // Services
    @ObservationIgnored let store: FileStore?
    @ObservationIgnored let fetcher: Fetcher?
    @ObservationIgnored let sync: IndexSync
    @ObservationIgnored let client: any HTTPClient
    static let noNetwork = TestSwitch.offline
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
        let c: any HTTPClient = Self.noNetwork ? NoNetworkClient() : URLSessionHTTPClient()
        let s = try? FileStore(root: AppPaths.store)
        client = c
        store = s
        fetcher = s.map { Fetcher(client: c, store: $0, ledger: Ledger.load(from: AppPaths.ledger), ledgerURL: AppPaths.ledger) }
        sync = IndexSync(client: c, folder: AppPaths.index)
        if let d = try? Data(contentsOf: AppPaths.places), let p = try? JSONDecoder().decode(PlaceBook.self, from: d) {
            places = p
        }
        if TestSwitch.offline { online = false }
    }

    /// "On this device now" read again while a Keep runs, so it grows with the row's "Keeping" (blind A20).
    func refreshKeptBytes() {
        guard let store else { return }
        Task.detached(priority: .utility) {
            let n = store.size()
            await MainActor.run { self.keptBytes = n }
        }
    }

    // MARK: Start and refresh

    func start() async {
        store?.sweepTemporary()
        // A first launch: the bundled pictures and the newest essay go into the store, so Home, the gallery and
        // one essay show with no connection (App Review audit, item 6). Later launches find them kept and skip.
        if let fetcher, (await fetcher.currentLedger()).files.isEmpty {
            let files = await Task.detached(priority: .userInitiated) { AppPaths.starterFiles }.value
            await fetcher.seed(files)
        }
        keptBytes = store?.size() ?? 0
        monitor.pathUpdateHandler = { [weak self] path in
            let ok = path.status == .satisfied
            let constrained = path.isConstrained
            Task { @MainActor in
                guard let self else { return }
                if TestSwitch.offline { return }
                let cameBack = ok && !self.online
                self.online = ok
                self.lowData = constrained
                if cameBack { await self.refresh(force: false) }
            }
        }
        monitor.start(queue: DispatchQueue(label: "am.path"))

        if let i = await sync.loadStored(starter: AppPaths.starterIndex) { apply(i) }
        loadSearch()
        launch = LaunchState.resolve(hasIndex: index != nil, online: online, loading: true)
        await refresh(force: true)
        launch = LaunchState.resolve(hasIndex: index != nil, online: online, loading: false)
    }

    func refresh(force: Bool) async {
        guard !TestSwitch.offline else { return }
        let outcome = await sync.refresh(force: force)
        switch outcome {
        case .updated:
            if let i = await sync.current { apply(i) }
            await refreshSearchIndex()
        case .rejected, .failed, .skipped, .unchanged:
            break
        }
        planKeeping()
    }

    /// Pull to refresh on Home: at least 0.9 s of the system spinner, then nothing if nothing is new.
    func pullToRefresh() async {
        let start = Date()
        await refresh(force: true)
        let left = 0.9 - Date().timeIntervalSince(start)
        if left > 0 { try? await Task.sleep(for: .seconds(left)) }
    }

    private func apply(_ i: ContentIndex) {
        let old = index
        index = i
        places.reconcile(router: LinkRouter(index: i))
        var report: (@Sendable (String) -> Void)?
        if Self.uiTesting {
            report = { line in
                Task { @MainActor [weak self] () -> Void in self?.trace(line) }
                return
            }
        }
        spotlight.update(old: old, new: i, report: report)
        WidgetCenter.shared.reloadAllTimelines()
    }

    private func loadSearch() {
        let kept = try? Data(contentsOf: AppPaths.index.appendingPathComponent("search-index.json"))
        if let d = kept ?? AppPaths.starterSearch, let s = try? SearchIndex.decode(d) { search = SearchEngine(index: s) }
    }

    private func refreshSearchIndex() async {
        guard let r = try? await client.send(HTTPRequest(url: SiteURL.root.appendingPathComponent("search-index.json"))),
              r.status == 200, let s = try? SearchIndex.decode(r.body) else { return }
        try? r.body.write(to: AppPaths.index.appendingPathComponent("search-index.json"), options: .atomic)
        search = SearchEngine(index: s)
    }

    /// Fetches what the app keeps by itself, in the background, unless in Low Data Mode.
    func planKeeping() {
        guard let index, let fetcher, let store else { return }
        keeping?.cancel()
        let online = self.online, lowData = self.lowData
        // Kept always: the search text, and Home's own pictures (Starter/home-art.json) until the index lists them.
        let baseExtra = [SiteURL.root.appendingPathComponent("search-index.json")] + homeArt.cards.flatMap { $0.pics.map(\.url) }
        let galleryFiles = index.pictures.map { SiteURL.key($0.file) }
        // The widget's next seven pictures, so it has them with no connection: the small copy and, while the
        // website's small sizes are missing, the original that stands in for it.
        let byID = Dictionary(index.pictures.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        let widgetPictures = TodaysPicture.timeline(index: index, count: 7).compactMap { byID[$0.pictureID] }
        let alwaysExtra = baseExtra + widgetPictures.flatMap { [$0.smallFile, $0.file] }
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
            await MainActor.run { self.storeFull = false }
            for _ in 0..<3 {
                let ledger = await fetcher.currentLedger()
                let p = OfflinePolicy.plan(index: index, ledger: ledger, stored: store.allHashes(),
                                           alwaysExtra: alwaysExtra, lowData: lowData, online: online)
                plan = p
                let todo = p.prefetch.filter { tried.insert(SiteURL.key($0.url)).inserted }
                if todo.isEmpty { break }
                let sets = Set(todo.compactMap(rowOf))
                await MainActor.run { self.keepProgress = (0, todo.count); self.keepingSets = sets }
                for (i, w) in todo.enumerated() {
                    if Task.isCancelled { return }
                    do {
                        _ = try await fetcher.file(w.url, expected: w.hash)
                    } catch StoreError.full {
                        // The device is full: say so, and leave no row "Keeping" for ever (review S-04).
                        await MainActor.run {
                            self.storeFull = true; self.keepProgress = nil; self.keepingSets = []
                            self.keptBytes = store.size()
                        }
                        return
                    } catch {
                        if let set = rowOf(w) { missed.insert(set) }
                    }
                    if i % 5 == 4 { await MainActor.run { self.keepProgress = (i + 1, todo.count) } }
                }
            }
            let incomplete = missed
            await MainActor.run {
                self.keepProgress = nil; self.keepingSets = []; self.incompleteSets = incomplete
                self.keptBytes = store.size()
            }
            guard let plan else { return }
            // The original gallery files that stand in for missing small sizes stay (sitting 3, MissingPictures).
            let ledger = await fetcher.currentLedger()
            let standIns = Set(galleryFiles.compactMap { ledger.files[$0] })
            for h in plan.drop where !standIns.contains(h) { store.remove(h) }
            let forget = plan.forget
            await fetcher.updateLedger { l in for id in forget { l.opened.removeValue(forKey: id) } }
            await MainActor.run { self.keptBytes = store.size() }
        }
    }

    func saveState() {
        UserDefaults.standard.set(textStep, forKey: "textStep")
        if let d = try? JSONEncoder().encode(places) { try? d.write(to: AppPaths.places, options: .atomic) }
    }

    // MARK: Going places

    func open(_ url: URL) {
        guard let router else { return }
        go(router.route(url))
    }

    func go(_ route: Route) {
        switch route {
        case .home: tab = .home; readerPath = []
        case .latest: tab = .latest
        case .gallery: tab = .gallery; readerPath = []
        case .experiments: tab = .experiments
        case .search(let q): searchQuery = q ?? ""; showSearch = true
        case .reader(let id, let fragment): readerPath.append(ReaderTarget(pieceID: id, url: nil, fragment: fragment))
        case .sitePage(let url): readerPath.append(ReaderTarget(pieceID: nil, url: url, fragment: nil))
        case .experiment(let id): presentedExperiment = ExperimentTarget(pieceID: id)
        case .picture(let id): presentedPicture = PictureTarget(pictureID: id)
        case .withdrawn(let title): readerPath.append(ReaderTarget(pieceID: nil, url: nil, fragment: nil, withdrawn: true, withdrawnTitle: title))
        case .samePage: break
        case .outside(let url): UIApplication.shared.open(url)
        case .ignore: break
        }
    }

    /// The reader opened a piece: it is kept as an opened essay (technical design, section 8).
    func markOpened(_ piece: Piece) {
        guard let fetcher else { return }
        let id = piece.id, bytes = piece.bytes ?? 0
        Task {
            await fetcher.updateLedger { $0.opened[id] = Ledger.Opened(at: Date(), bytes: bytes) }
            planKeeping()
        }
    }

    func piece(_ id: String) -> Piece? { index?.pieces.first { $0.id == id } }

    func isKept(_ piece: Piece) async -> Bool {
        guard let h = piece.hash, let store else { return false }
        if store.has(h) { return true }
        let ledger = await fetcher?.currentLedger()
        return ledger?.files[SiteURL.key(piece.url)].map { store.has($0) } ?? false
    }

    var continueReading: (piece: Piece, place: ReadingPlace)? { router.flatMap { places.continueReading(router: $0) } }

    /// The text factor for a page: the Aa step times Dynamic Type's body scale, capped by the page's
    /// measured ceiling (technical design, section 6).
    func textFactor(for piece: Piece?, dynamicTypeScale: Double) -> Double {
        min(textStep * dynamicTypeScale, piece?.textCeiling ?? 1.35)
    }
}

enum AppTab: String, Hashable, CaseIterable { case home, latest, gallery, experiments }

struct ReaderTarget: Hashable {
    var pieceID: String?
    var url: URL?
    var fragment: String?
    var withdrawn = false
    var withdrawnTitle: String?
}

struct PictureTarget: Identifiable, Hashable { var pictureID: String; var id: String { pictureID } }
struct ExperimentTarget: Identifiable, Hashable { var pieceID: String; var id: String { pieceID } }

/// Every request fails as if there were no connection (UI tests only).
struct NoNetworkClient: HTTPClient {
    func send(_ request: HTTPRequest) async throws -> HTTPResponse { throw NetError.offline }
}


/// A request from the tab bar: the tab `tab` goes back to its top. `count` makes every tap a new request.
struct BackToTop: Equatable {
    var tab: AppTab
    var count: Int
    /// The id of the empty mark at the top of a tab's list.
    static let anchor = "back-to-top"
}

/// Where the reader left the app, kept across a quit (blind C-21): the tab, Home's top band and open card, the
/// gallery's top row. The reader's own place is the reader's. An open picture is not reopened: the viewer covers the
/// whole screen, and coming back to the gallery at that picture's row is the calmer return.
enum LastPlace {
    static let tab = "lastTab", homeTop = "lastHomeTop", homeOpen = "lastHomeOpen", galleryRow = "lastGalleryRow", galleryPicture = "lastGalleryPicture"
    /// Under UI tests every launch starts on Home at its top, unless the test asks for the return.
    static var enabled: Bool { !TestSwitch.uiTesting || TestSwitch.restore }
    static func save(_ value: String?, _ key: String) {
        guard enabled else { return }
        UserDefaults.standard.set(value, forKey: key)
    }
    static func read(_ key: String) -> String? { enabled ? UserDefaults.standard.string(forKey: key) : nil }
}
