import XCTest

/// QA-068. Exercise the bundled result destination with the phone in both orientations.
@MainActor
final class SourceNoteDismissalTests: XCTestCase {
    func testCloseAfterScrollingAndTurningPhone() throws {
        continueAfterFailure = false
        let device = XCUIDevice.shared
        let original = device.orientation
        defer { device.orientation = original }
        device.orientation = .portrait
        let app = XCUIApplication()
        app.launchArguments = [
            "-uiTesting", "-uiTestingOffline", "-uiTestingFreshFolder", "-introDismissed", "YES",
            "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL",
            "-uiTestingLateAddress",
            "https://artificial-minds.org/why-so-much-data/who-learns-faster-a-toddler-or-a-chatbot.html#ch5:~:text=J%C3%BCrgen%20Schmidhuber"
        ]
        app.launch()
        let web = app.webViews.firstMatch
        XCTAssertTrue(web.waitForExistence(timeout: 30))
        try XCTSkipUnless(app.frame.width <= 450, "Requires a phone with compact landscape height")
        // 49 follows the Schmidhuber result. No external source is opened.
        let reference = web.links.matching(NSPredicate(format: "label == '49'")).firstMatch
        XCTAssertTrue(reference.waitForExistence(timeout: 12))
        for _ in 0..<8 where !reference.isHittable {
            let from = web.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.70))
            let to = web.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.42))
            from.press(forDuration: 0.1, thenDragTo: to, withVelocity: .slow, thenHoldForDuration: 0.1)
        }
        XCTAssertTrue(reference.isHittable)
        reference.tap()
        let note = app.scrollViews["reader-note"].firstMatch
        XCTAssertTrue(note.waitForExistence(timeout: 6))
        let close = app.buttons["reader-note-close"].firstMatch
        XCTAssertFalse(close.exists)
        note.swipeUp()
        note.swipeUp()
        device.orientation = .landscapeLeft
        XCTAssertTrue(close.wait(for: \.isHittable, toEqual: true, timeout: 8))
        XCTAssertGreaterThanOrEqual(close.frame.width, 44)
        XCTAssertGreaterThanOrEqual(close.frame.height, 44)
        note.swipeUp()
        XCTAssertTrue(close.isHittable)
        let image = XCTAttachment(screenshot: app.screenshot())
        image.name = "QA-068 Close at end of source"
        image.lifetime = .keepAlways
        add(image)
        close.tap()
        XCTAssertTrue(note.waitForNonExistence(timeout: 6))
        XCTAssertTrue(web.wait(for: \.isHittable, toEqual: true, timeout: 6))
        XCTAssertFalse(close.exists)
    }
}
