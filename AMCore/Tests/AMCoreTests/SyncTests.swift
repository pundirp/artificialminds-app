import XCTest
@testable import AMCore

final class SyncTests: XCTestCase {
    let address = IndexSync.address.absoluteString

    func testFirstLaunchUsesTheStarterThenRefreshes() async {
        let net = FakeNetwork()
        let folder = tempDir()
        let sync = IndexSync(client: net, folder: folder)
        let starter = await sync.loadStored(starter: Fixture.appJSON)
        XCTAssertNotNil(starter)
        let fromStarter = await sync.fromStarter
        XCTAssertTrue(fromStarter)

        // The website has published a new essay.
        let newer = Fixture.appJSON { top in
            var pieces = top["pieces"] as! [[String: Any]]
            var p = pieces.last!
            p["id"] = "11"; p["title"] = "A New Essay"; p["url"] = "https://artificial-minds.org/new/new.html"
            p["date"] = "2026-12-20"; p["project"] = "11"
            pieces.append(p)
            top["pieces"] = pieces
        }
        await net.on(address, .success(HTTPResponse(status: 200, headers: ["ETag": "\"v2\""], body: newer)))
        let t0 = Date(timeIntervalSince1970: 1_800_000_000)
        let outcome = await sync.refresh(now: t0)
        guard case .updated(let diff) = outcome else { return XCTFail("\(outcome)") }
        XCTAssertEqual(diff.added, ["11"])
        let first = await net.requests()
        XCTAssertNil(first[0].headers["If-None-Match"], "no ETag is sent for the starter copy")
        let cards = HomeList.cards(await sync.current!)
        XCTAssertEqual(cards.last?.piece.title, "A New Essay", "a new essay appears with no app update")

        // Within ten minutes nothing is asked.
        let skipped = await sync.refresh(now: t0.addingTimeInterval(300))
        XCTAssertEqual(skipped, .skipped)

        // Later, a conditional request; 304 keeps everything.
        await net.on(address, .success(HTTPResponse(status: 304)))
        let unchanged = await sync.refresh(now: t0.addingTimeInterval(700))
        XCTAssertEqual(unchanged, .unchanged)
        let reqs = await net.requests()
        XCTAssertEqual(reqs.last?.headers["If-None-Match"], "\"v2\"")

        // After a restart the kept copy is read, not the starter.
        let again = IndexSync(client: net, folder: folder)
        let kept = await again.loadStored(starter: Fixture.appJSON)
        XCTAssertEqual(kept?.pieces.count, 18)
        let fromStarterAgain = await again.fromStarter
        XCTAssertFalse(fromStarterAgain)
    }

    func testABadIndexNeverReplacesTheLastGoodOne() async {
        let net = FakeNetwork()
        let sync = IndexSync(client: net, folder: tempDir())
        await sync.loadStored(starter: Fixture.appJSON)
        await net.on(address, .success(HTTPResponse(status: 200, body: Data("{\"schema\":1,\"pie".utf8))))
        let broken = await sync.refresh(now: Date(), force: true)
        XCTAssertEqual(broken, .rejected(.notJSON))
        await net.on(address, .success(HTTPResponse(status: 200, body: Fixture.appJSON { $0["schema"] = 2 })))
        let newer = await sync.refresh(now: Date(), force: true)
        XCTAssertEqual(newer, .rejected(.unsupportedSchema(2)))
        let count = await sync.current?.pieces.count
        XCTAssertEqual(count, 17)
    }

    func testNoConnection() async {
        let net = FakeNetwork()
        let sync = IndexSync(client: net, folder: tempDir())
        let none = await sync.loadStored(starter: nil)
        XCTAssertNil(none)
        let outcome = await sync.refresh(force: true)
        XCTAssertEqual(outcome, .failed(.offline))
        XCTAssertEqual(LaunchState.resolve(hasIndex: false, online: false, loading: false), .firstVisitNeedsConnection)
        XCTAssertEqual(LaunchState.resolve(hasIndex: false, online: true, loading: true), .loadingName)
        XCTAssertEqual(LaunchState.resolve(hasIndex: true, online: false, loading: false), .ready)
    }

