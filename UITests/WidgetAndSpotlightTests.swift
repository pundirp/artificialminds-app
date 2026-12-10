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
        // iOS 27's home screen has a Search button at its foot; older ones open search with a swipe down.
        // In iOS 27.2 it is an element identified "spotlight-pill" (seen in the home screen's tree, sitting 6).
        let pill = springboard.descendants(matching: .any)["spotlight-pill"].firstMatch
        if pill.waitForExistence(timeout: 3) { pill.tap() } else { springboard.swipeDown(velocity: .slow) }
        // Search opens with its field focused (sitting 6, run 6 screenshot) but in Spotlight's own process, so the
        // field is looked for there first; failing that, the keys go to whichever app holds the focus.
        let spotlight = XCUIApplication(bundleIdentifier: "com.apple.Spotlight")
        let field = [spotlight.searchFields.firstMatch, spotlight.textFields.firstMatch,
                     springboard.searchFields.firstMatch, springboard.textFields.firstMatch]
            .first { $0.waitForExistence(timeout: 3) }
        if let field {
            field.typeText("Aldous Finch")
        } else if spotlight.keyboards.firstMatch.waitForExistence(timeout: 3) {
            spotlight.typeText("Aldous Finch")
        } else {
            shot("16-spotlight-unavailable")
            let t = XCTAttachment(string: spotlight.debugDescription + "\n\n" + springboard.debugDescription)
            t.name = "\(device)-16-spotlight-tree"; t.lifetime = .keepAlways
            add(t)
            return
        }
        sleep(4)
        shot("16-spotlight")
        let named = NSPredicate(format: "label CONTAINS %@", "Aldous Finch")
        let found = spotlight.staticTexts.matching(named).count + springboard.staticTexts.matching(named).count
        let note = XCTAttachment(string: "elements naming Aldous Finch: \(found)")
        note.name = "\(device)-16-spotlight-count"; note.lifetime = .keepAlways
        add(note)
    }
}
