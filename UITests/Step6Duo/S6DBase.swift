import XCTest
import UIKit

/// Step 6 tester duo: shared helpers (from step6/test-firstrun's S6FBase and step4/test-duo's Step4DuoBase, renamed).
/// Screenshots go straight to the host folder named by TEST_RUNNER_S6_OUT as <seq>__<test>__<label>.png (the workflow
/// scales and pushes them to step6/shots-duo), and every step prints a line "S6D t=<s> <test> <text>" into the log.
/// A command channel (.github/step6-duo/helper.sh) reaches the Mac for what a test cannot do inside the simulator.
class S6DBase: XCTestCase {
    var app: XCUIApplication!
    let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    static var counter = 0
    static var seq = 0
    var started = Date()
    var netCut = false
    var a11yTouched = false

    var env: [String: String] { ProcessInfo.processInfo.environment }
    var outDir: URL? {
        guard let o = env["S6_OUT"], !o.isEmpty else { return nil }
        let u = URL(fileURLWithPath: o)
        try? FileManager.default.createDirectory(at: u, withIntermediateDirectories: true)
        return u
    }
    var chan: String? { env["S6_CHAN"].flatMap { $0.isEmpty ? nil : $0 } }
    var testTag: String {
        let n = name.components(separatedBy: " ").last ?? name
        return n.replacingOccurrences(of: "]", with: "")
    }

    override func setUp() {
        continueAfterFailure = true
        started = Date()
        app = XCUIApplication()
    }

    override func tearDown() {
        if netCut { host("net-on"); netCut = false }
        if a11yTouched { host("a11y-reset"); a11yTouched = false }
        super.tearDown()
    }

    // MARK: Log and pictures

    func ts() -> String { String(format: "%.2f", Date().timeIntervalSince(started)) }

    func say(_ text: String) {
        let one = text.replacingOccurrences(of: "\n", with: " / ")
        print("S6D t=\(ts()) \(testTag) \(one.prefix(1500))")
    }

    /// Several lines, each with the prefix (for trees and audits).
    func sayLines(_ head: String, _ lines: [String]) {
        for l in lines { print("S6D t=\(ts()) \(testTag) \(head) \(l.prefix(400))") }
    }

    @discardableResult
    func shot(_ label: String) -> XCUIScreenshot {
        let s = XCUIScreen.main.screenshot()
        S6DBase.counter += 1
        let clean = label.replacingOccurrences(of: " ", with: "-").replacingOccurrences(of: "/", with: "-")
        let file = String(format: "%04d", S6DBase.counter) + "__" + testTag + "__" + clean
        say("shot \(file)")
        if let d = outDir { try? s.pngRepresentation.write(to: d.appendingPathComponent(file + ".png")) }
        return s
    }

    /// The Duo's second screen (the inner display, as XCUIScreen.screens[1]), when the simulator offers one.
    func shotInner(_ label: String) {
        let screens = XCUIScreen.screens
        guard screens.count > 1 else { say("inner \(label): only \(screens.count) screen"); return }
        let s = screens[1].screenshot()
        S6DBase.counter += 1
        let file = String(format: "%04d", S6DBase.counter) + "__" + testTag + "__inner-" + label.replacingOccurrences(of: " ", with: "-")
        say("shot \(file) size \(s.image.size)")
        if let d = outDir { try? s.pngRepresentation.write(to: d.appendingPathComponent(file + ".png")) }
    }

    /// A burst: pictures as fast as the runner takes them for `seconds`, each labelled with its time after `t0`.
    func burst(_ label: String, from t0: Date, seconds: Double, every: Double = 0.25) {
        let end = t0.addingTimeInterval(seconds)
        while Date() < end {
            let dt = Date().timeIntervalSince(t0)
            shot(String(format: "%@-%.2fs", label, dt))
            let next = Date().addingTimeInterval(every)
            while Date() < next { usleep(20_000) }
        }
    }

    // MARK: Launch and navigation

    func launch(_ args: [String] = ["-uiTesting", "-uiTestingForgetPlace"], env e: [String: String] = [:], waitHome: Bool = true) {
        app.launchArguments = args
        app.launchEnvironment = e
        let t0 = Date()
        app.launch()
        say("launched args=\(args.joined(separator: " ")) in \(String(format: "%.2f", Date().timeIntervalSince(t0))) s")
        if waitHome {
            let ok = tab("Home").waitForExistence(timeout: 45)
            say("home tab \(ok) at \(String(format: "%.2f", Date().timeIntervalSince(t0))) s")
        }
    }

    func any(_ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

    func tab(_ name: String) -> XCUIElement {
        let inBar = app.tabBars.buttons[name]
        return inBar.exists ? inBar.firstMatch : app.buttons[name].firstMatch
    }

    func btn(_ text: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }

    func text(_ t: String) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", t)).firstMatch
    }

