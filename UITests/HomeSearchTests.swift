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
            // The list draws its rows as they come near: on a small phone the Home page's row is some way down.
            XCTAssertTrue(app.buttons.matching(identifier: "search-row").firstMatch.waitForExistence(timeout: 10))
            for _ in 0..<12 where !(result.exists && result.isHittable) { app.swipeUp(velocity: .slow) }
            XCTAssertTrue(result.exists)
            result.tap()
            XCTAssertTrue(field.waitForNonExistence(timeout: 10))
            let paragraph = app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", phrase)).firstMatch
            XCTAssertTrue(paragraph.waitForExistence(timeout: 10))
            XCTAssertTrue(paragraph.wait(for: \.isHittable, toEqual: true, timeout: 5))
            let image = XCTAttachment(screenshot: app.screenshot())
            image.name = "QA-029-" + phrase
            image.lifetime = .keepAlways
            add(image)
            app.navigationBars["Home"].buttons.firstMatch.tap()
            XCTAssertTrue(field.waitForExistence(timeout: 10))
            XCTAssertEqual(field.value as? String, phrase)
            XCTAssertTrue(result.waitForExistence(timeout: 10))
        }
        app.buttons["Done"].firstMatch.tap()
        XCTAssertTrue(search.waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["intro-close"].firstMatch.exists)
    }
}
