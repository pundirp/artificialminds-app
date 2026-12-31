import XCTest

// Scratch, never merge: real cold starts from the icon on the Home Screen, filmed from outside.
final class M55Film: XCTestCase {
    private let board = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    private let app = XCUIApplication()
    private let env = ProcessInfo.processInfo.environment
    private var pad: Bool { UIDevice.current.userInterfaceIdiom == .pad }
    private var tag: String { env["M55_TAG"] ?? "x" }
    private let essay = URL(string: "https://artificial-minds.org/did-ai-write-this/a-likely-story.html")!

    private func mark(_ what: String) { print(String(format: "M55 %@ %@ %.3f", tag, what, Date().timeIntervalSince1970)) }
    private func home() {
        XCUIDevice.shared.press(.home); sleep(2)
        if app.state == .runningForeground { board.activate(); sleep(2) }
    }
    private func swipe() {
        board.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.7))
            .press(forDuration: 0.05, thenDragTo: board.coordinate(withNormalizedOffset: CGVector(dx: 0.1, dy: 0.7)))
        sleep(2)
    }
    private func icon() -> XCUIElement? {
        for _ in 0..<5 {
            for i in board.icons.matching(identifier: "Artificial Minds").allElementsBoundByIndex where i.isHittable && i.frame.minX >= 0 && i.frame.maxX <= board.frame.maxX { return i }
            swipe()
        }
        return nil
    }
    private func tapTheIcon(_ what: String, seconds: UInt32) {
        guard let i = icon() else { mark("no-icon-\(what)"); return XCTFail("no icon") }
        sleep(1)
        let f = i.frame
        mark("\(what)-tap at \(Int(f.midX)),\(Int(f.midY)) of \(Int(board.frame.width))x\(Int(board.frame.height))")
        i.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.42)).tap()
        mark("\(what)-tapped")
        sleep(seconds)
    }
    private func quit() { home(); app.terminate(); sleep(1) }

    func testFilm() {
        continueAfterFailure = true
        for (n, what) in (env["M55_DO"] ?? "cold").split(separator: ",").map(String.init).enumerated() {
            switch what {
            case "cold": quit(); tapTheIcon("cold\(n)", seconds: 7)
            case "article":
                app.open(essay); sleep(6)
                quit(); tapTheIcon("article", seconds: 6)
                quit(); app.launch(); sleep(5)
                leave()
            case "link":
                quit(); mark("link-open"); app.open(essay); mark("link-opened"); sleep(6)
                leave()
            case "addwidget": addWidget()
            case "widget":
                quit(); home(); home()
                var w: XCUIElement?
                for _ in 0..<4 {
                    w = board.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", "Today's picture")).allElementsBoundByIndex.first { $0.isHittable && $0.frame.minX >= 0 }
                    if w != nil { break }
                    swipe()
                }
                guard let w else { mark("no-widget"); continue }
                sleep(1); mark("widget-tap"); w.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap(); mark("widget-tapped"); sleep(6)
                leave()
            case "still":
                reduceMotion(true); mark("reduce-motion \(UIAccessibility.isReduceMotionEnabled)")
                quit(); tapTheIcon("still", seconds: 5)
                reduceMotion(false)
            default: break
            }
        }
        mark("end")
    }
    /// The article is closed, so that the next start comes to Home.
    private func leave() {
        for name in ["Close", "Back", "Done"] {
            let b = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", name)).firstMatch
            if b.exists, b.isHittable { b.tap(); sleep(2); break }
        }
        mark("left: tabs \(app.buttons["Latest"].exists)")
    }
    private func reduceMotion(_ on: Bool) {
        let s = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
        s.terminate(); s.launch(); sleep(2)
        func go(_ label: String) -> Bool {
            for _ in 0..<6 {
                let e = s.descendants(matching: .any).matching(NSPredicate(format: "label == %@", label)).allElementsBoundByIndex.last { $0.isHittable }
                if let e { e.tap(); sleep(2); return true }
                s.swipeUp(); sleep(1)
            }
            return false
        }
        guard go("Accessibility"), go("Motion") else { return mark("no-motion-page") }
        let sw = s.switches.matching(NSPredicate(format: "label == %@", "Reduce Motion")).firstMatch
        guard sw.waitForExistence(timeout: 5) else { return mark("no-switch") }
        if (sw.value as? String == "1") != on {
            sw.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap(); sleep(2)
        }
        mark("switch \(sw.value as? String ?? "?")")
        s.terminate()
    }
    private func press(_ label: String) -> Bool {
        let e = board.descendants(matching: .any).matching(NSPredicate(format: "label ENDSWITH[c] %@", label))
        guard e.firstMatch.waitForExistence(timeout: 8) else { return false }
        let all = e.allElementsBoundByIndex
        (all.first { $0.isHittable && $0.elementType == .button } ?? all.first { $0.isHittable } ?? e.firstMatch).tap(); sleep(2)
        return true
    }
    private func addWidget() {
        app.launch(); sleep(3); home()
        for _ in 0..<4 {
            board.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: pad ? 0.72 : 0.66)).press(forDuration: 1.8); sleep(2)
            if board.buttons["Edit"].firstMatch.waitForExistence(timeout: 3) { break }
            home(); for _ in 0..<2 { swipe() }
        }
        guard press("Edit"), press("Add Widget") else { return mark("no-edit") }
        let field = board.searchFields.firstMatch
        guard field.waitForExistence(timeout: 15) else { return mark("no-search") }
        field.tap(); sleep(1); field.typeText("Artificial"); sleep(3)
        let ours = board.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", "Artificial Minds"))
        guard ours.firstMatch.waitForExistence(timeout: 10) else { return mark("not-in-list") }
        let rows = ours.allElementsBoundByIndex.filter { $0.isHittable }
        (rows.first { $0.elementType == .cell || $0.elementType == .button } ?? rows.first ?? ours.firstMatch).tap(); sleep(5)
        mark("added \(press("Add Widget"))")
        sleep(1); home(); sleep(4)
    }
}
