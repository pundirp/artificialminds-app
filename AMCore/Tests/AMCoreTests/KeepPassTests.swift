import Foundation
import XCTest
@testable import AMCore

/// The keep pass's end and its counting (App/Shell/AppModel.swift `planKeeping`; hunts SAN-1, live-site-2, live-site-4).
final class KeepPassTests: XCTestCase {
    static let essay = "5"   // a live essay that is not one of the three newest
    static let body = Data("<html><body><p>essay five</p></body></html>".utf8)

    /// The fixture index with essay 5's hash set to the page the fake network serves.
    static func index() throws -> ContentIndex {
        let h = SHA256Hex.hash(body)
        return try IndexDecoder.decode(Fixture.appJSON { top in Fixture.piece(&top, essay) { $0["hash"] = h } })
    }

    /// SAN-1, call for call: the reader stores essay 5; a keep pass plans (the page is stored but not opened, so the
    /// plan drops it); the reader marks it opened; the pass ends. The page must still be on the device. Before the fix
    /// the pass removed `plan.drop` as planned and the opened essay was lost.
    func testAPageOpenedAfterThePlanIsNotDropped() async throws {
        let index = try Self.index()
        let piece = index.pieces.first { $0.id == Self.essay }!
        let net = FakeNetwork()
        await net.on(piece.url.absoluteString, .success(HTTPResponse(status: 200, body: Self.body)))
        let store = try FileStore(root: tempDir())
        let f = Fetcher(client: net, store: store)
        let orphan = try store.put(Data("left over from an older index".utf8))

        _ = try await f.file(piece.url, expected: piece.hash)                          // the reader's fetch
        let plan = OfflinePolicy.plan(index: index, ledger: await f.currentLedger(), stored: store.allHashes())
        XCTAssertTrue(plan.drop.contains(piece.hash!), "the plan made before the page was marked opened drops it")
        XCTAssertTrue(plan.drop.contains(orphan))
        await f.updateLedger { $0.opened[piece.id] = Ledger.Opened(at: Date(), bytes: piece.bytes ?? 0) }   // markOpened
        await KeepPass.finish(plan, index: index, alwaysExtra: [], fetcher: f, store: store)

        XCTAssertTrue(store.has(piece.hash!), "an essay opened after the plan stays on the device")
        XCTAssertFalse(store.has(orphan), "what nothing wants still goes")
        let ledger = await f.currentLedger()
        XCTAssertNotNil(ledger.opened[piece.id])
    }

    /// A file stored after the plan was made (a page the reader fetched while the pass ran) is not in the plan's
    /// store list, so the plan never names it; and an opened essay a plan forgot but that was opened again since is
    /// not forgotten.
    func testFinishKeepsWhatChangedSinceThePlan() async throws {
        let index = try Self.index()
        let store = try FileStore(root: tempDir())
        let f = Fetcher(client: FakeNetwork(), store: store)
        let t = Date(timeIntervalSince1970: 1_000)
        await f.updateLedger { l in
            l.opened["4"] = .init(at: t, bytes: 40_000_000)
            l.opened["5"] = .init(at: t.addingTimeInterval(10), bytes: 40_000_000)
        }
        let plan = OfflinePolicy.plan(index: index, ledger: await f.currentLedger(), stored: store.allHashes())
        XCTAssertEqual(plan.forget, ["4"], "the older opened essay goes over the 50 MB cap")
        await f.updateLedger { $0.opened["4"] = .init(at: Date(), bytes: 40_000_000) }   // opened again meanwhile
        let late = try store.put(Data("stored while the pass ran".utf8))
        await KeepPass.finish(plan, index: index, alwaysExtra: [], fetcher: f, store: store)
        let ledger = await f.currentLedger()
        XCTAssertNotNil(ledger.opened["4"], "opened again since the plan: not forgotten")
        XCTAssertTrue(store.has(late))
    }

    /// live-site-2: a 404 on a file only learnt from a page (no hash in the index) does not make a set incomplete.
    func testA404OnALearntFileDoesNotMakeTheSetIncomplete() {
        let learntURL = URL(string: "https://artificial-minds.org/A-Salon-of-Witnesses/a.png")!
        var l = Ledger()
        l.assets[SiteURL.key(URL(string: "https://artificial-minds.org/A-Salon-of-Witnesses/how-attention-works-in-a-transformer.html")!)] = [learntURL]
        let learnt = KeepPass.learnt(l)
        let learntWant = Want(url: learntURL, hash: nil, bytes: nil, reason: .kept)
        XCTAssertFalse(KeepPass.leavesIncomplete(NetError.status(404), want: learntWant, learnt: learnt))
        XCTAssertFalse(KeepPass.leavesIncomplete(NetError.status(410), want: learntWant, learnt: learnt))
        XCTAssertTrue(KeepPass.leavesIncomplete(NetError.offline, want: learntWant, learnt: learnt), "a lost connection: Keep again")
        XCTAssertTrue(KeepPass.leavesIncomplete(NetError.status(500), want: learntWant, learnt: learnt))
        let listed = Want(url: learntURL, hash: String(repeating: "a", count: 64), bytes: nil, reason: .kept)
        XCTAssertTrue(KeepPass.leavesIncomplete(NetError.status(404), want: listed, learnt: learnt), "a file the index lists is owed")
        let notLearnt = Want(url: URL(string: "https://artificial-minds.org/stillpoint/_img/x.jpg")!, hash: nil, bytes: nil, reason: .kept)
        XCTAssertTrue(KeepPass.leavesIncomplete(NetError.status(404), want: notLearnt, learnt: learnt))
    }

