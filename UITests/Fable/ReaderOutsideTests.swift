import XCTest

/// Task fix-reader2-1222-f7, 22 December 2026: an address from outside is never lost, whatever the screen brought back
/// at launch is doing when it comes. Lines starting "RL|" carry what was seen.
final class ReaderOutsideTests: XCTestCase {
    private var app: XCUIApplication!
    private let base = ["-uiTesting", "-uiTestingOffline", "-latestLastVisit", "", "-introDismissed", "YES", "-uiTestingRestore"]
    private let chapter = "https://artificial-minds.org/artificial-mind-of-your-own/a-talking-machine-of-your-own.html#ch2"

    override func setUp() {
        continueAfterFailure = true
        XCUIDevice.shared.orientation = .portrait
    }

    private func start(_ args: [String]) {
        app = XCUIApplication()
        app.launchArguments = args
        app.launch()
    }

    private func shot(_ name: String) {
        let a = XCTAttachment(screenshot: app.screenshot())
        a.name = "rl-" + name
        a.lifetime = .keepAlways
        add(a)
    }

    private var back: XCUIElement { app.buttons["Back"].firstMatch }

    /// A screen is up at a quit: opened by an address, so no list has to be scrolled.
    private func leaveOpen(_ page: String) -> Bool {
        start(base + ["-uiTestingForgetPlace", "-uiTestingLateAddress", "https://artificial-minds.org/" + page])
        let up = app.webViews.staticTexts.firstMatch.waitForExistence(timeout: 60)
        sleep(3)
        app.terminate()
        sleep(1)
        return up
    }

    private let essay = "folding-a-protein-folding-a-shirt/folding-a-protein-folding-a-shirt.html"
    private let experiment = "can-artificial-minds-feel/c09-stitched-movie.html"

    /// The kept screen comes back `lead` seconds before the address, so the address meets its cover on the way up.
    /// `force`: covers five times slower, the main thread held, or both, as on a phone that is short of time.
    private func address(over page: String, lead: Double, _ force: [String] = [], old: Bool = false) {
        let what = "\((page as NSString).lastPathComponent) lead \(lead) \(force.last ?? "plain") old \(old)"
        guard leaveOpen(page) else { return XCTFail("nothing to leave open: \(what)") }
        start(base + ["-uiTestingReopenPause", String(4 - lead), "-uiTestingLateAddress", chapter]
              + (old ? ["-uiTestingOld", "F7R"] : []) + force)
        let heading = app.webViews.staticTexts.matching(NSPredicate(format: "label CONTAINS 'How does it learn'")).firstMatch
        let opened = heading.waitForExistence(timeout: old ? 20 : 40)
        sleep(2)
        shot(what.replacingOccurrences(of: ".html", with: "").replacingOccurrences(of: " ", with: "-"))
        let there = back.exists
        if there { back.tap() }
        let gone = back.waitForNonExistence(timeout: 12) && !app.buttons["Close"].firstMatch.exists
        let kept = app.staticTexts["app-trace-return"].firstMatch
        print("RL|\(what): opened \(opened) back \(there) then the tabs \(gone); " + (kept.exists ? kept.label.replacingOccurrences(of: "\n", with: " ; ") : "none"))
        app.terminate()
        if old { return }
        XCTAssertTrue(opened, "the address opens its chapter: \(what)")
        XCTAssertTrue(gone, "one Back returns to the tabs: \(what)")
    }

    private let covers = ["-uiTestingForce", "SLOWCOVERS"], busy = ["-uiTestingForce", "BUSY"], both = ["-uiTestingForce", "SLOWCOVERS,BUSY"]

    func testAddressWhileTheKeptEssayIsComingUp() {
        address(over: essay, lead: 0.03)
        address(over: essay, lead: 0.35, both)
        address(over: essay, lead: 3.4, both)
    }

    func testAddressWhileTheKeptExperimentIsComingUp() {
        address(over: experiment, lead: 0.35, both)
        address(over: experiment, lead: 3.4, both)
    }

    /// The way before the fix, recorded and not judged (TEST_RUNNER_AM_DIAG=1).
    func testAddressBefore() throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["AM_DIAG"] == "1", "diagnostics")
        for force in [busy, both] {
            for lead in [0.35, 1.2, 3.4] { address(over: essay, lead: lead, force, old: true) }
        }
    }

    /// Every file of the page fails: the reader says so, and Try again asks again.
    func testFailedLoadSaysSo() {
        start(["-uiTesting", "-latestLastVisit", "", "-introDismissed", "YES", "-uiTestingForgetPlace", "-uiTestingNetFail",
               "-uiTestingLateAddress", "https://artificial-minds.org/A-Salon-of-Witnesses/how-attention-works-in-a-transformer.html"])
        let line = app.staticTexts["This did not load."].firstMatch
        let began = Date()
        let shown = line.waitForExistence(timeout: 40)
        print(String(format: "RL|failed line %@ after %.1f s", shown ? "shown" : "missing", Date().timeIntervalSince(began)))
        shot("failed")
        let t = app.staticTexts["reader-trace"].firstMatch
        print("RL|failed trace: " + (t.exists ? String(t.label.prefix(1500)).replacingOccurrences(of: "\n", with: " ; ") : "no reader"))
        XCTAssertTrue(shown)
        let again = app.buttons["Try again"].firstMatch
        XCTAssertTrue(again.exists && again.isHittable, "Try again can be pressed")
        guard again.exists else { return }
        again.tap()
        XCTAssertTrue(line.waitForNonExistence(timeout: 3), "the wait starts again")
        XCTAssertTrue(line.waitForExistence(timeout: 20), "and ends the same way")
    }

    /// The row the older test taps, where it is and what the tap did (diagnosis of testReaderFailed on the Duo).
    func testDiagnoseLatestTap() {
        start(["-uiTesting", "-latestLastVisit", "", "-introDismissed", "YES", "-uiTestingNetFail"])
        let latest = app.tabBars.buttons["Latest"].exists ? app.tabBars.buttons["Latest"].firstMatch : app.buttons["Latest"].firstMatch
        XCTAssertTrue(latest.waitForExistence(timeout: 60))
        latest.tap()
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "How Attention Works")).firstMatch
        if !row.waitForExistence(timeout: 6) || !row.isHittable {
            for _ in 0..<10 where !(row.exists && row.isHittable) { app.swipeUp(velocity: .slow) }
        }
        print("RL|row \(row.frame) hittable \(row.isHittable) tab \(latest.frame) window \(app.windows.firstMatch.frame)")
        row.tap()
        sleep(1)
        shot("tap-1s")
        sleep(8)
        shot("tap-9s")
        let t = app.staticTexts["reader-trace"].firstMatch
        print("RL|after the tap: line \(app.staticTexts["This did not load."].exists) back \(back.exists) " + (t.exists ? String(t.label.prefix(1500)).replacingOccurrences(of: "\n", with: " ; ") : "no reader"))
    }
}
