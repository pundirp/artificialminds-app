import XCTest
@testable import AMCore

final class IndexAuditTests: XCTestCase {
    func testPartOfBothMeanings() {
        let i = Fixture.index
        let p = { (id: String) in i.pieces.first { $0.id == id }! }
        XCTAssertEqual(PartOf.resolve(p("2b"), in: i), .project("2"))
        XCTAssertEqual(PartOf.resolve(p("mirror-search"), in: i), .piece("2a"))
        XCTAssertNil(PartOf.resolve(p("3"), in: i))
        XCTAssertEqual(PartOf.parentPiece(of: p("2b"), in: i)?.id, "2a")
        XCTAssertEqual(PartOf.parentPiece(of: p("6b"), in: i)?.id, "6a")
        XCTAssertEqual(PartOf.parentPiece(of: p("grammar-trap"), in: i)?.id, "2a")
    }

    func testAmbiguousAndUnknown() throws {
        // partOf "3" on a piece of project 6: a piece "3" exists, so it is that piece.
        let i = try IndexDecoder.decode(Fixture.appJSON { top in
            Fixture.piece(&top, "6b") { $0["partOf"] = "3" }
            Fixture.piece(&top, "7") { $0["partOf"] = "zz" }
        })
        let p = { (id: String) in i.pieces.first { $0.id == id }! }
        XCTAssertEqual(PartOf.resolve(p("6b"), in: i), .piece("3"))
        XCTAssertEqual(PartOf.resolve(p("7"), in: i), .unknown("zz"))
        XCTAssertNil(PartOf.parentPiece(of: p("7"), in: i))
    }

    func testAuditFindsTheStalePageAndTheProjectNumbers() {
        let i = Fixture.index
        let root = "https://artificial-minds.org/"
        let pages: [URL: Data] = [
            URL(string: root + "stillpoint/stillpoint.html")!: Fixture.data("pages/stillpoint.html"),
            URL(string: root + "lora-fine-tuning/same-camera-new-lens.html")!: Fixture.data("pages/same-camera-new-lens.html"),
        ]
        let issues = IndexAudit.check(i, pages: pages)
        XCTAssertTrue(issues.contains { if case .staleHash(let id, _, _, _) = $0 { return id == "10" }; return false })
        XCTAssertFalse(issues.contains { if case .staleHash(let id, _, _, _) = $0 { return id == "1" }; return false })
        XCTAssertTrue(issues.contains(.partOfNamesProject(id: "2b", value: "2")))
        XCTAssertTrue(issues.contains(.partOfNamesProject(id: "6b", value: "6")))
        XCTAssertFalse(issues.contains { if case .partOfUnknown = $0 { return true }; return false })
    }
}
