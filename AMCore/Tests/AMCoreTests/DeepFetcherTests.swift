import Foundation
import XCTest
@testable import AMCore

/// The fetcher against a scripted network: status codes, retries, the order of the copies it trusts, many pages at
/// once, an index update racing a fetch, cancellation, and the at-most-every-10-minutes check behind a kept copy.
final class DeepFetcherTests: XCTestCase {
    let page = URL(string: "https://artificial-minds.org/deep/page.html")!

    func fresh(_ net: DSSNet, ledgerURL: URL? = nil, bundle: [String: BundledFile] = [:]) throws -> (Fetcher, FileStore) {
        let store = try FileStore(root: tempDir())
        return (Fetcher(client: net, store: store, ledgerURL: ledgerURL, bundle: bundle), store)
    }

    /// Every status but 200 fails; 404 and 410 are asked once, everything else twice (one retry), and nothing is
    /// kept. 200 is asked once.
    func testStatusCodesAndRetries() async throws {
        var smallest = DSSSmallest()
        for status in [100, 199, 201, 204, 206, 301, 302, 304, 307, 308, 400, 401, 403, 404, 405, 410, 418, 429, 451, 500, 502, 503, 504, 599] {
            let net = DSSNet()
            let (f, store) = try fresh(net)
            await net.on(page, dssStatus(status))
            do {
                _ = try await f.file(page, expected: nil)
                XCTFail("status \(status) was served")
            } catch {
                XCTAssertEqual(error as? NetError, .status(status), "status \(status)")
            }
            let asked = await net.count()
            let want = (status == 404 || status == 410) ? 1 : FetchPolicy.retries + 1
            if asked != want { smallest.note(status, "status \(status) was asked \(asked) times, want \(want)") }
            XCTAssertEqual(asked, want, "status \(status)")
            XCTAssertEqual(store.allHashes(), [], "status \(status) kept a file")
            let ledger = await f.currentLedger()
            XCTAssertEqual(ledger.files, [:], "status \(status) entered the ledger")
        }
        smallest.report("Fetcher status")
        let net = DSSNet()
        let (f, _) = try fresh(net)
        await net.on(page, dssOK(Data("<p>ok</p>".utf8)))
        let got = try await f.file(page, expected: nil)
        XCTAssertEqual(got.data, Data("<p>ok</p>".utf8))
        let asked = await net.count()
        XCTAssertEqual(asked, 1)
    }

    /// No connection is not retried; a timeout or another error is retried once; a failure then a success serves the
    /// success. Every request is a GET with the first-byte time limit of the policy.
    func testErrorKindsAttemptsAndRequestShape() async throws {
        let kinds: [(NetError, Int)] = [(.offline, 1), (.timeout, 2), (.other("reset"), 2)]
        for (expected, attempts) in kinds {
            let net = DSSNet()
            let (f, _) = try fresh(net)
            await net.on(page, .failure(expected))
            do { _ = try await f.file(page, expected: nil); XCTFail("\(expected) served") } catch {
                XCTAssertEqual(error as? NetError, expected)
            }
            let asked = await net.count()
            XCTAssertEqual(asked, attempts, "\(expected)")
        }
        let firsts: [Result<HTTPResponse, NetError>] = [.failure(.timeout), .failure(.other("x")), dssStatus(500), dssStatus(503), dssStatus(429)]
        for first in firsts {
            let net = DSSNet()
            let (f, _) = try fresh(net)
            await net.on(page, first, dssOK(Data("second".utf8)))
            let got = try await f.file(page, expected: nil)
            XCTAssertEqual(got.data, Data("second".utf8), "\(first)")
        }
        let net = DSSNet()
        let (f, _) = try fresh(net)
        let h = String(repeating: "d", count: 64)
        await net.on(page, dssOK(Data("x".utf8)))
        await net.on(FetchPolicy.cacheBusting(page, hash: h), dssOK(Data("y".utf8)))
        _ = try await f.file(page, expected: h)
        let log = await net.log
        XCTAssertEqual(log.count, 2)
        for r in log {
            XCTAssertEqual(r.method, "GET")
            XCTAssertEqual(r.timeout, FetchPolicy.firstByteTimeout)
        }
    }

