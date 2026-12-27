import XCTest

final class ConnectionTests: FingerCase {
    /// With no connection every tab says so, and "Keep for offline" leads to that part of Settings. At the largest text
    /// that part stands far down the list on both devices, so it shows only when the app goes there. Settings gives the tab back, and opened by the
    /// Menu it starts at its top. On a phone on its side the notice scrolls away with the list at the usual text too.
    func testTheOfflineNoticeLeadsToKeepForOffline() {
        launch()
        goTo("Latest")
        let again = inFront(app.buttons.matching(identifier: "offline-keep")), title = any("settings-title"), heading = any("keep-gallery")
        let k = atRest(again)
        tap(again, "Keep for offline")
        until("Settings") { heading.exists }
        sleep(2)
        let c = inFront(buttons("Close")).frame
        for n in 0..<5 {
            if n > 0 {
                tap(again, "Keep for offline")
                until("Settings shows that part") { heading.exists && settingsList.contains(heading.frame) }
            }
            tap(inFront(buttons("Close")), "Close in Settings")
            diag("as the test does it, \(n)", c) { !title.exists }
        }
        launch(.fresh, ["-uiTestingForce", "SLOWCOVERS"])
        goTo("Latest")
        ToolWaits.off()
        for pause in [0, 600, 1500, 3000] {
            tap(at: CGPoint(x: k.midX, y: k.midY)); usleep(UInt32(pause * 1000)); tap(at: CGPoint(x: c.midX, y: c.midY))
            diag("slow, \(pause) ms", c, 6) { !title.exists }
        }
        launch(.fresh, ["-uiTestingForce", "SLOWCOVERS,CLOSECURE"])
        goTo("Latest")
        ToolWaits.off()
        for pause in [0, 600, 1500] {
            tap(at: CGPoint(x: k.midX, y: k.midY)); usleep(UInt32(pause * 1000)); tap(at: CGPoint(x: c.midX, y: c.midY))
            diag("slow with the cure, \(pause) ms", c, 8) { !title.exists }
        }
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

    /// With the network up and the site down every tab says so, and an essay still opens. When the site stops answering while the app runs, the first request that fails
    /// brings the line, and the first answer takes it away. The made-up site is on this machine.
    func testTheLineComesAndGoesWithTheSite() throws {
        let line = app.staticTexts["offline-line"].firstMatch
        launch(.fresh, ["-uiTestingSiteDown"])
        for name in Self.tabs {
            goTo(name)
            appears(inFront(app.staticTexts.matching(identifier: "offline-line")), "the line on \(name), with the site down")
        }
        openEssay(.law)
        leaveTheReader()
        launch(.fresh, ["-uiTestingSiteAt", try madeUpSite("AM_KEEP_PORT"), "-uiTestingCutAt", "30", "-uiTestingCutFor", "45", Self.namedPictures])
        let began = Date()
        sleep(5)
        XCTAssertFalse(line.exists, "no line while the site answers")
        until("the site has stopped answering", within: 40) { Date().timeIntervalSince(began) > 32 }
        guard let _ = openAPicture() else { return }
        sleep(3)                             // its large file is asked for, and does not come
        closeThePicture()
        appears(line, "the line, after the first request that failed")
        goTo("Latest")
        appears(inFront(app.staticTexts.matching(identifier: "offline-line")), "the line on another tab too")
        until("the line goes once the site answers again", within: 75) { !line.exists }
        XCTAssertGreaterThan(Date().timeIntervalSince(began), 70, "and not before")
    }

    // MARK: Pages that come late or not at all

    private var opened: String { app.staticTexts.matching(NSPredicate(format: "identifier == 'reader-trace'")).firstMatch.label }
    private var failed: XCUIElement { app.staticTexts.matching(NSPredicate(format: "label IN {'This did not load.', 'This needs a connection.'}")).firstMatch }

    /// Every file of the page takes 20 seconds. A spinner stands in sight the whole time, also after a turn, the words of a failure never come, and
    /// the page shows by itself. Files that fail at once bring the words at once, and again when Try again fails too.
    func testASlowPageShowsByItself() {
        launch(.fresh, ["-uiTestingNetSlow", "-uiTestingLateAddress", Self.site + Essay.attention.path])
        ToolWaits.off()                      // else the tool waits for the spinner to end
        let spinner = app.activityIndicators.firstMatch
        appears(spinner, "the spinner", within: 25)
        XCTAssertTrue(window.contains(spinner.frame), "the spinner stands on the screen, at \(spinner.frame)")
        turn(.landscapeLeft)
        XCTAssertTrue(spinner.exists && window.contains(spinner.frame), "and on a phone on its side, at \(spinner.frame)")
        articleShown("the slow page", within: 110)
        XCTAssertFalse(opened.contains("gave up waiting"), "the app never called the slow page a failure")
        XCTAssertFalse(isInReach(failed), "no words of a failure lie over the page")

        launch(.fresh, ["-uiTestingNetFail", "-uiTestingLateAddress", Self.site + Essay.attention.path])
        appears(failed, "the words that the page did not come", within: 25)
        func loads() -> Int { opened.components(separatedBy: "load amsite").count }
        XCTAssertFalse(opened.contains("gave up waiting"), "the failure itself brings them, and no clock")
        let before = loads()
        tap(app.buttons["Try again"].firstMatch, "Try again")
        until("Try again loads the page anew") { loads() > before }
        appears(failed, "the words again, as the second try fails too", within: 25)
    }

    /// A page whose load is lost is asked for again, then moved to a second web view, which shows it with no tap. When none starts, the
    /// words come with Try again, and that shows the page. A spare web view that never answers is not used.
    func testAPageThatNeverStartsIsAskedForAgain() {
        let page = ["-uiTestingLateAddress", Self.site + "privacy/privacy.html"]
        launch(.fresh, ["-uiTestingForce", "SWALLOW1"] + page)
        pageIsUp("the page that was asked for twice", within: 20)
        XCTAssertTrue(opened.contains("asked again") && !opened.contains("a second web view"), "asking again is enough for one lost load")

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
