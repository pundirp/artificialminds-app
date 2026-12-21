import Foundation
import XCTest
@testable import AMCore

final class StarterRecoveryTests: XCTestCase {
    private let starter = Data(base64Encoded: "UklGRiIAAABXRUJQVlA4IBYAAAAwAQCdASoBAAEADsD+JaQAA3AAAAAA")!
    private let replacement = Data(base64Encoded: "UklGRhoAAABXRUJQVlA4TA0AAAAvAAAAEAcQERGIiP4HAA==")!

    func testRepairsMissingHomeImageOfflineWithoutReplacingOtherBytes() async throws {
        let root = tempDir()
        defer { try? FileManager.default.removeItem(at: root) }
        let store = try FileStore(root: root)
        let url = root.appendingPathComponent("ledger.json")
        let art = try HomeArt.decode(Data(contentsOf: StarterTests.starter.appendingPathComponent("home-art.json")))
        let card = try XCTUnwrap(art.cards.first { $0.pics.count >= 2 })
        let missing = card.pics[0].url, updated = card.pics[1].url
        let net = FakeNetwork()
        let original = Fetcher(client: net, store: store, ledgerURL: url)
        _ = await original.seed([(missing, starter), (updated, replacement)])
        store.remove(SHA256Hex.hash(starter))

        let f = Fetcher(client: net, store: store, ledger: Ledger.load(from: url), ledgerURL: url)
        let ledger = await f.currentLedger()
        XCTAssertNil(ledger.files[SiteURL.key(missing)])
        XCTAssertNotNil(ledger.files[SiteURL.key(updated)])
        let repair = StarterRecovery.images(index: Fixture.index, art: art, ledger: ledger) { keys in
            XCTAssertTrue(keys.contains(SiteURL.key(missing)))
            XCTAssertFalse(keys.contains(SiteURL.key(updated)))
            return [(missing, starter), (updated, starter)]
        }
        XCTAssertEqual(repair.map(\.url), [missing])
        let count = await f.seed(repair)
        XCTAssertEqual(count, 1)
        let restored = try await f.file(missing, expected: nil)
        let kept = try await f.file(updated, expected: nil)
        XCTAssertEqual(restored.data, starter)
        XCTAssertEqual(kept.data, replacement)
        let requests = await net.requests()
        XCTAssertTrue(requests.isEmpty)

        var index = Fixture.index
        for i in index.pieces.indices { index.pieces[i].status = .withdrawn }
        index.pictures = []
        _ = StarterRecovery.images(index: index, art: art, ledger: Ledger()) { _ in
            XCTFail("withdrawn artwork must not be read")
            return []
        }
    }

    func testOnlyVisibleThumbnailWithMatchingHashIsRestored() throws {
        var index = Fixture.index
        index.pictures = Array(index.pictures.prefix(5))
        index.pictures[0].retired = PieceDate(year: 2026, month: 12, day: 1)
        index.retired = [.init(id: index.pictures[1].id, date: nil)]
        index.pictures[2].sizes = [:]
        let stale = index.pictures[3].smallFile
        let current = index.pictures[4].smallFile
        index.files = [stale, current].map { FileRef(url: $0, hash: SHA256Hex.hash(starter), bytes: nil) }
        let repair = StarterRecovery.images(index: index, art: HomeArt(), ledger: Ledger()) { keys in
            XCTAssertEqual(keys, Set([stale, current].map(SiteURL.key)))
            return [(stale, replacement), (current, starter)]
        }
        XCTAssertEqual(repair.map(\.url), [current])
        var complete = Ledger()
        complete.files = [SiteURL.key(stale): "saved", SiteURL.key(current): "saved"]
        _ = StarterRecovery.images(index: index, art: HomeArt(), ledger: complete) { _ in
            XCTFail("a complete store should not read the Starter manifest")
            return []
        }
    }
}
