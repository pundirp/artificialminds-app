import XCTest

/// Scratch of the independent tester, never to merge: the folded appendix used as a reader uses it, with a picture after each step.
/// The probe reads places alone and changes nothing.
final class TryAppendixTests: FingerCase {
    static let probe = """
    (function () { var o = document.querySelector('.apx2-row.apx2-open'), b = document.querySelector('.apx2-bar'), f = document.querySelector('.apx2-box'), t = function (e) { return Math.round(e.getBoundingClientRect().top); };
      var r = Array.from(document.querySelectorAll('.apx2-rowbtn')), T = window.__try;
      if (!T) { T = window.__try = { log: [], y: scrollY, n: 0, finger: 0 };
        var put = function (s) { T.log.push(s); T.log = T.log.slice(-5); };
        document.addEventListener('touchstart', function (e) { var c = e.touches[0], w = e.target.closest && e.target.closest('.apx2-row, .apx2-bar, a'); T.finger = Date.now(); put('T' + Math.round(c.clientX) + ',' + Math.round(c.clientY) + '>' + (w ? w.id || w.className || w.textContent.slice(0, 12) : '-') + '@' + (w ? t(w) : '')); }, { capture: true, passive: true });
        document.addEventListener('touchmove', function () { T.finger = Date.now(); }, { capture: true, passive: true });
        addEventListener('scroll', function () { if (Date.now() - T.finger > 2500 && Math.abs(scrollY - T.y) > 1.5) { T.n++; put('S' + Math.round(T.y) + '>' + Math.round(scrollY)); } T.y = scrollY; }, { passive: true }); }
      var a = Array.from(document.querySelectorAll('main a[href], article a[href], p a[href]')).find(function (e) { var q = e.getBoundingClientRect(); return q.height > 8 && q.height < 40 && q.top > 130 && q.bottom < innerHeight - 60 && e.textContent.trim().length > 5; });
      var w = o && Array.from(document.querySelectorAll('.scroll, .am-wide')).find(function (e) { var q = e.getBoundingClientRect(); return e.scrollWidth > e.clientWidth + 8 && q.height > 60; }), wr = w && w.getBoundingClientRect();
      var x = b && !b.hidden ? b.querySelector('.apx2-xb').getBoundingClientRect() : null;
      return JSON.stringify({ y: Math.round(scrollY), h: document.documentElement.scrollHeight, w: innerWidth, o: o ? o.id : '', t: o ? t(o) : 0, bar: b && !b.hidden ? t(b) : -1, x: x ? [Math.round(x.left + x.width / 2), Math.round(x.top + x.height / 2)] : [], f: o && f ? t(f) - t(o) : 0,
        rows: r.map(t), names: r.map(function (e) { return e.querySelector('.apx2-title').textContent.slice(0, 14); }), row: r[0] ? [Math.round(r[0].getBoundingClientRect().left), Math.round(r[0].offsetWidth)] : [], head: Math.round((document.querySelector('nav.cr') || document.body).offsetWidth),
        a: a ? [a.textContent.trim().slice(0, 24), t(a)] : [], wide: w ? [Math.round(wr.top), Math.round(wr.bottom), Math.round(w.scrollLeft), w.scrollWidth, w.clientWidth] : [], log: T.log, self: T.n }); })()
    """
    private var n = 0
    override func setUp() { super.setUp(); continueAfterFailure = true }