    func testGalleryKeepNeedsLocalOriginalsEvenWhenPrefetchIsSuppressed() throws {
        let index = Fixture.index
        var ledger = Ledger()
        ledger.keep.insert(.galleryPictures)
        let originals = index.pictures.filter { TodaysPicture.isShown($0, in: index) }.map(\.file)
        let shared = try XCTUnwrap(originals.first)
        for url in originals { ledger.files[SiteURL.key(url)] = SiteURL.key(url) }
        let restored = try JSONDecoder().decode(Ledger.self, from: JSONEncoder().encode(ledger))
        var stored = Set(restored.files.values)
        stored.remove(SiteURL.key(shared))
        for online in [false, true] {
            let plan = OfflinePolicy.plan(index: index, ledger: restored, stored: stored,
                                          alwaysExtra: [shared], lowData: online, online: online)
            XCTAssertTrue(plan.prefetch.isEmpty)
            XCTAssertTrue(plan.retain.contains { $0.url == shared && $0.reason == .always })
            XCTAssertFalse(KeepPass.galleryComplete(index: index, ledger: restored, stored: stored.contains, carries: { _ in false }))
        }
        XCTAssertTrue(KeepPass.galleryComplete(index: index, ledger: restored, stored: stored.contains, carries: { $0 == shared }))
        stored.insert(SiteURL.key(shared))
        XCTAssertTrue(KeepPass.galleryComplete(index: index, ledger: restored, stored: stored.contains, carries: { _ in false }))
        ledger.files.removeValue(forKey: SiteURL.key(shared))
        XCTAssertFalse(KeepPass.galleryComplete(index: index, ledger: ledger, stored: stored.contains, carries: { _ in false }))
    }

    /// What did not arrive is asked for again, sooner at first, and never more than a quarter of an hour later.
    func testAPassThatLeftSomethingOutIsRunAgain() {
        XCTAssertEqual((0..<8).map(KeepPass.pause), [15, 30, 60, 120, 240, 480, 900, 900])
        XCTAssertEqual(KeepPass.pause(afterMisses: 10_000), 900)
        XCTAssertEqual(KeepPass.pause(afterMisses: -1), 15)
    }

    /// The gallery kept, half of it on the device, as after a quit in the middle: the plan asks for the other half alone. Not
    /// kept any more, the plan lets the originals go and asks for none.
    func testAKeepThatWasBrokenOffAsksForTheRestAlone() throws {
        let index = Fixture.index, shown = index.pictures.filter { TodaysPicture.isShown($0, in: index) && $0.file != $0.smallFile }
        XCTAssertGreaterThan(shown.count, 1, "the fixture has pictures with a small copy")
        var ledger = Ledger(), stored = Set<String>()
        ledger.keep = [.galleryPictures]
        let here = SHA256Hex.hash(Data("one".utf8))
        ledger.files[SiteURL.key(shown[0].file)] = here
        stored.insert(here)
        func originals(_ p: KeepPlan) -> [String] { p.prefetch.map { SiteURL.key($0.url) }.filter { k in shown.contains { SiteURL.key($0.file) == k } } }
        let on = OfflinePolicy.plan(index: index, ledger: ledger, stored: stored)
        XCTAssertEqual(Set(originals(on)), Set(shown.dropFirst().map { SiteURL.key($0.file) }))
        XCTAssertFalse(on.drop.contains(here))
        ledger.keep = []
        let off = OfflinePolicy.plan(index: index, ledger: ledger, stored: stored)
        XCTAssertEqual(originals(off), [])
        XCTAssertTrue(off.drop.contains(here))
    }

    /// live-site-4: the widget keeps the small copy alone; the original only while the small copy is missing.
    func testTheWidgetKeepsOnlyTheSmallCopy() {
        let pics = Array(Fixture.index.pictures.prefix(7))
        let files = KeepPass.widgetFiles(pics, missing: [])
        XCTAssertEqual(files, pics.map(\.smallFile))
        XCTAssertFalse(files.contains(pics[0].file))
        let withMissing = KeepPass.widgetFiles(pics, missing: [pics[0].smallFile])
        XCTAssertEqual(withMissing.count, 8)
        XCTAssertTrue(withMissing.contains(pics[0].file))
        var bare = pics[1]
        bare.sizes = [:]
        XCTAssertEqual(KeepPass.widgetFiles([bare], missing: [bare.file]), [bare.file], "no small size: the file is its own")
    }
}
