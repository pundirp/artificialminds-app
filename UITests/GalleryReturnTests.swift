import XCTest

final class GalleryReturnTests: XCTestCase {
    private var app: XCUIApplication!
    private let first = "Refrigerator Blue"
    private let second = "Sky in the Hollow"

    override func setUp() {
        super.setUp()
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait   // a test before this one can leave the device on its side
        launch(fresh: true)
        gallery.tap()
    }

    private var gallery: XCUIElement {
        let tab = app.tabBars.buttons["Gallery"].firstMatch
        return tab.exists ? tab : app.buttons["Gallery"].firstMatch
    }

    private func launch(fresh: Bool) {
        app = XCUIApplication()
        app.launchArguments += ["-uiTesting", "-uiTestingOffline", "-uiTestingRestore", "-introDismissed", "YES"]
        if fresh { app.launchArguments.append("-uiTestingForgetPlace") }
        app.launch()
        XCTAssertTrue(gallery.waitForExistence(timeout: 30))
    }

    private func capture(_ name: String) {
        let evidence = XCTAttachment(screenshot: app.screenshot())
        evidence.name = name
        evidence.lifetime = .keepAlways
        add(evidence)
    }

    private func verifyTitle(_ expected: String) {
        let title = app.staticTexts["viewer-title"].firstMatch
        XCTAssertTrue(title.waitForExistence(timeout: 10))
        let match = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label CONTAINS %@", expected), object: title)
        XCTAssertEqual(XCTWaiter.wait(for: [match], timeout: 6), .completed)
    }

    private func viewNextAndClose() {
        let card = app.buttons[first].firstMatch
        XCTAssertTrue(app.buttons["gallery-today"].firstMatch.waitForExistence(timeout: 10))
        for _ in 0..<24 where !card.exists || !card.isHittable {
            app.swipeUp(velocity: .slow)
        }
        XCTAssertTrue(card.isHittable)
        card.tap()
        verifyTitle(first)
        app.buttons["Next picture, 22 of 99"].firstMatch.tap()
        verifyTitle(second)
        let close = app.buttons["viewer-close"].firstMatch
        close.tap()
        XCTAssertTrue(close.waitForNonExistence(timeout: 8))
    }

    func testFreshTapWinsOverLastViewerArrowAfterRelaunch() {
        viewNextAndClose()
        // Pictures 21 and 22 are adjacent. No scroll, which would clear the old preference.
        let card = app.buttons[first].firstMatch
        XCTAssertTrue(card.wait(for: \.isHittable, toEqual: true, timeout: 8))
        card.tap()
        verifyTitle(first)
        capture("QA-016-new-selection")
        app.terminate()
        launch(fresh: false)
        XCTAssertTrue(app.buttons["viewer-close"].firstMatch.waitForExistence(timeout: 12))
        capture("QA-016-relaunch")
        verifyTitle(first)
    }

    func testRetappingGalleryWinsOverLastPictureAfterRelaunch() {
        viewNextAndClose()
        let today = app.buttons["gallery-today"].firstMatch
        let picture = app.buttons[second].firstMatch
        XCTAssertTrue(picture.wait(for: \.isHittable, toEqual: true, timeout: 8))
        XCTAssertFalse(today.exists && today.isHittable)
        gallery.tap()
        XCTAssertTrue(today.wait(for: \.isHittable, toEqual: true, timeout: 8))
        capture("QA-017-reset")
        app.terminate()
        launch(fresh: false)
        XCTAssertTrue(gallery.waitForExistence(timeout: 30))
        XCTAssertTrue(gallery.isSelected)
        let restored = app.buttons["gallery-today"].firstMatch
        XCTAssertTrue(restored.waitForExistence(timeout: 10))
        // A late scroll to the old row can follow the initial frame.
        XCTAssertFalse(restored.wait(for: \.isHittable, toEqual: false, timeout: 3))
        capture("QA-017-relaunch")
        XCTAssertTrue(restored.isHittable)
    }
}
