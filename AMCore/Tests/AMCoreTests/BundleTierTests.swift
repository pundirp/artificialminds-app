import XCTest
@testable import AMCore

/// Sitting 14: every page the app opens is carried in the app (Pages/) and served from there at once.
final class BundleTierTests: XCTestCase {
    func testBundledPageAnswersWithNoNetwork() async throws {
        let dir = tempDir()
        let page = URL(string: "https://artificial-minds.org/a/essay.html")!
        let html = Data("<p>hello</p>".utf8)
        try html.write(to: dir.appendingPathComponent("p.html"))
        let h = SHA256Hex.hash(html)
        let net = FakeNetwork()
        let f = Fetcher(client: net, store: try FileStore(root: tempDir()),
                        bundle: [SiteURL.key(page): BundledFile(file: dir.appendingPathComponent("p.html"), hash: h)])
        let got = try await f.file(page, expected: h)
        XCTAssertEqual(got.provenance, .bundle)
        XCTAssertEqual(got.data, html)
        let none = try await f.file(page, expected: nil)
        XCTAssertEqual(none.provenance, .bundle)
        let asked = await net.requests().count
        XCTAssertEqual(asked, 0, "the network is not asked")
        XCTAssertTrue(f.carries(page, hash: h))
        XCTAssertFalse(f.carries(page, hash: String(repeating: "c", count: 64)))
    }

    /// A newer page than the one carried: the carried copy answers at once, and the network is asked behind it.
    func testOlderCopyAnswersAtOnceAndIsRefreshed() async throws {
        let dir = tempDir()
        let page = URL(string: "https://artificial-minds.org/a/essay.html")!
        let old = Data("<p>old</p>".utf8), new = Data("<p>new</p>".utf8)
        try old.write(to: dir.appendingPathComponent("p.html"))
        let net = FakeNetwork()
        await net.on(page.absoluteString, .success(HTTPResponse(status: 200, body: new)))
        let store = try FileStore(root: tempDir())
        let f = Fetcher(client: net, store: store,
                        bundle: [SiteURL.key(page): BundledFile(file: dir.appendingPathComponent("p.html"), hash: SHA256Hex.hash(old))])
        let first = try await f.file(page, expected: SHA256Hex.hash(new))
        XCTAssertEqual(first.data, old)
        XCTAssertEqual(first.provenance, .staleStore)
        for _ in 0..<50 where !store.has(SHA256Hex.hash(new)) { try await Task.sleep(for: .milliseconds(20)) }
        let second = try await f.file(page, expected: SHA256Hex.hash(new))
        XCTAssertEqual(second.data, new)
        XCTAssertEqual(second.provenance, .store)
    }

    /// The real bundle: every page the index lists is carried, with the index's hash, and every file named exists.
    func testEveryPageIsCarriedWithTheIndexHash() throws {
        let dir = StarterTests.starter.deletingLastPathComponent().appendingPathComponent("Pages")
        let carried = BundledFile.manifest(in: dir)
        XCTAssertGreaterThan(carried.count, 100)
        for (_, b) in carried { XCTAssertTrue(FileManager.default.fileExists(atPath: b.file.path), b.file.lastPathComponent) }
        let index = try IndexDecoder.decode(Data(contentsOf: StarterTests.starter.appendingPathComponent("app.json")))
        for p in index.pieces where p.status.isShown && (p.kind == .essay || p.kind == .experiment) {
            let b = carried[SiteURL.key(p.url)]
            XCTAssertNotNil(b, p.id)
            XCTAssertEqual(b?.hash, p.hash, p.id)
            if let b { XCTAssertEqual(SHA256Hex.hash(try Data(contentsOf: b.file)), b.hash, p.id) }
        }
    }
}
