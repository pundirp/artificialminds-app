import Foundation
import XCTest
@testable import AMCore

private actor ImageResponder: HTTPClient {
    var response: HTTPResponse
    private(set) var requests = 0
    init(_ response: HTTPResponse) { self.response = response }
    func send(_ request: HTTPRequest) async throws -> HTTPResponse {
        requests += 1
        return response
    }
}

final class ImageResponseTests: XCTestCase {
    private let png = Data(base64Encoded: "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=")!
    private let html = Data("\u{FEFF}  <!-- login -->\n<!DOCTYPE HTML><html><body>Sign in</body></html>".utf8)

    func testPortalNeverCachedAsPicture() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let store = try FileStore(root: root)
        let url = SiteURL.root.appendingPathComponent("sample.webp")
        for (type, body) in [("text/HTML; charset=utf-8", Data("Sign in".utf8)), ("application/octet-stream", html)] {
            let client = ImageResponder(.init(status: 200, headers: ["Content-Type": type], body: body))
            let fetcher = Fetcher(client: client, store: store)
            do {
                _ = try await fetcher.file(url, expected: nil)
                XCTFail("An HTML response cannot satisfy an image request")
            } catch is NetError {}
            let ledger = await fetcher.currentLedger()
            XCTAssertNil(ledger.files[SiteURL.key(url)])
            XCTAssertTrue(store.allHashes().isEmpty)
        }
    }

    func testLegacyPortalEntryIsRefetchedAndKeepRecovers() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let store = try FileStore(root: root)
        let index = Fixture.index
        let url = try XCTUnwrap(index.pictures.first { TodaysPicture.isShown($0, in: index) }?.file)
        let page = SiteURL.root.appendingPathComponent("sample.html")
        let oldHash = try store.put(html)
        var old = Ledger()
        old.keep.insert(.galleryPictures)
        old.files = [SiteURL.key(url): oldHash, SiteURL.key(page): oldHash]
        let file = root.appendingPathComponent("ledger.json")
        try old.save(to: file)
        let client = ImageResponder(.init(status: 200, headers: ["Content-Type": "application/octet-stream"], body: png))
        let fetcher = Fetcher(client: client, store: store, ledger: Ledger.load(from: file), ledgerURL: file)
        let before = await fetcher.currentLedger()
        let local = await fetcher.localFile(url)
        XCTAssertNil(local)
        XCTAssertEqual(before.keep, [.galleryPictures])
        XCTAssertEqual(before, Ledger.load(from: file))
        XCTAssertEqual(before.files[SiteURL.key(page)], oldHash)
        XCTAssertEqual(store.data(oldHash), html, "Do not delete a hash referenced by another address")
        XCTAssertFalse(KeepPass.galleryComplete(index: index, ledger: before, stored: store.has, carries: { $0 != url }))
        let plan = OfflinePolicy.plan(index: index, ledger: before, stored: store.allHashes())
        XCTAssertTrue(plan.prefetch.contains { $0.url == url })
        let got = try await fetcher.file(url, expected: nil)
        XCTAssertEqual(got.data, png)
        XCTAssertEqual(got.provenance, .network)
        let after = await fetcher.currentLedger()
        XCTAssertTrue(KeepPass.galleryComplete(index: index, ledger: after, stored: store.has, carries: { $0 != url }))
        let next = Fetcher(client: client, store: store, ledger: Ledger.load(from: file))
        let cached = try await next.file(url, expected: nil)
        XCTAssertEqual(cached.provenance, .store)
        XCTAssertEqual(cached.data, png)
        let requests = await client.requests
        XCTAssertEqual(requests, 1)
    }

    func testVectorImagesAndHTMLPagesRemainValid() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let store = try FileStore(root: root)
        let vector = Data("<svg xmlns=\"http://www.w3.org/2000/svg\"><title>Test</title></svg>".utf8)
        for (path, data) in [("art.svg", vector), ("sample.html", html)] {
            let client = ImageResponder(.init(status: 200, body: data))
            let fetcher = Fetcher(client: client, store: store)
            let value = try await fetcher.file(SiteURL.root.appendingPathComponent(path), expected: nil)
            XCTAssertEqual(value.data, data)
            XCTAssertEqual(store.data(value.hash), data)
        }
    }
}
