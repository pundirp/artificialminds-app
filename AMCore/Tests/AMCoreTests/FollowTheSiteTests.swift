import XCTest
@testable import AMCore

/// Version 1.0 follows the website from its first day (owner's decision, 17 December 2026): when the site publishes a
/// new or changed article, installed apps show it with no App Store update. These tests close the gaps the proof found
/// (SiteRefreshProofTests) and prove the safety rules, with the app's real bundled index and pages over a fake network.
/// No test here asks the live site anything.
final class FollowTheSiteTests: XCTestCase {
    typealias P = SiteRefreshProofTests
    static let address = IndexSync.address.absoluteString

    func app(_ net: FakeNetwork, bundle: [String: BundledFile] = P.bundle) async throws -> (IndexSync, Fetcher, FileStore) {
        let sync = IndexSync(client: net, folder: tempDir())
        let loaded = await sync.loadStored(starter: P.starterData)
        XCTAssertNotNil(loaded)
        let store = try FileStore(root: tempDir())
        return (sync, Fetcher(client: net, store: store, bundle: bundle), store)
    }

    /// One scheme handler's view: one IndexHashes kept across index updates, as the app's warm web views keep theirs.
    final class Handler: @unchecked Sendable {
        var hashes = IndexHashes()
        func open(_ url: URL, _ sync: IndexSync, _ fetcher: Fetcher) async throws -> Fetched {
            let index = await sync.current
            let h = hashes.expected(for: url, in: index)
            return try await fetcher.file(url, expected: h)
        }
    }

    static func bundled(_ url: URL) throws -> Data { try Data(contentsOf: XCTUnwrap(P.bundle[SiteURL.key(url)]).file) }

    static func edited(_ page: Data, _ words: String) -> Data {
        Data(String(decoding: page, as: UTF8.self).replacingOccurrences(of: "</body>", with: "<p>\(words)</p></body>").utf8)
    }

    func wait(_ hash: String, in store: FileStore) async {
        for _ in 0..<80 where !store.has(hash) { try? await Task.sleep(for: .milliseconds(50)) }
    }

    func settle() async { try? await Task.sleep(for: .milliseconds(400)) }

    // MARK: 1a. About and the privacy policy

    /// Schema 1.1's top-level `files` gives About and the privacy policy a hash, so they refresh like an essay: the
    /// app's copy at once, the new page behind it, the new page on the next open. The index update counts as news even
    /// though no piece changed, so the app puts it in front of the reader (and fetches the search words again).
    func testAboutAndPrivacyRefreshWhenTheIndexListsThem() async throws {
        let net = FakeNetwork()
        let (sync, fetcher, store) = try await app(net)
        let handler = Handler()
        // A first open with the shipped index: the app's own copies, with no request (the IndexHashes cache is warm).
        for u in [P.about, P.privacy] {
            let f = try await handler.open(u, sync, fetcher)
            XCTAssertEqual(f.provenance, .bundle)
        }
        let newAbout = Self.edited(try Self.bundled(P.about), "A changed About.")
        let newPrivacy = Self.edited(try Self.bundled(P.privacy), "A changed privacy policy.")
        await net.on(P.about.absoluteString, P.ok(newAbout))
        await net.on(P.privacy.absoluteString, P.ok(newPrivacy))
        await net.on(Self.address, P.ok(P.changed { top in
            top["schema"] = "1.1"
            top["files"] = [
                ["url": P.about.absoluteString, "hash": SHA256Hex.hash(newAbout), "bytes": newAbout.count],
                ["url": "privacy/privacy.html", "hash": SHA256Hex.hash(newPrivacy), "bytes": newPrivacy.count],
            ]
        }))
        let outcome = await sync.refresh(force: true)
        guard case .updated(let diff) = outcome else { return XCTFail("\(outcome)") }
        XCTAssertTrue(diff.otherChanged)
        XCTAssertEqual(diff.changed, []); XCTAssertEqual(diff.added, []); XCTAssertEqual(diff.removed, [])

        for (u, new) in [(P.about, newAbout), (P.privacy, newPrivacy)] {
            let first = try await handler.open(u, sync, fetcher)
            XCTAssertEqual(first.provenance, .staleStore, "\(u.lastPathComponent): the app's copy at once")
            await wait(SHA256Hex.hash(new), in: store)
            let second = try await handler.open(u, sync, fetcher)
            XCTAssertEqual(second.provenance, .store)
            XCTAssertEqual(second.data, new, "\(u.lastPathComponent): the new words on the next open")
        }
        // Offline from here on, the new words stay.
        await net.on(P.about.absoluteString, .failure(.offline))
        let offline = try await handler.open(P.about, sync, fetcher)
        XCTAssertEqual(offline.data, newAbout)
    }

