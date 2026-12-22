import Foundation
import XCTest
@testable import AMCore

/// QA-039. Model an HTTP response already in flight when the reader removes a Keep.
/// The first answer deliberately ignores task cancellation, just like an already delivered 200.
private actor DelayedGalleryClient: HTTPClient {
    private var pending: CheckedContinuation<HTTPResponse, Never>?
    private var started: CheckedContinuation<Void, Never>?
    private(set) var count = 0

    func send(_ request: HTTPRequest) async throws -> HTTPResponse {
        count += 1
        if count > 1 { return HTTPResponse(status: 200, body: Data("new download".utf8)) }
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
        pending?.resume(returning: HTTPResponse(status: status, body: Data("late download".utf8)))
        pending = nil
    }
}

final class FetcherCancellationTests: XCTestCase {
    private func checkRemoval(status: Int, fetchAgain: Bool) async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = try FileStore(root: folder)
        let ledgerURL = folder.appendingPathComponent("ledger.json")
        let client = DelayedGalleryClient()
        let fetcher = Fetcher(client: client, store: store, ledgerURL: ledgerURL)
        let url = URL(string: "https://artificial-minds.org/gallery/test.bin")!
        await fetcher.updateLedger { $0.keep.insert(.galleryPictures) }
        let old = Task { try await fetcher.file(url, expected: nil) }
        await client.waitForRequest()

        await fetcher.updateLedger { $0.keep.remove(.galleryPictures) }
        old.cancel()
        // The new pass sees an empty store. It finishes before the old response arrives.
        XCTAssertTrue(store.allHashes().isEmpty)
        if fetchAgain {
            let newer = try await fetcher.file(url, expected: nil)
            XCTAssertEqual(newer.data, Data("new download".utf8))
        }
        await client.finish(status: status)
        do {
            _ = try await old.value
            XCTFail("A cancelled fetch returned a late response")
        } catch is CancellationError {}

        let ledger = Ledger.load(from: ledgerURL)
        let live = await fetcher.currentLedger()
        let calls = await client.count
        XCTAssertEqual(ledger, live)
        XCTAssertFalse(ledger.keep.contains(.galleryPictures))
        XCTAssertEqual(calls, fetchAgain ? 2 : 1)
        let expected = fetchAgain ? SHA256Hex.hash(Data("new download".utf8)) : nil
        XCTAssertEqual(ledger.files[SiteURL.key(url)], expected)
        XCTAssertEqual(store.allHashes(), Set([expected].compactMap { $0 }))
    }

    func testUncancelledRequestStillRetriesAndStores() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = try FileStore(root: folder)
        let client = DelayedGalleryClient()
        let fetcher = Fetcher(client: client, store: store)
        let url = URL(string: "https://artificial-minds.org/gallery/test.bin")!
        let task = Task { try await fetcher.file(url, expected: nil) }
        await client.waitForRequest()
        await client.finish(status: 503)
        let got = try await task.value
        let ledger = await fetcher.currentLedger()
        let count = await client.count
        XCTAssertEqual(count, 2)
        XCTAssertEqual(got.data, Data("new download".utf8))
        XCTAssertEqual(ledger.files[SiteURL.key(url)], got.hash)
        XCTAssertTrue(store.has(got.hash))
    }

    func testLateSuccessDoesNotRepopulateRemovedGallery() async throws {
        try await checkRemoval(status: 200, fetchAgain: false)
    }

    func testCancellationLeavesNewerDownloadAlone() async throws {
        try await checkRemoval(status: 200, fetchAgain: true)
    }

    func testCancelledFetchDoesNotRetry() async throws {
        try await checkRemoval(status: 503, fetchAgain: false)
    }
}
