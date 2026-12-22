import XCTest

final class HomeSplitPositionTests: XCTestCase {
    private let app = XCUIApplication()

    private func tab(_ title: String) -> XCUIElement {
        let button = app.tabBars.buttons[title].firstMatch
        return button.exists ? button : app.buttons[title].firstMatch
    }

    private func capture(_ name: String) {
        let image = XCTAttachment(screenshot: app.screenshot())
        image.name = "QA-009-" + name
        image.lifetime = .keepAlways
        add(image)
    }

    func testNewSelectionStartsAtTopAndSameSelectionKeepsPosition() throws {
        continueAfterFailure = false
        let device = XCUIDevice.shared
        let original = device.orientation
        defer { device.orientation = original }
        app.launchArguments = ["-uiTesting", "-uiTestingOffline", "-uiTestingFreshFolder",
                               "-latestLastVisit", "", "-introDismissed", "YES"]
        app.launch()
        XCTAssertTrue(tab("Home").waitForExistence(timeout: 30))
        device.orientation = .landscapeLeft
        guard app.frame.width >= 600, app.frame.width < 1000 else {
            throw XCTSkip("Run at split Home width, for example iPhone 17 Pro Max landscape.")
        }

        // Start an essay so the same Continue Reading button marks the top of each panel.
        tab("Latest").tap()
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Folding a Protein")).firstMatch
        _ = row.waitForExistence(timeout: 5)
        // Short drags: a whole swipe on a phone held sideways went past the row.
        for _ in 0..<20 where !row.exists || !row.isHittable { drag(app, by: -0.3) }
        XCTAssertTrue(row.exists && row.isHittable)
        row.tap()
        let ready = app.staticTexts.matching(NSPredicate(
            format: "identifier == 'reader-trace' AND label CONTAINS 'cover lifted'")).firstMatch
        XCTAssertTrue(ready.waitForExistence(timeout: 30))
        app.buttons["Back"].firstMatch.tap()
        tab("Home").tap()

        let third = app.buttons["band-3"].firstMatch
        let fifth = app.buttons["band-5"].firstMatch
        let resume = app.buttons["continue-reading"].firstMatch
        XCTAssertTrue(third.waitForExistence(timeout: 8))
        // The folded Duo's window is 620 points wide, but its bar on the side leaves Home the phone's bands.
        guard third.frame.width < app.frame.width * 0.6 else { throw XCTSkip("Home has bands here, no list beside a card.") }
        third.tap()
        XCTAssertTrue(third.wait(for: \.isSelected, toEqual: true, timeout: 5))
        XCTAssertTrue(resume.wait(for: \.isHittable, toEqual: true, timeout: 5))
        let detail = app.scrollViews.containing(.button, identifier: "continue-reading").firstMatch
        XCTAssertTrue(detail.exists)
        XCTAssertGreaterThan(detail.frame.minX, third.frame.midX)
        let start = resume.frame.minY
        capture("top")
        // A short drag, so the strip stays on the smallest screen: scrolled away, it leaves the tree.
        drag(detail, by: -0.12)
        capture("scrolled")
        XCTAssertLessThan(resume.frame.minY, start - 10)
        let offset = resume.frame.minY
        third.tap()
        XCTAssertTrue(third.isSelected)
        XCTAssertEqual(resume.frame.minY, offset, accuracy: 3, "Same card must keep its offset")

        XCTAssertTrue(fifth.waitForExistence(timeout: 5))
        fifth.tap()
        XCTAssertTrue(fifth.wait(for: \.isSelected, toEqual: true, timeout: 5))
        capture("next-card")
        XCTAssertTrue(resume.wait(for: \.isHittable, toEqual: true, timeout: 5))
        XCTAssertEqual(resume.frame.minY, start, accuracy: 3, "The next illustration must start at the top")
    }

    private func drag(_ e: XCUIElement, by share: CGFloat) {
        let a = e.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6))
        a.press(forDuration: 0.05, thenDragTo: a.withOffset(CGVector(dx: 0, dy: e.frame.height * share)),
                withVelocity: .slow, thenHoldForDuration: 0.2)
    }
}