    /// Which copy answers, in each state the device can be in (technical design, section 3).
    func testWhichCopyAnswers() async throws {
        let body = Data("<p>body</p>".utf8), other = Data("<p>other</p>".utf8)
        let hb = SHA256Hex.hash(body), ho = SHA256Hex.hash(other)
        let missing = String(repeating: "e", count: 64)

        // The store holds the index's hash: no network.
        do {
            let net = DSSNet(); let (f, store) = try fresh(net)
            try store.put(body)
            let got = try await f.file(page, expected: hb)
            XCTAssertEqual(got.provenance, .store); XCTAssertEqual(got.data, body); XCTAssertEqual(got.hash, hb)
            XCTAssertEqual(got.mimeType, "text/html")
            let asked = await net.count(); XCTAssertEqual(asked, 0)
        }
        // Carried in the app: with no hash or the same hash, at once, no network.
        do {
            let dir = tempDir(); try body.write(to: dir.appendingPathComponent("b.html"))
            let net = DSSNet()
            let (f, _) = try fresh(net, bundle: [SiteURL.key(page): BundledFile(file: dir.appendingPathComponent("b.html"), hash: hb)])
            let a = try await f.file(page, expected: nil), b = try await f.file(page, expected: hb)
            XCTAssertEqual(a.provenance, .bundle); XCTAssertEqual(b.provenance, .bundle)
            XCTAssertTrue(f.carries(page, hash: nil)); XCTAssertTrue(f.carries(page, hash: hb)); XCTAssertFalse(f.carries(page, hash: ho))
            XCTAssertFalse(f.carries(URL(string: "https://artificial-minds.org/other.html")!, hash: nil))
            let asked = await net.count(); XCTAssertEqual(asked, 0)
        }
        // Kept by address with no hash listed: from the store, no network.
        do {
            let net = DSSNet(); let (f, _) = try fresh(net)
            await f.seed([(page, body)])
            let got = try await f.file(page, expected: nil)
            XCTAssertEqual(got.provenance, .store); XCTAssertEqual(got.data, body)
            let asked = await net.count(); XCTAssertEqual(asked, 0)
        }
        // Nothing kept: the network, kept under its hash and learnt in the ledger.
        do {
            let net = DSSNet(); let (f, store) = try fresh(net)
            await net.on(page, dssOK(body))
            let got = try await f.file(page, expected: hb)
            XCTAssertEqual(got.provenance, .network); XCTAssertEqual(got.hash, hb)
            XCTAssertTrue(store.has(hb))
            let l = await f.currentLedger(); XCTAssertEqual(l.files[SiteURL.key(page)], hb)
            let asked = await net.count(); XCTAssertEqual(asked, 1)
        }
        // A stale cache answers first, the cache-busting retry gets the index's copy: that copy, from the network.
        do {
            let net = DSSNet(); let (f, store) = try fresh(net)
            await net.on(page, dssOK(other))
            await net.on(FetchPolicy.cacheBusting(page, hash: hb), dssOK(body))
            let got = try await f.file(page, expected: hb)
            XCTAssertEqual(got.provenance, .network); XCTAssertEqual(got.data, body); XCTAssertEqual(got.hash, hb)
            XCTAssertTrue(store.has(hb))
            let l = await f.currentLedger(); XCTAssertEqual(l.files[SiteURL.key(page)], hb)
            let asked = await net.count(); XCTAssertEqual(asked, 2)
        }
        // Both answers differ from the index: served and kept under the real hash.
        do {
            let net = DSSNet(); let (f, store) = try fresh(net)
            await net.on(page, dssOK(other))
            await net.on(FetchPolicy.cacheBusting(page, hash: missing), dssOK(other))
            let got = try await f.file(page, expected: missing)
            XCTAssertEqual(got.provenance, .networkMismatch(real: ho)); XCTAssertEqual(got.hash, ho)
            XCTAssertTrue(store.has(ho)); XCTAssertFalse(store.has(missing))
            let l = await f.currentLedger(); XCTAssertEqual(l.files[SiteURL.key(page)], ho)
        }
        // No connection and nothing kept: the error, for "This needs a connection.".
        do {
            let net = DSSNet(); let (f, _) = try fresh(net)
            do { _ = try await f.file(page, expected: hb); XCTFail() } catch {
                XCTAssertEqual(error as? NetError, .offline)
                XCTAssertEqual(ReaderFailure.from(error, online: true), .needsConnection)
            }
        }
    }

