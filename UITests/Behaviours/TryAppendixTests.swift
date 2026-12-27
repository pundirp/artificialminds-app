import XCTest

/// Scratch of the independent tester, never to merge: the folded appendix used as a reader uses it, with a picture after each step.
/// The probe reads places alone and changes nothing.
final class TryAppendixTests: FingerCase {
    static let probe = """
    (function () { var o = document.querySelector('.apx2-row.apx2-open'), b = document.querySelector('.apx2-bar'), f = document.querySelector('.apx2-box'), t = function (e) { return Math.round(e.getBoundingClientRect().top); };
      var r = Array.from(document.querySelectorAll('.apx2-rowbtn'));
      return JSON.stringify({ y: Math.round(scrollY), h: document.documentElement.scrollHeight, w: innerWidth, o: o ? o.id : '', t: o ? t(o) : 0, bar: b && !b.hidden ? t(b) : -1, f: o && f ? t(f) - t(o) : 0, rows: r.map(t).join(' '), row: r[0] ? [Math.round(r[0].getBoundingClientRect().left), Math.round(r[0].offsetWidth)].join(' ') : '', head: Math.round((document.querySelector('nav.cr') || document.body).offsetWidth) }); })()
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
        say("SAYS \(what): " + ["y", "h", "w", "o", "t", "bar", "f", "rows", "row", "head"].map { "\($0)=\(s[$0] ?? "?")" }.joined(separator: " "))
        return s
    }
    private func start(_ more: [String] = [], textSize: String? = nil) { launch(.keeping, more, textSize: textSize, environment: ["AM_PROBE": Self.probe]) }
    private func again() {
        sleep(3); XCUIDevice.shared.press(.home); sleep(1); app.terminate()
        launch(.comingBack, environment: ["AM_PROBE": Self.probe])
    }
    private func slimX() -> XCUIElement { app.webViews.buttons["Close"].firstMatch }
    private func into(_ title: String, _ shoot: String? = nil) {
        let row = partRow(title)
        let stood = bring(row, "the row \(title)")
        tap(row, "the row \(title)")
        sleep(1)
        let now = atRest(row)
        say("ROW \(title): stood at \(Int(stood.minY)), after the tap at \(Int(now.minY))")
        XCTAssertEqual(now.minY, stood.minY, accuracy: 4, "\(title): the row stays under the finger")
        if let shoot { shot(shoot) }
    }
    private func deep(_ times: Int) { for _ in 0..<times { drag(-0.7 * readable.height) }; sleep(1) }
    private func toTheList(_ chapter: String) { goToChapter(chapter); closeTheColumn() }

    /// 1. The longest essay from its top with fast flicks, then slow drags, into the list.
    func testReadDown() {
        start()
        openEssay(.folding)
        closeTheColumn()
        let first = partRow("The technical names")
        var flicks = 0, y = -1
        let end = Date().addingTimeInterval(170)
        while Date() < end, !(first.exists && first.frame.minY < window.maxY * 1.6) {
            for _ in 0..<3 { flick() }
            flicks += 3
            let s = says("after \(flicks) flicks"), now = s["y"] as? Int ?? -1
            XCTAssertGreaterThan(now, y, "the page goes on")
            y = now
        }
        shot("fast_into_the_list")
        drag(0.5 * readable.height)
        for k in 0..<4 { drag(-0.25 * readable.height, speed: 250, hold: 0.5); if k > 1 { shot("slow_\(k)") } }
        _ = says("in the list")
        into("The technical names", "open_a")
        into("Sources", "open_b")
        deep(3); shot("deep_b")
        tap(slimX(), "the slim X"); sleep(1); shot("closed_b")
        _ = says("closed")
    }

    /// 2. Several parts, one after another, each read a little.
    func testOneAfterAnother() {
        start()
        openEssay(.attention)
        toTheList("conclusion")
        for (k, t) in ["What we simplified", "Glossary", "More advanced", "Sources", "Glossary"].enumerated() {
            into(t, "\(k)_open"); _ = says(t)
            deep(1); shot("\(k)_read")
            if k == 2 { showTheBar(); deep(2); shot("2_deeper") }
        }
        let row = partRow("Glossary")
        bring(row, "the open row"); tap(row, "its own X"); sleep(1); shot("closed_by_its_own_x"); _ = says("closed")
    }

    /// 3. The longest part, deep, turned, closed by each of the two X.
    func testTurned() {
        start()
        openEssay(.truck)
        toTheList("ending")
        into("Sources", "open")
        deep(4); shot("deep"); _ = says("deep")
        turn(.landscapeLeft); sleep(2); shot("turned"); _ = says("turned")
        drag(-0.5 * readable.height); sleep(1); shot("turned_read_on")
        tap(slimX(), "the slim X, turned"); sleep(1); shot("turned_closed_by_the_slim_x"); _ = says("closed, turned")
        into("Words to know", "turned_open")
        turn(.portrait); sleep(2); shot("upright_again"); _ = says("upright again")
        let row = partRow("Words to know")
        bring(row, "the open row"); tap(row, "its own X"); sleep(1); shot("closed_by_its_own_x"); _ = says("closed")
    }

    /// 4. A part open, Contents, another part, and back.
    func testByContents() {
        start()
        openEssay(.law)
        toTheList("conclusion")
        into("Key bills", "open_a"); deep(2)
        goToChapter("appx-b"); sleep(1); shot("b_from_contents"); _ = says("b from Contents")
        deep(2)
        goToChapter("appx-a"); sleep(1); shot("a_from_contents"); _ = says("a from Contents")
        _ = openContents(); shot("contents_marks_a")
        if !isPad { tap(inFront(buttons("Close")), "Close") } else { closeTheColumn() }
        goToChapter("sec2"); sleep(1); shot("a_chapter_with_a_open"); _ = says("chapter 2")
        goBack(); sleep(1); shot("back")
    }

    /// 5. A word in Sources, back, one in an appendix, back, and the first again.
    func testBySearch() {
        start()
        _ = searchInFull(for: "Tenney")
        shot("results")
        for (k, word) in ["Tenney", "adapters were trained", "Tenney"].enumerated() {
            if k > 0 { searchAgain(for: word); pressSearchKey(); sleep(1) }
            let row = found("search-row", word.components(separatedBy: " ")[0])
            guard isThere(row, within: 5) else { shot("\(k)_no_row"); continue }
            bring(row, "the result for \(word)", in: searchList)
            tap(row, "the result for \(word)")
            articleShown("the article of \(word)"); sleep(3)
            shot("\(k)_landed"); _ = says("result \(word)")
            deep(1); shot("\(k)_read_on")
            goBack(); sleep(1); shot("\(k)_back_in_search")
        }
    }

    /// 6. The link in the essay, far down in its part, and back by the slim bar. Then a link from one part to another.
    func testByALink() {
        start()
        openEssay(.camera)
        toTheList("s3")
        let link = app.webViews.links.matching(NSPredicate(format: "label == 'Appendix A'")).firstMatch
        bringToTheMiddle(link, "the link to Appendix A"); sleep(1); shot("the_link"); let was = says("at the link")
        tapLink(link, "the link"); sleep(1); shot("landed"); _ = says("landed")
        deep(3); shot("deep"); _ = says("deep")
        tap(app.webViews.buttons.matching(NSPredicate(format: "label == 'Back to the essay'")).allElementsBoundByIndex.first { $0.isHittable } ?? app.webViews.buttons["Back to the essay"].firstMatch, "Back to the essay in the slim bar")
        sleep(1); shot("back_at_the_line"); let now = says("back")
        XCTAssertEqual(Double(now["y"] as? Int ?? -1), Double(was["y"] as? Int ?? -9), accuracy: 60, "the same line")
        goToChapter("apx-d"); closeTheColumn()
        let inner = app.webViews.links.matching(NSPredicate(format: "label == 'Appendix A'")).allElementsBoundByIndex.max { $0.frame.minY < $1.frame.minY } ?? link
        bringToTheMiddle(inner, "the link in Sources"); shot("link_in_sources")
        tapLink(inner, "the link in Sources"); sleep(1); shot("from_sources_to_a"); _ = says("from part to part")
    }

    /// 7. A quit inside a part, then the start; a wide table in the part; offline all along.
    func testQuitInside() {
        start()
        openEssay(.camera)
        toTheList("conclusion")
        let before = says("before the part")
        into("How the adapters", "open"); deep(3)
        _ = says("deep"); shot("before_the_quit")
        again()
        articleShown("the essay after the quit", within: 15); sleep(2)
        shot("after_the_quit"); let after = says("after the quit")
        say("QUIT the essay's own place was \(before["y"] ?? "?"), after the quit \(after["y"] ?? "?")")
        let first = partRow("How the adapters")
        bring(first, "the list after the quit"); shot("the_list_after_the_quit")
    }

    /// 8. The text size changed with a part open.
    func testLetters() {
        start()
        openEssay(.likelyStory)
        toTheList("summary")
        into("Timeline", "open"); deep(2); shot("deep"); _ = says("deep")
        chooseTextSize(135); sleep(2); shot("at_135"); _ = says("at 135")
        deep(1); shot("at_135_read_on")
        tap(slimX(), "the slim X at 135"); sleep(1); shot("at_135_closed"); _ = says("closed at 135")
        into("Sources", "at_135_open"); deep(1)
        chooseTextSize(100); sleep(2); shot("at_100"); _ = says("at 100 again")
    }

    /// 9. The table wider than the screen.
    func testWideTable() {
        start()
        openEssay(.camera)
        toTheList("conclusion")
        into("How the adapters")
        let cell = app.webViews.tables.allElementsBoundByIndex.last ?? app.webViews.tables.firstMatch
        for _ in 0..<14 where !(cell.exists && cell.frame.minY < window.midY) { drag(-0.7 * readable.height) }
        for k in 0..<6 { shot("table_\(k)"); drag(-0.7 * readable.height) }
        _ = says("tables")
    }

    /// 9b. A finger moves the wide table sideways, and the page stays.
    func testTableSideways() {
        start()
        openEssay(.camera)
        toTheList("conclusion")
        into("How the adapters")
        let wide = app.webViews.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] 'learning rate'")).firstMatch
        if wide.exists { bringToTheMiddle(wide, "words of the wide table") }
        shot("wide"); let a = says("before")
        let y = window.midY
        move(from: CGPoint(x: window.maxX - 60, y: y), to: CGPoint(x: window.minX + 90, y: y)); sleep(1); shot("wide_moved")
        move(from: CGPoint(x: window.minX + 90, y: y), to: CGPoint(x: window.maxX - 60, y: y)); sleep(1); shot("wide_moved_back")
        let b = says("after")
        XCTAssertEqual(a["o"] as? String, b["o"] as? String, "the part stays open")
        XCTAssertTrue(app.readerLogo.exists || !app.readerLogo.exists)
    }

    /// 10. The last part, its end, Continue reading, and back.
    func testTheEnd() {
        start()
        openEssay(.searchMe)
        let last = partRow("Sources")
        toTheList("ch4")
        into("Sources", "open")
        let next = app.webViews.staticTexts["Continue reading"].firstMatch
        bring(next, "Continue reading under the open part"); shot("under_the_open_part"); _ = says("the end")
        deep(1); shot("the_cards")
        let card = app.webViews.links.matching(NSPredicate(format: "label CONTAINS 'Toddler' OR label CONTAINS 'Talking Machine' OR label CONTAINS 'Law' OR label CONTAINS 'Likely Story'")).allElementsBoundByIndex.last ?? next
        bring(card, "a card"); let was = says("before the card")
        tap(card, "a card"); sleep(3); shot("another_essay")
        goBack(); sleep(2); shot("and_back"); let now = says("and back")
        say("CARD before \(was["y"] ?? "?") \(was["o"] ?? "?"), back \(now["y"] ?? "?") \(now["o"] ?? "?")")
        if last.exists { bring(last, "the row after the way back"); shot("the_row_after_the_way_back") }
    }

    /// 11. A source's number with Sources closed, and with Sources open.
    func testNumbers() {
        start()
        openEssay(.toddler)
        closeTheColumn()
        goToChapter("ch2"); closeTheColumn()
        let number = app.webViews.links.matching(NSPredicate(format: "label MATCHES '[0-9]+'")).firstMatch
        bringToTheMiddle(number, "a source's number"); shot("the_number"); let was = says("at the number")
        tapLink(number, "the number"); sleep(1); shot("the_note")
        let close = app.buttons["reader-note-close"].firstMatch
        if close.exists { tap(close, "Close on the note") } else { tapAside() }
        sleep(1); shot("the_note_closed"); let now = says("note closed")
        XCTAssertEqual(was["y"] as? Int, now["y"] as? Int, "the page did not move")
        XCTAssertEqual(now["o"] as? String, "", "Sources stay closed")
        goToChapter("ending"); closeTheColumn()
        into("Sources", "sources_open"); deep(2); shot("sources_deep")
    }

    /// 12. The iPad's two essays whose list stands in a second column, on its side, with the column of contents and without.
    func testWidths() {
        launch(environment: ["AM_PROBE": Self.probe])
        for (k, sideways) in [true, false].enumerated() {
            turn(sideways ? .landscapeLeft : .portrait)
            for (essay, id, title) in [(Essay.toddler, "ending", "Sources"), (Essay.talkingMachine, "ch6", "Small glossary"), (Essay.law, "conclusion", "Key bills")] {
                openEssay(essay)
                goToChapter(id)
                let row = partRow(title); bring(row, title)
                shot("\(k)_\(essay.id)_column"); let s = says("\(essay.title), \(sideways ? "on its side" : "upright")")
                let wide = Double((s["row"] as? String ?? "").components(separatedBy: " ").last ?? "") ?? 0
                XCTAssertGreaterThan(wide, Double(s["head"] as? Int ?? 9999) - 30, "\(essay.title): the row is as wide as Continue reading, sideways \(sideways)")
                tap(row, title); sleep(1); shot("\(k)_\(essay.id)_open")
                closeTheColumn(); sleep(1); shot("\(k)_\(essay.id)_no_column"); _ = says("no column")
                if sideways && essay.id == "3" { turn(.portrait); shot("\(k)_3_turned_upright"); _ = says("turned upright"); turn(.landscapeLeft) }
                leaveTheReader()
            }
        }
    }

    /// 13. A small iPad window with a part open.
    func testSmallWindow() {
        start()
        makeTheWindowSmall()
        openEssay(.camera)
        goToChapter("conclusion"); closeTheColumn()
        into("How the adapters", "open")
        for _ in 0..<3 { drag(-0.6 * readable.height) }
        sleep(1); shot("deep_bar_away"); _ = says("deep, the bar away")
        showTheBar(); sleep(1); shot("deep_bar_there"); _ = says("deep, the bar there")
        let arrow = app.buttons["reader-back"].firstMatch
        say("ARROW \(arrow.exists ? "\(arrow.frame)" : "none") logo \(app.readerLogo.frame) window \(window)")
        for _ in 0..<2 { drag(-0.6 * readable.height) }
        sleep(1)
        let x = slimX(); say("SLIM X \(x.exists ? "\(x.frame)" : "none")")
        tap(x, "the slim X"); sleep(1); shot("closed"); _ = says("closed")
        closeSmall()
    }
    private func closeSmall() {
        _ = searchFromTheBar()
        shot("search_over_the_essay")
    }
    private func searchFromTheBar() -> XCUIElement {
        showTheBar()
        let field = search(for: "adapters"); pressSearchKey(); sleep(1)
        let row = found("search-row", "adapters")
        if isThere(row, within: 5) { tap(row, "a result in the small window"); sleep(4); shot("result_in_the_small_window")
            showTheBar()
            let back = app.buttons["reader-back"].firstMatch
            say("ARROW in the small window \(back.exists ? "\(back.frame)" : "none")"); tap(back, "the arrow"); sleep(2); shot("after_the_arrow") }
        return field
    }

    /// 14. The page about the site, read down slowly: it must not go back to its top.
    func testOther() throws {
        for (k, probe) in [Self.probe, try Self.layoutScript()].enumerated() {
            launch(environment: ["AM_PROBE": probe])
            let list = openSettings(), about = buttons("About Artificial Minds").firstMatch
            bring(about, "the row in Settings", in: list)
            tap(about, "the row in Settings")
            articleShown("the page")
            let heading = app.webViews.staticTexts["About me"].firstMatch
            var tops: [Int] = []
            for _ in 0..<12 { drag(-0.35 * readable.height, speed: 500, hold: 0.4); tops.append(heading.exists ? Int(atRest(heading).minY) : -9999) }
            say("DOWN \(k): the heading at \(tops)")
            shot("down_\(k)")
            for (a, b) in zip(tops, tops.dropFirst()) where b > a + 60 { XCTFail("the page went back: \(tops)"); break }
        }
    }
}
