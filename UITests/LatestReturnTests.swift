import XCTest

/// QA-044. Exercise a real layout change under the reader and a same-layout return.
/// The live AX5 to Large and Large to AX5 changes require the interactive simulator.
@MainActor
final class LatestReturnTests: XCTestCase {
    private let app = XCUIApplication()

    private enum Reflow { case none, whileReading, uponReturn }

    private func roundTrip(_ reflow: Reflow) throws {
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
        if reflow == .whileReading {
            XCUIDevice.shared.orientation = .landscapeLeft
            XCTAssertTrue(back.wait(for: \.isHittable, toEqual: true, timeout: 8))
        }
        back.tap()
        if reflow == .uponReturn { XCUIDevice.shared.orientation = .landscapeLeft }
        XCTAssertTrue(row.wait(for: \.isHittable, toEqual: true, timeout: 8))
        if reflow == .none {
            XCTAssertEqual(row.frame.minY, before, accuracy: 3)
        } else {
            // The folded Duo's simulator does not turn from a test (NOTES.md).
            if ProcessInfo.processInfo.environment["AM_DEVICE"] == "duo", app.frame.width < app.frame.height {
                throw XCTSkip("This simulator did not turn.")
            }
            XCTAssertGreaterThan(app.frame.width, app.frame.height, "The test needs a landscape window")
            let menu = app.buttons["Menu"].firstMatch
            XCTAssertTrue(menu.waitForExistence(timeout: 6))
            XCTAssertGreaterThanOrEqual(row.frame.minY, menu.frame.maxY - 3, "The title must clear the masthead")
        }
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "QA-044 \(reflow)"
        shot.lifetime = .keepAlways
        add(shot)
    }

    func testBackAfterLayoutChange() throws { try roundTrip(.whileReading) }
    func testLayoutArrivesAfterBack() throws { try roundTrip(.uponReturn) }
    func testBackWithoutLayoutChange() throws { try roundTrip(.none) }
}