    /// The first answer arrived whole but differs from the index (a page edited after the index was built), and the
    /// cache-busting retry then fails. The page that arrived is the newest copy there is: it is served and kept under
    /// its real hash ("Served and kept under its real hash; the next index settles it"), not thrown away for
    /// "This did not load.".
    func testMismatchedDownloadIsServedWhenTheCacheBustingRetryFails() async throws {
        var smallest = DSSSmallest()
        let retries: [(Int, Result<HTTPResponse, NetError>)] = [(0, dssStatus(500)), (1, .failure(.offline)), (2, .failure(.timeout)), (3, dssStatus(403))]
        for (n, retry) in retries {
            let net = DSSNet()
            let (f, store) = try fresh(net)
            let body = Data("<p>edited after the index was built</p>".utf8)
            let indexHash = String(repeating: "c", count: 64)
            await net.on(page, dssOK(body))
            await net.on(FetchPolicy.cacheBusting(page, hash: indexHash), retry)
            do {
                let got = try await f.file(page, expected: indexHash)
                XCTAssertEqual(got.data, body)
                XCTAssertEqual(got.provenance, .networkMismatch(real: SHA256Hex.hash(body)))
                XCTAssertTrue(store.has(SHA256Hex.hash(body)))
            } catch {
                smallest.note(n, "a page that arrived whole was dropped because the ?h= retry answered \(retry): \(error)")
                XCTFail("retry \(retry): the page that arrived was thrown away (\(error))")
            }
        }
        smallest.report("mismatch then failed retry")
    }

    /// Thirty pages, each asked three times at once, answering after different delays: every caller gets its own
    /// page whole, the store holds each page once, the ledger knows every page and its files, and the ledger on disk
    /// is the one in memory.
    func testManyPagesAtOnceOverASlowNetwork() async throws {
        let net = DSSNet()
        let ledgerURL = tempDir().appendingPathComponent("ledger.json")
        let (f, store) = try fresh(net, ledgerURL: ledgerURL)
        var r = DSSRandom(seed: 30)
        var pages: [(URL, Data)] = []
        for i in 0..<30 {
            let u = URL(string: "https://artificial-minds.org/p\(i)/page.html")!
            let pad = r.int(5_000)
            let body = Data(("<p>page \(i)</p><img src=\"img\(i).webp\">" + String(repeating: "\u{05E9}", count: pad)).utf8)
            pages.append((u, body))
            let delay = Double(r.int(60)) / 1000
            await net.on(u, delay: delay, dssOK(body))
        }
        let all = pages
        let results = try await withThrowingTaskGroup(of: (Int, Fetched).self) { g in
            for (i, (u, body)) in all.enumerated() {
                let h = SHA256Hex.hash(body)
                for k in 0..<3 {
                    let want: String? = k == 0 ? nil : h
                    g.addTask {
                        let got = try await f.file(u, expected: want)
                        return (i, got)
                    }
                }
            }
            var out: [(Int, Fetched)] = []
            for try await x in g { out.append(x) }
            return out
        }
        XCTAssertEqual(results.count, 90)
        for (i, got) in results {
            XCTAssertEqual(got.data, all[i].1, "page \(i)")
            XCTAssertEqual(got.hash, SHA256Hex.hash(all[i].1), "page \(i)")
        }
        XCTAssertEqual(store.allHashes(), Set(all.map { SHA256Hex.hash($0.1) }))
        let ledger = await f.currentLedger()
        for (i, (u, body)) in all.enumerated() {
            XCTAssertEqual(ledger.files[SiteURL.key(u)], SHA256Hex.hash(body), "page \(i)")
            XCTAssertEqual(ledger.assets(of: u).map(\.lastPathComponent), ["img\(i).webp"], "page \(i)")
        }
        XCTAssertEqual(Ledger.load(from: ledgerURL), ledger, "the ledger on disk is not the one in memory")
        XCTAssertEqual((try? FileManager.default.contentsOfDirectory(atPath: store.temp.path)) ?? ["?"], [])
    }

