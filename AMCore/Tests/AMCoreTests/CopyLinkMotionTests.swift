import Foundation
import XCTest
@testable import AMCore

/// Copy link's icon against the website's own style sheet, as WebKit runs it (vectors from AMCore/Tests/tools/copy-link-vectors.mjs).
final class CopyLinkMotionTests: XCTestCase {
    func testEachMomentIsTheWebsites() throws {
        let v = try JSONSerialization.jsonObject(with: Fixture.data("copy-link-vectors.json")) as! [[String: Any]]
        XCTAssertEqual(v.count, 24)
        for m in v {
            func n(_ key: String) -> Double { (m[key] as! NSNumber).doubleValue }
            let way = m["way"] as! String, t = n("t"), p = way == "onto" ? CopyLinkMotion.onto(t) : CopyLinkMotion.back(t)
            for (name, is_) in [("scale", p.scale), ("lift", p.lift), ("fall", p.fall), ("line", p.line), ("board", p.board), ("clip", p.clip),
                                ("clear", p.clear), ("dip", p.dip)] { XCTAssertEqual(is_, n(name), accuracy: 0.001, "\(name), \(way) at \(t)") }
            XCTAssertEqual(p.red, n("red"), accuracy: 0.004, "red, \(way) at \(t)")       // the page gives whole steps of 195
        }
    }

    func testItBeginsAndEndsAtRest() {
        XCTAssertEqual(CopyLinkMotion.onto(0), .rest)
        XCTAssertEqual(CopyLinkMotion.onto(530), .shown)
        XCTAssertEqual(CopyLinkMotion.back(0), .shown)
        XCTAssertEqual(CopyLinkMotion.back(240), .rest)
        XCTAssertEqual(CopyLinkMotion.Show().pose(at: 5), .rest, "nothing was copied yet")
    }

    /// Two seconds from the tap to the way back.
    func testOneTap() {
        var s = CopyLinkMotion.Show()
        s.tap(at: 1000)
        XCTAssertEqual(s.pose(at: 1000), .rest)
        XCTAssertEqual(s.pose(at: 1200), CopyLinkMotion.onto(200))
        XCTAssertEqual(s.pose(at: 2999), .shown)
        XCTAssertEqual(s.pose(at: 3100), CopyLinkMotion.back(100))
        XCTAssertEqual(s.over, 3240)
        XCTAssertEqual(s.pose(at: 3240), .rest)
    }

    /// A second tap plays it again: at once from rest, by way of rest while the clipboard stands there or goes. While it still comes it only stays longer.
    func testASecondTapPlaysItAgain() {
        for (second, began) in [(5000.0, 5000.0), (2500, 2740), (3100, 3240)] {
            var s = CopyLinkMotion.Show()
            s.tap(at: 1000)
            let before = s.pose(at: second)
            s.tap(at: second)
            XCTAssertEqual(s.pose(at: second), before, "nothing jumps at \(second)")
            XCTAssertEqual(s.pose(at: began), .rest, "it starts from rest, after a tap at \(second)")
            XCTAssertEqual(s.pose(at: began + 200), CopyLinkMotion.onto(200))
            XCTAssertEqual(s.pose(at: began + 1999), .shown)
            XCTAssertEqual(s.over, began + 2240)
        }
        var s = CopyLinkMotion.Show()
        s.tap(at: 1000)
        s.tap(at: 1300)
        XCTAssertEqual(s.pose(at: 1400), CopyLinkMotion.onto(400), "it goes on")
        XCTAssertEqual(s.pose(at: 3299), .shown)
        XCTAssertEqual(s.over, 3540)
    }

    /// With Reduce Motion the clipboard is there at once and goes at once, as on the website.
    func testWithReduceMotionNothingMoves() {
        var s = CopyLinkMotion.Show()
        s.tap(at: 1000, still: true)
        for t in [1000.0, 1010, 1500, 2999] { XCTAssertEqual(s.pose(at: t, still: true), .shown) }
        for t in [999.0, 3000, 3100] { XCTAssertEqual(s.pose(at: t, still: true), .rest) }
        s.tap(at: 2500, still: true)
        XCTAssertEqual(s.pose(at: 4499, still: true), .shown)
        XCTAssertEqual(s.pose(at: 4500, still: true), .rest)
    }
}
