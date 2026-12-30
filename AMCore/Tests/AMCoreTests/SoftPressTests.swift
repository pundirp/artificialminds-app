import Foundation
import XCTest
@testable import AMCore

/// The app's own button against the website's: its numbers (Fixtures/soft-press.json, the website's file as it is) and its motion (the site's own
/// script, run by Tests/tools/press-vectors.mjs).
final class SoftPressTests: XCTestCase {
    func testEveryNumberIsTheWebsites() throws {
        let all = try JSONSerialization.jsonObject(with: Fixture.data("soft-press.json")) as! [String: Any]
        func number(_ part: String, _ name: String, _ key: String = "value") -> Double {
            let v = (all[part] as! [String: Any])[name]
            return ((v as? [String: Any])?[key] as? NSNumber ?? v as? NSNumber)?.doubleValue ?? .nan
        }
        func colour(_ name: String) -> UInt32 {
            let hex = String(((all["colors"] as! [String: String])[name] ?? "").dropFirst())
            return UInt32(hex.count == 3 ? hex.map { "\($0)\($0)" }.joined() : hex, radix: 16) ?? 1
        }
        // Each length at the height that Astra drew, at the app's 44 points, and at faces so low and so high that its limits hold.
        for h in [12.0, 41, 44, 55, 200] {
            let s = SoftPress.Shape(height: h)
            for (name, got) in [("corner", s.corner), ("side", s.side), ("ends", s.ends), ("text", s.text), ("rest", s.rest), ("dip", s.dip)] {
                let most = number("proportions", name, "most"), want = max(number("proportions", name, "least"), h * number("proportions", name, "perHeight"))
                XCTAssertEqual(got, most.isNaN ? want : min(most, want), accuracy: 0.0001, "\(name) of a face \(h) high")
            }
        }
        for (name, got) in [("outline", SoftPress.line), ("outline-active", SoftPress.lineGains), ("disabled", SoftPress.disabled), ("still", SoftPress.still)] {
            XCTAssertEqual(got, number("fixed", name), name)
        }
        for (name, got) in [("words", SoftPress.Colour.words), ("face", SoftPress.Colour.face), ("face-active", SoftPress.Colour.faceActive),
                            ("line-primary", SoftPress.Colour.line), ("line-active", SoftPress.Colour.lineActive)] {
            XCTAssertEqual(got, colour(name), name)
        }
        for (name, got) in [("press", SoftPress.downTakes), ("face-narrower", SoftPress.faceNarrower), ("face-lower", SoftPress.faceLower), ("pivot", SoftPress.pivot * 100),
                            ("label-narrower", SoftPress.labelNarrower), ("label-lower", SoftPress.labelLower), ("face-start", SoftPress.down(0).face), ("label-start", SoftPress.down(0).label)] {
            XCTAssertEqual(got, number("motion", name), accuracy: 0.0001, name)
        }
        XCTAssertEqual(SoftPress.upTakes, max(number("motion", "face-back"), number("motion", "label-delay") + number("motion", "label-back")))
    }

    func testTheMotionIsTheWebsites() throws {
        let v = try JSONSerialization.jsonObject(with: Fixture.data("press-vectors.json")) as! [[String: Any]]
        XCTAssertEqual(v.count, 4)
        for press in v {
            let held = (press["held"] as! NSNumber).doubleValue, first = max(0, SoftPress.downTakes - held)
            func rows(_ part: String) -> [(t: Double, face: Double, label: Double, pressed: Bool)] {
                (press[part] as! [[Any]]).map { r in (((r[0] as! NSNumber).doubleValue), (r[1] as! NSNumber).doubleValue, (r[2] as! NSNumber).doubleValue, (r[3] as! NSNumber).boolValue) }
            }
            XCTAssertEqual(rows("up").count, 46)
            for r in rows("down") {
                let a = SoftPress.down(r.t)
                XCTAssertEqual(a.face, r.face, accuracy: 0.0001, "the face, \(r.t) ms after the finger came")
                XCTAssertEqual(a.label, r.label, accuracy: 0.0001, "the words, \(r.t) ms after the finger came")
            }
            for r in rows("up") {
                let a = r.t < first ? SoftPress.down(held + r.t) : SoftPress.up(r.t - first) ?? .rest
                XCTAssertEqual(a.face, r.face, accuracy: 0.0001, "the face, \(r.t) ms after a press of \(held)")
                XCTAssertEqual(a.label, r.label, accuracy: 0.0001, "the words, \(r.t) ms after a press of \(held)")
                XCTAssertEqual(a.looksPressed, r.pressed, "the look, \(r.t) ms after a press of \(held)")
            }
        }
    }

    /// Held it stands still all the way down, a new finger goes on from where the button is, and in the end it is at rest for good.
    func testItHoldsAndComesToRest() {
        for t in [85.0, 500, 60_000] { XCTAssertEqual(SoftPress.down(t), SoftPress.Amount(face: 1, label: 1)) }
        XCTAssertEqual(SoftPress.down(0, from: .init(face: 0.7, label: -0.2)), SoftPress.Amount(face: 0.7, label: 0.14))
        XCTAssertNil(SoftPress.up(271)); XCTAssertNotNil(SoftPress.up(270))
    }
}