    /// A version 1 file (no `files`) is still read, and a file with a broken `files` entry keeps the rest: the app
    /// accepts both, as the contract promises.
    func testAnIndexWithoutFilesOrWithABrokenEntryIsRead() throws {
        let plain = try IndexDecoder.decode(P.starterData)
        XCTAssertEqual(plain.files, [])
        let mixed = try IndexDecoder.decode(P.changed { top in
            top["schema"] = "1.1"
            top["files"] = [
                ["url": "https://example.org/about.html", "hash": String(repeating: "a", count: 64)],
                ["url": "about/about.html", "hash": "not a hash"],
                ["hash": String(repeating: "b", count: 64)],
                "design/fonts/fonts.css",
                ["url": "privacy/privacy.html", "hash": String(repeating: "C", count: 64), "bytes": 12],
            ]
        })
        XCTAssertEqual(mixed.files.map(\.url.path), ["/about/about.html", "/design/fonts/fonts.css", "/privacy/privacy.html"])
        XCTAssertEqual(mixed.files.map(\.hash), [nil, nil, String(repeating: "c", count: 64)])
        let table = IndexHashes.table(for: mixed)
        XCTAssertNil(table[SiteURL.key(P.about)], "a broken hash is no hash")
        XCTAssertEqual(table[SiteURL.key(P.privacy)], String(repeating: "c", count: 64))
    }

    /// Where `files` and a piece both name an address, the piece's hash is the one used.
    func testAPieceHashWinsOverTheSameAddressInFiles() throws {
        let index = try IndexDecoder.decode(P.changed { top in
            top["files"] = [["url": P.essay10.absoluteString, "hash": String(repeating: "d", count: 64)]]
        })
        let piece = try XCTUnwrap(index.pieces.first { $0.id == "10" }?.hash)
        XCTAssertEqual(IndexHashes.table(for: index)[SiteURL.key(P.essay10)], piece)
    }

    // MARK: 1b. A picture or fonts.css replaced under the same name

