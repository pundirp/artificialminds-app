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

    private func film(_ name: String, _ act: () -> Void) {
        final class Film: @unchecked Sendable { let l = NSLock(); var s: [(Date, XCUIScreenshot)] = []; var over = false }
        let f = Film(), done = DispatchSemaphore(value: 0), t = Date()
        DispatchQueue.global(qos: .userInitiated).async {
            while !f.l.withLock({ f.over }) { let x = XCUIScreen.main.screenshot(); f.l.withLock { f.s.append((Date(), x)) } }
            done.signal()
        }
        act(); f.l.withLock { f.over = true }; _ = done.wait(timeout: .now() + 5)
        say("film \(name) \(f.s.count) " + f.s.map { String(format: "%.2f", $0.0.timeIntervalSince(t)) }.joined(separator: " "))
        for k in stride(from: 0, to: f.s.count, by: max(1, f.s.count / 10)) {
            let a = XCTAttachment(screenshot: f.s[k].1); a.name = "h2-\(name)-\(100 + k)" + (isPad ? "-ipad" : "-se"); a.lifetime = .keepAlways; add(a)
        }
    }
    /// What the page and the web view do during a pull past the start, a long press, and at the foot.
    func testDiag() {
        let js = "(function () { var w = window; if (!w.amP) { w.amP = { lo: 0, hi: 0, s: 0, w: '', e: [] }; ['contextmenu','selectstart','touchcancel','click'].forEach(function (n) { document.addEventListener(n, function (e) { w.amP.e.push(n + (e.defaultPrevented ? '!' : '')); }); }); document.addEventListener('selectionchange', function () { var t = String(getSelection()); w.amP.s++; if (t) w.amP.w = t.slice(0, 20); }); (function f() { var y = scrollY, m = document.documentElement.scrollHeight - innerHeight; w.amP.lo = Math.min(w.amP.lo, y); w.amP.hi = Math.max(w.amP.hi, y - m); requestAnimationFrame(f); })(); } var l = document.querySelector('.endlink'), q = function (e) { var r = e.getBoundingClientRect(); return Math.round(r.left * 10) / 10 + '+' + Math.round(r.width * 10) / 10; }; return JSON.stringify([w.amP, l ? [q(l), q(l.children[0]), q(l.children[1]), q(l.querySelector('.sp-endbtn')), getComputedStyle(l).columnGap, getComputedStyle(l).letterSpacing] : 0]); })()"
        for (k, essay) in [Essay.camera, .likelyStory, .law].enumerated() {
            launch(environment: ["AM_PROBE": js])
            openEssay(essay)
            if k == 0 { film("top") { drag(0.6 * pagePart.height, hold: 1.5) } }
            guard let words = pageWordsInSight().filter({ $0.label.count > 40 }).max(by: { $0.label.count < $1.label.count }) else { continue }
            say("press \(words.frame) \(words.label.prefix(50))")
            let line = words.frame.divided(atDistance: min(words.frame.height, 28), from: .minYEdge).slice
            film("press\(k)") { restOn(CGPoint(x: line.midX, y: line.midY)); sleep(2) }
            say("menu " + everything().filter { $0.type == .menuItem || $0.label == "Copy" || $0.label == "Look Up" }.map { "\($0.type.rawValue) \($0.label)" }.joined(separator: ", "))
            say("told " + app.staticTexts["reader-trace-tail"].firstMatch.label.suffix(520).replacingOccurrences(of: "\n", with: " | "))
        }
        appears(app.readerLogo, "the reader")
    }
}