    @discardableResult
    func tapIf(_ e: XCUIElement, wait: TimeInterval = 5) -> Bool {
        guard e.waitForExistence(timeout: wait) else { return false }
        if e.isHittable { e.tap() } else { e.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap() }
        return true
    }

    func tapAt(_ x: CGFloat, _ y: CGFloat) {
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: x, dy: y)).tap()
    }

    func trace(_ id: String = "reader-trace", chars: Int = 300) -> String {
        let t = app.staticTexts.matching(identifier: id).firstMatch
        guard t.exists else { return "no \(id)" }
        return String(t.label.suffix(chars))
    }

    /// The reader's hidden trace says "state: shown" once the page is up (only with -uiTesting or -uiTestingTrace).
    @discardableResult
    func waitShown(_ timeout: TimeInterval = 45) -> Double {
        let start = Date()
        let shown = app.staticTexts.matching(NSPredicate(format: "identifier == 'reader-trace' AND label CONTAINS 'state: shown'")).firstMatch
        if shown.waitForExistence(timeout: timeout) { return Date().timeIntervalSince(start) }
        if app.webViews.firstMatch.waitForExistence(timeout: 2) { return Date().timeIntervalSince(start) }
        return -1
    }

    func goTab(_ name: String) {
        let t = tab(name)
        if t.waitForExistence(timeout: 5) { t.tap(); usleep(800_000) } else { say("tab \(name) not found") }
    }

    func openFromLatest(_ title: String) -> Bool {
        goTab("Latest")
        let row = btn(title)
        if !row.waitForExistence(timeout: 5) {
            for _ in 0..<14 where !row.exists { app.swipeUp(velocity: .slow) }
        }
        guard row.exists else { say("latest row not found: \(title)"); return false }
        for _ in 0..<10 where !row.isHittable { app.swipeUp(velocity: .slow) }
        row.tap()
        return true
    }

    func back() {
        let b = app.buttons["Back"].firstMatch
        if b.waitForExistence(timeout: 3) && b.isHittable { b.tap(); sleep(1); return }
        app.swipeDown(velocity: .slow)
        if b.waitForExistence(timeout: 2) { b.tap() } else { edgeSwipe() }
        sleep(1)
    }

    func edgeSwipe() {
        let w = app.windows.firstMatch
        let s = w.coordinate(withNormalizedOffset: CGVector(dx: 0.0, dy: 0.5)).withOffset(CGVector(dx: 2, dy: 0))
        let e = w.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.5))
        s.press(forDuration: 0.05, thenDragTo: e, withVelocity: .fast, thenHoldForDuration: 0.05)
        sleep(1)
    }

    func closeTop() {
        let v = app.buttons["viewer-close"].firstMatch
        if v.exists && v.isHittable { v.tap(); sleep(1); return }
        let c = app.buttons["Close"].firstMatch
        if c.waitForExistence(timeout: 3) { c.tap(); sleep(1) }
    }

    func readerScroll(_ n: Int, velocity: XCUIGestureVelocity = .slow) {
        let w = app.webViews.firstMatch
        for _ in 0..<n { if w.exists { w.swipeUp(velocity: velocity) } else { app.swipeUp(velocity: velocity) } }
    }

    func tapAway() {
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.03)).tap()
        sleep(1)
    }

    // MARK: Element trees and audits, printed

    static let typeNames: [UInt: String] = [1: "other", 2: "app", 4: "window", 5: "sheet", 7: "alert", 9: "button",
        19: "keyboard", 21: "navbar", 22: "tabbar", 24: "toolbar", 25: "statusbar", 26: "table", 32: "collection",
        34: "pageind", 35: "progress", 36: "activity", 42: "link", 43: "image", 45: "searchfield", 46: "scroll",
        48: "text", 49: "textfield", 52: "textview", 53: "menu", 54: "menuitem", 58: "webview", 75: "cell"]

    static let keepTypes: [XCUIElement.ElementType] = [.button, .staticText, .link, .image, .searchField, .textField, .tabBar, .cell, .slider, .switch, .alert, .sheet]

    /// The tappable and readable elements in one compact list (type|id|label|frame). Web content is skipped unless asked.
    func controls(_ label: String, root: XCUIElement? = nil, web: Bool = false, max: Int = 120) {
        guard let snap = try? (root ?? app).snapshot() else { say("\(label) controls: no snapshot"); return }
        var lines: [String] = []
        func walk(_ s: XCUIElementSnapshot, inWeb: Bool) {
            guard lines.count < max else { return }
            let t = s.elementType
            let isWeb = inWeb || t == .webView
            let keep = S6DBase.keepTypes.contains(t)
            if keep && (!isWeb || web || t == .webView) {
                let f = s.frame
                let n = S6DBase.typeNames[t.rawValue] ?? "\(t.rawValue)"
                let lab = String(s.label.prefix(90)).replacingOccurrences(of: "\n", with: " / ")
                if !(s.identifier.contains("trace") || s.identifier == "count-trace") {
                    lines.append("\(n)|\(s.identifier)|\(lab)|\(Int(f.minX)),\(Int(f.minY)),\(Int(f.width))x\(Int(f.height))")
                }
            }
            if t == .webView && !web { lines.append("webview|\(s.identifier)||\(Int(s.frame.minX)),\(Int(s.frame.minY)),\(Int(s.frame.width))x\(Int(s.frame.height))"); return }
            for c in s.children { walk(c, inWeb: isWeb) }
        }
        walk(snap, inWeb: false)
        sayLines("\(label) el", lines)
    }

    static func auditName(_ t: XCUIAccessibilityAuditType) -> String {
        switch t {
        case .contrast: return "contrast"
        case .elementDetection: return "elementDetection"
        case .hitRegion: return "hitRegion"
        case .sufficientElementDescription: return "description"
        case .dynamicType: return "dynamicType"
        case .textClipped: return "textClipped"
        case .trait: return "trait"
        default: return "type\(t.rawValue)"
        }
    }

    /// The accessibility audit, each issue sorted: app view, trace (test only), web page, system.
    func audit(_ label: String) {
        var issues: [String] = []
        do {
            try app.performAccessibilityAudit(for: .all) { issue in
                var el = "no element"; var kind = "system"
                if let e = issue.element {
                    let f = e.frame
                    let tn = S6DBase.typeNames[e.elementType.rawValue] ?? "\(e.elementType.rawValue)"
                    el = "\(tn) '\(e.label.prefix(60))' id='\(e.identifier)' at \(Int(f.minX)),\(Int(f.minY)),\(Int(f.width))x\(Int(f.height))"
                    if e.identifier.contains("trace") || e.identifier.contains("count-") { kind = "trace" }
                    else if e.elementType == .link || e.elementType == .webView { kind = "web" }
                    else { kind = "app" }
                }
                issues.append("[\(kind)] \(S6DBase.auditName(issue.auditType)) | \(issue.compactDescription) | \(el)")
                return true
            }
        } catch { issues.append("audit error: \(error)") }
        say("\(label) audit \(issues.count) issues (app \(issues.filter { $0.hasPrefix("[app]") }.count), trace \(issues.filter { $0.hasPrefix("[trace]") }.count), web \(issues.filter { $0.hasPrefix("[web]") }.count), system \(issues.filter { $0.hasPrefix("[system]") }.count))")
        sayLines("\(label) audit", issues.prefix(40).map { $0 })
    }

    // MARK: The Mac

    @discardableResult
    func host(_ cmd: String, timeout: TimeInterval = 60) -> String {
        if cmd == "net-off" { netCut = true }
        if cmd == "net-on" { netCut = false }
        if cmd.hasPrefix("a11y") || cmd.hasPrefix("ui ") { a11yTouched = true }
        if cmd == "a11y-reset" { a11yTouched = false }
        guard let dir = chan else { say("host skipped (no channel): \(cmd)"); return "no channel" }
        S6DBase.seq += 1
        let id = String(format: "%05d-%@", S6DBase.seq, UUID().uuidString.prefix(6).description)
        let base = URL(fileURLWithPath: dir)
        let tmp = base.appendingPathComponent("cmd/\(id).part")
        do {
            try cmd.write(to: tmp, atomically: false, encoding: .utf8)
            try FileManager.default.moveItem(at: tmp, to: base.appendingPathComponent("cmd/\(id).cmd"))
        } catch { say("host write failed \(cmd): \(error)"); return "write failed" }
        let out = base.appendingPathComponent("done/\(id).out")
        let end = Date().addingTimeInterval(timeout)
        while Date() < end {
            if let s = try? String(contentsOf: out, encoding: .utf8) { say("host \(s)"); return s }
            usleep(300_000)
        }
        say("host timeout \(cmd)")
        return "timeout"
    }

    func systemAlert(tap choice: String?, label: String, wait: TimeInterval = 10) -> String {
        let alert = springboard.alerts.firstMatch
        guard alert.waitForExistence(timeout: wait) else { say("\(label) alert: none"); return "" }
        var words = alert.label
        for t in alert.staticTexts.allElementsBoundByIndex { words += " / " + t.label }
        words += " / buttons: " + alert.buttons.allElementsBoundByIndex.map(\.label).joined(separator: " | ")
        shot(label + "-alert")
        say("\(label) alert: \(words)")
        if let choice {
            let b = alert.buttons[choice].firstMatch
            if b.exists { b.tap() } else {
                let m = alert.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", choice)).firstMatch
                if m.exists { m.tap() }
            }
        }
        sleep(2)
        return words
    }
}
