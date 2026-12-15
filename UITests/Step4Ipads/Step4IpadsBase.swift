import XCTest

/// Step 4, tester "ipads" (iPad mini and iPad Pro 13-inch): shared helpers, adapted from the blind/b harness.
/// Screenshots and notes are attachments named i-<dev>-<test>-<seq>-<step>.
class Step4IpadsBase: XCTestCase {
    var app: XCUIApplication!
    var seq = 0
    var testTag = "t"
    var started = Date()

    var dev: String {
        let e = ProcessInfo.processInfo.environment
        if let d = e["S4_DEV"], !d.isEmpty { return d }
        return "ipad"
    }

    var isPro: Bool { dev.contains("13") || dev.contains("pro") }

    override func setUp() {
        continueAfterFailure = true
        app = XCUIApplication()
        XCUIDevice.shared.orientation = .portrait
        let n = name.components(separatedBy: " ").last ?? "t"
        testTag = n.replacingOccurrences(of: "]", with: "")
        started = Date()
    }

    override func tearDown() {
        XCUIDevice.shared.orientation = .portrait
        super.tearDown()
    }

    // MARK: capture

    func shot(_ step: String) {
        seq += 1
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = String(format: "i-%@-%@-%03d-%@", dev, testTag, seq, step)
        a.lifetime = .keepAlways
        add(a)
    }

    func note(_ step: String, _ text: String) {
        seq += 1
        let a = XCTAttachment(string: String(format: "t=%.1f s\n", Date().timeIntervalSince(started)) + text)
        a.name = String(format: "i-%@-%@-%03d-%@", dev, testTag, seq, step)
        a.lifetime = .keepAlways
        add(a)
    }

    func tree(_ step: String, _ el: XCUIElement? = nil) {
        note(step + "-tree", (el ?? app!).debugDescription)
    }

    /// The accessibility audit, recorded (never failing the test).
    func audit(_ step: String) {
        final class Box { var lines: [String] = [] }
        let box = Box()
        do {
            try app.performAccessibilityAudit(for: .all) { issue in
                var s = "[\(issue.auditType)] \(issue.compactDescription)"
                if let e = issue.element {
                    s += " | element: '\(e.label)' id='\(e.identifier)' type=\(e.elementType.rawValue) frame=\(e.frame)"
                }
                s += " | " + issue.detailedDescription
                box.lines.append(s)
                return true
            }
        } catch {
            box.lines.append("audit error: \(error)")
        }
        let lines = box.lines
        note("audit-" + step, lines.isEmpty ? "NO ISSUES" : "\(lines.count) issues\n" + lines.joined(separator: "\n"))
    }

    // MARK: app

    /// Launches the app. `uiTesting` adds -uiTesting; `intro` false adds -introDismissed YES.
    func launch(_ extra: [String] = [], uiTesting: Bool = true, intro: Bool = false, wait: Bool = true) {
        var args: [String] = []
        if uiTesting { args.append("-uiTesting") }
        if !intro { args += ["-introDismissed", "YES"] }
        app.launchArguments = args + extra
        app.launch()
        if wait { _ = tab("Home").waitForExistence(timeout: 40) }
    }

    func tab(_ name: String) -> XCUIElement {
        let inBar = app.tabBars.buttons[name]
        if inBar.exists { return inBar.firstMatch }
        for q in [app.buttons, app.cells] {
            let e = q.matching(NSPredicate(format: "label == %@", name)).firstMatch
            if e.exists && e.isHittable { return e }
        }
        return app.buttons[name].firstMatch
    }

    func goTab(_ name: String) {
        let t = tab(name)
        if t.waitForExistence(timeout: 5) && t.isHittable { t.tap() } else { note("missing-tab-\(name)", "tab \(name) not found or not hittable") }
    }

    func button(containing text: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }

    func rotate(_ o: UIDeviceOrientation) {
        XCUIDevice.shared.orientation = o
        sleep(2)
    }

    var web: XCUIElement { app.webViews.firstMatch }

    func has(_ label: String) -> Bool {
        let b = app.buttons[label].firstMatch
        return b.exists && b.isHittable
    }

