import XCTest

/// The widget's view at its three sizes (drawn by the app from the widget's own code, `-uiTestingWidgets`) and the
/// app's items in Spotlight, searched from the home screen. Neither asserts on what the system draws: they record it.
final class WidgetAndSpotlightTests: XCTestCase {
    private var device: String {
        if let d = ProcessInfo.processInfo.environment["AM_DEVICE"], !d.isEmpty { return d }
        return UIDevice.current.userInterfaceIdiom == .pad ? "ipad" : "iphone"
    }

    private func shot(_ name: String) {
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = "\(device)-\(name)"
        a.lifetime = .keepAlways
        add(a)
    }

    func testWidgetSizes() {
        let app = XCUIApplication()
        app.launchArguments += ["-uiTesting", "-uiTestingWidgets"]
        app.launch()
        _ = app.staticTexts["Today's picture"].waitForExistence(timeout: 30)
        sleep(8)
        shot("15-widget")
    }

    private func note(_ name: String, _ text: String) {
        let t = XCTAttachment(string: text)
        t.name = "\(device)-\(name)"; t.lifetime = .keepAlways
        add(t)
    }

    /// The journey: the app indexes, the home screen's search finds the essay by its title, a tap opens it in the reader.
    /// It records each step and asserts nothing the system draws (sitting 7).
    func testSpotlight() {
        let app = XCUIApplication()
        app.launchArguments += ["-uiTesting"]
        app.launch()
        // The app's own view of its index: "spotlight: indexed N items" and the count its own query finds.
        let trace = app.staticTexts.matching(NSPredicate(format: "identifier == 'app-trace' AND label CONTAINS 'spotlight query'")).firstMatch
        _ = trace.waitForExistence(timeout: 30)
        let appTrace = app.staticTexts["app-trace"].firstMatch
        note("16-spotlight-app-index", appTrace.exists ? appTrace.label : "no app trace")
        XCUIDevice.shared.press(.home)
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let spotlight = XCUIApplication(bundleIdentifier: "com.apple.Spotlight")
        // iOS 27.2: the home screen's search is the element "spotlight-pill"; older systems open it with a swipe down.
        let pill = springboard.descendants(matching: .any)["spotlight-pill"].firstMatch
        if pill.waitForExistence(timeout: 3) { pill.tap() } else { springboard.swipeDown(velocity: .slow) }
        // The keyboard's first-use tip ("Speed up your typing ...") covers the results; dismiss it (seen in run 48631921512).
        let tip = spotlight.buttons["Continue"].firstMatch
        if tip.waitForExistence(timeout: 3) { tip.tap() }
        let query = "Who Killed Aldous Finch"
        let field = [spotlight.searchFields.firstMatch, spotlight.textFields.firstMatch,
                     springboard.searchFields.firstMatch, springboard.textFields.firstMatch]
            .first { $0.waitForExistence(timeout: 3) }
        if let field { field.typeText(query) } else { spotlight.typeText(query) }
        if tip.waitForExistence(timeout: 2) { tip.tap() }
        sleep(5)
        shot("16-spotlight")
        // The app's item: its title, in Spotlight's process or the home screen's.
        let titled = NSPredicate(format: "label CONTAINS %@", "Who Killed Aldous Finch?")
        var hit = spotlight.descendants(matching: .any).matching(titled).firstMatch
        if !hit.exists { hit = springboard.descendants(matching: .any).matching(titled).firstMatch }
        if !hit.exists {
            // The app's results may sit below the web's: put the keyboard away and look again.
            spotlight.swipeDown(velocity: .slow)
            sleep(2)
            shot("16-spotlight-scrolled")
            hit = spotlight.descendants(matching: .any).matching(titled).firstMatch
        }
        note("16-spotlight-count", "app item shown: \(hit.exists)")
        note("16-spotlight-tree", spotlight.debugDescription)
        guard hit.exists, hit.isHittable else { return }
        hit.tap()
        // The app opens the essay: the reader's trace appears and names the page.
        let reader = app.staticTexts.matching(NSPredicate(format: "identifier == 'reader-trace'")).firstMatch
        let opened = reader.waitForExistence(timeout: 30)
        sleep(4)
        shot("16-spotlight-opened")
        note("16-spotlight-opened", opened ? reader.label : "the reader did not open; app state \(app.state.rawValue)")
    }
}
