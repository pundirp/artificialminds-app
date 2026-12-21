import XCTest

/// QA-047. Keep real matches, including related words on other pages.
@MainActor
final class GallerySearchCoverageTests: XCTestCase {
    func testUnavailableGalleryCreditsAndVisiblePassage() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-uiTestingOffline", "-uiTestingFreshFolder", "-introDismissed", "YES"]
        app.launch()
        let search = app.buttons["Search"].firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 30))
        search.tap()
        let field = app.textFields["search-field"].firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText("curator\n")
        let rows = app.buttons.matching(identifier: "search-row")
        let canon = rows.matching(NSPredicate(format: "label CONTAINS[c] %@", "human curation")).firstMatch
        XCTAssertTrue(canon.waitForExistence(timeout: 10))
        XCTAssertFalse(rows.matching(NSPredicate(format: "label CONTAINS[c] %@", "Curator")).firstMatch.exists)

        app.buttons["Clear"].firstMatch.tap()
        field.tap()
        field.typeText("Zen teachers\n")
        let hit = rows.matching(NSPredicate(format: "label CONTAINS[c] %@", "Zen teachers")).firstMatch
        XCTAssertTrue(hit.waitForExistence(timeout: 10))
        hit.tap()
        let paragraph = app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", "The goal is stillness. Zen teachers")).firstMatch
        XCTAssertTrue(paragraph.wait(for: \.isHittable, toEqual: true, timeout: 10))
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "QA-047-visible-introduction"
        shot.lifetime = .keepAlways
        add(shot)
    }
}
