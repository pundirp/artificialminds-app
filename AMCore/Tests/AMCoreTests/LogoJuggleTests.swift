import Foundation
import XCTest
@testable import AMCore

/// The juggle of the name against what Astra's own 01-02-header.js hands to the browser (vectors from Tests/tools/juggle-vectors.mjs).
final class LogoJuggleTests: XCTestCase {
    func testTheDotsAndTheLettersAreThoseOfTheReference() throws {
        let v = try JSONSerialization.jsonObject(with: Fixture.data("juggle-vectors.json")) as! [String: Any]
        XCTAssertEqual((v["ends"] as! NSNumber).doubleValue, LogoJuggle.milliseconds)
        XCTAssertEqual(v["letters"] as! [Int], [3, 7, 11])
        func rows(_ part: String) -> [[[Double]]] { (v[part] as! [[[NSNumber]]]).map { $0.map { $0.map(\.doubleValue) } } }
        func same(_ mine: [Double], _ theirs: ArraySlice<Double>, _ what: String) {
            XCTAssertEqual(mine.count, theirs.count, what)
            for (a, b) in zip(mine, theirs) { XCTAssertEqual(a, b, accuracy: 0.0001, what) }
        }
        var moments = 0
        for j in 0..<3 {
            for r in rows("thrown")[j] {
                let d = LogoJuggle.thrown(j, at: r[0])
                same([d.x, d.y, d.wide, d.tall], r[1...], "dot \(j) at \(r[0])")
                moments += 1
            }
            for r in rows("carried")[j] {
                let d = LogoJuggle.carried(j, at: r[0])
                same([d.x, d.y], r[1...], "dot \(j) with its i at \(r[0])")
            }
            for r in rows("stems")[j] {
                let s = LogoJuggle.stem(j, at: r[0])
                same([LogoOpening.dots[j], LogoOpening.foot, s.wide, 0, s.lean, s.tall, 0, 0], r[1...], "the i under dot \(j) at \(r[0])")
            }
        }
        XCTAssertGreaterThan(moments, 70)
    }

    /// It begins and ends as the name at rest: three dots over their i's, each i upright and whole.
    func testItBeginsAndEndsAtRest() {
        for ms in [0, LogoJuggle.milliseconds] {
            for (j, d) in LogoJuggle.dots(at: ms).enumerated() {
                XCTAssertEqual(d.x, LogoOpening.dots[j], accuracy: 0.01); XCTAssertEqual(d.y, LogoOpening.line, accuracy: 0.01)
                XCTAssertEqual(d.wide, 1, accuracy: 0.001); XCTAssertEqual(d.tall, 1, accuracy: 0.001)
                let s = LogoJuggle.stem(j, at: ms)
                XCTAssertEqual(s.wide, 1, accuracy: 0.001); XCTAssertEqual(s.tall, 1, accuracy: 0.001); XCTAssertEqual(s.lean, 0, accuracy: 0.001)
            }
        }
    }

    /// The dots keep inside the name from side to side. Over it they rise 211 units, and with a lower lift as much as the room there is.
    func testNoDotLeavesTheRoomThereIs() {
        for room in [230.0, 211.3, 150, 100, 40] {
            let lift = min(1, (room + 17) / 229)
            for ms in stride(from: 0, through: LogoJuggle.milliseconds, by: 1) {
                for d in LogoJuggle.dots(at: ms, lift: lift) {
                    XCTAssertGreaterThanOrEqual(d.y - 22.5 * d.tall, -room, "room \(room) at \(ms)")
                    XCTAssertGreaterThan(d.x - 23 * d.wide, 500); XCTAssertLessThan(d.x + 23 * d.wide, 1710)
                }
            }
        }
    }
}
