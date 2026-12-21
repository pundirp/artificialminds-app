import XCTest

final class ReadingMenuNavigationTests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        super.setUp()
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments += ["-uiTesting", "-uiTestingOffline", "-uiTestingFreshFolder", "-introDismissed", "YES"]
        app.launch()
        XCTAssertTrue(app.buttons["Menu"].firstMatch.waitForExistence(timeout: 30))
    }

    private func openMenu() {
        app.buttons["Menu"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Full site map"].firstMatch.waitForExistence(timeout: 8))
    }

    private func capture(_ name: String) {
        let evidence = XCTAttachment(screenshot: app.screenshot())
        evidence.name = name
        evidence.lifetime = .keepAlways
        add(evidence)
    }

    func testSelectingCurrentTileDoesNotPushAnotherReader() {
        openMenu()
        let tile = app.buttons["tile-2a"].firstMatch
        XCTAssertTrue(tile.waitForExistence(timeout: 5))
        tile.tap()
        let back = app.buttons["Back"].firstMatch
        XCTAssertTrue(back.waitForExistence(timeout: 12))
        XCTAssertTrue(app.webViews.firstMatch.waitForExistence(timeout: 12))
        openMenu()
        XCTAssertTrue(tile.waitForExistence(timeout: 5))
        XCTAssertTrue(tile.isSelected)
        tile.tap()
        XCTAssertTrue(tile.waitForNonExistence(timeout: 6))
        XCTAssertTrue(back.waitForExistence(timeout: 6))
        back.tap()
        capture("QA-006-after-one-back")
        XCTAssertTrue(back.waitForNonExistence(timeout: 6))
        XCTAssertTrue(app.buttons["Search"].firstMatch.waitForExistence(timeout: 6))
    }
}
