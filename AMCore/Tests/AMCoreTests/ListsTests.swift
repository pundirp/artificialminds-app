import XCTest
@testable import AMCore

final class ListsTests: XCTestCase {
    func testHomeCards() {
        let cards = HomeList.cards(Fixture.index)
        XCTAssertEqual(cards.map(\.number), ["1", "2", "3", "4", "5", "6", "7", "8", "9", "10"])
        XCTAssertTrue(cards[0].opensGallery)
        XCTAssertEqual(cards[1].also.map(\.id), ["2b"])
        XCTAssertEqual(cards[5].also.map(\.id), ["6b"])
        XCTAssertTrue(cards[2].also.isEmpty)
    }

    func testLatest() {
        let s = LatestList.sections(Fixture.index, lastVisit: PieceDate("2026-12-01"))
        XCTAssertEqual(s.first?.heading, "December 2026")
        XCTAssertEqual(s.first?.rows.map(\.piece.id), ["2b"])
        XCTAssertEqual(s.first?.rows.first?.isNew, true)
        XCTAssertEqual(s[1].heading, "November 2026")
        XCTAssertEqual(s[1].rows.map(\.piece.id), ["10", "9"])
        XCTAssertFalse(s.flatMap(\.rows).contains { $0.piece.kind == .experiment })
        XCTAssertNotNil(s.last?.heading, "every piece is dated in tonight's index")
    }

    func testLatestUndatedLast() throws {
        let i = try IndexDecoder.decode(Fixture.appJSON { top in Fixture.piece(&top, "10") { $0["date"] = "Undefined" } })
        let s = LatestList.sections(i, lastVisit: nil)
        XCTAssertNil(s.last?.heading)
        XCTAssertEqual(s.last?.rows.map(\.piece.id), ["10"])
        XCTAssertFalse(s.last!.rows[0].isNew)
        // A first visit: the newest piece alone is New, as in the mock.
        XCTAssertEqual(s.flatMap(\.rows).filter(\.isNew).map(\.piece.id), [s[0].rows[0].piece.id])
        XCTAssertFalse(OfflinePolicy.newest(i).contains { $0.id == "10" })
    }

    func testExperiments() {
        let g = ExperimentList.groups(Fixture.index)
        XCTAssertEqual(g.count, 1)
        XCTAssertEqual(g[0].essay?.id, "2a")
        XCTAssertEqual(g[0].experiments.map(\.label), ["Experiment 1", "Experiment 2", "Experiment 3", "Experiment 4", "Experiment 5"])
    }

    func testSpotlightHolds188Items() {
        let e = SpotlightCatalog.entries(Fixture.index)
        XCTAssertEqual(e.count, 188, "11 essays, 72 chapters, 5 experiments, 99 pictures and the gallery (outside notes, 19)")
        XCTAssertEqual(Set(e.map(\.id)).count, 188, "identifiers are unique")
        let gallery = e.first { $0.domain == .gallery }!
        XCTAssertEqual(gallery.line, "Can an artificial mind make art that quiets a human mind?")
        let chapter = e.first { $0.domain == .chapter }!
        XCTAssertTrue(chapter.url.absoluteString.contains("#"))
        let fewer = SpotlightCatalog.entries(try! IndexDecoder.decode(Fixture.appJSON { top in
            Fixture.piece(&top, "9") { $0["status"] = "withdrawn" }
        }))
        let gone = SpotlightCatalog.deletions(old: e, new: fewer)
        XCTAssertTrue(gone.contains("https://artificial-minds.org/folding-a-protein-folding-a-shirt/folding-a-protein-folding-a-shirt.html"))
    }

    func testLayoutsAndGrid() {
        XCTAssertEqual(Layout.home(width: 402), .bands)
        XCTAssertEqual(Layout.home(width: 820), .split)
        XCTAssertEqual(Layout.home(width: 1280), .columns)
        XCTAssertEqual(Layout.navigation(width: 951), .tabBar)
        XCTAssertEqual(Layout.navigation(width: 1280), .rail)
        XCTAssertEqual(Layout.navigation(width: 1500), .sidebar)
        XCTAssertEqual(Layout.bandHeight(width: 402), 402 * 0.174, accuracy: 0.001)
        XCTAssertEqual(Layout.bandHeight(width: 320), 62)
        let rows = GalleryGrid.rows(Fixture.index.pictures, width: 402)
        // 99 pictures in two columns: 48 rows of two, then the last three together (no picture alone in a row).
        XCTAssertEqual(rows.count, 49)
        XCTAssertEqual(rows.flatMap(\.pictureIDs).count, 99)
        XCTAssertEqual(rows.last?.pictureIDs.count, 3)
        XCTAssertTrue(rows.allSatisfy { $0.pictureIDs.count > 1 })
        // Each row fills the width: the sum of its pictures' widths and gaps is the width.
        let byID = Dictionary(Fixture.index.pictures.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        for r in rows {
            let w = r.pictureIDs.compactMap { byID[$0]?.aspect }.reduce(0, +) * r.height + 2 * Double(r.pictureIDs.count - 1)
            XCTAssertEqual(w, 402, accuracy: 0.5)
        }
    }
}