    /// Listed with its hash, a picture, fonts.css and a gallery picture (shown by the app's own screens, which now ask
    /// the same table) refresh: the old copy once, then the new one. Through a piece's `files` or the top-level `files`.
    /// A caption change alone also counts as news.
    func testPicturesAndFontsReplacedUnderTheSameNameRefreshWhenListed() async throws {
        let net = FakeNetwork()
        let (sync, fetcher, store) = try await app(net)
        let handler = Handler()
        let startIndex = await sync.current
        let start = try XCTUnwrap(startIndex)
        // The gallery's small pictures come with the app in Starter/files and are put in the store at first launch.
        let small = try XCTUnwrap(start.pictures.first?.smallFile)
        let shippedSmall = Data("the gallery picture as shipped".utf8)
        await fetcher.seed([(small, shippedSmall)])
        let newPicture = Data("a new picture under the old name".utf8)
        let newFonts = Data("@font-face { font-family: x; }".utf8)
        let newSmall = Data("a new gallery picture under the old name".utf8)
        await net.on(P.picture10.absoluteString, P.ok(newPicture))
        await net.on(P.fonts.absoluteString, P.ok(newFonts))
        await net.on(small.absoluteString, P.ok(newSmall))
        await net.on(Self.address, P.ok(P.changed { top in
            top["schema"] = "1.1"
            P.piece(&top, "10") { $0["files"] = [["url": P.picture10.absoluteString, "hash": SHA256Hex.hash(newPicture)]] }
            top["files"] = [["url": P.fonts.absoluteString, "hash": SHA256Hex.hash(newFonts)],
                            ["url": small.absoluteString, "hash": SHA256Hex.hash(newSmall)]]
        }))
        guard case .updated = await sync.refresh(force: true) else { return XCTFail() }
        for (u, new) in [(P.picture10, newPicture), (P.fonts, newFonts), (small, newSmall)] {
            let shipped = u == small ? shippedSmall : try Self.bundled(u)
            let first = try await handler.open(u, sync, fetcher)
            XCTAssertEqual(first.provenance, .staleStore); XCTAssertEqual(first.data, shipped)
            await wait(SHA256Hex.hash(new), in: store)
            let second = try await handler.open(u, sync, fetcher)
            XCTAssertEqual(second.data, new, "\(u.lastPathComponent) arrives on the next look")
        }

        // A caption changed, nothing else: news, so the gallery shows it without a relaunch.
        await net.on(Self.address, P.ok(P.changed { top in
            top["schema"] = "1.1"
            P.piece(&top, "10") { $0["files"] = [["url": P.picture10.absoluteString, "hash": SHA256Hex.hash(newPicture)]] }
            top["files"] = [["url": P.fonts.absoluteString, "hash": SHA256Hex.hash(newFonts)],
                            ["url": small.absoluteString, "hash": SHA256Hex.hash(newSmall)]]
            var pics = top["pictures"] as! [[String: Any]]
            pics[0]["note"] = "A changed caption."
            top["pictures"] = pics
        }))
        guard case .updated(let diff) = await sync.refresh(force: true) else { return XCTFail("a caption change is news") }
        XCTAssertTrue(diff.otherChanged)
        XCTAssertEqual(diff.picturesAdded, [])
        let captioned = await sync.current
        XCTAssertEqual(captioned?.pictures.first?.note, "A changed caption.")
    }

    // MARK: 1c. A new essay's first open with no connection

    /// A new essay arrives with the index, and the reader opens it with no connection: nothing of it is on the device,
    /// so the fetch fails as offline and the reader shows "This needs a connection." with Try again, a state already in
    /// the app (round 7). Online but not yet on the site (404): "This did not load.", also existing. No new words.
    func testANewEssayOpenedOfflineShowsAnExistingState() async throws {
        let net = FakeNetwork()
        let (sync, fetcher, _) = try await app(net)
        let essay = P.site("new-essay/new-essay.html")
        await net.on(Self.address, P.ok(P.changed { top in
            var pieces = top["pieces"] as! [[String: Any]]
            var e = pieces.first { $0["id"] as? String == "10" }!
            e["id"] = "11"; e["project"] = "11"; e["title"] = "A New Essay"; e["url"] = essay.absoluteString
            e["date"] = "2027-01-05"; e["hash"] = String(repeating: "e", count: 64); e["experiments"] = []; e["chapters"] = []
            pieces.append(e)
            top["pieces"] = pieces
        }))
        guard case .updated(let diff) = await sync.refresh(force: true) else { return XCTFail() }
        XCTAssertEqual(diff.added, ["11"])
        let handler = Handler()
        // No route for the page: the fake network answers as a device with no connection.
        do { _ = try await handler.open(essay, sync, fetcher); XCTFail("nothing of the new essay is on the device") } catch {
            XCTAssertEqual(error as? NetError, .offline)
            XCTAssertEqual(ReaderFailure.from(error, online: false), .needsConnection)
            XCTAssertEqual(ReaderFailure.from(error, online: true), .needsConnection)
            XCTAssertEqual(ReaderState.failed(ReaderFailure.from(error, online: false)).message, Words.needsConnection)
            XCTAssertEqual(Words.needsConnection, "This needs a connection.")
        }
        await net.on(essay.absoluteString, .success(HTTPResponse(status: 404)))
        do { _ = try await handler.open(essay, sync, fetcher); XCTFail("a page not yet on the site") } catch {
            XCTAssertEqual(ReaderFailure.from(error, online: true), .didNotLoad)
            XCTAssertEqual(ReaderState.failed(.didNotLoad).message, "This did not load.")
        }
    }

