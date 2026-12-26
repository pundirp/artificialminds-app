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
        // The menu's search can stand over an earlier Search sheet, whose field is still in the tree: the one a finger
        // reaches is the one that counts.
        XCTAssertTrue(app.textFields["search-field"].firstMatch.waitForExistence(timeout: 10))
        var field: XCUIElement?
        for _ in 0..<20 where field == nil {
            field = app.textFields.matching(identifier: "search-field").allElementsBoundByIndex.last { $0.isHittable }
            if field == nil { usleep(500_000) }
        }
        XCTAssertEqual(field?.value as? String, phrase)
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
        // The home page stands after the articles.
        for _ in 0..<12 where !(row.exists && row.isHittable) { app.swipeUp(velocity: .slow) }
        XCTAssertTrue(row.exists)
        row.tap()
        XCTAssertTrue(app.textFields["search-field"].firstMatch.waitForNonExistence(timeout: 10))
        // The folded Duo has the page's way back in the system's rail, outside a navigation bar.
        let inBar = app.navigationBars["Home"].buttons.firstMatch
        (inBar.exists ? inBar : app.buttons.matching(NSPredicate(format: "identifier == 'BackButton' OR label IN %@", ["Back", "Search"])).allElementsBoundByIndex.last { $0.isHittable } ?? inBar).tap()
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
        results(app, "protein", count: 39)
        let article = app.buttons.matching(identifier: "search-group")
            .matching(NSPredicate(format: "label CONTAINS[c] %@", "Folding a Protein, Folding a Shirt")).firstMatch
        // Brought up by a finger's drags: XCUITest's own scroll taps while the list still counts as held.
        for _ in 0..<20 where !(article.exists && article.isHittable) {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.8))
                .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.45)),
                       withVelocity: .slow, thenHoldForDuration: 0.2)
        }
        XCTAssertTrue(article.isHittable)
        sleep(1)
        article.tap()
        menu(app, "getting wet\n")
        results(app, "getting wet", count: 8)
        app.buttons["Close search"].firstMatch.tap()
        let back = app.readerLogo
        XCTAssertTrue(back.wait(for: \.isHittable, toEqual: true, timeout: 10))
        app.readerSwipeBack()
        results(app, "protein", count: 39)
    }
}
