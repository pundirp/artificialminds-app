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

/// `Fetcher.imageOnDevice`: the copy `file` would give, read at once.
final class ImageOnDeviceTests: XCTestCase {
    private func picture(_ name: String) throws -> Data {
        // A whole one-pixel PNG, told apart by bytes after its end.
        var d = Data(base64Encoded: "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==")!
        d.append(Data(name.utf8))
        return d
    }

    func testSeededListedAndMissing() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("image-on-device-" + UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let store = try FileStore(root: root)
        let fetcher = Fetcher(client: Nothing(), store: store)
        let url = URL(string: "https://artificial-minds.org/stillpoint/_img/a-600w.png")!
        XCTAssertNil(fetcher.imageOnDevice(url, expected: nil))
        let old = try picture("old"), new = try picture("new")
        await fetcher.seed([(url, old)])
        XCTAssertEqual(fetcher.imageOnDevice(url, expected: nil)?.data, old)
        let hash = try store.put(new)
        XCTAssertEqual(fetcher.imageOnDevice(url, expected: hash)?.data, new, "the copy the index lists comes first")
        XCTAssertEqual(fetcher.imageOnDevice(url, expected: String(repeating: "0", count: 64))?.data, old, "else the copy that is here")
        let page = URL(string: "https://artificial-minds.org/stillpoint/_img/b-600w.png")!
        await fetcher.seed([(page, Data("<html>sign in</html>".utf8))])
        XCTAssertNil(fetcher.imageOnDevice(page, expected: nil), "a page kept as a picture is no picture")
    }

    private struct Nothing: HTTPClient {
        func send(_ request: HTTPRequest) async throws -> HTTPResponse { throw NetError.offline }
    }
}
