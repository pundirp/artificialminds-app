import XCTest

final class FollowTheSiteTests: FingerCase {
    /// The app follows the website. On a made-up site on this machine a new essay, one taken away, one with new words, a new picture and new words on About
    /// arrive after a pull on Home, and Search finds the new words.
    func testTheAppFollowsTheSite() throws {
        let site = try MadeUpSite(port: madeUpSite("AM_SITE_PORT")), start = ["-uiTestingSiteAt", "\(site.port)"], own = ["AM_SITE_TEST_ID": UUID().uuidString]
        let list = { self.holds(site, $0, new: $1) }, pull = { self.pullOnHome(site, $0, start, own) }
        site.serve("a")
        launch(.keeping, start, environment: own)
        until("the start asks the site for its list", within: 20) { site.timesAsked("/app.json") >= 1 }
        list("in the site as it was", false)
        site.serve("b")
        pull("the changed site")
        list("after the change", true)
        searchInFull(for: site.says("word"))
        appears(app.staticTexts["1 result"].firstMatch, "the one result for a word that only the changed site has")
        closeSearch()

        // The copy on the device opens at once, and the new one is there at the next opening at the latest.
        for time in ["first", "second"] {
            goTo("Latest")
            let row = inLatest(Essay.camera.title)
            bring(row, "the essay with new words")
            tap(row, "the essay with new words")
            articleShown("the essay with new words, for the \(time) time")
            sleep(2)
            if time == "second" { appears(pages(site.says("newSentence")), "its new words") }
            leaveTheReader()
        }
        let new = inLatest(site.says("newTitle"))
        bring(new, "the new essay")
        tap(new, "the new essay")
        articleShown("the new essay", within: 15)
        appears(pages(site.says("newText")), "the new essay's words")
        leaveTheReader()
        for time in ["first", "second"] {
            openMenu()
            tap(app.buttons["menu-about"].firstMatch, "About in the Menu")
            articleShown("About, for the \(time) time")
            sleep(2)
            if time == "second" { appears(pages(site.says("aboutSentence")), "About's new words") }
            leaveTheReader()
        }
    }

    /// A list that is broken, or no list at all, changes nothing: the pieces that came with the last good one stay.
    func testABrokenListOfTheSiteChangesNothing() throws {
        let site = try MadeUpSite(port: madeUpSite("AM_SITE_PORT")), start = ["-uiTestingSiteAt", "\(site.port)"], own = ["AM_SITE_TEST_ID": UUID().uuidString]
        site.serve("b")
        launch(.keeping, start, environment: own)
        until("the start asks the site for its list", within: 20) { site.timesAsked("/app.json") >= 1 }
        holds(site, "in the changed site", new: true)
        for bad in ["bad-html", "bad-half"] {
            site.serve(bad)
            pullOnHome(site, bad, start, own)
            holds(site, "after \(bad)", new: true)
        }
        site.serve("b")
    }

    private func inLatest(_ title: String) -> XCUIElement { app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'latest-' AND label CONTAINS %@", title)).firstMatch }
    private func pages(_ text: String) -> XCUIElement { app.webViews.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch }

    /// Pulls Home down until the app has asked the site for its list again.
    private func pullOnHome(_ site: MadeUpSite, _ why: String, _ start: [String], _ own: [String: String]) {
        let before = site.timesAsked("/app.json")
        goTo("Home")
        tap(tab("Home"), "the Home tab once more")
        settledLook(readable)
        drag(0.75 * readable.height, speed: 400, hold: 0.6)
        if !comes(within: 8, { site.timesAsked("/app.json") > before }) { launch(.keeping, start, environment: own) }      // each start asks as well
        until("\(why): the app asks the site for its list again", within: 20) { site.timesAsked("/app.json") > before }
        sleep(3)                             // the list is applied, and the words for Search are fetched
    }

    /// The list of the changed site is in the app, or the one from before.
    private func holds(_ site: MadeUpSite, _ when: String, new: Bool) {
        goTo("Latest")
        until("Latest \(new ? "has" : "has not") the new essay \(when)") { inLatest(site.says("newTitle")).exists == new }
        XCTAssertEqual(inLatest(site.says("removedTitle")).exists, !new, "the essay that was taken away, \(when)")
        goTo("Gallery")
        let count = app.staticTexts.matching(NSPredicate(format: "label ==[c] %@", "All \(site.says(new ? "picturesB" : "picturesA")) AI artworks")).firstMatch
        appears(count, "the Gallery's count \(when)")
    }

    /// An essay is taken off the website while it is open. The page that is on the device stays, at its line, and one step back leaves it to a
    /// list that no longer has it. The reader had quit the app in that essay; it comes back at the next start, and the site's new list comes some
    /// seconds later.
    func testAnEssayTakenOffTheSiteStaysOpen() throws {
        let site = try MadeUpSite(port: madeUpSite("AM_SITE_PORT")), essay = Essay.likelyStory
        XCTAssertEqual(site.says("removedTitle"), essay.title, "the essay that the changed site no longer has")
        let start = ["-uiTestingSiteAt", "\(site.port)"], own = ["AM_SITE_TEST_ID": UUID().uuidString], row = app.buttons["latest-" + essay.id].firstMatch
        site.serve("a")
        launch(.keeping, start, environment: own)
        openEssay(essay)
        for _ in 0..<3 { drag(-0.7 * readable.height) }
        sleep(1)
        guard let mark = whereTheReaderStands() else { return }
        site.serve("b")
        site.holdItsList(for: 6)
        let asked = site.timesAsked("/app.json")
        quitAndComeBack(start, environment: own)
        articleShown("the essay, after a quit", within: Self.patienceAtStart)
        XCTAssertGreaterThan(site.timesAsked("/app.json"), asked, "the start asks the site for its list")
        sleep(8)
        site.holdItsList(for: 0)
        XCTAssertGreaterThan(look(pagePart).ink, Self.blankInk, "the page still stands, though the site no longer has it")
        standsWhereItStood(mark, "after the site's new list")
        leaveTheReader()
        goTo("Latest")
        appears(app.buttons["latest-" + Essay.camera.id].firstMatch, "the list")
        XCTAssertFalse(row.exists, "the new list was there: Latest has the essay no more")
    }
}
