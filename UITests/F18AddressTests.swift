import XCTest
import UIKit

/// fix/f18-address: an address from outside wins over the essay left open at the last quit, in each order iOS may hand
/// the two over. The cold start itself is Step4ShellFixTests.testF18AddressForgetsTheScreenLeftOpen; these two force
/// the other orders on any simulator: `-uiTestingReopenPause 8` holds the kept essay back 8 s after the tabs are ready,
/// so a cold start's address comes inside the pause; `-uiTestingLateAddress` hands the running app an address after the
/// kept essay is back. The `...Before` tests run the same steps with
/// `-uiTestingOld F18R` (the app before this fix), record what they see and assert nothing (TEST_RUNNER_AM_DIAG=1).
/// The addresses go to the app under test as launch input; the site's root routes to the Home tab and the chapter
/// address to the bundled essay, and visit counting is off in every simulator build.
final class F18AddressTests: XCTestCase {
    var app: XCUIApplication!
    static let base = ["-uiTesting", "-latestLastVisit", "", "-introDismissed", "YES", "-uiTestingRestore"]

    override func setUp() {
        continueAfterFailure = true
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication()
    }

    private var device: String {
        if let d = ProcessInfo.processInfo.environment["AM_DEVICE"], !d.isEmpty { return d }
        return UIDevice.current.userInterfaceIdiom == .pad ? "ipad" : "iphone"
    }

    private func log(_ name: String, _ text: String) {
        for line in text.split(separator: "\n", omittingEmptySubsequences: false) { print("F18ADDR|\(device)|\(name)|\(line)") }
        let t = XCTAttachment(string: text)
        t.name = "\(device)-F18A-\(name)"
        t.lifetime = .keepAlways
        add(t)
    }

    private func shot(_ name: String) {
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = "\(device)-F18A-\(name)"
        a.lifetime = .keepAlways
        add(a)
    }

