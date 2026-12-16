import XCTest

/// Step 6 reviewer: the notes' step 4 and the offline checks.
/// "4. Offline: Settings > Keep for offline > Keep on both rows. When "On this device now" has grown, turn on Airplane
/// Mode and open Home, Gallery, an essay and Search."
/// S6RKeepTests runs online (Keep); S6ROfflineKeptTests runs right after it with the site cut on the runner, on the
/// same install; S6ROfflineFirstTests runs on a freshly erased simulator with the site cut before the first launch.
final class S6RKeepTests: S6RNav {
    func testKeepBothRows() {
        launchClean()
        guard openSettings() else { return }
        let size = app.staticTexts["kept-size"].firstMatch
        say("n4: before Keep: '\(size.exists ? size.label : "no kept-size")'")
        shot("n4-settings-before-keep"); screenTexts("n4-before")
        let keeps = app.buttons.matching(NSPredicate(format: "label == 'Keep'"))
        say("n4: Keep buttons on screen: \(keeps.count) (the notes ask for Keep on both rows)")
        say("n4: essays row says kept already: \(app.staticTexts["keep-carried"].exists) '\(app.staticTexts["keep-carried"].exists ? app.staticTexts["keep-carried"].label : "")'")
        var n = 0
        while keeps.firstMatch.exists && n < 2 {
            keeps.firstMatch.tap(); n += 1; pause(2); shot("n4-after-keep-\(n)")
            say("n4: tapped Keep \(n); progress '\(app.staticTexts["keep-progress"].exists ? app.staticTexts["keep-progress"].label : "-")'")
        }
        let t0 = Date()
        var last = ""
        while Date().timeIntervalSince(t0) < 300 {
            let p = app.staticTexts["keep-progress"].firstMatch
            let now = p.exists ? p.label : "done"
            if now != last { say(String(format: "n4: %.0f s: %@", Date().timeIntervalSince(t0), now)); last = now }
            if !p.exists && app.buttons["Remove"].exists { break }
            pause(5)
        }
        pause(2)
        say("n4: after Keep: '\(size.exists ? size.label : "no kept-size")', Remove buttons \(app.buttons.matching(NSPredicate(format: "label == 'Remove'")).count)")
        shot("n4-settings-after-keep"); screenTexts("n4-after")
        closeSettings()
    }
}

final class S6ROfflineKeptTests: S6RNav {
    /// The same install, the site now cut: Home, Gallery (a picture full size), an essay and Search.
    func testOfflineAfterKeep() {
        launchClean("offline launch")
        for s in [0, 3, 8] { if s > 0 { pause(s == 3 ? 3 : 5) }; shot("o4-home-\(s)s") }
        say("o4: 'No connection' line on Home: \(text(containing: "No connection").exists)")
        screenTexts("o4-home", limit: 25)
        if tab("Gallery") {
            shot("o4-gallery")
            if tapIfThere(app.descendants(matching: .any)["gallery-today"].firstMatch, "o4 today") {
                pause(4); shot("o4-viewer")
                say("o4: picture failed mark \(app.descendants(matching: .any)["picture-failed"].exists), status '\(app.staticTexts["viewer-status"].exists ? app.staticTexts["viewer-status"].label : "-")'")
                for i in 1...2 { app.windows.firstMatch.swipeLeft(); pause(2); shot("o4-viewer-next-\(i)") }
                let pic = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'viewer-picture-'")).firstMatch
                if pic.exists { pic.doubleTap(); pause(1.5); shot("o4-viewer-zoomed") ; pic.doubleTap() }
                _ = tapIfThere(app.buttons["viewer-close"].firstMatch, "o4 close")
            }
        }
        if openFromLatest("Artificial Minds and the Law") { waitReader("o4 law"); pause(2); shot("o4-essay"); readerBack("o4") }
        let n = search("thermostat"); shot("o4-search")
        if n > 0 { app.buttons.matching(identifier: "search-row").firstMatch.tap(); waitReader("o4 search result"); pause(2); shot("o4-search-landing"); readerBack("o4") }
        closeSearch()
        if openSettings() { shot("o4-settings-offline"); screenTexts("o4-settings"); closeSettings() }
    }
}

final class S6ROfflineFirstTests: S6RNav {
    /// A fresh install whose first launch has no way to the site ("the app is usable with no network at first launch").
    func testFirstLaunchWithoutTheSite() {
        app.launchArguments = []
        let t0 = Date()
        app.launch()
        for s in 0..<6 { shot(String(format: "o0-first-launch-%02ds", s)); pause(0.7) }
        let home = band(1).waitForExistence(timeout: 60)
        say("o0: Home band-1 \(home) after \(String(format: "%.1f", Date().timeIntervalSince(t0))) s; 'first visit' line \(text(containing: "first visit").exists); 'No connection' line \(text(containing: "No connection").exists)")
        shot("o0-home"); screenTexts("o0-home", limit: 25)
        swipeUp(4); shot("o0-home-lower"); swipeDown(6)
        closeIntro()
        if openFromLatest("Who Learns Faster") { waitReader("o0 toddler"); pause(2); shot("o0-essay"); swipeUp(4); shot("o0-essay-lower"); readerBack("o0") }
        if openFromLatest("Artificial Minds and the Law") { waitReader("o0 law"); pause(2); shot("o0-law"); readerBack("o0") }
        if tab("Gallery") {
            pause(2); shot("o0-gallery"); swipeUp(2); shot("o0-gallery-lower"); swipeDown(3)
            if tapIfThere(app.descendants(matching: .any)["gallery-today"].firstMatch, "o0 today") {
                pause(5); shot("o0-viewer")
                say("o0: picture failed mark \(app.descendants(matching: .any)["picture-failed"].exists), status '\(app.staticTexts["viewer-status"].exists ? app.staticTexts["viewer-status"].label : "-")'")
                screenTexts("o0-viewer", limit: 20)
                app.windows.firstMatch.swipeLeft(); pause(3); shot("o0-viewer-next")
                _ = tapIfThere(app.buttons["viewer-close"].firstMatch, "o0 close")
            }
        }
        if tab("Experiments") {
            shot("o0-experiments")
            let r = app.buttons.matching(NSPredicate(format: "label BEGINSWITH '1.'")).firstMatch
            if r.exists { r.tap(); pause(6); shot("o0-experiment"); _ = tapIfThere(button("Close"), "o0 experiment close") }
        }
        let n = search("law"); shot("o0-search-law")
        if n > 0 { app.buttons.matching(identifier: "search-row").firstMatch.tap(); waitReader("o0 search result"); pause(2); shot("o0-search-landing"); readerBack("o0") }
        closeSearch()
        if openSettings() {
            shot("o0-settings"); screenTexts("o0-settings")
            let pp = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Privacy'")).firstMatch
            if !pp.isHittable { swipeUp(2) }
            if tapIfThere(pp, "o0 privacy") { waitReader("o0 privacy"); pause(1.5); shot("o0-privacy"); readerBack("o0") }
            if app.buttons["Done"].exists { closeSettings() }
        }
        _ = tab("Home"); shot("o0-end")
    }
}
