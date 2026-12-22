import XCTest
@testable import AMCore
import struct AMCore.Picture

/// Links, the gallery grid, the message form and the fetcher at their edges: what a pasted link, an odd picture size,
/// a stray character in a form or a half-broken network can do.
final class LinkEdgeTests: XCTestCase {
    let router = LinkRouter(index: Fixture.index)
    func u(_ s: String) -> URL { URL(string: s)! }
    let law = "https://artificial-minds.org/artificial-minds-and-the-law/artificial-minds-and-the-law.html"

    /// The host in capitals, www, http, a port, a user name and the amsite twin all lead to the same essay.
    func testSpellingsOfTheSiteAddressLeadToTheSameEssay() {
        let want = Route.reader(pieceID: "2b", fragment: nil)
        for s in ["https://ARTIFICIAL-MINDS.ORG/artificial-minds-and-the-law/artificial-minds-and-the-law.html",
                  "https://www.artificial-minds.org/artificial-minds-and-the-law/artificial-minds-and-the-law.html",
                  "http://artificial-minds.org/artificial-minds-and-the-law/artificial-minds-and-the-law.html",
                  "https://artificial-minds.org:443/artificial-minds-and-the-law/artificial-minds-and-the-law.html",
                  "amsite://artificial-minds.org/artificial-minds-and-the-law/artificial-minds-and-the-law.html",
                  law + "?utm_source=newsletter", law + "#"] {
            XCTAssertEqual(router.route(u(s)), want, s)
        }
    }

    /// Look-alike hosts are other sites and go to Safari.
    func testLookAlikeHostsAreOutside() {
        for s in ["https://artificial-minds.org.evil.example/x.html", "https://artificial-minds.org@evil.example/x.html",
                  "https://evil-artificial-minds.org/x.html", "https://artificialminds.org/", "https://xn--artificial-minds-org.example/"] {
            XCTAssertEqual(router.route(u(s)), .outside(u(s)), s)
            XCTAssertFalse(SiteURL.isOwn(u(s)), s)
        }
    }

    /// The website's search form sends spaces as "+" in ?q= (a form GET), as it does in #q=.
    func testSearchAddressesDecodePlusAndPercent() {
        let base = "https://artificial-minds.org/site-map/site-map.html"
        XCTAssertEqual(router.route(u(base + "#q=still+point")), .search(query: "still point"))
        XCTAssertEqual(router.route(u(base + "?q=still+point")), .search(query: "still point"), "?q= keeps the + of a form")
        XCTAssertEqual(router.route(u(base + "?q=still%20point")), .search(query: "still point"))
        XCTAssertEqual(router.route(u(base + "#q=caf%C3%A9")), .search(query: "café"))
        XCTAssertEqual(router.route(u(base + "?q=")), .search(query: ""))
        XCTAssertEqual(router.route(u(base)), .search(query: nil))
    }

    /// A broken percent sign in a shared search link still opens search with the words as typed.
    func testBrokenPercentInSearchLinkKeepsTheWords() {
        let base = "https://artificial-minds.org/site-map/site-map.html"
        XCTAssertEqual(router.route(u(base + "#q=100%")), .search(query: "100%"), "#q=100% lost its query")
        XCTAssertEqual(router.route(u(base + "#q=50%25+off")), .search(query: "50% off"))
    }

    func testOddSchemesAndShapes() {
        XCTAssertEqual(router.route(u("data:text/html,hi")), .ignore)
        XCTAssertEqual(router.route(u("about:blank")), .ignore)
        XCTAssertEqual(router.route(u("file:///etc/passwd")), .ignore)
        XCTAssertEqual(router.route(u("tel:+15551234567")), .outside(u("tel:+15551234567")))
        XCTAssertEqual(router.route(u("itms-apps://apps.apple.com/app/id1")), .outside(u("itms-apps://apps.apple.com/app/id1")))
        XCTAssertEqual(router.route(u("amsite://www.artificial-minds.org/")), .home)
        XCTAssertEqual(router.route(u("https://artificial-minds.org")), .home)
        XCTAssertEqual(router.route(u("https://artificial-minds.org/index.html#top")), .home)
        // Dot segments must not reach a page by a back door, or crash.
        _ = router.route(u("https://artificial-minds.org/../../artificial-minds-and-the-law/artificial-minds-and-the-law.html"))
        _ = router.route(u("https://artificial-minds.org/%2e%2e/%2e%2e/etc/passwd"))
        // A very long link.
        let long = u("https://artificial-minds.org/" + String(repeating: "a/", count: 4000) + "x.html#" + String(repeating: "f", count: 4000))
        XCTAssertEqual(router.route(long), .outside(SiteURL.canonical(long)))
    }

    /// A fragment that itself holds "#" or text directives stays whole.
    func testFragmentsWithDirectives() {
        guard case .reader("2b", let f?) = router.route(u(law + "#:~:text=machine-,can%20write")) else { return XCTFail("text link") }
        XCTAssertTrue(f.hasPrefix(":~:text=machine-,can"), f)
        XCTAssertEqual(router.route(u("https://artificial-minds.org/stillpoint/collection.html#no-such-picture")), .gallery)
        XCTAssertEqual(router.route(u("https://artificial-minds.org/stillpoint/collection.html#%65ight-hundred-years-on-one-stone")),
                       .picture(id: "eight-hundred-years-on-one-stone"))
    }

