import XCTest
@testable import AMCore
import struct AMCore.Picture

/// The cases outside/NOTES.md names: every 4:5 picture fills the small and the large; a square
/// fills small and large; a 2:1 picture fills the medium; the egret keeps its bird.
final class WidgetFitTests: XCTestCase {
    let small = (158.0, 158.0), medium = (338.0, 158.0), large = (338.0, 354.0)

    func fits(_ w: Double, _ h: Double, _ box: (Double, Double), focus: Picture.Focus? = nil) -> WidgetFit {
        WidgetFit.fit(pictureWidth: w, pictureHeight: h, boxWidth: box.0, boxHeight: box.1, focus: focus)
    }

    func isFill(_ f: WidgetFit) -> Bool { if case .fill = f { return true }; return false }

    func testShapes() {
        XCTAssertTrue(isFill(fits(4, 5, small)))
        XCTAssertTrue(isFill(fits(4, 5, large)))
        XCTAssertTrue(isFill(fits(1, 1, small)))
        XCTAssertTrue(isFill(fits(1, 1, large)))
        XCTAssertTrue(isFill(fits(2, 1, medium)))
        XCTAssertEqual(fits(2, 1, small), .whole)
        XCTAssertEqual(fits(4, 5, medium), .whole)
        XCTAssertEqual(fits(2, 3, medium), .whole)
    }

    func testFocusKeepsTheBird() {
        guard case .fill(let v, let x, let y) = fits(4, 5, small, focus: .init(x: 0.72, y: 0.55)) else { return XCTFail() }
        XCTAssertEqual(v, 0.8, accuracy: 1e-9)
        XCTAssertEqual(x, 0)
        XCTAssertEqual(y, 0.15, accuracy: 1e-9)
        XCTAssertLessThanOrEqual(y, 0.55); XCTAssertGreaterThanOrEqual(y + v, 0.55)
    }
}
