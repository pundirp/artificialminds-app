import XCTest
@testable import AMCore

final class CardKeysTests: XCTestCase {
    func testPhase() {
        XCTAssertEqual(CardKeys.phase(0, period: 6.667, delay: -1), 1 / 6.667, accuracy: 1e-9)
        XCTAssertEqual(CardKeys.phase(5.667, period: 6.667, delay: -1), 0, accuracy: 1e-9)
    }

    func testCard2() {
        // At open the cycle is 1 s in: the screen mostly lit, the bubble about to show.
        let p0 = CardKeys.phone(0)
        XCTAssertGreaterThan(p0.screen, 0.5)
        XCTAssertEqual(p0.bubble, 0, accuracy: 1e-9)
        // Half shown by about 0.63 s (the website's note of 2 December).
        XCTAssertEqual(CardKeys.phone(0.63).bubble, 0.5, accuracy: 0.12)
        // Dark at the end of the cycle.
        XCTAssertEqual(CardKeys.phone(6.667 * 0.9 - 1).screen, 0, accuracy: 1e-9)
        XCTAssertEqual(CardKeys.phone(0, reduced: true).bubble, 1)
        XCTAssertEqual(p0.dots.count, 3)
    }
}
