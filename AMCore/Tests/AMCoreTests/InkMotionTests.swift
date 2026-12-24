import Foundation
import XCTest
@testable import AMCore

/// Astra's icon motions: their times, their rest and where each part goes.
final class InkMotionTests: XCTestCase {
    private func moments(_ m: InkMotion) -> [[InkStep]] { stride(from: 0.02, to: 1, by: 0.02).map(m.steps(at:)) }

    /// Where the middle of a part of the drawing stands at each moment.
    private func path(_ m: InkMotion, _ x: Double, _ y: Double, step: Int) -> [(x: Double, y: Double)] {
        moments(m).map { steps in
            guard case .picture(_, _, let move) = steps[step] else { XCTFail("\(m) step \(step) is no picture"); return (0, 0) }
            return move.at(x, y)
        }
    }

    func testTheTimesAreThoseOfTheCatalog() {
        let times: [InkMotion: Int] = [.settings: 390, .experiments: 475, .gallery: 470, .latest: 380, .home: 450, .contents: 445,
                                       .openExternal: 360, .down: 310, .right: 310, .left: 310, .next: 325, .back: 325,
                                       .search: 340, .save: 420]
        XCTAssertEqual(times.count, InkMotion.allCases.count)
        for m in InkMotion.allCases { XCTAssertEqual(m.milliseconds, times[m], "\(m)") }
    }

    /// Before and after its motion each icon is its own drawing, whole and in its place, and in between it is not.
    func testEachIconRestsAsItWasDrawn() {
        for m in InkMotion.allCases {
            for t in [-1, 0, 1, 2.5] { XCTAssertEqual(m.steps(at: t), [.picture()], "\(m) at \(t)") }
            XCTAssertNotEqual(m.steps(at: 0.4), [.picture()], "\(m) moves")
        }
    }

    /// No part jumps: from one hundredth to the next, no corner of the square moves by more than 6 of its 128 points.
    func testNoPartJumps() {
        for m in InkMotion.allCases {
            var last: [InkMove]?
            for t in stride(from: 0.0, through: 0.99, by: 0.01) {
                let now = m.steps(at: max(t, 0.0001)).compactMap { step -> InkMove? in if case .picture(_, _, let move) = step { move } else { nil } }
                if let last {
                    XCTAssertEqual(last.count, now.count, "\(m) at \(t)")
                    for (a, b) in zip(last, now) {
                        for (x, y) in [(20.0, 20.0), (108, 20), (20, 108), (108, 108)] {
                            let p = a.at(x, y), q = b.at(x, y)
                            XCTAssertLessThan(hypot(p.x - q.x, p.y - q.y), 6, "\(m) at \(t)")
                        }
                    }
                }
                last = now
            }
        }
    }

    func testTheGearTurnsOneToothTooFarAndClicksBack() {
        let angles = moments(.settings).compactMap { steps -> Double? in
            if case .picture(_, _, let m) = steps[0] { atan2(m.b, m.a) * 180 / .pi } else { nil }
        }
        XCTAssertEqual(angles.max() ?? 0, 47.8, accuracy: 0.1, "a little past one tooth of eight")
        XCTAssertEqual(angles.last ?? 0, 45, accuracy: 0.1, "it ends one tooth on, where the gear looks as it did")
        let middle = InkMove.turn(30).at(64, 64)
        XCTAssertEqual(middle.x, 64, accuracy: 0.001)
        XCTAssertEqual(middle.y, 64, accuracy: 0.001)
    }

    func testThePointsPushTheirOwnWayAndSpringBack() {
        for (m, x, y) in [(InkMotion.right, 1.0, 0.0), (.left, -1, 0), (.down, 0, 1)] {
            let way = path(m, 64, 64, step: 0).map { ($0.x - 64) * x + ($0.y - 64) * y }
            XCTAssertGreaterThan(way.max() ?? 0, 10, "\(m) pushes")
            XCTAssertLessThan(way.min() ?? 0, -0.5, "\(m) springs a little past its place")
            XCTAssertEqual(way.last ?? 9, 0, accuracy: 0.5, "\(m) comes back")
        }
    }

    func testTheSunGoesInAnArcAndTheArrowLeavesByTheGap() {
        let sun = path(.gallery, 88, 49, step: 1)
        XCTAssertEqual(sun.map(\.x).min() ?? 0, 69, accuracy: 0.2)
        let high = sun.min { $0.y < $1.y }!
        XCTAssertEqual(high.y, 44, accuracy: 0.2, "it stands highest")
        XCTAssertEqual(high.x, 78.5, accuracy: 1.5, "in the middle of its way")
        let arrow = path(.openExternal, 100, 25, step: 1)
        XCTAssertEqual(arrow.map(\.x).max() ?? 0, 110, accuracy: 0.2)
        XCTAssertEqual(arrow.map(\.y).min() ?? 0, 15, accuracy: 0.2)
    }

    func testTheLinesOfTheContentsGoOneAfterTheOther() {
        let peaks = (0..<3).map { row -> Int in
            let x = path(.contents, 15, 32, step: 2 * row).map(\.x)
            return x.firstIndex(of: x.max()!)!
        }
        XCTAssertLessThan(peaks[0], peaks[1])
        XCTAssertLessThan(peaks[1], peaks[2])
    }

