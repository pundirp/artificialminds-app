import Foundation
import XCTest
@testable import AMCore

/// Links: every address of the site in every spelling, old addresses, pictures, search links, outside links, and
/// thousands of generated links, checked against what LinkRouter's and SiteURL's comments promise.
enum DeepLinks {
    static let root = "https://artificial-minds.org"

    /// The part after the host: "/path?query#fragment".
    static func rest(_ url: URL) -> String {
        let s = url.absoluteString
        precondition(s.hasPrefix(root), s)
        return String(s.dropFirst(root.count))
    }

    /// The scheme, host and port spellings of the site: all of them lead to the same page.
    static let schemes = ["https", "http", "HTTPS", "amsite", "AmSite"]
    static let hosts = ["artificial-minds.org", "www.artificial-minds.org", "ARTIFICIAL-MINDS.ORG", "Www.Artificial-Minds.Org"]
    static let ports = ["", ":443", ":80", ":8443"]

    static func spellings(_ rest: String) -> [String] {
        var out: [String] = []
        for s in schemes { for h in hosts { for p in ports { out.append(s + "://" + h + p + rest) } } }
        return out
    }

    /// encodeURIComponent, as the website's search writes #q=.
    static func encodeURIComponent(_ s: String) -> String {
        let keep = Set("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_.!~*'()".utf8)
        var out = ""
        for b in s.utf8 {
            if keep.contains(b) { out.unicodeScalars.append(Unicode.Scalar(b)) } else { out += "%" + String(format: "%02X", Int(b)) }
        }
        return out
    }

    /// application/x-www-form-urlencoded, as a form GET (and URLSearchParams) writes ?q=.
    static func formEncode(_ s: String) -> String {
        let keep = Set("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_.*".utf8)
        var out = ""
        for b in s.utf8 {
            if b == 0x20 { out += "+" } else if keep.contains(b) { out.unicodeScalars.append(Unicode.Scalar(b)) } else { out += "%" + String(format: "%02X", Int(b)) }
        }
        return out
    }

    /// The route a piece's own address should give.
    static func expected(_ p: Piece, fragment: String?) -> Route {
        switch p.status {
        case .withdrawn: return .withdrawn(title: p.title)
        case .held, .unknown: return .outside(p.url)
        case .live:
            switch p.kind {
            case .gallery: return .gallery
            case .experiment: return .experiment(pieceID: p.id)
            case .essay, .unknown: return .reader(pieceID: p.id, fragment: fragment)
            }
        }
    }
}

final class DeepLinkRouteTests: XCTestCase {
    let index = Fixture.index
    let router = LinkRouter(index: Fixture.index)

    /// Every piece's own address, in every spelling of scheme, host and port, with or without a query, with an empty
    /// or a real fragment, routes back to that piece.
    func testEveryPieceAddressInEverySpellingRoutesToThePiece() {
        var r = DeepRNG(1)
        var bad: [String] = []
        for p in index.pieces {
            let rest = DeepLinks.rest(p.url)
            var links: [(String, String?)] = []
            for s in DeepLinks.spellings(rest) {
                let q = r.pick(["", "?utm_source=newsletter", "?", "?a=1&b=2"]), f = r.pick(["", "#", "#ch2", "#:~:text=a-,b"])
                links.append((s + q + f, f.count > 1 ? String(f.dropFirst()) : nil))
            }
            for q in ["", "?utm_source=x", "?", "?a=1&b=%20"] {
                for f in ["", "#", "#ch2", "#sec%201"] { links.append((DeepLinks.root + rest + q + f, f.count > 1 ? String(f.dropFirst()) : nil)) }
            }
            for (s, f) in links {
                guard let u = URL(string: s) else { bad.append("unreadable " + s); continue }
                let got = router.route(u), want = DeepLinks.expected(p, fragment: f)
                if got != want { bad.append("\(s) gave \(got), want \(want)") }
            }
        }
        if let b = bad.min(by: { $0.count < $1.count }) { print("DEEP " + b) }
        XCTAssertEqual(bad.count, 0)
    }

