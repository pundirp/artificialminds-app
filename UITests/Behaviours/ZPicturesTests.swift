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

    /// The experiments' small touches by finger: the pencil circle, and the dashed line where the red line was.
    func testExperimentTouches() {
        launch()
        openExperiment("human-or-machine"); for _ in ["a", "b", "c"] { say("choices " + everything().filter { $0.inPage && $0.label.contains("Human") }.prefix(4).map { "\($0.type.rawValue) \($0.label) \($0.frame)" }.joined(separator: "; ")); break }
        let human = app.webViews.descendants(matching: .any).matching(NSPredicate(format: "label ==[c] 'Human'")).firstMatch
        bringToTheMiddle(human, "Human"); tap(human, "Human"); sleep(1); keep("circle")
        launch(environment: ["AM_PROBE": "(function () { if (!window.amT) { window.amT = 1; window.amN = 0; new MutationObserver(function (l) { l.forEach(function (m) { m.addedNodes.forEach(function (n) { if (n.className === 'wastrace') window.amN++; }); }); }).observe(document.documentElement, { childList: true, subtree: true }); } return 'traces ' + window.amN; })()"])
        openExperiment("where-the-light-begins")
        let line = app.webViews.sliders.firstMatch; say("slider \(line.frame) \(line.label)")
        bringToTheMiddle(line, "the red line")
        for dy in [-90.0, 70.0, -60.0] { let f = atRest(line); drag(dy, from: CGPoint(x: f.minX + 14, y: f.midY), speed: 300); keep("trace\(Int(dy))"); sleep(1) }
        say("probe: " + app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'PROBE traces'")).allElementsBoundByIndex.map { String($0.label.suffix(300)) }.joined(separator: " / "))
        appears(line, "the line")
    }

    /// What the page and the web view do during a pull past the start.
    func testPull() {
        launch(environment: ["AM_PROBE": "(function () { var w = window; if (!w.amP) { w.amP = { lo: 0, hi: 0, c: [], n: 0, k: 'GestureEvent' in w }; (function f() { var y = scrollY, m = document.documentElement.scrollHeight - innerHeight, c = getComputedStyle(document.body).backgroundColor; w.amP.lo = Math.min(w.amP.lo, y); w.amP.hi = Math.max(w.amP.hi, y - m); if (w.amP.c.indexOf(c) < 0) w.amP.c.push(c); requestAnimationFrame(f); })(); } return JSON.stringify(w.amP); })()"])
        openEssay(.likelyStory)
        let page = pagePart
        for (n, d) in [(1, CGFloat(0.6)), (2, CGFloat(0.35))] {
            DispatchQueue.global().asyncAfter(deadline: .now() + 0.9) { let s = XCUIScreen.main.screenshot(); DispatchQueue.main.async { let a = XCTAttachment(screenshot: s); a.name = "h1-pull\(n)"; a.lifetime = .keepAlways; self.add(a) } }
            drag(d * page.height, speed: 900, hold: 1.5); sleep(1)
        }
        sleep(1)
        say("pull " + app.staticTexts["reader-trace-tail"].firstMatch.label.suffix(260))
        restOn(CGPoint(x: page.midX, y: page.midY)); sleep(1); keep("rest")
        say("menu " + everything().filter { [.menuItem, .menu, .button].contains($0.type) }.map(\.label).joined(separator: ", "))
        appears(app.readerLogo, "the reader")
    }
}
