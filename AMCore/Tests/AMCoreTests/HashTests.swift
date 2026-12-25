import XCTest
@testable import AMCore

final class HashTests: XCTestCase {
    /// The real page and the real index agree for the gallery page.
    func testRealPageMatchesIndex() {
        let page = Fixture.data("pages/stillpoint.html")
        let piece = Fixture.index.pieces.first { $0.id == "1" }!
        XCTAssertEqual(page.count, piece.bytes)
        XCTAssertEqual(SHA256Hex.hash(page), piece.hash)
    }

    /// Tonight's working copy: the LoRA page was edited after app.json was built, so its hash differs.
    /// The fetcher's mismatch path exists for exactly this (see SyncTests).
    func testStaleIndexIsDetected() {
        let page = Fixture.data("pages/same-camera-new-lens.html")
        let piece = Fixture.index.pieces.first { $0.id == "10" }!
        XCTAssertNotEqual(SHA256Hex.hash(page), piece.hash)
    }
}