    private func shot(_ what: String) {
        usleep(500_000)
        n += 1
        let part = name.components(separatedBy: " ").last?.replacingOccurrences(of: "]", with: "").replacingOccurrences(of: "test", with: "") ?? ""
        guard let data = XCUIScreen.main.screenshot().image.jpegData(compressionQuality: 0.6) else { return }
        let a = XCTAttachment(data: data, uniformTypeIdentifier: "public.jpeg")
        a.name = "\(part)_\(String(format: "%02d", n))_\(what)"
        a.lifetime = .keepAlways
        add(a)
    }
    private func says(_ what: String) -> [String: Any] {
        let s = pageSays()
        var line = "SAYS \(what):"
        for key in ["y", "h", "w", "o", "t", "bar", "f", "rows", "row", "head", "a", "wide", "self", "log"] {
            let value = String(describing: s[key] ?? "?")
            line += " " + key + "=" + value.components(separatedBy: .whitespacesAndNewlines).joined()
        }
        say(line)
        return s
    }
    private func start(_ more: [String] = [], textSize: String? = nil) { launch(.keeping, more, textSize: textSize, environment: ["AM_PROBE": Self.probe]) }
    private func again() {
        sleep(3); XCUIDevice.shared.press(.home); sleep(1); app.terminate()
        launch(.comingBack, environment: ["AM_PROBE": Self.probe])
    }
    private func slimX() -> XCUIElement { app.webViews.buttons["Close"].firstMatch }
    /// A point of the page on the screen: the page ends at the window's right side, beside the column of contents.
    private func onPage(_ x: CGFloat, _ y: CGFloat, _ s: [String: Any]) -> CGPoint { CGPoint(x: window.maxX - CGFloat(s["w"] as? Int ?? 0) + x, y: window.minY + y) }
    /// Taps a row where the page draws it, and says where the test tool thought it was.
    private func into(_ title: String, _ shoot: String? = nil, close: Bool = false) {
        let row = partRow(title)
        let stood = bring(row, "the row \(title)")
        var s = pageSays()
        guard let k = (s["names"] as? [String] ?? []).firstIndex(where: { title.hasPrefix($0) || $0.hasPrefix(title) }), var tops = s["rows"] as? [Int] else { return XCTFail("no row \(title)") }
        if CGFloat(tops[k]) > window.height - 60 || tops[k] < 120 { drag(tops[k] < 120 ? 260 : -260, speed: 400, hold: 0.6); sleep(1); s = pageSays(); tops = s["rows"] as? [Int] ?? tops }
        say("ROW \(title): the tool says \(Int(stood.minY - window.minY)) then \(Int(row.frame.minY - window.minY)), the page \(tops[k])")
        if let shoot { shot(shoot + "_before") }
        let row0 = (s["row"] as? [Int])?.first ?? 20
        tap(at: onPage(CGFloat(row0) + 60, CGFloat(tops[k]) + 23, s))
        sleep(1)
        let now = says("after the tap on \(title)")
        let one = now["o"] as? String ?? "", other = s["o"] as? String ?? ""
        XCTAssertNotEqual(one, other, "\(title): the tap changed what is open")
        if !close { XCTAssertEqual(Double((now["rows"] as? [Int] ?? [])[k]), Double(tops[k]), accuracy: 2, "\(title): the row stays under the finger") }
        if let shoot { shot(shoot) }
    }
    /// The slim bar's X, where the page draws it.
    private func tapSlimX(_ what: String) {
        let s = pageSays()
        guard let x = s["x"] as? [Int], x.count == 2 else { return XCTFail("\(what): no slim bar") }
        let e = slimX()
        say("SLIM X \(what): the tool says \(e.exists ? "\(e.frame)" : "none"), the page \(x)")
        tap(at: onPage(CGFloat(x[0]), CGFloat(x[1]), s)); sleep(1)
        let now = says("after the slim X, \(what)")
        XCTAssertEqual(now["o"] as? String, "", "\(what): the part is closed")
        let was = s["o"] as? String ?? "", k = ["apx2-a", "apx2-b", "apx2-c", "apx2-d"].firstIndex(of: was) ?? 0, tops = now["rows"] as? [Int] ?? []
        if tops.indices.contains(k) { XCTAssertTrue(tops[k] > 40 && CGFloat(tops[k]) < window.height - 44, "\(what): its row is in sight, at \(tops)") }
    }
    private func deep(_ times: Int) { for _ in 0..<times { drag(-0.7 * readable.height) }; sleep(1) }
    private func toTheList(_ chapter: String) { goToChapter(chapter); closeTheColumn() }

    /// 1. Several parts of the attention essay, one after another, each read a little; then links of the essay by the tool and by the page.
    func testOneAfterAnother() {
        start()
        openEssay(.attention)
        closeTheColumn()
        for _ in 0..<3 { drag(-0.7 * readable.height) }
        for k in 0..<5 {
            drag((k % 2 == 0 ? -0.5 : 0.3) * readable.height); sleep(1)
            let s = pageSays()
            if let a = s["a"] as? [Any], a.count == 2, let name = a[0] as? String, let top = a[1] as? Int {
                let e = app.webViews.links.matching(NSPredicate(format: "label BEGINSWITH %@", name)).firstMatch
                say("LINK '\(name)': the tool says \(e.exists ? Int(e.frame.minY) : -1), the page \(top), the bar \(isInReach(app.readerLogo))")
            }
        }
        toTheList("conclusion")
        for (k, t) in ["What we simplified", "Glossary", "More advanced", "Sources", "Glossary"].enumerated() {
            into(t, "\(k)_open"); deep(1); shot("\(k)_read")
        }
        into("Glossary", "closed_by_its_own_x", close: true)
    }

