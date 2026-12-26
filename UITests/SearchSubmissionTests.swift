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
    /// the same results whether it happens before or after the 400 ms typing pause, and the same ones
    /// typing showed (blind list B13, 22 December 2026: until then Search kept whole words alone).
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
        XCTAssertEqual(prefix, deliberate, "Search keeps what typing found")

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

    /// QA-015. Both bundled searches have the same article, with 17 and 25 sentences; three of each show.
    func testExpandedArticleIsScopedToOneQuery() {
        let (app, field) = openSearch()
        field.tap()
        field.typeText("folding\n")
        func findMore(_ title: String) -> XCUIElement {
            let button = app.buttons[title].firstMatch
            // Short slow drags: on a small phone a full swipe carried the button past the screen.
            for _ in 0..<20 where !(button.exists && button.isHittable) {
                app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.8))
                    .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.45)),
                           withVelocity: .slow, thenHoldForDuration: 0.2)
            }
            return button
        }
        let first = findMore("Show 14 more")
        XCTAssertTrue(first.isHittable)
        first.tap()
        XCTAssertTrue(first.waitForNonExistence(timeout: 5))

        app.buttons["Clear"].firstMatch.tap()
        field.tap()
        field.typeText("protein\n")
        let next = findMore("Show 22 more")
        let folded = next.exists && next.isHittable
        let image = XCTAttachment(screenshot: app.screenshot())
        image.name = "QA-015-new-search"
        image.lifetime = .keepAlways
        add(image)
        XCTAssertTrue(folded, "a new query starts with the best three sentences")
    }

    /// QA-043. The articles stand in the site map's order. A new query should start at the first
    /// article that has the word even if the last query was left several chapters down.
    func testNewQueryStartsAtFirstArticle() {
        let (app, field) = openSearch()
        var article = app.buttons.firstMatch
        func submit(_ query: String, expected: String, first: String) {
            article = app.buttons.matching(identifier: "search-group").matching(NSPredicate(format: "label == %@", first)).firstMatch
            let clear = app.buttons["Clear"].firstMatch
            if clear.exists { clear.tap() }
            field.tap()
            field.typeText(query + "\n")
            XCTAssertTrue(app.staticTexts[expected].firstMatch.waitForExistence(timeout: 6))
            let visible = article.wait(for: \.isHittable, toEqual: true, timeout: 5)
            let shot = XCTAttachment(screenshot: app.screenshot())
            shot.name = "QA-043-" + query
            shot.lifetime = .keepAlways
            add(shot)
            XCTAssertTrue(visible)
            XCTAssertGreaterThanOrEqual(article.frame.minY, field.frame.maxY)
        }
        func scrollPastTitle() {
            let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.82))
            let end = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.37))
            start.press(forDuration: 0.1, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.2)
            XCTAssertFalse(article.exists && article.isHittable)
        }
        submit("protein", expected: "39 results", first: "Who Learns Faster, a Toddler or a Chatbot?")
        scrollPastTitle()
        // Submitting unchanged words and dismissing the keyboard must keep the current place.
        field.tap()
        field.typeText("\n")
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: 5))
        XCTAssertFalse(article.exists && article.isHittable)
        submit("folding", expected: "33 results", first: "Still Point Gallery")
        scrollPastTitle()
        submit("protein", expected: "39 results", first: "Who Learns Faster, a Toddler or a Chatbot?")
    }

    /// QA-052. Done and a subsequent presentation must preserve whether Return was pressed.
    func testReopeningPreservesSubmittedAndUnsubmittedSearches() {
        let (app, field) = openSearch()
        let count = app.staticTexts.matching(NSPredicate(format: "label MATCHES[c] %@", "^[0-9,]+ results?$")).firstMatch
        func settled() -> String {
            sleep(1) // Allow the delayed prefix pass to finish.
            XCTAssertTrue(count.waitForExistence(timeout: 5))
            return count.label
        }
        func reopen(_ name: String) -> String {
            app.buttons["Close search"].firstMatch.tap()
            XCTAssertTrue(field.waitForNonExistence(timeout: 5))
            let search = app.buttons["Search"].firstMatch
            XCTAssertTrue(search.waitForExistence(timeout: 5))
            search.tap()
            XCTAssertTrue(field.waitForExistence(timeout: 5))
            let value = settled()
            let image = XCTAttachment(screenshot: app.screenshot())
            image.name = "QA-052-" + name
            image.lifetime = .keepAlways
            add(image)
            return value
        }
        field.tap()
        field.typeText("art")
        let prefix = settled()
        field.typeText("\n")
        let exact = settled()
        XCTAssertEqual(prefix, exact)
        XCTAssertEqual(reopen("submitted"), exact)
        app.buttons["Clear"].firstMatch.tap()
        field.tap()
        field.typeText("art")
        XCTAssertEqual(settled(), prefix)
        XCTAssertEqual(reopen("typed"), prefix)
    }
}