    /// A loop in the site's list of moves ends, and a chain of moves is followed to its end.
    func testMoveLoopsEnd() throws {
        let data = Fixture.appJSON { top in
            top["moved"] = [["old": "/a/a.html", "new": "/b/b.html"], ["old": "/b/b.html", "new": "/a/a.html"],
                            ["old": "/c/c.html", "new": "/d/d.html"],
                            ["old": "/d/d.html", "new": "/artificial-minds-and-the-law/artificial-minds-and-the-law.html"]]
        }
        let r = LinkRouter(index: try IndexDecoder.decode(data))
        XCTAssertEqual(r.route(u("https://artificial-minds.org/a/a.html")), .outside(u("https://artificial-minds.org/a/a.html")))
        XCTAssertEqual(r.route(u("https://artificial-minds.org/c/c.html")), .reader(pieceID: "2b", fragment: nil))
    }
}

final class GalleryGridEdgeTests: XCTestCase {
    func pic(_ id: String, _ w: Int, _ h: Int) -> Picture {
        var p = Fixture.index.pictures[0]
        p.id = id; p.width = w; p.height = h
        return p
    }

    /// Rows always have a usable height: finite, not negative, whatever sizes a damaged index gives.
    func testRowHeightsStayUsable() {
        let odd = [pic("a", 0, 0), pic("b", -800, 600), pic("c", 800, -600), pic("d", 1, 100_000), pic("e", 100_000, 1),
                   pic("f", 800, 600), pic("g", -600, 600), pic("h", 600, 600)]
        for width in [0.0, 1, 320, 390, 744, 1024, 1366, 4000] {
            for r in GalleryGrid.rows(odd, width: width) {
                XCTAssertTrue(r.height.isFinite && r.height >= 0, "width \(width): row \(r.pictureIDs) height \(r.height)")
            }
        }
        // A picture with a negative width inside an otherwise good row must not get a negative width on screen.
        for r in GalleryGrid.rows([pic("n", -300, 600), pic("p", 1200, 600)], width: 390) {
            for id in r.pictureIDs {
                let a = [pic("n", -300, 600), pic("p", 1200, 600)].first { $0.id == id }!.aspect
                XCTAssertGreaterThanOrEqual(r.height * a, 0, "picture \(id) drawn \(r.height * a) wide")
            }
        }
        XCTAssertEqual(GalleryGrid.rows([], width: 390), [])
        XCTAssertEqual(GalleryGrid.rows(odd, width: 390).flatMap(\.pictureIDs), odd.map(\.id), "every picture once, in order")
    }

    /// A last row of one picture joins the row before it; that joined row keeps a usable height too, even at a
    /// width narrower than its gaps, and even when the lone picture has a damaged (negative) width.
    func testJoinedLastRowStaysUsable() {
        for width in [0.0, 1, 2, 10, 320, 390, 768, 1024] {
            let n = Layout.galleryColumns(width: width)
            for count in [n + 1, 2 * n + 1] {
                let pics = (0..<count).map { i -> Picture in
                    i == count - 1 ? pic("p\(i)", -300, 600) : i % 2 == 1 ? pic("p\(i)", 800, 600) : pic("p\(i)", 600, 800)
                }
                let rows = GalleryGrid.rows(pics, width: width)
                for r in rows {
                    XCTAssertFalse(r.pictureIDs.isEmpty, "width \(width), \(count) pictures: an empty row")
                    XCTAssertTrue(r.height.isFinite && r.height >= 0, "width \(width), \(count) pictures: row \(r.pictureIDs) height \(r.height)")
                }
                XCTAssertEqual(rows.flatMap(\.pictureIDs), pics.map(\.id), "width \(width), \(count) pictures: every picture once, in order")
                XCTAssertGreaterThan(rows.last?.pictureIDs.count ?? 0, 1, "width \(width), \(count) pictures: the lone last picture joined the row before")
            }
        }
    }
}

final class MessageFormEdgeTests: XCTestCase {
    func testEmailEdges() {
        for ok in ["a@b.co", "name+tag@example.com", "o'brien@example.ie", "jürgen@exämple.de", "A@B.CO", "  a@b.co\n"] {
            XCTAssertNil(MessageCheck.email(ok), ok)
        }
        for bad in ["", "   ", "a", "a@", "@b.co", "a@b", "a@b.", "a@.b.co", "a@@b.co", "a@b@c.co", "a b@c.co", "a@b..co",
                    "a..b@c.co", String(repeating: "a", count: 65) + "@b.co", "a@" + String(repeating: "b", count: 260) + ".co"] {
            XCTAssertNotNil(MessageCheck.email(bad), bad.debugDescription)
        }
    }

