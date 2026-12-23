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
        XCTAssertTrue(app.buttons["menu-settings"].firstMatch.waitForExistence(timeout: 8))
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
        let back = app.readerLogo
        XCTAssertTrue(back.waitForExistence(timeout: 12))
        XCTAssertTrue(app.webViews.firstMatch.waitForExistence(timeout: 12))
        openMenu()
        XCTAssertTrue(tile.waitForExistence(timeout: 5))
        XCTAssertTrue(tile.isSelected)
        tile.tap()
        XCTAssertTrue(tile.waitForNonExistence(timeout: 6))
        XCTAssertTrue(back.waitForExistence(timeout: 6))
        app.readerSwipeBack()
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
        let field = app.textFields.firstMatch
        let chapter = "Predict how a protein folds"
        let gallery = "Still Point Gallery"
        // Home also exposes the Gallery title as a button. Identify the menu's own
        // ScrollView with a chapter in filtered mode and its About link in full mode.
        // Both anchors must be present when checking their respective contents.
        let filtered = app.scrollViews.containing(.button, identifier: chapter).firstMatch
        let complete = app.scrollViews.containing(.button, identifier: "About Artificial Minds").firstMatch
        for start in ["grid", "map"] {
            filter("folding")
            XCTAssertTrue(filtered.buttons[chapter].firstMatch.waitForExistence(timeout: 5))
            XCTAssertEqual((field.value as? String)?.lowercased(), "folding")
            capture("QA-007-filtered-from-\(start)")
            let matches = app.buttons.matching(NSPredicate(format: "label == %@", gallery))
            let evidence = XCTAttachment(string: matches.debugDescription)
            evidence.name = "QA-007-gallery-buttons-from-\(start)"
            evidence.lifetime = .keepAlways
            add(evidence)
            XCTAssertFalse(filtered.buttons[gallery].firstMatch.exists, "Unrelated map entry from \(start)")
            XCTAssertTrue(filtered.buttons[chapter].firstMatch.exists)
            app.bringMenuRow(full)
            XCTAssertTrue(full.isHittable)
            full.tap()
            XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: 5))
            let restored = complete.buttons[gallery].firstMatch
            XCTAssertTrue(restored.waitForExistence(timeout: 5))
            capture("QA-007-full-map-from-\(start)")
            XCTAssertTrue(restored.isHittable)
            XCTAssertTrue(app.buttons["menu-articles"].firstMatch.exists, "the whole map, with a way back")
            XCTAssertTrue(field.exists)
            let value = field.value as? String ?? ""
            XCTAssertTrue(value.isEmpty || value == field.placeholderValue, "Uncleared filter: \(value)")
        }
        app.buttons["menu-articles"].firstMatch.tap()
        XCTAssertTrue(app.buttons["tile-2a"].firstMatch.waitForExistence(timeout: 5))
    }

    func testUnmatchedMenuFilterAndRecovery() {
        openMenu()
        filter("zzzxqqq")
        capture("QA-008-no-results")
        // The menu offers the full search where its own list has nothing (ReadingMenu, "menu-full-search").
        let none = app.buttons["menu-full-search"].firstMatch
        XCTAssertTrue(none.waitForExistence(timeout: 5))
        let about = app.buttons["About Artificial Minds"].firstMatch
        XCTAssertFalse(about.exists)
        app.buttons["Full site map"].firstMatch.tap()
        XCTAssertTrue(none.waitForNonExistence(timeout: 5))
        filter("about")
        XCTAssertTrue(about.waitForExistence(timeout: 5))
        app.bringMenuRow(about)
        XCTAssertTrue(about.isHittable)
        XCTAssertFalse(none.exists)
    }
}
