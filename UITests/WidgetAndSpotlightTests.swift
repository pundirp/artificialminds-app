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

    func testSpotlight() {
        let app = XCUIApplication()
        app.launchArguments += ["-uiTesting"]
        app.launch()
        sleep(8)   // the app gives Spotlight its items at launch
        XCUIDevice.shared.press(.home)
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        springboard.swipeDown(velocity: .slow)
        let field = springboard.searchFields.firstMatch
        guard field.waitForExistence(timeout: 8) else {
            shot("16-spotlight-unavailable")
            let t = XCTAttachment(string: String(springboard.debugDescription.prefix(6000)))
            t.name = "\(device)-16-spotlight-tree"; t.lifetime = .keepAlways
            add(t)
            return
        }
        field.typeText("Aldous Finch")
        sleep(4)
        shot("16-spotlight")
        let found = springboard.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Aldous Finch")).count
        let note = XCTAttachment(string: "elements naming Aldous Finch: \(found)")
        note.name = "\(device)-16-spotlight-count"; note.lifetime = .keepAlways
        add(note)
    }
}
