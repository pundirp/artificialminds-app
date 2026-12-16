import XCTest
import UIKit
import ObjectiveC

/// Step 6 tester stability: shared helpers (after step6/test-firstrun's S6FBase and step 4's S4IBase).
/// Screenshots go straight to the host folder named by TEST_RUNNER_S6_OUT as <seq>__<test>__<label>.png, every step
/// prints a greppable line "S6S t=<s> <test> ...", and TEST_RUNNER_S6_CMD names the host command channel (host.sh).
class S6SBase: XCTestCase {
    var app: XCUIApplication!
    static var counter = 0
    static var started = Date()
    static var fastInstalled = false

    var env: [String: String] { ProcessInfo.processInfo.environment }
    var outDir: URL? {
        guard let o = env["S6_OUT"], !o.isEmpty else { return nil }
        let u = URL(fileURLWithPath: o)
        try? FileManager.default.createDirectory(at: u, withIntermediateDirectories: true)
        return u
    }
    var testTag: String {
        let n = name.components(separatedBy: " ").last ?? name
        return n.replacingOccurrences(of: "]", with: "")
    }
    var isPad: Bool { UIDevice.current.userInterfaceIdiom == .pad }

    /// XCUITest's wait for the app to go idle, off (step 4's harness): every step here waits explicitly, and a
    /// monkey or a fast loop needs taps without the 10 to 20 s waits on a long web page.
    static func noQuiescence() {
        guard !fastInstalled else { return }
        fastInstalled = true
        guard let cls = NSClassFromString("XCUIApplicationProcess") else { return }
        let one: @convention(block) (AnyObject, Bool) -> Void = { _, _ in }
        let two: @convention(block) (AnyObject, Bool, Bool) -> Void = { _, _, _ in }
        if let m = class_getInstanceMethod(cls, NSSelectorFromString("waitForQuiescenceIncludingAnimationsIdle:")) {
            method_setImplementation(m, imp_implementationWithBlock(unsafeBitCast(one, to: AnyObject.self)))
        }
        if let m = class_getInstanceMethod(cls, NSSelectorFromString("waitForQuiescenceIncludingAnimationsIdle:isPreEvent:")) {
            method_setImplementation(m, imp_implementationWithBlock(unsafeBitCast(two, to: AnyObject.self)))
        }
    }

    override func setUp() {
        continueAfterFailure = true
        S6SBase.started = Date()
        S6SBase.noQuiescence()
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication()
        // System questions (Photos, notifications) are answered No and noted.
        addUIInterruptionMonitor(withDescription: "alerts") { [weak self] alert in
            self?.say("system-alert '\(alert.label)'")
            for b in ["Don\u{2019}t Allow", "Don't Allow", "Not Now", "Cancel", "OK", "Close"] where alert.buttons[b].exists {
                alert.buttons[b].tap(); return true
            }
            return false
        }
    }

    override func tearDown() {
        XCUIDevice.shared.orientation = .portrait
        super.tearDown()
    }

    func say(_ text: String) {
        print("S6S t=\(String(format: "%.2f", Date().timeIntervalSince(S6SBase.started))) \(testTag) \(text)")
    }

    func shot(_ label: String) {
        let s = XCUIScreen.main.screenshot()
        S6SBase.counter += 1
        let clean = label.replacingOccurrences(of: " ", with: "-").replacingOccurrences(of: "/", with: "-")
        let file = String(format: "%04d", S6SBase.counter) + "__" + testTag + "__" + clean
        say("shot \(file)")
        if let d = outDir { try? s.pngRepresentation.write(to: d.appendingPathComponent(file + ".png")) }
    }

    /// A command for the Mac (host.sh): mem, crashes, ui <args>, terminate, net-off, net-on, faults <since>.
    @discardableResult
    func host(_ cmd: String, wait: Double = 60) -> String {
        guard let d = env["S6_CMD"], !d.isEmpty else { say("host-no-channel \(cmd)"); return "no channel" }
        let id = String(Int(Date().timeIntervalSince1970 * 1000)) + String(Int.random(in: 100...999))
        let root = URL(fileURLWithPath: d)
        try? cmd.write(to: root.appendingPathComponent("cmd/\(id).cmd"), atomically: true, encoding: .utf8)
        let out = root.appendingPathComponent("done/\(id).out")
        let end = Date().addingTimeInterval(wait)
        while Date() < end {
            if let s = try? String(contentsOf: out, encoding: .utf8), s.hasSuffix("END\n") {
                let body = String(s.dropLast(4))
                for l in body.split(separator: "\n") { say("host[\(cmd.split(separator: " ").first ?? "")] \(l)") }
                return body
            }
            usleep(300_000)
        }
        say("host \(cmd): timeout")
        return "timeout"
    }

    /// The app's memory now: footprint and resident size from the Mac (host.sh mem), one log line.
    func memory(_ label: String) { host("mem \(label)") }

    func tab(_ name: String) -> XCUIElement {
        let inBar = app.tabBars.buttons[name]
        return inBar.exists ? inBar.firstMatch : app.buttons[name].firstMatch
    }

    func button(containing text: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", text)).firstMatch
    }

    func pt(_ x: CGFloat, _ y: CGFloat) -> XCUICoordinate {
        app.coordinate(withNormalizedOffset: CGVector(dx: x, dy: y))
    }

    func flickUp(_ v: CGFloat = 5000) {
        pt(0.5, 0.78).press(forDuration: 0.02, thenDragTo: pt(0.5, 0.3), withVelocity: XCUIGestureVelocity(rawValue: v), thenHoldForDuration: 0)
    }

