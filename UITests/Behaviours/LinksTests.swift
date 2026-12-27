import XCTest

final class LinksTests: FingerCase {
    /// A link in an article opens the other article, and a swipe back returns to the same point.
    func testALinkToAnotherEssayComesBackToTheSamePoint() {
        launch()
        openEssay(.talkingMachine)
        let link = app.webViews.links.matching(NSPredicate(format: "label CONTAINS %@", Essay.finch.title)).firstMatch
        let what = "the link to \(Essay.finch.title)"
        bring(link, what)
        let stood = atRest(link)
        tapLink(link, what)
        pageShown(.finch)
        goBack()
        appears(link, what + ", after a swipe back")
        until(what + " can be reached again") { isInReach(link) }
        let now = atRest(link)
        say("the link stood at \(Int(stood.midY)) and stands at \(Int(now.midY))")
        XCTAssertEqual(now.midY, stood.midY, accuracy: 12, "the article comes back at the same point")
    }

    /// A link to another website opens the phone's browser, and the article waits at the same point. The link's address is
    /// changed to one on this machine first, so nothing outside is asked for anything. The link gets a new name in the same
    /// step, and the test looks for it by that name: no tap can meet the real address.
    func testALinkToAnotherSiteLeavesTheAppAndKeepsThePlace() {
        let words = "a 2021 study", here = "http://127.0.0.1:61739/", name = "a 2021 study, on this machine"
        launch(.fresh, ["-uiTestingLateAddress", Self.site + "did-ai-write-this/a-likely-story.html"], environment: ["AM_PROBE": """
            (function () {
              var a = Array.prototype.filter.call(document.querySelectorAll('a[href]'), function (a) { return a.textContent.trim() === '\(words)'; })[0];
              if (!a) return '';
              a.href = '\(here)';
              a.setAttribute('aria-label', '\(name)');
              return JSON.stringify({ local: a.href });
            })()
            """])
        pageShown(.likelyStory, within: Self.patienceAtStart)
        let link = app.webViews.links.matching(NSPredicate(format: "label == %@", name)).firstMatch
        appears(link, "the link '\(words)' with an address on this machine")
        bring(link, "the link '\(words)'")
        let stood = atRest(link)
        tapLink(link, "the link '\(words)'")
        let browser = XCUIApplication(bundleIdentifier: "com.apple.mobilesafari")
        XCTAssertTrue(browser.wait(for: .runningForeground, timeout: 15), "a tap on '\(words)' opens the browser")
        app.activate()
        until("the article is back") { isInReach(link) }
        let now = atRest(link)
        browser.terminate()
        say("the link stood at \(Int(stood.midY)) and stands at \(Int(now.midY))")
        XCTAssertEqual(now.midY, stood.midY, accuracy: 12, "the article waits at the same point")
    }

    // MARK: Addresses from outside

    private static let chapter = site + Essay.talkingMachine.path + "#ch2"
    private var heading: XCUIElement { app.webViews.staticTexts.matching(NSPredicate(format: "label CONTAINS 'How does it learn'")).firstMatch }

    /// An address from a message starts the app at its chapter, one of a part of an appendix in that part, open, one of a picture (the widget's) at that picture, and the site's own address at Home:
    /// an essay that was left open does not come back then, nor after the next quit.
    func testAnAddressStartsTheAppAtItsPlace() {
        launch(at: Self.chapter)
        appears(heading, "the chapter of the address", within: 30)
        settledLook(pagePart)
        XCTAssertTrue(atRest(heading).minY > window.minY && heading.frame.minY < window.minY + window.height * 0.6, "the chapter stands in the screen's upper part, at \(heading.frame.minY)")
        launch(at: Self.site + Essay.law.path + "#appx-b")
        until("the sources stand open at the address of that part", within: 30) { pageWordsInSight().contains { $0.label.contains("Laws, bills and official") } }
        launch(at: Self.site + "stillpoint/collection.html#nearer-now")
        appears(any("viewer-title"), "the picture of the address", within: 30)
        XCTAssertEqual(pictureName, "Nearer Now")

        launch(.keeping)
        openEssay(.folding)
        sleep(3)                             // the open screen is written down
        launch(.comingBack, ["-uiTestingReopenPause", "8"], at: Self.site)
        until("Home is up", within: 40) { tab("Home").exists }
        sleep(11)                            // the essay would come back 8 seconds after the tabs
        XCTAssertFalse(app.readerLogo.exists, "the address wins over the essay that was left open")
        XCTAssertTrue(tab("Home").isSelected, "it leads to Home")
        quitAndComeBack()
        until("the tabs are up", within: 40) { tab("Home").exists }
        sleep(4)
        XCTAssertFalse(app.readerLogo.exists, "the old essay does not come back after a later quit")
    }

    /// An address that comes while the app is bringing back an essay, or has just brought back an experiment, opens its chapter alone, also on
    /// a phone that is short of time: one step back leads to the tabs.
    func testAnAddressWinsOverWhatIsComingBack() {
        for (path, lead) in [(Essay.folding.path, 0.35), ("can-artificial-minds-feel/c09-stitched-movie.html", 3.4)] {
            launch(.keeping, ["-uiTestingLateAddress", Self.site + path])
            pageIsUp(path, within: 30)
            sleep(3)                         // the open screen is written down
            // The kept screen comes back `lead` seconds before the address, which comes 4 seconds after the tabs.
            launch(.comingBack, ["-uiTestingReopenPause", "\(4 - lead)", "-uiTestingLateAddress", Self.chapter, "-uiTestingForce", "SLOWCOVERS,BUSY"])
            appears(heading, "the chapter of the address, \(lead) seconds after \(path)", within: 45)
            sleep(2)
            goBack()
            until("one step back leads to the tabs", within: 12) { !app.readerLogo.exists && tab("Home").exists }
            XCTAssertEqual(app.webViews.count, 0, "no experiment and no essay is left under it")
        }
    }
}
