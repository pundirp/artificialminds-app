import Foundation
import XCTest
@testable import AMCore

/// The first screen, the reader's states and what a list draws when offline.
final class DeepScreenStateTests: XCTestCase {
    /// Every combination of index, connection and loading.
    func testLaunchStateTruthTable() {
        for hasIndex in [false, true] {
            for online in [false, true] {
                for loading in [false, true] {
                    let want: LaunchState = hasIndex ? .ready : (loading && online ? .loadingName : .firstVisitNeedsConnection)
                    XCTAssertEqual(LaunchState.resolve(hasIndex: hasIndex, online: online, loading: loading), want,
                                   "index \(hasIndex), online \(online), loading \(loading)")
                }
            }
        }
    }

    /// The progress line comes at exactly 2.5 s and not a moment before; a clock behind the open, or far ahead, never
    /// breaks the machine.
    func testSlowLineAtItsEdges() {
        let t = Date(timeIntervalSince1970: 1_800_000_000)
        let table: [(Double, ReaderState)] = [(0.0, .cover), (2.499, .cover), (FetchPolicy.slowAfter, .slow), (2.5001, .slow), (-100, .cover),
                                              (1e12, .slow), (-1e12, .cover)]
        for (offset, want) in table {
            var m = ReaderStateMachine(openedAt: t)
            m.tick(now: t.addingTimeInterval(offset))
            XCTAssertEqual(m.state, want, "after \(offset) s")
        }
        var m = ReaderStateMachine(openedAt: t)
        m.tick(now: Date(timeIntervalSinceReferenceDate: .nan))
        XCTAssertEqual(m.state, .cover, "a clock that reads NaN")
        m.tick(now: Date(timeIntervalSinceReferenceDate: .infinity))
        XCTAssertTrue(m.state == .slow || m.state == .cover)
    }

    /// Random walks of ticks, pages arriving, failures, withdrawals and Try again: each step does what the reader's
    /// rules say, and a page once shown never turns into an error.
    func testReaderRandomWalks() {
        var smallest = DSSSmallest()
        let t0 = Date(timeIntervalSince1970: 1_800_000_000)
        for walk in 0..<300 {
            var r = DSSRandom(seed: UInt64(walk))
            var m = ReaderStateMachine(openedAt: t0)
            var now = t0
            var events: [String] = []
            for _ in 0..<r.int(in: 1...30) {
                let before = m.state, openedAt = m.openedAt
                var want = before
                switch r.int(5) {
                case 0:
                    now = now.addingTimeInterval(Double(r.int(in: -2_000...6_000)) / 1000)
                    m.tick(now: now)
                    events.append("tick(\(now.timeIntervalSince(openedAt)))")
                    if before == .cover && now.timeIntervalSince(openedAt) >= FetchPolicy.slowAfter { want = .slow }
                case 1:
                    m.pageReady(); events.append("ready")
                    // A page that arrives after a failure is shown (sitting 16, R2-C-02).
                    switch before { case .cover, .slow, .failed: want = .shown; default: break }
                case 2:
                    let f = r.pick([ReaderFailure.didNotLoad, .needsConnection])
                    m.failed(f); events.append("failed(\(f))")
                    if before != .shown { want = .failed(f) }
                case 3:
                    let title: String? = r.pick([nil, "An essay", "", "\u{05E9}\u{1F600}"])
                    m.withdrawn(title: title); events.append("withdrawn")
                    want = .withdrawn(title: title)
                default:
                    now = now.addingTimeInterval(1)
                    m.retry(now: now); events.append("retry")
                    want = .cover
                    if m.openedAt != now { smallest.note(events.count, "retry did not restart the clock: \(events)") }
                }
                if m.state != want { smallest.note(events.count, "\(events) gave \(m.state), want \(want)") }
                XCTAssertEqual(m.state, want, "walk \(walk): \(events)")
                if before == .shown, case .failed = m.state { XCTFail("walk \(walk): a shown page became an error") }
            }
        }
        smallest.report("ReaderStateMachine")
    }

