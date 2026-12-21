import XCTest
@testable import AMCore

final class ReaderSearchTests: XCTestCase {
    func testMapMatchesKeyboardPunctuationInTitlesAndChapters() {
        XCTAssertTrue(ReaderSearch.matches("Same Camera, New Lens LoRA Fine‑Tuning", query: "fine-tuning"))
        XCTAssertTrue(ReaderSearch.matches("Monday’s lesson is still there on Friday", query: "monday's lesson"))
        XCTAssertTrue(ReaderSearch.matches("What's really going on inside", query: "what’s really"))
        XCTAssertFalse(ReaderSearch.matches("Same Camera, New Lens LoRA Fine‑Tuning", query: "fine-turning"))
    }
}
