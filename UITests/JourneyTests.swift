import XCTest

/// The reviewer's first minute as UI tests, at whatever simulator CI chooses (an iPhone and an
/// iPad), with a screenshot of every screen kept as an attachment. CI exports the attachments
/// from the .xcresult bundle as PNG files you can open.
final class JourneyTests: XCTestCase {
    var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = true
        app = XCUIApplication()
    }

    private func shot(_ name: String) {
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = "\(UIDevice.current.userInterfaceIdiom == .pad ? "ipad" : "iphone")-\(name)"
        a.lifetime = .keepAlways
        add(a)
    }

    func testTabsAndReader() {
        app.launch()
        XCTAssertTrue(app.tabBars.buttons["Home"].waitForExistence(timeout: 15) || app.buttons["Home"].waitForExistence(timeout: 5))
        sleep(3)
        shot("01-home")
        for tab in ["Latest", "Gallery", "Experiments"] {
            let b = app.tabBars.buttons[tab].exists ? app.tabBars.buttons[tab] : app.buttons[tab]
            b.tap()
            sleep(2)
            shot("02-\(tab.lowercased())")
        }
        app.tabBars.buttons["Latest"].exists ? app.tabBars.buttons["Latest"].tap() : app.buttons["Latest"].tap()
        let first = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Law'")).firstMatch
        if first.waitForExistence(timeout: 5) {
            first.tap()
            sleep(4)
            shot("03-reader")
            app.buttons["Back"].firstMatch.tap()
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