    func testTheBubbleRisesAndAnotherForms() {
        let bubbles = moments(.experiments).map { steps in
            steps.compactMap { step -> (y: Double, r: Double)? in if case .dot(_, let y, let r) = step { (y, r) } else { nil } }
        }
        XCTAssertEqual(bubbles[2][0].y, 67, accuracy: 2)
        XCTAssertLessThan(bubbles[36][0].y, 32, "it goes up the neck")
        XCTAssertEqual(bubbles[40][0].r, 0, accuracy: 0.01, "and pops")
        XCTAssertEqual(bubbles.last?[1].r ?? 0, 4.5, accuracy: 0.1, "the next one stands where the first did")
    }

    func testTheGlassTipsAroundItsLensAndSpringsBack() {
        let angles = moments(.search).compactMap { steps -> Double? in
            if case .picture(_, _, let m) = steps[0] { atan2(m.b, m.a) * 180 / .pi } else { nil }
        }
        XCTAssertEqual(angles.min() ?? 0, -20, accuracy: 0.1)
        XCTAssertEqual(angles.max() ?? 0, 2, accuracy: 0.1, "a little past its place")
        XCTAssertEqual(angles.last ?? 9, 0, accuracy: 0.1)
        let lens = InkMove.turn(-20, around: 53.5, 54.7).at(53.5, 54.7)
        XCTAssertEqual(lens.x, 53.5, accuracy: 0.001)
        XCTAssertEqual(lens.y, 54.7, accuracy: 0.001)
    }

    func testTheSharesArrowRisesAndItsTrayStays() {
        XCTAssertEqual(InkMotion.share(raised: 0), [.picture()])
        let up = InkMotion.share(raised: 12.8)
        guard up.count == 2, case .picture(_, _, let tray) = up[0], case .picture(_, _, let arrow) = up[1] else { return XCTFail("a tray and an arrow") }
        XCTAssertEqual(tray, .none)
        XCTAssertEqual(arrow.at(64, 40).y, 27.2, accuracy: 0.001)
    }

    func testTheSmallPictureFallsIntoTheTray() {
        let tops = moments(.save).compactMap { steps -> Double? in
            for case .line(6, let points) in steps { return points[1] }
            return nil
        }
        XCTAssertEqual(tops.first ?? 0, 8, accuracy: 0.5)
        XCTAssertEqual(tops.last ?? 0, 52, accuracy: 0.5, "it lies in the tray, whose floor is at 104 and more")
        XCTAssertEqual(tops, tops.sorted(), "it falls and never rises")
    }

    // MARK: The drawn name

    func testTheDotsHopOneAfterTheOtherAndLand() {
        XCTAssertEqual(LogoHop.letters.count, 3, "the drawing's three i's with a dot")
        let times = stride(from: 0.0, through: 1, by: 0.01).map { $0 }
        let peaks = LogoHop.letters.indices.map { dot -> Double in
            let way = times.map { LogoHop.height(of: dot, at: $0) }
            XCTAssertEqual(way.max() ?? 0, 64, accuracy: 1.5, "dot \(dot)")
            XCTAssertGreaterThanOrEqual(way.min() ?? -1, 0, "dot \(dot) never sinks")
            XCTAssertEqual(way.first, 0)
            XCTAssertEqual(way.last ?? 9, 0, accuracy: 0.01, "dot \(dot) lands")
            return times[way.firstIndex(of: way.max()!)!]
        }
        XCTAssertLessThan(peaks[0], peaks[1])
        XCTAssertLessThan(peaks[1], peaks[2])
    }

    func testTheWebsitesCurves() {
        XCTAssertEqual(Ease.curve(0, 0, 1, 1, 0.3), 0.3, accuracy: 0.001)
        XCTAssertEqual(Ease.inOut(0.5), 0.5, accuracy: 0.001)
        XCTAssertGreaterThan(Ease.out(0.3), 0.6)
        XCTAssertEqual(Ease.out(1), 1)
    }

    // MARK: The lens of the search field

    func testTheLensLooksWhenTheLastResultGoesAndAtNoOtherTime() {
        let some = SearchStatus.results(total: 3, correction: nil, partial: nil), none = SearchStatus.noMatch(severalWords: false)
        var lens = LensGlance()
        XCTAssertFalse(lens.looks(after: none), "nothing was there before")
        XCTAssertFalse(lens.looks(after: some))
        XCTAssertFalse(lens.looks(after: .quiet), "a word is being typed")
        XCTAssertTrue(lens.looks(after: none), "the last result has gone")
        XCTAssertFalse(lens.looks(after: none), "still nothing")
        XCTAssertFalse(lens.looks(after: some))
        XCTAssertFalse(lens.looks(after: .tooShort), "the field was cleared")
        XCTAssertFalse(lens.looks(after: none), "which starts it anew")
    }

    func testThePupilLooksLeftThenRightAndGoes() {
        XCTAssertEqual(LensGlance.milliseconds, 440)
        for t in [0.0, 1.0] { XCTAssertEqual(LensGlance.pupil(at: t).clear, 0, "gone at \(t)") }
        let way = stride(from: 0.02, to: 1, by: 0.02).map(LensGlance.pupil(at:))
        let left = way.firstIndex { $0.x < -0.39 }, right = way.firstIndex { $0.x > 0.39 }
        XCTAssertNotNil(left)
        XCTAssertNotNil(right)
        XCTAssertLessThan(left ?? 99, right ?? 0)
    }
}
