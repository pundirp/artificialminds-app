import XCTest

// The iPhone and iPad hunts' checks (turning the device, touch gestures, the simulator's sizes). The Mac runs its own
// journeys (JourneyTests, ShellTests, MacTests and the rest), so these are not built for Mac Catalyst.
#if !targetEnvironment(macCatalyst)

/// The reader's fixes from the hunts (branch fix/hunt-app-reader): the slow and failed states inside the window on a
/// short window (app-review-2), and Back to Search or Settings presented once the reader has gone (app-review-6).
/// Each check prints a line starting "READERFIX" for the workflow's log.
final class ReaderFixTests: XCTestCase {
    var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = true
        app = XCUIApplication()
        app.launchArguments += ["-uiTesting", "-latestLastVisit", "", "-introDismissed", "YES"]
    }

    override func tearDown() {
        XCUIDevice.shared.orientation = .portrait
        super.tearDown()
    }

    private func say(_ text: String) {
        let line = "READERFIX \(name): \(text)"
        print(line)
        XCTContext.runActivity(named: line) { _ in }
    }

    private func tab(_ name: String) -> XCUIElement {
        let inBar = app.tabBars.buttons[name]
        if inBar.exists { return inBar.firstMatch }
        let b = app.buttons[name].firstMatch
        if b.exists { return b }
        return app.cells[name].firstMatch     // the wide iPad's sidebar rows
    }

    private func launch(_ extra: [String] = []) {
        app.launchArguments += extra
        app.launch()
        var up = false
        for _ in 0..<40 where !up { up = app.buttons["Home"].firstMatch.exists || app.cells["Home"].firstMatch.exists; if !up { sleep(1) } }
        XCTAssertTrue(up, "Home appears")
    }

    private var window: CGRect { app.windows.firstMatch.frame }

    private func openFromLatest(_ title: String) -> Bool {
        tab("Latest").tap()
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", title)).firstMatch
        if !row.waitForExistence(timeout: 6) || !row.isHittable {
            for _ in 0..<12 where !(row.exists && row.isHittable) { app.swipeUp(velocity: .slow) }
        }
        guard row.exists && row.isHittable else { return false }
        row.tap()
        return true
    }

    /// The element's frame lies inside the window (a point of slack for rounding).
    private func inside(_ e: XCUIElement) -> Bool {
        let f = e.frame, w = window
        return f.minY >= w.minY - 1 && f.maxY <= w.maxY + 1 && f.minX >= w.minX - 1 && f.maxX <= w.maxX + 1
    }

    /// The reader's Back, brought back by a pull down on the page (the bars hide on a scroll and come back on the way
    /// up). No tap on the page: it could land on a link.
    private func showBack() -> Bool {
        let back = app.buttons["Back"].firstMatch
        for _ in 0..<4 where !(back.exists && back.isHittable) {
            app.webViews.firstMatch.swipeDown(velocity: .slow)
            sleep(1)
        }
        say("Back exists \(back.exists) hittable \(back.exists && back.isHittable)")
        return back.exists && back.isHittable
    }

    /// Turned on its side (on a phone the window is then 320 to 440 points tall), a failed load shows "This did not
    /// load." and Try again inside the window, and Try again can be pressed (app-review-2: both sat under the screen).
    func testFailedStateInsideTheWindowSideways() {
        XCUIDevice.shared.orientation = .landscapeLeft
        launch(["-uiTestingNetFail"])
        sleep(2)
        guard openFromLatest("How Attention Works") else { return XCTFail("no row for How Attention Works in Latest") }
        let line = app.staticTexts["This did not load."].firstMatch
        let shown = line.waitForExistence(timeout: 25)
        XCTAssertTrue(shown, "the failure line comes")
        let again = app.buttons["Try again"].firstMatch
        say("window \(window), line \(line.exists ? "\(line.frame)" : "-"), Try again \(again.exists ? "\(again.frame)" : "-")")
        let placed = app.staticTexts["cover-state-trace"].firstMatch
        say(placed.exists ? placed.label : "no cover-state-trace")
        XCTAssertTrue(shown && inside(line), "the failure line is inside the window")
        XCTAssertTrue(again.exists && inside(again), "Try again is inside the window")
        XCTAssertTrue(again.exists && again.isHittable, "Try again can be pressed")
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = "readerfix-failed-sideways"
        shot.lifetime = .keepAlways
        add(shot)
        if again.exists && again.isHittable {
            again.tap()
            // Pressed: the attempt starts again, and with the network still failing the line comes back.
            XCTAssertTrue(line.waitForExistence(timeout: 25), "Try again runs a new attempt that fails again")
        }
    }

    /// The same for the slow state: the spinner is inside the window (app-review-2).
    func testSlowStateInsideTheWindowSideways() {
        XCUIDevice.shared.orientation = .landscapeLeft
        launch(["-uiTestingNetSlow"])
        sleep(2)
        guard openFromLatest("How Attention Works") else { return XCTFail("no row for How Attention Works in Latest") }
        let spinner = app.activityIndicators.firstMatch
        let shown = spinner.waitForExistence(timeout: 12)
        say("window \(window), spinner \(spinner.exists ? "\(spinner.frame)" : "-")")
        let placed = app.staticTexts["cover-state-trace"].firstMatch
        say(placed.exists ? placed.label : "no cover-state-trace")
        XCTAssertTrue(shown, "the spinner comes")
        XCTAssertTrue(shown && inside(spinner), "the spinner is inside the window")
    }

    /// Back from a page opened from Search brings Search back once the reader has gone (app-review-6: presented 450 ms
    /// after the dismissal began, and dropped now and then). The word is one only essays hold: "thermostat", used
    /// before, is found only in the experiment "Where the Light Begins" (the search index's kind "experiment"), which
    /// opens as an experiment screen, not in the reader, so the reader never came (hunt-all run 49368820228).
    func testBackReturnsToSearch() {
        launch()
        app.buttons["Search"].firstMatch.tap()
        let field = app.textFields["search-field"]
        XCTAssertTrue(field.waitForExistence(timeout: 8), "Search opens")
        field.tap()
        field.typeText("toddler\n")
        let tip = app.buttons["Continue"]
        if tip.exists { tip.tap() }
        let row = app.buttons.matching(identifier: "search-row").firstMatch
        guard row.waitForExistence(timeout: 10) else { return XCTFail("no search row for toddler") }
        say("result: \(row.label)")
        row.tap()
        // The result lands on its sentence, a scroll that hides the bars: Back comes back with a pull down.
        guard app.staticTexts["reader-trace"].firstMatch.waitForExistence(timeout: 30) else {
            say("experiment screen instead: \(app.staticTexts["experiment-trace"].firstMatch.exists)")
            return XCTFail("the reader did not open from the search result")
        }
        sleep(3)
        guard showBack() else { return XCTFail("the reader's Back can't be reached") }
        app.buttons["Back"].firstMatch.tap()
        let returned = app.textFields["search-field"].waitForExistence(timeout: 6)
        say("Search back after Back: \(returned)")
        XCTAssertTrue(returned, "Back from the reader brings Search back")
    }

    /// Back from About brings Settings back once the reader has gone (app-review-6).
    func testBackReturnsToSettings() {
        launch()
        app.buttons["Settings"].firstMatch.tap()
        let about = app.buttons["About Artificial Minds"].firstMatch
        XCTAssertTrue(about.waitForExistence(timeout: 8), "Settings opens")
        about.tap()
        guard app.staticTexts["reader-trace"].firstMatch.waitForExistence(timeout: 30) else {
            return XCTFail("About did not open in the reader")
        }
        sleep(3)
        guard showBack() else { return XCTFail("the reader's Back can't be reached") }
        app.buttons["Back"].firstMatch.tap()
        let returned = about.waitForExistence(timeout: 6)
        say("Settings back after Back: \(returned)")
        XCTAssertTrue(returned, "Back from About brings Settings back")
    }
}
#endif
