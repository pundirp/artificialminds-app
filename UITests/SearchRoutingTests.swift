import XCTest

final class SearchRoutingTests: XCTestCase {
    private func search(_ phrase: String) -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-uiTestingOffline", "-uiTestingFreshFolder", "-introDismissed", "YES"]
        app.launch()
        let button = app.buttons["Search"].firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 30))
        button.tap()
        let field = app.textFields["search-field"].firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText(phrase + "\n")
        return app
    }

    func testPictureCaptionOpensThatPicture() {
        let app = search("white egret")
        let caption = app.buttons.matching(identifier: "search-row")
            .matching(NSPredicate(format: "label CONTAINS[c] %@", "white egret stands")).firstMatch
        XCTAssertTrue(caption.waitForExistence(timeout: 10))
        caption.tap()
        let title = app.staticTexts.matching(identifier: "viewer-title")
            .matching(NSPredicate(format: "label CONTAINS[c] %@", "The Egret, Listening")).firstMatch
        XCTAssertTrue(title.waitForExistence(timeout: 10))
        let image = XCTAttachment(screenshot: app.screenshot())
        image.name = "QA-028-caption"
        image.lifetime = .keepAlways
        add(image)
        app.buttons["viewer-close"].firstMatch.tap()
        XCTAssertTrue(app.textFields["search-field"].firstMatch.waitForExistence(timeout: 10))
        XCTAssertTrue(caption.waitForExistence(timeout: 10))
    }
}
