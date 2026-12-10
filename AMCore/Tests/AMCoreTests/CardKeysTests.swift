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

final class GustTests: XCTestCase {
    /// 90 frames of 1/60 s after the warm-up, as the website's card8 steps them; every 15th frame is compared.
    func testCard8MatchesTheWebsite() throws {
        let v = try JSONSerialization.jsonObject(with: Fixture.data("gust-vectors.json")) as! [[String: Double]]
        XCTAssertEqual(v.count, 6)
        var g = Gust()
        // The first frame is the plain drawing: the ease-in has not begun, so every movement is zero (the awning's
        // wave phase runs from the start, but a wave of size zero moves nothing).
        let s0 = g.state
        for x in [s0.th, s0.awA, s0.awB, s0.br, s0.ap, s0.tilt] { XCTAssertEqual(x, 0, accuracy: 1e-12) }
        var frame = 0
        for x in v {
            while Double(frame) < x["frame"]! { g.advance(1.0 / 60); frame += 1 }
            let s = g.state
            for (k, got) in [("th", s.th), ("awA", s.awA), ("awB", s.awB), ("phase", s.phase), ("br", s.br), ("ap", s.ap), ("tilt", s.tilt)] {
                XCTAssertEqual(got, x[k]!, accuracy: 1e-9, "\(k) at frame \(frame)")
            }
        }
    }

    /// The settings bound the motion: over two minutes at 60 frames a second the van never turns more than a
    /// few degrees and nothing is ever not a number. A long frame (the app in the background) is stepped finely.
    func testCard8StaysBounded() {
        var g = Gust()
        var most = Gust.State()
        for i in 0..<(60 * 120) {
            g.advance(i == 600 ? 2.5 : 1.0 / 60)
            let s = g.state
            for x in [s.th, s.awA, s.awB, s.phase, s.br, s.ap, s.tilt] { XCTAssertTrue(x.isFinite) }
            most.th = max(most.th, abs(s.th)); most.awA = max(most.awA, abs(s.awA)); most.awB = max(most.awB, abs(s.awB))
            most.br = max(most.br, abs(s.br)); most.ap = max(most.ap, abs(s.ap)); most.tilt = max(most.tilt, abs(s.tilt))
        }
        XCTAssertLessThan(most.th, 2.5)
        XCTAssertLessThan(most.awA, 24)
        XCTAssertLessThanOrEqual(most.awB, 2 + 1e-9)
        XCTAssertLessThanOrEqual(most.br, 1.9 + 1e-9)
        XCTAssertLessThan(most.ap, 24)
        XCTAssertLessThanOrEqual(most.tilt, 0.5 + 1e-9)
        XCTAssertGreaterThan(most.th, 0.3, "the van does sway")
    }

    /// Two winds started alike stay alike: nothing random, so a screenshot can be repeated.
    func testCard8IsTheSameEveryTime() {
        var a = Gust(), b = Gust()
        for _ in 0..<120 { a.advance(1.0 / 60); b.advance(1.0 / 60) }
        XCTAssertEqual(a.state, b.state)
    }
}