    /// The index changes while a page is on its way: the old index's fetch is slow, the new index's is quick. Both
    /// callers get the copy their index named, both copies are kept, the ledger names a copy that is in the store,
    /// and the new index's copy then answers from the store.
    func testAnIndexUpdateRacingAFetch() async throws {
        let net = DSSNet()
        let (f, store) = try fresh(net)
        let old = Data("<p>old</p>".utf8), new = Data("<p>new</p>".utf8)
        let ho = SHA256Hex.hash(old), hn = SHA256Hex.hash(new)
        await net.onSteps(page, [.init(delay: 0.4, result: dssOK(old)), .init(delay: 0, result: dssOK(new))])
        let url = page
        let slow = Task { try await f.file(url, expected: ho) }
        await dssWait { await net.count() >= 1 }
        let quick = try await f.file(url, expected: hn)
        let first = try await slow.value
        XCTAssertEqual(first.data, old); XCTAssertEqual(first.hash, ho)
        XCTAssertEqual(quick.data, new); XCTAssertEqual(quick.hash, hn)
        XCTAssertTrue(store.has(ho)); XCTAssertTrue(store.has(hn))
        let ledger = await f.currentLedger()
        let kept = ledger.files[SiteURL.key(page)]
        XCTAssertNotNil(kept)
        XCTAssertTrue(kept.map { store.has($0) } ?? false, "the ledger names a copy the store lacks")
        let again = try await f.file(url, expected: hn)
        XCTAssertEqual(again.provenance, .store); XCTAssertEqual(again.data, new)
        let asked = await net.count()
        XCTAssertEqual(asked, 2)
    }

    /// A fetch cancelled while the network is slow throws, keeps nothing and leaves no half-written file; the next
    /// fetch of the same page works.
    func testCancelledFetchKeepsNothing() async throws {
        let net = DSSNet()
        let (f, store) = try fresh(net)
        let body = Data("<p>slow</p>".utf8)
        await net.on(page, delay: 10, dssOK(body))
        let url = page
        let t = Task { try await f.file(url, expected: nil) }
        await dssWait { await net.count() >= 1 }
        t.cancel()
        let result = await t.result
        if case .success = result { XCTFail("a cancelled fetch was served") }
        XCTAssertEqual(store.allHashes(), [])
        let ledger = await f.currentLedger()
        XCTAssertEqual(ledger.files, [:])
        XCTAssertEqual((try? FileManager.default.contentsOfDirectory(atPath: store.temp.path)) ?? ["?"], [])
        await net.on(page, dssOK(body))
        let got = try await f.file(url, expected: nil)
        XCTAssertEqual(got.data, body)
    }

    /// Behind a kept copy the network is asked at most once per address per 10 minutes, however often the page is
    /// opened; each open answers at once with the kept copy. The network's copy does not match the index here, so it
    /// is refused and the kept copy stays (follow the site, 1d; before, the mismatched copy replaced the kept one).
    func testTheCheckBehindAKeptCopyRunsOncePerAddress() async throws {
        let net = DSSNet()
        let (f, _) = try fresh(net)
        let a = page, b = URL(string: "https://artificial-minds.org/deep/second.html")!
        let keptA = Data("<p>kept a</p>".utf8), keptB = Data("<p>kept b</p>".utf8)
        await f.seed([(a, keptA), (b, keptB)])
        let want = String(repeating: "f", count: 64)   // the index names a copy the network never has
        let served = Data("<p>still not the index's copy</p>".utf8)
        for u in [a, b] {
            await net.on(u, dssOK(served))
            await net.on(FetchPolicy.cacheBusting(u, hash: want), dssOK(served))
        }
        for i in 0..<20 {
            let ga = try await f.file(a, expected: want), gb = try await f.file(b, expected: want)
            XCTAssertEqual(ga.provenance, .staleStore, "open \(i)")
            XCTAssertEqual(gb.provenance, .staleStore, "open \(i)")
        }
        await dssWait { await net.count() >= 4 }
        try await Task.sleep(nanoseconds: 300_000_000)
        let asked = await net.count()
        XCTAssertEqual(asked, 4, "two requests (plain and ?h=) per address, once")
        let ledger = await f.currentLedger()
        XCTAssertEqual(ledger.files[SiteURL.key(a)], SHA256Hex.hash(keptA), "a copy that does not match the index never replaces the kept one")
        XCTAssertEqual(ledger.files[SiteURL.key(b)], SHA256Hex.hash(keptB))
    }

