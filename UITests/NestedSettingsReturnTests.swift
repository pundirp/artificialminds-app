import XCTest

/// QA-056. The experiment temporarily covers About, which still belongs to Settings.
@MainActor
final class NestedSettingsReturnTests: XCTestCase {
    func testCloseExperimentThenBackFromAboutReturnsToSettings() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-uiTestingOffline", "-introDismissed", "YES"]
        app.launch()

        func tap(_ title: String, within seconds: TimeInterval = 10) {
            let button = app.buttons[title].firstMatch
            XCTAssertTrue(button.wait(for: \.isHittable, toEqual: true, timeout: seconds), title)
            button.tap()
        }
        tap("Menu", within: 30)
        tap("Settings")
        let about = app.buttons["About Artificial Minds"].firstMatch
        XCTAssertTrue(app.buttons["Close"].firstMatch.waitForExistence(timeout: 8))
        for _ in 0..<10 {
            if about.exists && about.isHittable { break }
            app.swipeUp(velocity: .slow)
        }
        tap("About Artificial Minds")
        let back = app.readerLogo
        XCTAssertTrue(back.wait(for: \.isHittable, toEqual: true, timeout: 12))
        tap("Menu")
        app.openMenuSiteMap()
        app.bringMenuRow(app.buttons["The Mirror Search"].firstMatch)      // under the first screen since the map has its chapters
        tap("The Mirror Search")
        XCTAssertTrue(app.buttons["menu-articles"].firstMatch.waitForNonExistence(timeout: 8))
        tap("Close")
        app.readerSwipeBack()
        let returned = app.buttons["Close"].firstMatch.wait(for: \.isHittable, toEqual: true, timeout: 8)
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "QA-056 nested return"
        shot.lifetime = .keepAlways
        add(shot)
        XCTAssertTrue(returned, "Back from About must reopen Settings")
        XCTAssertTrue(app.buttons["About Artificial Minds"].firstMatch.wait(for: \.isHittable, toEqual: true, timeout: 5))
    }
}
