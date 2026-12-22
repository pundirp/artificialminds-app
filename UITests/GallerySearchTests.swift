import XCTest

final class GallerySearchTests: XCTestCase {
    func testGalleryOpensTheSelectedPassageAndCanRetarget() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-uiTestingOffline", "-uiTestingFreshFolder", "-introDismissed", "YES"]
        app.launch()

        func follow(_ phrase: String) {
            let search = app.buttons["Search"].firstMatch
            XCTAssertTrue(search.waitForExistence(timeout: 30))
            search.tap()
            let field = app.textFields["search-field"].firstMatch
            XCTAssertTrue(field.waitForExistence(timeout: 10))
            let clear = app.buttons["Clear"].firstMatch
            if clear.exists { clear.tap() }
            field.tap()
            field.typeText(phrase + "\n")
            let result = app.buttons.matching(identifier: "search-row")
                .matching(NSPredicate(format: "label CONTAINS[c] %@", phrase)).firstMatch
            XCTAssertTrue(result.waitForExistence(timeout: 10))
            result.tap()
            XCTAssertTrue(field.waitForNonExistence(timeout: 10))
            let passage = app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", phrase)).firstMatch
            XCTAssertTrue(passage.waitForExistence(timeout: 10))
            XCTAssertTrue(passage.wait(for: \.isHittable, toEqual: true, timeout: 5))
            let image = XCTAttachment(screenshot: app.screenshot())
            image.name = "QA-018-" + phrase
            image.lifetime = .keepAlways
            add(image)
            XCTAssertGreaterThanOrEqual(passage.frame.minY, app.frame.minY)
            XCTAssertLessThan(passage.frame.minY, app.frame.midY)
        }

        follow("Zen teachers")
        follow("Four Quartets")
    }
}
