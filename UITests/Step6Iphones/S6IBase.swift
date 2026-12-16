import XCTest
import UIKit

/// Step 6 tester iphones: shared helpers (after step 4's S4IBase and step 6 firstrun's S6FBase). Screenshots go straight
/// to the host folder named by TEST_RUNNER_S6_OUT as <seq>__<test>__<label>.png (the workflow scales and pushes them to
/// step6/shots-iphones), notes and every step go into the log as lines "S6I t=<s> ...". Marks for the screen video go
/// to <out>/marks.txt (epoch|label|window|offsets|distinct), read by frames.swift on the Mac.
class S6IBase: XCTestCase {
    var app: XCUIApplication!
    static var counter = 0
    static var started = Date()

    var env: [String: String] { ProcessInfo.processInfo.environment }
    var pass: String { env["S6_PASS"].flatMap { $0.isEmpty ? nil : $0 } ?? "default" }
    var dev: String { env["S6_DEV"].flatMap { $0.isEmpty ? nil : $0 } ?? "dev" }
    var sizeArg: String? { env["S6_SIZE"].flatMap { $0.isEmpty ? nil : $0 } }
    /// As the owner sees it: no -uiTesting, animations on.
    var animated: Bool { env["S6_ANIM"] == "1" }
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
    /// What the interruption monitor answers to the Photos question.
    var photosAnswer = "Allow"

    override func setUp() {
        continueAfterFailure = true
        S6IBase.started = Date()
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication()
        if !animated {
            app.launchArguments += ["-uiTesting", "-latestLastVisit", ""]
            // The intro's X writes introDismissed; the tests close it as a user would.
            app.launchArguments += ["-introDismissed", "NO"]
        }
        if let s = sizeArg { app.launchArguments += ["-UIPreferredContentSizeCategoryName", s] }
        addUIInterruptionMonitor(withDescription: "alerts") { [weak self] alert in
            guard let self = self else { return false }
            self.shot("system-alert")
            self.note("system-alert", alert.debugDescription)
            let choices = self.photosAnswer == "Allow" ? ["Allow", "Allow Access to All Photos", "OK", "Allow Full Access"] : ["Don\u{2019}t Allow", "Don't Allow", "Cancel"]
            for b in choices where alert.buttons[b].exists {
                self.say("alert answered '\(b)'")
                alert.buttons[b].tap(); return true
            }
            return false
        }
    }

    override func tearDown() {
        XCUIDevice.shared.orientation = .portrait
        super.tearDown()
    }

    func seq() -> String { S6IBase.counter += 1; return String(format: "%04d", S6IBase.counter) }

    /// One line in the log: "S6I t=<seconds> <device> <test> <text>".
    func say(_ text: String) {
        print("S6I t=\(String(format: "%.2f", Date().timeIntervalSince(S6IBase.started))) \(dev) \(testTag) \(text)")
    }

    func clean(_ s: String) -> String {
        String(s.map { ($0.isLetter || $0.isNumber || $0 == "-" || $0 == "_" || $0 == ".") ? $0 : "-" })
    }

    func shot(_ label: String) {
        let s = XCUIScreen.main.screenshot()
        let file = seq() + "__" + testTag + "__" + clean(label)
        say("shot \(file)")
        if let d = outDir { try? s.pngRepresentation.write(to: d.appendingPathComponent(file + ".png")) }
    }

    /// A note into the log (one line, newlines as " / ").
    func note(_ name: String, _ text: String) {
        say("note \(name): " + String(text.prefix(3500)).replacingOccurrences(of: "\n", with: " / "))
    }

    func tree(_ name: String) {
        note(name + "-tree", String(app.debugDescription.prefix(3500)))
    }

    /// A mark for the screen video: the frame reader saves the frames at these offsets after now, and up to
    /// `distinct` frames that differ clearly from the last one saved, within `window` seconds.
    func mark(_ label: String, window: Double = 3, offsets: [Double] = [], distinct: Int = 0) {
        let t = Date().timeIntervalSince1970
        let line = String(format: "%.3f", t) + "|\(clean(label))|\(window)|" + offsets.map { String(format: "%.2f", $0) }.joined(separator: ",") + "|\(distinct)\n"
        say("mark \(label)")
        guard let d = outDir else { return }
        let u = d.appendingPathComponent("marks.txt")
        if let h = try? FileHandle(forWritingTo: u) {
            h.seekToEndOfFile(); h.write(line.data(using: .utf8)!); try? h.close()
        } else {
            try? line.data(using: .utf8)?.write(to: u)
        }
    }

