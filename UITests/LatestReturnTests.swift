import XCTest

/// QA-044. Exercise a real layout change under the reader and a same-layout return.
/// The live AX5 to Large and Large to AX5 changes require the interactive simulator.
@MainActor
final class LatestReturnTests: XCTestCase {
    private let app = XCUIApplication()

    private func roundTrip(rotate: Bool) {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
        defer { XCUIDevice.shared.orientation = .portrait }
        app.launchArguments = ["-uiTesting", "-uiTestingOffline", "-introDismissed", "YES",
                               "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        app.launch()
        let latest = app.buttons["Latest"].firstMatch
        XCTAssertTrue(latest.wait(for: \.isHittable, toEqual: true, timeout: 30))
        latest.tap()
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "Same Camera")).firstMatch
        for _ in 0..<10 {
            if row.exists && row.isHittable { break }
            app.swipeUp(velocity: .slow)
        }
        XCTAssertTrue(row.isHittable)
        let before = row.frame.minY
        row.tap()
        let back = app.buttons["Back"].firstMatch
        XCTAssertTrue(back.wait(for: \.isHittable, toEqual: true, timeout: 12))
        if rotate {
            XCUIDevice.shared.orientation = .landscapeLeft
            XCTAssertTrue(back.wait(for: \.isHittable, toEqual: true, timeout: 8))
        }
        back.tap()
        XCTAssertTrue(row.wait(for: \.isHittable, toEqual: true, timeout: 8))
        if !rotate { XCTAssertEqual(row.frame.minY, before, accuracy: 3) }
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = rotate ? "QA-044 reflow" : "QA-044 unchanged"
        shot.lifetime = .keepAlways
        add(shot)
    }

    func testBackAfterLayoutChange() { roundTrip(rotate: true) }
    func testBackWithoutLayoutChange() { roundTrip(rotate: false) }
}
