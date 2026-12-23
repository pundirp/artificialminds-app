import XCTest
@testable import AMCore

/// What a change on the website does to an installed app, proven with the app's real bundled index (Starter/app.json)
/// and its real bundled pages (Pages/manifest.json), over a fake network. No test here asks the live site anything.
///
/// Two worlds:
/// - today: the site serves no /app.json (a 404). Every page and picture then comes from the copy in the app.
/// - later: the site publishes /app.json (Contract/app-json-v1.md). The same code then follows the site.
final class SiteRefreshProofTests: XCTestCase {
    static let repo = StarterTests.starter.deletingLastPathComponent()
    static let indexAddress = IndexSync.address.absoluteString

    static var starterData: Data { try! Data(contentsOf: StarterTests.starter.appendingPathComponent("app.json")) }
    static var bundle: [String: BundledFile] { BundledFile.manifest(in: repo.appendingPathComponent("Pages")) }

    static func site(_ path: String) -> URL { URL(string: "https://artificial-minds.org/" + path)! }
    static let essay10 = site("lora-fine-tuning/same-camera-new-lens.html")
    static let picture10 = site("lora-fine-tuning/lora-art/attention-hero.webp")
    static let fonts = site("design/fonts/fonts.css")
    static let privacy = site("privacy/privacy.html")
    static let about = site("about/about.html")

    /// The shipped index with a change made to it, as the website would publish it.
    static func changed(_ change: (inout [String: Any]) -> Void) -> Data {
        var top = try! JSONSerialization.jsonObject(with: starterData) as! [String: Any]
        change(&top)
        return try! JSONSerialization.data(withJSONObject: top)
    }

    static func piece(_ top: inout [String: Any], _ id: String, _ change: (inout [String: Any]) -> Void) {
        var pieces = top["pieces"] as! [[String: Any]]
        let i = pieces.firstIndex { $0["id"] as? String == id }!
        change(&pieces[i])
        top["pieces"] = pieces
    }

    static func ok(_ body: Data, etag: String? = nil) -> Result<HTTPResponse, NetError> {
        .success(HTTPResponse(status: 200, headers: etag.map { ["ETag": $0] } ?? [:], body: body))
    }

    func requests(_ net: FakeNetwork, to url: URL) async -> Int {
        await net.requests().filter { $0.url.absoluteString == url.absoluteString }.count
    }

    /// The app's start: the starter index loaded, a fetcher over the bundled pages.
    func app(_ net: FakeNetwork) async throws -> (IndexSync, Fetcher, FileStore) {
        let sync = IndexSync(client: net, folder: tempDir())
        let loaded = await sync.loadStored(starter: Self.starterData)
        XCTAssertNotNil(loaded)
        let store = try FileStore(root: tempDir())
        let fetcher = Fetcher(client: net, store: store, bundle: Self.bundle)
        return (sync, fetcher, store)
    }

    /// What the scheme handler does for one address: the hash the current index gives, then the fetcher.
    func open(_ url: URL, _ sync: IndexSync, _ fetcher: Fetcher) async throws -> Fetched {
        let index = await sync.current
        var hashes = IndexHashes()
        return try await fetcher.file(url, expected: hashes.expected(for: url, in: index))
    }

    func currentIndex(_ sync: IndexSync) async throws -> ContentIndex {
        let c = await sync.current
        return try XCTUnwrap(c)
    }

    /// Waits for the check the fetcher runs behind a copy it served at once.
    func waitUntilStored(_ hash: String, in store: FileStore) async {
        for _ in 0..<60 where !store.has(hash) { try? await Task.sleep(for: .milliseconds(50)) }
    }

    // MARK: Today: no app.json on the site

