import Foundation
import XCTest
@testable import AMCore

final class RetiredOriginalTests: XCTestCase {
    func testOfflineCleanupOfRetiredOriginals() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let store = try FileStore(root: root)
        var index = Fixture.index
        index.pictures = Array(index.pictures.prefix(4))
        XCTAssertEqual(index.pictures.count, 4)
        for i in index.pictures.indices {
            index.pictures[i].sizes = [:]
            index.pictures[i].file = SiteURL.root.appendingPathComponent("retired-\(i).bin")
        }
        index.pictures[0].retired = PieceDate(year: 2026, month: 12, day: 1)
        index.retired = [.init(id: index.pictures[1].id, date: nil), .init(id: index.pictures[2].id, date: nil)]
        var ledger = Ledger()
        ledger.keep.insert(.galleryPictures)
        let hashes = try ["dated", "listed", "shared", "shared"].map { try store.put(Data($0.utf8)) }
        for (i, p) in index.pictures.enumerated() { ledger.files[SiteURL.key(p.file)] = hashes[i] }
        let fetcher = Fetcher(client: FakeNetwork(), store: store, ledger: ledger)
        let plan = OfflinePolicy.plan(index: index, ledger: ledger, stored: store.allHashes(), online: false)
        XCTAssertTrue(plan.prefetch.isEmpty)
        XCTAssertEqual(plan.drop, Set(hashes.prefix(2)))
        await KeepPass.finish(plan, index: index, alwaysExtra: [], fetcher: fetcher, store: store)
        XCTAssertEqual(store.allHashes(), [hashes[3]], "Only the visible thumbnail and the bytes it shares stay")
        let live = await fetcher.currentLedger()
        XCTAssertTrue(live.keep.contains(.galleryPictures))
    }
}
