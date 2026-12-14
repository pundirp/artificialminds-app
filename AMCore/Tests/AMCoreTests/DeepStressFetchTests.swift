import Foundation
import XCTest
@testable import AMCore

/// A network for the stress tests: every address answers its own body, or a newer one once `publish` is called for its
/// path. The body is chosen when the request arrives and sent after a seeded delay, so an older answer can arrive
/// after a newer one. Counts the requests in flight.
actor DeepStressNet: HTTPClient {
    private var rng: DeepRNG
    private var version: [String: Int] = [:]
    private(set) var inFlight = 0
    private(set) var asked = 0
    let maxDelay: Double

    init(maxDelay: Double, seed: UInt64) { self.maxDelay = maxDelay; rng = DeepRNG(seed) }

    static func body(_ url: URL, _ v: Int) -> Data {
        Data("<html><body><img src=\"/stress/pic-\(v).webp\"><p>\(url.path) version \(v)</p></body></html>".utf8)
    }

    func publish(_ path: String) { version[path, default: 0] += 1 }
    func current(_ path: String) -> Int { version[path] ?? 0 }

    private func begin(_ url: URL) -> (Double, Data) {
        asked += 1; inFlight += 1
        return (Double(rng.int(0...1000)) / 1000 * maxDelay, Self.body(url, version[url.path] ?? 0))
    }

    private func end() { inFlight -= 1 }

    nonisolated func send(_ request: HTTPRequest) async throws -> HTTPResponse {
        let (delay, body) = await begin(request.url)
        do { try await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000)) } catch { await end(); throw error }
        await end()
        return HTTPResponse(status: 200, body: body)
    }
}

/// The invariants of a fetcher at rest: every hash the ledger names is in the store, every stored file is whole (its
/// name is its hash), the ledger on disk is the ledger in memory, and no half-written file is left.
func deepStressCheckFetcherAtRest(_ f: Fetcher, _ store: FileStore, _ ledgerURL: URL?, _ label: String) async -> [String] {
    var bad: [String] = []
    let ledger = await f.currentLedger()
    for (k, h) in ledger.files where !store.has(h) { bad.append("\(label): the ledger names \(h.prefix(8)) for \(k), not in the store") }
    for h in store.allHashes() where store.data(h).map(SHA256Hex.hash) != h { bad.append("\(label): stored file \(h.prefix(8)) is not whole") }
    if let ledgerURL, Ledger.load(from: ledgerURL) != ledger { bad.append("\(label): the ledger on disk differs from the ledger in memory") }
    let left = (try? FileManager.default.contentsOfDirectory(atPath: store.temp.path)) ?? []
    if !left.isEmpty { bad.append("\(label): \(left.count) half-written files left in tmp") }
    return bad
}

/// The fetcher hammered from many tasks: one page from 64 tasks, 300 pages at once, random fetches while pages are
/// republished and fetches are cancelled mid-download, and an older answer arriving after a newer one.
final class DeepStressFetcherTests: XCTestCase {
    func make(_ net: HTTPClient) throws -> (Fetcher, FileStore, URL) {
        let store = try FileStore(root: tempDir())
        let ledgerURL = tempDir().appendingPathComponent("ledger.json")
        return (Fetcher(client: net, store: store, ledgerURL: ledgerURL), store, ledgerURL)
    }

