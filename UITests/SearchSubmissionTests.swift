import XCTest

final class SearchSubmissionTests: XCTestCase {
    private func openSearch() -> (XCUIApplication, XCUIElement) {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-uiTestingOffline", "-uiTestingFreshFolder", "-introDismissed", "YES"]
        app.launch()
        let search = app.buttons["Search"].firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 30))
        search.tap()
        let field = app.textFields["search-field"].firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 8))
        return (app, field)
    }

    /// QA-014. The site-only error page used to present an excerpt that linked to Home.
    func testErrorPageIsNotAnAppSearchResult() {
        let (app, field) = openSearch()
        field.tap()
        field.typeText("404\n")
        let empty = app.staticTexts["Nothing on Artificial Minds has this word."].firstMatch
        let noMatches = empty.waitForExistence(timeout: 5)
        let image = XCTAttachment(screenshot: app.screenshot())
        image.name = "QA-014-error-page"
        image.lifetime = .keepAlways
        add(image)
        XCTAssertTrue(noMatches)
        XCTAssertFalse(app.buttons["search-row"].firstMatch.exists)
    }

    /// QA-012. The prefix search for "art" includes "artificial". Pressing Search should give
    /// the same results whether it happens before or after the 400 ms typing pause.
    func testQuickReturnKeepsSubmittedResults() {
        let (app, field) = openSearch()
        let count = app.staticTexts.matching(NSPredicate(format: "label MATCHES[c] %@", "^[0-9,]+ results?$")).firstMatch
        func settledCount(_ name: String) -> String {
            // Wait beyond the delayed update. Checking only the first frame misses the regression.
            sleep(1)
            let image = XCTAttachment(screenshot: app.screenshot())
            image.name = "QA-012-" + name
            image.lifetime = .keepAlways
            add(image)
            XCTAssertTrue(count.waitForExistence(timeout: 5))
            return count.label
        }

        field.tap()
        field.typeText("art")
        let prefix = settledCount("prefix")
        field.typeText("\n")
        let deliberate = settledCount("deliberate")
        XCTAssertNotEqual(prefix, deliberate, "choose a query with different prefix and submitted matches")

        app.buttons["Clear"].firstMatch.tap()
        field.tap()
        field.typeText("art\n")
        let quick = settledCount("quick")
        XCTAssertEqual(quick, deliberate)
        XCTAssertFalse(app.keyboards.firstMatch.exists)

        // A new edit must allow the typing pass again, even when the same query is retyped.
        app.buttons["Clear"].firstMatch.tap()
        field.tap()
        field.typeText("art")
        XCTAssertEqual(settledCount("retyped"), prefix)
    }

    /// QA-015. Both bundled searches lead with the same article, with 20 and 28 text hits.
    func testExpandedArticleIsScopedToOneQuery() {
        let (app, field) = openSearch()
        field.tap()
        field.typeText("folding\n")
        func findMore(_ title: String) -> XCUIElement {
            let button = app.buttons[title].firstMatch
            for _ in 0..<4 {
                if button.waitForExistence(timeout: 1), button.isHittable { break }
                app.swipeUp()
            }
            return button
        }
        let first = findMore("Show 15 more")
        XCTAssertTrue(first.isHittable)
        first.tap()
        XCTAssertTrue(first.waitForNonExistence(timeout: 5))

        app.buttons["Clear"].firstMatch.tap()
        field.tap()
        field.typeText("protein\n")
        let next = findMore("Show 23 more")
        let folded = next.exists && next.isHittable
        let image = XCTAttachment(screenshot: app.screenshot())
        image.name = "QA-015-new-search"
        image.lifetime = .keepAlways
        add(image)
        XCTAssertTrue(folded, "a new query starts with the first five hits")
    }
}