    /// 2. The longest part, deep, turned, closed by each of the two X.
    func testTurned() {
        start()
        openEssay(.truck)
        toTheList("ending")
        into("Sources", "open")
        deep(3); shot("deep"); _ = says("deep")
        turn(.landscapeLeft); sleep(2); shot("turned"); _ = says("turned")
        drag(-0.5 * window.height, in: CGRect(x: 0, y: 0, width: window.width, height: window.height)); sleep(1); shot("turned_read_on")
        tapSlimX("turned"); shot("turned_closed_by_the_slim_x")
        into("Words to know", "turned_open")
        turn(.portrait); sleep(2); shot("upright_again"); _ = says("upright again")
        deep(2); shot("upright_deep"); tapSlimX("upright"); shot("closed_by_the_slim_x")
        into("Twelve RAG", "open_a"); into("Twelve RAG", "closed_by_its_own_x", close: true)
    }

    /// 3. A word that stands in Sources, one in an appendix, one in the essay and its Sources, and the first again.
    func testBySearch() {
        start()
        _ = searchInFull(for: "regret")
        shot("results")
        for (k, word) in ["regret", "cabaldon", "ossie", "regret"].enumerated() {
            if k > 0 { searchAgain(for: word); pressSearchKey(); sleep(1) }
            let rows = app.buttons.matching(identifier: "search-row").matching(NSPredicate(format: "label CONTAINS[c] %@", word))
            guard isThere(rows.firstMatch, within: 5) else { shot("\(k)_no_row"); continue }
            let row = word == "ossie" ? rows.allElementsBoundByIndex.last! : rows.firstMatch
            bring(row, "the result for \(word)", in: searchList)
            shot("\(k)_results")
            tap(row, "the result for \(word)")
            articleShown("the article of \(word)"); sleep(3)
            shot("\(k)_landed"); let s = says("result \(word)")
            XCTAssertNotEqual(s["o"] as? String, "", "\(word): its part is open")
            deep(1); shot("\(k)_read_on")
            if k == 1 { tapSlimX("after a result") ; shot("\(k)_closed") }
            goBack(); sleep(1); shot("\(k)_back_in_search")
        }
    }

    /// 4. A link inside Sources to another part, and by an address to one source.
    func testFromPartToPart() {
        start()
        openEssay(.camera)
        goToChapter("apx-d"); closeTheColumn()
        var s = says("Sources")
        for _ in 0..<8 { if let a = s["a"] as? [Any], (a.first as? String) == "Appendix A" { break }; drag(-0.35 * readable.height, speed: 400, hold: 0.5); sleep(1); s = pageSays() }
        shot("link_in_sources")
        let inner = app.webViews.links.matching(NSPredicate(format: "label == 'Appendix A'")).allElementsBoundByIndex.filter { $0.isHittable }.first
        if let inner { tapWhere(inner.frame) }
        sleep(1); shot("from_sources_to_a"); _ = says("from part to part")
        launch(page: Essay.toddler.path + "#src-cowan", probe: Self.probe)
        sleep(2); shot("address_of_a_source"); _ = says("the address of a source")
        closeTheColumn()
        drag(-0.3 * readable.height); sleep(1); tapSlimX("after an address"); shot("closed_after_an_address")
    }

    /// 5. The table wider than the screen, moved sideways by a finger, with the part open.
    func testTableSideways() {
        start()
        openEssay(.camera)
        toTheList("conclusion")
        into("How the adapters")
        var s = pageSays()
        for _ in 0..<12 {
            if let w = s["wide"] as? [Int], w.count == 5, w[0] > 130, CGFloat(w[0]) < window.height * 0.55 { break }
            drag(-0.4 * readable.height, speed: 500, hold: 0.5); sleep(1); s = pageSays()
        }
        shot("wide"); _ = says("the wide table")
        guard let w = s["wide"] as? [Int], w.count == 5 else { return XCTFail("no wide table") }
        let y = window.minY + CGFloat(w[0]) + 60
        move(from: CGPoint(x: window.maxX - 60, y: y), to: CGPoint(x: window.minX + 120, y: y)); sleep(1); shot("wide_moved"); let m = says("moved")
        XCTAssertGreaterThan((m["wide"] as? [Int] ?? [0, 0, 0])[2], 20, "the table moved sideways")
        move(from: CGPoint(x: window.minX + 120, y: y), to: CGPoint(x: window.maxX - 60, y: y)); sleep(1); shot("wide_moved_back")
        XCTAssertTrue(app.readerLogo.exists, "the essay stays")
    }

