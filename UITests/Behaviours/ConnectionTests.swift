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
            let there = everything().filter { $0.id == "offline-line" && window.intersects($0.frame) }
            XCTAssertTrue(there.count == 1 && there.allSatisfy(\.inList), "one line on \(name), and it scrolls with the list")
        }
        goTo("Home")
        let keep = inFront(app.buttons.matching(identifier: "offline-keep"))
        bring(keep, "Keep for offline in the notice")
        tap(keep, "Keep for offline in the notice")
        appears(any("settings-title"), "Settings")
        let heading = any("settings-offline"), list = settingsList
        until("Settings shows its part about keeping for offline") { heading.exists && list.contains(heading.frame) }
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

    /// With the network up and the site down every tab says so. When the site stops answering while the app runs, the first request that fails
    /// brings the line, and the first answer takes it away. The made-up site is on this machine.
    func testTheLineComesAndGoesWithTheSite() throws {
        let line = inFront(app.staticTexts.matching(identifier: "offline-line"))
        launch(.fresh, ["-uiTestingSiteDown"])
        for name in Self.tabs {
            goTo(name)
            appears(inFront(app.staticTexts.matching(identifier: "offline-line")), "the line on \(name), with the site down")
        }
        launch(.fresh, ["-uiTestingSiteAt", try madeUpSite("AM_KEEP_PORT"), "-uiTestingCutAt", "30", "-uiTestingCutFor", "45", Self.namedPictures])
        let began = Date()
        sleep(5)
        XCTAssertFalse(line.exists, "no line while the site answers")
        until("the site has stopped answering", within: 40) { Date().timeIntervalSince(began) > 32 }
        guard let _ = openAPicture() else { return }
        sleep(3)                             // its large file is asked for, and does not come
        closeThePicture()
        appears(app.staticTexts["offline-line"].firstMatch, "the line, after the first request that failed")
        goTo("Latest")
        appears(inFront(app.staticTexts.matching(identifier: "offline-line")), "the line on another tab too")
        until("the line goes once the site answers again", within: 75) { !app.staticTexts["offline-line"].exists }
        XCTAssertGreaterThan(Date().timeIntervalSince(began), 70, "and not before")
    }

    // MARK: Pages that come late or not at all

    private var opened: String { app.staticTexts.matching(NSPredicate(format: "identifier == 'reader-trace'")).firstMatch.label }
    private var failed: XCUIElement { app.staticTexts.matching(NSPredicate(format: "label IN {'This did not load.', 'This needs a connection.'}")).firstMatch }

    /// Every file of the page takes 20 seconds. A spinner stands in sight the whole time, the words of a failure never come, and the page shows by
    /// itself.
    func testASlowPageShowsByItself() {
        launch(.fresh, ["-uiTestingNetSlow", "-uiTestingLateAddress", Self.site + Essay.attention.path])
        ToolWaits.off()                      // else the tool waits for the spinner to end
        let spinner = app.activityIndicators.firstMatch
        appears(spinner, "the spinner", within: 25)
        XCTAssertTrue(window.contains(spinner.frame), "the spinner stands on the screen, at \(spinner.frame)")
        articleShown("the slow page", within: 110)
        XCTAssertFalse(opened.contains("gave up waiting"), "the app never called the slow page a failure")
        XCTAssertFalse(isInReach(failed), "no words of a failure lie over the page")
    }

    /// A page whose load is lost is asked for again, then moved to a second web view, which shows it with no tap. When none starts, the
    /// words come with Try again, and that shows the page. A spare web view that never answers is not used.
    func testAPageThatNeverStartsIsAskedForAgain() {
        let page = ["-uiTestingLateAddress", Self.site + "privacy/privacy.html"]
        launch(.fresh, ["-uiTestingForce", "SWALLOW2"] + page)
        pageIsUp("the page in the second web view", within: 30)
        let told = opened, again = told.range(of: "asked again"), second = told.range(of: "a second web view")
        XCTAssertTrue(again != nil && second != nil && again!.lowerBound < second!.lowerBound, "asked again, then a second web view")
        XCTAssertFalse(told.contains("gave up waiting"), "with no words of a failure on the way")

        launch(.fresh, ["-uiTestingForce", "SPARESILENT"] + page)
        pageIsUp("the page beside a silent spare", within: Self.patienceAtStart)

        launch(.fresh, ["-uiTestingForce", "NOLOAD"] + page)
        appears(failed, "the words that the page did not come", within: 55)
        XCTAssertTrue(opened.contains("a second web view"), "both ways were tried before")
        ToolWaits.off()
        tap(app.buttons["Try again"].firstMatch, "Try again")
        pageIsUp("the page, after Try again", within: 25)
    }

    /// A page that never says it is drawn ends on the words and Try again within a minute, and its cover never goes. One that draws nothing gets a
    /// push.
    func testAPageThatNeverDrawsEndsOnTryAgain() {
        launch(.fresh, ["-uiTestingForce", "NOPAINT,NOSTART", "-uiTestingLateAddress", Self.site + Essay.searchMe.path])
        until("the page is opening", within: Self.patienceAtStart) { app.readerLogo.exists }
        let began = Date()
        appears(failed, "the words that the page did not come", within: 70)
        XCTAssertLessThan(Date().timeIntervalSince(began), 62, "within a minute")
        XCTAssertTrue(isInReach(app.buttons["Try again"].firstMatch), "Try again can be pressed")
        XCTAssertFalse(opened.contains("cover lifted"), "the cover never went from a page that is not drawn")

        launch(page: "about/about.html", probe: "document.body.style.visibility = 'hidden'; ''", environment: ["AM_STEADY": "5"])
        var told = ""
        until("the app has watched the empty page", within: 45) { told = trace.components(separatedBy: "\n").last { $0.contains("STEADY {") } ?? ""; return !told.isEmpty }
        let said = (try? JSONSerialization.jsonObject(with: Data((told.components(separatedBy: "STEADY ").last ?? "").utf8))) as? [String: Any]
        let went = ((said?["after"] as? [String: Any])?["offset"] as? [Any])?.compactMap { $0 as? Double } ?? []
        XCTAssertGreaterThanOrEqual((went.count > 1 ? went[1] : 0) - (went.first ?? 0), 0.9, "a page with nothing drawn is pushed, so that it draws")
    }

    /// The system ends the page's process, as it does to an app in the background. The page comes back in the same reader, and one step leaves
    /// it.
    func testAPageComesBackWhenItsProcessEnds() {
        launch(.fresh, ["-uiTestingKillWebOnce"])
        openEssay(.law)
        until("the page's process was ended") { opened.contains("killing the page process") || trace.contains("killing the page process") }
        sleep(4)
        until("the page is back with its words", within: 15) { isPage(.law) && look(pagePart).ink > Self.blankInk }
        leaveTheReader()
        XCTAssertTrue(isInReach(app.buttons["latest-" + Essay.law.id].firstMatch), "one step back is the list, with no second copy on the way")
    }
}