    /// The words for each state, which failure an error is, and how a list draws a piece offline.
    func testFailuresWordsAndAvailability() {
        let errors: [Error] = [NetError.offline, NetError.timeout, NetError.status(404), NetError.status(500), NetError.other("x"),
                               StoreError.full, StoreError.io("x"), CancellationError(), CocoaError(.fileNoSuchFile)]
        for e in errors {
            XCTAssertEqual(ReaderFailure.from(e, online: false), .needsConnection, "\(e) offline")
            let want: ReaderFailure = (e as? NetError) == .offline ? .needsConnection : .didNotLoad
            XCTAssertEqual(ReaderFailure.from(e, online: true), want, "\(e) online")
        }
        XCTAssertEqual(ReaderState.failed(.didNotLoad).message, Words.didNotLoad)
        XCTAssertEqual(ReaderState.failed(.needsConnection).message, Words.needsConnection)
        XCTAssertEqual(ReaderState.withdrawn(title: nil).message, Words.pageWithdrawn)
        XCTAssertEqual(ReaderState.withdrawn(title: "An essay").message, Words.essayWithdrawn)
        for s in [ReaderState.cover, .slow, .shown] { XCTAssertNil(s.message) }
        for kept in [false, true] {
            for online in [false, true] {
                XCTAssertEqual(Availability.of(isKept: kept, online: online), (online || kept) ? .available : .setBack)
            }
        }
        XCTAssertEqual(Availability.setBackOpacity, 0.42)
    }
}

/// The files a page loads, found in odd but valid HTML and CSS.
final class DeepPageAssetsTests: XCTestCase {
    let page = URL(string: "https://artificial-minds.org/a/b.html")!
    func found(_ html: String) -> Set<String> { Set(PageAssets.fromHTML(html, page: page).map(\.absoluteString)) }
    func site(_ s: String) -> String { "https://artificial-minds.org/" + s }

