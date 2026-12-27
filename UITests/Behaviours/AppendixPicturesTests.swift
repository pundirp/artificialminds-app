import XCTest

/// Scratch, never to merge: pictures of the appendix, and how long each essay is with it closed and open.
final class AppendixPicturesTests: FingerCase {
    private func shoot(_ name: String) {
        usleep(700_000)
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = name
        a.lifetime = .keepAlways
        add(a)
    }

    func testPictures() {
        launch()
        openEssay(.camera)
        goToChapter("conclusion")
        closeTheColumn()
        let first = partRow("How the adapters were trained"), close = app.webViews.buttons["Close"].firstMatch
        bringToTheMiddle(first, "the first row")
        shoot("01-closed-list")
        tap(first, "the first row")
        shoot("02-open-part")
        for _ in 0..<2 { drag(-0.7 * readable.height) }
        shoot("03-slim-bar-app-bar-away")
        showTheBar()
        shoot("04-slim-bar-app-bar-there")
        turn(.landscapeLeft)
        shoot("05-turned-inside-a-part")
        drag(-0.5 * readable.height)
        shoot("06-turned-app-bar-away")
        turn(.portrait)
        shoot("07-turned-back")
        showTheBar()
        tap(close, "the X")
        shoot("08-closed-by-the-slim-x")
        _ = openContents()
        shoot("09-contents-after-closing")
        goToChapter("apx-c")
        shoot("10-from-contents-glossary")
        closeTheColumn()
        goToChapter("s2")
        closeTheColumn()
        let link = app.webViews.links.matching(NSPredicate(format: "label == 'Appendix B'")).firstMatch
        bringToTheMiddle(link, "the link")
        shoot("11-link-in-the-essay")
        tapLink(link, "the link")
        shoot("12-by-the-link")
        tap(app.webViews.buttons["Back to the essay"].firstMatch, "Back to the essay")
        shoot("13-back-to-the-essay")
        bring(app.pageShare, "the page's last line")
        shoot("14-the-end-closed")
        launch()
        _ = search(for: "tax on the credulous")
        pressSearchKey()
        let row = found("search-row", "credulous")
        bring(row, "the result", in: searchList)
        tap(row, "the result")
        articleShown("the article")
        sleep(4)
        shoot("15-from-search")
        launch(page: Essay.likelyStory.path + "#timeline", step: 1.35)
        closeTheColumn()
        shoot("16-extra-large-timeline")
        launch(page: Essay.law.path + "#appx-a", textSize: "AccessibilityXXXL")
        shoot("17-largest-system-text")
        XCTFail("pictures")
    }

    func testLengths() {
        let probe = "JSON.stringify({ h: document.documentElement.scrollHeight, v: innerHeight, open: document.querySelectorAll('.apx2-row').length })"
        for essay in Essay.all where !["6a", "7"].contains(essay.id) {
            var said: [String] = []
            for old in [[], ["-uiTestingOld", "APX"]] {
                launch(page: essay.path, old, probe: probe)
                let s = pageSays()
                said.append("\(s["h"] ?? "?") of \(s["v"] ?? "?") rows \(s["open"] ?? "?")")
            }
            say("LENGTH \(essay.title): now \(said[0]), before \(said[1])")
        }
    }
}