    /// The accessibility audit, every issue recorded and none failing the test.
    func audit(_ name: String) {
        var lines: [String] = []
        let start = Date()
        do {
            try app.performAccessibilityAudit(for: .all) { issue in
                var l = "[\(issue.auditType)] \(issue.compactDescription)"
                if let e = issue.element {
                    l += " | element: type=\(e.elementType.rawValue) label='\(e.label.prefix(60))' id='\(e.identifier)' frame=\(e.frame)"
                }
                lines.append(l)
                return true
            }
        } catch {
            lines.append("audit threw: \(error)")
        }
        say("audit \(name): \(lines.count) issues in \(Int(Date().timeIntervalSince(start))) s")
        for l in lines { say("audit \(name) | " + String(l.prefix(400))) }
    }

    func launch(_ extra: [String] = []) {
        app.launchArguments += extra
        let t0 = Date()
        app.launch()
        let ok = tab("Home").waitForExistence(timeout: 40)
        note("launch", "Home tab \(ok) after \(String(format: "%.1f", Date().timeIntervalSince(t0))) s; args " + app.launchArguments.joined(separator: " ") + "; boldText=\(UIAccessibility.isBoldTextEnabled) reduceMotion=\(UIAccessibility.isReduceMotionEnabled) darker=\(UIAccessibility.isDarkerSystemColorsEnabled) reduceTransparency=\(UIAccessibility.isReduceTransparencyEnabled) buttonShapes=\(UIAccessibility.buttonShapesEnabled) invert=\(UIAccessibility.isInvertColorsEnabled)")
    }

    func tab(_ name: String) -> XCUIElement {
        let inBar = app.tabBars.buttons[name]
        return inBar.exists ? inBar.firstMatch : app.buttons[name].firstMatch
    }

    func button(containing text: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", text)).firstMatch
    }

    func rotate(_ o: UIDeviceOrientation) {
        XCUIDevice.shared.orientation = o
        sleep(2)
    }

    /// Both orientations of the current screen: a landscape shot, then back to portrait.
    func landscape(_ name: String, auditToo: Bool = false) {
        rotate(.landscapeLeft)
        shot(name + "-landscape")
        if auditToo { audit(name + "-landscape") }
        rotate(.portrait)
        shot(name + "-portrait-again")
    }

    @discardableResult
    func waitShown(_ timeout: TimeInterval = 45) -> Bool {
        if animated { sleep(8); return true }
        let shown = app.staticTexts.matching(NSPredicate(format: "identifier == 'reader-trace' AND label CONTAINS 'state: shown'")).firstMatch
        let ok = shown.waitForExistence(timeout: timeout)
        sleep(2)
        return ok
    }

    /// Scrolls a list until an element with this text is hittable, then taps it.
    func scrollAndTap(_ text: String, max: Int = 14) -> Bool {
        let b = button(containing: text)
        for _ in 0..<max {
            if b.exists && b.isHittable { b.tap(); return true }
            app.swipeUp(velocity: .slow)
        }
        if b.exists { b.tap(); return true }
        return false
    }

    func openFromLatest(_ title: String) -> Bool {
        tab("Latest").tap()
        sleep(1)
        for _ in 0..<3 { app.swipeDown(velocity: .fast) }
        return scrollAndTap(title)
    }

    var web: XCUIElement { app.webViews.firstMatch }

    func readerBack() {
        let b = app.buttons["Back"].firstMatch
        if !(b.exists && b.isHittable) { web.swipeDown(velocity: .slow); sleep(1) }
        if b.exists && b.isHittable { b.tap() } else { note("back-missing", "Back not hittable"); edgeSwipeBack() }
        sleep(2)
    }

