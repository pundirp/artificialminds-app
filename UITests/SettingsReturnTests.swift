import XCTest

/// QA-038. Back from a Settings page returns to its link. A separate visit starts at Reading.
@MainActor
final class SettingsReturnTests: XCTestCase {
    private let app = XCUIApplication()

    private func openSettings() {
        let menu = app.buttons["Menu"].firstMatch
        XCTAssertTrue(menu.waitForExistence(timeout: 30))
        menu.tap()
        let settings = app.buttons["Settings"].firstMatch
        XCTAssertTrue(settings.waitForExistence(timeout: 8))
        settings.tap()
        XCTAssertTrue(app.buttons["Done"].firstMatch.waitForExistence(timeout: 8))
    }

    private func roundTrip(_ title: String, category: String, step: String) {
        continueAfterFailure = false
        app.launchArguments = ["-uiTesting", "-uiTestingOffline", "-introDismissed", "YES",
                               "-UIPreferredContentSizeCategoryName", category, "-textStep", step]
        app.launch()
        openSettings()
        let top = app.descendants(matching: .any).matching(identifier: "settings-reading").firstMatch
        XCTAssertTrue(top.wait(for: \.isHittable, toEqual: true, timeout: 5))
        let match = NSPredicate(format: "label ==[c] %@", title)
        let link = app.buttons.matching(match).firstMatch
        for _ in 0..<10 {
            if link.exists && link.isHittable { break }
            app.swipeUp(velocity: .slow)
        }
        XCTAssertTrue(link.isHittable)
        let privacy = title == "Privacy policy"
        if privacy { app.swipeUp(velocity: .slow) } // Start with the whole last row in view.
        let original = link.frame
        if privacy { XCTAssertLessThanOrEqual(original.maxY, app.frame.maxY + 1) }
        let startedBelowTop = !top.exists || !top.isHittable
        for visit in 1...(privacy ? 2 : 1) {
            app.buttons.matching(match).firstMatch.tap()
            let back = app.buttons["Back"].firstMatch
            XCTAssertTrue(back.wait(for: \.isHittable, toEqual: true, timeout: 12))
            back.tap()
            XCTAssertTrue(app.buttons["Done"].firstMatch.waitForExistence(timeout: 8))
            let returnedLink = app.buttons.matching(match).firstMatch
            let visible = returnedLink.wait(for: \.isHittable, toEqual: true, timeout: 5)
            let shot = XCTAttachment(screenshot: app.screenshot())
            shot.name = "QA-038 return \(visit) to " + title
            shot.lifetime = .keepAlways
            add(shot)
            XCTAssertTrue(visible, "Back must show the originating link without another swipe")
            if startedBelowTop { XCTAssertFalse(top.exists && top.isHittable) }
            if privacy {
                let row = returnedLink.frame
                XCTAssertLessThanOrEqual(row.maxY, app.frame.maxY + 1, "A tappable link can still be clipped")
                XCTAssertGreaterThanOrEqual(row.height, original.height - 1)
                XCTAssertLessThanOrEqual(row.maxY, original.maxY + 2, "Keep the original bottom clearance")
            }
        }
        if privacy && startedBelowTop {
            // A return must yield to manual scrolling, even as Settings finishes loading.
            for _ in 0..<10 {
                if top.exists && top.isHittable { break }
                app.swipeDown(velocity: .slow)
            }
            XCTAssertTrue(top.wait(for: \.isHittable, toEqual: true, timeout: 5))
        }
        app.buttons["Done"].firstMatch.tap()
        openSettings()
        XCTAssertTrue(top.wait(for: \.isHittable, toEqual: true, timeout: 5))
    }

    func testPrivacyAtMaximumType() {
        roundTrip("Privacy policy", category: "UICTContentSizeCategoryAccessibilityXXXL", step: "1")
    }

    func testAboutAtLargeAnd135Percent() {
        roundTrip("About Artificial Minds", category: "UICTContentSizeCategoryL", step: "1.35")
    }
}
