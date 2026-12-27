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
        for essay in Essay.all where essay.id == "10" {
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
