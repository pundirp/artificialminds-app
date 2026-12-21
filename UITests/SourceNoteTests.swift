import XCTest

/// QA-010: a source in a footnote leads to another bundled essay. No external navigation.
final class SourceNoteTests: XCTestCase {
    func testFollowBundledSourceAndReturn() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments += ["-uiTesting", "-uiTestingOffline", "-uiTestingFreshFolder",
                                "-introDismissed", "YES", "-uiTestingLateAddress",
                                "amsite://artificial-minds.org/feeding-an-ai-agent-the-facts/your-order-is-on-the-truck.html#s1"]
        app.launch()

        func capture(_ name: String) {
            let image = XCTAttachment(screenshot: app.screenshot())
            image.name = "QA-010-" + name
            image.lifetime = .keepAlways
            add(image)
        }

        let shown = app.staticTexts.matching(NSPredicate(
            format: "identifier == 'reader-trace' AND label CONTAINS 'cover lifted'")).firstMatch
        XCTAssertTrue(shown.waitForExistence(timeout: 30))
        let reference = app.webViews.links.matching(NSPredicate(format: "label == '2'")).firstMatch
        XCTAssertTrue(reference.waitForExistence(timeout: 8))
        for _ in 0..<5 where !reference.isHittable {
            let web = app.webViews.firstMatch
            let from = web.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.72))
            let to = web.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.40))
            from.press(forDuration: 0.1, thenDragTo: to, withVelocity: .slow, thenHoldForDuration: 0.1)
        }
        XCTAssertTrue(reference.isHittable)
        reference.tap()
        let note = app.scrollViews["reader-note"].firstMatch
        XCTAssertTrue(note.waitForExistence(timeout: 5))
        capture("source")
        let link = note.links.matching(NSPredicate(
            format: "label CONTAINS %@", "a-talking-machine-of-your-own.html")).firstMatch
        XCTAssertTrue(link.waitForExistence(timeout: 5))
        link.tap()
        XCTAssertTrue(note.waitForNonExistence(timeout: 6))
        let destination = app.webViews.staticTexts.matching(NSPredicate(
            format: "label CONTAINS %@", "Is it like your brain?")).firstMatch
        XCTAssertTrue(destination.waitForExistence(timeout: 12))
        capture("destination")
        app.buttons["Back"].firstMatch.tap()
        XCTAssertTrue(reference.waitForExistence(timeout: 8))
        XCTAssertTrue(reference.isHittable)
        XCTAssertFalse(note.exists)
        capture("back")
    }
}
