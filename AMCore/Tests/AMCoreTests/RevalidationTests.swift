import Foundation
import XCTest
@testable import AMCore

private actor DelayedRefreshClient: HTTPClient {
    private var pending: CheckedContinuation<HTTPResponse, Never>?
    private var started: CheckedContinuation<Void, Never>?
    private(set) var count = 0

    func send(_ request: HTTPRequest) async throws -> HTTPResponse {
        count += 1
        if count > 1 {
            return HTTPResponse(status: 200, body: Data((count == 2 ? "foreground" : "new download").utf8))
        }
        return await withCheckedContinuation { continuation in
            pending = continuation
            started?.resume()
            started = nil
        }
    }

    func waitForRequest() async {
        if count == 0 { await withCheckedContinuation { started = $0 } }
    }

    func finish(status: Int) {
        pending?.resume(returning: HTTPResponse(status: status, body: Data("new download".utf8)))
        pending = nil
    }
}

final class RevalidationTests: XCTestCase {
    func testLowDataStopsRetriesAndLateWritesButAllowsForegroundReads() async throws {
        for status in [503, 200] {
            let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
            defer { try? FileManager.default.removeItem(at: folder) }
            let store = try FileStore(root: folder)
            let client = DelayedRefreshClient()
            let fetcher = Fetcher(client: client, store: store)
            let page = SiteURL.root.appendingPathComponent("newest.html")
            let key = SiteURL.key(page)
            let old = Data("old".utf8)
            let fresh = Data("new download".utf8)
            let expected = SHA256Hex.hash(fresh)
            _ = await fetcher.seed([(url: page, data: old)])
            let first = try await fetcher.file(page, expected: expected)
            XCTAssertEqual(first.provenance, .staleStore)
            let task = await fetcher.revalidating[key]
            let pending = try XCTUnwrap(task)
            await client.waitForRequest()
            await fetcher.setLowDataMode(true)
            await client.finish(status: status)
            await pending.value

            let again = try await fetcher.file(page, expected: expected)
            XCTAssertEqual(again.data, old)
            let count = await client.count
            let paused = await fetcher.revalidating.isEmpty
            XCTAssertEqual(count, 1)
            XCTAssertTrue(paused)
            let foreground = try await fetcher.file(SiteURL.root.appendingPathComponent("another.html"), expected: nil)
            XCTAssertEqual(foreground.data, Data("foreground".utf8))
            XCTAssertEqual(foreground.provenance, .network)

            await fetcher.setLowDataMode(false)
            let next = try await fetcher.file(page, expected: expected)
            XCTAssertEqual(next.provenance, .staleStore)
            let active = await fetcher.revalidating[key]
            await active?.value
            let resumed = await client.count
            let latest = await fetcher.localFile(page)
            XCTAssertEqual(resumed, 3)
            XCTAssertEqual(latest?.data, fresh)
        }
    }
}