    /// 64 tasks ask for the same page at once (half with the index's hash, half without): all get the page, the store
    /// holds one file, the ledger names it.
    func testOnePageFromManyTasksAtOnce() async throws {
        let net = DSSNet()
        let (f, store, ledgerURL) = try make(net)
        let page = URL(string: "https://artificial-minds.org/stress/same.html")!
        let body = Data(repeating: 0x61, count: 200_000) + Data("<img src=\"a.webp\">".utf8)
        let h = SHA256Hex.hash(body)
        await net.on(page, delay: 0.05, dssOK(body))
        let results = await withTaskGroup(of: Result<Fetched, Error>.self) { g in
            for i in 0..<64 {
                g.addTask {
                    do { return .success(try await f.file(page, expected: i % 2 == 0 ? h : nil)) } catch { return .failure(error) }
                }
            }
            var out: [Result<Fetched, Error>] = []
            for await r in g { out.append(r) }
            return out
        }
        var bad: [String] = []
        for r in results {
            switch r {
            case .success(let got): if got.data != body || got.hash != h { bad.append("wrong copy \(got.provenance)") }
            case .failure(let e): bad.append("failed: \(e)")
            }
        }
        XCTAssertEqual(store.allHashes(), [h])
        let ledger = await f.currentLedger()
        XCTAssertEqual(ledger.files[SiteURL.key(page)], h)
        XCTAssertEqual(ledger.assets[SiteURL.key(page)], [URL(string: "https://artificial-minds.org/stress/a.webp")!])
        bad += await deepStressCheckFetcherAtRest(f, store, ledgerURL, "one page")
        let asked = await net.count()
        print("DEEP fetcher one page from 64 tasks: \(asked) requests (no coalescing: each miss asks the network)")
        if let b = bad.first { print("DEEP fetcher one page: \(bad.count) problems, first \(b)") }
        XCTAssertEqual(bad, [])
    }

    /// 300 different pages at once over a slow network, half named with the index's hash: every page served whole,
    /// every one in the ledger under its own hash, the ledger saved whole.
    func testManyPagesAtOnce() async throws {
        let net = DeepStressNet(maxDelay: 0.03, seed: 3)
        let (f, store, ledgerURL) = try make(net)
        let urls = (0..<300).map { URL(string: "https://artificial-minds.org/stress/many/p\($0).html")! }
        let bad = DeepBox<[String]>([])
        await withTaskGroup(of: Void.self) { g in
            for (i, u) in urls.enumerated() {
                g.addTask {
                    let want = DeepStressNet.body(u, 0)
                    do {
                        let got = try await f.file(u, expected: i % 2 == 0 ? SHA256Hex.hash(want) : nil)
                        if got.data != want { bad.update { $0.append("\(u.lastPathComponent): wrong body") } }
                    } catch { bad.update { $0.append("\(u.lastPathComponent): \(error)") } }
                }
            }
        }
        let ledger = await f.currentLedger()
        XCTAssertEqual(ledger.files.count, 300)
        for u in urls where ledger.files[SiteURL.key(u)] != SHA256Hex.hash(DeepStressNet.body(u, 0)) { bad.update { $0.append("\(u.lastPathComponent): ledger names another hash") } }
        let rest = await deepStressCheckFetcherAtRest(f, store, ledgerURL, "many pages")
        bad.update { $0 += rest }
        if let b = bad.value.first { print("DEEP fetcher 300 pages: \(bad.value.count) problems, first \(b)") }
        XCTAssertEqual(bad.value, [])
    }

    /// The index moved on while an older fetch was in flight: the old fetch (index hash A) answers after the new one
    /// (index hash B). The device should end with B as the page's copy and B's pictures as the page's files, since B is
    /// what the index now lists; with A, a no-hash request (`expected: nil`) and the keep plan follow the older page.
    func testAnOlderAnswerArrivingLastDoesNotReplaceTheNewerCopy() async throws {
        let net = DSSNet()
        let (f, store, ledgerURL) = try make(net)
        let page = URL(string: "https://artificial-minds.org/stress/moved.html")!
        let old = Data("<p>old</p><img src=\"/stress/old-picture.webp\">".utf8)
        let new = Data("<p>new</p><img src=\"/stress/new-picture.webp\">".utf8)
        let ho = SHA256Hex.hash(old), hn = SHA256Hex.hash(new)
        await net.onSteps(page, [.init(delay: 0.6, result: dssOK(old)), .init(delay: 0, result: dssOK(new))])
        let slow = Task { try await f.file(page, expected: ho) }
        await dssWait { await net.count() >= 1 }
        let quick = try await f.file(page, expected: hn)
        let first = try await slow.value
        XCTAssertEqual(quick.data, new)
        XCTAssertEqual(first.data, old)
        let ledger = await f.currentLedger()
        let named = ledger.files[SiteURL.key(page)]
        let assets = ledger.assets(of: page).map(\.lastPathComponent)
        print("DEEP fetcher older answer last: ledger names \(named == hn ? "the newer copy" : named == ho ? "the OLDER copy" : "neither"), page files \(assets)")
        XCTAssertEqual(named, hn, "the older answer, arriving last, replaced the newer copy in the ledger")
        XCTAssertEqual(assets, ["new-picture.webp"], "the page's files are the older page's")
        let noHash = try await f.file(page, expected: nil)
        XCTAssertEqual(noHash.data, new, "a request with no hash is answered with the older copy")
        let rest = await deepStressCheckFetcherAtRest(f, store, ledgerURL, "older answer last")
        XCTAssertEqual(rest, [])
    }

