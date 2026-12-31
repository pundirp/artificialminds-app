import XCTest

final class ContentsTests: FingerCase {
    /// A tap on a chapter in Contents sets the chapter's heading under the bar, and Contents marks that chapter. Its number is the page's.
    func testAChapterLandsUnderTheBarAndIsMarked() {
        launch()
        openEssay(.law)
        let chapter = "Outside the United States"
        goToChapter("sec3")
        let bar = readable.minY, middle = window.midY
        var at: [CGRect] = []
        until("the heading '\(chapter)' stands between the bar and the middle of the screen, seen at \(at)") {
            at = pageItems().filter { $0.type == .staticText && $0.label == chapter && $0.frame.height > 4 }.map(\.frame)
            return at.contains { $0.minY >= bar - 2 && $0.midY < middle }
        }
        let row = openContents().buttons["contents-sec3"].firstMatch
        until("Contents marks the chapter '\(chapter)'") { row.exists && row.isSelected }
        XCTAssertEqual(row.value as? String, "3", "the chapter has the number that the page prints over it, Section 3")
    }

    /// Contents has the article's card, then its chapters and the appendix in order with their numbers. A chapter's row marks it, the card goes
    /// to the top, a part of the appendix stands open where it lands, and the twelve networks
    /// stand on the edge of their chapter, each marked when it was tapped. The dot wraps no words anew. An article whose page lists numbered sections has them too, one
    /// step in under their chapters, and one of them lands under the bar and is marked as a chapter is.
    func testContentsHoldsTheArticlesCardAndItsParts() {
        launch(page: Essay.likelyStory.path)
        var list = openContents()
        let card = list.buttons["contents-card"].firstMatch
        XCTAssertEqual(card.label, Essay.likelyStory.title, "the card names the article")
        XCTAssertEqual(card.value as? String, "5", "the card has the article's number")
        let rows = everything().filter { $0.type == .button && $0.id.hasPrefix("contents-") && $0.id != "contents-card" }.map(\.id)
        XCTAssertEqual(rows, ["clues", "mimic", "catch", "detector-limits", "watermark", "planted", "checker", "designs", "who-watermarks", "watermark-limits", "record", "history-looks", "history-limits", "both", "humanizers", "summary", "visits", "sources", "timeline"].map { "contents-" + $0 }, "its parts in order")
        XCTAssertEqual(rows.map { list.buttons[$0].firstMatch.value as? String ?? "" }, ["1", "1.1", "1.2", "1.3", "2", "2.1", "2.2", "2.3", "2.4", "2.5", "3", "3.1", "3.2", "", "", "", "A", "B", "C"], "their numbers")
        goToChapter("who-watermarks")
        list = openContents()
        XCTAssertEqual(marked, ["who-watermarks"], "the section tapped is marked")
        bring(card, "the article's card", in: list.frame.intersection(window))
        tap(card, "the article's card")
        settledLook(pagePart)
        _ = openContents()
        until("nothing is marked at the article's title, and not \(marked)") { marked.isEmpty }

        launch(page: Essay.law.path)
        list = openContents()
        let law = everything().filter { $0.type == .button && $0.id.hasPrefix("contents-") && $0.id != "contents-card" }
        XCTAssertEqual(law.map { app.buttons[$0.id].firstMatch.value as? String ?? "" },
                       ["1", "1.1", "1.2", "2", "2.1", "2.2", "2.3", "2.4", "2.5", "3", "3.1", "3.2", "3.3", "3.4", "4", "4.1", "4.2", "4.3", "5", "5.1", "5.2", "", "A", "B"],
                       "the numbers that the page prints over its chapters and sections")
        let one = list.buttons["contents-sec1"].firstMatch, inner = list.buttons["contents-ch1"].firstMatch
        let edge = titleStart(bring(one, "the first chapter of the Law", in: list.frame.intersection(window)), numbered: true)
        XCTAssertGreaterThan(titleStart(bring(inner, "its first section", in: list.frame.intersection(window)), numbered: true), edge + 25, "a section stands one step in")
        // The dot comes to a row whose words nearly fill it. They stay as they are, and so does all under them.
        let tight = isPad ? "ch6b" : "ch11", before = words(of: tight)
        goToChapter(tight)
        let title = isPad ? "Can an AI be an inventor?" : "Who pays when an AI messes up"
        until("the section's title stands under the bar") {
            pageItems().contains { $0.type == .staticText && $0.label == title && $0.frame.height > 4 && $0.frame.minY >= readable.minY - 2 && $0.frame.midY < window.midY }
        }
        _ = openContents()
        until("the row is marked, and not \(marked)") { marked == [tight] }
        let after = words(of: tight)
        XCTAssertEqual(after.size.height, before.size.height, accuracy: 1, "the row of 2.5, or 4.1 on a phone, is as high with its mark as without")
        XCTAssertLessThan(after.look.differs(from: before.look), 0.01, "and its words wrap where they did")
        goToChapter("appx-b")
        until("the sources stand open where Contents lands") { pageWordsInSight().contains { $0.label.contains("Laws, bills and official") } }
        let sources = partRow("Sources")
        until("their title stands under the bar, it stands at \(sources.frame)") { sources.frame.minY >= readable.minY - 2 && sources.frame.midY < window.midY }
        _ = openContents()
        until("the open part is marked, and not \(marked)") { marked == ["appx-b"] }
        if !isPad { tap(inFront(buttons("Close")), "Close in Contents"); goes(app.scrollViews["contents-list"].firstMatch, "Contents, after Close") }
        tap(sources, "the row of the open part")
        until("the part is closed") { !pageHas("Laws, bills and official") }
        _ = openContents()
        until("with the part closed the essay's last chapter is marked, and not \(marked)") { marked == ["conclusion"] }

        launch(page: Essay.folding.path)
        list = openContents()
        let chapter = list.buttons["contents-s-the-dozen-networks"].firstMatch, network = list.buttons["contents-n1"].firstMatch
        bring(network, "the first network in Contents", in: list.frame.intersection(window))
        XCTAssertEqual(titleStart(atRest(network), numbered: true), titleStart(chapter.frame, numbered: true), accuracy: 3, "the words of all rows start on one line")
        goToChapter("n1")
        _ = openContents()
        until("the network tapped is marked, and not \(marked)") { marked == ["n1"] }
    }

