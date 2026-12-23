import XCTest

final class LinksTests: FingerCase {
    /// A link in an article opens the other article, and a swipe back returns to the same point.
    func testALinkToAnotherEssayComesBackToTheSamePoint() {
        launch()
        openEssay(.talkingMachine)
        let link = app.webViews.links.matching(NSPredicate(format: "label CONTAINS %@", Essay.finch.title)).firstMatch
        let what = "the link to \(Essay.finch.title)"
        bring(link, what)
        let stood = atRest(link), first = lastLoaded
        tapLink(link, what)
        pageShown(.finch, after: first)
        goBack()
        appears(link, what + ", after a swipe back")
        until(what + " can be reached again") { isInReach(link) }
        let now = atRest(link)
        say("the link stood at \(Int(stood.midY)) and stands at \(Int(now.midY))")
        XCTAssertEqual(now.midY, stood.midY, accuracy: 12, "the article comes back at the same point")
    }

    /// A link to another website opens the phone's browser, and the article waits at the same point. The link's address is
    /// changed to one on this machine first, so nothing outside is asked for anything.
    func testALinkToAnotherSiteLeavesTheAppAndKeepsThePlace() {
        let words = "a 2021 study", here = "http://127.0.0.1:61739/"
        launch(.fresh, ["-uiTestingLateAddress", Self.site + "did-ai-write-this/a-likely-story.html"], environment: ["AM_PROBE": """
            (function () {
              var a = Array.prototype.filter.call(document.querySelectorAll('a[href]'), function (a) { return a.textContent.trim() === '\(words)'; })[0];
              if (!a) return '';
              a.href = '\(here)';
              return JSON.stringify({ local: a.href });
            })()
            """])
        pageShown(.likelyStory)
        let changed = app.staticTexts.matching(NSPredicate(format: "identifier == 'reader-trace-tail' AND label CONTAINS %@", "PROBE {\"local\":\"" + here)).firstMatch
        appears(changed, "the link's address on this machine")       // else the tap below would open a real website
        let link = app.webViews.links.matching(NSPredicate(format: "label == %@", words)).firstMatch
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