    // MARK: 1d. Safety: every installed copy follows app.json at once

    /// Every kind of bad file is refused, and the last good index stays: in memory, on disk, after a restart, and the
    /// ETag of the good copy is kept. The seven kinds of the proof (newer major, broken JSON, an HTML page with 200,
    /// another host, no live piece, a repeated id) and more: an empty answer, a truncated file, a JSON list, no schema,
    /// a half-built file that leaves out most pieces, one that withdraws most at once, and a 500 or 404 status.
    func testEveryBadIndexIsRefusedAndTheLastGoodOneStays() async throws {
        let net = FakeNetwork()
        let folder = tempDir()
        let sync = IndexSync(client: net, folder: folder)
        _ = await sync.loadStored(starter: P.starterData)
        // A good file first, so there is a kept copy with an ETag.
        let good = P.changed { top in P.piece(&top, "10") { $0["modified"] = "2027-01-02" } }
        await net.on(Self.address, P.ok(good, etag: "\"good\""))
        guard case .updated = await sync.refresh(force: true) else { return XCTFail() }
        let goodIndex = await sync.current
        let disk = folder.appendingPathComponent("index.json"), metaURL = folder.appendingPathComponent("index-meta.json")
        XCTAssertEqual(try Data(contentsOf: disk), good)

        let whole = String(decoding: good, as: UTF8.self)
        let pieces = (try JSONSerialization.jsonObject(with: good) as! [String: Any])["pieces"] as! [[String: Any]]
        let shown = pieces.filter { ($0["status"] as? String ?? "live") == "live" }.count
        let bad: [(String, Result<HTTPResponse, NetError>, RefreshOutcome)] = [
            ("empty", P.ok(Data()), .rejected(.notJSON)),
            ("truncated", P.ok(Data(whole.prefix(whole.count / 2).utf8)), .rejected(.notJSON)),
            ("cut at the last brace", P.ok(Data(whole.dropLast().utf8)), .rejected(.notJSON)),
            ("HTML error page with 200", P.ok(Data("<!DOCTYPE html><html><title>Site not found</title></html>".utf8)), .rejected(.notJSON)),
            ("a JSON list", P.ok(Data("[]".utf8)), .rejected(.notJSON)),
            ("no schema", P.ok(P.changed { $0["schema"] = nil }), .rejected(.missingSchema)),
            ("schema 2", P.ok(P.changed { $0["schema"] = 2 }), .rejected(.unsupportedSchema(2))),
            ("schema \"2.0\"", P.ok(P.changed { $0["schema"] = "2.0" }), .rejected(.unsupportedSchema(2))),
            ("another host", P.ok(P.changed { $0["site"] = "https://example.org/" }), .rejected(.wrongSite("https://example.org/"))),
            ("no live piece", P.ok(P.changed { top in top["pieces"] = (top["pieces"] as! [[String: Any]]).map { var p = $0; p["status"] = "held"; return p } }), .rejected(.noLivePieces)),
            ("a repeated id", P.ok(P.changed { top in var p = top["pieces"] as! [[String: Any]]; p.append(p[1]); top["pieces"] = p }), .rejected(.duplicatePieceID("2a"))),
            ("half-built: most pieces left out", P.ok(P.changed { top in top["pieces"] = Array((top["pieces"] as! [[String: Any]]).prefix(3)) }), .rejected(.tooManyRemoved(shown - 3))),
            ("most pieces withdrawn at once", P.ok(P.changed { top in top["pieces"] = (top["pieces"] as! [[String: Any]]).enumerated().map { var p = $1; if $0 > 1 { p["status"] = "withdrawn" }; return p } }), .rejected(.tooManyRemoved(shown - 2))),
            ("status 500", .success(HTTPResponse(status: 500, body: Data("oops".utf8))), .failed(.status(500))),
            ("status 404", .success(HTTPResponse(status: 404)), .failed(.status(404))),
            ("no connection", .failure(.offline), .failed(.offline)),
        ]
        let metaBefore = try Data(contentsOf: metaURL)
        let etagBefore = try JSONDecoder().decode(IndexSync.Meta.self, from: metaBefore).etag
        for (name, answer, expected) in bad {
            await net.on(Self.address, answer)
            let outcome = await sync.refresh(force: true)
            XCTAssertEqual(outcome, expected, name)
            let now = await sync.current
            XCTAssertEqual(now, goodIndex, "\(name): the index in front of the reader")
            XCTAssertEqual(try Data(contentsOf: disk), good, "\(name): the kept file")
            let etag = try JSONDecoder().decode(IndexSync.Meta.self, from: Data(contentsOf: metaURL)).etag
            XCTAssertEqual(etag, etagBefore, "\(name): the ETag of the good copy")
        }
        // After a restart, the good copy is the one loaded.
        let again = IndexSync(client: net, folder: folder)
        let reloaded = await again.loadStored(starter: P.starterData)
        XCTAssertEqual(reloaded, goodIndex)
        // Removing a few pieces at once is an ordinary edit and is read.
        await net.on(Self.address, P.ok(P.changed { top in
            top["pieces"] = (top["pieces"] as! [[String: Any]]).filter { !["4", "5"].contains($0["id"] as? String) }
        }))
        guard case .updated(let d) = await sync.refresh(force: true) else { return XCTFail("two pieces removed is an edit") }
        XCTAssertEqual(Set(d.removed), ["4", "5"])
    }