    /// A link that leads to a chapter has it marked in Contents, as a tap on its row has. Under the chapters stand the cards of that essay's
    /// experiments, and each opens its own.
    func testAChapterOpenedByItsAddressIsMarked() {
        launch(page: Essay.searchMe.path + "#ch2")
        let list = openContents()
        until("a chapter opened by its address is marked, and not \(marked)", within: 5) { marked == ["ch2"] }
        let edges = atRest(list.buttons["contents-card"].firstMatch)
        experimentCards("contents-", inARow: isPad ? 2 : 3, in: list.frame.intersection(window), margins: edges.minX...edges.maxX) { _ = openContents() }
    }

    /// Beside the page on an iPad the mark goes with the page as it is flicked, and also under a finger that never lifts.
    func testTheMarkFollowsThePage() throws {
        try XCTSkipUnless(isPad, "Contents stands beside the page on an iPad alone")
        launch(page: Essay.finch.path)
        _ = openContents()
        XCTAssertEqual(marked, [], "nothing is marked at the title")
        var marks: [String] = []
        let end = Date().addingTimeInterval(45), last = "the-story-was-a-transformer-acted-out-in-a-country-house"
        while marks.last != last, Date() < end {
            flick()
            if let m = marked.first, m != marks.last { marks.append(m) }
        }
        XCTAssertGreaterThanOrEqual(marks.count, 4, "the mark moves with the page: \(marks)")
        XCTAssertEqual(marks.last, last, "the last chapter is marked at the page's end")
        settledLook(pagePart)
        XCTAssertEqual(marked.first, last, "and stays marked when the page rests")

        goToChapter("plodd-had-every-fact-in-the-case-and-no-case-at-all")
        let part = readable, from = CGPoint(x: part.minX + part.width * 0.62, y: part.minY + 60)
        move(from: from, to: CGPoint(x: from.x, y: part.maxY - 40), speed: 150, hold: 1)
        let lifted = Date().timeIntervalSince1970, word = "contents passing a-clockmaker-is-dead"
        let told = app.staticTexts.matching(NSPredicate(format: "identifier ENDSWITH '-trace' AND label CONTAINS %@", word)).firstMatch
        appears(told, "the app's word that it marked the chapter above")
        let at = told.label.components(separatedBy: "\n").first { $0.contains(word) }?.split(separator: " ").last.flatMap { Double($0) } ?? .infinity
        XCTAssertLessThan(at, lifted - 3, "the chapter was marked while the finger still moved")

        // Numbered sections take the mark in their turn, each row whole inside the column.
        launch(page: Essay.attention.path)
        let list = openContents(), column = list.frame
        let rows = everything().filter { $0.type == .button && $0.id.hasPrefix("contents-") }
        XCTAssertEqual(rows.count, 17, "the card, four chapters, their eight sections and the appendix")
        for r in rows { XCTAssertTrue(r.frame.minX >= column.minX && r.frame.maxX <= column.maxX, "\(r.label) stands inside the column, at \(r.frame) in \(column)") }
        let order = rows.map { String($0.id.dropFirst("contents-".count)) }
        // A drag can go by a short section and end in the next one, so the app's own word of each mark on the way counts too.
        goToChapter("big-picture")
        var walked: [String] = [], read = passed().last?.at ?? 0
        let latest = Date().addingTimeInterval(45)
        while walked.last != "attention", Date() < latest {
            drag(-0.7 * readable.height, from: CGPoint(x: pagePart.midX, y: readable.maxY - 40), speed: 900, hold: 0.2)
            settledLook(pagePart, most: 1.5)
            let way = passed()
            for m in way.filter({ $0.at > read }).map(\.id) + marked where m != walked.last { walked.append(m) }
            read = way.last?.at ?? read
        }
        say("the mark went \(walked)")
        XCTAssertEqual(walked.filter { ["job", "vectors", "stack", "layer", "attention"].contains($0) }, ["job", "vectors", "stack", "layer", "attention"],
                       "the mark goes through every section of the first two chapters, once each: \(walked)")
        let places = walked.compactMap(order.firstIndex(of:))
        XCTAssertEqual(places, places.sorted(), "in their order")
    }

