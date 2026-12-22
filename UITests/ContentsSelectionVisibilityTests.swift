import XCTest

/// QA-061. Exercise the same list as a sheet and as a persistent sidebar.
@MainActor
final class ContentsSelectionVisibilityTests: XCTestCase {
    func testReopeningContentsRevealsTheSelectedAppendixAtLargestType() {
        continueAfterFailure = false
        let app = XCUIApplication()
        let device = XCUIDevice.shared
        let original = device.orientation
        defer { device.orientation = original }
        device.orientation = .portrait
        app.launchArguments = ["-uiTesting", "-uiTestingOffline", "-uiTestingFreshFolder",
                               "-introDismissed", "YES", "-UIPreferredContentSizeCategoryName",
                               "UICTContentSizeCategoryAccessibilityXXXL"]
        app.launch()
        let latest = app.buttons["Latest"].firstMatch
        XCTAssertTrue(latest.wait(for: \.isHittable, toEqual: true, timeout: 30))
        latest.tap()
        let law = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "and the Law")).firstMatch
        for _ in 0..<12 {
            if law.exists && law.isHittable { break }
            app.swipeUp(velocity: .slow)
        }
        XCTAssertTrue(law.isHittable)
        law.tap()
        let contents = app.buttons["Contents"].firstMatch
        let list = app.scrollViews["contents-list"].firstMatch
        XCTAssertTrue(contents.wait(for: \.isHittable, toEqual: true, timeout: 15))
        let column = list.exists
        if !column { contents.tap() }
        for id in ["appx-a", "appx-b"] {
            XCTAssertTrue(list.wait(for: \.isHittable, toEqual: true, timeout: 8))
            let row = app.buttons["contents-" + id].firstMatch
            for _ in 0..<10 {
                if row.exists && row.isHittable { break }
                list.swipeUp(velocity: .slow)
            }
            XCTAssertTrue(row.isHittable)
            row.tap()
            if column {
                XCTAssertTrue(row.wait(for: \.isSelected, toEqual: true, timeout: 8))
                contents.tap()
            }
            XCTAssertTrue(list.waitForNonExistence(timeout: 6))
            XCTAssertTrue(contents.wait(for: \.isHittable, toEqual: true, timeout: 8))
            contents.tap()
            // No scroll or implicit element tap between opening and checking.
            XCTAssertTrue(row.wait(for: \.isSelected, toEqual: true, timeout: 8))
            XCTAssertTrue(row.wait(for: \.isHittable, toEqual: true, timeout: 6))
            XCTAssertGreaterThanOrEqual(row.frame.minY, list.frame.minY - 2)
            XCTAssertLessThanOrEqual(row.frame.maxY, list.frame.maxY + 2)
            // The SE's compact height used to put the entire selection below
            // the sheet until the reader dismissed Contents and opened it again.
            guard app.frame.width <= 430, app.frame.height <= 750 else { continue }
            for orientation in [UIDeviceOrientation.landscapeRight, .portrait, .landscapeLeft] {
                device.orientation = orientation
                XCTAssertTrue(row.wait(for: \.isHittable, toEqual: true, timeout: 6))
                XCTAssertTrue(row.isSelected)
                XCTAssertGreaterThanOrEqual(row.frame.minY, list.frame.minY - 2)
                XCTAssertLessThanOrEqual(row.frame.maxY, list.frame.maxY + 2)
            }
            if id == "appx-b" {
                // Browse back toward the earlier chapters, then resize the
                // open list. The selected appendix must not pull us back.
                let first = app.buttons["contents-sec1"].firstMatch
                for _ in 0..<12 {
                    if first.exists && first.isHittable { break }
                    list.swipeDown(velocity: .slow)
                }
                XCTAssertTrue(first.isHittable)
                XCTAssertFalse(row.isHittable)
                device.orientation = .portrait
                device.orientation = .landscapeRight
                XCTAssertTrue(list.wait(for: \.isHittable, toEqual: true, timeout: 6))
                XCTAssertFalse(row.isHittable)
            }
            device.orientation = .portrait
        }
    }
}
