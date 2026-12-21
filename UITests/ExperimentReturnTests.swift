import XCTest

final class ExperimentReturnTests: XCTestCase {
    /// QA-020. A return from Where the Light Begins should uncover the existing essay.
    /// One Back should then reveal Home, not a second copy of the same essay.
    func testFifthExperimentReturnsToOriginalEssay() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = [
            "-uiTesting", "-uiTestingOffline", "-uiTestingFreshFolder", "-introDismissed", "YES",
            "-uiTestingLateAddress", "amsite://artificial-minds.org/can-artificial-minds-feel/can-artificial-minds-feel.html#s4-5"
        ]
        app.launch()
        func follow(_ text: String) {
            let match = NSPredicate(format: "elementType == %d AND label CONTAINS[c] %@",
                                    XCUIElement.ElementType.link.rawValue, text)
            let link = app.links.matching(match).firstMatch
            let page = app.webViews.containing(match).firstMatch
            XCTAssertTrue(page.waitForExistence(timeout: 15))
            for _ in 0..<10 {
                if link.waitForExistence(timeout: 1), link.isHittable { break }
                page.swipeUp(velocity: .slow)
            }
            XCTAssertTrue(link.isHittable)
            link.tap()
        }
        func capture(_ name: String) {
            let image = XCTAttachment(screenshot: app.screenshot())
            image.name = "QA-020-" + name
            image.lifetime = .keepAlways
            add(image)
        }
        let back = app.buttons["Back"].firstMatch
        XCTAssertTrue(back.waitForExistence(timeout: 25))
        sleep(2)
        follow("Where the Light Begins")
        let close = app.buttons["Close"].firstMatch
        XCTAssertTrue(close.waitForExistence(timeout: 15))
        sleep(2)
        capture("experiment")
        follow("From the essay")
        XCTAssertTrue(close.waitForNonExistence(timeout: 10))
        // Let the deferred navigation complete, including the fallback after 1.5 seconds.
        sleep(2)
        capture("returned")
        XCTAssertTrue(back.isHittable)
        back.tap()
        let closed = back.waitForNonExistence(timeout: 6)
        capture("one-back")
        XCTAssertTrue(closed)
        let tab = app.tabBars.buttons["Home"].firstMatch
        let home = tab.exists ? tab : app.buttons["Home"].firstMatch
        XCTAssertTrue(home.waitForExistence(timeout: 6) && home.isHittable)
    }
}
