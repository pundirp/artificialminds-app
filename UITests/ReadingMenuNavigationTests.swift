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

    private func filter(_ query: String) {
        let field = app.textFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText(query)
    }

    func testFullMapClearsFilterFromBothGridAndMap() {
        openMenu()
        let full = app.buttons["Full site map"].firstMatch
        let gallery = app.buttons["Still Point Gallery"].firstMatch
        for _ in 0..<2 {
            filter("folding")
            XCTAssertTrue(app.buttons["Predict how a protein folds"].firstMatch.waitForExistence(timeout: 5))
            XCTAssertFalse(gallery.exists)
            full.tap()
            capture("QA-007-full-map")
            XCTAssertTrue(gallery.waitForExistence(timeout: 5))
            XCTAssertTrue(full.isSelected)
            XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: 5))
        }
        full.tap()
        XCTAssertTrue(app.buttons["tile-2a"].firstMatch.waitForExistence(timeout: 5))
    }

    func testUnmatchedMenuFilterAndRecovery() {
        openMenu()
        filter("zzzxqqq")
        capture("QA-008-no-results")
        let none = app.staticTexts["0 results"].firstMatch
        XCTAssertTrue(none.waitForExistence(timeout: 5))
        let about = app.buttons["About Artificial Minds"].firstMatch
        XCTAssertFalse(about.exists)
        app.buttons["Full site map"].firstMatch.tap()
        XCTAssertTrue(none.waitForNonExistence(timeout: 5))
        filter("about")
        XCTAssertTrue(about.waitForExistence(timeout: 5))
        XCTAssertTrue(about.isHittable)
        XCTAssertFalse(none.exists)
    }
}