    /// 6. The iPad's two essays whose list stands in a second column: opened upright and then turned, and opened on its side.
    func testWidths() {
        launch(environment: ["AM_PROBE": Self.probe])
        openEssay(.toddler); goToChapter("ending")
        turn(.landscapeLeft); sleep(2)
        let row = partRow("Sources"); bring(row, "Sources"); shot("opened_upright_then_turned"); _ = says("opened upright, then turned")
        closeTheColumn(); sleep(1); shot("and_without_the_column"); _ = says("without the column")
        leaveTheReader()
        openEssay(.talkingMachine); goToChapter("ch6"); bring(partRow("Small glossary"), "Small glossary"); shot("opened_on_its_side"); _ = says("opened on its side")
    }

    /// 7. A small iPad window with a part open.
    func testSmallWindow() {
        launch()
        makeTheWindowSmall()
        launch(page: Essay.camera.path + "#apx-a", probe: Self.probe)
        sleep(1); shot("landed_by_its_address"); _ = says("landed")
        for _ in 0..<2 { drag(-0.6 * readable.height) }
        sleep(1); shot("deep_bar_away"); _ = says("deep, the bar away")
        showTheBar(); sleep(1); shot("deep_bar_there"); _ = says("deep, the bar there")
        say("BAR logo \(app.readerLogo.frame) window \(window)")
        for _ in 0..<1 { drag(-0.6 * readable.height) }
        sleep(1); shot("deep_again")
        tapSlimX("in a small window"); shot("closed")
        launch(environment: ["AM_PROBE": Self.probe])
        _ = searchInFull(for: "regret")
        let hit = found("search-row", "regret")
        bring(hit, "the result", in: searchList); tap(hit, "the result"); articleShown("the article"); sleep(3); shot("result")
        let back = app.buttons["reader-back"].firstMatch
        deep(1); shot("result_read_on"); showTheBar(); sleep(1)
        say("ARROW \(back.exists ? "\(back.frame)" : "none") window \(window)")
        shot("before_the_arrow"); tap(back, "the arrow"); sleep(1); shot("after_the_arrow")
        XCTAssertTrue(found("search-row", "regret").exists, "the results are back")
    }

    /// 8. Read down fast and slowly into the list, and a part closed at its very end.
    func testReadDown() {
        start()
        openEssay(.folding)
        toTheList("s-why-protein-folding-was-solved-before-shirt-folding")
        for k in 0..<12 {
            let s = pageSays(), top = (s["rows"] as? [Int])?.first ?? 0
            if CGFloat(top) < window.height * 0.8 { break }
            if CGFloat(top) > window.height * 2.2 { flick() } else { drag(-0.3 * readable.height, speed: 250, hold: 0.5); if k % 2 == 0 { shot("slow_\(k)") } }
        }
        shot("in_the_list"); _ = says("in the list")
        into("Sources", "open_b"); deep(2); shot("deep_b"); tapSlimX("deep in Sources"); shot("closed_b")
        into("Sources", "open_b_again")
        for _ in 0..<8 { flick() }
        sleep(1); shot("the_foot"); _ = says("the foot")
        flick(down: false); sleep(1); shot("back_up"); _ = says("back up")
    }

    /// 9. The start after a quit inside a part, on the phone.
    func testQuitInside() {
        start()
        openEssay(.law)
        goToChapter("sec4"); closeTheColumn(); deep(1); _ = says("in section 4")
        goToChapter("appx-b"); closeTheColumn(); deep(2); _ = says("deep in Sources"); shot("before_the_quit")
        sleep(3); XCUIDevice.shared.press(.home); sleep(1); app.terminate()
        launch(.comingBack, environment: ["AM_PROBE": Self.probe])
        articleShown("the essay after the quit", within: 15); sleep(2); shot("after_the_quit"); _ = says("after the quit")
        leaveTheReader(); goTo("Home"); sleep(1); shot("home_strip")
        let strip = app.buttons["continue-reading"].firstMatch
        if strip.exists { say("STRIP \(strip.label)"); tap(strip, "Home's strip"); sleep(3); shot("from_the_strip"); _ = says("from the strip") }
    }
}
