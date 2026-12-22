import XCTest

/// The reader layer's fixes of 22 December 2026 (task fix-reader-1222-f7, faults B1 to B33 of the blind walk).
/// Each page opens in the app at the largest size a reader can choose. A script handed to the app (DEBUG only, AM_PROBE)
/// then measures the page's own rectangles at every size the app offers. Lines starting "RL|" carry the numbers.
/// Every launch is offline: the pages come from the app's bundle.
final class ReaderLayerFixTests: XCTestCase {
    private var app: XCUIApplication!
    private let site = "https://artificial-minds.org/"

    override func setUp() {
        continueAfterFailure = true
        XCUIDevice.shared.orientation = .portrait
    }

    private func say(_ text: String) { print("RL|\(text)") }

    private func shot(_ name: String) {
        let a = XCTAttachment(screenshot: app.screenshot())
        a.name = "rl-" + name.replacingOccurrences(of: ".html", with: "")
        a.lifetime = .keepAlways
        add(a)
    }

    private func open(_ path: String, size: String = "1.35", probe: String? = nil) {
        app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-uiTestingOffline", "-uiTestingFreshFolder", "-uiTestingForgetPlace",
                               "-latestLastVisit", "", "-introDismissed", "YES", "-textStep", size,
                               "-uiTestingLateAddress", site + path]
        if let probe { app.launchEnvironment["AM_PROBE"] = probe }
        app.launch()
    }

    private func answer(_ holds: String = "PROBE", timeout: TimeInterval = 60) -> [String: Any]? {
        let trace = app.staticTexts.matching(NSPredicate(format: "identifier ENDSWITH '-trace' AND label CONTAINS 'PROBE {' AND label CONTAINS %@", holds)).firstMatch
        guard trace.waitForExistence(timeout: timeout) else { return nil }
        guard let line = trace.label.components(separatedBy: "\n").last(where: { $0.contains("PROBE {") && $0.contains(holds) }),
              let at = line.range(of: "PROBE ") else { return nil }
        return (try? JSONSerialization.jsonObject(with: Data(line[at.upperBound...].utf8))) as? [String: Any]
    }

    private func ints(_ v: Any?) -> [Int] { (v as? [Any])?.compactMap { ($0 as? NSNumber)?.intValue } ?? [] }

    /// Every size: no word off the screen, cut, broken inside a figure or printed over another, and one left edge.
    private func check(_ path: String, essay: Bool) {
        let name = (path as NSString).lastPathComponent
        open(path, probe: Self.probe)
        guard let r = answer("\"done\":1", timeout: 100) else { shot("none-" + name); return XCTFail("\(name): no measurement") }
        let sizes = r["sizes"] as? [String: [String]] ?? [:]
        XCTAssertEqual(sizes.count, 5, "\(name): the size it opened at and the four sizes")
        for (size, faults) in sizes.sorted(by: { $0.key < $1.key }) {
            say("\(name) \(size) faults \(faults.count) \(faults)")
            XCTAssertEqual(faults, [], "\(name) at \(size)")
        }
        let base = r["base"] as? [String] ?? []
        say("\(name) at the site's own size \(base)")
        XCTAssertEqual(base.filter { $0.hasPrefix("SVGOUT") }, [], "\(name): a label outside its drawing")
        if essay {
            for size in ["1", "1.1", "1.2", "1.35"] {
                guard let g = r["text" + size] as? [Any], g.count >= 4 else { XCTFail("\(name): no geometry"); continue }
                let head = ints(g[1]), end = ints(g[2]), quotes = ints(g[3])
                say("\(name) \(size) width \(r["width"] ?? 0) text \(ints(g[0])) heading \(head) ending \(end) quotes \(Set(quotes))")
                XCTAssertGreaterThanOrEqual(end.count, 3, "\(name): the rows at the end")
                if let left = head.first { XCTAssertTrue(end.allSatisfy { abs($0 - left) <= 1 }, "\(name) at \(size): the ending starts at \(end), the essay at \(left)") }
                if head.count == 2, let w = r["width"] as? Int { XCTAssertLessThanOrEqual(abs(head[0] - (w - head[1])), 2, "\(name) at \(size): the column is in the middle") }
                XCTAssertTrue(quotes.allSatisfy { $0 >= 0 }, "\(name): no word under a portrait")
            }
            let at = r["at"] as? [String: Any]
            XCTAssertEqual(at?["appFolds"] as? Int, 0, "\(name): nothing folded by the app")
            XCTAssertTrue(ints(at?["sources"]).allSatisfy { $0 > 0 }, "\(name): the sources stand open")
        }
        shot(name)
        app.terminate()
    }

    func testEssaysHoldAtEverySize() {
        for p in ["can-artificial-minds-feel/can-artificial-minds-feel.html",
                  "artificial-minds-and-the-law/artificial-minds-and-the-law.html",
                  "why-so-much-data/who-learns-faster-a-toddler-or-a-chatbot.html",
                  "did-ai-write-this/a-likely-story.html",
                  "artificial-mind-of-your-own/a-talking-machine-of-your-own.html",
                  "A-Salon-of-Witnesses/who-killed-aldous-finch.html"] { check(p, essay: true) }
    }

    func testMoreEssaysHoldAtEverySize() {
        for p in ["A-Salon-of-Witnesses/how-attention-works-in-a-transformer.html",
                  "AI-future-canon/ai-future-canon.html",
                  "feeding-an-ai-agent-the-facts/your-order-is-on-the-truck.html",
                  "folding-a-protein-folding-a-shirt/folding-a-protein-folding-a-shirt.html",
                  "lora-fine-tuning/same-camera-new-lens.html"] { check(p, essay: true) }
    }

    func testExperimentsHoldAtEverySize() {
        for p in ["c01-mirror-search.html", "c03-two-reports.html", "c05-grammar-trap.html",
                  "c08-where-light-begins.html", "c09-stitched-movie.html"] { check("can-artificial-minds-feel/" + p, essay: false) }
    }

    /// B21, B22, B23: the film strips' margin, and what stands on the title's and the text's column.
    func testExperimentMargins() {
        func box(_ r: [String: Any]?, _ key: String) -> [Int] { ints(r?[key]) }
        open("can-artificial-minds-feel/c09-stitched-movie.html", size: "1", probe: Self.edges)
        var r = answer()
        say("film \(r ?? [:])")
        XCTAssertEqual(box(r, ".tb-track").first, box(r, ".tb-row .label").first, "the strip starts where its label starts")
        XCTAssertGreaterThanOrEqual((box(r, ".tb-track").first ?? 0) - (box(r, ".tb-sheet").first ?? 0), 8)
        XCTAssertGreaterThanOrEqual((box(r, ".tb-sheet").last ?? 0) - (box(r, ".tb-track").last ?? 0), 8)
        app.terminate()
        open("can-artificial-minds-feel/c08-where-light-begins.html", size: "1", probe: Self.edges)
        r = answer()
        say("light \(r ?? [:])")
        XCTAssertEqual(box(r, ".am-belongs").first, box(r, "h1").first, "From the essay stands under the title")
        XCTAssertEqual(box(r, ".expnav").first, box(r, "h1").first, "the row of experiments too")
        XCTAssertNotNil(box(r, "h1").first)
        app.terminate()
        open("can-artificial-minds-feel/c03-two-reports.html", size: "1", probe: Self.reveal)
        r = answer()
        say("human \(r ?? [:])")
        XCTAssertEqual(box(r, ".expnav").first, box(r, ".after").first, "the row of experiments stands on the text")
        XCTAssertNotNil(box(r, ".after").first)
        shot("human-revealed")
        app.terminate()
    }

    /// B26, B3 and the folded Duo: Begin in reach at once, File it in reach above the keyboard, no empty screen after it.
    func testMirrorSearchByFinger() {
        open("can-artificial-minds-feel/c01-mirror-search.html")
        let web = app.webViews.firstMatch
        let begin = web.buttons["Begin"].firstMatch
        XCTAssertTrue(begin.waitForExistence(timeout: 45), "Begin")
        sleep(3)
        shot("mirror-open")
        let window = app.windows.firstMatch.frame
        say("begin \(begin.frame) window \(window)")
        XCTAssertTrue(begin.isHittable, "Begin can be pressed without a scroll")
        XCTAssertLessThanOrEqual(begin.frame.maxY, window.maxY)
        begin.tap()
        let skip = web.buttons["Skip"].firstMatch
        XCTAssertTrue(skip.waitForExistence(timeout: 15))
        skip.tap()
        let field = web.textFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 15))
        sleep(1)
        field.tap()
        let keys = app.keyboards.firstMatch
        XCTAssertTrue(keys.waitForExistence(timeout: 8), "the keyboard")
        field.typeText("blue sky")
        sleep(3)
        let file = web.buttons["File it"].firstMatch
        say("file it \(file.frame) field \(field.frame) keys \(keys.exists ? keys.frame : .zero)")
        shot("mirror-typed")
        XCTAssertTrue(file.exists && file.isHittable, "File it can be pressed with the keyboard up")
        if keys.exists { XCTAssertLessThanOrEqual(file.frame.maxY, keys.frame.minY + 1, "File it is above the keyboard") }
        file.tap()
        let mine = web.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] 'blue sky'")).firstMatch
        XCTAssertTrue(mine.waitForExistence(timeout: 6))
        app.swipeUp()
        sleep(1)
        shot("mirror-swiped")
        let words = web.staticTexts.allElementsBoundByIndex.filter {
            !$0.label.isEmpty && $0.frame.height > 4 && $0.frame.maxY > window.height * 0.12 && $0.frame.minY < window.height * 0.95
        }
        say("after a swipe \(words.count) texts on the screen, first \(words.first?.label.prefix(40) ?? "none")")
        XCTAssertFalse(words.isEmpty, "a swipe right after filing does not lead to an empty screen")
        let body = web.staticTexts.matching(NSPredicate(format: "label CONTAINS 'Whatever the search just turned up'")).firstMatch
        XCTAssertTrue(body.waitForExistence(timeout: 15), "the text comes")
    }

    /// The owner, 22 December: the appendix stands open. Contents still leads into it, and Share opens at the end.
    func testLawSourcesAreOpen() {
        open("artificial-minds-and-the-law/artificial-minds-and-the-law.html", size: "1")
        let web = app.webViews.firstMatch
        let contents = app.buttons["Contents"].firstMatch
        XCTAssertTrue(contents.wait(for: \.isHittable, toEqual: true, timeout: 45))
        sleep(2)
        let list = app.scrollViews["contents-list"].firstMatch
        if !list.exists { contents.tap() }
        XCTAssertTrue(list.waitForExistence(timeout: 8))
        let row = app.buttons["contents-appx-b"].firstMatch
        for _ in 0..<6 where !(row.exists && row.isHittable) { list.swipeUp(velocity: .slow) }
        row.tap()
        sleep(3)
        shot("law-sources")
        XCTAssertFalse(web.buttons["Show appendix"].exists)
        let first = web.staticTexts.matching(NSPredicate(format: "label CONTAINS 'Laws, bills and official'")).firstMatch
        let window = app.windows.firstMatch.frame
        say("law sources \(first.exists ? first.frame : .zero) window \(window)")
        XCTAssertTrue(first.exists && first.frame.height > 4 && window.contains(CGPoint(x: first.frame.midX, y: first.frame.midY)),
                      "the sources stand open where Contents lands")
    }

    /// B6: the same column with Contents open and closed (iPad).
    func testOneColumnWithContentsOpenAndClosed() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "iPad")
        for side in [UIDeviceOrientation.portrait, .landscapeLeft] {
            XCUIDevice.shared.orientation = side
            open("why-so-much-data/who-learns-faster-a-toddler-or-a-chatbot.html", size: "1", probe: Self.column)
            var widths: Set<Int> = []
            for turn in 0..<2 {
                sleep(turn == 0 ? 10 : 3)
                guard let r = answer(), let w = r["w"] as? Int else { XCTFail("no measurement"); continue }
                let text = ints(r["text"]), end = ints(r["end"])
                say("column side \(side.rawValue) turn \(turn) width \(w) text \(text) ending \(end)")
                shot("column-\(side.rawValue)-\(turn)")
                widths.insert(w)
                XCTAssertLessThanOrEqual(abs(text[0] - (w - text[1])), 2, "the essay stands in the middle")
                XCTAssertTrue(end.allSatisfy { abs($0 - text[0]) <= 1 }, "the ending stands on it")
                app.buttons["Contents"].firstMatch.tap()
            }
            XCTAssertEqual(widths.count, 2, "Contents was open once and closed once")
            app.terminate()
        }
        XCUIDevice.shared.orientation = .portrait
    }

    /// "Copy link" at an essay's end says that it worked, then goes back to its own words.
    func testCopyLinkSaysSo() {
        open("A-Salon-of-Witnesses/who-killed-aldous-finch.html", size: "1")
        let contents = app.buttons["Contents"].firstMatch
        XCTAssertTrue(contents.wait(for: \.isHittable, toEqual: true, timeout: 45))
        sleep(2)
        let list = app.scrollViews["contents-list"].firstMatch
        if !list.exists { contents.tap() }
        XCTAssertTrue(list.waitForExistence(timeout: 8))
        let last = app.buttons["contents-the-story-was-a-transformer-acted-out-in-a-country-house"].firstMatch
        for _ in 0..<4 where !(last.exists && last.isHittable) { list.swipeUp(velocity: .slow) }
        last.tap()
        sleep(2)
        let copy = app.webViews.buttons["Copy link"].firstMatch
        let window = app.windows.firstMatch.frame
        for _ in 0..<25 where !(copy.exists && copy.isHittable && copy.frame.maxY < window.maxY - 40) { app.swipeUp(velocity: .fast) }
        guard copy.exists, copy.isHittable else { shot("copy-missing"); return XCTFail("no Copy link at the end") }
        copy.tap()
        let done = app.webViews.buttons["Link copied"].firstMatch
        XCTAssertTrue(done.waitForExistence(timeout: 1.9), "it says that the link is copied")
        shot("copied")
        XCTAssertTrue(copy.waitForExistence(timeout: 6), "and goes back")
        app.webViews.descendants(matching: .any).matching(NSPredicate(format: "label == 'Share'")).firstMatch.tap()
        XCTAssertTrue(app.webViews.buttons["WhatsApp"].firstMatch.waitForExistence(timeout: 4), "Share opens its choices")
        say("copy link and share answered")
    }

    /// The Escape key of a hardware keyboard attached to this simulator (AMTestKeyboard; its usage number is 41).
    private func escapeKey() {
        guard let keyboard = NSClassFromString("AMTestKeyboard") as? NSObject.Type else { return XCTFail("no test keyboard") }
        keyboard.perform(NSSelectorFromString("press:"), with: NSNumber(value: 41))
    }

    /// Escape on a keyboard closes every experiment, before and after its page is touched (the Mac agent: Where the Light
    /// Begins stayed open).
    func testEscapeClosesEveryExperiment() throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["SIMULATOR_DEVICE_NAME"]?.hasPrefix("am-ci-") == true, "the test keyboard answers only on a simulator named am-ci-")
        for page in ["c08-where-light-begins.html", "c01-mirror-search.html", "c03-two-reports.html", "c05-grammar-trap.html", "c09-stitched-movie.html"] {
            for touched in [false, true] {
                open("can-artificial-minds-feel/" + page, size: "1")
                let close = app.buttons["Close"].firstMatch
                XCTAssertTrue(close.waitForExistence(timeout: 45) && app.webViews.staticTexts.firstMatch.waitForExistence(timeout: 30), page)
                sleep(3)
                if touched { app.webViews.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.02)).tap(); sleep(2) }
                escapeKey()
                let gone = close.waitForNonExistence(timeout: 6)
                let keys = app.staticTexts["experiment-trace-tail"].firstMatch
                say("escape \(page) touched \(touched) closed \(gone) \(gone || !keys.exists ? "" : keys.label.components(separatedBy: "\n").filter { $0.contains("key") }.suffix(4).joined(separator: " ; "))")
                XCTAssertTrue(gone, "Escape closes \(page), touched \(touched)")
                app.terminate()
            }
        }
    }

    // MARK: B20 and B33, which need two small changes outside the reader layer (App/Experiments/ExperimentsView.swift and
    // App/Reader/ReaderView.swift). They run when AM_OTHER_LANES is set.

    private func needsOtherLanes() throws {
        try XCTSkipIf(ProcessInfo.processInfo.environment["AM_OTHER_LANES"] == nil, "waits for the two changes outside the reader layer")
    }

    func testExperimentRunsToTheScreensEdge() throws {
        try needsOtherLanes()
        for page in ["c09-stitched-movie.html", "c03-two-reports.html"] {
            open("can-artificial-minds-feel/" + page, size: "1")
            let web = app.webViews.firstMatch
            XCTAssertTrue(web.staticTexts.firstMatch.waitForExistence(timeout: 45))
            sleep(3)
            let window = app.windows.firstMatch.frame
            say("edge \(page) page \(web.frame) window \(window)")
            XCTAssertEqual(web.frame.maxY, window.maxY, accuracy: 1, "no white band under the page")
            let bar = web.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'reveal'")).firstMatch
            if bar.exists { say("reveal button \(bar.frame)"); XCTAssertLessThanOrEqual(bar.frame.maxY, window.maxY - (window.height > 800 ? 20 : 0), "the button is clear of the home indicator") }
            shot("edge-" + page)
            app.terminate()
        }
    }

    func testContentsMarksNothingAtTheTitle() throws {
        try needsOtherLanes()
        open("did-ai-write-this/a-likely-story.html", size: "1")
        let contents = app.buttons["Contents"].firstMatch
        XCTAssertTrue(contents.wait(for: \.isHittable, toEqual: true, timeout: 45))
        sleep(2)
        let list = app.scrollViews["contents-list"].firstMatch
        if !list.exists { contents.tap() }
        XCTAssertTrue(list.waitForExistence(timeout: 8))
        let rows = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'contents-'"))
        func marked() -> [String] { rows.allElementsBoundByIndex.filter(\.isSelected).map(\.identifier) }
        say("marked at the title \(marked())")
        shot("contents-title")
        XCTAssertEqual(marked(), [], "no chapter is marked at the title")
        app.buttons["contents-watermark"].firstMatch.tap()
        sleep(2)
        if !list.exists { contents.tap(); _ = list.waitForExistence(timeout: 8) }
        say("marked after a tap \(marked())")
        XCTAssertEqual(marked(), ["contents-watermark"])
    }

    /// The cover holds the title where the page will set it, at every iPad width (Attention's title lost its first line
    /// behind the picture at 960 points).
    func testCoverStandsWhereThePageSetsIt() throws {
        try needsOtherLanes()
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "iPad")
        XCUIDevice.shared.orientation = .landscapeLeft
        defer { XCUIDevice.shared.orientation = .portrait }
        for page in ["A-Salon-of-Witnesses/how-attention-works-in-a-transformer.html", "artificial-minds-and-the-law/artificial-minds-and-the-law.html",
                     "why-so-much-data/who-learns-faster-a-toddler-or-a-chatbot.html", "folding-a-protein-folding-a-shirt/folding-a-protein-folding-a-shirt.html"] {
            open(page, size: "1")
            let seam = app.staticTexts.matching(NSPredicate(format: "identifier BEGINSWITH 'reader-trace' AND label CONTAINS 'seam: title predicted'")).firstMatch
            guard seam.waitForExistence(timeout: 45) else { XCTFail("no seam line for \(page)"); continue }
            let line = seam.label.components(separatedBy: "\n").last { $0.contains("seam: title predicted") } ?? ""
            let n = (line.components(separatedBy: "predicted ").last ?? "").components(separatedBy: CharacterSet(charactersIn: "0123456789.-").inverted).compactMap(Double.init)
            say("cover \(page) \(line)")
            XCTAssertEqual(n.count, 4)
            if n.count == 4 {
                XCTAssertEqual(n[0], n[2], accuracy: 2, "\(page): the title's left edge")
                XCTAssertEqual(n[1], n[3], accuracy: 6, "\(page): the title's top")
            }
            app.terminate()
        }
    }

    // MARK: The scripts

    private static let edges = #"""
    (function () {
      if (!window.__t) window.__t = Date.now();
      if (Date.now() - window.__t < 2500) return '';
      var o = {};
      ['h1', '.am-belongs', '.expnav', '.after', '.tb-sheet', '.tb-track', '.tb-row .label'].forEach(function (s) {
        var e = document.querySelector(s); if (!e || !e.getClientRects().length) return;
        var r = e.getBoundingClientRect(); o[s] = [Math.round(r.left), Math.round(r.right)];
      });
      return JSON.stringify(o);
    })()
    """#

    private static let reveal = #"""
    (function () {
      if (!window.__t) {
        window.__t = Date.now();
        document.querySelectorAll('.card').forEach(function (c) { c.querySelector('.choice').click(); });
        document.querySelector('#revealBtn').click();
      }
      if (Date.now() - window.__t < 2500) return '';
      var o = {};
      ['.after', '.expnav'].forEach(function (s) { var r = document.querySelector(s).getBoundingClientRect(); o[s] = [Math.round(r.left), Math.round(r.right)]; });
      return JSON.stringify(o);
    })()
    """#

    private static let column = #"""
    (function () {
      var h = Array.prototype.filter.call(document.querySelectorAll('h2'), function (e) { return e.getClientRects().length && !e.closest('details, figure, #am-ending, #site-menu, #share-panel'); }).pop();
      var end = document.querySelectorAll('#am-ending > a, #am-ending > button, #am-ending > details');
      if (!h || !end.length) return '';
      var r = h.getBoundingClientRect();
      return JSON.stringify({ w: document.documentElement.clientWidth, text: [Math.round(r.left), Math.round(r.right)],
        end: Array.prototype.map.call(end, function (e) { return Math.round(e.getBoundingClientRect().left); }) });
    })()
    """#

    private static let probe = #"""
    (function () {
      var P = window.__amProbe, W = innerWidth;
      if (P && P.width === W) return P.done ? JSON.stringify(P.out) : '';
      P = window.__amProbe = { width: W, done: false, out: { width: W, height: innerHeight, sizes: {} } };
      var essay = !!window.__amReceive, root = document.querySelector('main') || document.body;
      function shown(e) { var r = e.getBoundingClientRect(), c = getComputedStyle(e); return r.width > 0 && r.height > 0 && c.visibility !== 'hidden' && c.opacity !== '0'; }
      function name(e) { var f = e.closest('figure, section[id], .panel, table'); return ((f && (f.id || f.className || f.tagName)) || '') + '>' + (e.id || (e.getAttribute('class') || '') || e.tagName); }
      function skip(e) {
        if (e.closest('#site-menu, #site-menu-all, #share-panel, .am-hide, .menu-open, .modal, script, style, noscript')) return true;
        for (var p = e; p && p !== document.body; p = p.parentElement) {
          var r = p.getBoundingClientRect(), c = getComputedStyle(p);
          if ((r.width <= 2 || r.height <= 2) && c.overflowX !== 'visible') return true;
          if (/rect\(0|inset\(50/.test(c.clip + c.clipPath) || c.position === 'fixed' || c.position === 'sticky' || (c.webkitLineClamp && c.webkitLineClamp !== 'none')) return true;
        }
        return false;
      }
      function measure() {
        var out = [], leaves = [], tw = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT), t, r = document.createRange();
        function add(kind, e, words, by) { out.push({ k: kind + ' ' + name(e) + ' "' + words.trim().slice(0, 24) + '"', by: by || 0 }); }
        while ((t = tw.nextNode())) {
          var e = t.parentElement;
          if (!t.nodeValue.trim() || !e || !shown(e) || skip(e)) continue;
          r.selectNodeContents(t);
          var c = null, scroll = false;
          for (var p = e.parentElement; p && p !== document.body && !c; p = p.parentElement) {
            var o = getComputedStyle(p).overflowX;
            if ((o !== 'visible' || getComputedStyle(p).overflowY !== 'visible') && !p.matches('main, .sheet, .wrap, article')) { c = p; scroll = /auto|scroll/.test(o); }
          }
          Array.prototype.forEach.call(r.getClientRects(), function (q) {
            if (q.width < 2 || q.height < 4) return;
            if (c) { var v = c.getBoundingClientRect(); if (q.top > v.bottom - 6 || q.bottom < v.top + 6) return; }
            if (!c && !e.ownerSVGElement && (q.right > W + 1 || q.left < -1)) add('OFFSCREEN', e, t.nodeValue, q.right - W);
            if (c && !scroll) { var b = c.getBoundingClientRect(); if (q.right > b.right + 2 || q.left < b.left - 2) add('CUT', e, t.nodeValue); }
            if (e.closest('figure, table, .panel, .stage, .choices')) leaves.push({ e: e, t: t.nodeValue, l: q.left, r: q.right, a: q.top, b: q.bottom });
          });
          if (!e.ownerSVGElement && getComputedStyle(e).hyphens !== 'auto' && e.closest('figure, table, button')) {
            var re = /[\p{L}\p{N}\u2019']{2,}/gu, m;
            while ((m = re.exec(t.nodeValue))) {
              r.setStart(t, m.index); r.setEnd(t, m.index + m[0].length);
              var q = Array.prototype.filter.call(r.getClientRects(), function (x) { return x.width > 0; });
              if (q.length > 1 && q[0].height < q[q.length - 1].height * 1.4 && q[q.length - 1].top - q[0].top > 6) add('BROKEN', e, m[0]);
            }
          }
        }
        leaves.sort(function (x, y) { return x.a - y.a; });
        for (var i = 0; i < leaves.length; i++) for (var j = i + 1; j < leaves.length && leaves[j].a < leaves[i].b - 3; j++) {
          var x = leaves[i], y = leaves[j];
          if ((x.e === y.e && !x.e.ownerSVGElement) || x.e.closest('sup, sub') || y.e.closest('sup, sub') || x.e.closest('figure, table, .panel') !== y.e.closest('figure, table, .panel')) continue;
          if (Math.min(x.r, y.r) - Math.max(x.l, y.l) > 3 && Math.min(x.b, y.b) - y.a > Math.min(x.b - x.a, y.b - y.a) * .45) add('OVERLAP', x.e, x.t + '/' + y.t);
        }
        document.querySelectorAll('button, summary, input, table, figure').forEach(function (b) {
          if (!shown(b) || skip(b) || b.closest('.am-wide, .scroller, .scroll, .tablewrap')) return;
          var q = b.getBoundingClientRect();
          if (q.right > W + 1 && !b.matches('figure')) add('BOXOFF', b, '' + Math.round(q.right));
        });
        document.querySelectorAll('svg text').forEach(function (s) {
          if (!shown(s) || skip(s)) return;
          var o = s.ownerSVGElement, a = s.getBoundingClientRect(), b;
          while (o.parentElement && o.parentElement.closest('svg')) o = o.parentElement.closest('svg');
          b = o.getBoundingClientRect();
          if (a.right > b.right + 3 || a.left < b.left - 3) add('SVGOUT', s, s.textContent, Math.round(Math.max(a.right - b.right, b.left - a.left)));
        });
        return out;
      }
      function geometry() {
        var g = {}, q = function (s) { var e = document.querySelector(s); if (!e || !e.getClientRects().length) return null; var r = e.getBoundingClientRect(); return [Math.round(r.left), Math.round(r.right), Math.round(r.top), Math.round(r.bottom)]; };
        var hs = Array.prototype.filter.call(root.querySelectorAll('h2'), function (h) { return h.getClientRects().length && !h.closest('details, figure, #am-ending, .modal, #site-menu, #share-panel'); });
        var m = {}, best = null;
        root.querySelectorAll('p').forEach(function (p) {
          if (p.closest('details, figure, header, footer, nav, #am-ending, #site-menu, #share-panel, .modal') || !p.getClientRects().length) return;
          var b = p.getBoundingClientRect(), k = Math.round(b.left) + ',' + Math.round(b.right); m[k] = (m[k] || 0) + p.textContent.length;
          if (!best || m[k] > m[best]) best = k;
        });
        g.text = best && best.split(',').map(Number);
        g.head = hs.length ? [Math.round(hs[hs.length - 1].getBoundingClientRect().left), Math.round(hs[hs.length - 1].getBoundingClientRect().right)] : null;
        var end = document.querySelector('#am-ending');
        g.end = end && Array.prototype.map.call(end.querySelectorAll(':scope > a, :scope > button, :scope > h3, :scope > details'), function (e) { return Math.round(e.getBoundingClientRect().left); });
        g.appFolds = document.querySelectorAll('.am-fold, .am-appendix').length;
        g.sources = Array.prototype.map.call(document.querySelectorAll('#appx-b, .apx-sub, #sources, ol.refs, ol.notes'), function (e) { return e.closest('details') ? 0 : Math.round(e.getBoundingClientRect().height); });
        g.quotes = Array.prototype.map.call(document.querySelectorAll('#fig8 ul.says li > .u + p'), function (p) {
          var r = document.createRange(); r.selectNodeContents(p);
          var l = Array.prototype.filter.call(r.getClientRects(), function (x) { return x.width > 1; });
          return Math.round(Math.min.apply(null, l.map(function (x) { return x.left; })) - p.parentElement.querySelector('.u').getBoundingClientRect().right);
        });
        ['h1', '.lede', '.am-belongs', '.expnav', '.after', '.tb-sheet', '.tb-track', '.tb-row .label', '#begin'].forEach(function (s) { g[s] = q(s); });
        return g;
      }
      if (!window.__amProbeFrom) window.__amProbeFrom = Date.now();
      var steps = [1, 1.1, 1.2, 1.35], first = document.documentElement.style.getPropertyValue('--am-factor') || document.documentElement.style.fontSize;
      P.out.first = first; P.out.at = geometry();
      var base = null, firstIssues = [];
      function size(f, then) {
        if (essay) window.__amReceive({ v: 1, type: 'text', factor: f }); else window.__amExperimentType(f);
        setTimeout(then, 1300);
      }
      function fresh(list) {
        return list.filter(function (x) { return !/^(CUT|OVERLAP|SVGOUT)/.test(x.k) || base.indexOf(x.k) < 0; }).map(function (x) { return x.k + (x.by ? ' by ' + Math.round(x.by) : ''); })
          .filter(function (x, i, a) { return a.indexOf(x) === i; }).slice(0, 12);
      }
      setTimeout(function () { P.out.at = geometry(); firstIssues = measure(); next(0); }, 2500);
      function next(i) {
        if (window.__amProbe !== P) return;
        if (i === steps.length) { P.out.sizes.opened = fresh(firstIssues); P.out.done = 1; P.done = true; return; }
        size(steps[i], function () {
          var list = measure();
          if (i === 0) { base = list.map(function (x) { return x.k; }); P.out.base = base.filter(function (k) { return /^(CUT|SVGOUT|OVERLAP)/.test(k); }).slice(0, 8); }
          P.out.sizes[steps[i]] = fresh(list);
          var g = geometry(); P.out['text' + steps[i]] = [g.text, g.head, g.end, g.quotes, g['#begin']];
          next(i + 1);
        });
      }
      return '';
    })()
    """#
}
