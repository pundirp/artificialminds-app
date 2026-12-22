import ObjectiveC
import XCTest

/// After a turn the test tool can wait 60 seconds before every step ("App animations complete notification not
/// received"). Here the tool's wait is switched off, so that a finger's touch comes at once and the app's own answer is
/// timed. Test code only: nothing of the app is changed.
final class CornerTurnTests: CornerCase {
    nonisolated(unsafe) private static var kept: [(Method, IMP)] = []

    /// Switches the tool's wait for a resting app off; says which of its two known methods were there.
    private func waits(off: Bool) {
        if !off { for (m, i) in Self.kept { method_setImplementation(m, i) }; Self.kept = []; return }
        guard Self.kept.isEmpty, let c: AnyClass = NSClassFromString("XCUIApplicationProcess") else { return }
        let one: @convention(block) (AnyObject, Bool) -> Void = { _, _ in }
        let two: @convention(block) (AnyObject, Bool, Bool) -> Void = { _, _, _ in }
        for (name, block) in [("waitForQuiescenceIncludingAnimationsIdle:", one as Any), ("waitForQuiescenceIncludingAnimationsIdle:isPreEvent:", two as Any)] {
            guard let m = class_getInstanceMethod(c, NSSelectorFromString(name)) else { continue }
            Self.kept.append((m, method_setImplementation(m, imp_implementationWithBlock(block))))
            say("the tool's wait \(name) is off")
        }
        if Self.kept.isEmpty { say("the tool's wait could not be switched off") }
    }

    override func tearDown() { waits(off: false); super.tearDown() }

    /// Seconds until the screen has changed after `act` returns; nil when it does not in 8 seconds.
    private func answer(_ act: () -> Void) -> Double? {
        let before = look()
        act()
        let t = Date()
        while Date().timeIntervalSince(t) < 8 { if look().differs(from: before) > 0.05 { return Date().timeIntervalSince(t) } }
        return nil
    }

    private func pictures() -> [Seen] {
        let w = window
        return everything().filter { $0.type == .button && $0.inScroll && $0.id != "gallery-today" && $0.frame.width > 40 && $0.frame.height > 60
            && w.insetBy(dx: 0, dy: 70).contains(CGPoint(x: $0.frame.midX, y: $0.frame.midY)) }
    }

    func testTheGalleryAnswersAFingerAfterATurn() {
        launch()
        tab("Gallery").tap()
        sleep(2)
        waits(off: true)
        drag(-0.6); drag(-0.6)
        sleep(1)
        var slow: [String] = [], times: [Double] = []
        func time(_ what: String, _ act: () -> Void) {
            let s = answer(act)
            say("\(what): " + (s.map { String(format: "the screen answers in %.2f s", $0) } ?? "NO ANSWER in 8 s"))
            if let s { times.append(s) }
            if s == nil || s! > 2 { slow.append(what); shot("no-answer-\(slow.count)") }
        }
        for turn in 1...8 {
            let side = turn % 2 == 1
            let before = Set(pictures().map(\.label)), was = window
            XCUIDevice.shared.orientation = side ? .landscapeLeft : .portrait
            let t = Date()
            while Date().timeIntervalSince(t) < 6 { thaw(); let w = window; if (w.width > w.height) == side && w != was { break } }
            let turned = Date().timeIntervalSince(t)
            let name = "turn \(turn), \(side ? "to its side" : "upright again")"
            // At once, before anything else is asked: a finger pulls the list.
            time("\(name), the window new after \(String(format: "%.1f", turned)) s, a pull") { drag(-0.25) }
            drag(0.25)
            sleep(1)
            let after = pictures(), kept = before.intersection(after.map(\.label))
            say("\(name): \(before.count) pictures in sight before, \(kept.count) of them after")
            if !before.isEmpty && kept.isEmpty { shot("turn-lost-\(turn)"); fault("\(name): none of the pictures in sight is left") }
            guard let p = after.first(where: { readable.insetBy(dx: 0, dy: 60).contains(CGPoint(x: $0.frame.midX, y: $0.frame.midY)) }) else { say("\(name): no picture to tap"); continue }
            time("\(name), a tap on a picture") { tapPoint(CGPoint(x: p.frame.midX, y: p.frame.midY)) }
            let close = any("viewer-close")
            if close.waitForExistence(timeout: 5) { time("\(name), Close") { close.tap() } } else { shot("turn-no-viewer-\(turn)"); fault("\(name): a tap on a picture does not open it") }
            sleep(1)
            time("\(name), the Latest tab") { tab("Latest").tap() }
            time("\(name), the Gallery tab") { tab("Gallery").tap() }
            sleep(1)
        }
        say("\(times.count) touches answered, the slowest in \(String(format: "%.2f", times.max() ?? 0)) s; \(slow.count) late or unanswered")
        // Was the tool's wait stuck all the while? One question with the wait on.
        waits(off: false)
        let t = Date()
        tab("Latest").tap()
        say("with the tool's wait on again one tap takes \(String(format: "%.1f", Date().timeIntervalSince(t))) s")
        if !slow.isEmpty { fault("after a turn a touch is not answered within 2 s: \(slow)") }
    }

