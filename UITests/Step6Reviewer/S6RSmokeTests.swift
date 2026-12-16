import XCTest

/// Step 6 reviewer, run 1: the smoke run on the Release build. Launch as a reviewer would (no argument), three labelled
/// pictures and a census of the accessibility tree; then a launch with test switches, which a Release build must ignore.
final class S6RSmokeTests: S6RBase {
    func testSmokeThreeShots() {
        let s = launchToHome()
        shot("release-launch-home")
        pause(3)
        shot("release-launch-plus-3s")
        treeCheck("home-no-args")
        screenTexts("home-no-args")
        app.terminate()
        pause(2)
        launchToHome(["-uiTesting", "-uiTestingTrace", "-uiTestingOffline", "-uiTestingFirstLaunch"], label: "with-test-args")
        pause(3)
        shot("release-launch-with-test-args")
        treeCheck("home-test-args")
        let line = text(containing: "No connection").exists
        say("evidence home after \(s) s; with -uiTestingOffline online the No connection line shows: \(line)")
    }
}
