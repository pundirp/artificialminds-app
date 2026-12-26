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

    /// At the largest text "Link copied" has room of its own: it lies over no word, and it is whole on the screen.
    func testLinkCopiedHasItsOwnRoomAtTheLargestText() {
        launch(textSize: "AccessibilityXXXL")
        openEssay(.law)
        showTheBar()
        tap(inFront(buttons("Share")), "Share")
        let copy = app.buttons["Copy link"].firstMatch, said = app.staticTexts["Link copied"].firstMatch
        bring(copy, "Copy link", in: any("share-panel").frame.intersection(window))
        let row = atRest(copy)               // before the tap: after it the button's frame takes in the words beside it
        tap(copy, "Copy link")
        XCTAssertTrue(said.waitForExistence(timeout: 2), "the row says 'Link copied' after a tap")
        let words = said.frame, now = copy.frame, next = app.buttons["Email"].firstMatch.frame      // read at once: it goes after four seconds
        say("Link copied \(words), Copy link \(row), the next row \(next)")
        XCTAssertGreaterThan(words.height, 40, "the text is at the largest size, else this test proves nothing")
        XCTAssertEqual(now.minY, row.minY, accuracy: 1, "Copy link stays where it was")
        XCTAssertLessThan(words.intersection(row).height, 1, "Link copied lies over Copy link")
        XCTAssertLessThan(words.intersection(next).height, 1, "Link copied lies over the row under it")
        XCTAssertTrue(window.insetBy(dx: 15, dy: 0).contains(words), "Link copied is whole on the screen")
    }

    private func check(_ screen: String) {
        let (looked, faults) = layoutFaults()
        say("\(screen): \(looked) things looked at, \(faults.count) faults")
        XCTAssertGreaterThan(looked, 4, "\(screen): something is on the screen")
        XCTAssertEqual(faults, [], screen)
    }
}