    /// Bundled starter files: pages and style sheets teach the ledger their files; a file whose kept copy has gone
    /// from the store is put back; a kept copy is never replaced; the ledger file follows.
    func testSeedLearnsSheetsAndRefillsAMissingFile() async throws {
        let net = DSSNet()
        let ledgerURL = tempDir().appendingPathComponent("ledger.json")
        let (f, store) = try fresh(net, ledgerURL: ledgerURL)
        let css = URL(string: "https://artificial-minds.org/design/site.css")!
        let html = URL(string: "https://artificial-minds.org/a/index.html")!
        let binaryPage = URL(string: "https://artificial-minds.org/b/odd.html")!
        let n = await f.seed([(css, Data("@font-face{src:url(\"f.woff2\")} .x{background:url('/i/x.webp')}".utf8)),
                              (html, Data("<link rel=\"stylesheet\" href=\"/design/site.css\"><img src=\"p.webp\">".utf8)),
                              (binaryPage, Data([0xFF, 0xFE, 0x00, 0xC3]))])
        XCTAssertEqual(n, 3)
        let l = await f.currentLedger()
        XCTAssertEqual(l.assets(of: html).map(\.absoluteString),
                       ["https://artificial-minds.org/a/p.webp", "https://artificial-minds.org/design/site.css",
                        "https://artificial-minds.org/design/f.woff2", "https://artificial-minds.org/i/x.webp"])
        XCTAssertNil(l.assets[SiteURL.key(binaryPage)], "bytes that are not text teach nothing")
        XCTAssertEqual(Ledger.load(from: ledgerURL), l)
        // The store lost the style sheet: a second seed puts it back, and leaves the others alone.
        store.remove(l.files[SiteURL.key(css)]!)
        let again = await f.seed([(css, Data("@font-face{src:url(\"f.woff2\")} .x{background:url('/i/x.webp')}".utf8)),
                                  (html, Data("<p>a different page</p>".utf8))])
        XCTAssertEqual(again, 1)
        let page = try await f.file(html, expected: nil)
        XCTAssertEqual(page.data, Data("<link rel=\"stylesheet\" href=\"/design/site.css\"><img src=\"p.webp\">".utf8))
        let asked = await net.count()
        XCTAssertEqual(asked, 0)
    }

    /// `?h=` replaces any earlier h, keeps every other query item in order, keeps the address the file is known by,
    /// and the last hash asked for wins.
    func testCacheBustingAddresses() {
        var r = DSSRandom(seed: 88)
        let items = ["v=1", "h=old", "w=600", "h=", "q=a%20b", "x", "h=ffff"]
        var smallest = DSSSmallest()
        for _ in 0..<300 {
            let parts = (0..<r.int(5)).map { _ in r.pick(items) }
            let path = r.pick(["/p/page.html", "/", "/_img/a.webp", "/caf%C3%A9/x.css"])
            let query: String = parts.isEmpty ? "" : "?" + parts.joined(separator: "&")
            let fragment: String = r.chance(0.2) ? "#frag" : ""
            let s: String = "https://artificial-minds.org" + path + query + fragment
            let u = URL(string: s)!
            let h1 = r.hex64(), h2 = r.hex64()
            let once = FetchPolicy.cacheBusting(u, hash: h1)
            let c = URLComponents(url: once, resolvingAgainstBaseURL: true)!
            let hs = (c.queryItems ?? []).filter { $0.name == "h" }
            let othersBefore = (URLComponents(url: u, resolvingAgainstBaseURL: true)?.queryItems ?? []).filter { $0.name != "h" }
            let othersAfter = (c.queryItems ?? []).filter { $0.name != "h" }
            if hs.map(\.value) != [h1] || othersAfter != othersBefore { smallest.note(s.count, "\(s) became \(once)") }
            XCTAssertEqual(hs.map(\.value), [h1], s)
            XCTAssertEqual(othersAfter, othersBefore, s)
            XCTAssertEqual(c.path, URLComponents(url: u, resolvingAgainstBaseURL: true)!.path, s)
            XCTAssertEqual(SiteURL.key(once), SiteURL.key(u), s)
            XCTAssertEqual(FetchPolicy.cacheBusting(once, hash: h2), FetchPolicy.cacheBusting(u, hash: h2), s)
        }
        smallest.report("cacheBusting")
    }