    /// Case, quotes, spaces, CR LF and Unicode around the attributes; srcset in all its shapes; only the tags and
    /// attributes the app keeps; only addresses on the site.
    func testOddButValidHTML() {
        let table: [(String, [String])] = [
            ("<IMG SRC='Pic.WEBP'>", ["a/Pic.WEBP"]),
            ("<img\r\n  src = \"x.webp\"\r\n  alt=\"\u{05E9}\u{05DC}\u{05D5}\u{05DD} \u{1F44B} e\u{301}\u{200B}\">", ["a/x.webp"]),
            ("<img data-src=\"lazy.webp\">", []),
            ("<img data-src=\"lazy.webp\" src=\"real.webp\">", ["a/real.webp"]),
            ("<img srcset=\"  a.webp 1x,\n\tb.webp 2x , ,c.webp\">", ["a/a.webp", "a/b.webp", "a/c.webp"]),
            ("<picture><source srcset=\"/s/1.avif 600w, /s/2.avif 1200w\" type=\"image/avif\"><img src=\"f.jpg\"></picture>",
             ["s/1.avif", "s/2.avif", "a/f.jpg"]),
            ("<video poster=\"p.jpg\" controls><source src=\"v.mp4\" type=\"video/mp4\"></video>", ["a/p.jpg", "a/v.mp4"]),
            ("<audio src=\"/s.mp3\"></audio><script type=\"module\" src=\"/app.mjs\"></script>", ["s.mp3", "app.mjs"]),
            ("<iframe src=\"frame.html\"></iframe><embed src=\"e.swf\"><a href=\"link.html\">x</a><track src=\"t.vtt\">", []),
            ("<img src=\"https://cdn.example/x.webp\"><img src=\"//evil.example/y.webp\"><img src=\"//artificial-minds.org/z.webp\">", ["z.webp"]),
            ("<img src=\"data:image/png;base64,AAA\"><img src=\"blob:x\"><img src=\"#frag\"><img src=\"javascript:void(0)\"><img src=\"\"><img src=\"  \">", []),
            ("<img src=\"mailto:a@b.co\"><img src=\"tel:+1555\"><img src=\"https://artificial-minds.org.evil.example/x.webp\">", []),
            ("<img src=\"x.webp?v=1&amp;w=2#top\">", ["a/x.webp?v=1&w=2"]),
            ("<img src=\"x.webp\"><img src=\"./x.webp\"><img src=\"x.webp#a\"><img src=\"/a/x.webp\">", ["a/x.webp"]),
            ("<link rel=\"stylesheet\" href=\"/s.css\"><link rel=\"icon\" href=\"/i.png\"><link rel=\"preload\" href=\"/f.woff2\"><LINK REL=STYLESHEET HREF='/t.css'>",
             ["s.css", "t.css"]),
            ("<div style=\"background-image:url( 'bg.webp' )\"></div><style>.x{background:URL(\"/u.png\")}</style>", ["a/bg.webp", "u.png"]),
            ("<div data-full=\"/big.webp\" data-layers='/l.webp'></div>", ["big.webp", "l.webp"]),
            ("<span class=\"dg\" data-full=\"45000000\">45 million</span>", []),
            // Where the Light Begins puts its ten drawings together in a script (30 December 2026).
            ("<script>f('<li><img src=\"c08-'+d[1]+'.webp\" alt=\"\">'+t+'<img src=\"whole.webp\">')</script>", ["a/whole.webp"]),
            ("<img src=\"my pic.webp\">", ["a/my%20pic.webp"]),
            ("<img src=\"https://www.artificial-minds.org/w.webp\">", ["https://www.artificial-minds.org/w.webp"]),
            ("<img src=\"amsite://artificial-minds.org/m.webp\">", ["m.webp"]),
            ("", []), ("<", []), ("<img", []), ("<img src=", []), ("<img src=\"unclosed.webp", []), ("\u{FEFF}<p>\u{0}</p>", []),
        ]
        var smallest = DSSSmallest()
        for (html, want) in table {
            let w = Set(want.map { $0.hasPrefix("https://") ? $0 : site($0) })
            let got = found(html)
            if got != w { smallest.note(html.count, "\(html.debugDescription) gave \(got.sorted()), want \(w.sorted())") }
            XCTAssertEqual(got, w, html.debugDescription)
        }
        smallest.report("PageAssets odd HTML")
    }

    /// A ">" inside a quoted attribute is valid HTML (an alt text like "before -> after", a title "a > b"); the
    /// picture or style sheet in that tag is still one of the page's files.
    func testGreaterThanInsideAQuotedAttribute() {
        let cases: [(String, String)] = [
            ("<img alt=\"before -> after\" src=\"pic.webp\">", "a/pic.webp"),
            ("<img alt='x > y' srcset=\"s.webp 2x\">", "a/s.webp"),
            ("<link title=\"a > b\" rel=\"stylesheet\" href=\"/s.css\">", "s.css"),
            ("<video title=\"1 > 0\" poster=\"p.jpg\"></video>", "a/p.jpg"),
        ]
        var smallest = DSSSmallest()
        for (html, want) in cases {
            let got = found(html)
            if !got.contains(site(want)) { smallest.note(html.count, "\(html) gave \(got.sorted()), missing \(site(want))") }
            XCTAssertTrue(got.contains(site(want)), "\(html) gave \(got.sorted())")
        }
        smallest.report("PageAssets quoted >")
    }

