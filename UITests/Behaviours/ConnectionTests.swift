import XCTest

final class ConnectionTests: FingerCase {
    /// With no connection every tab says so, and "Keep for offline" leads to that part of Settings.
    func testTheOfflineNoticeLeadsToKeepForOffline() {
        launch()
        for name in Self.tabs {
            goTo(name)
            let line = inFront(app.staticTexts.matching(identifier: "offline-line"))
            appears(line, "the line that says there is no connection, on \(name)")
            XCTAssertEqual(line.label, "No connection. What is kept still opens.")
            let f = atRest(line)
            XCTAssertTrue(window.contains(f) && f.height > 10, "the line can be read on \(name), at \(f)")
        }
        goTo("Home")
        tap(inFront(app.buttons.matching(identifier: "offline-keep")), "Keep for offline in the notice")
        appears(any("settings-title"), "Settings")
        let heading = any("settings-offline"), list = settingsList
        until("Settings shows its part about keeping for offline") { heading.exists && list.contains(heading.frame) }
    }

    /// A page whose files do not come says so, and Try again asks for it again.
    func testAPageThatDoesNotLoadSaysSoAndTriesAgain() {
        launch(.fresh, ["-uiTestingNetFail", "-uiTestingLateAddress", Self.site + "A-Salon-of-Witnesses/how-attention-works-in-a-transformer.html"])
        let line = app.staticTexts["This needs a connection."].firstMatch, again = app.buttons["Try again"].firstMatch
        appears(line, "the words that say the page did not come", within: 30)
        XCTAssertTrue(readable.contains(atRest(line)), "the words stand on the screen, at \(line.frame)")
        tap(again, "Try again")
        goes(line, "the words, after Try again", within: 4)
        appears(line, "the words again, as the page fails a second time", within: 25)
    }
}
