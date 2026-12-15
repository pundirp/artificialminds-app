import XCTest

/// Step 4 tester "duo" (copied from blind/c's BlindCBase): shared helpers. Every screenshot is taken of every screen XCUIScreen knows (the Duo may have two),
/// every screen passed gets an accessibility audit and a dump of its element tree, and a command channel reaches
/// the Mac (.github/step4-duo/helper.sh) for what a test cannot do from inside the simulator.
class Step4DuoBase: XCTestCase {
    var app: XCUIApplication!
    let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    let safari = XCUIApplication(bundleIdentifier: "com.apple.mobilesafari")
    var step = 0
    static var seq = 0
    var audits: [String] = []
    var netCut = false

    var device: String { ProcessInfo.processInfo.environment["AM_DEVICE"].flatMap { $0.isEmpty ? nil : $0 } ?? "dev" }
    var hostDir: String? { ProcessInfo.processInfo.environment["STEP4DUO_DIR"].flatMap { $0.isEmpty ? nil : $0 } }
    var testID: String {
        let n = name.split(separator: " ").last.map(String.init) ?? name
        return n.replacingOccurrences(of: "]", with: "")
    }

    override func setUp() {
        continueAfterFailure = true
        app = XCUIApplication()
        // A test cut short by its time limit can leave the iPhone turned: start every test upright. Not on the Duo:
        // its cover never turns, and run 4 (the first with this line) found the app not running after its launch there.
        if device != "duo" && XCUIDevice.shared.orientation != .portrait { XCUIDevice.shared.orientation = .portrait }
    }

    override func tearDown() {
        if netCut { host("net-on"); netCut = false }
        if !audits.isEmpty { note("audit-summary", audits.joined(separator: "\n")) }
        super.tearDown()
    }

    // MARK: Launch and navigation

    func launch(_ args: [String] = ["-uiTesting"], waitHome: Bool = true) {
        app.launchArguments = args
        app.launch()
        if waitHome { _ = tab("Home").waitForExistence(timeout: 45) }
    }

    func tab(_ name: String) -> XCUIElement {
        let inBar = app.tabBars.buttons[name]
        return inBar.exists ? inBar.firstMatch : app.buttons[name].firstMatch
    }

    func btn(_ text: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }

    @discardableResult
    func tapIf(_ e: XCUIElement, wait: TimeInterval = 5) -> Bool {
        guard e.waitForExistence(timeout: wait) else { return false }
        if e.isHittable { e.tap() } else { e.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap() }
        return true
    }

    /// The reader's hidden trace says "state: shown" once the page is up. Returns the seconds it took, or -1.
    @discardableResult
    func waitShown(_ timeout: TimeInterval = 45) -> Double {
        let start = Date()
        let shown = app.staticTexts.matching(NSPredicate(format: "identifier == 'reader-trace' AND label CONTAINS 'state: shown'")).firstMatch
        if shown.waitForExistence(timeout: timeout) { return Date().timeIntervalSince(start) }
        // Without -uiTesting there is no trace: wait for the web view instead.
        if app.webViews.firstMatch.waitForExistence(timeout: 2) { return Date().timeIntervalSince(start) }
        return -1
    }

    func readerState() -> String {
        let t = app.staticTexts.matching(identifier: "reader-trace").firstMatch
        guard t.exists else { return "no trace" }
        let l = t.label
        if let r = l.range(of: "state: ", options: .backwards) { return String(l[r.upperBound...]).prefix(200).description }
        return "?"
    }

    func openFromLatest(_ title: String) -> Bool {
        tab("Latest").tap()
        let row = btn(title)
        if !row.waitForExistence(timeout: 6) {
            // Latest is a lazy list: rows further down exist only once scrolled to.
            for _ in 0..<12 where !row.exists { app.swipeUp(velocity: .slow) }
        }
        guard row.exists else { return false }
        for _ in 0..<12 where !row.isHittable { app.swipeUp(velocity: .slow) }
        row.tap()
        return true
    }