    func testFetcherStoreFirstMismatchAndStale() async throws {
        let net = FakeNetwork()
        let store = try FileStore(root: tempDir())
        let fetcher = Fetcher(client: net, store: store)
        let page = Fixture.data("pages/same-camera-new-lens.html")
        let url = URL(string: "https://artificial-minds.org/lora-fine-tuning/same-camera-new-lens.html")!
        let indexHash = Fixture.index.pieces.first { $0.id == "10" }!.hash!

        // The index is older than the page: one retry with ?h=, then served and kept under its real hash.
        await net.on(url.absoluteString, .success(HTTPResponse(status: 200, body: page)))
        await net.on(FetchPolicy.cacheBusting(url, hash: indexHash).absoluteString, .success(HTTPResponse(status: 200, body: page)))
        let f = try await fetcher.file(url, expected: indexHash)
        XCTAssertEqual(f.provenance, .networkMismatch(real: SHA256Hex.hash(page)))
        XCTAssertTrue(store.has(SHA256Hex.hash(page)))
        let reqs = await net.requests()
        XCTAssertEqual(reqs.map(\.url.query), [nil, "h=" + indexHash])

        // With the right hash it comes from the store and the network is not asked.
        let again = try await fetcher.file(url, expected: SHA256Hex.hash(page))
        XCTAssertEqual(again.provenance, .store)
        let count = await net.requests().count
        XCTAssertEqual(count, 2)

        // Offline with a newer hash the store lacks: the older kept copy is served.
        let stale = try await fetcher.file(url, expected: String(repeating: "b", count: 64))
        XCTAssertEqual(stale.provenance, .staleStore)
        XCTAssertEqual(stale.mimeType, "text/html")
    }

    func testFetcherRetriesOnceAndNotOn404() async throws {
        let net = FakeNetwork()
        let fetcher = Fetcher(client: net, store: try FileStore(root: tempDir()))
        let a = URL(string: "https://artificial-minds.org/a.css")!
        await net.on(a.absoluteString, .failure(.timeout), .success(HTTPResponse(status: 200, body: Data("x".utf8))))
        let got = try await fetcher.file(a, expected: nil)
        XCTAssertEqual(got.data, Data("x".utf8))
        let b = URL(string: "https://artificial-minds.org/gone.html")!
        await net.on(b.absoluteString, .success(HTTPResponse(status: 404)))
        do { _ = try await fetcher.file(b, expected: nil); XCTFail() } catch {
            XCTAssertEqual(error as? NetError, .status(404))
        }
        let asked = await net.requests().filter { $0.url == b }.count
        XCTAssertEqual(asked, 1)
        XCTAssertEqual(ReaderFailure.from(NetError.status(404), online: true), .didNotLoad)
        XCTAssertEqual(ReaderFailure.from(NetError.offline, online: true), .needsConnection)
    }

    func testFileStoreNamesByHash() throws {
        let store = try FileStore(root: tempDir())
        let h = try store.put(Data("hello".utf8))
        XCTAssertEqual(h, "2cf24dba5fb0a30e26e83b2ac5b9e29e1b161e5c1fa7425e73043362938b9824")
        XCTAssertEqual(store.data(h), Data("hello".utf8))
        XCTAssertEqual(store.allHashes(), [h])
        XCTAssertEqual(store.size(), 5)
        store.remove(h)
        XCTAssertFalse(store.has(h))
    }

    func testReaderStates() {
        let t = Date(timeIntervalSince1970: 0)
        var m = ReaderStateMachine(openedAt: t)
        m.tick(now: t.addingTimeInterval(1)); XCTAssertEqual(m.state, .cover)
        m.tick(now: t.addingTimeInterval(2.6)); XCTAssertEqual(m.state, .slow)
        m.failed(.didNotLoad); XCTAssertEqual(m.state.message, "This did not load.")
        m.retry(now: t.addingTimeInterval(5)); XCTAssertEqual(m.state, .cover)
        m.pageReady(); XCTAssertEqual(m.state, .shown)
        m.failed(.needsConnection); XCTAssertEqual(m.state, .shown, "a shown page never turns into an error")
        m.withdrawn(title: nil); XCTAssertEqual(m.state.message, "This page is no longer on Artificial Minds.")
        // C retest R2-C-02: a page that arrives after "This did not load." is shown.
        var late = ReaderStateMachine(openedAt: t)
        late.failed(.didNotLoad); late.pageReady(); XCTAssertEqual(late.state, .shown)
        XCTAssertEqual(Availability.of(isKept: false, online: false), .setBack)
        XCTAssertEqual(Availability.of(isKept: true, online: false), .available)
    }
}
