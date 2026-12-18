import XCTest
import UIKit

/// Step 7 tester firstrun: shared helpers. Screenshots go straight to the host folder named by TEST_RUNNER_S7_OUT
/// as <seq>__<test>__<label>.png (the workflow scales and pushes them), and every step prints a line "S7F t=<s> ...".
/// Every transition is also written to marks.tsv in that folder (wall clock, label, seconds to watch), so the
/// workflow can cut the screen video into frames for exactly those moments.
class S7FBase: XCTestCase {
    var app: XCUIApplication!
    static var counter = 0
    static var started = Date()

    var env: [String: String] { ProcessInfo.processInfo.environment }
    var outDir: URL? {
        guard let o = env["S7_OUT"], !o.isEmpty else { return nil }
        let u = URL(fileURLWithPath: o)
        try? FileManager.default.createDirectory(at: u, withIntermediateDirectories: true)
        return u
    }
    /// "allow" or "deny": the answer to the system's Photos question on this fresh install.
    var photosAnswer: String { env["S7_PHOTOS"] ?? "allow" }
    /// When "1", every watched transition is also shot from the test every half second (fallback if the video fails).
    var burstOn: Bool { env["S7_BURST"] == "1" }
    var testTag: String {
        let n = name.components(separatedBy: " ").last ?? name
        return n.replacingOccurrences(of: "]", with: "")
    }

    override func setUp() {
        continueAfterFailure = true
        S7FBase.started = Date()
        app = XCUIApplication()
        // Gate diagnostic (dd24f65): launch arguments from TEST_RUNNER_S7_ARGS, for example -uiTestingTrace.
        let extra = (env["S7_ARGS"] ?? "").split(separator: " ").map(String.init)
        if !extra.isEmpty { app.launchArguments = extra }
    }

    func say(_ text: String) {
        print("S7F t=\(String(format: "%.2f", Date().timeIntervalSince(S7FBase.started))) \(testTag) \(text)")
    }

    func clean(_ s: String) -> String {
        s.replacingOccurrences(of: " ", with: "-").replacingOccurrences(of: "/", with: "-").replacingOccurrences(of: "__", with: "_")
    }

    func shot(_ label: String) {
        let s = XCUIScreen.main.screenshot()
        S7FBase.counter += 1
        let file = String(format: "%04d", S7FBase.counter) + "__" + testTag + "__" + clean(label)
        say("shot \(file)")
        if let d = outDir { try? s.pngRepresentation.write(to: d.appendingPathComponent(file + ".png")) }
    }

    /// A transition starts now: the workflow cuts the video from 0.3 s before this to `seconds` after it.
    func mark(_ label: String, _ seconds: Double, cap: Int = 0) {
        let t = Date().timeIntervalSince1970
        say("mark \(label) \(seconds)")
        guard let d = outDir else { return }
        // The number of frames the workflow may keep for this window: a reader opening or a launch gets more.
        var c = cap
        if c == 0 {
            if label.contains("launch") || label.contains("result") { c = 14 }
            else if label.hasSuffix("-open") || label.contains("back") || label.contains("relaunch") || label.contains("foreground") { c = 8 }
            else if label.contains("read") || label.contains("scroll") { c = 2 }
            else { c = 4 }
        }
        let line = String(format: "%.3f", t) + "\t" + clean(label) + "\t" + String(format: "%.1f", seconds) + "\t" + String(c) + "\n"
        let f = d.appendingPathComponent("marks.tsv")
        if let h = try? FileHandle(forWritingTo: f) { h.seekToEndOfFile(); h.write(line.data(using: .utf8)!); h.closeFile() }
        else { try? line.data(using: .utf8)!.write(to: f) }
    }

    /// Waits `seconds`; with the burst fallback on, shoots every half second into the burst folder meanwhile.
    func watch(_ label: String, _ seconds: Double) {
        let t0 = Date()
        guard burstOn, let d = outDir else { usleep(UInt32(max(0, seconds) * 1_000_000)); return }
        let b = d.appendingPathComponent("burst")
        try? FileManager.default.createDirectory(at: b, withIntermediateDirectories: true)
        var k = 0
        while Date().timeIntervalSince(t0) < seconds {
            let at = Date().timeIntervalSince(t0)
            let s = XCUIScreen.main.screenshot()
            S7FBase.counter += 1
            let file = String(format: "%04d", S7FBase.counter) + "__" + clean(label) + "__b" + String(format: "%05.2fs", at)
            try? s.pngRepresentation.write(to: b.appendingPathComponent(file + ".png"))
            k += 1
            let next = Double(k) * 0.5 - Date().timeIntervalSince(t0)
            if next > 0 { usleep(UInt32(next * 1_000_000)) }
        }
    }

    /// Marks, does the action, watches.
    func step(_ label: String, _ seconds: Double, _ action: () -> Void) {
        mark(label, seconds)
        action()
        watch(label, max(0.2, seconds - 0.3))
    }

    // MARK: Finding and tapping

    func tab(_ name: String) -> XCUIElement {
        let inBar = app.tabBars.buttons[name]
        return inBar.exists ? inBar.firstMatch : app.buttons[name].firstMatch
    }

    func button(_ label: String) -> XCUIElement { app.buttons[label].firstMatch }

    func button(containing text: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", text)).firstMatch
    }

