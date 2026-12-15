import XCTest

/// The widget's view at its three sizes (drawn by the app from the widget's own code, `-uiTestingWidgets`) and the
/// app's items in Spotlight, searched from the home screen. Neither asserts on what the system draws: they record it.
/// On the Mac the widget's view runs as elsewhere (the app draws it); Spotlight is skipped, as the Mac has no home screen.
final class WidgetAndSpotlightTests: XCTestCase {
    private var device: String { TestDevice.name }

    /// The screen, or on the Mac the app's window (TestDevice.screenshot).
    private func shot(_ name: String, _ app: XCUIApplication) {
        let a = XCTAttachment(screenshot: TestDevice.screenshot(app))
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
        shot("15-widget", app)
        // C retest R2-C-12: with nothing kept and no App Group, the widget draws the bundled small copy.
        let b = app.staticTexts["widget-bundle-only"].firstMatch
        note("15-widget-bundle-only", b.exists ? b.label : "no label")
        XCTAssertTrue(b.exists && b.label.contains("picture "), "the widget has a picture from the bundle alone")
    }

    private func note(_ name: String, _ text: String) {
        let t = XCTAttachment(string: text)
        t.name = "\(device)-\(name)"; t.lifetime = .keepAlways
        add(t)
    }

    /// The journey: the app indexes, the home screen's search finds the essay by its title, a tap opens it in the reader.
    /// It records each step and asserts nothing the system draws (sitting 7).
    func testSpotlight() throws {
        // The Mac has no home screen to search from, and its Spotlight is another app XCUITest does not reach.
        #if targetEnvironment(macCatalyst)
        throw XCTSkip("Spotlight from the home screen: the Mac has no home screen")
        #else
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
        // Spotlight's process may not be running (the Duo, run 48695171127: querying it then fails the test with
        // kAXErrorServerNotFound). Ask it only once it runs.
        let spotlightUp = spotlight.wait(for: .runningForeground, timeout: 5) || spotlight.state == .runningBackground
        let tip = spotlightUp ? spotlight.buttons["Continue"].firstMatch : springboard.buttons["Continue"].firstMatch
        if tip.waitForExistence(timeout: 3) { tip.tap() }
        let query = "Who Killed Aldous Finch"
        let places = (spotlightUp ? [spotlight.searchFields.firstMatch, spotlight.textFields.firstMatch] : [])
            + [springboard.searchFields.firstMatch, springboard.textFields.firstMatch]
        let field = places.first { $0.waitForExistence(timeout: 3) }
        if let field { field.typeText(query) } else if spotlightUp { spotlight.typeText(query) } else {
            note("16-spotlight-count", "Spotlight's search did not open")
            return
        }
        // Once typing has begun, the "Continue" that matches is the keyboard's own tip, a key that the system takes away
        // as the results come (run 49405681793 on the iPad: found, then gone while XCUITest scrolled it into view, which
        // failed the test). It is tapped by its point where it is on the screen, and a tip gone before the tap fails
        // nothing: this step only clears the system's tip and proves nothing about the app.
        if tip.waitForExistence(timeout: 2) {
            let optional = XCTExpectedFailure.Options()
            optional.isStrict = false
            XCTExpectFailure("the keyboard's tip may go away while it is tapped", options: optional) {
                let f = tip.frame
                if !f.isEmpty, springboard.windows.firstMatch.frame.contains(CGPoint(x: f.midX, y: f.midY)) {
                    springboard.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: f.midX, dy: f.midY)).tap()
                }
            }
        }
        sleep(5)
        shot("16-spotlight", app)
        // The app's item: its title, in Spotlight's process or the home screen's.
        let titled = NSPredicate(format: "label CONTAINS %@", "Who Killed Aldous Finch?")
        var hit = (spotlightUp ? spotlight : springboard).descendants(matching: .any).matching(titled).firstMatch
        if !hit.exists { hit = springboard.descendants(matching: .any).matching(titled).firstMatch }
        if !hit.exists && spotlightUp {
            // The app's results may sit below the web's: put the keyboard away and look again.
            spotlight.swipeDown(velocity: .slow)
            sleep(2)
            shot("16-spotlight-scrolled", app)
            hit = spotlight.descendants(matching: .any).matching(titled).firstMatch
        }
        note("16-spotlight-count", "app item shown: \(hit.exists)")
        note("16-spotlight-tree", spotlightUp ? spotlight.debugDescription : springboard.debugDescription)
        guard hit.exists, hit.isHittable else { return }
        hit.tap()
        // The app opens the essay: the reader's trace appears and names the page.
        let reader = app.staticTexts.matching(NSPredicate(format: "identifier == 'reader-trace'")).firstMatch
        let opened = reader.waitForExistence(timeout: 30)
        sleep(4)
        shot("16-spotlight-opened", app)
        note("16-spotlight-opened", opened ? reader.label : "the reader did not open; app state \(app.state.rawValue)")
        #endif
    }
}
