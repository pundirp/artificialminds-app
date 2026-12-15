import XCTest
import UIKit

/// Step 4 tester iphones: shared helpers (copied from blind/a). Screenshots and notes are written straight to the host folder named by
/// TEST_RUNNER_S4_OUT (so a pass cut short keeps what it took) and also kept as attachments.
class S4IBase: XCTestCase {
    var app: XCUIApplication!
    static var counter = 0

    var env: [String: String] { ProcessInfo.processInfo.environment }
    var pass: String { env["S4_PASS"].flatMap { $0.isEmpty ? nil : $0 } ?? "default" }
    var sizeArg: String? { env["S4_SIZE"].flatMap { $0.isEmpty ? nil : $0 } }
    var animated: Bool { env["S4_ANIM"] == "1" }
    var outDir: URL? {
        guard let o = env["S4_OUT"], !o.isEmpty else { return nil }
        let u = URL(fileURLWithPath: o).appendingPathComponent(pass)
        try? FileManager.default.createDirectory(at: u, withIntermediateDirectories: true)
        return u
    }
    var testTag: String {
        // "-[BlindATests t03_ReaderLongest]" -> "t03_ReaderLongest"
        let n = name.components(separatedBy: " ").last ?? name
        return n.replacingOccurrences(of: "]", with: "")
    }

    override func setUp() {
        continueAfterFailure = true
        S4IBase.started = Date()
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication()
        if !animated { app.launchArguments += ["-uiTesting"] }
        app.launchArguments += ["-latestLastVisit", ""]
        // The intro's X writes introDismissed; an argument would mask the write, so only other tests force it.
        if !name.contains("FirstLaunch") { app.launchArguments += ["-introDismissed", "NO"] }
        if let s = sizeArg { app.launchArguments += ["-UIPreferredContentSizeCategoryName", s] }
        addUIInterruptionMonitor(withDescription: "alerts") { [weak self] alert in
            self?.shot("interruption-alert")
            self?.note("interruption-alert", alert.debugDescription)
            for b in ["Allow", "Allow Access to All Photos", "OK", "Allow Full Access"] where alert.buttons[b].exists {
                alert.buttons[b].tap(); return true
            }
            return false
        }
    }

    override func tearDown() {
        XCUIDevice.shared.orientation = .portrait
        super.tearDown()
    }

    func seq() -> String { S4IBase.counter += 1; return String(format: "%04d", S4IBase.counter) }

    static var started = Date()

    /// A line in the test's output ("S4I t=<s> <file>"), which the workflow copies into the job's log.
    func say(_ text: String) {
        print("S4I t=\(String(format: "%.1f", Date().timeIntervalSince(S4IBase.started))) \(text)")
    }

    func shot(_ name: String) {
        let s = XCUIScreen.main.screenshot()
        let file = "\(seq())-\(testTag)-\(name)".replacingOccurrences(of: " ", with: "_")
        say("shot \(file)")
        if let d = outDir { try? s.pngRepresentation.write(to: d.appendingPathComponent(file + ".png")) }
        let a = XCTAttachment(screenshot: s)
        a.name = "\(pass)-\(file)"
        a.lifetime = .keepAlways
        add(a)
    }

    func note(_ name: String, _ text: String) {
        let file = "\(seq())-\(testTag)-\(name)".replacingOccurrences(of: " ", with: "_")
        say("note \(file): " + String(text.prefix(160)).replacingOccurrences(of: "\n", with: " / "))
        if let d = outDir { try? text.data(using: .utf8)?.write(to: d.appendingPathComponent(file + ".txt")) }
        let a = XCTAttachment(string: String(text.prefix(400_000)))
        a.name = "\(pass)-\(file)"
        a.lifetime = .keepAlways
        add(a)
    }

    func tree(_ name: String) {
        note(name + "-tree", String(app.debugDescription.prefix(600_000)))
    }

    /// The accessibility audit, every issue recorded and none failing the test.
    func audit(_ name: String) {
        var lines: [String] = []
        let start = Date()
        do {
            try app.performAccessibilityAudit(for: .all) { issue in
                var l = "[\(issue.auditType)] \(issue.compactDescription)"
                if let e = issue.element {
                    l += " | element: type=\(e.elementType.rawValue) label='\(e.label)' id='\(e.identifier)' frame=\(e.frame)"
                }
                l += " | " + issue.detailedDescription
                lines.append(l)
                return true
            }
        } catch {
            lines.append("audit threw: \(error)")
        }
        lines.insert("audit \(name): \(lines.count) issues in \(Int(Date().timeIntervalSince(start))) s", at: 0)
        note(name + "-audit", lines.joined(separator: "\n"))
    }

    func launch(_ extra: [String] = []) {
        app.launchArguments += extra
        app.launch()
        _ = tab("Home").waitForExistence(timeout: 40)
        note("launch-args", app.launchArguments.joined(separator: " ") + "\nboldText=\(UIAccessibility.isBoldTextEnabled) reduceMotion=\(UIAccessibility.isReduceMotionEnabled) darker=\(UIAccessibility.isDarkerSystemColorsEnabled)")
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
        let shown = app.staticTexts.matching(NSPredicate(format: "identifier == 'reader-trace' AND label CONTAINS 'state: shown'")).firstMatch
        if animated { sleep(8); return true }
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
        // From the top of the list.
        for _ in 0..<3 { app.swipeDown(velocity: .fast) }
        return scrollAndTap(title)
    }

    var web: XCUIElement { app.webViews.firstMatch }

    /// Back from the reader: the bars may be hidden after a scroll, so show them first.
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

    /// Pull a sheet down from near its top edge.
    func pullDown(fromY: CGFloat = 0.12) {
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: fromY))
        let end = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.95))
        start.press(forDuration: 0.05, thenDragTo: end)
        sleep(2)
    }

    /// Fast swipes until the screen stops changing (the end) or the limit.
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

    /// Every button in one snapshot (fast, even with a long web page behind): label and frame.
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

    /// Elements of these types in one snapshot, under an element (the app by default).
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

    /// Those on screen now.
    func onScreen(_ types: Set<XCUIElement.ElementType>, under el: XCUIElement? = nil) -> [(label: String, frame: CGRect)] {
        let size = screenSize()
        return snaps(types, under: el).filter { $0.frame.minY >= 0 && $0.frame.maxY <= size.height && $0.frame.minX >= 0 && $0.frame.maxX <= size.width && $0.frame.width > 1 }
    }

    func describe(_ list: [(label: String, frame: CGRect)]) -> String {
        list.map { "'\($0.label)' \(Int($0.frame.minX)),\(Int($0.frame.minY)) \(Int($0.frame.width))x\(Int($0.frame.height))" }.joined(separator: "\n")
    }

    func screenSize() -> CGSize { app.windows.firstMatch.frame.size }

    func tapAt(_ f: CGRect) {
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: f.midX, dy: f.midY)).tap()
    }

    /// The Contents sheet's rows (labels), read from below its header.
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

    /// Taps a Contents row, scrolling the sheet if the row is below the screen.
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

    /// After a tap that may leave the app: shot what is in front, then come back.
    func afterLeaving(_ name: String) {
        sleep(4)
        let state = app.state
        let s = safari.state
        note(name + "-state", "app state \(state.rawValue) (4 = foreground), safari state \(s.rawValue)")
        if s == .runningForeground {
            _ = safari.webViews.firstMatch.waitForExistence(timeout: 30)
            sleep(4)
        }
        shot(name)
        if app.state != .runningForeground { app.activate(); sleep(2) }
        shot(name + "-returned")
    }
}