    /// Every old address (a piece's `was` and the site's list of moves), in every spelling, leads to the new page.
    func testOldAddressesInEverySpellingRouteToThePiece() {
        var olds: [(URL, Piece)] = []
        for p in index.pieces { for w in p.was { olds.append((w, p)) } }
        for m in index.moved { if let p = index.pieces.first(where: { SiteURL.key($0.url) == SiteURL.key(m.new) }) { olds.append((m.old, p)) } }
        XCTAssertGreaterThanOrEqual(olds.count, 8)
        var bad: [String] = []
        for (old, p) in olds {
            for s in DeepLinks.spellings(DeepLinks.rest(old)) {
                for f in ["", "#ch1"] {
                    let got = router.route(URL(string: s + f)!), want = DeepLinks.expected(p, fragment: f.isEmpty ? nil : "ch1")
                    if got != want { bad.append("\(s + f) gave \(got), want \(want)") }
                }
            }
        }
        if let b = bad.first { print("DEEP " + b) }
        XCTAssertEqual(bad.count, 0)
    }

    /// Every picture's lasting address opens that picture, in every spelling and with its id fully percent-encoded;
    /// an old picture id (`was`) opens the picture under its new id.
    func testEveryPictureAddressOpensThePicture() throws {
        var bad: [String] = []
        for pic in index.pictures {
            guard let url = pic.url else { continue }
            let rest = DeepLinks.rest(url)
            for s in DeepLinks.spellings(rest) {
                let got = router.route(URL(string: s)!)
                if got != .picture(id: pic.id) { bad.append("\(s) gave \(got)") }
            }
            let encoded = pic.id.utf8.map { "%" + String(format: "%02X", Int($0)) }.joined()
            let s = DeepLinks.root + "/stillpoint/collection.html#" + encoded
            if router.route(URL(string: s)!) != .picture(id: pic.id) { bad.append("\(s) gave \(router.route(URL(string: s)!))") }
        }
        XCTAssertEqual(index.pictures.filter { $0.url != nil }.count, 99)
        if let b = bad.first { print("DEEP " + b) }
        XCTAssertEqual(bad.count, 0)

        // Old picture ids, read from the index's `was`.
        let renamed = try IndexDecoder.decode(Fixture.appJSON { top in
            var pics = top["pictures"] as! [[String: Any]]
            for i in pics.indices { pics[i]["was"] = i % 2 == 0 ? "old-\(i)" as Any : ["older-\(i)", "old-\(i)"] as Any }
            top["pictures"] = pics
        })
        let r2 = LinkRouter(index: renamed)
        for (i, pic) in renamed.pictures.enumerated() {
            XCTAssertEqual(r2.route(URL(string: DeepLinks.root + "/stillpoint/collection.html#old-\(i)")!), .picture(id: pic.id))
        }
    }

    /// The page already open, under any spelling of its address, is the same page: a place on it, or nothing new,
    /// never a second copy (review R-16).
    func testTheOpenPageUnderAnySpellingIsTheSamePage() {
        var bad: [String] = []
        for p in index.pieces {
            for s in DeepLinks.spellings(DeepLinks.rest(p.url)) {
                for (f, want) in [("", ""), ("#", ""), ("#sec-2", "sec-2"), ("?x=1#ch3", "ch3")] {
                    let got = router.route(URL(string: s + f)!, current: p)
                    if got != .samePage(fragment: want) { bad.append("\(s + f) on \(p.id) gave \(got)") }
                }
            }
        }
        if let b = bad.first { print("DEEP " + b) }
        XCTAssertEqual(bad.count, 0)
    }