    /// Today's site has no /app.json. The app keeps the index it ships with, and every page, picture, style sheet,
    /// About and Privacy come from the app's own copy, with no request to the site, even when the site has changed them.
    func testTodayNoWebsiteChangeReachesTheApp() async throws {
        let net = FakeNetwork()
        let (sync, fetcher, _) = try await app(net)
        await net.on(Self.indexAddress, .success(HTTPResponse(status: 404)))

        // Launch (forced), then a return to the app more than ten minutes later: a 404 each time, nothing replaced.
        let t0 = Date(timeIntervalSince1970: 1_900_000_000)
        let first = await sync.refresh(now: t0, force: true)
        XCTAssertEqual(first, .failed(.status(404)))
        let later = await sync.refresh(now: t0.addingTimeInterval(700))
        XCTAssertEqual(later, .failed(.status(404)))
        let fromStarter = await sync.fromStarter
        XCTAssertTrue(fromStarter, "the index stays the one shipped in the app")
        let shipped = try IndexDecoder.decode(Self.starterData)
        let current = await sync.current
        XCTAssertEqual(current, shipped)

        // The site now has other words on every page, another picture and another style sheet under the same names.
        let edited = Data("<html><body><p>Words changed on the website.</p></body></html>".utf8)
        // Every essay and experiment page. The gallery's piece opens the app's own Gallery tab, never its web page.
        var addresses = shipped.pieces.filter { $0.status.isShown && $0.kind != .gallery }.map(\.url)
        XCTAssertEqual(addresses.count, 16)
        addresses += [Self.picture10, Self.fonts, Self.privacy, Self.about]
        for u in addresses { await net.on(u.absoluteString, Self.ok(u == Self.picture10 ? ImageFixtures.webP : edited)) }

        for u in addresses {
            let f = try await open(u, sync, fetcher)
            XCTAssertEqual(f.provenance, .bundle, "\(u.lastPathComponent) comes from the app's own copy")
            if u == Self.picture10 { XCTAssertNotEqual(f.data, ImageFixtures.webP) }
            XCTAssertNotEqual(f.data, edited, "\(u.lastPathComponent) shows the words of the build")
        }
        for u in addresses {
            let n = await requests(net, to: u)
            XCTAssertEqual(n, 0, "\(u.lastPathComponent) was asked of the site")
        }
    }

    // MARK: Later: the site publishes app.json

    /// (a) A word changed in an essay: the index gives the page a new hash. The first open shows the app's copy at once
    /// and fetches the new page behind it; the next open shows the new words.
    func testAChangedEssayArrivesOnTheNextOpen() async throws {
        let net = FakeNetwork()
        let (sync, fetcher, store) = try await app(net)
        let shippedPage = try Data(contentsOf: Self.bundle[SiteURL.key(Self.essay10)]!.file)
        let newPage = Data(String(decoding: shippedPage, as: UTF8.self).replacingOccurrences(of: "</body>", with: "<p>A new sentence.</p></body>").utf8)
        let newHash = SHA256Hex.hash(newPage)
        XCTAssertNotEqual(newPage, shippedPage)

        await net.on(Self.indexAddress, Self.ok(Self.changed { Self.piece(&$0, "10") { $0["hash"] = newHash; $0["bytes"] = newPage.count } }, etag: "\"v2\""))
        await net.on(Self.essay10.absoluteString, Self.ok(newPage))
        let outcome = await sync.refresh(force: true)
        guard case .updated(let diff) = outcome else { return XCTFail("\(outcome)") }
        XCTAssertEqual(diff.changed, ["10"])
        XCTAssertEqual(diff.added, []); XCTAssertEqual(diff.removed, [])

        let first = try await open(Self.essay10, sync, fetcher)
        XCTAssertEqual(first.provenance, .staleStore, "the copy in the app shows at once")
        XCTAssertEqual(first.data, shippedPage)
        await waitUntilStored(newHash, in: store)
        let second = try await open(Self.essay10, sync, fetcher)
        XCTAssertEqual(second.provenance, .store)
        XCTAssertEqual(second.data, newPage, "the next open shows the new words")
        let n = await requests(net, to: Self.essay10)
        XCTAssertEqual(n, 1)

        // Offline from here on, the new words stay.
        await net.on(Self.essay10.absoluteString, .failure(.offline))
        let offline = try await open(Self.essay10, sync, fetcher)
        XCTAssertEqual(offline.data, newPage)
    }