    func testPhoneEdges() {
        XCTAssertEqual(try MessageCheck.phone(" (555) 123-4567 ", callingCode: "1").get().e164, "+15551234567")
        XCTAssertEqual(try MessageCheck.phone("1 555 123 4567", callingCode: "1").get().shown, "(555) 123-4567")
        XCTAssertEqual(try MessageCheck.phone("", callingCode: "44").get().e164, "")
        XCTAssertEqual(try MessageCheck.phone("20 7946 0958", callingCode: "44").get().e164, "+442079460958")
        for bad in ["+1 555 123 4567", "555-CALL-NOW", "１２３４５６７８９０", "12", "1234567890123456"] {
            if case .success(let p) = MessageCheck.phone(bad, callingCode: "1") { XCTFail("\(bad.debugDescription) passed as \(p.e164)") }
        }
        if case .success = MessageCheck.phone("123", callingCode: "44") { XCTFail("three digits passed for +44") }
        if case .success = MessageCheck.phone(String(repeating: "9", count: 15), callingCode: "44") { XCTFail("15 digits passed for +44") }
        // A calling code that is empty or odd never crashes.
        _ = MessageCheck.phone("5551234", callingCode: "")
        _ = MessageCheck.phone("5551234", callingCode: "9999")
    }

    func testMessageEdges() {
        XCTAssertNotNil(MessageCheck.message(" \n\t\u{3000}"))
        XCTAssertNil(MessageCheck.message("Hi"))
    }
}

final class FetcherEdgeTests: XCTestCase {
    let page = URL(string: "https://artificial-minds.org/lora-fine-tuning/same-camera-new-lens.html")!

    /// A server error, then success: the second answer is served.
    func testServerErrorThenSuccess() async throws {
        let net = FakeNetwork()
        let fetcher = Fetcher(client: net, store: try FileStore(root: tempDir()))
        await net.on(page.absoluteString, .success(HTTPResponse(status: 503)), .success(HTTPResponse(status: 200, body: Data("<p>ok</p>".utf8))))
        let f = try await fetcher.file(page, expected: nil)
        XCTAssertEqual(f.data, Data("<p>ok</p>".utf8))
    }

    /// When the network answers 200 with an empty body (a dropped connection, a captive portal) for a page the
    /// device already keeps, the kept page is served, and the empty answer does not replace it.
    func testEmptyAnswerDoesNotReplaceAKeptPage() async throws {
        let net = FakeNetwork()
        let store = try FileStore(root: tempDir())
        let fetcher = Fetcher(client: net, store: store)
        let good = Fixture.data("pages/same-camera-new-lens.html")
        await net.on(page.absoluteString, .success(HTTPResponse(status: 200, body: good)))
        _ = try await fetcher.file(page, expected: nil)
        // The index now lists a newer page, but the network returns nothing at all.
        let newer = String(repeating: "a", count: 64)
        await net.on(page.absoluteString, .success(HTTPResponse(status: 200, body: Data())))
        await net.on(FetchPolicy.cacheBusting(page, hash: newer).absoluteString, .success(HTTPResponse(status: 200, body: Data())))
        let f = try await fetcher.file(page, expected: newer)
        XCTAssertFalse(f.data.isEmpty, "an empty answer was served in place of the kept page (\(f.provenance))")
        let ledger = await fetcher.currentLedger()
        XCTAssertEqual(ledger.files[SiteURL.key(page)], SHA256Hex.hash(good), "the empty answer replaced the kept page")
    }

    /// The same page asked for many times at once is fetched and kept without a crash or a half-written file.
    func testManyRequestsAtOnce() async throws {
        let net = FakeNetwork()
        let store = try FileStore(root: tempDir())
        let fetcher = Fetcher(client: net, store: store)
        let body = Data(String(repeating: "x", count: 200_000).utf8)
        await net.on(page.absoluteString, .success(HTTPResponse(status: 200, body: body)))
        let url = page
        try await withThrowingTaskGroup(of: Fetched.self) { g in
            for _ in 0..<40 { g.addTask { try await fetcher.file(url, expected: nil) } }
            for try await f in g { XCTAssertEqual(f.data.count, body.count) }
        }
        XCTAssertEqual(store.allHashes(), [SHA256Hex.hash(body)])
        XCTAssertTrue((try? FileManager.default.contentsOfDirectory(atPath: store.temp.path))?.isEmpty ?? true, "temporary files left")
    }

    /// The store ignores names that are not hashes, and a hash read from a damaged ledger cannot reach outside it.
    func testStoreNamesStayInside() throws {
        let root = tempDir()
        let store = try FileStore(root: root)
        try Data("secret".utf8).write(to: root.appendingPathComponent("outside.txt"))
        FileManager.default.createFile(atPath: store.files.appendingPathComponent("not-a-hash").path, contents: Data())
        XCTAssertEqual(store.allHashes(), [])
        XCTAssertNil(store.data("../outside.txt"), "a ledger entry read a file outside the store")
        store.remove("../outside.txt")
        XCTAssertTrue(FileManager.default.fileExists(atPath: root.appendingPathComponent("outside.txt").path),
                      "a ledger entry deleted a file outside the store")
    }
}