    /// The index names a newer page that is not yet live (the site answers 404 for it). Where the device has a copy
    /// (carried in the app, or kept), that copy shows and stays; only a page the app has never had shows the existing
    /// "This did not load." state.
    func testAPageNotYetLiveLeavesTheOldCopyInPlace() async throws {
        let net = FakeNetwork()
        let (sync, fetcher, store) = try await app(net)
        let handler = Handler()
        let kept = P.site("deep/kept-page.html")
        let keptBody = Data("<p>kept</p>".utf8)
        // A page not in the app, kept on the device from an earlier open.
        await net.on(kept.absoluteString, P.ok(keptBody))
        _ = try await fetcher.file(kept, expected: nil)
        let shipped = try Self.bundled(P.essay10)
        await net.on(Self.address, P.ok(P.changed { top in
            P.piece(&top, "10") { $0["hash"] = String(repeating: "1", count: 64) }
            top["files"] = [["url": kept.absoluteString, "hash": String(repeating: "2", count: 64)]]
        }))
        guard case .updated = await sync.refresh(force: true) else { return XCTFail() }
        for u in [P.essay10, kept] { await net.on(u.absoluteString, .success(HTTPResponse(status: 404))) }
        for _ in 0..<2 {
            let a = try await handler.open(P.essay10, sync, fetcher)
            XCTAssertEqual(a.provenance, .staleStore); XCTAssertEqual(a.data, shipped)
            let b = try await handler.open(kept, sync, fetcher)
            XCTAssertEqual(b.provenance, .staleStore); XCTAssertEqual(b.data, keptBody)
            await settle()
        }
        let ledger = await fetcher.currentLedger()
        XCTAssertEqual(ledger.files[SiteURL.key(kept)], SHA256Hex.hash(keptBody))
        XCTAssertNil(ledger.files[SiteURL.key(P.essay10)], "the app's own copy is never replaced by nothing")
        XCTAssertTrue(store.has(SHA256Hex.hash(keptBody)))
    }

