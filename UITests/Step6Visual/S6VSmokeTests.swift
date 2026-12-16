import XCTest

/// Step 6 visual, run 1: the smoke run. A few labelled pictures and the frames of what is on the screen, to prove the
/// loop (build, test, pictures, log) on each device before the long walks.
final class S6VSmokeTests: S6VBase {
    func testSmoke() {
        app.launchArguments += ["-uiTesting", "-uiTestingForgetPlace", "-latestLastVisit", "", "-introDismissed", "NO"]
        let t0 = Date()
        app.launch()
        let up = tab("Home").waitForExistence(timeout: 60)
        say("launched in \(String(format: "%.2f", Date().timeIntervalSince(t0))) s, Home tab \(up), idiom pad \(isPad)")
        sleep(3)
        look("home-top")
        let b1 = any("band-1")
        if b1.exists { b1.tap(); sleep(2); look("home-band-1-open") } else { say("no band-1") }
        let g = tab("Gallery")
        if g.exists { g.tap(); sleep(3); look("gallery-top") }
        let s = app.buttons["Settings"].firstMatch
        if s.exists { s.tap(); sleep(2); look("settings-top") }
        say("evidence buttons=\(app.buttons.count) staticTexts=\(app.staticTexts.count)")
    }
}
