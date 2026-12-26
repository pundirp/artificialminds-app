import XCTest

final class HomeSearchTests: XCTestCase {
    @MainActor
    func testHomePassageReturnsToSearchWithoutRestoringDismissedIntro() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-uiTestingOffline", "-uiTestingFreshFolder", "-introDismissed", "YES"]
        app.launch()
        let search = app.buttons["Search"].firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 30))
        XCTAssertFalse(app.buttons["intro-close"].firstMatch.exists)
        search.tap()
        let field = app.textFields["search-field"].firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        for phrase in ["getting wet", "humans and AI both"] {
            let clear = app.buttons["Clear"].firstMatch
            if clear.exists { clear.tap() }
            field.tap()
            field.typeText(phrase + "\n")
            let result = app.buttons.matching(identifier: "search-row")
                .matching(NSPredicate(format: "label CONTAINS[c] %@", phrase)).firstMatch
            // The Home page stands after all the articles.
            XCTAssertTrue(app.buttons.matching(identifier: "search-row").firstMatch.waitForExistence(timeout: 10))
            // About has one of the two sentences as well: the Home page's row is the last.
            let home = app.buttons.matching(identifier: "search-group").matching(NSPredicate(format: "label == 'Artificial Minds'")).firstMatch
            for _ in 0..<60 where !(home.exists && home.isHittable) { app.swipeUp(velocity: .slow) }
            XCTAssertTrue(home.exists)
            app.swipeUp(velocity: .slow)
            let own = app.buttons.matching(identifier: "search-row")
                .matching(NSPredicate(format: "label CONTAINS[c] %@", phrase)).allElementsBoundByIndex.max { $0.frame.minY < $1.frame.minY }
            XCTAssertNotNil(own)
            own?.tap()
            XCTAssertTrue(field.waitForNonExistence(timeout: 10))
            let paragraph = app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", phrase)).firstMatch
            XCTAssertTrue(paragraph.waitForExistence(timeout: 10))
            XCTAssertTrue(paragraph.wait(for: \.isHittable, toEqual: true, timeout: 5))
            let image = XCTAttachment(screenshot: app.screenshot())
            image.name = "QA-029-" + phrase
            image.lifetime = .keepAlways
            add(image)
            // The folded Duo has the page's way back in the system's rail, outside a navigation bar.
            let inBar = app.navigationBars["Home"].buttons.firstMatch
            (inBar.exists ? inBar : app.buttons.matching(NSPredicate(format: "identifier == 'BackButton' OR label IN %@", ["Back", "Search"])).allElementsBoundByIndex.last { $0.isHittable } ?? inBar).tap()
            XCTAssertTrue(field.waitForExistence(timeout: 10))
            XCTAssertEqual(field.value as? String, phrase)
            XCTAssertTrue(result.waitForExistence(timeout: 10))
        }
        app.buttons["Close search"].firstMatch.tap()
        XCTAssertTrue(search.waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["intro-close"].firstMatch.exists)
    }
}
