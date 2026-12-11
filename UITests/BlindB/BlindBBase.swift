import XCTest

/// Blind tester B (iPads): shared helpers. Screenshots are attachments named b-<dev>-<test>-<seq>-<step>.
class BlindBBase: XCTestCase {
    var app: XCUIApplication!
    var seq = 0
    var testTag = "t"

    var dev: String {
        let e = ProcessInfo.processInfo.environment
        if let d = e["BB_DEV"], !d.isEmpty { return d }
        return "ipad"
    }

    override func setUp() {
        continueAfterFailure = true
        app = XCUIApplication()
        XCUIDevice.shared.orientation = .portrait
        let n = name.components(separatedBy: " ").last ?? "t"
        testTag = n.replacingOccurrences(of: "]", with: "")
    }

    override func tearDown() {
        XCUIDevice.shared.orientation = .portrait
        super.tearDown()
    }

    // MARK: capture

    func shot(_ step: String) {
        seq += 1
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = String(format: "b-%@-%@-%03d-%@", dev, testTag, seq, step)
        a.lifetime = .keepAlways
        add(a)
    }

    func note(_ step: String, _ text: String) {
        seq += 1
        let a = XCTAttachment(string: text)
        a.name = String(format: "b-%@-%@-%03d-%@", dev, testTag, seq, step)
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

    func launch(_ extra: [String] = [], uiTesting: Bool = true, wait: Bool = true) {
        var args = ["-introDismissed", "YES"]
        if uiTesting { args.insert("-uiTesting", at: 0) }
        app.launchArguments = args + extra
        app.launch()
        if wait { _ = tab("Home").waitForExistence(timeout: 40) }
    }

    func tab(_ name: String) -> XCUIElement {
        let inBar = app.tabBars.buttons[name]
        return inBar.exists ? inBar.firstMatch : app.buttons[name].firstMatch
    }

    func goTab(_ name: String) {
        let t = tab(name)
        if t.waitForExistence(timeout: 5) { t.tap() } else { note("missing-tab-\(name)", "tab \(name) not found") }
    }

    func button(containing text: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }

    func rotate(_ o: UIDeviceOrientation) {
        XCUIDevice.shared.orientation = o
        sleep(2)
    }

    var traceShown: XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "identifier == 'reader-trace' AND label CONTAINS 'state: shown'")).firstMatch
    }

    func waitShown(_ t: TimeInterval = 45) -> Bool {
        let ok = traceShown.waitForExistence(timeout: t)
        sleep(2)
        return ok
    }

    func traceText() -> String {
        let t = app.staticTexts["reader-trace"].firstMatch
        return t.exists ? t.label : "no trace"
    }

    /// Scrolls the current tab until a button whose label contains `title` is hittable, then taps it.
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

    func openFromLatest(_ title: String) -> Bool {
        goTab("Latest")
        sleep(1)
        // back to top
        for _ in 0..<4 { app.swipeDown(velocity: .fast) }
        return findAndTap(title)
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

    /// All visible buttons' labels and frames, as a list.
    func buttonList(_ step: String) {
        var s: [String] = []
        let all = app.buttons.allElementsBoundByIndex
        for b in all.prefix(250) where b.exists {
            s.append("'\(b.label)' id='\(b.identifier)' \(b.frame) hit=\(b.isHittable)")
        }
        note(step + "-buttons", s.joined(separator: "\n"))
    }

    func windowInfo(_ step: String) {
        let w = app.windows.firstMatch
        note(step + "-window", "window frame: \(w.exists ? "\(w.frame)" : "none")  orientation: \(XCUIDevice.shared.orientation.rawValue)")
    }

    // MARK: hardware keyboard (XCUIElement.typeKey, called through the runtime so the test compiles either way)

    static let cmd: UInt = 1 << 4
    static let shift: UInt = 1 << 1

    @discardableResult
    func key(_ k: String, _ mods: UInt = 0, on el: XCUIElement? = nil) -> Bool {
        let target: XCUIElement = el ?? app!
        let sel = NSSelectorFromString("typeKey:modifierFlags:")
        guard target.responds(to: sel), let imp = target.method(for: sel) else {
            note("no-typeKey", "typeKey:modifierFlags: not available on this platform")
            return false
        }
        typealias F = @convention(c) (AnyObject, Selector, NSString, UInt) -> Void
        let f = unsafeBitCast(imp, to: F.self)
        f(target, sel, k as NSString, mods)
        usleep(600_000)
        return true
    }

    static let up = "\u{F700}", down = "\u{F701}", left = "\u{F702}", right = "\u{F703}"
    static let esc = "\u{1B}", tabKey = "\t", ret = "\r"
}