    /// (b) and (c) A picture or a shared style sheet replaced under the same name. The index lists no hash for the
    /// files a page loads, so the app's copy answers for good, even after the page itself changed. Only when the index
    /// lists the file with its hash (the contract's `files`) does the new one arrive.
    func testAPictureReplacedUnderTheSameNameNeedsTheIndexToListIt() async throws {
        let net = FakeNetwork()
        let (sync, fetcher, store) = try await app(net)
        let shippedPicture = try Data(contentsOf: Self.bundle[SiteURL.key(Self.picture10)]!.file)
        let newPicture = ImageFixtures.webP
        XCTAssertNotEqual(newPicture, shippedPicture)
        let newFonts = Data("@font-face { font-family: x; }".utf8)
        await net.on(Self.picture10.absoluteString, Self.ok(newPicture))
        await net.on(Self.fonts.absoluteString, Self.ok(newFonts))

        // The page was edited too (new hash), the index names no files.
        await net.on(Self.indexAddress, Self.ok(Self.changed { Self.piece(&$0, "10") { $0["hash"] = String(repeating: "a", count: 64) } }))
        _ = await sync.refresh(force: true)
        for _ in 0..<2 {
            let pic = try await open(Self.picture10, sync, fetcher)
            XCTAssertEqual(pic.provenance, .bundle); XCTAssertEqual(pic.data, shippedPicture)
            let css = try await open(Self.fonts, sync, fetcher)
            XCTAssertEqual(css.provenance, .bundle)
        }
        var n = await requests(net, to: Self.picture10)
        XCTAssertEqual(n, 0, "a picture with no hash in the index is never asked again")

        // The index lists the picture with its new hash: the old one shows once, the new one after.
        let h = SHA256Hex.hash(newPicture)
        await net.on(Self.indexAddress, Self.ok(Self.changed { Self.piece(&$0, "10") {
            $0["hash"] = String(repeating: "b", count: 64)
            $0["files"] = [["url": Self.picture10.absoluteString, "hash": h, "bytes": newPicture.count]]
        } }))
        _ = await sync.refresh(force: true)
        let first = try await open(Self.picture10, sync, fetcher)
        XCTAssertEqual(first.provenance, .staleStore); XCTAssertEqual(first.data, shippedPicture)
        await waitUntilStored(h, in: store)
        let second = try await open(Self.picture10, sync, fetcher)
        XCTAssertEqual(second.provenance, .store)
        XCTAssertEqual(second.data, newPicture)
        n = await requests(net, to: Self.picture10)
        XCTAssertEqual(n, 1)
    }

