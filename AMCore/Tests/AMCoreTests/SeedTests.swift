import XCTest
@testable import AMCore

final class SeedTests: XCTestCase {
    /// The bundled files answer with no connection, by address, and are not seeded twice.
    func testSeededFilesOpenOffline() async throws {
        let net = FakeNetwork()   // answers nothing: every request fails
        let f = Fetcher(client: net, store: try FileStore(root: tempDir()))
        let page = URL(string: "https://artificial-minds.org/a/essay.html")!
        let pic = URL(string: "https://artificial-minds.org/a/hero.webp")!
        let html = Data("<img src=\"hero.webp\">".utf8)
        let n = await f.seed([(page, html), (pic, ImageFixtures.webP)])
        XCTAssertEqual(n, 2)
        let got = try await f.file(pic, expected: nil)
        XCTAssertEqual(got.data, ImageFixtures.webP)
        let pageData = try await f.file(page, expected: nil).data
        XCTAssertEqual(pageData, html)
        let assets = await f.currentLedger().assets(of: page)
        XCTAssertEqual(assets, [pic])
        let again = await f.seed([(pic, ImageFixtures.otherWebP)])
        XCTAssertEqual(again, 0, "a kept copy is not replaced")
        let kept = await f.localFile(pic)
        XCTAssertEqual(kept?.data, ImageFixtures.webP)
        let requests = await net.requests()
        XCTAssertTrue(requests.isEmpty)
    }

    /// The real bundle: its manifest names files that exist, and every Home picture is in it.
    func testTheBundleIsWhole() throws {
        let dir = StarterTests.starter.appendingPathComponent("files")
        let m = try JSONSerialization.jsonObject(with: Data(contentsOf: dir.appendingPathComponent("manifest.json"))) as! [String: Any]
        let files = m["files"] as! [String: String]
        for (_, name) in files { XCTAssertTrue(FileManager.default.fileExists(atPath: dir.appendingPathComponent(name).path), name) }
        let art = try HomeArt.decode(Data(contentsOf: StarterTests.starter.appendingPathComponent("home-art.json")))
        for c in art.cards { for p in c.pics { XCTAssertNotNil(files[p.url.absoluteString], p.url.lastPathComponent) } }
        let index = try IndexDecoder.decode(Data(contentsOf: StarterTests.starter.appendingPathComponent("app.json")))
        for p in index.pictures where p.retired == nil { XCTAssertNotNil(files[p.smallFile.absoluteString], p.id) }
    }
}
