import XCTest
import UIKit

/// Step 6, the shell fixer (branch fix/step6-shell): proofs for F1 and A28 of REPORT-iphones.md (F2 is in
/// ReaderFlowUITests). Every measure is printed as one `S6SHELL|` line, so the job log holds it.
///
/// F1 is judged on a screen video of the simulator, read frame by frame by the workflow: each landing prints a mark
/// `S6SHELL|mark|<epoch seconds>|<label>` just before its tap, and the frame reader counts the frames after the mark
/// that are blank (97 percent of the pixels or more brighter than 235 of 255, the tester's measure). The landings run
/// as the owner sees the app: no `-uiTesting`, animations on (`-uiTestingTrace` only adds the hidden trace labels).
final class Step6ShellFixTests: XCTestCase {
    var app: XCUIApplication!
    /// The app as the owner sees it, with the trace labels the tests read and nothing kept from an earlier test.
    static let owner = ["-uiTestingTrace", "-uiTestingForgetPlace", "-latestLastVisit", "", "-introDismissed", "YES"]

    override func setUp() {
        continueAfterFailure = true
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication()
    }

    // MARK: Helpers

    private var device: String {
        if let d = ProcessInfo.processInfo.environment["AM_DEVICE"], !d.isEmpty { return d }
        return UIDevice.current.userInterfaceIdiom == .pad ? "ipad" : "iphone"
    }

    private func log(_ name: String, _ text: String) {
        for line in text.split(separator: "\n", omittingEmptySubsequences: false) { print("S6SHELL|\(device)|\(name)|\(line)") }
        let t = XCTAttachment(string: text)
        t.name = "\(device)-S6S-\(name)"
        t.lifetime = .keepAlways
        add(t)
    }

    private func shot(_ name: String) {
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = "\(device)-S6S-\(name)"
        a.lifetime = .keepAlways
        add(a)
    }

    /// The mark the frame reader times a landing from.
    private func mark(_ label: String) {
        print(String(format: "S6SHELL|mark|%.3f|%@-%@", Date().timeIntervalSince1970, device, label))
    }

    private func launch(_ args: [String]) {
        app.terminate()
        app = XCUIApplication()
        app.launchArguments = args
        app.launch()
        XCTAssertTrue(tab("Home").waitForExistence(timeout: 60), "the tabs are up")
    }

    private func tab(_ name: String) -> XCUIElement {
        let inBar = app.tabBars.buttons[name]
        return inBar.exists ? inBar.firstMatch : app.buttons[name].firstMatch
    }