    private func diagnosticsOnly() throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["AM_DIAG"] == "1", "diagnostics: run with TEST_RUNNER_AM_DIAG=1")
    }

    private func tab(_ name: String) -> XCUIElement {
        let inBar = app.tabBars.buttons[name]
        return inBar.exists ? inBar.firstMatch : app.buttons[name].firstMatch
    }

    private var back: XCUIElement { app.readerLogo }

    private func openFromLatest(_ title: String) -> Bool {
        tab("Latest").tap(); sleep(1); tab("Latest").tap(); sleep(1)
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", title)).firstMatch
        if !row.waitForExistence(timeout: 6) || !row.isHittable {
            for _ in 0..<12 where !(row.exists && row.isHittable) { app.swipeUp(velocity: .slow) }
        }
        guard row.exists, row.isHittable else { return false }
        row.tap()
        return true
    }

    /// From nothing kept: "Folding a Protein" open, then a quit.
    private func leaveTheEssayOpen() -> Bool {
        app.launchArguments = Self.base + ["-uiTestingForgetPlace"]
        app.launch()
        guard tab("Home").waitForExistence(timeout: 60) else { XCTFail("the tabs are up"); return false }
        guard openFromLatest("Folding a Protein") else { XCTFail("no essay row"); return false }
        guard back.waitForExistence(timeout: 30) else { XCTFail("the reader"); return false }
        sleep(3)
        app.terminate()
        sleep(2)
        return true
    }

    private func start(_ args: [String]) {
        app = XCUIApplication()
        app.launchArguments = args
        app.launch()
    }

    /// A cold start by an address, with the launch arguments given. XCUIApplication.open on a running app quits it and
    /// starts it again (run 50210951373's traces), so each case is a cold start and the pause sets the order.
    private func coldStart(_ args: [String], _ address: String) {
        app = XCUIApplication()
        app.launchArguments = args
        #if AM_ISOLATED_REGRESSION
        XCTFail("Unexpected system handoff in isolated regression")
        #else
        app.open(URL(string: address)!)
        #endif
    }

    private func appTrace() -> String {
        let a = app.staticTexts["app-trace-return"].firstMatch
        return a.exists ? a.label : ""
    }

    // MARK: Order 2: the address comes in the pause before the kept essay returns (the order seen on iOS 27.3)

    #if AM_ISOLATED_REGRESSION
    func testAddressInThePauseWins() throws {
        throw XCTSkip("Isolated simulator excludes system handoffs. Retest separately.")
    }
    #else
    func testAddressInThePauseWins() { addressInThePause(old: false) }
    #endif
    #if AM_ISOLATED_REGRESSION
    func testAddressInThePauseBefore() throws {
        throw XCTSkip("Isolated simulator excludes system handoffs. Retest separately.")
    }
    #else
    func testAddressInThePauseBefore() throws { try diagnosticsOnly(); addressInThePause(old: true) }
    #endif

    private func addressInThePause(old: Bool) {
        let tag = old ? "pause-before" : "pause"
        let extra = old ? ["-uiTestingOld", "F18R"] : []
        guard leaveTheEssayOpen() else { return }
        coldStart(Self.base + ["-uiTestingReopenPause", "8"] + extra, "https://artificial-minds.org/")
        let tabs = tab("Home").waitForExistence(timeout: 40)
        sleep(12)   // past the 8 s pause
        let essayOver = back.exists
        let homeSelected = tab("Home").exists && tab("Home").isSelected
        shot("\(tag)-after-address")
        start(Self.base + extra)
        XCTAssertTrue(tab("Home").waitForExistence(timeout: 40), "the tabs after a quit")
        sleep(4)
        let essayLater = back.exists
        shot("\(tag)-after-quit")
        log(tag, "tabs \(tabs); essay over the address after the pause \(essayOver); Home selected \(homeSelected); " +
            "after a quit: essay \(essayLater)")
        if essayLater { app.readerSwipeBack(); sleep(2) }
        if old { return }
        XCTAssertTrue(tabs, "the tabs come")
        XCTAssertFalse(essayOver, "the address wins over the essay left open")
        XCTAssertTrue(homeSelected, "Home is the tab")
        XCTAssertFalse(essayLater, "a quit after the address does not bring the old essay back")
    }

    // MARK: Order 3: the kept essay is back before the address comes (an address to the running app)

    /// On a cold start the address always came before the kept essay's return, even with no pause (run 50219427907:
    /// the main thread is busy for about 0.25 s after the tabs are ready). So this order happens to a running app, and
    /// XCUIApplication.open quits a running app first; `-uiTestingLateAddress` gives the running app the address 4 s
    /// after launch through the same entry as onOpenURL (AppModel.openFromOutside).
    func testAddressAfterTheEssayCameBack() { addressAfterReturn(old: false) }
    func testAddressAfterTheEssayCameBackBefore() throws { try diagnosticsOnly(); addressAfterReturn(old: true) }

    private func addressAfterReturn(old: Bool) {
        let tag = old ? "after-before" : "after"
        let extra = old ? ["-uiTestingOld", "F18R"] : []
        guard leaveTheEssayOpen() else { return }
        start(Self.base + ["-uiTestingLateAddress",
                           "https://artificial-minds.org/artificial-mind-of-your-own/a-talking-machine-of-your-own.html#ch2"] + extra)
        let returned = back.waitForExistence(timeout: 40)
        let heading = app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'How does it learn'")).firstMatch
        let opened = heading.waitForExistence(timeout: 40)
        sleep(3)
        shot("\(tag)-address-essay")
        if back.exists { app.readerSwipeBack() }
        sleep(3)
        let backAfterOne = back.exists
        shot("\(tag)-after-one-back")
        // Read on the tabs (the label is the root view's, under the reader).
        let t = appTrace()
        let reopenedFirst = t.contains(": reopened")
        let wentFirst = t.contains("goes before the address")
        start(Self.base + extra)
        sleep(8)
        let essayLater = back.exists
        shot("\(tag)-after-quit")
        log(tag, "kept essay came back \(returned); reopened before the address \(reopenedFirst); it went first \(wentFirst); " +
            "address essay shown \(opened); after one Back a screen is still up \(backAfterOne); after a quit: essay \(essayLater)")
        if essayLater { app.readerSwipeBack(); sleep(2) }
        if old { return }
        XCTAssertTrue(returned, "the essay left open comes back first")
        XCTAssertTrue(opened, "the address opens its chapter")
        if !t.isEmpty { XCTAssertTrue(wentFirst, "the trace: the essay brought back went before the address") }
        XCTAssertFalse(backAfterOne, "one Back returns to the tabs: the essay brought back went before the address")
        XCTAssertFalse(essayLater, "a quit on the tabs comes back to the tabs")
    }
}