    /// How large a row of Contents is, and a picture of its words, without the place of the dot at its right end.
    private func words(of id: String) -> (size: CGSize, look: Look) {
        let list = openContents(), row = list.buttons["contents-" + id].firstMatch
        let f = bring(row, "the row \(id) in Contents", in: list.frame.intersection(window))
        return (f.size, settledLook(CGRect(x: f.minX, y: f.minY + 4, width: f.width - 16, height: f.height - 8)))
    }

    /// The chapters that the app marked while the page moved, and when, in its own words. It keeps its last 60 lines.
    private func passed() -> [(id: String, at: Double)] {
        let told = app.staticTexts.matching(NSPredicate(format: "identifier ENDSWITH '-trace' AND label CONTAINS 'contents passing '")).firstMatch
        guard told.exists else { return [] }
        return told.label.components(separatedBy: "\n").compactMap { line in
            let words = line.components(separatedBy: "contents passing ").last?.components(separatedBy: " at ") ?? []
            return words.count == 2 ? Double(words[1]).map { (words[0], $0) } : nil
        }
    }

    /// At the largest text Contents opens with its marked row in sight, also far down the list and when the phone turns under it. An iPad
    /// has a sheet then in place of its column, and its heading stands on one line.
    func testContentsOpensWithTheMarkedRowInSight() {
        launch(textSize: "AccessibilityXXXL")
        // The last row of a long list, and the longest section, whose number stands in its line there.
        for (essay, id) in [(Essay.attention, "feedforward"), (.law, "appx-b")] {
            openEssay(essay)
            theMarkedRowIsInSight(id)
            tap(inFront(buttons("Close")), "Close in Contents")
            goes(app.scrollViews["contents-list"].firstMatch, "Contents, after Close")
            showTheBar()
            leaveTheReader()
        }
    }

    private func theMarkedRowIsInSight(_ id: String) {
        XCTAssertFalse(app.scrollViews["contents-list"].firstMatch.exists, "no column of contents at the largest text")
        goToChapter(id)
        // No finger moves the list between its opening and the look at it.
        let list = openContents(), row = list.buttons["contents-" + id].firstMatch, heading = any("contents-heading")
        XCTAssertGreaterThan(heading.frame.width, heading.frame.height * 2, "the heading Contents stands on one line")
        func inSight(_ when: String, line: UInt = #line) {
            until("the marked row is in sight \(when), it stands at \(row.exists ? row.frame : .null) in \(list.frame)", line: line) {
                row.exists && row.isSelected && isInReach(row) && row.frame.minY >= list.frame.minY - 2 && row.frame.maxY <= list.frame.maxY + 2
            }
        }
        inSight("as Contents opens")
        XCTAssertEqual(layoutFaults().faults, [], "Contents at the largest text")
        guard !isPad else { return say("an iPad's sheet has room for the row on every side") }
        for side in [UIDeviceOrientation.landscapeRight, .portrait] {
            turn(side)
            inSight("after a turn")
        }
    }

