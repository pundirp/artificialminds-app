import XCTest

/// QA-075. A reflow can move the last card far away from its old pixel offset.
@MainActor
final class ExperimentsReturnTests: XCTestCase {
    private func roundTrip(rotate: Bool, viaEssay: Bool = false) throws {
        continueAfterFailure = false
        let device = XCUIDevice.shared
        let original = device.orientation
        defer { device.orientation = original }
        device.orientation = .portrait
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-uiTestingOffline", "-uiTestingFreshFolder",
                               "-introDismissed", "YES", "-UIPreferredContentSizeCategoryName",
                               "UICTContentSizeCategoryAccessibilityXXXL"]
        app.launch()
        let tab = app.buttons["Experiments"].firstMatch
        XCTAssertTrue(tab.wait(for: \.isHittable, toEqual: true, timeout: 30))
        tab.tap()
        let match = NSPredicate(format: "label CONTAINS[c] %@", "Where the Light Begins")
        let card = app.buttons.matching(match).firstMatch
        for _ in 0..<16 {
            if card.exists && card.isHittable { break }
            app.swipeUp(velocity: .slow)
        }
        XCTAssertTrue(card.isHittable)
        app.swipeUp(velocity: .slow)
        let before = card.frame.minY
        card.tap()
        let close = app.buttons["Close"].firstMatch
        XCTAssertTrue(close.wait(for: \.isHittable, toEqual: true, timeout: 12))
        if rotate {
            device.orientation = .landscapeRight
            // The folded Duo's simulator does not turn from a test (NOTES.md).
            if ProcessInfo.processInfo.environment["AM_DEVICE"] == "duo", app.frame.width < app.frame.height {
                throw XCTSkip("This simulator did not turn.")
            }
            XCTAssertGreaterThan(app.frame.width, app.frame.height)
        }
        if viaEssay {
            let label = NSPredicate(format: "label CONTAINS[c] %@", "Can artificial minds feel?")
            let essay = app.webViews.links.matching(label).firstMatch
            // A phone on its side at the largest text shows the title alone: the link stands below the screen's edge, so
            // it is scrolled to, as a reader does.
            XCTAssertTrue(essay.waitForExistence(timeout: 12))
            for _ in 0..<6 where !essay.isHittable { app.webViews.firstMatch.swipeUp(velocity: .slow) }
            print("RL|essay link \(essay.frame) window \(app.frame)")
            XCTAssertTrue(essay.wait(for: \.isHittable, toEqual: true, timeout: 12))
            essay.tap()
            let back = app.buttons["Back"].firstMatch
            XCTAssertTrue(back.wait(for: \.isHittable, toEqual: true, timeout: 12))
            back.tap()
            XCTAssertTrue(back.waitForNonExistence(timeout: 8))
        } else {
            close.tap()
            XCTAssertTrue(close.waitForNonExistence(timeout: 8))
        }
        let returned = app.buttons.matching(match).firstMatch
        XCTAssertTrue(returned.wait(for: \.isHittable, toEqual: true, timeout: 8))
        if rotate {
            let menu = app.buttons["Menu"].firstMatch
            XCTAssertTrue(menu.waitForExistence(timeout: 5))
            XCTAssertGreaterThanOrEqual(returned.frame.minY, menu.frame.maxY - 3)
            let shown = returned.frame.intersection(app.frame).height
            XCTAssertGreaterThanOrEqual(shown, min(returned.frame.height - 3, app.frame.height * 0.4))
        } else {
            XCTAssertEqual(returned.frame.minY, before, accuracy: 3)
        }
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = viaEssay ? "QA-075 return via essay" : "QA-075 return after Close"
        shot.lifetime = .keepAlways
        add(shot)
    }

    func testCloseWithoutReflow() throws { try roundTrip(rotate: false) }
    func testCloseAfterRotation() throws { try roundTrip(rotate: true) }
    func testRotationThenBackFromEssay() throws { try roundTrip(rotate: true, viaEssay: true) }
}
