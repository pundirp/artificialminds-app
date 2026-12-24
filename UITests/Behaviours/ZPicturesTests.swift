import XCTest

/// Temporary: pictures for the report. Never merged.
final class ZPicturesTests: FingerCase {
    private func keep(_ name: String) {
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = "h1-" + name + (isPad ? "-ipad" : "-se"); a.lifetime = .keepAlways
        add(a)
    }
    func testPictures() {
        launch()
        openEssay(.camera)
        openMenu(); sleep(1); keep("menu-start")
        tap(inFront(buttons("Close")), "Close")
        goes(app.buttons["tile-1"].firstMatch, "the Menu")
        for _ in ["a", "b", "c"] { drag(-0.6 * readable.height, speed: 1200) }
        openMenu(); sleep(1); keep("menu-far-down")
        tap(app.buttons["menu-about"].firstMatch, "About")
        articleShown("About"); sleep(1)
        openMenu(); sleep(1); keep("menu-about")
        tap(app.buttons["menu-map"].firstMatch, "Map"); sleep(1); keep("menu-map")
        launch()
        openEssay(.likelyStory); goToChapter("summary")
        bring(app.pageShare, "Share"); drag(-0.5 * pagePart.height); sleep(2); keep("foot")
        launch()
        openEssay(.likelyStory)
        guard let words = pageWordsInSight().filter({ $0.label.count > 90 && readable.contains($0.frame) }).max(by: { $0.label.count < $1.label.count }) else { return XCTFail("no words") }
        restOn(CGPoint(x: words.frame.midX, y: words.frame.minY + 12)); sleep(1); keep("selection")
        appears(app.readerLogo, "the reader")
    }
}
