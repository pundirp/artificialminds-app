import XCTest
@testable import AMCore

final class CardMotionTests: XCTestCase {
    /// Card 4's hand equals the website's handPose (vectors from tools/motion-vectors.mjs).
    func testHandMatchesTheWebsite() throws {
        let v = try JSONSerialization.jsonObject(with: Fixture.data("motion-vectors.json")) as! [String: Any]
        for h in v["hand"] as! [[String: Double]] {
            let p = CardMotion.hand(h["t"]!)
            for (k, got) in [("px", p.px), ("py", p.py), ("bx", p.bx), ("by", p.by), ("r", p.r)] {
                XCTAssertEqual(got, h[k]!, accuracy: 1e-6, "\(k) at \(h["t"]!)")
            }
        }
    }

    func testLampBreathes() {
        XCTAssertEqual(CardMotion.lampLevel(-0.6), 1, accuracy: 1e-9)
        XCTAssertEqual(CardMotion.lampLevel(4.444 * 0.5 - 0.6), 0, accuracy: 1e-9)
        XCTAssertLessThan(CardMotion.lampLevel(0.4), 1, "dimming within a second of the tap")
        XCTAssertEqual(HomeMotion.unrollDelay(index: 2), 0.17, accuracy: 1e-9)
    }
}