    /// A finger that rests on a row of Contents and then scrolls, or slides sideways, opens nothing. The first drag moves the list under its
    /// heading, and a tap still opens the chapter.
    func testAFingerThatScrollsOverContentsOpensNothing() {
        launch(page: Essay.truck.path, probe: Self.place)
        let list = openContents(), part = list.frame.intersection(window), heading = any("contents-heading"), top = heading.frame.minY
        settledLook(pagePart)
        let place = pagePlace(), first = list.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'contents-' AND identifier != 'contents-card'")).firstMatch
        let stood = first.frame.minY
        func check(_ what: String, line: UInt = #line) {
            XCTAssertTrue(list.exists, "\(what): Contents went away", line: line)
            XCTAssertEqual(pagePlace(), place, accuracy: 10, "\(what): the page moved", line: line)
        }
        for (rest, by) in [(0.05, 200), (0.15, 30), (0.3, 30), (0.6, 60)] as [(Double, CGFloat)] {
            drag(-by, in: part, rest: rest, speed: 400)
            check("a finger that rested \(rest) seconds and scrolled by \(by)")
        }
        let last = list.buttons["contents-sources"].firstMatch
        if last.exists, part.contains(last.frame), first.exists, first.frame.minY == stood { say("the whole list fits, so it has no way to go") } else {
            XCTAssertTrue(!first.exists || first.frame.minY < stood - 10, "the list follows the finger")
        }
        XCTAssertEqual(heading.frame.minY, top, accuracy: 3, "its heading stays")
        for (from, to) in [(0.1, 0.8), (0.8, 0.2)] as [(CGFloat, CGFloat)] {
            move(from: CGPoint(x: part.minX + part.width * from, y: part.midY), to: CGPoint(x: part.minX + part.width * to, y: part.midY))
            check("a finger that slid sideways")
        }
        let wanted = list.buttons["contents-sources"].firstMatch
        bring(wanted, "Sources in Contents", in: part)
        tap(wanted, "Sources in Contents")
        until("a tap still opens the chapter") { pagePlace() > place + 300 }
    }

    /// The iPad's column can be closed: the chapter stays at the top, and the text stands in the middle of the room with the column and without.
    /// A card of an experiment on the essay's own page opens it, and Close comes back to the card.
    func testClosingTheColumnKeepsTheChapter() throws {
        try XCTSkipUnless(isPad, "a phone has no column of contents")
        for side in [UIDeviceOrientation.portrait, .landscapeLeft] {
            launch(page: Essay.toddler.path, probe: """
            (function () { var h = Array.from(document.querySelectorAll('h2')).filter(function (e) { return e.getClientRects().length && !e.closest('details, figure, nav.cr, #site-menu, #share-panel'); }).pop();
              var r = h.getBoundingClientRect(); return JSON.stringify({ wide: document.documentElement.clientWidth, off: Math.abs(Math.round(r.left - (document.documentElement.clientWidth - r.right))) }); })()
            """)
            turn(side)
            let chapter = openContents().buttons["contents-ch4"].firstMatch.label, beside = pageSays()
            XCTAssertLessThanOrEqual(beside["off"] as? Int ?? 99, 2, "the text stands in the middle beside the column")
            goToChapter("ch4")
            closeTheColumn()
            until("the chapter '\(chapter)' stays at the top when the column closes") {
                pageItems().contains { $0.type == .staticText && $0.label == chapter && $0.frame.minY > window.minY && $0.frame.minY < window.midY }
            }
            var alone: [String: Any] = [:]
            until("the page has the whole window") { alone = pageSays(); return (alone["wide"] as? Int ?? 0) > (beside["wide"] as? Int ?? .max) }
            XCTAssertLessThanOrEqual(alone["off"] as? Int ?? 99, 2, "the text stands in the middle without the column")
        }
    }

    /// On the page itself, on an iPad: the essay of the experiments has their cards under its own Contents.
    func testACardOnTheEssaysPageOpensItsExperiment() throws {
        try XCTSkipUnless(isPad, "a phone opens the lowest link, in experiment-and-its-essay")
        launch(page: Essay.searchMe.path + "#ch1")
        guard let card = highestLink("Where the Light Begins") else { return XCTFail("the essay has no card of its experiment") }
        bring(card, "the essay's card of its experiment")
        tap(card, "the essay's card of its experiment")
        appears(app.webViews.sliders.firstMatch, "the experiment, by its card on the page", within: Self.patience)
        tap(inFront(buttons("Close")), "Close in the experiment")
        until("the card is in reach after Close") { isInReach(card) }
    }

