import XCTest
@testable import AMCore

final class KeptScreenTests: XCTestCase {
    private let url = SiteURL.root.appendingPathComponent("example.html")

    private func catalog(_ kind: PieceKind, _ status: PieceStatus = .live) -> LinkRouter {
        let piece = Piece(id: "1", kind: kind, url: url, title: "Example", status: status)
        return LinkRouter(index: ContentIndex(site: SiteURL.root, pieces: [piece]))
    }

    func testRefreshWhileWaitingForTheTabs() {
        for (kind, key, target) in [(PieceKind.essay, "reader:1", Route.reader(pieceID: "1", fragment: nil)),
                                    (.experiment, "experiment:1", .experiment(pieceID: "1"))] {
            var router = catalog(kind)
            XCTAssertEqual(router.keptScreen(key, lastPicture: nil), target)
            router.index.pieces.removeAll()
            XCTAssertNil(router.keptScreen(key, lastPicture: nil))
            for status in [PieceStatus.held, .withdrawn, .unknown("future")] {
                router = catalog(kind, status)
                XCTAssertNil(router.keptScreen(key, lastPicture: nil))
                XCTAssertEqual(router.route(url), status == .withdrawn ? .withdrawn(title: "Example") : .outside(url))
            }
        }
    }

    func testOnlyCompatiblePresentersReopen() {
        XCTAssertNil(catalog(.essay).keptScreen("experiment:1", lastPicture: nil))
        XCTAssertNil(catalog(.experiment).keptScreen("reader:1", lastPicture: nil))
        XCTAssertNil(catalog(.gallery).keptScreen("reader:1", lastPicture: nil))
        XCTAssertNil(catalog(.essay).keptScreen("reader:", lastPicture: nil))
        XCTAssertEqual(catalog(.unknown("future")).keptScreen("reader:1", lastPicture: nil),
                       .reader(pieceID: "1", fragment: nil))
    }

    func testSwipedPictureFallsBackOnlyToAnExistingPicture() {
        var router = catalog(.gallery)
        router.index.pictures = ["one", "two"].map { Picture(id: $0, title: $0, file: url, width: 1, height: 1) }
        XCTAssertEqual(router.keptScreen("picture:one", lastPicture: "two"), .picture(id: "two"))
        router.index.pictures.removeLast()
        XCTAssertEqual(router.keptScreen("picture:one", lastPicture: "two"), .picture(id: "one"))
        router.index.pictures.removeAll()
        XCTAssertNil(router.keptScreen("picture:one", lastPicture: "two"))
    }

    func testRetirementDuringLaunchNeverSelectsAnUnrelatedPicture() {
        var router = catalog(.gallery)
        router.index.pictures = ["other", "a", "b"].map { Picture(id: $0, title: $0, file: url, width: 1, height: 1) }
        let key = "picture:a"
        XCTAssertEqual(router.keptScreen(key, lastPicture: "b"), .picture(id: "b"))
        router.index.pictures[2].retired = PieceDate(year: 2026)
        XCTAssertEqual(router.keptScreen(key, lastPicture: "b"), .picture(id: "a"))
        router.index.pictures[1].retired = PieceDate(year: 2026)
        XCTAssertNil(router.keptScreen(key, lastPicture: "b"))
        XCTAssertNil(router.keptScreen(key, lastPicture: nil))
        router.index.pictures[2].retired = nil
        XCTAssertEqual(router.keptScreen(key, lastPicture: "b"), .picture(id: "b"))
        router.index.retired = [RetiredPicture(id: "b", date: nil)]
        XCTAssertNil(router.keptScreen(key, lastPicture: "b"))
    }
}