    /// A link on a page to that same page's old address (its `was`) is a link to the page already open, so it is a
    /// place on it too, not a second copy of the essay pushed on top of itself.
    func testAnOldAddressOfTheOpenPageIsTheSamePage() {
        var bad: [String] = []
        for p in index.pieces {
            for w in p.was {
                let got = router.route(URL(string: w.absoluteString + "#sources")!, current: p)
                if got != .samePage(fragment: "sources") { bad.append("\(w.absoluteString)#sources on \(p.id) gave \(got)") }
            }
        }
        if let b = bad.first { print("DEEP " + b) }
        XCTAssertEqual(bad, [])
    }

    /// A user name in the address ("https://someone@artificial-minds.org/...") is still the site's own address
    /// (isOwn says so), and SiteURL.canonical promises "https, the bare host": the essay opens in the reader and the
    /// canonical address carries no user name. Today the user name stays, so the key matches no piece and the essay
    /// goes to Safari.
    func testAUserNameInTheAddressStillOpensThePiece() {
        let law = index.pieces.first { $0.id == "2b" }!
        let rest = DeepLinks.rest(law.url)
        var bad: [String] = []
        for user in ["someone@", "a:b@", "www.artificial-minds.org@", "%40@"] {
            for host in ["artificial-minds.org", "www.artificial-minds.org"] {
                let s = "https://" + user + host + rest
                let u = URL(string: s)!
                XCTAssertTrue(SiteURL.isOwn(u), s)
                if SiteURL.canonical(u).absoluteString != law.url.absoluteString { bad.append("canonical(\(s)) = \(SiteURL.canonical(u))") }
                if router.route(u) != .reader(pieceID: "2b", fragment: nil) { bad.append("\(s) gave \(router.route(u))") }
            }
        }
        if let b = bad.first { print("DEEP " + b) }
        XCTAssertEqual(bad, [])
    }

    /// A piece's address with an unreserved letter percent-encoded (%41 for "A", %2D for "-") is the same address
    /// (RFC 3986, 6.2.2.2) and the server serves the same page, so it opens the same piece.
    func testPercentEncodedLettersInAPieceAddressStillOpenThePiece() {
        let p = index.pieces.first { $0.id == "6a" }!
        let rest = DeepLinks.rest(p.url)   // /A-Salon-of-Witnesses/who-killed-aldous-finch.html
        let variants = [rest.replacingOccurrences(of: "/A-Salon", with: "/%41-Salon"),
                        rest.replacingOccurrences(of: "aldous-finch", with: "aldous%2Dfinch"),
                        rest.replacingOccurrences(of: "aldous-finch", with: "aldous%2dfinch"),
                        rest.replacingOccurrences(of: ".html", with: "%2Ehtml")]
        var bad: [String] = []
        for v in variants {
            let got = router.route(URL(string: DeepLinks.root + v)!)
            if got != .reader(pieceID: "6a", fragment: nil) { bad.append("\(v) gave \(got)") }
        }
        if let b = bad.first { print("DEEP " + b) }
        XCTAssertEqual(bad, [])
    }