    /// Duet's third walk, N4: a row of an article's own list of contents stayed underlined after a finger had scrolled over
    /// it, as if it had been chosen.
    func testAFingerThatScrollsOverARowLeavesNoMark() {
        launch(.fresh, environment: ["AM_PROBE": Self.rowsScript])
        openEssay(.toddler)
        let words = "45 million words against"
        let article = rowsAfterAFinger(over: app.webViews.links.matching(NSPredicate(format: "label CONTAINS %@", words)).firstMatch, words, trace: "reader-trace-tail")
        XCTAssertTrue(article.hasSuffix("changed: none"), "a row of the article looks other than before the finger scrolled over it: \(article)")
    }

    /// In an experiment the row stayed red as well.
    func testAFingerThatScrollsOverAnExperimentsRowLeavesNoMark() {
        // The last screen of The Grammar Trap is long, and the line under its button to take it again gets darker under a mouse.
        launch(.fresh, environment: ["AM_PROBE": "(function () { return document.body.classList.contains('done') ? \(Self.rowsScript.trimmingCharacters(in: .whitespacesAndNewlines)) : \(Self.experiment.trimmingCharacters(in: .whitespacesAndNewlines)); })()"])
        openExperiment("grammar-trap")
        let name = pageSays()["again"] as? String ?? "?"
        for _ in 0..<4 { press(part: "answer") }
        press(part: "on")
        let experiment = rowsAfterAFinger(over: pressable(name), name, trace: "experiment-trace-tail")
        XCTAssertTrue(experiment.hasSuffix("changed: none"), "a row of the experiment looks other than before the finger scrolled over it: \(experiment)")
    }

    /// The app runs this in its page. From then on the page looks at its rows thirty times a second: which row WebKit counts
    /// as pointed at, and which row has another color or line than when the page came. WebKit points at a row while a finger
    /// is on it, and when the finger lifts the mark goes, stays or jumps to the row that has come to that place. So both are
    /// kept from the first touch on. A row that a finger holds down (`am-held`) shows that it is held,
    /// which is no mark. One that is still held when the page gives its answer counts as changed: the last answer comes long after the finger has gone.
    private static let rowsScript = """
    (function () {
    if (!window.amRows) {
      var rows = Array.from(document.querySelectorAll('nav.contents a, .contents a, #over'));
      if (!rows.length) return '';
      var look = function (a) {
        return [a].concat(Array.from(a.querySelectorAll('*'))).map(function (e) {
          var s = getComputedStyle(e); return s.color + s.textDecorationLine + s.textDecorationColor + s.borderBottomColor;
        }).join();
      };
      var first = rows.map(look), name = function (a) { return a.textContent.replace(/\\s+/g, ' ').trim().slice(0, 40); };
      window.amRows = { touched: [], changed: [], rows: rows, name: name };
      setInterval(function () {
        rows.forEach(function (a, i) {
          if (a.matches(':hover') && amRows.touched.indexOf(name(a)) < 0) amRows.touched.push(name(a));
          if (!a.matches('.am-held') && look(a) !== first[i] && amRows.changed.indexOf(name(a)) < 0) amRows.changed.push(name(a));
        });
      }, 30);
    }
    var held = amRows.rows.filter(function (a) { return a.matches('.am-held'); }).map(amRows.name).filter(function (n) { return amRows.changed.indexOf(n) < 0; });
    return 'ROWS touched: ' + (amRows.touched.join('; ') || 'none') + ', changed: ' + (amRows.changed.concat(held).join('; ') || 'none');
    })()
    """

    /// A finger lands on the row, scrolls the page and rests before it lifts. Returns what the page then says of its rows.
    private func rowsAfterAFinger(over row: XCUIElement, _ words: String, trace: String) -> String {
        let what = "the row '\(words)'"
        let stood = bringToTheMiddle(row, what)
        // The first of the row's lines: between two lines there may be nothing to touch.
        // Near the end of a page it stands under the middle, and the page goes back alone.
        drag((stood.midY > readable.midY + 40 ? 0.12 : -0.2) * readable.height, from: CGPoint(x: stood.minX + 30, y: stood.minY + 10), speed: 400, hold: 0.5)
        XCTAssertGreaterThan(abs(atRest(row).minY - stood.minY), 20, "\(what): the finger on it scrolled the page")
        func says() -> String {
            any(trace).label.components(separatedBy: "\n").last { $0.contains("ROWS touched") }?.components(separatedBy: "PROBE ").last ?? "nothing"
        }
        // Without this the test would prove nothing: the fault needs a row that WebKit counts as pointed at.
        until("WebKit points at \(what), the page says '\(says())'") {
            says().components(separatedBy: ", changed:")[0].contains(words.prefix(12))
        }
        sleep(1)                             // a style may change over a quarter of a second
        say("\(what): \(says())")
        return says()
    }
}
