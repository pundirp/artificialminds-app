import XCTest

/// Step 6 reviewer, the Release build itself. testA is the reviewer's first two minutes on a fresh install (no notes,
/// no argument), with the tree of every screen read for test labels, traces and debug words. testB launches with
/// every test switch a Debug build knows (never -uiTestingOld, never -flag.) and shows the Release build ignores them.
final class S6RReleaseTests: S6RNav {

    func testA_FirstTwoMinutesNoNotes() {
        let t0 = Date()
        app.launchArguments = []
        app.launch()
        // Every second for the first six: what the reviewer sees first.
        for s in 0..<6 { shot(String(format: "first-launch-%02ds", s)); pause(0.7) }
        let home = band(1).waitForExistence(timeout: 60)
        say("first launch: Home band-1 \(home) after \(String(format: "%.1f", Date().timeIntervalSince(t0))) s")
        shot("home-top")
        treeCheck("home")
        screenTexts("home")
        say("motion band-1 on Home: \(motion(of: band(1), "band-1"))")
        swipeUp(3); shot("home-scrolled"); swipeUp(4); shot("home-bottom"); treeCheck("home-bottom"); swipeDown(8)
        closeIntro()

        if tab("Latest") { shot("latest"); treeCheck("latest"); screenTexts("latest") }
        if tab("Gallery") { shot("gallery"); treeCheck("gallery"); swipeUp(2); shot("gallery-scrolled"); swipeDown(3) }
        if tab("Experiments") { shot("experiments"); treeCheck("experiments"); screenTexts("experiments") }
        _ = tab("Home")

        if openSettings() { shot("settings"); treeCheck("settings"); screenTexts("settings"); swipeUp(2); shot("settings-bottom"); treeCheck("settings-bottom"); closeSettings() }
        if search("toddler") >= 0 { shot("search-toddler"); treeCheck("search")
            let r = app.buttons.matching(identifier: "search-row").firstMatch
            if r.exists { r.tap(); waitReader("search-result"); pause(1); shot("search-result-reader"); treeCheck("reader-from-search"); readerBack() }
            closeSearch()
        }
        if tab("Latest"), let first = Optional(app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Law'")).firstMatch), first.exists {
            first.tap(); waitReader("law"); pause(2); shot("reader-law"); treeCheck("reader")
            if tapIfThere(button("Contents"), "Contents") { pause(1.5); shot("reader-contents"); treeCheck("contents"); swipeDown(1); pause(1) }
            readerBack()
        }
        if tab("Experiments") {
            let rows = app.buttons.matching(NSPredicate(format: "label BEGINSWITH '1.'"))
            if rows.firstMatch.exists { rows.firstMatch.tap(); pause(6); shot("experiment"); treeCheck("experiment")
                let close = app.buttons.matching(NSPredicate(format: "label == 'Back' OR label == 'Close'")).firstMatch
                if close.exists { close.tap(); pause(1.5) }
            } else { say("experiments: no row 1.") }
        }
        if tab("Gallery") {
            if tapIfThere(app.descendants(matching: .any)["gallery-today"].firstMatch, "gallery-today") {
                pause(3); shot("viewer"); treeCheck("viewer")
                _ = tapIfThere(app.buttons["viewer-close"].firstMatch, "viewer-close"); pause(1.5)
            }
        }
        _ = tab("Home")
        say("first two minutes took \(String(format: "%.0f", Date().timeIntervalSince(t0))) s")
    }

    func testB_TestSwitchesIgnored() {
        let args = ["-uiTesting", "-uiTestingTrace", "-uiTestingOffline", "-uiTestingFirstLaunch", "-uiTestingFreshFolder",
                    "-uiTestingForgetPlace", "-uiTestingSiteDown", "-uiTestingNetFail", "-uiTestingNetSlow", "-uiTestingWidgets",
                    "-uiTestingPlainTabs", "-uiTestingPicturesSlow", "-uiTestingKillWebOnce", "-uiTestingRestore"]
        let s = launchToHome(args, label: "launch with every test switch")
        pause(3)
        shot("home-with-switches")
        let hits = treeCheck("home-with-switches")
        say("switches: No connection line \(text(containing: "No connection").exists), first visit line \(text(containing: "first visit").exists), plain-tabs \(app.descendants(matching: .any)["plain-tabs"].exists), widget previews \(app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'widget-'")).count), tree hits \(hits), home after \(s) s")
        if openSettings() { pause(1); shot("settings-with-switches"); treeCheck("settings-with-switches"); closeSettings() }
        let t0 = Date()
        if tab("Latest"), app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Law'")).firstMatch.exists {
            app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Law'")).firstMatch.tap()
            let r = waitReader("law with -uiTestingNetSlow", timeout: 45)
            say("switches: the law essay shown after \(String(format: "%.1f", r)) s from the tap (NetSlow would make it 20 s or more)")
            _ = t0
            shot("reader-with-switches"); treeCheck("reader-with-switches")
            readerBack()
        }
        if tab("Gallery"), tapIfThere(app.descendants(matching: .any)["gallery-today"].firstMatch, "gallery-today") {
            pause(3); shot("viewer-with-switches"); treeCheck("viewer-with-switches")
            _ = tapIfThere(app.buttons["viewer-close"].firstMatch, "viewer-close")
        }
    }
}