    /// app-review-4: a store that cannot keep what arrived (the device full, a write failing) must not cost the reader
    /// the bytes: they are served, marked `notKept` with the store's error, and the ledger does not name them. Before,
    /// the store's error was thrown and the app showed "This needs a connection."
    func testAFileThatCannotBeKeptIsStillServed() async throws {
        let net = DSSNet()
        let (f, store, ledgerURL) = try make(net)
        let picture = URL(string: "https://artificial-minds.org/stress/unkept.webp")!
        let body = Data(repeating: 0x42, count: 5_000)
        await net.on(picture, delay: 0, dssOK(body))
        // A file where the store's folder should be: every rename into it fails (Linux has no way to fill a disk here;
        // `.full` takes the same path).
        let files = store.root.appendingPathComponent("files")
        try FileManager.default.removeItem(at: files)
        try Data("not a folder".utf8).write(to: files)
        let got = try await f.file(picture, expected: SHA256Hex.hash(body))
        XCTAssertEqual(got.data, body)
        XCTAssertEqual(got.provenance, .network)
        guard case .io? = got.notKept else { return XCTFail("want notKept .io, got \(String(describing: got.notKept))") }
        let ledger = await f.currentLedger()
        XCTAssertNil(ledger.files[SiteURL.key(picture)], "the ledger names a file the store does not hold")
        XCTAssertEqual(Ledger.load(from: ledgerURL), ledger)
        // A file that is kept says so.
        try FileManager.default.removeItem(at: files)
        try FileManager.default.createDirectory(at: files, withIntermediateDirectories: true)
        let again = try await f.file(picture, expected: SHA256Hex.hash(body))
        XCTAssertNil(again.notKept)
        XCTAssertTrue(store.has(SHA256Hex.hash(body)))
    }

    /// 400 random fetches of 8 pages while pages are republished (an index update racing the fetches) and a quarter
    /// of the fetches are cancelled mid-download: no unexpected error, every answer whole, and the fetcher at rest
    /// keeps its invariants (the checks behind kept copies included, once they finish).
    func testRandomFetchesWhilePagesChangeAndFetchesAreCancelled() async throws {
        let net = DeepStressNet(maxDelay: 0.02, seed: 5)
        let (f, store, ledgerURL) = try make(net)
        let urls = (0..<8).map { URL(string: "https://artificial-minds.org/stress/r/p\($0).html")! }
        let bad = DeepBox<[String]>([])
        let counts = DeepBox<[String: Int]>([:])
        await withTaskGroup(of: Void.self) { g in
            for i in 0..<400 {
                g.addTask {
                    var r = DeepRNG(UInt64(1000 + i))
                    let u = urls[r.int(0...7)]
                    if r.chance(0.1) { await net.publish(u.path) }
                    let v = await net.current(u.path)
                    let expected: String? = r.int(0...2) == 0 ? nil : SHA256Hex.hash(DeepStressNet.body(u, r.chance(0.7) ? v : max(0, v - 1)))
                    let t = Task { try await f.file(u, expected: expected) }
                    if r.chance(0.25) {
                        try? await Task.sleep(nanoseconds: UInt64(r.int(0...15)) * 1_000_000)
                        t.cancel()
                    }
                    switch await t.result {
                    case .success(let got):
                        counts.update { $0["\(got.provenance)", default: 0] += 1 }
                        if SHA256Hex.hash(got.data) != got.hash { bad.update { $0.append("\(u.lastPathComponent): served hash is not the data's (\(got.provenance))") } }
                    case .failure(let e):
                        counts.update { $0[e is CancellationError ? "cancelled" : "error \(e)", default: 0] += 1 }
                        if !(e is CancellationError) { bad.update { $0.append("\(u.lastPathComponent): \(e)") } }
                    }
                }
            }
        }
        // The checks behind kept copies run on after their callers return.
        for _ in 0..<3 {
            await dssWait(20) { await net.inFlight == 0 }
            try? await Task.sleep(nanoseconds: 200_000_000)
        }
        let rest = await deepStressCheckFetcherAtRest(f, store, ledgerURL, "random")
        bad.update { $0 += rest }
        print("DEEP fetcher random: \(counts.value.sorted { $0.key < $1.key }.map { "\($0.key) \($0.value)" }.joined(separator: ", "))")
        if let b = bad.value.first { print("DEEP fetcher random: \(bad.value.count) problems, first \(b)") }
        XCTAssertEqual(bad.value, [])
    }
}