    /// srcset candidates may be separated by any white space, a CR LF line break included (a page saved with Windows
    /// line endings, a srcset written one candidate per line): every candidate is still one of the page's files.
    func testSrcsetCandidatesAfterACRLFLineBreak() {
        let html = "<img src=\"a.webp\"\r\n     srcset=\"a-600.webp 600w,\r\n             a-1200.webp 1200w,\r\n             a-2400.webp 2400w\">"
        let got = found(html)
        let want = Set(["a/a.webp", "a/a-600.webp", "a/a-1200.webp", "a/a-2400.webp"].map(site))
        if got != want { print("DEEP srcset CRLF: \(html.debugDescription) gave \(got.sorted())") }
        XCTAssertEqual(got, want)
    }

    /// Well-formed generated pages: every file named in a kept tag and attribute is found, once, and nothing else.
    func testGeneratedWellFormedPagesGiveEveryFile() {
        var smallest = DSSSmallest()
        for seed in 0..<300 {
            var r = DSSRandom(seed: UInt64(seed))
            var html = "<!doctype html>\r\n<html><head>"
            var want = Set<String>()
            for k in 0..<r.int(in: 0...25) {
                let name = "f\(seed)-\(k)"
                let q = r.pick(["\"", "'"])
                let sp = r.pick([" ", "  ", "\n", "\r\n  "])
                let text = r.pick(["", "plain words", "\u{05E9}\u{05DC}\u{05D5}\u{05DD}", "e\u{301}\u{200B}", "\u{1F469}\u{200D}\u{1F467}", "a < b", "x\r\ny"])
                switch r.int(8) {
                case 0: html += "<img\(sp)alt=\(q)\(text.replacingOccurrences(of: "<", with: "&lt;"))\(q) src=\(q)\(name).webp\(q)>"; want.insert(site("a/\(name).webp"))
                case 1: html += "<IMG SRC=\(q)/i/\(name).png\(q)>"; want.insert(site("i/\(name).png"))
                case 2: html += "<source srcset=\(q)\(name)-1.avif 1x,\(r.pick(["", " ", "\n", "\t "]))\(name)-2.avif 2x\(q)>"; want.formUnion([site("a/\(name)-1.avif"), site("a/\(name)-2.avif")])
                case 3: html += "<link rel=\(q)stylesheet\(q)\(sp) href=\(q)/c/\(name).css\(q)>"; want.insert(site("c/\(name).css"))
                case 4: html += "<p style=\(q)background:url(\(name).jpg)\(q)>\(text.replacingOccurrences(of: "<", with: "&lt;"))</p>"; want.insert(site("a/\(name).jpg"))
                case 5: html += "<a href=\(q)\(name).html\(q)>\(text.replacingOccurrences(of: "<", with: "&lt;"))</a>"   // links are not files
                case 6: html += "<img src=\(q)https://elsewhere.example/\(name).webp\(q)>"
                default: html += "<video poster=\(q)\(name).jpg\(q)\(sp)><source src=\(q)\(name).mp4\(q)></video>"; want.formUnion([site("a/\(name).jpg"), site("a/\(name).mp4")])
                }
                html += r.pick(["", "\n", "\r\n", " text ", "<br>"])
            }
            html += "</head></html>"
            let list = PageAssets.fromHTML(html, page: page)
            let got = Set(list.map(\.absoluteString))
            if got != want || list.count != got.count { smallest.note(html.count, "\(html.debugDescription): missing \(want.subtracting(got).sorted()), extra \(got.subtracting(want).sorted())") }
            XCTAssertEqual(got, want, "seed \(seed)")
            XCTAssertEqual(list.count, got.count, "seed \(seed): a file listed twice")
        }
        smallest.report("PageAssets generated pages")
    }

