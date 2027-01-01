import Foundation
import XCTest
@testable import AMCore

/// The app's opening against Astra's own 03-opening.js (vectors from Tests/tools/opening-vectors.mjs), and its way to Home's bar.
final class LogoOpeningTests: XCTestCase {
    func testTheDropsAndTheirNecksAreThoseOfTheReference() throws {
        let v = try JSONSerialization.jsonObject(with: Fixture.data("opening-vectors.json")) as! [[String: Any]]
        XCTAssertGreaterThan(v.count, 12)
        var necks = 0
        for r in v {
            let ms = (r["ms"] as! NSNumber).doubleValue, drops = LogoOpening.drops(at: ms)
            for (mine, theirs) in zip(drops, r["drops"] as! [[NSNumber]]) {
                for (a, b) in zip([mine.x, mine.y, mine.wide, mine.tall], theirs) { XCTAssertEqual(a, b.doubleValue, accuracy: 0.0001, "a drop at \(ms)") }
            }
            let stems = r["stems"] as! [[NSNumber]]
            XCTAssertEqual(stems.count, 3)
            for (j, theirs) in stems.enumerated() {
                let give = LogoOpening.give(j, at: ms)
                for (a, b) in zip([LogoOpening.dots[j], LogoOpening.foot, give.wide, give.tall], theirs) { XCTAssertEqual(a, b.doubleValue, accuracy: 0.0001, "the i under dot \(j) at \(ms)") }
            }
            let own = zip(drops, drops.dropFirst()).map(LogoOpening.neck).filter { !$0.isEmpty }, theirs = r["necks"] as! [[NSNumber]]
            XCTAssertEqual(own.count, theirs.count, "the necks at \(ms)")
            for (mine, theirs) in zip(own, theirs) {
                necks += 1
                // The reference leaves out the first handle of each curve that goes on from another (S in an SVG path).
                let same = Array(mine[0..<8] + mine[10..<22] + mine[24..<28])
                XCTAssertEqual(same.count, theirs.count)
                for (a, b) in zip(same, theirs) { XCTAssertEqual(a, b.doubleValue, accuracy: 0.0001, "a neck at \(ms)") }
            }
            XCTAssertEqual(LogoOpening.letters(at: ms), (r["letters"] as! NSNumber).doubleValue, accuracy: 0.0001)
            XCTAssertEqual(LogoOpening.clear(at: ms), (r["fade"] as! NSNumber).doubleValue, accuracy: 0.0001)
            // The name's way: from 0 to 100 points in a column where only `progress` counts.
            let place = LogoOpening.place(at: ms, column: 0...0, height: 0, home: .init(x: 100, y: 100, width: 0))
            XCTAssertEqual(place.x, 100 * (r["progress"] as! NSNumber).doubleValue, accuracy: 0.0001)
        }
        XCTAssertGreaterThan(necks, 4, "the vectors hold moments with necks")
    }

    /// Between any two pictures no drop jumps in size, and none is ever smaller than the dot it becomes.
    func testNoDropIsTinyOrJumps() {
        var last = LogoOpening.drops(at: 0)
        for ms in stride(from: 4.0, through: LogoOpening.milliseconds, by: 4) {
            let now = LogoOpening.drops(at: ms)
            for (a, b) in zip(last, now) {
                XCTAssertGreaterThanOrEqual(min(b.wide, b.tall), 1)
                XCTAssertLessThan(max(abs(a.wide - b.wide), abs(a.tall - b.tall)), 0.6, "at \(ms)")
                XCTAssertLessThan(hypot(a.x - b.x, a.y - b.y), 40, "at \(ms)")
            }
            last = now
        }
    }

    /// Each i gives way as its dot lands: most 43 milliseconds after the first landing, less at the second, and it is still before
    /// the name leaves the middle. Its dot goes down with it.
    func testEachLetterGivesUnderItsDotAndIsStillBeforeTheNameLeaves() {
        for (j, lands) in [1273, 1356.6, 1297.7].enumerated() {
            func down(_ ms: Double) -> Double { LogoOpening.give(j, at: ms).down }
            XCTAssertEqual(down(lands - 25), 0, "nothing before dot \(j) is there")
            XCTAssertEqual(down(lands + 43), 34, accuracy: 0.01)
            XCTAssertEqual(LogoOpening.give(j, at: lands + 43).tall, 127.0 / 161, accuracy: 0.0001)
            XCTAssertLessThan(down(lands + 126), -5, "it springs back past its height")
            XCTAssertEqual(down(lands + 345), 15, accuracy: 0.01, "the second landing is softer")
            for ms in stride(from: lands + 468, through: LogoOpening.milliseconds, by: 5) { XCTAssertEqual(down(ms), 0, accuracy: 1e-9, "still at \(ms)") }
            XCTAssertLessThan(lands + 468, LogoOpening.lifts)
            XCTAssertEqual(LogoOpening.drops(at: LogoOpening.lifts)[j], .init(x: LogoOpening.dots[j], y: LogoOpening.line, rx: 23, ry: 23), "the dot of the drawing itself")
        }
    }

