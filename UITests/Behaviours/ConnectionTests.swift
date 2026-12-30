import XCTest

final class ConnectionTests: FingerCase {
    /// With no connection every tab says so, and "Keep for offline" leads to that part of Settings. At the largest text
    /// that part stands far down the list on both devices, so it shows only when the app goes there. Settings gives the tab back, and opened by the
    /// Menu it starts at its top. On a phone on its side the notice scrolls away with the list at the usual text too.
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
        XCTAssertGreaterThanOrEqual(bring(keep, "Keep for offline in the notice").height, 43.5, "Keep for offline is a finger's size")
        tap(keep, "Keep for offline in the notice")
        appears(any("settings-title"), "Settings")
        let heading = any("keep-gallery"), list = settingsList
        until("Settings shows its part about keeping for offline") { heading.exists && list.contains(heading.frame) }

        launch()
        goTo("Latest")
        if !isPad {
            turn(.landscapeLeft)
            let line = inFront(app.staticTexts.matching(identifier: "offline-line"))
            appears(line, "the line on a phone on its side")
            drag(-0.6 * readable.height)
            until("the line scrolls away with the list") { !isInReach(line) }
            turn(.portrait)
            ToolWaits.on()                   // a turn switches it off, and iOS hands no app a tap on Close while it still slides Settings up
        }
        let again = inFront(app.buttons.matching(identifier: "offline-keep"))
        tap(again, "Keep for offline at the usual text")
        until("Settings shows that part at the usual text too") { heading.exists && settingsList.contains(heading.frame) }
        closeSettings()
        XCTAssertTrue(tab("Latest").isSelected, "Settings gives Latest back")
        openSettings()
        XCTAssertTrue(isInReach(any("settings-reading")), "opened by the Menu, Settings starts at its top")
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
    /// the page shows by itself. Files that fail at once bring the words at once, and again when Try again fails too. That button gives under a finger.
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
        let before = loads(), again = app.buttons["Try again"].firstMatch
        tap(again, "Try again")
        until("Try again loads the page anew") { loads() > before }
        appears(failed, "the words again, as the second try fails too", within: 25)
        turn(.portrait)
        givesUnderAShortTap(again, "Try again") { self.appears(self.failed, "the words again after a short tap", within: 25) }
        let tried = loads()
        givesUnderAFinger(again, "Try again")
        XCTAssertEqual(loads(), tried, "a finger that slides off Try again asks for nothing")
    }

    /// The app's own button is Soft Press (SoftPress). A finger rests on it for two seconds and slides off. While it rests the painted face is lower, so
    /// that paper is where its upper line was, and it has the tint of a pressed one. Then all of it is as before, in the same place.
    /// A tap of 0.07 seconds, and the button goes as it acts: a film of it may have no picture from that moment. So a few taps are filmed, each on a
    /// button that has come back, until one is seen on it. Without the press none ever is.
    private func givesUnderAShortTap(_ button: XCUIElement, _ what: String, file: StaticString = #filePath, line: UInt = #line, comesBack: () -> Void) {
        var most: [Double] = []
        repeat {
            let f = atRest(button), film = watching(after: 0.3) { tap(button, what, file: file, line: line) }
            most.append(film.map { tint($0, on: f) }.max() ?? 0)
            comesBack()
        } while most.last! < 0.4 && most.count < 8
        say("\(what) in short taps, its tint: \(most.map { String(format: "%.2f", $0) })")
        XCTAssertGreaterThan(most.last!, 0.4, "\(what) gives under a short tap", file: file, line: line)
    }

    /// How much of a button's face has the tint that it has while it is pressed.
    private func tint(_ shot: UIImage, on f: CGRect) -> Double { share(of: f.insetBy(dx: 6, dy: 8), in: shot) { abs($0 - 253) < 3 && abs($1 - 245) < 3 && abs($2 - 243) < 3 } }

    private func givesUnderAFinger(_ button: XCUIElement, _ what: String, file: StaticString = #filePath, line: UInt = #line) {
        let f = atRest(button), upper = CGRect(x: f.minX + 14, y: f.minY - 0.5, width: f.width - 28, height: f.height / 14)
        func lined(_ shot: UIImage) -> Double { share(of: upper, in: shot) { max($0, $1, $2) < 150 } }
        func tinted(_ shot: UIImage) -> Double { tint(shot, on: f) }
        let rest = settledLook(f), first = XCUIScreen.main.screenshot().image
        // The last letter stands where the words end. In place of words cut short there are dots, at the letters' foot alone.
        let words = inkRuns(f.insetBy(dx: 6, dy: 8), gap: 14), end = words.last?.to ?? f.maxX
        XCTAssertTrue(words.count == 1 && share(of: CGRect(x: end - 8, y: f.midY - 3, width: f.height / 4, height: f.height / 9), in: first) { max($0, $1, $2) < 150 } > 0.08,
                      "the words of \(what) stand whole on it, from \(words.first?.from ?? 0) to \(end)", file: file, line: line)
        XCTAssertEqual(f.height, 44, accuracy: 0.6, "\(what) is as high as before", file: file, line: line)
        XCTAssertTrue(lined(first) > 0.2 && tinted(first) == 0, "\(what) at rest is white in a line, \(lined(first)) and \(tinted(first))", file: file, line: line)
        let seen = watching { drag(-0.4 * readable.height, from: CGPoint(x: f.midX, y: f.midY), rest: 2) }.map { (lined($0), tinted($0)) }
        say("\(what) under a finger, its upper line and its tint: \(seen.map { String(format: "%.2f %.2f", $0.0, $0.1) })")
        XCTAssertTrue(seen.contains { $0.0 < 0.02 && $0.1 > 0.4 }, "\(what) gives under a finger", file: file, line: line)
        XCTAssertLessThan(settledLook(f).differs(from: rest), Self.sameLook, "\(what) is at rest as before", file: file, line: line)
        XCTAssertEqual(button.frame, f, "\(what) has not moved", file: file, line: line)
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

    /// The system ends the page's process, as it does to an app when memory is short. The page comes back in the same reader, and one step leaves
    /// it. Until then the reader is never shown an empty page: at the page's top its cover stands, as at an opening, and further down paper with a
    /// spinner, and then the page is where it was. An experiment, which always comes back at its beginning, has its own cover meanwhile.
    func testAPageComesBackWhenItsProcessEnds() {
        for deep in [false, true] {
            let place = deep ? "far down the page" : "at the page's top", essay = deep ? Essay.toddler : .law
            launch(.fresh, ["-uiTestingKillWebOnce"] + (deep ? ["-uiTestingForce", "KILLFARDOWN"] : []))
            openEssay(essay)
            var mark: Seen?
            if deep {
                drag(-0.8 * readable.height)
                drag(-0.8 * readable.height)
                mark = whereTheReaderStands()
            }
            let told = any("reader-trace-start"), list = app.scrollViews["contents-list"].firstMatch
            neverEmptyWhileItsProcessEnds(place, told, left: list.exists ? list.frame.maxX : window.minX)
            until("the page is back with its words", within: 15) { isPage(essay) && look(pagePart).ink > Self.blankInk }
            XCTAssertTrue(told.label.contains(deep ? "cover back, plain" : "cover back, as at an opening"), "\(place): the right cover stood meanwhile")
            if let mark { standsWhereItStood(mark, "after its process ended") }
            leaveTheReader()
            XCTAssertTrue(isInReach(app.buttons["latest-" + essay.id].firstMatch), "one step back is the list, with no second copy on the way")
        }
        launch(.fresh, ["-uiTestingKillWebOnce", "-uiTestingForce", "KILLEXPERIMENT"])
        openExperiment("where-the-light-begins")
        neverEmptyWhileItsProcessEnds("in an experiment", any("experiment-trace-tail"), left: window.minX)
        until("the experiment is back with its words", within: 15) { !pageWordsInSight().isEmpty }
        leaveTheReader()
    }

    /// Looks at the page as often as the tool can until some seconds after the end of its process: each time something stands there, words, a cover
    /// or the spinner under the bar, in the middle of the page, which begins at `left`.
    private func neverEmptyWhileItsProcessEnds(_ place: String, _ told: XCUIElement, left: CGFloat, line: UInt = #line) {
        let part = pagePart, spinner = CGRect(x: (left + window.maxX) / 2 - 40, y: isPad ? 90 : 68, width: 80, height: 70)
        XCTAssertFalse(told.label.contains("killing the page process"), "\(place): the page stood before its process was ended", line: line)
        var ended: Date?, seen: [String] = [], empty = 0
        let began = Date()
        while Date().timeIntervalSince(ended ?? began) < (ended == nil ? 25 : 7) {
            let page = look(part).ink, turning = look(spinner).ink
            if page <= Self.blankInk, turning < 0.005 { empty += 1 }
            seen.append(String(format: "%.4f %.3f", page, turning))
            if ended == nil, told.label.contains("killing the page process") { ended = Date() }
        }
        say("\(place), the ink of the page and of the spinner's place: \(seen)")
        XCTAssertNotNil(ended, "\(place): the page's process was ended", line: line)
        XCTAssertEqual(empty, 0, "\(place): the reader never has an empty page, of \(seen.count) looks", line: line)
    }
}
