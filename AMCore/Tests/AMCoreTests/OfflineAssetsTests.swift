import XCTest
@testable import AMCore

final class OfflineAssetsTests: XCTestCase {
    let law = URL(string: "https://artificial-minds.org/artificial-minds-and-the-law/artificial-minds-and-the-law.html")!

    func testTheLawEssaysFiles() throws {
        let html = String(decoding: Fixture.data("pages/artificial-minds-and-the-law.html"), as: UTF8.self)
        let urls = PageAssets.fromHTML(html, page: law).map(\.absoluteString)
        XCTAssertTrue(urls.contains("https://artificial-minds.org/artificial-minds-and-the-law/ai-personhood-art/hero-cutter-white-740.webp"))
        XCTAssertTrue(urls.contains("https://artificial-minds.org/artificial-minds-and-the-law/ai-personhood-art/hero-cutter-white-1536.webp"))
        XCTAssertTrue(urls.contains("https://artificial-minds.org/artificial-minds-and-the-law/ai-personhood-art/hero-cutter-layers-1536.webp"))
        XCTAssertTrue(urls.contains("https://artificial-minds.org/design/fonts/fonts.css"))
        XCTAssertFalse(urls.contains { $0.contains("goatcounter") || $0.contains("zgo.at") }, "outside scripts are never kept")
        XCTAssertFalse(urls.contains { $0.hasSuffix(".ico") || $0.contains("icon-brain") }, "icons are not the page's files")
        XCTAssertEqual(Set(urls).count, urls.count)
    }

    func testCSSFonts() {
        let css = "@font-face{src:url('iowan.woff2') format('woff2'), url(\"x.woff\")} .a{background:url(data:image/png;base64,AA)}"
        let sheet = URL(string: "https://artificial-minds.org/design/fonts/fonts.css")!
        XCTAssertEqual(PageAssets.fromCSS(css, sheet: sheet).map(\.absoluteString),
                       ["https://artificial-minds.org/design/fonts/iowan.woff2", "https://artificial-minds.org/design/fonts/x.woff"])
    }

    func testKeptPagesBringTheirFiles() throws {
        let index = Fixture.index
        var ledger = Ledger()
        ledger.keep = [.essaysAndExperiments]
        let css = URL(string: "https://artificial-minds.org/design/fonts/fonts.css")!
        let font = URL(string: "https://artificial-minds.org/design/fonts/iowan.woff2")!
        let hero = URL(string: "https://artificial-minds.org/artificial-minds-and-the-law/ai-personhood-art/hero.webp")!
        ledger.assets[SiteURL.key(law)] = [hero, css]
        ledger.assets[SiteURL.key(css)] = [font]
        let plan = OfflinePolicy.plan(index: index, ledger: ledger, stored: [])
        let wanted = Set(plan.prefetch.map(\.url))
        XCTAssertTrue(wanted.contains(hero)); XCTAssertTrue(wanted.contains(css)); XCTAssertTrue(wanted.contains(font))
    }

    func testFetcherLearnsAPagesFiles() async throws {
        let client = FakeNetwork()
        let html = "<html><img src=\"a.webp\" srcset=\"a.webp 1x, b.webp 2x\"><link rel=stylesheet href=\"/s.css\"></html>"
        await client.on(law.absoluteString, .success(HTTPResponse(status: 200, body: Data(html.utf8))))
        let f = Fetcher(client: client, store: try FileStore(root: tempDir()))
        _ = try await f.file(law, expected: nil)
        let l = await f.currentLedger()
        XCTAssertEqual(l.assets(of: law).map(\.lastPathComponent), ["a.webp", "b.webp", "s.css"])
        // An old ledger without assets still loads.
        XCTAssertNoThrow(try JSONDecoder().decode(Ledger.self, from: Data(#"{"files":{},"opened":{},"keep":[]}"#.utf8)))
    }
}