    /// It runs on when Home came in time, and else stands still with the whole name until Home is there, and goes on from there.
    func testTheNameWaitsForHome() {
        for t in [0, 700, 1999, 2300, 2560.0] { XCTAssertEqual(LogoOpening.moment(t, home: 900), t) }
        XCTAssertEqual(LogoOpening.moment(1500, home: nil), 1500)
        for t in [2000, 2700, 60_000.0] { XCTAssertEqual(LogoOpening.moment(t, home: nil), 2000) }
        XCTAssertEqual(LogoOpening.moment(5000, home: 5000), 2000, "no jump when Home comes")
        XCTAssertEqual(LogoOpening.moment(5560, home: 5000), 2560)
        XCTAssertEqual(LogoOpening.letters(at: 2000), 1)
        XCTAssertEqual(LogoOpening.place(at: 2000, column: 0...400, height: 900, home: .init(x: 80, y: 86, width: 128)).x, 200)
    }

    func testTheNameGoesFromTheColumnsMiddleToItsPlaceInTheBar() {
        let home = LogoOpening.Place(x: 80, y: 86, width: 128)
        func at(_ ms: Double, _ column: ClosedRange<Double>) -> LogoOpening.Place { LogoOpening.place(at: ms, column: column, height: 900, home: home) }
        for ms in [0, 1900, 2010.0] { XCTAssertEqual(at(ms, 0...400), .init(x: 200, y: 423, width: 216)) }
        XCTAssertEqual(at(0, 100...300), .init(x: 200, y: 423, width: 154), "in a narrow column it takes 77 percent")
        XCTAssertEqual(at(0, 0...320).width, 181.76, accuracy: 0.001, "or 1.42 times its width in the bar")
        for ms in [2520, 2560.0] {
            let p = at(ms, 0...400)
            XCTAssertEqual(p.x, home.x, accuracy: 0.001); XCTAssertEqual(p.y, home.y, accuracy: 0.001); XCTAssertEqual(p.width, home.width, accuracy: 0.001)
        }
        // The white covers all until the name leaves, then its foot stays under the name.
        XCTAssertEqual(LogoOpening.veil(at: 2010, height: 900, name: at(2010, 0...400)).foot, 900)
        let late = LogoOpening.veil(at: 2400, height: 900, name: at(2400, 0...400))
        XCTAssertGreaterThan(late.foot, at(2400, 0...400).y)
        XCTAssertLessThan(late.foot, 200)
        XCTAssertEqual(LogoOpening.veil(at: 2520, height: 900, name: home).clear, 0)
    }

    func testTrampoline() {
        XCTAssertEqual(Trampoline.sag(1.43),46)
        XCTAssertEqual(Trampoline.bend(1.535),0,accuracy:0.001)
        for i in 0..<3 {
            let hit = Trampoline.hits[i]
            let contact = Trampoline.dot(i,1.43)
            XCTAssertEqual(contact.y+contact.ry,614+46*(i==1 ? 1:0.77),accuracy:0.001)
            XCTAssertGreaterThan(Trampoline.give(i,hit+0.043).down,33)
            XCTAssertLessThan(Trampoline.dot(i,hit+0.18).y,400)
            let final = Trampoline.dot(i,3.12)
            XCTAssertEqual(final.x,40.5+LogoOpening.dots[i]*Trampoline.scale,accuracy:0.001)
            XCTAssertEqual(final.y,423+53*Trampoline.scale,accuracy:0.001)
        }
    }

    // MARK: Earlier motion reference

    /// Windows of an iPhone SE upright and turned, a large iPhone, an iPhone Duo open, a narrow window on an iPad and an iPad turned.
    private static let windows = [(375.0, 667.0), (667, 375), (440, 956), (951, 669), (320, 1032), (1376, 1032)]