    /// Random tag soup (stray brackets and quotes, Unicode, CR LF, NUL): never a crash, and everything found is an
    /// https address on the site, with no fragment, each once.
    func testTagSoupGivesOnlyCleanSiteAddresses() {
        let pieces = ["<img src=\"", "<img src='", "\">", "'>", "<", ">", "\"", "'", "=", " src=", " srcset=\"", ",", " 2x",
                      "<link rel=stylesheet href=\"", "url(", ")", "url('", "<style>", "</style>", "#", "?", "&amp;", "../",
                      "//", "https://artificial-minds.org/", "https://evil.example/", "amsite://artificial-minds.org/",
                      "data:", "javascript:", "x.webp", "y.css", "\u{05E9}", "e\u{301}", "\u{200B}", "\u{1F600}", "\r\n", "\u{0}",
                      " ", "%", "%2e%2e/", "\\", "poster=\"", "data-full=\"", "<source srcset='"]
        var smallest = DSSSmallest()
        for seed in 0..<500 {
            var r = DSSRandom(seed: UInt64(seed))
            var html = ""
            for _ in 0..<r.int(in: 0...60) { html += r.pick(pieces) }
            let list = PageAssets.fromHTML(html, page: page)
            var bad: [String] = []
            for u in list {
                if u.scheme != "https" { bad.append("scheme \(u)") }
                if !SiteURL.isOwn(u) { bad.append("off the site \(u)") }
                if u.fragment != nil { bad.append("fragment \(u)") }
            }
            if Set(list.map { SiteURL.key($0) }).count != list.count { bad.append("a file twice") }
            if !bad.isEmpty { smallest.note(html.count, "\(html.debugDescription): \(bad)") }
            XCTAssertEqual(bad, [], "seed \(seed)")
            // CSS read the same way.
            for u in PageAssets.fromCSS(html, sheet: page) {
                XCTAssertTrue(u.scheme == "https" && SiteURL.isOwn(u) && u.fragment == nil, "seed \(seed): \(u)")
            }
        }
        smallest.report("PageAssets tag soup")
    }

    /// Style sheets: url() with and without quotes and spaces, in any case, @font-face lists, a fragment or query
    /// after a font, and data: addresses left out.
    func testOddCSS() {
        let sheet = URL(string: "https://artificial-minds.org/design/fonts/fonts.css")!
        let css = """
        @font-face{font-family:x;src:url(iowan.eot#iefix) format('embedded-opentype'),URL( "iowan.woff2" ) format("woff2"),\r\n url('../../img/x.woff')}
        .a{background:url(data:image/png;base64,AAAA)} .b{background:url( )} .c{background:url(#g)}
        .d{background-image:image-set(url("/i/1x.webp") 1x, url('/i/2x.webp') 2x)} .e::after{content:"url(not-a-file"}
        """
        XCTAssertEqual(Set(PageAssets.fromCSS(css, sheet: sheet).map(\.absoluteString)),
                       ["https://artificial-minds.org/design/fonts/iowan.eot", "https://artificial-minds.org/design/fonts/iowan.woff2",
                        "https://artificial-minds.org/img/x.woff", "https://artificial-minds.org/i/1x.webp", "https://artificial-minds.org/i/2x.webp"])
        XCTAssertEqual(PageAssets.fromCSS("", sheet: sheet), [])
    }

    /// A page at the size limit of a kept page (1.5 MB) with three thousand pictures is read in good time, and
    /// every picture is found.
    func testALargePageIsReadInGoodTime() {
        var html = "<html><body>"
        for k in 0..<3_000 {
            html += "<figure><img alt=\"picture \(k)\" src=\"/big/\(k).webp\" srcset=\"/big/\(k)-600.webp 600w, /big/\(k)-1200.webp 1200w\"></figure>"
            html += "<p>" + String(repeating: "words \u{05E9} ", count: 30) + "</p>\r\n"
        }
        html += "</body></html>"
        XCTAssertGreaterThan(html.utf8.count, 1_000_000)
        let start = Date()
        let got = PageAssets.fromHTML(html, page: page)
        let secs = Date().timeIntervalSince(start)
        if secs >= 30 { print("DEEP PageAssets: \(html.utf8.count) bytes took \(Int(secs)) s") }
        XCTAssertEqual(got.count, 9_000)
        XCTAssertLessThan(secs, 30, "reading one large page took \(secs) s")
    }
}
