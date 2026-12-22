import XCTest

@MainActor
final class MenuSearchTests: XCTestCase {
    private func launch() -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-uiTestingOffline", "-uiTestingFreshFolder",
                               "-uiTestingForgetPlace", "-introDismissed", "YES"]
        app.launch()
        XCTAssertTrue(app.buttons["Menu"].firstMatch.waitForExistence(timeout: 30))
        return app
    }

    private func menu(_ app: XCUIApplication, _ words: String) {
        let button = app.buttons["Menu"].firstMatch
        XCTAssertTrue(button.wait(for: \.isHittable, toEqual: true, timeout: 10))
        button.tap()
        let field = app.textFields.firstMatch
        XCTAssertTrue(field.wait(for: \.isHittable, toEqual: true, timeout: 10))
        field.tap()
        field.typeText(words)
    }

    private func results(_ app: XCUIApplication, _ phrase: String, count: Int) {
        // Search over a reader leaves the first Search sheet, with its own field, underneath. The field that a reader
        // can touch must hold the words.
        let field = app.textFields.matching(NSPredicate(format: "identifier == 'search-field' AND value == %@", phrase)).firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        XCTAssertTrue(field.wait(for: \.isHittable, toEqual: true, timeout: 10))
        let label = app.staticTexts.matching(NSPredicate(format: "label ==[c] %@", "\(count) results")).firstMatch
        XCTAssertTrue(label.waitForExistence(timeout: 10))
        let image = XCTAttachment(screenshot: app.screenshot())
        image.name = "QA-083-" + phrase
        image.lifetime = .keepAlways
        add(image)
    }

    func testReturnFromHomeMenuFindsPassage() {
        let app = launch()
        menu(app, "getting wet\n")
        results(app, "getting wet", count: 8)
        let row = app.buttons.matching(identifier: "search-row")
            .matching(NSPredicate(format: "label CONTAINS[c] %@", "getting wet")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        row.tap()
        XCTAssertTrue(app.navigationBars["Home"].firstMatch.waitForExistence(timeout: 10))
        app.navigationBars["Home"].buttons.firstMatch.tap()
        results(app, "getting wet", count: 8)
    }

    func testNoMapMatchesOffersFullSearchBeforeReportingNoResults() {
        let app = launch()
        menu(app, "404")
        let full = app.buttons["menu-full-search"].firstMatch
        XCTAssertTrue(full.waitForExistence(timeout: 10))
        full.tap()
        XCTAssertTrue(app.staticTexts["Nothing on Artificial Minds has this word."].firstMatch.waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["search-row"].firstMatch.exists)
    }

    func testReaderMenuPreservesUnderlyingSearchThroughDoneAndBack() {
        let app = launch()
        app.buttons["Search"].firstMatch.tap()
        let field = app.textFields["search-field"].firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText("protein\n")
        results(app, "protein", count: 40)
        let article = app.buttons.matching(identifier: "search-group")
            .matching(NSPredicate(format: "label CONTAINS[c] %@", "Folding a Protein, Folding a Shirt")).firstMatch
        XCTAssertTrue(article.waitForExistence(timeout: 10))
        article.tap()
        menu(app, "getting wet\n")
        results(app, "getting wet", count: 8)
        app.buttons["Done"].firstMatch.tap()
        let back = app.buttons["Back"].firstMatch
        XCTAssertTrue(back.wait(for: \.isHittable, toEqual: true, timeout: 10))
        back.tap()
        results(app, "protein", count: 40)
    }
}