    var traceShown: XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "identifier == 'reader-trace' AND label CONTAINS 'state: shown'")).firstMatch
    }

    @discardableResult
    func waitShown(_ t: TimeInterval = 45) -> Bool {
        let ok = traceShown.waitForExistence(timeout: t)
        sleep(2)
        return ok
    }

    func traceText() -> String {
        let t = app.staticTexts["reader-trace"].firstMatch
        return t.exists ? t.label : "no trace"
    }

    func barState(_ step: String) {
        let names = ["Back", "Contents", "Share", "More", "Close", "Done"]
        note(step + "-bar", names.map { "\($0)=\(has($0))" }.joined(separator: " ") + "\nkeyboard: \(app.keyboards.count)\n" + String(traceText().suffix(500)))
    }

    /// Scrolls the current screen until a button whose label contains `title` is hittable, then taps it.
    func findAndTap(_ title: String, swipes: Int = 12) -> Bool {
        let el = button(containing: title)
        for _ in 0..<swipes {
            if el.exists && el.isHittable { el.tap(); return true }
            app.swipeUp(velocity: .default)
        }
        if el.exists && el.isHittable { el.tap(); return true }
        note("not-found", "could not reach '\(title)'")
        return false
    }

    func openFromLatestTop(_ title: String) -> Bool {
        goTab("Latest"); sleep(1)
        for _ in 0..<3 { app.swipeDown(velocity: .fast) }
        return findAndTap(title, swipes: 10)
    }

    func back() {
        let b = app.buttons["Back"].firstMatch
        if b.exists && b.isHittable { b.tap() } else { note("no-back", "no Back button") }
        sleep(2)
    }

    func closeCover() {
        let c = app.buttons["Close"].firstMatch
        if c.exists && c.isHittable { c.tap() } else { note("no-close", "no Close button") }
        sleep(2)
    }

    /// Buttons whose frame starts above `maxY` (the bars), with labels and frames.
    func topButtons(_ step: String, maxY: CGFloat = 150) {
        var s: [String] = []
        let all = app.buttons.allElementsBoundByIndex
        for b in all.prefix(120) where b.exists && b.frame.minY < maxY {
            s.append("'\(b.label)' id='\(b.identifier)' \(b.frame) hit=\(b.isHittable)")
        }
        note(step + "-top-buttons", s.joined(separator: "\n"))
    }

    func buttonList(_ step: String) {
        var s: [String] = []
        let all = app.buttons.allElementsBoundByIndex
        for b in all.prefix(200) where b.exists {
            s.append("'\(b.label)' id='\(b.identifier)' \(b.frame) hit=\(b.isHittable)")
        }
        note(step + "-buttons", s.joined(separator: "\n"))
    }

    /// Screenshots at the given seconds after now (cumulative).
    func burst(_ tag: String, _ times: [Double]) {
        var t0 = 0.0
        for t in times {
            let d = max(0, t - t0)
            usleep(useconds_t(d * 1_000_000))
            t0 = t
            shot("\(tag)-\(String(format: "%.1fs", t))")
        }
    }

    func swipes(_ el: XCUIElement, up: Bool, n: Int, v: XCUIGestureVelocity = .fast) {
        for _ in 0..<n { if up { el.swipeUp(velocity: v) } else { el.swipeDown(velocity: v) } }
    }

    /// A tap at the middle of an element's frame (for page elements XCUITest calls not hittable).
    func tapCenter(_ e: XCUIElement) {
        let f = e.frame
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: f.midX, dy: f.midY)).tap()
    }

    /// As JourneyTests: short drags until the element's middle is clear of the bars.
    @discardableResult
    func scrollIntoView(_ e: XCUIElement, steps: Int = 50) -> Bool {
        guard e.waitForExistence(timeout: 8) else { return false }
        let w = app.windows.firstMatch.frame
        let top = w.minY + w.height * 0.22, bottom = w.maxY - w.height * 0.22
        for _ in 0..<steps {
            guard e.exists else { return false }
            let y = e.frame.midY
            if e.frame.height <= 0 { web.swipeUp(velocity: .slow); continue }
            if y >= top, y <= bottom { return true }
            if abs(y - (y < top ? top : bottom)) > w.height * 3 {
                if y > bottom { web.swipeUp(velocity: .fast) } else { web.swipeDown(velocity: .fast) }
                sleep(1)
                continue
            }
            let from = web.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: y > bottom ? 0.7 : 0.35))
            let to = web.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: y > bottom ? 0.35 : 0.7))
            from.press(forDuration: 0.05, thenDragTo: to, withVelocity: .slow, thenHoldForDuration: 0.3)
        }
        let y = e.frame.midY
        return e.frame.height > 0 && y >= top && y <= bottom
    }

    /// The frame of the first page text that contains `text`.
    func frameOf(_ text: String) -> String {
        let e = web.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
        return e.exists ? "\(e.frame)" : "none"
    }

    // MARK: reader

    func chapter(_ prefix: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", prefix)).firstMatch
    }

    func contentsIsOpen(_ probe: String) -> Bool {
        let c = chapter(probe)
        return c.exists && c.isHittable
    }

    func tapContents() {
        let c = app.buttons["Contents"].firstMatch
        if !(c.exists && c.isHittable) { web.swipeDown(velocity: .slow); sleep(1) }
        if c.exists && c.isHittable { c.tap(); sleep(2) } else { note("no-contents-button", "Contents not hittable") }
    }

    func jump(_ name: String, probe: String, tag: String, times: [Double] = [0.3, 1.0, 3.0]) {
        if !contentsIsOpen(probe) { tapContents() }
        let c = chapter(name)
        if c.exists && !c.isHittable { c.swipeUp(); usleep(500_000) }
        if c.exists && c.isHittable {
            c.tap()
            burst(tag, times)
            barState(tag)
        } else { note("\(tag)-missing", "chapter \(name) not reachable") }
    }

    // MARK: keys

    func key(_ k: XCUIKeyboardKey, _ mods: XCUIElement.KeyModifierFlags = []) {
        app.typeKey(k, modifierFlags: mods)
        usleep(700_000)
    }

    func keyChar(_ s: String, _ mods: XCUIElement.KeyModifierFlags = []) {
        app.typeKey(s, modifierFlags: mods)
        usleep(700_000)
    }

    func dismissPopover() {
        key(.escape)
        sleep(1)
        let r = app.otherElements["PopoverDismissRegion"].firstMatch
        if r.exists { r.tap(); sleep(1) }
    }

    // MARK: the visit counter's trace (under -uiTesting)

    func countLines() -> [String] {
        let el = app.staticTexts["count-trace"].firstMatch
        guard el.exists else { return [] }
        return el.label.split(separator: "\n").dropFirst().map(String.init)
    }

    func countHeader() -> String {
        let el = app.staticTexts["count-trace"].firstMatch
        return el.exists ? (el.label.split(separator: "\n").first.map(String.init) ?? "") : "no count trace"
    }

    func countNote(_ step: String) {
        let c = countLines()
        note(step + "-counts", "n=\(c.count)\n" + countHeader() + "\n" + c.joined(separator: "\n"))
    }

    @discardableResult
    func waitForCounts(_ n: Int, timeout: TimeInterval = 25) -> Int {
        let start = Date()
        var c = countLines().count
        while c < n && Date().timeIntervalSince(start) < timeout { sleep(1); c = countLines().count }
        return c
    }
}