    /// Links to other sites, including look-alike hosts and other subdomains, go to Safari exactly as written; the
    /// same hosts under the app's own scheme do nothing.
    func testOutsideLinksStayOutsideUnchanged() {
        var r = DeepRNG(2)
        let hosts = ["example.com", "artificial-minds.org.evil.example", "evil.example", "evil-artificial-minds.org", "artificial-minds.com", "artificial-minds.org-x.com",
                     "wwww.artificial-minds.org", "blog.artificial-minds.org", "xn--artificial-minds-org.example", "127.0.0.1", "[::1]",
                     "artificialminds.org", "artificial--minds.org", "en.wikipedia.org", "www.artificial-minds.org.evil.example",
                     "artificial-minds.org@evil.example", "user:artificial-minds.org@evil.example", "ARTIFICIAL-MINDS.ORG.EVIL.EXAMPLE"]
        let paths = ["", "/", "/artificial-minds-and-the-law/artificial-minds-and-the-law.html", "/site-map/site-map.html?q=x",
                     "/stillpoint/collection.html#eight-hundred-years-on-one-stone", "/about/about.html", "/index.html", "/404.html"]
        var bad: [String] = []
        for _ in 0..<3000 {
            let scheme = r.pick(["https", "http", "HTTP"]), host = r.pick(hosts), path = r.pick(paths)
            let s = scheme + "://" + host + r.pick(["", ":443", ":8080"]) + path
            guard let u = URL(string: s) else { continue }
            XCTAssertFalse(SiteURL.isOwn(u), s)
            if router.route(u) != .outside(u) { bad.append("\(s) gave \(router.route(u))") }
            if router.route(u, current: index.pieces[0]) != .outside(u) { bad.append("\(s) on a page gave \(router.route(u, current: index.pieces[0]))") }
            if let a = URL(string: "amsite://" + host + path), !SiteURL.isOwn(a), router.route(a) != .ignore { bad.append("amsite \(a) gave \(router.route(a))") }
            XCTAssertNil(SiteURL.toScheme(u)); XCTAssertNil(SiteURL.toWeb(u))
            XCTAssertEqual(SiteURL.canonical(u), u)
        }
        if let b = bad.first { print("DEEP " + b) }
        XCTAssertEqual(bad.count, 0)
    }

    /// A chain of moves whose last address is an old address (`was`) of a piece reaches that piece: the site moved
    /// a page twice and listed the first move, and the piece lists the second.
    func testAMoveChainEndingAtAnOldAddressReachesThePiece() throws {
        let i = try IndexDecoder.decode(Fixture.appJSON { top in
            Fixture.piece(&top, "10") { $0["was"] = ["https://artificial-minds.org/lora/lora-old.html"] }
            var moved = top["moved"] as! [[String: Any]]
            moved.append(["old": "https://artificial-minds.org/lora/lora-oldest.html", "new": "https://artificial-minds.org/lora/lora-old.html"])
            top["moved"] = moved
        })
        let r = LinkRouter(index: i)
        XCTAssertEqual(r.route(URL(string: "https://artificial-minds.org/lora/lora-old.html")!), .reader(pieceID: "10", fragment: nil))
        let got = r.route(URL(string: "https://artificial-minds.org/lora/lora-oldest.html")!)
        if got != .reader(pieceID: "10", fragment: nil) { print("DEEP moved lora-oldest -> lora-old (was of piece 10) gave \(got)") }
        XCTAssertEqual(got, .reader(pieceID: "10", fragment: nil))
    }

    /// Routing from many threads at once gives the answers one thread gives.
    func testConcurrentRoutingAgrees() {
        var r = DeepRNG(3)
        let urls = (0..<1500).compactMap { _ in URL(string: DeepLinkFuzzTests.fuzz(&r, paths: DeepLinkFuzzTests.paths(index))) }
        let serial = urls.map { router.route($0) }
        let box = DeepBox<[Route?]>(Array(repeating: nil, count: urls.count))
        let rt = router
        DispatchQueue.concurrentPerform(iterations: urls.count) { i in
            let v = rt.route(urls[i])
            box.update { $0[i] = v }
        }
        for (i, v) in box.value.enumerated() where v != serial[i] { XCTFail("\(urls[i]): \(String(describing: v)) vs \(serial[i])"); break }
    }
}

final class DeepLinkFuzzTests: XCTestCase {
    let index = Fixture.index
    let router = LinkRouter(index: Fixture.index)

    /// Paths of the site's own pages, old pages, pictures and the special pages, without the leading slash.
    static func paths(_ index: ContentIndex) -> [String] {
        var out: [URL] = index.pieces.map(\.url) + index.pieces.flatMap(\.was) + index.moved.map(\.old)
        out += index.pictures.prefix(10).map(\.file) + index.pictures.prefix(10).compactMap(\.url)
        return out.map { u in
            let r = DeepLinks.rest(u).dropFirst()
            return String(r.split(separator: "#", maxSplits: 1, omittingEmptySubsequences: false)[0])
        } + ["", "index.html", "404.html", "site-map/site-map.html", "stillpoint/collection.html", "about/about.html", "privacy/privacy.html"]
    }

