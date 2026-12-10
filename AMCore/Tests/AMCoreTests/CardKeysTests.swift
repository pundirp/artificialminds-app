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

final class CardKeysRootsTests: XCTestCase {
    func testCard3Pulses() {
        // A pulse leaves at once: within a second there are dots near the first route's tip.
        let d = CardKeys.rootDots(0.6, w: 760, h: 434)
        XCTAssertFalse(d.isEmpty)
        XCTAssertLessThan(d.last!.x, 760 * 0.3)
        // Never more than three heads (radius 8 u) at once over a minute.
        for t in stride(from: 0.0, through: 60, by: 0.5) {
            XCTAssertLessThanOrEqual(CardKeys.rootDots(t, w: 760, h: 434).filter { abs($0.r - 8) < 1e-9 }.count, 3, "at \(t)")
        }
        XCTAssertEqual(CardKeys.rootDots(5, w: 760, h: 434, reduced: true).count, 8)
    }
}

final class CardKeysLatticeTests: XCTestCase {
    func testCard5Flashes() {
        XCTAssertEqual(CardKeys.latticeCards.count, 31)
        // About five cards are red at once, never all, from the first moment.
        for t in stride(from: 0.0, through: 30, by: 0.7) {
            let lit = CardKeys.latticeLevels(t).filter { $0 > 0.05 }.count
            XCTAssertGreaterThanOrEqual(lit, 2, "at \(t)")
            XCTAssertLessThanOrEqual(lit, 12, "at \(t)")
        }
        XCTAssertLessThanOrEqual(CardKeys.latticeLevels(3).max()!, 0.8 + 1e-9)
        XCTAssertEqual(CardKeys.latticeLevels(3, reduced: true).max()!, 0)
        XCTAssertEqual(CardKeys.latticeLevels(4.2), CardKeys.latticeLevels(4.2), "the same every time")
    }
}

final class CardKeysReaderTests: XCTestCase {
    func testCard7FootMatchesTheWebsite() throws {
        let v = try JSONSerialization.jsonObject(with: Fixture.data("foot-vectors.json")) as! [[String: Double]]
        for x in v { XCTAssertEqual(CardKeys.footAngle(x["t"]!), x["a"]!, accuracy: 1e-9, "at \(x["t"]!)") }
        XCTAssertEqual(CardKeys.footAngle(3, reduced: true), 0)
        XCTAssertEqual(CardKeys.readerLampLevel(2), 1, accuracy: 1e-9)
        XCTAssertEqual(CardKeys.readerLampLevel(0), 0, accuracy: 1e-9)
        XCTAssertEqual(CardKeys.readerPivot.0, (755 - 376) / 994.0, accuracy: 1e-12)
    }
}

final class CardKeysGreetingTests: XCTestCase {
    func testCard10MatchesTheWebsite() throws {
        let v = try JSONSerialization.jsonObject(with: Fixture.data("greeting-vectors.json")) as! [[String: Any]]
        for x in v {
            let t = x["t"] as! Double
            let g = CardKeys.greeting(t)
            guard let p = x["p"] as? [String: Double] else { XCTAssertFalse(g.visible, "at \(t)"); continue }
            XCTAssertTrue(g.visible, "at \(t)")
            for (k, got) in [("layer", g.layer), ("cap", g.cap), ("spec", g.spec), ("specPatch", g.specPatch), ("glass", g.glass),
                             ("bandX", g.bandX), ("viewfinder", g.viewfinder), ("viewfinderBandX", g.viewfinderBandX)] {
                XCTAssertEqual(got, p[k]!, accuracy: 1e-9, "\(k) at \(t)")
            }
        }
        XCTAssertFalse(CardKeys.greeting(2, reduced: true).visible)
    }
}

final class CardKeysShakeTests: XCTestCase {
    func testCard9MatchesTheWebsite() throws {
        let o = try JSONSerialization.jsonObject(with: Fixture.data("shake-vectors.json")) as! [String: Any]
        XCTAssertEqual(CardKeys.shakeLength, o["end"] as! Double, accuracy: 1e-9)
        for x in o["v"] as! [[String: Double]] {
            let a = CardKeys.shakeAngles(x["t"]!)
            XCTAssertEqual(a.theta, x["th"]!, accuracy: 1e-12)
            XCTAssertEqual(a.phi, x["ph"]!, accuracy: 1e-12)
        }
        XCTAssertEqual(CardKeys.armShake(0.4).phi, 0)
        XCTAssertEqual(CardKeys.armShake(3, reduced: true).phi, 0)
    }
}