    func flickDown(_ v: CGFloat = 5000) {
        pt(0.5, 0.3).press(forDuration: 0.02, thenDragTo: pt(0.5, 0.78), withVelocity: XCUIGestureVelocity(rawValue: v), thenHoldForDuration: 0)
    }

    func dragExact(from: CGFloat, to: CGFloat, x: CGFloat = 0.5) {
        pt(x, from).press(forDuration: 0.05, thenDragTo: pt(x, to), withVelocity: XCUIGestureVelocity(rawValue: 500), thenHoldForDuration: 0.3)
        usleep(400_000)
    }

    /// The app is still alive and in front; when it is not, a CRASH or LEFT line, a picture, and it is brought back.
    @discardableResult
    func alive(_ whereLabel: String) -> Bool {
        let s = app.state
        if s == .runningForeground { return true }
        if s == .notRunning {
            say("CRASH app not running at '\(whereLabel)'")
            shot("crash-\(whereLabel)")
            host("crashes")
        } else {
            say("LEFT app state \(s.rawValue) at '\(whereLabel)' (safari \(XCUIApplication(bundleIdentifier: "com.apple.mobilesafari").state.rawValue))")
            shot("left-\(whereLabel)")
        }
        return false
    }

    var readerTrace: String {
        let t = app.staticTexts["reader-trace"].firstMatch
        return t.exists ? t.label : ""
    }

    /// Seconds until the reader's trace says the page is shown (under -uiTesting), -1 after the timeout.
    func secondsToShown(_ timeout: Double = 40) -> Double {
        let t0 = Date()
        while Date().timeIntervalSince(t0) < timeout {
            let t = app.staticTexts["reader-trace"].firstMatch
            if t.exists && (t.label.contains("cover lifted") || t.label.contains("state: shown")) { return Date().timeIntervalSince(t0) }
            if app.state != .runningForeground { return -2 }
            usleep(400_000)
        }
        return -1
    }

    /// Back from the reader by its button (the bars may be hidden after a scroll).
    func readerBack() {
        let b = app.buttons["Back"].firstMatch
        if !(b.exists && b.isHittable) { pt(0.5, 0.4).press(forDuration: 0.02, thenDragTo: pt(0.5, 0.6), withVelocity: XCUIGestureVelocity(rawValue: 600), thenHoldForDuration: 0); sleep(1) }
        if b.exists && b.isHittable { b.tap() } else { say("note back-missing") }
        sleep(2)
    }

    func closeExperiment() {
        let c = app.buttons["Close"].firstMatch
        if c.exists && c.isHittable { c.tap(); sleep(2) }
    }

    /// Opens a piece from Latest by its title (rows are buttons whose label holds the title).
    @discardableResult
    func openFromLatest(_ title: String) -> Bool {
        tab("Latest").tap(); usleep(800_000)
        for _ in 0..<3 { flickDown() }
        usleep(600_000)
        let b = button(containing: title)
        for _ in 0..<14 {
            if b.exists && b.isHittable { b.tap(); return true }
            dragExact(from: 0.8, to: 0.4)
        }
        if b.exists { b.tap(); return true }
        say("note latest-row-missing '\(title)'")
        return false
    }

    @discardableResult
    func openExperiment(_ title: String) -> Bool {
        tab("Experiments").tap(); usleep(800_000)
        for _ in 0..<3 { flickDown() }
        usleep(600_000)
        let b = button(containing: title)
        for _ in 0..<10 where !(b.exists && b.isHittable) { dragExact(from: 0.8, to: 0.45) }
        guard b.exists else { say("note experiment-row-missing '\(title)'"); return false }
        b.tap()
        return true
    }

    @discardableResult
    func openToday() -> Bool {
        tab("Gallery").tap(); sleep(1)
        for _ in 0..<4 { flickDown() }
        usleep(600_000)
        let t = app.buttons["gallery-today"].firstMatch
        guard t.waitForExistence(timeout: 6) else { say("note gallery-today-missing"); return false }
        t.tap()
        return app.buttons["viewer-close"].firstMatch.waitForExistence(timeout: 8)
    }

    func closeViewer() {
        let vc = app.buttons["viewer-close"].firstMatch
        if vc.exists { vc.tap(); usleep(900_000) }
    }

    func launchApp(_ args: [String]) -> Double {
        app.launchArguments = args
        let t0 = Date()
        app.launch()
        return Date().timeIntervalSince(t0)
    }

    /// Seconds from now until Home's first band is on the screen and hittable (-1 after the timeout).
    func secondsToHome(_ timeout: Double = 60) -> Double {
        let t0 = Date()
        // Bands (phones, band-1), the split list (band-1) and the iPad's ten columns (a closed column reads "2. <title>").
        let b = app.descendants(matching: .any).matching(NSPredicate(format: "identifier == 'band-1' OR label BEGINSWITH '2. '")).firstMatch
        while Date().timeIntervalSince(t0) < timeout {
            if b.exists && b.isHittable { return Date().timeIntervalSince(t0) }
            if app.state == .notRunning { return -2 }
            usleep(150_000)
        }
        return -1
    }

    let essays = ["Can Artificial Minds Feel", "Artificial Minds and the Law", "Who Learns Faster", "A Likely Story",
                  "A Talking Machine of Your Own", "Who Killed Aldous Finch", "How Attention Works", "The AI-Future Canon",
                  "Your Order Is on the Truck", "Folding a Protein", "Same Camera, New Lens"]
    let experiments = ["The Mirror Search", "Human or Machine", "The Grammar Trap", "The Stitched Movie", "Where the Light Begins"]
}
