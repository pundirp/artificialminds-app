import XCTest
import UIKit
import ObjectiveC

/// Step 6 tester visual (Part E, the eye): shared helpers. Screenshots go straight to the host folder named by
/// TEST_RUNNER_S6_OUT as <seq>__<test>__<label>.png (the workflow scales and pushes them), every step prints a line
/// "S6V t=<s> <test> ...", and `measure` prints the frames (in points) of what is on the screen as "S6V el ..." lines.
class S6VBase: XCTestCase {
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

    /// XCUITest's wait for the app to go idle is switched off (copied from step 4's harness): Home's cards move, and
    /// a wait for idle there costs seconds per gesture. Every step here waits explicitly.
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
        S6VBase.started = Date()
        S6VBase.noQuiescence()
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication()
        addUIInterruptionMonitor(withDescription: "alerts") { [weak self] alert in
            self?.shot("system-alert")
            self?.say("alert: " + alert.label)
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

    func say(_ text: String) {
        print("S6V t=\(String(format: "%.2f", Date().timeIntervalSince(S6VBase.started))) \(testTag) \(text)")
    }

    @discardableResult
    func shot(_ label: String) -> String {
        let s = XCUIScreen.main.screenshot()
        S6VBase.counter += 1
        let clean = label.replacingOccurrences(of: " ", with: "-").replacingOccurrences(of: "/", with: "-")
        let file = String(format: "%04d", S6VBase.counter) + "__" + testTag + "__" + clean
        say("shot \(file)")
        if let d = outDir { try? s.pngRepresentation.write(to: d.appendingPathComponent(file + ".png")) }
        return file
    }

    /// A screenshot and the frames of what the app draws on the screen (outside web views), in points.
    func look(_ label: String, measureToo: Bool = true) {
        let f = shot(label)
        if measureToo { measure(f) }
    }

    /// Prints one line per element on the screen: type, label (or identifier), frame in points. Elements inside a
    /// web view are left out (the essays are out of scope), except the web view's own frame.
    func measure(_ tag: String) {
        guard let root = try? app.snapshot() else { say("el \(tag) no snapshot"); return }
        let win = app.windows.firstMatch.frame
        print("S6V el \(tag) window \(Int(win.width))x\(Int(win.height))")
        let keep: Set<XCUIElement.ElementType> = [.button, .staticText, .image, .textField, .searchField, .switch, .cell,
                                                   .link, .navigationBar, .tabBar, .toolbar, .webView, .slider, .segmentedControl,
                                                   .collectionView, .scrollView, .table, .menuItem, .sheet, .alert, .other]
        var n = 0
        func walk(_ s: XCUIElementSnapshot, inWeb: Bool) {
            let t = s.elementType
            let f = s.frame
            let onScreen = f.width > 0.5 && f.height > 0.5 && f.maxX > win.minX && f.minX < win.maxX && f.maxY > win.minY && f.minY < win.maxY
            if !inWeb && keep.contains(t) && onScreen && n < 260 {
                var label = s.label.replacingOccurrences(of: "\n", with: " / ")
                if label.count > 90 { label = String(label.prefix(90)) + "..." }
                let id = s.identifier
                if id.contains("trace") || id == "count-trace" { return }
                if t == .other && label.isEmpty && id.isEmpty { /* skip plain containers */ } else {
                    n += 1
                    print("S6V el \(tag) \(typeName(t)) [\(label)] id=\(id) \(r(f.minX)),\(r(f.minY)) \(r(f.width))x\(r(f.height))\(s.isSelected ? " selected" : "")\(s.isEnabled ? "" : " disabled")")
                }
            }
            if t == .webView && inWeb == false {
                for c in s.children { walk(c, inWeb: true) }
                return
            }
            for c in s.children { walk(c, inWeb: inWeb) }
        }
        walk(root, inWeb: false)
    }

    func r(_ v: CGFloat) -> String { String(format: "%.1f", v) }

    func typeName(_ t: XCUIElement.ElementType) -> String {
        switch t {
        case .button: return "button"
        case .staticText: return "text"
        case .image: return "image"
        case .textField: return "field"
        case .searchField: return "search"
        case .switch: return "switch"
        case .cell: return "cell"
        case .link: return "link"
        case .navigationBar: return "navbar"
        case .tabBar: return "tabbar"
        case .toolbar: return "toolbar"
        case .webView: return "web"
        case .slider: return "slider"
        case .segmentedControl: return "segments"
        case .collectionView: return "collection"
        case .scrollView: return "scroll"
        case .table: return "table"
        case .menuItem: return "menuitem"
        case .sheet: return "sheet"
        case .alert: return "alert"
        default: return "other"
        }
    }

    func pt(_ x: CGFloat, _ y: CGFloat) -> XCUICoordinate {
        app.coordinate(withNormalizedOffset: CGVector(dx: x, dy: y))
    }

    /// A drag that stops where it ends (no momentum).
    func dragExact(from: CGFloat, to: CGFloat, x: CGFloat = 0.5) {
        pt(x, from).press(forDuration: 0.05, thenDragTo: pt(x, to), withVelocity: XCUIGestureVelocity(rawValue: 600), thenHoldForDuration: 0.3)
        usleep(500_000)
    }

    func screenPNG() -> Data { XCUIScreen.main.screenshot().pngRepresentation }

    func any(_ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

    func tab(_ name: String) -> XCUIElement {
        let inBar = app.tabBars.buttons[name]
        if inBar.exists { return inBar.firstMatch }
        let cell = app.cells[name]
        if cell.exists { return cell.firstMatch }
        return app.buttons[name].firstMatch
    }

    func button(containing text: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }

    func tapAt(_ f: CGRect) {
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: f.midX, dy: f.midY)).tap()
    }

    func screenSize() -> CGSize { app.windows.firstMatch.frame.size }

    /// Buttons outside web views, from one snapshot: label, identifier, frame (fast on long pages).
    func snapButtons() -> [(label: String, id: String, frame: CGRect)] {
        guard let root = try? app.snapshot() else { return [] }
        var out: [(label: String, id: String, frame: CGRect)] = []
        func walk(_ s: XCUIElementSnapshot) {
            if s.elementType == .webView { return }
            if s.elementType == .button { out.append((label: s.label, id: s.identifier, frame: s.frame)) }
            for c in s.children { walk(c) }
        }
        walk(root)
        return out
    }

    func onScreen(_ f: CGRect) -> Bool {
        let s = screenSize()
        return f.width > 1 && f.minY >= 0 && f.maxY <= s.height && f.minX >= 0 && f.maxX <= s.width
    }
}
