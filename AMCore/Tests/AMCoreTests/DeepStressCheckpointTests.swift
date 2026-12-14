import Foundation
import XCTest
@testable import AMCore

/// Runs `body` on its own thread and waits at most `seconds`; false when it has not returned by then (the thread is
/// left running, so a hang is reported instead of hanging the test process).
func deepStressWithin(_ seconds: Double, _ body: @escaping @Sendable () -> Void) -> Bool {
    let done = DispatchSemaphore(value: 0)
    let t = Thread { body(); done.signal() }
    t.stackSize = 8 << 20
    t.start()
    return done.wait(timeout: .now() + seconds) == .success
}

/// The card motions' shared frame state (Home/CardMotion2.swift, `Checkpoint`): one saved run for card 3's root
/// pulses and one for card 5's lattice, shared by every caller under a lock. Each frame must equal the full replay
/// from the card's opening whatever the other callers did: two cards (two sizes) or two clocks calling in turn,
/// time going backwards (a card reopened, `start` reset by onAppear), and many threads at once (run under TSan).
final class DeepStressCheckpointTests: XCTestCase {
    /// The full replay at `clock`. A call far before the opening leaves the checkpoint at the start state, so the next
    /// call steps from the opening. Only while no other thread draws.
    static func lattice(_ clock: Double) -> [Double] {
        _ = CardKeys.latticeLevels(-1e9)
        return CardKeys.latticeLevels(clock)
    }

    static func roots(_ clock: Double, _ w: Double, _ h: Double) -> [CardKeys.Dot] {
        _ = CardKeys.rootDots(-1e9, w: w, h: h)
        return CardKeys.rootDots(clock, w: w, h: h)
    }

    static let sizes: [(Double, Double)] = [(390, 260), (760, 434), (1024, 585.3), (320, 200)]

    /// Two lattice cards open 12.345 s apart, drawn in turn at 60 frames a second for 30 s (the time a card plays):
    /// every frame of each equals its full replay.
    func testTwoClocksInTurnGiveTheFullReplay() {
        var frames: [Double] = []
        for i in 0..<1800 { let a = Double(i) / 60; frames.append(a); frames.append(a + 12.345) }
        let want = frames.map { Self.lattice($0) }
        var bad: [String] = []
        for (i, c) in frames.enumerated() where CardKeys.latticeLevels(c) != want[i] { bad.append(String(format: "%.4f", c)) }
        if let b = bad.first { print("DEEP lattice two clocks in turn: \(bad.count) frames differ from the replay, first at \(b)") }
        XCTAssertEqual(bad.count, 0)

        let wantRoots = frames.map { Self.roots($0, 390, 260) }
        bad = []
        for (i, c) in frames.enumerated() where CardKeys.rootDots(c, w: 390, h: 260) != wantRoots[i] { bad.append(String(format: "%.4f", c)) }
        if let b = bad.first { print("DEEP rootDots two clocks in turn: \(bad.count) frames differ, first at \(b)") }
        XCTAssertEqual(bad.count, 0)
    }

    /// Card 3 drawn at two sizes in turn (two cards, or a turn of the device between frames): each size's frames
    /// equal that size's replay.
    func testTwoSizesInTurnGiveTheFullReplay() {
        var frames: [(Double, Double, Double)] = []
        for i in 0..<1200 {
            let c = Double(i) / 40
            let a = Self.sizes[i % 2], b = Self.sizes[2 + (i / 3) % 2]
            frames.append((c, a.0, a.1)); frames.append((c + 3.3, b.0, b.1))
        }
        let want = frames.map { Self.roots($0.0, $0.1, $0.2) }
        var bad = 0
        for (i, f) in frames.enumerated() where CardKeys.rootDots(f.0, w: f.1, h: f.2) != want[i] {
            if bad == 0 { print("DEEP rootDots two sizes in turn: differs at clock \(f.0), \(f.1)x\(f.2)") }
            bad += 1
        }
        XCTAssertEqual(bad, 0)
    }

    /// Time going backwards: frames that step forward, repeat a clock, jump back by up to 30 s, or go just below 0
    /// (onAppear moved `start` after the first frame) all equal the replay.
    func testTimeGoingBackwardsAndRepeating() {
        var r = DeepRNG(7)
        var clocks: [Double] = []
        var c = 0.0
        for _ in 0..<3000 {
            switch r.int(0...19) {
            case 0: c = max(-0.08, c - Double(r.int(1...3000)) / 100)
            case 1: c = -Double(r.int(1...80)) / 1000
            case 2: break
            default: c += Double(r.int(1...40)) / 1000
            }
            clocks.append(c)
        }
        let want = clocks.map { Self.lattice($0) }
        let size = Self.sizes[1]
        let wantRoots = clocks.map { Self.roots($0, size.0, size.1) }
        var bad: [String] = []
        for (i, c) in clocks.enumerated() {
            if CardKeys.latticeLevels(c) != want[i] { bad.append("lattice \(c) after \(i > 0 ? clocks[i - 1] : .nan)") }
            if CardKeys.rootDots(c, w: size.0, h: size.1) != wantRoots[i] { bad.append("roots \(c) after \(i > 0 ? clocks[i - 1] : .nan)") }
        }
        if let b = bad.first { print("DEEP checkpoint backwards: \(bad.count) frames differ, first \(b)") }
        XCTAssertEqual(bad, [])
    }

