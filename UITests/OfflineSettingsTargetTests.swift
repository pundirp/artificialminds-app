import XCTest

@MainActor
final class OfflineSettingsTargetTests: XCTestCase {
    private func check(_ category: String) {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-uiTestingOffline", "-uiTestingForgetPlace", "-introDismissed", "YES",
                               "-UIPreferredContentSizeCategoryName", category]
        app.launch()
        func tap(_ button: XCUIElement, timeout: TimeInterval = 8) {
            XCTAssertTrue(button.wait(for: \.isHittable, toEqual: true, timeout: timeout))
            button.tap()
        }
        tap(app.buttons["Latest"].firstMatch, timeout: 40)
        tap(app.buttons["Keep for offline"].firstMatch)
        let done = app.buttons["Close"].firstMatch
        XCTAssertTrue(done.waitForExistence(timeout: 8))
        let heading = app.descendants(matching: .any).matching(identifier: "keep-gallery").firstMatch
        let visible = heading.wait(for: \.isHittable, toEqual: true, timeout: 5)
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "QA-060 " + category
        shot.lifetime = .keepAlways
        add(shot)
        XCTAssertTrue(visible, "The offline section must be visible without scrolling")
        tap(done)
        tap(app.buttons["Menu"].firstMatch)
        tap(app.buttons["Settings"].firstMatch)
        let reading = app.descendants(matching: .any).matching(identifier: "settings-reading").firstMatch
        XCTAssertTrue(reading.wait(for: \.isHittable, toEqual: true, timeout: 5))
    }

    func testNoticeInsideLatest() { check("UICTContentSizeCategoryAccessibilityXXXL") }
    func testNoticeAboveLatest() { check("UICTContentSizeCategoryL") }
}
