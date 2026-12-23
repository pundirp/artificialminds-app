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
}
