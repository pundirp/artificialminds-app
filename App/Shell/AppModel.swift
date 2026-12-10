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

    /// UI tests only (launch argument `-uiTesting`): what the reader's web view did, shown in a
    /// hidden label the tests read, because CI has no other window into WebKit (sitting 2).
    static let uiTesting = ProcessInfo.processInfo.arguments.contains("-uiTesting")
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
    @ObservationIgnored let client: URLSessionHTTPClient
    @ObservationIgnored private let monitor = NWPathMonitor()
    @ObservationIgnored private var keeping: Task<Void, Never>?
    @ObservationIgnored let spotlight = SpotlightIndexer()
    /// Home's pictures, framing and title lines (Starter/home-art.json) until the index carries them.
    @ObservationIgnored let homeArt = AppPaths.homeArt

    var router: LinkRouter? { index.map { LinkRouter(index: $0) } }

    init() {
        let c = URLSessionHTTPClient()
        let s = try? FileStore(root: AppPaths.store)
        client = c
        store = s
        fetcher = s.map { Fetcher(client: c, store: $0, ledger: Ledger.load(from: AppPaths.ledger), ledgerURL: AppPaths.ledger) }
        sync = IndexSync(client: c, folder: AppPaths.index)
        if let d = try? Data(contentsOf: AppPaths.places), let p = try? JSONDecoder().decode(PlaceBook.self, from: d) {
            places = p
        }
        if ProcessInfo.processInfo.arguments.contains("-uiTestingOffline") { online = false }
    }

    // MARK: Start and refresh

    func start() async {
        store?.sweepTemporary()
        monitor.pathUpdateHandler = { [weak self] path in
            let ok = path.status == .satisfied
            let constrained = path.isConstrained
            Task { @MainActor in
                guard let self else { return }
                if ProcessInfo.processInfo.arguments.contains("-uiTestingOffline") { return }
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
        guard !ProcessInfo.processInfo.arguments.contains("-uiTestingOffline") else { return }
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
        spotlight.update(old: old, new: i)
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
        keeping = Task.detached(priority: .utility) {
            let ledger = await fetcher.currentLedger()
            let plan = OfflinePolicy.plan(index: index, ledger: ledger, stored: store.allHashes(),
                                          alwaysExtra: [SiteURL.root.appendingPathComponent("search-index.json")],
                                          lowData: lowData, online: online)
            for w in plan.prefetch {
                if Task.isCancelled { return }
                do { _ = try await fetcher.file(w.url, expected: w.hash) } catch StoreError.full { return } catch {}
            }
            for h in plan.drop { store.remove(h) }
            let forget = plan.forget
            await fetcher.updateLedger { l in for id in forget { l.opened.removeValue(forKey: id) } }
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