    /// The site answers bytes that do not match the index (a stale cache, a page edited after app.json was built, a
    /// cut transfer). Where a good copy is on the device, the download is refused, the good copy stays in front of the
    /// reader and in the ledger, the wrong bytes are not kept, and the address is asked again later (here, at the next
    /// launch), when the right bytes arrive.
    func testAMismatchedDownloadNeverReplacesTheGoodCopy() async throws {
        let net = FakeNetwork()
        let ledgerURL = tempDir().appendingPathComponent("ledger.json")
        let store = try FileStore(root: tempDir())
        let sync = IndexSync(client: net, folder: tempDir())
        _ = await sync.loadStored(starter: P.starterData)
        var fetcher = Fetcher(client: net, store: store, ledgerURL: ledgerURL, bundle: P.bundle)
        let handler = Handler()
        let shipped = try Self.bundled(P.essay10)
        let newPage = Self.edited(shipped, "The right new words.")
        let h = SHA256Hex.hash(newPage)
        let cut = Data(newPage.prefix(newPage.count / 2))
        let other = Self.edited(shipped, "Words the index does not name.")
        // A page kept by address, not carried in the app.
        let kept = P.site("deep/kept-page.html")
        let keptBody = Data("<p>kept</p>".utf8), keptNew = Data("<p>kept, new</p>".utf8)
        await net.on(kept.absoluteString, P.ok(keptBody))
        _ = try await fetcher.file(kept, expected: nil)

        await net.on(Self.address, P.ok(P.changed { top in
            P.piece(&top, "10") { $0["hash"] = h }
            top["files"] = [["url": kept.absoluteString, "hash": SHA256Hex.hash(keptNew)]]
        }))
        guard case .updated = await sync.refresh(force: true) else { return XCTFail() }
        for (name, body) in [("a cut transfer", cut), ("other words", other)] {
            fetcher = Fetcher(client: net, store: store, ledger: Ledger.load(from: ledgerURL), ledgerURL: ledgerURL, bundle: P.bundle)
            let table = IndexHashes.table(for: await sync.current)
            for u in [P.essay10, kept] {
                await net.on(u.absoluteString, P.ok(body))
                await net.on(FetchPolicy.cacheBusting(u, hash: table[SiteURL.key(u)]!).absoluteString, P.ok(body))
            }
            let a = try await handler.open(P.essay10, sync, fetcher)
            XCTAssertEqual(a.data, shipped, name)
            let b = try await handler.open(kept, sync, fetcher)
            XCTAssertEqual(b.data, keptBody, name)
            await settle()
            XCTAssertFalse(store.has(SHA256Hex.hash(body)), "\(name): the wrong bytes are not kept")
            let ledger = await fetcher.currentLedger()
            XCTAssertNil(ledger.files[SiteURL.key(P.essay10)], name)
            XCTAssertEqual(ledger.files[SiteURL.key(kept)], SHA256Hex.hash(keptBody), name)
            let again = try await handler.open(P.essay10, sync, fetcher)
            XCTAssertEqual(again.data, shipped, "\(name): still the good copy")
        }
        // Later (a new launch), the site has the right bytes: they arrive.
        fetcher = Fetcher(client: net, store: store, ledger: Ledger.load(from: ledgerURL), ledgerURL: ledgerURL, bundle: P.bundle)
        await net.on(P.essay10.absoluteString, P.ok(newPage))
        await net.on(kept.absoluteString, P.ok(keptNew))
        _ = try await handler.open(P.essay10, sync, fetcher)
        _ = try await handler.open(kept, sync, fetcher)
        await wait(h, in: store); await wait(SHA256Hex.hash(keptNew), in: store)
        let newOpen = try await handler.open(P.essay10, sync, fetcher)
        XCTAssertEqual(newOpen.data, newPage)
        let keptOpen = try await handler.open(kept, sync, fetcher)
        XCTAssertEqual(keptOpen.data, keptNew)
    }

