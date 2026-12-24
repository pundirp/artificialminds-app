import XCTest

/// The screen tests' look for something without a name over a thing (UITests/Finger/CoverCheck.swift), on made-up pictures: a list 600
/// lines high that is moved up by 200 and goes back. The thing stands on the lines 20 to 400.
final class CoverCheckTests: XCTestCase {
    /// One picture of the screen. `up`: how far the list is moved. `at`: the moment, by which moving lines are another shade.
    private func screen(up: Int = 0, at moment: Int = 0, moving: Range<Int> = 0..<0, slowly: Bool = false,
                        over cover: Range<Int> = 0..<0, wash: Bool = false) -> [ArraySlice<UInt8>] {
        (0..<600).map { y in
            let line = y + up
            var px = (0..<100).map { x -> UInt8 in
                // Rows of a drawing, each other than the next; one that moves has its stripes elsewhere at each moment.
                let shift = moving.contains(line) ? moment * (slowly ? 1 : 7) : 0
                return UInt8(((x + shift) / 5 * 37 + line * 53) % 200)
            }
            if cover.contains(y) { px = px.map { wash ? UInt8(Int($0) * 3 / 5) : 246 } }
            return px[...]
        }
    }

    private func check(moving: Range<Int> = 0..<0, slowly: Bool = false, over cover: Range<Int> = 0..<0, wash: Bool = false, back: Int = 0) -> CoverCheck {
        func at(_ moment: Int, up: Int = 0) -> [ArraySlice<UInt8>] { screen(up: up, at: moment, moving: moving, slowly: slowly, over: cover, wash: wash) }
        return CoverCheck(rest: [at(0), at(1), at(9, up: back)], moved: at(5, up: 200), top: 20, foot: 400, by: -200)
    }

    func testAListWithNothingOverIt() {
        let c = check()
        XCTAssertEqual(c.still, 0)
        XCTAssertEqual(c.alive, 0)
        XCTAssertEqual(c.seen, 379)
    }

    func testAPlainStripAndAWashOverTheThing() {
        XCTAssertGreaterThanOrEqual(check(over: 0..<80).still, 55)
        XCTAssertGreaterThanOrEqual(check(over: 0..<80, wash: true).still, 55)
    }

    /// The false alarm that the second reader named on 24 December 2026.
    func testAPictureThatMovesByItselfIsNoCover() {
        for slowly in [false, true] {
            let c = check(moving: 0..<600, slowly: slowly)
            XCTAssertEqual(c.still, 0, "slowly: \(slowly)")
            XCTAssertGreaterThan(c.alive, 300, "slowly: \(slowly)")
        }
        // With the two pictures of before, all of it looked like a cover.
        let before = CoverCheck(rest: [screen(at: 0, moving: 0..<600)], moved: screen(up: 200, at: 5, moving: 0..<600), top: 20, foot: 400, by: -200)
        XCTAssertGreaterThan(before.still, 200)
    }

    func testAPlainStripOverAPictureThatMoves() {
        XCTAssertGreaterThanOrEqual(check(moving: 0..<600, over: 0..<80).still, 55)
    }

    /// What it cannot see, as Tests/README.md says: a half clear shade over a picture that moves.
    func testAWashOverAPictureThatMovesIsNotSeen() {
        XCTAssertEqual(check(moving: 0..<600, over: 0..<80, wash: true).still, 0)
    }

    func testAListThatComesBackALineOffIsNotAlive() {
        let c = check(over: 0..<80, back: 1)
        XCTAssertEqual(c.alive, 0)
        XCTAssertGreaterThanOrEqual(c.still, 55)
    }
}
