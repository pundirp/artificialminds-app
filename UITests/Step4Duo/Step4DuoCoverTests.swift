import XCTest

/// Step 4 tester "duo": the iPhone Duo's cover display. Each test is run on its own by the workflow, with its own
/// time limit (.github/workflows/step4-duo.yml).
final class Step4DuoCoverTests: Step4DuoBase {

    /// H5-C13: the app turned, the system's own tab view turned, Safari and the home screen turned on the same cover.
    func test01Turning() { turningProof() }

    /// NEW-counter on the Duo: the label must name "iPhone Duo".
    func test02Counter() { counterJourney("duo", full: false) }

    /// NEW-counter: the default launch sends nothing, and Send a message keeps the app in front.
    func test03CounterOff() { counterOff("duo") }

    /// NEW-canon and NT-canon: the book card and its way back; then the same card with the site cut (portraits offline).
    func test04Canon() {
        launch(plainArgs + ["-textStep", "1"])
        canonJourney("duo")
        app.terminate()
        host("net-off")
        launch(plainArgs + ["-textStep", "1"])
        if openFromLatest("The AI-Future Canon") {
            waitShown(); sleep(3)
            if openCanonCard("duo-off") {
                let web = app.webViews.firstMatch
                for k in 1...8 {
                    web.swipeUp(velocity: .slow); sleep(1)
                    if web.staticTexts["The Sage"].exists && web.staticTexts["The Sage"].frame.maxY < app.windows.firstMatch.frame.maxY - 80 { break }
                    if k % 2 == 0 { shot(String(format: "duo-off-scroll%02d", k)) }
                }
                sleep(2); shot("duo-off-verdicts"); modalLook("duo-off-verdicts")
                let c = web.buttons["Close"].firstMatch
                if c.exists { tapCentre(c); sleep(2) }
                shot("duo-off-after-close")
            }
            back()
        }
        host("net-on")
    }

    /// NEW-fig9: Figure 9 at the default size and at the largest (AX5 and the reader's Larger to its end).
    func test05Fig9() {
        fig9("fig9-default", args: plainArgs + ["-textStep", "1"], larger: 0)
        fig9("fig9-largest", args: plainArgs + ["-textStep", "1", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"], larger: 8)
    }

    /// Rows R2-C-01, R2-C-04, R2-C-05, R2-C-07, R2-C-08, R2-C-11, B-05, B-08, B-14, B-26, A22, R2-a-01 on the cover.
    func test06Specifics() {
        launch(plainArgs + ["-textStep", "1"])
        readerChecks("duo")
        viewerChecks("duo")
        searchChecks("duo", landings: true)
        settingsLook("duo")
        experimentChecks("duo", names: ["The Mirror Search", "The Grammar Trap"])
    }

    /// Fresh eyes with the animations running (no -uiTesting), as the owner will see the app: explicit waits only.
    func test07Live() {
        liveJourney("duo-live")
    }

    /// Fresh eyes: every screen on the cover, upright, then turned.
    func test08Tour() {
        launch(["-uiTesting", "-latestLastVisit", "", "-introDismissed", "NO", "-textStep", "1"])
        XCUIDevice.shared.orientation = .portrait
        sleep(2)
        tour("tourP", audits: false)
        audit("tourP-home-audit")
        XCUIDevice.shared.orientation = .landscapeLeft; sleep(3)
        tab("Home").tap(); sleep(2); shot("tourL-home")
        if openFromLatest("Who Killed Aldous Finch") { waitShown(); sleep(2); shot("tourL-reader"); back() }
        XCUIDevice.shared.orientation = .portrait
    }

    /// R2-C-03 / C-18 / A20 / A22 on the cover: Keep both, Remove both, the sizes, then after a relaunch.
    func test09Keep() { keepCheck("duo") }

    /// H5-C04 and H5-C08 on the cover as well.
    func test10Network() { networkChecks("duo", slow: false) }

    /// H5-C13, the system's side alone: Safari (one of the system's own apps) turned on the cover, the site cut.
    func test11Safari() {
        XCUIDevice.shared.orientation = .portrait
        host("net-off")
        safari.launch(); sleep(6)
        controlsNote("safari-start", root: safari)
        turnProbe(safari, "safari")
        safari.terminate()
        host("net-on")
    }

    /// Run 4 found the app not running right after its launch in two tests on the cover: launch it several ways and
    /// note what runs. Last, a control for H5-C04: the first visit with the site reachable.
    func test12Launch() {
        note("launch-orientation-at-start", "device orientation \(XCUIDevice.shared.orientation.rawValue) (1 = portrait)")
        let ways: [(String, [String], Bool)] = [("plain", plainArgs, false), ("plain-text", plainArgs + ["-textStep", "1"], false),
                                                ("tour-args", ["-uiTesting", "-latestLastVisit", "", "-introDismissed", "NO", "-textStep", "1"], false),
                                                ("none", [], false), ("portrait-set-first", plainArgs, true), ("plain-again", plainArgs, false)]
        for (k, a, turn) in ways {
            if turn { XCUIDevice.shared.orientation = .portrait; sleep(1) }
            app.launchArguments = a
            app.launch()
            let t0 = Date()
            let home = app.buttons["Home"].firstMatch.waitForExistence(timeout: 40)
            sleep(3)
            note("launch-\(k)", "Home shown \(home) after \(Date().timeIntervalSince(t0)) s; state \(app.state.rawValue) (4 = foreground)")
            shot("launch-\(k)")
            if app.state == .runningForeground {
                tab("Latest").tap(); sleep(2)
                note("launch-\(k)-latest", "after a tap on Latest: state \(app.state.rawValue)")
            } else {
                host("applog 2m"); host("crash")
            }
            app.terminate(); sleep(2)
        }
        firstVisitOnline("duo")
    }
}