    /// (d) and (e) A new essay with a new experiment: Home's card, Latest, the Experiments tab and the page itself,
    /// all from the index and the network, with nothing compiled into the app.
    func testANewEssayAndItsExperimentAppear() async throws {
        let net = FakeNetwork()
        let (sync, fetcher, _) = try await app(net)
        let page = Data("<html><body><h1>A New Essay</h1></body></html>".utf8)
        let xpage = Data("<html><body><h1>A New Experiment</h1></body></html>".utf8)
        let essay = Self.site("new-essay/new-essay.html"), exp = Self.site("new-essay/x01.html")
        let drawing = Self.site("img/menu/p13.webp")   // the site names drawings by number; the app holds 1 to 12
        await net.on(Self.indexAddress, Self.ok(Self.changed { top in
            var pieces = top["pieces"] as! [[String: Any]]
            var e = pieces.first { $0["id"] as? String == "10" }!
            e["id"] = "11"; e["project"] = "11"; e["title"] = "A New Essay"; e["url"] = essay.absoluteString
            e["date"] = "2027-01-05"; e["modified"] = "2027-01-05"; e["hash"] = SHA256Hex.hash(page); e["bytes"] = page.count
            e["experiments"] = ["new-x"]; e["chapters"] = []
            var x = pieces.first { $0["kind"] as? String == "experiment" }!
            x["id"] = "new-x"; x["project"] = "11"; x["partOf"] = "11"; x["title"] = "A New Experiment"
            x["url"] = exp.absoluteString; x["hash"] = SHA256Hex.hash(xpage); x["date"] = "2027-01-05"
            pieces.append(e); pieces.append(x)
            top["pieces"] = pieces
        }))
        await net.on(essay.absoluteString, Self.ok(page))
        await net.on(exp.absoluteString, Self.ok(xpage))
        await net.on(drawing.absoluteString, Self.ok(ImageFixtures.webP))

        let outcome = await sync.refresh(force: true)
        guard case .updated(let diff) = outcome else { return XCTFail("\(outcome)") }
        XCTAssertEqual(Set(diff.added), ["11", "new-x"])
        let index = try await currentIndex(sync)
        XCTAssertEqual(HomeList.cards(index).last?.piece.id, "11", "a card on Home")
        let latest = LatestList.sections(index, lastVisit: nil).flatMap(\.rows).map(\.piece.id)
        XCTAssertEqual(latest.first, "11", "first in Latest")
        let groups = ExperimentList.groups(index)
        XCTAssertEqual(groups.first { $0.essay?.id == "11" }?.experiments.map(\.id), ["new-x"], "on the Experiments tab")
        XCTAssertEqual(LinkRouter(index: index).route(essay), .reader(pieceID: "11", fragment: nil))

        let p = try await open(essay, sync, fetcher)
        XCTAssertEqual(p.provenance, .network); XCTAssertEqual(p.data, page)
        let x = try await open(exp, sync, fetcher)
        XCTAssertEqual(x.provenance, .network)
        let d = try await open(drawing, sync, fetcher)
        XCTAssertEqual(d.provenance, .network, "the card's drawing comes from the site")
        XCTAssertEqual(d.data, ImageFixtures.webP)

        // Opened once, it stays readable offline.
        await net.on(essay.absoluteString, .failure(.offline))
        let again = try await open(essay, sync, fetcher)
        XCTAssertEqual(again.data, page)
    }

    /// (f) An essay moved to a new address, with the old one in `moved`: old links and kept places follow it. The app's
    /// own copy is filed under the old address, so the first open at the new address needs the network.
    func testARenamedEssayFollowsItsMoveButNeedsTheNetworkOnce() async throws {
        let net = FakeNetwork()
        let (sync, fetcher, _) = try await app(net)
        let shippedPage = try Data(contentsOf: Self.bundle[SiteURL.key(Self.essay10)]!.file)
        let moved = Self.site("lora-fine-tuning/a-new-name.html")
        await net.on(Self.indexAddress, Self.ok(Self.changed { top in
            Self.piece(&top, "10") { $0["url"] = moved.absoluteString }
            top["moved"] = [["old": Self.essay10.absoluteString, "new": moved.absoluteString]]
        }))
        _ = await sync.refresh(force: true)
        let index = try await currentIndex(sync)
        XCTAssertEqual(LinkRouter(index: index).route(Self.essay10), .reader(pieceID: "10", fragment: nil))

        await net.on(moved.absoluteString, .failure(.offline))
        do { _ = try await open(moved, sync, fetcher); XCTFail("offline, the moved page has no copy under its new address") }
        catch { XCTAssertEqual(error as? NetError, .offline) }
        await net.on(moved.absoluteString, Self.ok(shippedPage))
        let online = try await open(moved, sync, fetcher)
        XCTAssertEqual(online.provenance, .network)
    }

