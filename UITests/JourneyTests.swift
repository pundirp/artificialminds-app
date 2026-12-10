import XCTest

/// The reviewer's first minute as UI tests, at whatever simulator CI chooses (an iPhone and an
/// iPad), with a screenshot of every screen kept as an attachment. CI exports the attachments
/// from the .xcresult bundle as PNG files you can open.
final class JourneyTests: XCTestCase {
    var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = true
        app = XCUIApplication()
        app.launchArguments += ["-uiTesting"]
    }

    private func shot(_ name: String) {
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = "\(UIDevice.current.userInterfaceIdiom == .pad ? "ipad" : "iphone")-\(name)"
        a.lifetime = .keepAlways
        add(a)
    }

    /// A tab's button. On the iPad (iOS 27) the floating tab bar exposes each tab twice, as a cell
    /// and as a button, so the query takes the first match (sitting 2, CI run 1).
    private func tab(_ name: String) -> XCUIElement {
        let inBar = app.tabBars.buttons[name]
        return inBar.exists ? inBar.firstMatch : app.buttons[name].firstMatch
    }

    func testTabsAndReader() {
        app.launch()
        XCTAssertTrue(tab("Home").waitForExistence(timeout: 30))
        sleep(3)
        shot("01-home")
        for name in ["Latest", "Gallery", "Experiments"] {
            tab(name).tap()
            sleep(3)
            shot("02-\(name.lowercased())")
        }
        tab("Latest").tap()
        let first = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Law'")).firstMatch
        if first.waitForExistence(timeout: 10) {
            first.tap()
            _ = app.webViews.firstMatch.waitForExistence(timeout: 20)
            sleep(6)
            shot("03-reader")
            // What the web view did, from the app's hidden trace (AppModel.readerTrace).
            let trace = app.staticTexts["reader-trace"].firstMatch
            let text = trace.exists ? trace.label : "no trace label"
            let t = XCTAttachment(string: text)
            t.name = "\(UIDevice.current.userInterfaceIdiom == .pad ? "ipad" : "iphone")-03-reader-trace"
            t.lifetime = .keepAlways
            add(t)
            app.buttons["Back"].firstMatch.tap()
            sleep(1)
        }
        app.buttons["Search"].firstMatch.tap()
        app.searchFields.firstMatch.tap()
        app.searchFields.firstMatch.typeText("thermostat")
        sleep(1)
        shot("04-search")
        XCTAssertTrue(app.staticTexts["1 result"].waitForExistence(timeout: 5))
    }

    func testOfflineFirstLaunchUsesTheBundledIndex() {
        app.launchArguments += ["-uiTestingOffline"]
        app.launch()
        sleep(3)
        shot("05-offline")
        XCTAssertTrue(app.staticTexts["No connection. What is kept still opens."].waitForExistence(timeout: 10))
    }
}
