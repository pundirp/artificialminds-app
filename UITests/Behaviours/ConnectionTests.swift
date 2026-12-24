import XCTest

final class ConnectionTests: FingerCase {
    /// With no connection every tab says so, and "Keep for offline" leads to that part of Settings. At the largest text
    /// that part stands far down the list on both devices, so it shows only when the app goes there.
    func testTheOfflineNoticeLeadsToKeepForOffline() {
        launch(textSize: "AccessibilityXXXL")
        for name in Self.tabs {
            goTo(name)
            let line = inFront(app.staticTexts.matching(identifier: "offline-line"))
            appears(line, "the line that says there is no connection, on \(name)")
            XCTAssertEqual(line.label, "No connection. What is kept still opens.")
            let f = atRest(line)
            XCTAssertTrue(window.contains(f) && f.height > 10, "the line can be read on \(name), at \(f)")
        }
        goTo("Home")
        let keep = inFront(app.buttons.matching(identifier: "offline-keep"))
        bring(keep, "Keep for offline in the notice")
        tap(keep, "Keep for offline in the notice")
        appears(any("settings-title"), "Settings")
        let heading = any("settings-offline"), list = settingsList
        stays("Settings shows its part about keeping for offline") { heading.exists && list.contains(heading.frame) }
    }

    /// A page whose files do not come says so, and Try again asks for it again. Each try takes 20 seconds to fail, so that
    /// the new wait can be seen.
    func testAPageThatDoesNotLoadSaysSoAndTriesAgain() {
        launch(.fresh, ["-uiTestingNetSlow", "-uiTestingNetFail", "-uiTestingLateAddress", Self.site + "A-Salon-of-Witnesses/how-attention-works-in-a-transformer.html"])
        let line = app.staticTexts["This needs a connection."].firstMatch, again = app.buttons["Try again"].firstMatch
        appears(line, "the words that say the page did not come", within: 45)
        XCTAssertTrue(readable.contains(atRest(line)), "the words stand on the screen, at \(line.frame)")
        ToolWaits.off()                      // else the tool waits for the spinner to end, which is when the words come back
        tap(again, "Try again")
        goes(line, "the words, after Try again", within: 5)
        XCTAssertFalse(again.exists, "and the app is asking again, with nothing left to press")
    }
}
