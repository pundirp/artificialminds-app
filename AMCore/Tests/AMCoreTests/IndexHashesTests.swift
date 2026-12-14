import XCTest
@testable import AMCore

/// Hunt app-review-8: the reader's scheme handler checks each page against the index as it is now, not as it was
/// when the warm web view was made.
final class IndexHashesTests: XCTestCase {
    private let law = URL(string: "https://artificial-minds.org/artificial-minds-and-the-law/artificial-minds-and-the-law.html")!

    func testHashesFollowAnIndexUpdate() {
        let first = Fixture.index
        var book = IndexHashes()
        let before = book.expected(for: law, in: first)
        XCTAssertEqual(before, first.pieces.first { $0.id == "2b" }?.hash)
        XCTAssertNotNil(before)

        // The website publishes a new version of the page, a file it loads and a companion page.
        var second = first
        let i = second.pieces.firstIndex { $0.id == "2b" }!
        second.pieces[i].hash = "new-page-hash"
        let file = URL(string: "https://artificial-minds.org/artificial-minds-and-the-law/figure.webp")!
        second.pieces[i].files = [FileRef(url: file, hash: "new-file-hash", bytes: 10)]
        let companion = URL(string: "https://artificial-minds.org/artificial-minds-and-the-law/notes.html")!
        second.pieces[i].companion = Piece.Companion(url: companion, title: nil, hash: "new-companion-hash", bytes: nil)

        XCTAssertEqual(book.expected(for: law, in: second), "new-page-hash", "the new index's hash, not the launch's")
        XCTAssertEqual(book.expected(for: file, in: second), "new-file-hash")
        XCTAssertEqual(book.expected(for: companion, in: second), "new-companion-hash")
        // The same address written another way (a query, a fragment) is the same page.
        XCTAssertEqual(book.expected(for: URL(string: law.absoluteString + "?x=1#part-2")!, in: second), "new-page-hash")
        // And back again, if the index goes back.
        XCTAssertEqual(book.expected(for: law, in: first), before)
        // No index: no hash, so the network or the store decides.
        XCTAssertNil(book.expected(for: law, in: nil))
    }

    func testTableHasEveryPieceWithAHash() {
        let index = Fixture.index
        let table = IndexHashes.table(for: index)
        for p in index.pieces where p.hash != nil {
            XCTAssertEqual(table[SiteURL.key(p.url)], p.hash, p.id)
        }
        XCTAssertTrue(IndexHashes.table(for: nil).isEmpty)
    }
}
