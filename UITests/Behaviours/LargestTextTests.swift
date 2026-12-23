import XCTest

final class LargestTextTests: FingerCase {
    /// At the largest text size of the system, no word and no button of the app's own screens is wider than the screen or
    /// lies over another.
    func testNothingIsWiderThanTheScreen() {
        launch(textSize: "AccessibilityXXXL")
        for name in ["Home", "Latest", "Gallery"] {
            goTo(name)
            settledLook(readable, most: 2)
            check(name)
            drag(-0.7 * readable.height)
            settledLook(readable, most: 2)
            check(name + ", further down")
        }
        goTo("Latest")
        let title = app.staticTexts["The AI-Future Canon"].firstMatch
        bring(title, "a title in Latest")
        XCTAssertGreaterThan(title.frame.height, 45, "the text is at the largest size, else this test proves nothing")
        let list = openSettings()
        check("Settings")
        drag(-0.7 * list.height, in: list)
        settledLook(list, most: 2)
        check("Settings, further down")
    }

    private func check(_ screen: String) {
        let (looked, faults) = layoutFaults()
        say("\(screen): \(looked) things looked at, \(faults.count) faults")
        XCTAssertGreaterThan(looked, 4, "\(screen): something is on the screen")
        XCTAssertEqual(faults, [], screen)
    }
}