    /// A picture tapped after a turn opens. First without any turn, the same way; then after turns; the tool's own tap and
    /// a finger's place in turn. Last, once with the tool's wait on.
    func testAPictureOpensAfterATurn() {
        launch()
        tab("Gallery").tap()
        sleep(2)
        waits(off: true)
        drag(-0.6); drag(-0.6)
        sleep(2)
        var lost: [String: Int] = [:], tries: [String: Int] = [:]
        func attempt(_ kind: String, _ byElement: Bool, wait: UInt32) {
            sleep(wait)
            thaw()
            let r = readable.insetBy(dx: 0, dy: 70)
            guard let p = pictures().first(where: { r.contains(CGPoint(x: $0.frame.midX, y: $0.frame.midY)) }) else { return say("\(kind): no picture in reach") }
            tries[kind, default: 0] += 1
            let e = app.buttons.matching(NSPredicate(format: "label == %@", p.label)).firstMatch
            let before = e.frame
            let t = Date()
            if byElement { e.tap() } else { tapPoint(CGPoint(x: p.frame.midX, y: p.frame.midY)) }
            let took = Date().timeIntervalSince(t)
            usleep(500_000)
            if lost.isEmpty { shot("tap-\(kind)-\(tries[kind]!)") }
            let open = any("viewer-close").waitForExistence(timeout: 5)
            let head = app.staticTexts["app-trace"].exists ? String(app.staticTexts["app-trace"].label.suffix(160)).replacingOccurrences(of: "\n", with: " / ") : ""
            say("\(kind), \(byElement ? "the tool's tap" : "a tap at its place"), '\(p.label)' at \(Int(p.frame.midX)),\(Int(p.frame.midY)) then \(Int(before.midX)),\(Int(before.midY)), window \(Int(window.width))x\(Int(window.height)), the tap took \(String(format: "%.1f", took)) s: opened \(open) | \(head)")
            if open { any("viewer-close").tap(); _ = any("viewer-close").waitForNonExistence(timeout: 5) }
            else { lost[kind, default: 0] += 1; shot("lost-\(kind)-\(tries[kind]!)") }
        }
        for i in 0..<6 { attempt("no turn", i % 2 == 0, wait: 1) }
        for i in 0..<8 {
            let side = i % 2 == 0
            XCUIDevice.shared.orientation = side ? .landscapeLeft : .portrait
            sleep(1)
            for k in 0..<3 { attempt(side ? "on its side" : "upright again", (i / 2 + k) % 2 == 0, wait: k == 0 ? 0 : 2) }
        }
        XCUIDevice.shared.orientation = .landscapeLeft
        sleep(2)
        XCUIDevice.shared.orientation = .portrait
        sleep(2)
        waits(off: false)
        attempt("with the tool's wait on", true, wait: 0)
        say("pictures tapped \(tries), lost \(lost)")
        if !lost.isEmpty { fault("a tap on a picture opens nothing: \(lost) of \(tries)") }
    }

    /// In run 51072325726 a picture tapped after a pull after a turn stayed shut, 7 of 8 times on an iPad. Which part of
    /// that sequence loses the tap: the turn, the pull in the turn, or the pull alone?
    func testAPictureOpensAfterAPullAndATurn() {
        launch()
        tab("Gallery").tap()
        sleep(2)
        waits(off: true)
        drag(-0.6); drag(-0.6)
        sleep(2)
        var lost: [String: Int] = [:], tries: [String: Int] = [:]
        func attempt(_ kind: String) {
            drag(-0.25); drag(0.25)
            sleep(1)
            thaw()
            let r = readable.insetBy(dx: 0, dy: 70)
            guard let p = pictures().first(where: { r.contains(CGPoint(x: $0.frame.midX, y: $0.frame.midY)) }) else { return say("\(kind): no picture in reach") }
            tries[kind, default: 0] += 1
            let e = app.buttons.matching(NSPredicate(format: "label == %@", p.label)).firstMatch, close = any("viewer-close")
            func tap() -> Bool { tapPoint(CGPoint(x: p.frame.midX, y: p.frame.midY)); return close.waitForExistence(timeout: 4) }
            var up = tap()
            let now = e.exists ? e.frame : .zero
            say("\(kind): '\(p.label)' at \(Int(p.frame.midX)),\(Int(p.frame.midY)), 4 s later at \(Int(now.midX)),\(Int(now.midY)): opened \(up)")
            if !up {
                lost[kind, default: 0] += 1
                shot("pull-lost-\(kind)-\(tries[kind]!)")
                if now.width > 0 { tapPoint(CGPoint(x: now.midX, y: now.midY)); up = close.waitForExistence(timeout: 4) }
                say("\(kind): a second tap where it stands now: opened \(up)")
            }
            if up { close.tap(); _ = close.waitForNonExistence(timeout: 5) }
            sleep(1)
        }
        for _ in 0..<4 { attempt("no turn") }
        for i in 0..<8 {
            let side = i % 2 == 0, was = window
            XCUIDevice.shared.orientation = side ? .landscapeLeft : .portrait
            let t = Date()
            while Date().timeIntervalSince(t) < 6 { thaw(); let w = window; if (w.width > w.height) == side && w != was { break } }
            if i < 4 { attempt(side ? "pulled in the turn to its side" : "pulled in the turn back") }
            else { sleep(3); attempt(side ? "pulled 3 s after the turn to its side" : "pulled 3 s after the turn back") }
        }
        say("tries \(tries), lost \(lost)")
        if !lost.isEmpty { fault("a tap on a picture opens nothing: \(lost) of \(tries)") }
    }

    /// How far a finger must pull the Menu down before it closes. Only counts; nothing here can fail.
    func testHowFarAPullClosesTheMenu() {
        launch()
        for dy in [200, 240, 280, 320] {
            var closed = 0
            for _ in 0..<3 {
                let map = app.buttons["Full site map"].firstMatch
                if !(map.exists && map.isHittable) { app.buttons["Menu"].firstMatch.tap(); _ = map.waitForExistence(timeout: 8); sleep(1) }
                let from = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: map.frame.minX + 60, dy: map.frame.maxY + 90))
                from.press(forDuration: 0.1, thenDragTo: from.withOffset(CGVector(dx: 0, dy: CGFloat(dy))), withVelocity: .fast, thenHoldForDuration: 0.2)
                sleep(2)
                if !(map.exists && map.isHittable) { closed += 1 }
            }
            say("a stopped pull of \(dy) points closes the Menu \(closed) of 3 times")
        }
    }
}
