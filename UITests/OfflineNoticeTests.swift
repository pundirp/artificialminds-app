import XCTest

/// QA-027. Offline status and its Settings link should not pin a large
/// block above the list when text is large or the viewport is short.
final class OfflineNoticeTests: XCTestCase {
    private let app = XCUIApplication()
    private var keep: XCUIElement { app.buttons["Keep for offline"].firstMatch }

    override func setUp() {
        super.setUp()
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
    }

    override func tearDown() {
        XCUIDevice.shared.orientation = .portrait
        super.tearDown()
    }

    private func tab(_ name: String) -> XCUIElement {
        let item = app.tabBars.buttons[name].firstMatch
        return item.exists ? item : app.buttons[name].firstMatch
    }

    private func launch(restore: Bool = false, large: Bool = true) {
        app.launchArguments = ["-uiTesting", "-uiTestingOffline", "-uiTestingRestore", "-introDismissed", "YES"]
        if !restore { app.launchArguments += ["-uiTestingForgetPlace"] }
        if large {
            app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        }
        app.launch()
        XCTAssertTrue(tab("Latest").waitForExistence(timeout: 40))
    }

    private func capture(_ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "QA-027-" + name
        shot.lifetime = .keepAlways
        add(shot)
    }

    private func checkNoticeInList() {
        let list = app.scrollViews.containing(.button, identifier: "Keep for offline").firstMatch
        XCTAssertTrue(list.waitForExistence(timeout: 6))
        XCTAssertEqual(app.buttons.matching(identifier: "Keep for offline").count, 1)
        XCTAssertGreaterThanOrEqual(keep.frame.height, 43.5)
    }

    func testOfflineLinkInsideEveryTabAtAccessibilitySize() {
        launch()
        for name in ["Latest", "Experiments", "Gallery", "Home"] {
            tab(name).tap()
            checkNoticeInList()
            capture(name)
        }
    }

    func testOfflineLinkAfterRestoringLatest() {
        launch()
        tab("Latest").tap()
        checkNoticeInList()
        XCTAssertTrue(keep.isHittable)
        for _ in 0..<3 { app.swipeUp(velocity: .slow) }
        XCTAssertFalse(keep.isHittable)
        capture("away-from-top")
        // Let the list persist its settled scroll position before relaunch.
        sleep(1)
        app.terminate()
        launch(restore: true)
        XCTAssertTrue(tab("Latest").isSelected)
        XCTAssertTrue(keep.wait(for: \.isHittable, toEqual: false, timeout: 6))
        capture("restored")
        for _ in 0..<10 where !keep.isHittable { app.swipeDown(velocity: .fast) }
        XCTAssertTrue(keep.isHittable)
        capture("back-at-top")
        keep.tap()
        XCTAssertTrue(app.buttons["Done"].firstMatch.waitForExistence(timeout: 6))
        app.buttons["Done"].firstMatch.tap()
        XCTAssertTrue(tab("Latest").wait(for: \.isHittable, toEqual: true, timeout: 6))
        XCTAssertTrue(tab("Latest").isSelected)
        tab("Home").tap()
    }

    func testShortLandscapeAtDefaultSize() throws {
        launch(large: false)
        tab("Latest").tap()
        XCUIDevice.shared.orientation = .landscapeLeft
        // The window needs a moment to follow the turn. Read at once it was still upright, and the test skipped on the phone it is for.
        for _ in 0..<20 where app.windows.firstMatch.frame.width < app.windows.firstMatch.frame.height { usleep(250_000) }
        try XCTSkipUnless(app.windows.firstMatch.frame.height <= 440, "Requires a short landscape window")
        checkNoticeInList()
        capture("short-landscape")
        app.swipeUp()
        XCTAssertFalse(keep.isHittable)
        tab("Latest").tap()
        XCTAssertTrue(keep.wait(for: \.isHittable, toEqual: true, timeout: 6))
        tab("Home").tap()
    }
}
