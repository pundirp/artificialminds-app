import XCTest

/// QA-078 and QA-079. Also change the system text size with the viewer open
/// on a folded Duo. The automated layout change below uses a turn instead.
@MainActor
final class GalleryReflowTests: XCTestCase {
    private let app = XCUIApplication()
    private var gallery: XCUIElement {
        let tab = app.tabBars.buttons["Gallery"].firstMatch
        return tab.exists ? tab : app.buttons["Gallery"].firstMatch
    }

    private func openGallery(_ category: String) {
        continueAfterFailure = false
        app.launchArguments = ["-uiTesting", "-uiTestingOffline", "-uiTestingForgetPlace",
                               "-introDismissed", "YES", "-UIPreferredContentSizeCategoryName", category]
        app.launch()
        XCTAssertTrue(gallery.waitForExistence(timeout: 30))
        gallery.tap()
        XCTAssertTrue(app.buttons["gallery-today"].firstMatch.waitForExistence(timeout: 10))
    }

    private func reveal(_ item: XCUIElement) {
        for _ in 0..<24 {
            if item.exists && item.isHittable { return }
            let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.72))
            start.press(forDuration: 0.1, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.39)),
                        withVelocity: .slow, thenHoldForDuration: 0.3)
        }
        XCTFail("Gallery item never became visible")
    }

    private func capture(_ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    func testSamePictureAfterTurnAndReset() {
        let device = XCUIDevice.shared
        let initial = device.orientation
        defer { device.orientation = initial }
        device.orientation = .portrait
        openGallery("UICTContentSizeCategoryL")
        let card = app.buttons["Empty, All Three"].firstMatch
        reveal(card)
        let start = card.frame.midY
        for turn in [false, true] {
            card.tap()
            let close = app.buttons["viewer-close"].firstMatch
            XCTAssertTrue(close.waitForExistence(timeout: 10))
            if turn { device.orientation = .landscapeLeft }
            close.tap()
            XCTAssertTrue(close.waitForNonExistence(timeout: 8))
            XCTAssertTrue(card.wait(for: \.isHittable, toEqual: true, timeout: 8))
            if !turn { XCTAssertEqual(card.frame.midY, start, accuracy: 2) }
            capture(turn ? "QA-078 rotated" : "QA-078 unchanged")
        }
        gallery.tap()
        XCTAssertTrue(app.buttons["gallery-today"].firstMatch.wait(for: \.isHittable, toEqual: true, timeout: 8))
    }

    func testCollectionHeadingAtMaximumType() {
        let device = XCUIDevice.shared
        let initial = device.orientation
        defer { device.orientation = initial }
        device.orientation = .portrait
        openGallery("UICTContentSizeCategoryAccessibilityXXXL")
        let title = app.staticTexts["The Collection"].firstMatch
        reveal(title)
        let count = app.staticTexts.matching(NSPredicate(format: "label ==[c] %@", "All 99 AI artworks")).firstMatch
        XCTAssertTrue(count.waitForExistence(timeout: 5))
        if app.frame.width <= 430 {
            XCTAssertGreaterThanOrEqual(count.frame.minY, title.frame.maxY - 1)
            XCTAssertGreaterThan(title.frame.width, app.frame.width * 0.5)
        }
        capture("QA-079 collection")
    }
}