/// Overlapping index refreshes (the app starts one forced refresh in `start()` and a plain one when the scene becomes
/// active, and pull to refresh forces another): the index kept must be the newest the website gave.
final class DeepStressIndexSyncTests: XCTestCase {
    /// Refresh A is sent first and answered last with the older index; refresh B is sent second and answered first
    /// with the newer one. The device should keep B's.
    func testAnOlderAnswerArrivingLastDoesNotReplaceTheNewerIndex() async throws {
        let folder = tempDir()
        let net = DSSNet()
        let sync = IndexSync(client: net, folder: folder)
        await sync.loadStored(starter: Fixture.appJSON)
        let older = DSSBodies.good[1], newer = DSSBodies.good[2]
        await net.onSteps(IndexSync.address, [.init(delay: 0.5, result: dssOK(older, etag: "\"v1\"")), .init(delay: 0, result: dssOK(newer, etag: "\"v2\""))])
        let a = Task { await sync.refresh(force: false) }
        await dssWait { await net.count() >= 1 }
        let b = await sync.refresh(force: true)
        let aOut = await a.value
        let current = await sync.current
        let want = try IndexDecoder.decode(newer)
        let olderIndex = try IndexDecoder.decode(older)
        print("DEEP index overlap: B (sent second, answered first) \(b); A (sent first, answered last) \(aOut); kept \(current == want ? "the newer index" : current == olderIndex ? "the OLDER index" : "neither")")
        XCTAssertEqual(current, want, "the older answer, arriving last, replaced the newer index")
        let disk = try? Data(contentsOf: folder.appendingPathComponent("index.json"))
        XCTAssertEqual(disk, newer, "the file on the device is the older index")
    }

    /// Sixteen forced refreshes at once with random delays and random good answers: memory and the device agree, and a
    /// restart reads what memory holds (run under TSan for the actor's state and the meta file).
    func testManyOverlappingRefreshesAgree() async throws {
        var r = DeepRNG(9)
        for round in 0..<5 {
            let folder = tempDir()
            let net = DSSNet()
            let sync = IndexSync(client: net, folder: folder)
            await sync.loadStored(starter: Fixture.appJSON)
            var steps: [DSSNet.Step] = []
            for _ in 0..<16 { steps.append(.init(delay: Double(r.int(0...200)) / 1000, result: dssOK(DSSBodies.good[r.int(0...5)], etag: "\"\(r.int(0...99))\""))) }
            await net.onSteps(IndexSync.address, steps)
            let outs = await withTaskGroup(of: RefreshOutcome.self) { g in
                for i in 0..<16 { g.addTask { await sync.refresh(force: i % 3 != 0) } }
                var o: [RefreshOutcome] = []
                for await x in g { o.append(x) }
                return o
            }
            for o in outs {
                switch o {
                case .updated, .unchanged, .skipped: break
                default: XCTFail("round \(round): \(o)")
                }
            }
            let current = await sync.current
            let disk = (try? Data(contentsOf: folder.appendingPathComponent("index.json"))).flatMap { try? IndexDecoder.decode($0) }
            XCTAssertEqual(disk, current, "round \(round): device and memory disagree")
            let again = IndexSync(client: net, folder: folder)
            let loaded = await again.loadStored(starter: nil)
            XCTAssertEqual(loaded, current, "round \(round)")
        }
    }
}