    /// The app's full size in points (the application element; a window can be a popover's during a share).
    func screenSize() -> CGSize {
        let f = app.frame
        if f.width > 100 && f.height > 100 { return f.size }
        return app.windows.firstMatch.frame.size
    }

    func tapAt(_ f: CGRect) {
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: f.midX, dy: f.midY)).tap()
    }

    func tapPoint(_ x: CGFloat, _ y: CGFloat) {
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: x, dy: y)).tap()
    }

    /// Taps an element when it exists: itself when hittable, else the middle of its frame. False when missing.
    @discardableResult
    func tapIt(_ e: XCUIElement, _ name: String, wait: Double = 5) -> Bool {
        guard e.waitForExistence(timeout: wait) else { say("missing \(name)"); return false }
        if e.isHittable { e.tap() } else { say("not hittable \(name) \(e.frame), tapping its middle"); tapAt(e.frame) }
        return true
    }

    /// One snapshot of the tree: elements of these types with label, identifier and frame (fast on long pages).
    func snaps(_ types: Set<XCUIElement.ElementType>) -> [(label: String, id: String, frame: CGRect)] {
        guard let root = try? app.snapshot() else { return [] }
        var out: [(label: String, id: String, frame: CGRect)] = []
        func walk(_ s: XCUIElementSnapshot) {
            if types.contains(s.elementType) { out.append((label: s.label, id: s.identifier, frame: s.frame)) }
            for c in s.children { walk(c) }
        }
        walk(root)
        return out
    }

    func onScreen(_ types: Set<XCUIElement.ElementType>) -> [(label: String, id: String, frame: CGRect)] {
        let s = screenSize()
        return snaps(types).filter { $0.frame.minY >= 0 && $0.frame.maxY <= s.height && $0.frame.minX >= 0 && $0.frame.maxX <= s.width && $0.frame.width > 1 }
    }

    /// The visible words of the screen, for the log (first 30).
    func texts(_ name: String) {
        let l = onScreen([.staticText, .button]).filter { !$0.label.isEmpty }.prefix(30)
            .map { "'\($0.label.prefix(60))' \(Int($0.frame.minX)),\(Int($0.frame.minY)) \(Int($0.frame.width))x\(Int($0.frame.height))" }
        say("texts \(name): " + l.joined(separator: " | ").replacingOccurrences(of: "\n", with: " "))
    }

    func swipeUpScreen(_ fast: Bool = false) {
        let a = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.75))
        let b = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3))
        a.press(forDuration: 0.02, thenDragTo: b, withVelocity: fast ? .fast : .default, thenHoldForDuration: 0)
    }

    func swipeDownScreen(_ fast: Bool = false) {
        let a = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3))
        let b = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.75))
        a.press(forDuration: 0.02, thenDragTo: b, withVelocity: fast ? .fast : .default, thenHoldForDuration: 0)
    }

    /// Back from the reader: the bars may be hidden after a scroll, so a small pull shows them first.
    /// The Close of a screen presented over the reader (an experiment opened from an essay): the one in the top bar.
    func topClose() -> XCUIElement? {
        let c = app.buttons.matching(NSPredicate(format: "label == 'Close' AND identifier != 'viewer-close'")).allElementsBoundByIndex
        return c.first(where: { $0.frame.minY < 120 && $0.frame.minX < 140 && $0.isHittable })
    }

    func readerBack(_ label: String, _ seconds: Double = 5) {
        let b = app.buttons["Back"].firstMatch
        if let c = topClose() { mark(label, seconds); c.tap(); watch(label, seconds - 0.3); return }
        if !(b.exists && b.isHittable) { swipeDownScreen(); sleep(1) }
        if let c = topClose() { mark(label, seconds); c.tap(); watch(label, seconds - 0.3); return }
        mark(label, seconds)
        if b.exists && b.isHittable { let tt = Date(); b.tap(); say("\(label): Back's tap returned after \(String(format: "%.2f", Date().timeIntervalSince(tt))) s") } else {
            say("Back not hittable, edge swipe")
            let s = app.coordinate(withNormalizedOffset: CGVector(dx: 0, dy: 0.5)).withOffset(CGVector(dx: 3, dy: 0))
            s.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)))
        }
        watch(label, seconds - 0.3)
    }

    var springboard: XCUIApplication { XCUIApplication(bundleIdentifier: "com.apple.springboard") }
    var safari: XCUIApplication { XCUIApplication(bundleIdentifier: "com.apple.mobilesafari") }

    /// A system alert (Photos' question), answered with the first button whose label begins with one of the words (so "Allow" never picks "Don't Allow").
    @discardableResult
    func answerAlert(_ words: [String], timeout: Double = 8) -> String {
        let t0 = Date()
        while Date().timeIntervalSince(t0) < timeout {
            for a in [springboard.alerts.firstMatch, app.alerts.firstMatch] where a.exists {
                say("alert '\(a.label)' after \(String(format: "%.1f", Date().timeIntervalSince(t0))) s")
                shot("system-alert")
                for w in words {
                    let b = a.buttons.matching(NSPredicate(format: "label BEGINSWITH[c] %@", w)).firstMatch
                    if b.exists { let l = b.label; b.tap(); say("alert answered '\(l)'"); return l }
                }
                if !a.exists { say("alert went away before an answer"); return "gone" }
                return "no matching button"
            }
            usleep(250_000)
        }
        say("no alert in \(timeout) s")
        return "no alert"
    }
}
