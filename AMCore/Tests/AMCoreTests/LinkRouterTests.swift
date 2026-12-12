import XCTest
@testable import AMCore

final class LinkRouterTests: XCTestCase {
    let router = LinkRouter(index: Fixture.index)
    func u(_ s: String) -> URL { URL(string: s)! }

    func testTable() {
        let law = router.index.pieces.first { $0.id == "2b" }!
        XCTAssertEqual(router.route(u("https://artificial-minds.org/")), .home)
        XCTAssertEqual(router.route(u("https://www.artificial-minds.org/index.html")), .home)
        XCTAssertEqual(router.route(u("https://artificial-minds.org/artificial-minds-and-the-law/artificial-minds-and-the-law.html#ch2")),
                       .reader(pieceID: "2b", fragment: "ch2"))
        XCTAssertEqual(router.route(u("amsite://artificial-minds.org/artificial-minds-and-the-law/artificial-minds-and-the-law.html#ch2"), current: law),
                       .samePage(fragment: "ch2"))
        // Review R-16, R-24: the open page with no fragment or "#" is nothing new; the site's 404 page goes Home.
        XCTAssertEqual(router.route(u("amsite://artificial-minds.org/artificial-minds-and-the-law/artificial-minds-and-the-law.html"), current: law),
                       .samePage(fragment: ""))
        XCTAssertEqual(router.route(u("amsite://artificial-minds.org/artificial-minds-and-the-law/artificial-minds-and-the-law.html#"), current: law),
                       .samePage(fragment: ""))
        XCTAssertEqual(router.route(u("https://artificial-minds.org/404.html")), .home)
        if case .outside = router.route(u("https://artificial-minds.org/about/about.html#write-h")) {} else { XCTFail("the message form opens in Safari") }
        XCTAssertEqual(router.route(u("https://artificial-minds.org/stillpoint/collection.html#eight-hundred-years-on-one-stone")),
                       .picture(id: "eight-hundred-years-on-one-stone"))
        XCTAssertEqual(router.route(u("https://artificial-minds.org/stillpoint/collection.html")), .gallery)
        XCTAssertEqual(router.route(u("https://artificial-minds.org/stillpoint/collection.html#retired-long-ago")), .gallery)
        XCTAssertEqual(router.route(u("https://artificial-minds.org/stillpoint/stillpoint.html")), .gallery)
        XCTAssertEqual(router.route(u("https://artificial-minds.org/can-artificial-minds-feel/c05-grammar-trap.html")),
                       .experiment(pieceID: "grammar-trap"))
        XCTAssertEqual(router.route(u("https://artificial-minds.org/site-map/site-map.html?q=attention")), .search(query: "attention"))
        XCTAssertEqual(router.route(u("https://artificial-minds.org/about/about.html")),
                       .sitePage(u("https://artificial-minds.org/about/about.html")))
        XCTAssertEqual(router.route(u("https://artificial-minds.org/feed.xml")), .outside(u("https://artificial-minds.org/feed.xml")))
        XCTAssertEqual(router.route(u("https://en.wikipedia.org/wiki/LoRA")), .outside(u("https://en.wikipedia.org/wiki/LoRA")))
        XCTAssertEqual(router.route(u("http://artificial-minds.org/lora-fine-tuning/same-camera-new-lens.html")),
                       .reader(pieceID: "10", fragment: nil))
        XCTAssertEqual(router.route(u("mailto:someone@example.com")), .outside(u("mailto:someone@example.com")))
        XCTAssertEqual(router.route(u("javascript:void(0)")), .ignore)
        XCTAssertEqual(router.route(u("amsite://evil.example/x")), .ignore)
    }

    func testOldAddressesFollowTheMove() {
        // `was` on the piece and the site's list of moves both lead to the new page.
        XCTAssertEqual(router.route(u("https://artificial-minds.org/did-ai-write-this/did-ai-write-this.html#ch1")),
                       .reader(pieceID: "4", fragment: "ch1"))
        XCTAssertEqual(router.route(u("https://artificial-minds.org/why-so-much-data/why-so-much-data.html")),
                       .reader(pieceID: "3", fragment: nil))
    }