    func edgeSwipeBack() {
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0, dy: 0.5)).withOffset(CGVector(dx: 3, dy: 0))
        let end = app.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5))
        start.press(forDuration: 0.05, thenDragTo: end)
        sleep(2)
    }

    func pullDown(fromY: CGFloat = 0.12) {
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: fromY))
        let end = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.95))
        start.press(forDuration: 0.05, thenDragTo: end)
        sleep(2)
    }

    func scrollToEnd(_ max: Int = 70, on element: XCUIElement? = nil) -> Int {
        let target = element ?? web
        var last = Data()
        for i in 0..<max {
            target.swipeUp(velocity: .fast)
            if i % 2 == 1 {
                usleep(1_200_000)
                let d = XCUIScreen.main.screenshot().pngRepresentation
                if d == last { return i }
                last = d
            }
        }
        return max
    }

    func buttonSnaps() -> [(label: String, frame: CGRect)] {
        guard let root = try? app.snapshot() else { return [] }
        var out: [(label: String, frame: CGRect)] = []
        func walk(_ s: XCUIElementSnapshot) {
            if s.elementType == .button { out.append((label: s.label, frame: s.frame)) }
            for c in s.children { walk(c) }
        }
        walk(root)
        return out
    }

    func snaps(_ types: Set<XCUIElement.ElementType>, under el: XCUIElement? = nil) -> [(label: String, frame: CGRect)] {
        var target: XCUIElement = app!
        if let el = el { target = el }
        guard let root = try? target.snapshot() else { return [] }
        var out: [(label: String, frame: CGRect)] = []
        func walk(_ s: XCUIElementSnapshot) {
            if types.contains(s.elementType) { out.append((label: s.label, frame: s.frame)) }
            for c in s.children { walk(c) }
        }
        walk(root)
        return out
    }

    func onScreen(_ types: Set<XCUIElement.ElementType>, under el: XCUIElement? = nil) -> [(label: String, frame: CGRect)] {
        let size = screenSize()
        return snaps(types, under: el).filter { $0.frame.minY >= 0 && $0.frame.maxY <= size.height && $0.frame.minX >= 0 && $0.frame.maxX <= size.width && $0.frame.width > 1 }
    }

    func describe(_ list: [(label: String, frame: CGRect)]) -> String {
        list.map { "'\($0.label.prefix(80))' \(Int($0.frame.minX)),\(Int($0.frame.minY)) \(Int($0.frame.width))x\(Int($0.frame.height))" }.joined(separator: "\n")
    }

    func screenSize() -> CGSize { app.windows.firstMatch.frame.size }

    func tapAt(_ f: CGRect) {
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: f.midX, dy: f.midY)).tap()
    }

    func contentsRows() -> [String] {
        let header = app.staticTexts["Contents"].firstMatch
        _ = header.waitForExistence(timeout: 5)
        let minY = header.exists ? header.frame.maxY : 0
        let skip: Set<String> = ["Close", "Home", "Latest", "Gallery", "Experiments", "Back", "Contents", "Share", "More"]
        var out: [String] = []
        for (l, f) in buttonSnaps() where f.minY >= minY - 1 && f.width > 150 && !skip.contains(l) && !l.isEmpty {
            if !out.contains(l) { out.append(l) }
        }
        return out
    }

    func tapContentsRow(_ label: String) -> Bool {
        let header = app.staticTexts["Contents"].firstMatch
        let minY = header.exists ? header.frame.maxY : 0
        let h = screenSize().height
        for _ in 0..<8 {
            if let row = buttonSnaps().first(where: { $0.label == label && $0.frame.width > 150 && $0.frame.minY >= minY - 1 && $0.frame.maxY < h - 30 }) {
                tapAt(row.frame); return true
            }
            let a = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.85))
            a.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.45)))
            sleep(1)
        }
        return false
    }

    func openContents() -> Bool {
        let c = app.buttons["Contents"].firstMatch
        if !(c.exists && c.isHittable) { web.swipeDown(velocity: .slow); sleep(1) }
        guard c.waitForExistence(timeout: 5) else { return false }
        c.tap()
        sleep(2)
        return true
    }

    func dismissShareSheet() {
        for n in ["Close", "Cancel"] {
            let b = app.buttons[n].firstMatch
            if b.exists && b.isHittable { b.tap(); sleep(1); return }
        }
        app.swipeDown(velocity: .fast)
        sleep(1)
    }

    var springboard: XCUIApplication { XCUIApplication(bundleIdentifier: "com.apple.springboard") }
    var safari: XCUIApplication { XCUIApplication(bundleIdentifier: "com.apple.mobilesafari") }

    func afterLeaving(_ name: String) {
        sleep(4)
        note(name + "-state", "app state \(app.state.rawValue) (4 = foreground), safari state \(safari.state.rawValue)")
        shot(name)
        if app.state != .runningForeground { app.activate(); sleep(2) }
        shot(name + "-returned")
    }
}
