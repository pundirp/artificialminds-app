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

    private func strip() -> String {
        goTo("Home")
        let e = app.buttons["continue-reading"].firstMatch
        bring(e, "Home's strip")
        return e.label
    }
    /// 1. In the middle of an essay a reader looks at its Sources by Contents, closes them by the X, and leaves. And the same without the X.
    func testPlaceAfterTheX() {
        for (k, essay, part, close) in [(0, Essay.toddler, "sources", false), (1, Essay.law, "appx-b", true)] {
            launch(environment: ["AM_PROBE": Self.probe])
            openEssay(essay)
            goToChapter(essay.id == "3" ? "ch2" : "sec2"); closeTheColumn()
            read(for: 24)
            let was = says("reading \(essay.title)"); shot("\(k)_reading")
            goToChapter(part); closeTheColumn(); deep(1); shot("\(k)_sources")
            if close { tapSlimX("closed"); shot("\(k)_closed") }
            sleep(3)
            leaveTheReader()
            let offered = strip(); shot("\(k)_home")
            say("OFFERED \(k) after \(essay.title), X \(close): \(offered)")
            XCTAssertTrue(offered.contains(essay.title), "\(essay.title), X \(close): Home offers '\(offered)'")
            openEssay(essay); sleep(2); shot("\(k)_opened_again")
            let now = says("opened again \(essay.title)")
            XCTAssertEqual(Double(now["y"] as? Int ?? -1), Double(was["y"] as? Int ?? -9), accuracy: 1200, "\(essay.title), X \(close): the place")
        }
    }

    /// 2. An iPad window of about half the screen, and the smallest, with a part open.
    func testSmallWindow() {
        launch()
        makeTheWindowSmall()
        launch(page: Essay.camera.path + "#apx-a", probe: Self.probe)
        for k in 0..<2 {
            if k == 1 {
                let w = window
                move(from: CGPoint(x: w.maxX - 6, y: w.maxY - 6), to: CGPoint(x: w.maxX + 260, y: w.maxY + 330), rest: 0.1, hold: 0.4); sleep(2); knownWindow = nil
                say("WINDOW now \(window)")
            }
            let part = CGRect(x: window.minX, y: window.minY + 130, width: window.width, height: window.height - 180)
            for _ in 0..<2 { drag(-0.7 * part.height, from: CGPoint(x: part.midX, y: part.maxY - 10)) }
            sleep(1); shot("\(k)_bar_away"); let s = says("bar away")
            say("WINDOW \(window) slim bar at \(s["bar"] ?? "?")")
            drag(60, from: CGPoint(x: part.midX, y: part.midY), speed: 300); sleep(1); shot("\(k)_bar_there"); _ = says("bar there")
        }
        tapSlimX("in the window"); shot("closed")
    }
}