    func testWithdrawnAndHeld() throws {
        let i = try IndexDecoder.decode(Fixture.appJSON { top in
            Fixture.piece(&top, "3") { $0["status"] = "withdrawn" }
            Fixture.piece(&top, "4") { $0["status"] = "held" }
        })
        let r = LinkRouter(index: i)
        XCTAssertEqual(r.route(u("https://artificial-minds.org/why-so-much-data/who-learns-faster-a-toddler-or-a-chatbot.html")),
                       .withdrawn(title: "Who Learns Faster, a Toddler or a Chatbot?"))
        XCTAssertEqual(r.route(u("https://artificial-minds.org/did-ai-write-this/a-likely-story.html")),
                       .outside(u("https://artificial-minds.org/did-ai-write-this/a-likely-story.html")))
    }

    func testSchemeRoundTrip() {
        let web = u("https://artificial-minds.org/stillpoint/_img/Opus%205.5/eight-hundred-years-on-one-stone-600w.jpg")
        let app = SiteURL.toScheme(web)!
        XCTAssertEqual(app.absoluteString, "amsite://artificial-minds.org/stillpoint/_img/Opus%205.5/eight-hundred-years-on-one-stone-600w.jpg")
        XCTAssertEqual(SiteURL.toWeb(app), web)
        XCTAssertNil(SiteURL.toScheme(u("https://example.com/a")))
        XCTAssertEqual(SiteURL.key(u("https://artificial-minds.org/index.html#x")), "https://artificial-minds.org/")
    }

    /// Every link in the real law essay goes somewhere (technical design, section 5: "each opens
    /// Safari or the reader, never nothing"), including its 217 new-window links.
    func testEveryLinkInTheLawEssayGoesSomewhere() throws {
        let html = String(decoding: Fixture.data("pages/artificial-minds-and-the-law.html"), as: UTF8.self)
        let page = router.index.pieces.first { $0.id == "2b" }!
        let anchors = Self.anchors(in: html)
        XCTAssertEqual(anchors.filter(\.newWindow).count, 217)
        var counts: [String: Int] = [:]
        for a in anchors {
            guard let target = URL(string: a.href, relativeTo: page.url)?.absoluteURL else {
                XCTFail("unreadable href \(a.href)"); continue
            }
            let r = router.route(target, current: page)
            if r == .ignore { XCTFail("goes nowhere: \(a.href)") }
            let name: String
            switch r {
            case .outside: name = "outside"
            case .samePage: name = "samePage"
            case .reader: name = "reader"
            default: name = String(describing: r)
            }
            counts[name, default: 0] += 1
        }
        XCTAssertGreaterThan(counts["outside"] ?? 0, 200)
        XCTAssertGreaterThan(counts["samePage"] ?? 0, 0)
        print("law essay links by route:", counts.sorted { $0.key < $1.key })
    }

    struct Anchor { var href: String; var newWindow: Bool }

    static func anchors(in html: String) -> [Anchor] {
        let re = try! NSRegularExpression(pattern: #"<a\b([^>]*)>"#, options: [.caseInsensitive])
        let hrefRE = try! NSRegularExpression(pattern: #"\bhref\s*=\s*"([^"]*)""#, options: [.caseInsensitive])
        let ns = html as NSString
        return re.matches(in: html, range: NSRange(location: 0, length: ns.length)).compactMap { m in
            let attrs = ns.substring(with: m.range(at: 1))
            let a = attrs as NSString
            guard let h = hrefRE.firstMatch(in: attrs, range: NSRange(location: 0, length: a.length)) else { return nil }
            let href = a.substring(with: h.range(at: 1))
                .replacingOccurrences(of: "&amp;", with: "&").replacingOccurrences(of: "&#39;", with: "'")
            return Anchor(href: href, newWindow: attrs.contains("target=\"_blank\""))
        }
    }
}

final class LinkRouterSearchFragmentTests: XCTestCase {
    func testSearchAddressWithFragment() throws {
        let index = try IndexDecoder.decode(Fixture.data("app.json"))
        let r = LinkRouter(index: index)
        XCTAssertEqual(r.route(URL(string: "https://artificial-minds.org/site-map/site-map.html#q=toddler%20milk")!), .search(query: "toddler milk"))
        XCTAssertEqual(r.route(URL(string: "https://artificial-minds.org/site-map/site-map.html?q=lora")!), .search(query: "lora"))
    }
}