    static func fuzz(_ r: inout DeepRNG, paths: [String]) -> String {
        let scheme = r.pick(["https", "https", "http", "amsite", "amsite", "HTTPS", "AmSite", "mailto", "tel", "sms", "javascript", "data",
                             "blob", "about", "file", "ftp", "itms-apps", "x-custom", "h ttps", "https"])
        if ["mailto", "tel", "sms", "javascript", "data", "about"].contains(scheme) {
            return scheme + ":" + r.string(["a", "@", "b.co", "+1", "void(0)", "text/html,hi", "blank", "%20", "?subject=x"], 0...4)
        }
        let user = r.chance(0.08) ? r.pick(["a@", "a:b@", "artificial-minds.org@", "@"]) : ""
        let host = r.pick(["artificial-minds.org", "artificial-minds.org", "www.artificial-minds.org", "ARTIFICIAL-MINDS.ORG", "evil.example",
                           "artificial-minds.org.evil.example", "", "127.0.0.1", "[::1]", "blog.artificial-minds.org", "artificial-minds.org.",
                           "xn--80ak6aa92e.com"])
        let port = r.chance(0.15) ? r.pick([":443", ":80", ":0", ":65535", ":99999", ":", ":x"]) : ""
        var path = "/" + r.pick(paths)
        switch r.int(0...12) {
        case 0: path = path.replacingOccurrences(of: "/", with: "/../", options: [], range: nil)
        case 1: path += "/"
        case 2: path += "index.html"
        case 3: path = path.replacingOccurrences(of: "-", with: "%2D")
        case 4: path = path.uppercased()
        case 5: path = "/./" + path
        case 6: path = "/%2e%2e" + path
        case 7: path += r.pick(["%", "%zz", "%F0%9F", "\u{E9}", " ", "//", "%00", "%2F"])
        case 8: path = "//" + path
        default: break
        }
        let query = r.chance(0.3) ? "?" + r.pick(["q=lora", "q=a+b", "q=%zz", "utm=1", "q=", "q=a&q=b", "Q=x", "q=%F0%9F%98%80", "", "q=+%2B+"]) : ""
        let fragment = r.chance(0.4) ? "#" + r.pick(["", "ch1", "q=still+point", "q=100%", ":~:text=a-,b", "eight-hundred-years-on-one-stone",
                                                     "%65ight-hundred-years-on-one-stone", "x#y", "\u{E9}", "top", "write-h", "q=a&b", "%"]) : ""
        return scheme + "://" + user + host + port + path + query + fragment
    }