    /// (g) An essay removed: marked withdrawn it leaves Home and Latest and its links say so; dropped from the list
    /// altogether it also leaves the app, and a link to it goes to Safari.
    func testARemovedEssayLeavesTheApp() async throws {
        let net = FakeNetwork()
        let (sync, _, _) = try await app(net)
        let url4 = try XCTUnwrap(try IndexDecoder.decode(Self.starterData).pieces.first { $0.id == "4" }?.url)

        await net.on(Self.indexAddress, Self.ok(Self.changed { Self.piece(&$0, "4") { $0["status"] = "withdrawn" } }))
        guard case .updated(let diff) = await sync.refresh(force: true) else { return XCTFail() }
        XCTAssertEqual(diff.removed, ["4"])
        var index = try await currentIndex(sync)
        XCTAssertFalse(HomeList.cards(index).contains { $0.piece.id == "4" })
        XCTAssertFalse(LatestList.sections(index, lastVisit: nil).flatMap(\.rows).contains { $0.piece.id == "4" })
        guard case .withdrawn = LinkRouter(index: index).route(url4) else { return XCTFail("a link to it says it was withdrawn") }

        await net.on(Self.indexAddress, Self.ok(Self.changed { top in
            top["pieces"] = (top["pieces"] as! [[String: Any]]).filter { $0["id"] as? String != "4" }
        }))
        _ = await sync.refresh(force: true)
        index = try await currentIndex(sync)
        XCTAssertNil(index.pieces.first { $0.id == "4" })
        XCTAssertEqual(LinkRouter(index: index).route(url4), .outside(url4))
    }

    /// (h) A new picture and a new caption in the gallery arrive with the index; the widget reads the same kept index.
    func testANewGalleryPictureAndCaption() async throws {
        let net = FakeNetwork()
        let (sync, _, _) = try await app(net)
        await net.on(Self.indexAddress, Self.ok(Self.changed { top in
            var pics = top["pictures"] as! [[String: Any]]
            pics[0]["note"] = "A new caption."
            var p = pics[0]; p["id"] = "a-new-picture"; p["title"] = "A New Picture"
            pics.append(p)
            top["pictures"] = pics
        }))
        guard case .updated(let diff) = await sync.refresh(force: true) else { return XCTFail() }
        XCTAssertEqual(diff.picturesAdded, ["a-new-picture"])
        XCTAssertTrue(diff.rotationChanged, "today's picture is worked out again")
        let index = try await currentIndex(sync)
        XCTAssertEqual(index.pictures.first?.note, "A new caption.")
        XCTAssertEqual(index.pictures.last?.id, "a-new-picture")
    }

    /// A file the app does not understand never replaces the index it has: a newer major schema, broken JSON, an HTML
    /// page answered with 200, another host, no live piece, two pieces with one id. A minor schema with fields the app
    /// does not know is read.
    func testAnIndexTheAppDoesNotUnderstandChangesNothing() async throws {
        let net = FakeNetwork()
        let (sync, _, _) = try await app(net)
        let before = await sync.current
        let bad: [(Data, IndexError)] = [
            (Self.changed { $0["schema"] = 2 }, .unsupportedSchema(2)),
            (Self.changed { $0["schema"] = "2.0" }, .unsupportedSchema(2)),
            (Data("{\"schema\":1,\"pie".utf8), .notJSON),
            (Data("<!DOCTYPE html><title>Page not found</title>".utf8), .notJSON),
            (Self.changed { $0["site"] = "https://example.org/" }, .wrongSite("https://example.org/")),
            (Self.changed { top in top["pieces"] = (top["pieces"] as! [[String: Any]]).map { var p = $0; p["status"] = "held"; return p } }, .noLivePieces),
            (Self.changed { top in var p = top["pieces"] as! [[String: Any]]; p.append(p[1]); top["pieces"] = p }, .duplicatePieceID("2a")),
        ]
        for (body, error) in bad {
            await net.on(Self.indexAddress, Self.ok(body))
            let outcome = await sync.refresh(force: true)
            XCTAssertEqual(outcome, .rejected(error))
            let now = await sync.current
            XCTAssertEqual(now, before)
        }
        await net.on(Self.indexAddress, Self.ok(Self.changed { $0["schema"] = "1.4"; $0["future"] = ["anything": [1, 2]] }))
        let read = await sync.refresh(force: true)
        if case .rejected = read { XCTFail("a minor schema with new fields is read") }
        let fromStarter = await sync.fromStarter
        XCTAssertFalse(fromStarter)
    }
}
