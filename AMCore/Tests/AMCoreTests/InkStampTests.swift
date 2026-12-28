import Foundation
import XCTest
@testable import AMCore

/// The press of the drawn name against Astra's own ink-stamp.js (vectors from Tests/tools/stamp-vectors.mjs).
final class InkStampTests: XCTestCase {
    func testThePressIsThatOfTheReference() throws {
        let v = try JSONSerialization.jsonObject(with: Fixture.data("stamp-vectors.json")) as! [[String: Any]]
        XCTAssertEqual(v.count, 5)
        for press in v {
            let held = (press["held"] as! NSNumber).doubleValue, from = (press["from"] as! NSNumber).doubleValue
            func rows(_ part: String) -> [[Double]] { (press[part] as! [[NSNumber]]).map { $0.map(\.doubleValue) } }
            XCTAssertEqual(rows("up").count, 41)
            for r in rows("down") { XCTAssertEqual(InkStamp.down(r[0], from: 0), r[1], accuracy: 0.0001, "\(r[0]) ms after the finger came") }
            for r in rows("up") { XCTAssertEqual(InkStamp.up(r[0], from: from, held: held) ?? 0, r[1], accuracy: 0.0001, "\(r[0]) ms after a press of \(held)") }
        }
    }

    /// Held it stands still all the way down, a new finger goes on from where the name is, and in the end it is at rest for good.
    func testItHoldsAndComesToRest() {
        for t in [61.0, 500, 60_000] { XCTAssertEqual(InkStamp.down(t, from: 0), 1) }
        XCTAssertEqual(InkStamp.down(0, from: 0.7), 0.7)
        XCTAssertEqual(InkStamp.down(0, from: -0.035), 0.32)
        XCTAssertNil(InkStamp.up(174, from: 1, held: 61)); XCTAssertNil(InkStamp.up(228, from: 0.5, held: 0)); XCTAssertNotNil(InkStamp.up(226, from: 0.5, held: 0))
        XCTAssertEqual(try XCTUnwrap(InkStamp.up(173.9, from: 1, held: 61)), 0, accuracy: 0.001)
    }
}
