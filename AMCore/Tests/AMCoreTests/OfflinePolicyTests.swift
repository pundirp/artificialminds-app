import XCTest
@testable import AMCore

final class OfflinePolicyTests: XCTestCase {
    func testNewestThreeAndAlways() {
        let i = Fixture.index
        XCTAssertEqual(OfflinePolicy.newest(i).map(\.id), ["2b", "10", "9"])
        let plan = OfflinePolicy.plan(index: i, ledger: Ledger(), stored: [])
        let always = plan.retain.filter { $0.reason == .always }
        XCTAssertEqual(always.filter { $0.url.path.contains("/_img/") }.count, 99)
        XCTAssertTrue(always.contains { $0.url.lastPathComponent == "data.js" })
        XCTAssertTrue(plan.retain.contains { $0.reason == .newest && $0.url.lastPathComponent == "artificial-minds-and-the-law.html" })
        XCTAssertFalse(plan.retain.contains { $0.reason == .kept })
        XCTAssertEqual(plan.prefetch.count, plan.retain.count, "nothing stored yet: everything is fetched ahead")
    }

    func testLowDataAndOfflineFetchNothingAhead() {
        let p1 = OfflinePolicy.plan(index: Fixture.index, ledger: Ledger(), stored: [], lowData: true)
        XCTAssertTrue(p1.prefetch.isEmpty)
        let p2 = OfflinePolicy.plan(index: Fixture.index, ledger: Ledger(), stored: [], online: false)
        XCTAssertTrue(p2.prefetch.isEmpty)
        XCTAssertEqual(p1.retain, p2.retain)
    }

    func testKeepSets() {
        var l = Ledger()
        l.keep = [.essaysAndExperiments, .galleryPictures]
        let plan = OfflinePolicy.plan(index: Fixture.index, ledger: l, stored: [])
        let kept = plan.retain.filter { $0.reason == .kept }
        XCTAssertEqual(kept.filter { $0.url.pathExtension == "html" }.count, 11 + 5 - 3, "every essay and experiment page not already newest")
        XCTAssertEqual(kept.filter { $0.url.path.contains("/_img/") }.count,
                       Fixture.index.pictures.filter { !$0.sizes.isEmpty }.count,
                       "full files; a picture with no smaller copy is already kept as its own small file")
        XCTAssertEqual(OfflinePolicy.size(of: .essaysAndExperiments, index: Fixture.index),
                       Fixture.index.pieces.filter { $0.kind == .essay || $0.kind == .experiment }.reduce(0) { $0 + ($1.bytes ?? 0) })
        XCTAssertNil(OfflinePolicy.size(of: .galleryPictures, index: Fixture.index), "pictures carry no sizes in schema 1")
    }

    func testOpenedCapWithdrawnAndDrop() throws {
        let i = try IndexDecoder.decode(Fixture.appJSON { top in Fixture.piece(&top, "3") { $0["status"] = "withdrawn" } })
        var l = Ledger()
        let t = Date(timeIntervalSince1970: 1_000_000)
        l.opened["3"] = .init(at: t, bytes: 1_000)
        l.opened["4"] = .init(at: t.addingTimeInterval(10), bytes: 30_000_000)
        l.opened["5"] = .init(at: t.addingTimeInterval(20), bytes: 30_000_000)
        let lawHash = i.pieces.first { $0.id == "3" }!.hash!
        let orphan = String(repeating: "c", count: 64)
        let fiveHash = i.pieces.first { $0.id == "5" }!.hash!
        let plan = OfflinePolicy.plan(index: i, ledger: l, stored: [lawHash, orphan, fiveHash])
        XCTAssertEqual(plan.forget, ["3", "4"], "withdrawn goes; the oldest opened goes over 50 MB")
        XCTAssertTrue(plan.retain.contains { $0.reason == .opened && $0.hash == fiveHash })
        XCTAssertEqual(plan.drop, [lawHash, orphan])
        XCTAssertFalse(plan.prefetch.contains { $0.reason == .opened }, "opened pages are fetched by the reader, not ahead")
    }

    func testSizesAreShownAsThePhoneShowsThem() {
        XCTAssertEqual(Words.megabytes(8_100_000), "8.1\u{00A0}MB")
        XCTAssertEqual(Words.megabytes(23_800_000), "24\u{00A0}MB")
        XCTAssertEqual(Words.keeping("8.1 MB", of: "24 MB"), "Keeping, 8.1 MB of 24 MB")
    }
}