    func testTheThreeHolesFlyToSeparateLetters() {
        for (w, h) in Self.windows {
            let name = LogoOpening.Place(x: w / 2 + 3, y: h * 0.47, width: w * 0.65)
            func at(_ ms: Double) -> (LogoArrival.Television, [LogoArrival.Dot]) {
                let t = LogoArrival.television(at: ms, width: w, height: h, toward: name.x)
                return (t, LogoArrival.dots(at: ms, in: t))
            }
            // The ink comes while it lies in the holes of the drawing, and stays there until the picture is where it goes.
            for ms in [710.0, 805, 940] {
                let (t, dots) = at(ms)
                for (d, place) in zip(dots, [(403.0, 903.0), (512, 869), (621, 903)]) {
                    XCTAssertEqual(d.x, t.x + (place.0 - 512) * t.unit, accuracy: 0.001); XCTAssertEqual(d.y, t.y + (place.1 - 512) * t.unit, accuracy: 0.001)
                    XCTAssertEqual(d.reach, 33 * t.unit, accuracy: 0.001)
                }
            }
            let start = LogoArrival.flights(at: 600, width: w, height: h, name: name)
            for (d, a) in zip(at(1280).1, start) {
                XCTAssertEqual(d.x, name.x + (a.x - 1101.5) * name.width / 2203, accuracy: 0.001)
                XCTAssertEqual(d.y, name.y + (a.y - 138) * name.width / 2203, accuracy: 0.001)
                XCTAssertEqual(d.reach, a.rx * name.width / 2203, accuracy: 0.001)
            }
            for ms in stride(from: 600.0, through: 1900, by: 4) {
                let d = LogoArrival.flights(at: ms, width: w, height: h, name: name)
                XCTAssertEqual(d.count, 3)
                for i in 0..<2 { XCTAssertLessThan(d[i].x + d[i].rx, d[i+1].x - d[i+1].rx) }
                for i in 0..<3 where ms >= [1273.0, 1356.6, 1297.7][i] {
                    XCTAssertEqual(d[i], LogoOpening.drops(at: ms)[i])
                }
            }
            XCTAssertEqual(LogoArrival.ink(at: 1280), 1)
            // Nothing jumps from one picture to the next, and it comes to rest: the dots take off from there.
            var last = at(0)
            for ms in stride(from: 8.0, through: 1280, by: 8) {
                let now = at(ms)
                XCTAssertLessThan(abs(now.0.side - last.0.side) / min(w, h), 0.06, "at \(ms) in \(w) by \(h)")
                XCTAssertLessThan(abs(now.0.x - last.0.x) + abs(now.0.y - last.0.y), max(w, h) * 0.04, "at \(ms) in \(w) by \(h)")
                if ms > 1272 { for (a, b) in zip(last.1, now.1) { XCTAssertLessThan(hypot(a.x - b.x, a.y - b.y), 1) } }
                last = now
            }
        }
    }

    func testTheWhiteCoversTheTelevisionBeforeItGoes() {
        for (w, h) in Self.windows {
            let t = LogoArrival.television(at: 1120, width: w, height: h, toward: w / 2), reach = LogoArrival.iris(at: 1120, width: w, height: h)
            XCTAssertEqual(LogoArrival.iris(at: 710, width: w, height: h), 0)
            for (x, y) in [(0, 0), (w, 0), (0, h), (w, h)] { XCTAssertLessThan(hypot(x - t.hole.x, y - t.hole.y), reach, "the corner \(x), \(y) of \(w) by \(h)") }
        }
    }

    /// The red over the drawing's sides goes while it lies outside the window: at the window's edge there is never a step in it.
    func testTheRedAtTheSidesNeverJumps() {
        for (w, h) in Self.windows {
            func red(_ ms: Double) -> Double {
                let t = LogoArrival.television(at: ms, width: w, height: h, toward: w / 2), edge = (t.side / 2 - t.x) / t.unit
                return LogoArrival.sidesShow(t, width: w) ? min(1, max(0, (85 - edge) / 67)) : 0
            }
            var last = red(0)
            for ms in stride(from: 4.0, through: 1120, by: 4) { let now = red(ms); XCTAssertLessThan(abs(now - last), 0.15, "at \(ms) in \(w) by \(h)"); last = now }
        }
    }

    func testTheEyesLookUpOnceAndStay() {
        XCTAssertEqual(LogoArrival.look(at: 0), 0)
        XCTAssertEqual(LogoArrival.look(at: 117), 0)
        XCTAssertEqual(LogoArrival.look(at: 505), 16)
        XCTAssertEqual(LogoArrival.look(at: 1280), 16)
        var last = 0
        for ms in stride(from: 0.0, through: 1280, by: 4) { let n = LogoArrival.look(at: ms); XCTAssertTrue(n == last || n == last + 1, "at \(ms)"); last = n }
    }
}