    /// Ten thousand generated links of every shape: none crashes, and each route keeps the router's promises
    /// (a reader or experiment route names a live piece of that kind, a picture route a picture, Home and search only
    /// their own pages, an outside link to the site is in its canonical form and routes the same again, a foreign link
    /// is passed on unchanged, nothing is ignored but the ignored schemes and foreign amsite links, and the scheme,
    /// host spelling and current page change nothing they should not).
    func testTenThousandGeneratedLinksKeepTheRoutingPromises() {
        var r = DeepRNG(10_000)
        let paths = Self.paths(index)
        var parsed = 0
        var problems: [String] = []
        func problem(_ s: String, _ what: String) { problems.append(s + " -> " + what) }
        for _ in 0..<10_000 {
            let s = Self.fuzz(&r, paths: paths)
            guard let u = URL(string: s) else { continue }
            parsed += 1
            let a = router.route(u)
            let own = SiteURL.isOwn(u)
            switch a {
            case .samePage: problem(s, "samePage with no page open")
            case .reader(let id, let f):
                let p = index.pieces.first { $0.id == id }
                var readerKind = false
                if let p { if case .unknown = p.kind { readerKind = true } else { readerKind = p.kind == .essay } }
                if p == nil || p!.status != .live || !readerKind { problem(s, "reader of \(id)") }
                if f == "" { problem(s, "an empty fragment") }
            case .experiment(let id):
                if !index.pieces.contains(where: { $0.id == id && $0.kind == .experiment && $0.status == .live }) { problem(s, "experiment \(id)") }
            case .picture(let id):
                if !index.pictures.contains(where: { $0.id == id }) { problem(s, "picture \(id)") }
            case .withdrawn: problem(s, "withdrawn (the index has none)")
            case .home:
                if !["", "index.html", "404.html"].contains(SiteURL.relativePath(u)) { problem(s, "home") }
            case .search:
                if SiteURL.relativePath(u) != "site-map/site-map.html" { problem(s, "search") }
            case .outside(let x):
                if SiteURL.isOwn(x) {
                    if x.absoluteString != SiteURL.canonical(x).absoluteString { problem(s, "outside \(x) is not canonical") }
                    if router.route(x) != a { problem(s, "outside \(x) routes again as \(router.route(x))") }
                } else if x != u { problem(s, "outside \(x) changed the link") }
            case .sitePage(let x):
                if !SiteURL.isOwn(x) || router.route(x) != a { problem(s, "sitePage \(x) routes again as \(router.route(x))") }
            case .ignore:
                let sc = u.scheme?.lowercased() ?? ""
                if !(["javascript", "data", "blob", "about", "file", ""].contains(sc) || (sc == "amsite" && !own)) { problem(s, "ignored") }
            case .gallery: break
            case .latest, .experiments: problem(s, "a tab no link names")
            }
            if own {
                let c = SiteURL.canonical(u)
                if router.route(c) != a { problem(s, "canonical \(c) gave \(router.route(c)) not \(a)") }
                if let t = SiteURL.toScheme(u), router.route(t) != a { problem(s, "amsite \(t) gave \(router.route(t)) not \(a)") }
            }
            let cur = r.pick(index.pieces)
            let b = router.route(u, current: cur)
            if case .samePage = b {
                // The open piece under any of its addresses, old ones included (R-16: never a second copy).
                let isCur = SiteURL.key(cur.url) == SiteURL.key(u) || router.piece(forKey: SiteURL.key(u))?.id == cur.id
                if !own || !isCur { problem(s, "samePage on \(cur.id)") }
            } else if own && SiteURL.key(cur.url) == SiteURL.key(u) {
                problem(s, "the open page \(cur.id) gave \(b)")
            } else if b != a { problem(s, "on \(cur.id) gave \(b) not \(a)") }
        }
        print("generated links: \(parsed) of 10000 parsed as URLs")
        XCTAssertGreaterThan(parsed, 5000)
        if let p = problems.min(by: { $0.count < $1.count }) { print("DEEP \(problems.count) routing problems; shortest: " + p) }
        XCTAssertEqual(problems.count, 0)
    }

    /// SiteURL's round trips on generated own addresses: canonical is idempotent and https on the bare host; the key
    /// has no query or fragment and is its own key; amsite and back gives the canonical address; the relative path
    /// has no leading slash.
    func testSiteURLRoundTripsAndIdempotence() {
        var r = DeepRNG(11)
        let paths = Self.paths(index)
        var problems: [String] = []
        var checked = 0
        for _ in 0..<12_000 {
            let s = Self.fuzz(&r, paths: paths)
            // A user name in the address has its own test (DeepLinkRouteTests); left out here.
            guard let u = URL(string: s), SiteURL.isOwn(u), u.user == nil else { continue }
            checked += 1
            let c = SiteURL.canonical(u)
            if SiteURL.canonical(c).absoluteString != c.absoluteString { problems.append("canonical twice: \(s)") }
            if c.scheme != "https" || c.host != "artificial-minds.org" || c.port != nil { problems.append("canonical \(c) of \(s)") }
            let k = SiteURL.key(u)
            if k.contains("?") || k.contains("#") || !k.hasPrefix("https://artificial-minds.org/") { problems.append("key \(k) of \(s)") }
            if let ku = URL(string: k), SiteURL.key(ku) != k { problems.append("key of key \(k)") }
            if k != SiteURL.key(c) { problems.append("key of canonical differs for \(s)") }
            guard let t = SiteURL.toScheme(u) else { problems.append("no amsite twin for \(s)"); continue }
            if t.scheme != "amsite" { problems.append("twin \(t)") }
            if SiteURL.toWeb(t)?.absoluteString != c.absoluteString { problems.append("amsite and back: \(s) -> \(t) -> \(String(describing: SiteURL.toWeb(t)))") }
            if "/" + SiteURL.relativePath(u) != c.path && !(c.path.isEmpty && SiteURL.relativePath(u).isEmpty) { problems.append("relative path of \(s)") }
        }
        XCTAssertGreaterThan(checked, 1000)
        if let p = problems.min(by: { $0.count < $1.count }) { print("DEEP \(problems.count) SiteURL problems; shortest: " + p) }
        XCTAssertEqual(problems.count, 0)
    }
}