    /// A page the reader chose to keep (Keep for offline) stays on the device through an index update until its
    /// replacement is fully stored: a keep pass that cannot fetch the new copy (offline, a 404, a mismatch) drops
    /// nothing, and the old copy still opens offline. Once the new copy is stored, the old one goes.
    func testAKeptPageStaysUntilItsReplacementIsStored() async throws {
        let net = FakeNetwork()
        let ledgerURL = tempDir().appendingPathComponent("ledger.json")
        let store = try FileStore(root: tempDir())
        let sync = IndexSync(client: net, folder: tempDir())
        _ = await sync.loadStored(starter: P.starterData)
        // No bundle here: the kept copy lives in the store alone, as for a page that came after the build.
        let fetcher = Fetcher(client: net, store: store, ledgerURL: ledgerURL)
        let old = try Self.bundled(P.essay10)
        let oldHash = SHA256Hex.hash(old)
        await net.on(P.essay10.absoluteString, P.ok(old))
        await net.on(Self.address, P.ok(P.changed { top in P.piece(&top, "10") { $0["hash"] = oldHash } }))
        _ = await sync.refresh(force: true)
        await fetcher.updateLedger { $0.keep.insert(.essaysAndExperiments) }
        _ = try await fetcher.file(P.essay10, expected: oldHash)
        XCTAssertTrue(store.has(oldHash))

        let new = Self.edited(old, "Newer words.")
        let newHash = SHA256Hex.hash(new)
        await net.on(Self.address, P.ok(P.changed { top in P.piece(&top, "10") { $0["hash"] = newHash } }))
        guard case .updated = await sync.refresh(force: true) else { return XCTFail() }
        let current = await sync.current
        let index = try XCTUnwrap(current)

        let failures: [(String, Result<HTTPResponse, NetError>)] = [
            ("offline", .failure(.offline)), ("not yet live", .success(HTTPResponse(status: 404))), ("mismatch", P.ok(Self.edited(old, "x"))),
        ]
        for (i, (name, answer)) in failures.enumerated() {
            // Each pass is a later one: the fetcher asks again behind the kept copy only every 10 minutes, so a new
            // fetcher stands for a later launch.
            let f = i == 0 ? fetcher : Fetcher(client: net, store: store, ledger: Ledger.load(from: ledgerURL), ledgerURL: ledgerURL)
            await net.on(P.essay10.absoluteString, answer)
            await net.on(FetchPolicy.cacheBusting(P.essay10, hash: newHash).absoluteString, answer)
            let (ledger, _) = await f.ledgerForKeeping()
            let plan = OfflinePolicy.plan(index: index, ledger: ledger, stored: store.allHashes())
            XCTAssertFalse(plan.drop.contains(oldHash), "\(name): the plan keeps the old copy")
            XCTAssertTrue(plan.prefetch.contains { $0.hash == newHash }, "\(name): and asks for the new one")
            for w in plan.prefetch where w.hash == newHash { _ = try? await f.file(w.url, expected: w.hash) }
            await settle()
            await KeepPass.finish(plan, index: index, alwaysExtra: [], fetcher: f, store: store)
            XCTAssertTrue(store.has(oldHash), "\(name): the kept page is still on the device")
            await net.on(P.essay10.absoluteString, .failure(.offline))
            let open = try await f.file(P.essay10, expected: newHash)
            XCTAssertEqual(open.data, old, "\(name): and still opens offline")
        }
        // The new copy arrives whole: now the old one may go.
        await net.on(P.essay10.absoluteString, P.ok(new))
        let late = Fetcher(client: net, store: store, ledger: Ledger.load(from: ledgerURL), ledgerURL: ledgerURL)
        let (ledger, _) = await late.ledgerForKeeping()
        let plan = OfflinePolicy.plan(index: index, ledger: ledger, stored: store.allHashes())
        for w in plan.prefetch where w.hash == newHash { _ = try? await late.file(w.url, expected: w.hash) }
        await wait(newHash, in: store)
        XCTAssertTrue(store.has(newHash))
        let (after, _) = await late.ledgerForKeeping()
        let plan2 = OfflinePolicy.plan(index: index, ledger: after, stored: store.allHashes())
        await KeepPass.finish(plan2, index: index, alwaysExtra: [], fetcher: late, store: store)
        XCTAssertFalse(store.has(oldHash), "replaced only once the new copy is stored")
        let open = try await late.file(P.essay10, expected: newHash)
        XCTAssertEqual(open.data, new)
    }
}

