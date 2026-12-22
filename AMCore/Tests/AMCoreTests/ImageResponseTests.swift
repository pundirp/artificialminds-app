import Foundation
import XCTest
#if canImport(ImageIO)
import ImageIO
#endif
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

    #if os(macOS)
    func testPublishedPrivacyAVIFDownloadsAndSurvivesRelaunch() async throws {
        // Read only the fixture bytes. The Fetcher must exercise the network and disk paths
        // with an empty bundle, as on a fresh launch without starter files.
        let repo = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
        let pages = repo.appendingPathComponent("Pages")
        let url = SiteURL.root.appendingPathComponent("img/privacy/scales-rice-768.avif")
        let record = try XCTUnwrap(BundledFile.manifest(in: pages)[SiteURL.key(url)])
        let bytes = try Data(contentsOf: record.file)
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = try FileStore(root: folder)
        let media = try XCTUnwrap(bytes.range(of: Data("mdat".utf8)))
        let prefixes = [1, 10, 50, 90, 99].map { bytes.count * $0 / 100 } + [media.lowerBound - 4]
        for length in prefixes {
            let partial = Data(bytes.prefix(length))
            let server = ImageResponder(.init(status: 200, headers: ["Content-Type": "image/avif"], body: partial))
            let result = try? await Fetcher(client: server, store: store).file(url, expected: nil)
            XCTAssertNil(result)
            XCTAssertTrue(store.allHashes().isEmpty)
        }
        let client = ImageResponder(.init(status: 200, headers: ["Content-Type": "application/octet-stream"], body: bytes))
        let downloaded = try await Fetcher(client: client, store: store).file(url, expected: record.hash)
        XCTAssertEqual(downloaded.provenance, .network)
        XCTAssertEqual(downloaded.data, bytes)
        var ledger = Ledger()
        ledger.files[SiteURL.key(url)] = record.hash
        let next = Fetcher(client: client, store: store, ledger: ledger)
        let local = await next.localFile(url)
        XCTAssertEqual(local?.data, bytes)
        let hit = try await next.file(url, expected: record.hash)
        XCTAssertEqual(hit.provenance, .store)
        let calls = await client.requests
        XCTAssertEqual(calls, 1)
    }
    #endif

    #if canImport(ImageIO)
    private func jpeg(size: Int, embedded: Bool) throws -> Data {
        var bytes = [UInt8](repeating: 0, count: size * size)
        for i in bytes.indices {
            let row = i / size, col = i % size
            bytes[i] = UInt8(truncatingIfNeeded: row * 3 + col / 4 + col * row / 240)
        }
        let provider = try XCTUnwrap(CGDataProvider(data: Data(bytes) as CFData))
        let image = try XCTUnwrap(CGImage(width: size, height: size, bitsPerComponent: 8, bitsPerPixel: 8,
            bytesPerRow: size, space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGBitmapInfo(rawValue: 0),
            provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent))
        let out = NSMutableData()
        let dest = try XCTUnwrap(CGImageDestinationCreateWithData(out, "public.jpeg" as CFString, 1, nil))
        CGImageDestinationAddImage(dest, image, [kCGImageDestinationLossyCompressionQuality: 0.73,
                                                 kCGImageDestinationEmbedThumbnail: embedded] as CFDictionary)
        XCTAssertTrue(CGImageDestinationFinalize(dest))
        return out as Data
    }

    func testTruncatedJPEGAndLegacyThumbnailApprovals() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let index = Fixture.index
        let url = try XCTUnwrap(index.pictures.first { TodaysPicture.isShown($0, in: index) }?.file)
        for size in [1500, 600] {
            let bytes = try jpeg(size: size, embedded: size == 600)
            let store = try FileStore(root: root.appendingPathComponent(String(size)))
            for pct in [1, 5, 10, 20, 40, 50, 75, 90, 99] {
                let short = Data(bytes.prefix(bytes.count * pct / 100))
                let client = ImageResponder(.init(status: 200, headers: ["Content-Type": "image/jpeg"], body: short))
                let fetcher = Fetcher(client: client, store: store)
                let value = try? await fetcher.file(url, expected: nil)
                XCTAssertNil(value, "Accepted \(size) at \(pct)%")
                let after = await fetcher.currentLedger()
                XCTAssertFalse(KeepPass.galleryComplete(index: index, ledger: after, stored: store.has,
                                                        carries: { $0 != url }))
            }

            // The previous check could verify only the embedded preview inside APP1.
            let hash = try store.put(Data(bytes.prefix(bytes.count / 10)))
            var old = Ledger()
            old.keep.insert(.galleryPictures)
            old.files[SiteURL.key(url)] = hash
            let file = root.appendingPathComponent("legacy.json")
            var json = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(old)) as? [String: Any])
            json.removeValue(forKey: "verifiedImagesV2")
            json["verifiedImages"] = [hash]
            try JSONSerialization.data(withJSONObject: json).write(to: file)
            let trailing = bytes + Data([0, 0, 0])
            let client = ImageResponder(.init(status: 200, body: trailing))
            let recovered = Fetcher(client: client, store: store, ledger: Ledger.load(from: file), ledgerURL: file)
            let stale = await recovered.localFile(url)
            XCTAssertNil(stale)
            let migrated = Ledger.load(from: file)
            XCTAssertTrue(migrated.keep.contains(.galleryPictures))
            XCTAssertNil(migrated.files[SiteURL.key(url)])
            let restored = try await recovered.file(url, expected: nil)
            XCTAssertEqual(restored.data, trailing)
            XCTAssertTrue(Ledger.load(from: file).verifiedImages.contains(restored.hash))
        }
    }
    #endif

    func testPortalNeverCachedAsPicture() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let store = try FileStore(root: root)
        let url = SiteURL.root.appendingPathComponent("sample.webp")
        for (type, body) in [("text/HTML; charset=utf-8", Data("Sign in".utf8)), ("application/octet-stream", html),
                             ("image/jpeg", Data("<div>Sign in</div>".utf8)),
                             ("application/octet-stream", Data("<?xml version=\"1.0\"?><html>Sign in</html>".utf8)),
                             ("image/jpeg", Data(("<!--" + String(repeating: " ", count: 2100) + "--><html>Login</html>").utf8)),
                             ("text/plain", Data("Access denied".utf8)),
                             ("application/json", Data("{\"error\":\"retry\"}".utf8)),
                             ("image/png", png.prefix(16)), ("image/png", png.dropLast(8))] {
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
        XCTAssertTrue(Ledger.load(from: file).verifiedImages.contains(got.hash))
        let next = Fetcher(client: client, store: store, ledger: Ledger.load(from: file))
        let cached = try await next.file(url, expected: nil)
        XCTAssertEqual(cached.provenance, .store)
        XCTAssertEqual(cached.data, png)
        let requests = await client.requests
        XCTAssertEqual(requests, 1)
    }

    func testRestoringPageCannotResurrectMissingImageAliases() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let store = try FileStore(root: root)
        let index = Fixture.index
        let full = try XCTUnwrap(index.pictures.first { TodaysPicture.isShown($0, in: index) }?.file)
        let small = SiteURL.root.appendingPathComponent("thumb.webp")
        let page = SiteURL.root.appendingPathComponent("page.html")
        let hash = try store.put(html)
        var old = Ledger()
        old.keep.insert(.galleryPictures)
        for url in [full, small, page] { old.files[SiteURL.key(url)] = hash }
        old.verifiedImages.insert(hash) // missing blobs must be detached even if previously marked
        store.remove(hash)
        let client = ImageResponder(.init(status: 200, headers: ["Content-Type": "text/html"], body: html))
        let fetcher = Fetcher(client: client, store: store, ledger: old)
        _ = await fetcher.currentLedger()
        let restored = try await fetcher.file(page, expected: nil)
        XCTAssertEqual(restored.data, html)
        let local = await fetcher.localFile(full)
        let cached = try? await fetcher.file(full, expected: nil)
        let expected = try? await fetcher.file(small, expected: hash)
        XCTAssertNil(local)
        XCTAssertNil(cached)
        XCTAssertNil(expected)
        let after = await fetcher.currentLedger()
        XCTAssertEqual(after.files, [SiteURL.key(page): hash])
        XCTAssertFalse(KeepPass.galleryComplete(index: index, ledger: after, stored: store.has, carries: { $0 != full }))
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