    func back() {
        let b = app.buttons["Back"].firstMatch
        if b.waitForExistence(timeout: 3) && b.isHittable { b.tap(); sleep(1); return }
        // Bars hidden on scroll: show them, then Back.
        app.swipeDown(velocity: .slow)
        if b.waitForExistence(timeout: 2) { b.tap() }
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

    /// Dismiss a menu or popover without touching a control: tap the top centre of the window.
    func tapAway() {
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.03)).tap()
        sleep(1)
    }

    // MARK: Evidence

    func shot(_ label: String) {
        step += 1
        let screens = XCUIScreen.screens
        for (i, s) in screens.enumerated() {
            let ss = s.screenshot()
            let png = ss.pngRepresentation
            let a = XCTAttachment(data: png, uniformTypeIdentifier: "public.png")
            a.name = String(format: "%@-%@-%03d-%@", device, testID, step, label) + (screens.count > 1 ? "-screen\(i)" : "")
            a.lifetime = .keepAlways
            add(a)
            save(a.name ?? "shot", ext: "png", data: png)
            // The screenshots cannot be fetched from the runner here, so each is also measured into a text note.
            if i == 0, let px = S4Pixels(ss.image) {
                let t0 = Date()
                var t = px.describe(nil, cols: 20)
                t += String(format: "\n(measured in %.2f s)", Date().timeIntervalSince(t0))
                save(String(format: "%@-%@-%03d-%@-look", device, testID, step, label), ext: "txt", data: Data(t.utf8))
            }
        }
    }

    /// Kept on the Mac at once as well, so a run cut short by its time limit loses nothing.
    func save(_ name: String, ext: String, data: Data) {
        guard let dir = hostDir, !data.isEmpty else { return }
        let u = URL(fileURLWithPath: dir).appendingPathComponent("files/\(name).\(ext)")
        try? FileManager.default.createDirectory(at: u.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? data.write(to: u)
    }

    func note(_ label: String, _ text: String) {
        let a = XCTAttachment(string: text)
        a.name = String(format: "%@-%@-%03d-%@", device, testID, step, label)
        a.lifetime = .keepAlways
        add(a)
        save(a.name ?? "note", ext: "txt", data: Data(text.utf8))
    }

    static let typeNames: [UInt: String] = [1: "other", 2: "app", 4: "window", 5: "sheet", 7: "alert", 9: "button",
        19: "keyboard", 21: "navbar", 22: "tabbar", 24: "toolbar", 25: "statusbar", 26: "table", 32: "collection",
        34: "pageind", 35: "progress", 36: "activity", 42: "link", 43: "image", 45: "searchfield", 46: "scroll",
        48: "text", 49: "textfield", 52: "textview", 53: "menu", 54: "menuitem", 58: "webview", 75: "cell"]

    /// The element tree, one line per element: type | identifier | label | value | frame.
    func tree(_ label: String, root: XCUIElement? = nil, maxLines: Int = 1500) {
        guard let snap = try? (root ?? app).snapshot() else { note(label + "-tree", "no snapshot"); return }
        var lines: [String] = []
        func walk(_ s: XCUIElementSnapshot, _ d: Int) {
            guard lines.count < maxLines else { return }
            let f = s.frame
            let t = Step4DuoBase.typeNames[s.elementType.rawValue] ?? "\(s.elementType.rawValue)"
            let v = (s.value as? String).map { String($0.prefix(60)) } ?? ""
            let lab = String(s.label.prefix(200)).replacingOccurrences(of: "\n", with: " / ")
            lines.append(String(repeating: " ", count: min(d, 30)) + "\(t)|\(s.identifier)|\(lab)|\(v)|\(Int(f.minX)),\(Int(f.minY)),\(Int(f.width))x\(Int(f.height))")
            for c in s.children { walk(c, d + 1) }
        }
        walk(snap, 0)
        note(label + "-tree", lines.joined(separator: "\n"))
    }

    static func auditName(_ t: XCUIAccessibilityAuditType) -> String {
        switch t {
        case .contrast: return "contrast"
        case .elementDetection: return "elementDetection"
        case .hitRegion: return "hitRegion"
        case .sufficientElementDescription: return "sufficientElementDescription"
        case .dynamicType: return "dynamicType"
        case .textClipped: return "textClipped"
        case .trait: return "trait"
        default: return "type\(t.rawValue)"
        }
    }

    func audit(_ label: String) {
        var issues: [String] = []
        do {
            try app.performAccessibilityAudit(for: .all) { issue in
                var el = "no element"
                if let e = issue.element {
                    let f = e.frame
                    el = "\(Step4DuoBase.typeNames[e.elementType.rawValue] ?? "\(e.elementType.rawValue)") '\(e.label.prefix(80))' id='\(e.identifier)' at \(Int(f.minX)),\(Int(f.minY)),\(Int(f.width))x\(Int(f.height))"
                }
                issues.append("\(Step4DuoBase.auditName(issue.auditType)) | \(issue.compactDescription) | \(el) | \(issue.detailedDescription)")
                return true
            }
        } catch {
            issues.append("audit error: \(error)")
        }
        audits.append("\(label): \(issues.count)")
        note(label + "-audit", "\(issues.count) issues\n" + issues.joined(separator: "\n"))
    }

    /// Screenshot, audit and tree in one.
    func screen(_ label: String, audit doAudit: Bool = true, tree doTree: Bool = true) {
        shot(label)
        if doAudit { audit(label) }
        if doTree { tree(label) }
    }

    // MARK: The Mac

    @discardableResult
    func host(_ cmd: String, timeout: TimeInterval = 90) -> String {
        if cmd == "net-off" { netCut = true }
        if cmd == "net-on" { netCut = false }
        guard let dir = hostDir else { note("host-skipped", cmd); return "no host dir" }
        Step4DuoBase.seq += 1
        let id = String(format: "%05d-%@", Step4DuoBase.seq, UUID().uuidString.prefix(6).description)
        let base = URL(fileURLWithPath: dir)
        let tmp = base.appendingPathComponent("cmd/\(id).part")
        do {
            try cmd.write(to: tmp, atomically: false, encoding: .utf8)
            try FileManager.default.moveItem(at: tmp, to: base.appendingPathComponent("cmd/\(id).cmd"))
        } catch {
            note("host-write-failed", "\(cmd)\n\(error)")
            return "write failed"
        }
        let out = base.appendingPathComponent("done/\(id).out")
        let end = Date().addingTimeInterval(timeout)
        while Date() < end {
            if let s = try? String(contentsOf: out, encoding: .utf8) {
                note("host-" + (cmd.split(separator: " ").first.map(String.init) ?? "cmd"), s)
                return s
            }
            usleep(300_000)
        }
        note("host-timeout", cmd)
        return "timeout"
    }

    /// A system alert (the Photos prompt): its words, then a tap on the named button.
    func systemAlert(tap choice: String?, label: String, wait: TimeInterval = 10) -> String {
        let alert = springboard.alerts.firstMatch
        guard alert.waitForExistence(timeout: wait) else { note(label + "-alert", "no alert"); return "" }
        var words = alert.label
        for t in alert.staticTexts.allElementsBoundByIndex { words += "\n" + t.label }
        words += "\nbuttons: " + alert.buttons.allElementsBoundByIndex.map(\.label).joined(separator: " | ")
        shot(label + "-alert")
        note(label + "-alert", words)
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

    /// The system share sheet: shot, tree, then Copy (the clipboard read on the Mac), then closed.
    func shareSheet(_ label: String) -> String {
        sleep(3)
        shot(label + "-share")
        tree(label + "-share", maxLines: 400)
        var copied = ""
        let copy = app.buttons.matching(NSPredicate(format: "label == 'Copy' OR identifier == 'Copy'")).firstMatch
        let copyCell = app.cells.matching(NSPredicate(format: "label == 'Copy'")).firstMatch
        host("pbclear")
        if copy.waitForExistence(timeout: 3) { copy.tap() } else if copyCell.exists { copyCell.tap() } else {
            // The Copy action may sit further down the list of actions.
            app.swipeUp(velocity: .slow)
            if copy.waitForExistence(timeout: 2) { copy.tap() } else if copyCell.exists { copyCell.tap() }
        }
        sleep(2)
        copied = host("pbpaste")
        note(label + "-copied", copied)
        // If the sheet is still up, close it.
        let close = app.buttons.matching(NSPredicate(format: "label == 'Close' OR identifier == 'Close'"))
        if app.otherElements["ActivityListView"].exists || app.navigationBars["UIActivityContentView"].exists {
            if close.count > 0 { close.element(boundBy: close.count - 1).tap() } else { app.swipeDown() }
        }
        sleep(1)
        return copied
    }
}