/// The check the website's publish step runs with the app's own code (SiteCheck, am-index-check).
final class SiteCheckTests: XCTestCase {
    typealias P = SiteRefreshProofTests

    /// The shipped index without the gallery's hashes (its pages are not in Pages/: the app draws the gallery itself).
    static func index(_ change: (inout [String: Any]) -> Void = { _ in }) -> Data {
        P.changed { top in
            P.piece(&top, "1") { $0["hash"] = nil; $0["gallery"] = nil }
            change(&top)
        }
    }

    static func read(_ extra: [URL: Data] = [:]) -> (URL) -> Data? {
        { url in
            if let d = extra[url] { return d }
            return P.bundle[SiteURL.key(url)].flatMap { try? Data(contentsOf: $0.file) }
        }
    }

    func testTheShippedSiteIsClean() {
        let r = SiteCheck.run(index: Self.index(), previous: Self.index(), read: Self.read())
        XCTAssertEqual(r.failures, [])
        XCTAssertTrue(r.notes.contains("no change an installed app would see"), "\(r.notes)")
    }

    func testEachFaultStopsThePublish() {
        let edited = Data("<p>edited after app.json was built</p>".utf8)
        // A page changed after app.json was built.
        var r = SiteCheck.run(index: Self.index(), read: Self.read([P.essay10: edited]))
        XCTAssertTrue(r.failures.contains { $0.contains("same-camera-new-lens.html: hash") }, "\(r.failures)")
        XCTAssertTrue(r.failures.contains { $0.contains("bytes listed") }, "\(r.failures)")
        // A page named in app.json that is not published yet.
        let new = P.site("new-essay/new-essay.html")
        r = SiteCheck.run(index: Self.index { top in
            var pieces = top["pieces"] as! [[String: Any]]
            var e = pieces.first { $0["id"] as? String == "10" }!
            e["id"] = "11"; e["url"] = new.absoluteString; e["hash"] = nil; e["bytes"] = nil
            pieces.append(e); top["pieces"] = pieces
        }, read: Self.read())
        XCTAssertTrue(r.failures.contains { $0.contains("new-essay.html is not in the published folder") }, "\(r.failures)")
        // A wrong hash in the top-level files.
        r = SiteCheck.run(index: Self.index { $0["files"] = [["url": P.about.absoluteString, "hash": String(repeating: "0", count: 64)]] }, read: Self.read())
        XCTAssertTrue(r.failures.contains { $0.contains("about.html: hash") }, "\(r.failures)")
        // A file installed apps refuse, and one that removes most pieces at once.
        r = SiteCheck.run(index: Data("<!DOCTYPE html>".utf8), read: Self.read())
        XCTAssertEqual(r.failures, ["the app refuses this app.json: notJSON"])
        r = SiteCheck.run(index: Self.index { top in top["pieces"] = Array((top["pieces"] as! [[String: Any]]).prefix(4)) },
                          previous: P.starterData, read: Self.read())
        XCTAssertTrue(r.failures.contains { $0.contains("tooManyRemoved") }, "\(r.failures)")
        // A piece the app skips (no title) is a fault: it would vanish from every installed app.
        r = SiteCheck.run(index: Self.index { P.piece(&$0, "5") { $0["title"] = nil } }, read: Self.read())
        XCTAssertTrue(r.failures.contains { $0.contains("skipped by the app") }, "\(r.failures)")
    }
}
