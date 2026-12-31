import XCTest

// Scratch, never merge: the app's icon wherever the system shows it, in pictures.
final class M54IconProbe: XCTestCase {
    private let board = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    private let env = ProcessInfo.processInfo.environment
    private var tag: String { env["M54_TAG"] ?? "x" }
    private var pad: Bool { UIDevice.current.userInterfaceIdiom == .pad }
    override func setUp() { continueAfterFailure = true }

    private func write(_ name: String, _ data: Data) {
        guard let dir = env["M54_OUT"] else { return }
        try? data.write(to: URL(fileURLWithPath: dir + "/\(tag)-\(name)"))
    }
    private func shot(_ name: String) { write(name + ".png", XCUIScreen.main.screenshot().pngRepresentation) }
    private func tree(_ name: String, _ app: XCUIApplication? = nil) { write(name + ".txt", Data((app ?? board).debugDescription.utf8)) }

    @discardableResult
    private func press(_ label: String, wait: Double = 8) -> Bool {
        let e = board.descendants(matching: .any).matching(NSPredicate(format: "label ENDSWITH[c] %@", label))
        guard e.firstMatch.waitForExistence(timeout: wait) else {
            tree("missing-" + label.replacingOccurrences(of: " ", with: "-")); shot("missing-" + label.replacingOccurrences(of: " ", with: "-")); print("M54 no \(label)")
            return false
        }
        let all = e.allElementsBoundByIndex
        (all.first { $0.isHittable && $0.elementType == .button } ?? all.first { $0.isHittable } ?? e.firstMatch).tap()
        sleep(2)
        return true
    }
    private func home() {
        XCUIDevice.shared.press(.home); sleep(2)
        if XCUIApplication().state == .runningForeground { board.activate(); sleep(2) }
    }
    private func swipe() {
        board.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.7))
            .press(forDuration: 0.05, thenDragTo: board.coordinate(withNormalizedOffset: CGVector(dx: 0.1, dy: 0.7)))
        sleep(2)
    }
    /// The page of the Home Screen that has the app's icon.
    private func toTheIcon() -> Bool {
        home(); home()
        for _ in 0..<4 {
            let i = board.icons["Artificial Minds"].firstMatch
            if i.exists, i.isHittable, i.frame.minX >= 0, i.frame.maxX <= board.frame.width { return true }
            swipe()
        }
        print("M54 the icon is on no page"); return false
    }
    private func page(_ name: String) {
        _ = toTheIcon(); sleep(1); shot("home-\(name)")
        let i = board.icons["Artificial Minds"].firstMatch
        if i.exists { print("M54 \(tag) \(name) icon at \(i.frame)") }
    }
    private func style(_ name: String) {
        guard toTheIcon() else { return }
        for _ in 0..<3 {
            board.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: pad ? 0.72 : 0.66)).press(forDuration: 1.8); sleep(2)
            if board.buttons["Edit"].firstMatch.waitForExistence(timeout: 3) { break }
            home(); swipe()
        }
        guard press("Edit"), press("Customize") else { home(); return }
        if name == "Clear" { shot("customize"); tree("customize") }
        press(name); shot("customize-\(name)")
        home(); home(); sleep(6)
        page(name.lowercased())
    }

    func testHome() {
        XCUIApplication().launch(); sleep(4)
        page("default")
        for name in (env["M54_STYLES"] ?? "Dark Clear Tinted").split(separator: " ") { style(String(name)) }
        style("Default")
    }

    func testElsewhere() {
        let app = XCUIApplication(); app.launch(); sleep(6)
        // The app switcher: two presses of a home button, else a finger from the foot of the screen that rests.
        board.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.999)).press(forDuration: 0.05, thenDragTo: board.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.55)), withVelocity: .slow, thenHoldForDuration: 1.5)
        sleep(2); shot("switcher")
        home()
        // Spotlight
        board.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.4)).press(forDuration: 0.05, thenDragTo: board.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.75))); sleep(3)
        let field = XCUIApplication(bundleIdentifier: "com.apple.Spotlight").textFields.firstMatch
        if field.waitForExistence(timeout: 6) { field.typeText("Artificial Minds"); sleep(5) } else { print("M54 no field in Spotlight") }
        shot("spotlight"); home(); home()
        // The list where people add widgets
        if toTheIcon() {
            board.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: pad ? 0.72 : 0.66)).press(forDuration: 1.8); sleep(2)
            if press("Edit"), press("Add Widget") {
                let f = board.searchFields.firstMatch
                if f.waitForExistence(timeout: 10) { f.tap(); sleep(1); f.typeText("Artificial"); sleep(4) }
                shot("widget-list")
            }
            home(); home()
        }
        // Settings, its list of apps, and the app's own page there
        let s = XCUIApplication(bundleIdentifier: "com.apple.Preferences"); s.launch(); sleep(3)
        let apps = s.descendants(matching: .any).matching(NSPredicate(format: "label == 'Apps'")).firstMatch
        for _ in 0..<8 where !(apps.exists && apps.isHittable) { (s.collectionViews.firstMatch.exists ? s.collectionViews.firstMatch : s.windows.firstMatch).swipeUp(); sleep(1) }
        if apps.exists, apps.isHittable { apps.tap(); sleep(3) } else { print("M54 no Apps in Settings"); tree("settings", s) }
        shot("settings-apps")
        let ours = s.descendants(matching: .any).matching(NSPredicate(format: "label == 'Artificial Minds'")).firstMatch
        if ours.waitForExistence(timeout: 5), ours.isHittable { ours.tap(); sleep(3); shot("settings-app") } else { print("M54 the app is not in the list") }
        home()
    }
}