final class DeepSearchLinkTests: XCTestCase {
    let router = LinkRouter(index: Fixture.index)
    let base = "https://artificial-minds.org/site-map/site-map.html"

    /// Whatever words a reader searched for, the address the website writes for them (#q= with encodeURIComponent,
    /// or an older form GET's ?q=) opens search with exactly those words: plus signs, percent signs, ampersands,
    /// accents, emoji, right-to-left text, zero-width characters and line breaks included.
    func testSearchWordsRoundTripFromTheWebsitesAddresses() {
        var r = DeepRNG(12)
        var bad: [(String, String)] = []
        // U+FEFF is left out: Foundation's UTF-8 decoding drops it at the start of any decoded text (a byte-order mark),
        // and nobody searches for one.
        let parts = deepTextParts.filter { $0 != "\u{FEFF}" } + ["lora", "still point", "50% off", "a+b", "c++", "#tag", "q=x", "&", "=", "?", "%2B", "%", "~", "*"]
        for _ in 0..<3000 {
            let q = r.string(parts, 1...6)
            if q.isEmpty { continue }
            for link in [base + "#q=" + DeepLinks.encodeURIComponent(q), base + "?q=" + DeepLinks.formEncode(q),
                         "amsite://www.artificial-minds.org/site-map/site-map.html#q=" + DeepLinks.encodeURIComponent(q)] {
                guard let u = URL(string: link) else { bad.append((q, "unreadable " + link)); continue }
                let got = router.route(u)
                if got != .search(query: q) { bad.append((q, "\(link) gave \(got)")) }
            }
        }
        for b in bad.sorted(by: { $0.0.count < $1.0.count }).prefix(3) { print("DEEP search words \(deepShow(b.0)): \(b.1)") }
        XCTAssertEqual(bad.count, 0)
    }

    /// The website's own reading of a search address (site-map/search.js): in #q= the words end at "&" ("as in an
    /// address's query string"), and an old ?q= address that already carries #q= keeps the #q= words. The app reads
    /// "#q=lora&x=1" as "lora&x=1" and prefers ?q= over #q=.
    func testSearchAddressesReadAsTheWebsiteReadsThem() {
        let cases: [(String, String?)] = [
            ("#q=lora&x=1", "lora"), ("#q=still+point&utm_source=feed", "still point"), ("#q=a%26b&c", "a&b"),
            ("?q=old#q=new", "new"), ("?q=old+words#q=new%20words", "new words"), ("?x=1#q=new", "new"), ("?q=only", "only"),
        ]
        var bad: [String] = []
        for (tail, want) in cases {
            let got = router.route(URL(string: base + tail)!)
            if got != .search(query: want) { bad.append("\(tail) gave \(got), the website reads \(want ?? "nil")") }
        }
        if let b = bad.first { print("DEEP " + b) }
        XCTAssertEqual(bad, [])
    }
}
