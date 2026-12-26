import XCTest

/// Scratch branch of the second reader only.
final class BreakOpeningTests: FingerCase {
    private static let asked = ["-uiTestingForce", "OPENING"], slowly = ["-uiTestingForce", "OPENING,SLOWOPENING"]
    override func setUp() { super.setUp(); continueAfterFailure = true }

    @discardableResult private func told(_ when: String) -> String {
        let a = any("app-trace-opening"), b = any("app-trace-break")
        appears(a, "the opening's label"); _ = isThere(b, within: 5)
        say("\(when): \(a.label) || \(b.label)")
        return a.label
    }
    private func keep(_ name: String) {
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); a.name = "brk-" + name; a.lifetime = .keepAlways; add(a)
    }

    /// The system keeps the scene of an app that it ended itself, and need not ask for its configuration again.
    func testAnAddressStartsTheAppAfterAQuit() {
        launch(.keeping, Self.asked)
        until("over", within: 12) { any("app-trace-opening").label.contains("ended done") }
        told("a first start")
        for n in 1...3 {
            XCUIDevice.shared.press(.home); sleep(2); app.terminate()
            launch(.keeping, Self.asked, at: Self.site + "did-ai-write-this/a-likely-story.html")
            pageShown(.likelyStory, within: Self.patienceAtStart)
            leaveTheReader()
            XCTAssertTrue(told("address \(n)").hasPrefix("began 0"), "no opening before the page of an address, start \(n)")
        }
    }

    func testAwayInTheMiddle() {
        ToolWaits.off()
        launch(.fresh, Self.slowly)
        sleep(2); keep("before-away")
        leaveAndReturn()
        keep("after-away")
        let t = told("away and back")
        XCTAssertTrue(t.contains("ended away"), "being away ends it"); XCTAssertTrue(t.hasPrefix("began 1")); XCTAssertTrue(t.contains("stands no"))
        sleep(4); XCTAssertTrue(told("4 s later").hasPrefix("began 1"))
    }

    func testTheSidebarStandsOpen() {
        for (way, name) in [(UIDeviceOrientation.portrait, "upright"), (.landscapeLeft, "turned")] {
            XCUIDevice.shared.orientation = way
            launch(.keeping)
            let toggle = app.buttons.matching(NSPredicate(format: "identifier CONTAINS[c] 'sidebar' OR label CONTAINS[c] 'sidebar'")).firstMatch
            guard isThere(toggle, within: 5) else { say("\(name): no sidebar button"); continue }
            tap(toggle, "the sidebar's button"); sleep(2); keep("sidebar-\(name)-open")
            XCUIDevice.shared.press(.home); sleep(2); app.terminate()
            launch(.comingBack, Self.asked)
            sleep(5); keep("sidebar-\(name)-after")
            let bar = inFront(app.buttons.matching(identifier: "bar-title")).frame
            told("\(name), bar \(bar)")
            XCUIDevice.shared.press(.home); sleep(2); app.terminate()
            ToolWaits.off(); launch(.comingBack, Self.slowly); sleep(6); keep("sidebar-\(name)-middle"); ToolWaits.on()
            app.terminate()
        }
    }

    func testTheLargestText() {
        launch(.fresh, Self.asked, textSize: "AccessibilityXXXL")
        until("over", within: 12) { any("app-trace-opening").label.contains("ended done") }
        let bar = atRest(inFront(app.buttons.matching(identifier: "bar-title")))
        let f = told("largest, bar \(bar)").components(separatedBy: "name ").last!.components(separatedBy: ";")[0].split(separator: " ").compactMap { Double($0) }
        XCTAssertEqual(f[0], bar.minX, accuracy: 1); XCTAssertEqual(f[2], bar.width, accuracy: 1); XCTAssertEqual(f[1] + f[3] / 2, bar.midY, accuracy: 1)
    }

    func testTheSystemsReduceMotion() {
        launch(.fresh, Self.asked)
        XCTAssertTrue(told("the system's Reduce Motion").hasPrefix("began 0"))
        XCTAssertTrue(any("app-trace-break").label.contains("system still true"), "the simulator's own setting is on")
    }
}