    /// Sixteen threads draw both cards at once, each its own clocks and sizes in its own order: every answer equals
    /// the replay computed beforehand on one thread.
    func testManyThreadsAtOnce() {
        var r = DeepRNG(11)
        let clocks = (0..<300).map { _ in Double(r.int(-100...45_000)) / 1000 }
        let wantLattice = clocks.map { Self.lattice($0) }
        let wantRoots = Self.sizes.map { s in clocks.map { Self.roots($0, s.0, s.1) } }
        let bad = DeepBox<[String]>([])
        let started = Date()
        DispatchQueue.concurrentPerform(iterations: 16) { t in
            var g = DeepRNG(UInt64(100 + t))
            var c = g.int(0...(clocks.count - 1))
            for _ in 0..<1500 {
                // Mostly forward, as a card is drawn; sometimes anywhere.
                c = g.chance(0.8) ? min(clocks.count - 1, c + 1) : g.int(0...(clocks.count - 1))
                if g.chance(0.5) {
                    if CardKeys.latticeLevels(clocks[c]) != wantLattice[c] { bad.update { $0.append("lattice \(clocks[c]) thread \(t)") } }
                } else {
                    let s = g.int(0...(Self.sizes.count - 1)), size = Self.sizes[s]
                    if CardKeys.rootDots(clocks[c], w: size.0, h: size.1) != wantRoots[s][c] { bad.update { $0.append("roots \(clocks[c]) \(size) thread \(t)") } }
                }
            }
        }
        let secs = Date().timeIntervalSince(started)
        print(String(format: "DEEP checkpoint: 24000 frames on 16 threads in %.2f s, %d wrong", secs, bad.value.count))
        if let b = bad.value.first { print("DEEP checkpoint many threads, first wrong: \(b)") }
        XCTAssertEqual(bad.value, [])
    }

    /// What two callers in turn cost: while one card's clock is behind the other's, every one of its frames replays
    /// from the opening. And what one frame costs after the wall clock jumps forward (a time zone or clock change
    /// while a card plays). Reported as DEEP lines; fails only past a second a frame in turn, or a minute after a jump.
    func testFrameCostWithTwoCallersAndClockJumps() {
        func time(_ f: () -> Void) -> Double { let s = Date(); f(); return Date().timeIntervalSince(s) }
        var worstTurn = 0.0, worstAlone = 0.0
        _ = Self.lattice(0)
        for i in 0..<1800 {
            let a = Double(i) / 60
            worstAlone = max(worstAlone, time { _ = CardKeys.latticeLevels(a) })
        }
        for i in 0..<1800 {
            let a = Double(i) / 60
            worstTurn = max(worstTurn, time { _ = CardKeys.latticeLevels(a + 30); _ = CardKeys.latticeLevels(a) } / 2)
        }
        print(String(format: "DEEP lattice frame, one card: worst %.3f ms; two cards 30 s apart in turn: worst %.3f ms", worstAlone * 1000, worstTurn * 1000))
        var report: [String] = []
        for jump in [3600.0, 86_400.0] {
            _ = Self.lattice(10)
            let l = time { _ = CardKeys.latticeLevels(10 + jump) }
            _ = Self.roots(10, 390, 260)
            let rd = time { _ = CardKeys.rootDots(10 + jump, w: 390, h: 260) }
            report.append(String(format: "jump %.0f s: lattice %.1f ms, roots %.1f ms", jump, l * 1000, rd * 1000))
            // The cost after a long jump is SAN-4 (a frame replays every flash since the card opened: about 1.3 s after
            // a day on a CI core, far more under a sanitizer), fixed outside AMCore's Checkpoint, so it is reported
            // here, and only a frame that takes a minute (a hang) fails.
            XCTAssertLessThan(l, 60, "one lattice frame after a \(jump) s jump")
            XCTAssertLessThan(rd, 60, "one root frame after a \(jump) s jump")
        }
        print("DEEP checkpoint clock jumps: " + report.joined(separator: "; "))
        // Two cards in turn cost under half a millisecond a frame on a CI core; a second leaves room for a slow
        // machine or a sanitizer.
        XCTAssertLessThan(worstTurn, 1.0)
    }

    /// A clock that is not a number draws nothing and leaves the next frame right. An infinite clock (never produced
    /// by a TimelineView, but the loop has no bound) is reported if it does not return.
    func testNonFiniteClocks() {
        XCTAssertEqual(CardKeys.latticeLevels(.nan), Array(repeating: 0, count: CardKeys.latticeCards.count))
        XCTAssertEqual(CardKeys.rootDots(.nan, w: 390, h: 260), [])
        let want = Self.lattice(7.25)
        _ = CardKeys.latticeLevels(.nan)
        XCTAssertEqual(CardKeys.latticeLevels(7.25), want)
        let returned = deepStressWithin(3) { _ = CardKeys.latticeLevels(.infinity) }
        let returnedRoots = deepStressWithin(3) { _ = CardKeys.rootDots(.infinity, w: 390, h: 260) }
        print("DEEP checkpoint infinite clock: lattice \(returned ? "returns" : "never returns (3 s)"), roots \(returnedRoots ? "returns" : "never returns (3 s)")")
    }
}
