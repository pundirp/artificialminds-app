import XCTest
@testable import AMCore

final class ReadingScaleTests: XCTestCase {
    func testAllStopsIncludingFormerMaximum() {
        let stops = ReadingScale.stops(system: 1)
        XCTAssertEqual(stops, (100...200).filter { $0 % 5 == 0 }.map { Double($0) / 100 })
        XCTAssertEqual(stops[7], 1.35)
        XCTAssertEqual(ReadingScale.clamp(0), 1)
        XCTAssertEqual(ReadingScale.clamp(3), 2)
    }

    func testSystemScaleAndPageLimits() {
        XCTAssertEqual(ReadingScale.stops(system: 2.5), [1])
        XCTAssertEqual(ReadingScale.stops(system: 1.6).last, 1.25)
        var page = Fixture.index.pieces[0]
        page.textMax = nil
        XCTAssertEqual(page.textCeiling, 2)
        page.textMax = 1.35
        XCTAssertEqual(page.textCeiling, 1.35)
    }
}
