import XCTest

/// QA-081. Fixture A must return HTML for both sizes of picture 1 and
/// a valid image for picture 2. Only use the dedicated loopback fixture.
@MainActor
final class GalleryFailureTests: XCTestCase {
    private let app = XCUIApplication()
    private let title = "Eight Hundred Years on One Stone"

    private func revealFirst(extraArguments: [String]) -> XCUIElement {
        continueAfterFailure = false
        app.launchArguments = ["-uiTesting", "-uiTestingGalleryDecode", "-uiTestingForgetPlace", "-introDismissed", "YES"] + extraArguments
        app.launch()
        let tab = app.tabBars.buttons["Gallery"].firstMatch
        let gallery = tab.waitForExistence(timeout: 8) ? tab : app.buttons["Gallery"].firstMatch
        XCTAssertTrue(gallery.waitForExistence(timeout: 30))
        gallery.tap()
        let first = app.buttons.matching(NSPredicate(format: "label == %@", title)).firstMatch
        for _ in 0..<16 {
            if first.exists && first.isHittable { break }
            let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.72))
            start.press(forDuration: 0.1, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.44)),
                        withVelocity: .slow, thenHoldForDuration: 0.25)
        }
        XCTAssertTrue(first.isHittable)
        return first
    }

    func testBundledFirstPictureHasNoFailure() {
        let card = revealFirst(extraArguments: ["-uiTestingOffline", "-uiTestingFreshFolder"])
        XCTAssertTrue(app.buttons["gallery-loaded-eight-hundred-years-on-one-stone"].firstMatch.waitForExistence(timeout: 10))
        let failure = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value IN %@",
            ["This did not load.", "This needs a connection.", "Not enough space on this device."]), object: card)
        failure.isInverted = true
        XCTAssertEqual(XCTWaiter.wait(for: [failure], timeout: 3), .completed)
    }

    func testConfirmedBadPictureAfterClosingViewer() throws {
        guard let port = ProcessInfo.processInfo.environment["AM_BAD_GALLERY_PORT"].flatMap(UInt16.init), port > 0 else {
            throw XCTSkip("Requires the QA-081 invalid picture loopback fixture")
        }
        let card = revealFirst(extraArguments: ["-uiTestingFirstLaunch", "-uiTestingSiteAt", String(port)])
        func failureVisible() {
            let expected = NSPredicate(format: "value == %@", "This did not load.")
            let message = XCTNSPredicateExpectation(predicate: expected, object: card)
            XCTAssertEqual(XCTWaiter.wait(for: [message], timeout: 12), .completed)
            XCTAssertTrue(card.isHittable)
        }
        failureVisible()
        card.tap()
        let next = app.buttons["Next picture, 2 of 99"].firstMatch
        XCTAssertTrue(next.waitForExistence(timeout: 8))
        next.tap()
        let previous = app.buttons["Previous picture, 1 of 99"].firstMatch
        XCTAssertTrue(previous.waitForExistence(timeout: 8))
        previous.tap()
        let close = app.buttons["viewer-close"].firstMatch
        close.tap()
        XCTAssertTrue(close.waitForNonExistence(timeout: 8))
        failureVisible()
        // A placeholder has no error value either. Require completed decoding
        // of the adjacent tile, using the dedicated fixture from gate 1096b6a.
        let second = app.buttons["gallery-loaded-where-the-music-sits"].firstMatch
        XCTAssertTrue(second.waitForExistence(timeout: 12))
        XCTAssertEqual(second.label, "Where the Music Sits")
        XCTAssertTrue(second.isHittable)
        XCTAssertFalse(app.buttons["gallery-loaded-eight-hundred-years-on-one-stone"].firstMatch.exists)
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "QA-081 failed and valid grid tiles"
        shot.lifetime = .keepAlways
        add(shot)
    }
}
