import XCTest
@testable import AMCore

final class HashTests: XCTestCase {
    func testKnownVectors() {
        XCTAssertEqual(SHA256Hex.portable(Data()), "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855")
        XCTAssertEqual(SHA256Hex.portable(Data("abc".utf8)), "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad")
        XCTAssertEqual(SHA256Hex.portable(Data("abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq".utf8)),
                       "248d6a61d20638b8e5c026930c3e6039a33ce45964ff2167f6ecedd419db06c1")
        XCTAssertEqual(SHA256Hex.portable(Data(repeating: 0x61, count: 1_000_000)),
                       "cdc76e5c9914fb9281a1c7e284d73e67f1809a48a497200e046d39ccc7112cd0")
        XCTAssertEqual(SHA256Hex.hash(Data("abc".utf8)), SHA256Hex.portable(Data("abc".utf8)))
    }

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