    /// The type a file is served as, from its address.
    func testMIMETypes() {
        let table: [(String, String)] = [
            ("/a/page.html", "text/html"), ("/a/PAGE.HTML", "text/html"), ("/a/old.htm", "text/html"), ("/a/", "text/html"),
            ("/", "text/html"), ("/a/page", "text/html"), ("/s.css?v=3", "text/css"), ("/x.webp#top", "image/webp"),
            ("/x.JPG", "image/jpeg"), ("/x.jpeg", "image/jpeg"), ("/m.mjs", "text/javascript"), ("/d.json", "application/json"),
            ("/f.woff2", "font/woff2"), ("/f.woff", "font/woff"), ("/v.m4v", "video/mp4"), ("/a.tar.gz", "application/octet-stream"),
            ("/i.svg", "image/svg+xml"), ("/i.avif", "image/avif"), ("/i.ico", "image/x-icon"), ("/s.mp3", "audio/mpeg"),
            ("/t.txt", "text/plain"), ("/x.pdf", "application/pdf"), ("/x.bin", "application/octet-stream"),
        ]
        for (path, want) in table {
            XCTAssertEqual(MIME.type(for: URL(string: "https://artificial-minds.org" + path)!), want, path)
        }
    }

    /// The numbers of the policy fit together: a dead network gives up on a file (both tries at the first-byte limit)
    /// before the reader gives up on the page; the progress line comes before that.
    func testPolicyNumbersFitTogether() {
        XCTAssertLessThanOrEqual(Double(FetchPolicy.retries + 1) * FetchPolicy.firstByteTimeout, FetchPolicy.giveUpAfter)
        XCTAssertLessThan(FetchPolicy.slowAfter, FetchPolicy.giveUpAfter)
        XCTAssertGreaterThan(FetchPolicy.slowAfter, 0)
        XCTAssertEqual(FetchPolicy.retries, 1)
        XCTAssertEqual(FetchPolicy.indexInterval, 600)
        XCTAssertEqual(FetchPolicy.newestCount, 3)
        XCTAssertLessThan(FetchPolicy.largePage, FetchPolicy.openedCap)
        XCTAssertEqual(HTTPRequest(url: URL(string: "https://artificial-minds.org/")!).timeout, FetchPolicy.firstByteTimeout)
        // Header names are read in lower case, whatever case the server used; the first of two spellings wins once.
        let h = HTTPResponse(status: 200, headers: ["ETag": "a", "Content-Type": "text/html"])
        XCTAssertEqual(h.headers["etag"], "a")
        XCTAssertEqual(h.headers["content-type"], "text/html")
    }

    /// The bundled manifest: entries without a name or hash and addresses that are not addresses are skipped; a
    /// missing or damaged manifest carries nothing.
    func testBundledManifestEdges() throws {
        let dir = tempDir()
        let m = """
        {"pages": {
          "https://artificial-minds.org/a/a.html": {"name": "a.html", "hash": "\(String(repeating: "a", count: 64))"},
          "https://www.artificial-minds.org/b/": {"name": "b.html", "hash": "\(String(repeating: "b", count: 64))"},
          "https://artificial-minds.org/c/c.html": {"name": "c.html"},
          "https://artificial-minds.org/d/d.html": {"hash": "\(String(repeating: "d", count: 64))"},
          "": {"name": "e.html", "hash": "e"}
        }}
        """
        try Data(m.utf8).write(to: dir.appendingPathComponent("manifest.json"))
        let got = BundledFile.manifest(in: dir)
        XCTAssertEqual(got["https://artificial-minds.org/a/a.html"]?.file.lastPathComponent, "a.html")
        XCTAssertEqual(got["https://artificial-minds.org/b/"]?.hash, String(repeating: "b", count: 64), "keyed by the address key")
        XCTAssertNil(got["https://artificial-minds.org/c/c.html"])
        XCTAssertNil(got["https://artificial-minds.org/d/d.html"])
        for text in ["", "{", "[]", "{\"pages\": []}", "{\"pages\": {\"x\": 5}}", "null"] {
            try Data(text.utf8).write(to: dir.appendingPathComponent("manifest.json"))
            XCTAssertEqual(BundledFile.manifest(in: dir), [:], text)
        }
        XCTAssertEqual(BundledFile.manifest(in: dir.appendingPathComponent("nowhere")), [:])
    }
}