    /// Measurements that assert nothing run only when asked: `TEST_RUNNER_AM_DIAG=1` (as in Step4ShellFixTests).
    private func diagnosticsOnly() throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["AM_DIAG"] == "1", "diagnostics: run with TEST_RUNNER_AM_DIAG=1")
    }

    private var readerUp: XCUIElement { app.staticTexts["reader-trace"].firstMatch }

    /// Back, shown again with a small pull if the landing's scroll hid the bars.
    private func back() -> Bool {
        let b = app.readerLogo
        for _ in 0..<4 where !(b.exists && b.isHittable) {
            app.webViews.firstMatch.swipeDown(velocity: .slow)
            sleep(1)
        }
        guard b.exists && b.isHittable else { return false }
        app.readerSwipeBack()
        return true
    }

    /// Search, the word, Return, then the first result line tapped after a mark. Returns whether the reader came.
    private func landFromSearch(_ word: String, label: String) -> Bool {
        app.buttons["Search"].firstMatch.tap()
        let field = app.textFields["search-field"].firstMatch
        guard field.waitForExistence(timeout: 10) else { XCTFail("the search field"); return false }
        // The last query stays in the field (the app keeps it): Clear first.
        let clear = app.buttons["Clear"].firstMatch
        if clear.exists && clear.isHittable { clear.tap(); sleep(1) }
        field.tap()
        field.typeText(word + "\n")
        let row = app.buttons["search-row"].firstMatch
        guard row.waitForExistence(timeout: 15) else { XCTFail("a result line for \(word)"); return false }
        sleep(2)
        mark(label)
        row.tap()
        let up = screenUp.waitForExistence(timeout: 30)
        sleep(4)
        return up
    }

    /// The reader's or an experiment's trace label: a screen opened from the result is up.
    private var screenUp: XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "identifier == 'reader-trace' OR identifier == 'experiment-trace'")).firstMatch
    }

    /// Back in the reader, Close in an experiment.
    private func leave() -> Bool {
        if app.staticTexts["experiment-trace"].firstMatch.exists {
            let c = app.buttons["Close"].firstMatch
            guard c.waitForExistence(timeout: 3), c.isHittable else { return false }
            c.tap()
            return true
        }
        return back()
    }

    // MARK: F1: a search result's reader comes over the search, with no blank screen between

    /// Four landings as the owner makes them (toddler, personhood, slow outer loop in essays; thermostat in the experiment
    /// Where the Light Begins), each over a tab; after each, Back or Close shows the search again and Done closes it. The frame reader judges the marks
    /// `f1-after-*`: at most one blank frame in a row.
    func testF1OwnerSearchLandingsOnVideo() {
        // On the iPad the owner's mode (Home's motions running) made XCUITest's queries time out (run 49796561332, 913 s):
        // there `-uiTesting` stops Home's motions after 8 s; the system's own animations (the sheet, the cover) stay on.
        launch(UIDevice.current.userInterfaceIdiom == .pad ? ["-uiTesting"] + Self.owner : Self.owner)
        var lines: [String] = []
        for (i, c) in [("toddler", "Gallery"), ("personhood", "Experiments"), ("slow outer loop", "Latest"), ("thermostat", "Gallery")].enumerated() {
            tab(c.1).tap()
            sleep(3)
            // The experiment's page loads white under its bar after the cover is up (A14, the experiment's own load), so
            // the frame gate judges the three essays; the experiment's frames are printed for the record.
            let label = (c.0 == "thermostat" ? "f1-exp-\(i)-" : "f1-after-\(i)-") + c.0.replacingOccurrences(of: " ", with: "-")
            let up = landFromSearch(c.0, label: label)
            XCTAssertTrue(up, "the reader (or for thermostat the experiment) opens for \(c.0)")
            shot(label + "-landed")
            mark("f1-back-\(i)")
            let wentBack = up && leave()
            // Back over the search: the screen goes, and the search with its results is there at once.
            let readerGone = wentBack && waitGone(screenUp, 6)
            let field = app.textFields["search-field"].firstMatch
            let searchThere = field.waitForExistence(timeout: 4) && field.isHittable
            let rowThere = app.buttons["search-row"].firstMatch.exists
            sleep(1)
            shot(label + "-after-back")
            lines.append("\(label): reader \(up ? "opened" : "NOT OPENED"); Back \(wentBack ? "pressed" : "NOT REACHED"); reader gone \(readerGone); search field hittable \(searchThere); results still there \(rowThere)")
            XCTAssertTrue(searchThere && rowThere, "Back from a result shows the search and its results")
            let done = app.buttons["Close search"].firstMatch
            if done.exists && done.isHittable { done.tap() }
            XCTAssertTrue(tab(c.1).waitForExistence(timeout: 6), "Done closes the search")
            sleep(2)
        }
        // The same essay from Latest, for comparison (the testers saw no gap there).
        tab("Latest").tap()
        sleep(3)
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Who Learns Faster")).firstMatch
        if row.waitForExistence(timeout: 8) {
            if !row.isHittable { app.swipeUp(velocity: .slow) }
            mark("latest-toddler")
            row.tap()
            lines.append("latest-toddler: reader \(readerUp.waitForExistence(timeout: 30) ? "opened" : "NOT OPENED")")
            sleep(4)
            _ = back()
            sleep(2)
        }
        log("F1-owner", lines.joined(separator: "\n"))
    }

    /// The step 4 way (`-uiTestingOld F1S`: the sheet goes first, then the reader over the tab), recorded in the same
    /// video for a before-and-after. Asserts nothing but that the reader opens.
    func testF1OwnerSearchLandingBefore() throws {
        try diagnosticsOnly()
        launch(Self.owner + ["-uiTestingOld", "F1S"])
        tab("Gallery").tap()
        sleep(3)
        let up = landFromSearch("toddler", label: "f1-before-0-toddler")
        XCTAssertTrue(up, "the reader opens")
        _ = back()
        sleep(3)
        let done = app.buttons["Close search"].firstMatch
        if done.exists && done.isHittable { done.tap() }
    }

    /// A link from a reader over the search to a tab closes the reader and the search, then shows the tab; a new
    /// reader opened later from Latest comes over the tab (the presenter is chosen again).
    func testF1ReaderOverSearchThenLatest() {
        launch(Self.owner)
        let up = landFromSearch("toddler", label: "f1-flow-toddler")
        XCTAssertTrue(up, "the reader opens over the search")
        XCTAssertTrue(back(), "Back")
        let done = app.buttons["Close search"].firstMatch
        XCTAssertTrue(done.waitForExistence(timeout: 5), "the search is there after Back")
        done.tap()
        sleep(2)
        tab("Latest").tap()
        sleep(2)
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Artificial Minds and the Law")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 8), "the law essay in Latest")
        row.tap()
        let again = readerUp.waitForExistence(timeout: 30)
        sleep(2)
        shot("F1-flow-latest-reader")
        XCTAssertTrue(again, "a reader from Latest opens after one over the search was closed")
        XCTAssertTrue(back(), "Back")
        XCTAssertTrue(tab("Latest").waitForExistence(timeout: 6) && waitGone(readerUp, 6), "Back from it shows Latest")
        log("F1-flow", "reader over search, Back, Done, then Latest's reader: \(again ? "opened" : "NOT OPENED")")
    }

    private func waitGone(_ e: XCUIElement, _ seconds: Double) -> Bool {
        let t0 = Date()
        while Date().timeIntervalSince(t0) < seconds { if !e.exists { return true }; usleep(250_000) }
        return !e.exists
    }

    // MARK: F3 (iPads): a cut that begins while the app runs

    /// `-uiTestingCutAt 30 -uiTestingCutFor 45`: from 30 s after launch every request fails as with no connection, the
    /// system's path still up (the testers' pf and hosts cut). Before the cut no line; during it, the first request that
    /// fails (the viewer's large picture, which a fresh folder does not hold) puts "No connection. What is kept still
    /// opens." on the tabs; once the cut ends, the first answer of the site takes it away.
    func testF3CutMidSessionShowsTheLine() {
        let line = app.staticTexts["No connection. What is kept still opens."].firstMatch
        launch(["-uiTesting", "-latestLastVisit", "", "-introDismissed", "YES", "-uiTestingFreshFolder",
                "-uiTestingCutAt", "30", "-uiTestingCutFor", "45"])
        let t0 = Date()
        var lines: [String] = []
        sleep(8)
        let before = line.exists
        lines.append(String(format: "%.1f s, before the cut: line %@", Date().timeIntervalSince(t0), before ? "SHOWN" : "not shown"))
        XCTAssertFalse(before, "no line while the site answers")
        while Date().timeIntervalSince(t0) < 33 { sleep(1) }
        tab("Gallery").tap()
        sleep(2)
        let today = app.buttons["gallery-today"].firstMatch
        XCTAssertTrue(today.waitForExistence(timeout: 10), "today's picture in the gallery")
        today.tap()
        let tOpen = Date().timeIntervalSince(t0)
        sleep(4)
        shot("F3-cut-viewer")
        let close = app.descendants(matching: .any)["viewer-close"].firstMatch
        if close.exists { close.tap() } else { app.buttons["Close"].firstMatch.tap() }
        let shown = line.waitForExistence(timeout: 10)
        let tShown = Date().timeIntervalSince(t0)
        shot("F3-cut-gallery")
        lines.append(String(format: "viewer opened at %.1f s (cut from 30 s); line on the Gallery tab: %@ at %.1f s", tOpen, shown ? "yes" : "NO", tShown))
        XCTAssertTrue(shown, "the first failed request puts the line up")
        tab("Latest").tap()
        sleep(2)
        let onLatest = line.exists
        shot("F3-cut-latest")
        lines.append("line on Latest during the cut: \(onLatest)")
        XCTAssertTrue(onLatest, "the line on the other tabs too")
        // The cut ends at 75 s; the site's next answer (the app's probe, every 5 s growing) takes the line away.
        var tGone = -1.0
        while Date().timeIntervalSince(t0) < 140 {
            if Date().timeIntervalSince(t0) > 75 && !line.exists { tGone = Date().timeIntervalSince(t0); break }
            sleep(2)
        }
        shot("F3-after-cut")
        lines.append(String(format: "line gone after the cut (ended at 75 s): %@", tGone > 0 ? String(format: "at %.1f s", tGone) : "NO"))
        XCTAssertGreaterThan(tGone, 0, "the line goes once the site answers again")
        let trace = app.staticTexts["app-trace"].firstMatch
        log("F3-cut", lines.joined(separator: "\n") + "\n" + (trace.exists ? trace.label.split(separator: "\n").filter { $0.contains("answer") || $0.contains("offline") }.suffix(12).joined(separator: "\n") : ""))
    }

    // MARK: A28: where Home's first card starts at AX5 (a measure for the owner, nothing asserted)

    /// Home on the SE at AX5 with a Continue reading strip: the first card's top, in screens, with the introduction shown
    /// and closed, and with the strip as it ships and capped at XXXL (`-uiTestingA28CapContinue`, an option only).
    func testA28FirstCardAtAX5() throws {
        try diagnosticsOnly()
        // A place in an essay, so Continue reading shows.
        launch(["-uiTesting", "-latestLastVisit", "", "-introDismissed", "YES", "-uiTestingRestore"])
        tab("Latest").tap()
        sleep(2)
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Who Learns Faster")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 8))
        row.tap()
        XCTAssertTrue(app.staticTexts["reader-trace"].firstMatch.waitForExistence(timeout: 30))
        sleep(4)
        for _ in 0..<4 { app.webViews.firstMatch.swipeUp(velocity: .slow) }
        sleep(2)
        _ = back()
        sleep(2)
        var lines: [String] = []
        for intro in ["NO", "YES"] {
            for cap in [false, true] {
                launch(["-uiTesting", "-latestLastVisit", "", "-introDismissed", intro, "-uiTestingRestore",
                        "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"] + (cap ? ["-uiTestingA28CapContinue"] : []))
                tab("Home").tap()
                sleep(3)
                let h = app.windows.firstMatch.frame.height
                let b1 = app.descendants(matching: .any)["band-1"].firstMatch
                let cont = app.buttons.matching(NSPredicate(format: "label BEGINSWITH[c] %@", "Continue reading")).firstMatch
                let name = "A28-intro-\(intro == "NO" ? "shown" : "closed")-continue-\(cap ? "capped-XXXL" : "as-shipped")"
                shot(name)
                lines.append(String(format: "%@: first card top %.0f pt = %.2f screens down (window %.0f); Continue reading %@",
                                    name, b1.exists ? b1.frame.minY : -1, b1.exists ? b1.frame.minY / h : -1, h,
                                    cont.exists ? String(format: "%.0f pt tall", cont.frame.height) : "not found"))
            }
        }
        log("A28", lines.joined(separator: "\n"))
    }
}
