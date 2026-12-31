import XCTest

final class ReadingTests: FingerCase {
    /// An essay opens from Latest and a finger flicks through it to its end: the page moves at every flick, no screen on
    /// the way is empty, and the end offers what to read next.
    func testAnEssayCanBeReadToItsEnd() {
        launch()
        openEssay(.finch)
        XCTAssertGreaterThanOrEqual(roomOverTheTitle(Essay.finch.title), 0, "the title begins behind the bar")
        let end = app.webViews.staticTexts["Continue reading"].firstMatch
        appears(end, "the end of the essay, somewhere down the page")
        let part = pagePart, room = readable, far = end.frame.minY
        XCTAssertGreaterThan(far, room.height * 6, "the whole essay is there: its end is \(Int(far)) points down")
        var last = settledLook(part), flicks = 0
        let stop = Date().addingTimeInterval(110)
        while !room.contains(CGPoint(x: end.frame.midX, y: end.frame.maxY)) {
            guard Date() < stop else { return XCTFail("after \(flicks) flicks the end of the essay is still \(Int(end.frame.minY)) points away") }
            let away = end.frame.minY - room.maxY
            if away < -room.height { drag(0.6 * room.height) }               // the last flick went past it
            else if away < room.height { drag(-0.6 * room.height) } else { flick() }
            flicks += 1
            var now = settledLook(part, most: 3)
            if now.ink < Self.blankInk { sleep(1); now = look(part) }        // the web view may still be drawing
            XCTAssertGreaterThan(now.ink, Self.blankInk, "after \(flicks) flicks the screen is empty")
            XCTAssertGreaterThan(now.differs(from: last), Self.sameLook, "flick \(flicks) did not move the page, and its end is \(Int(end.frame.minY)) points away")
            last = now
        }
        say("the end, \(Int(far)) points down, reached with \(flicks) flicks")
        drag(-0.6 * room.height)
        let next = pageItems().filter { $0.type == .link && $0.frame.minY > end.frame.minY && room.contains($0.middle) }
        XCTAssertFalse(next.isEmpty, "links to other essays stand on the screen under Continue reading")
    }

    /// At an essay's end stand four other essays with their pictures, and Load more brings the rest. One opens its essay, and a swipe back
    /// finds this essay's end as it was left. The words "Artificial Minds" stand beside "Share this article", with room for a
    /// finger, and go Home as the logo does: with every card closed.
    func testTheEndOfAnEssayLeadsOn() {
        launch(environment: ["AM_PROBE": """
        (function () { var all = Array.from(document.querySelectorAll('nav.cr li')).filter(function (e) { return e.getClientRects().length; });
          return JSON.stringify({ cards: all.length, bad: all.filter(function (e) { var i = e.querySelector('img'); return !i || i.complete && !i.naturalWidth; }).length }); })()
        """])
        openFromItsCard(.likelyStory)
        goToChapter("summary")
        let more = app.webViews.buttons["Load more"].firstMatch
        bring(more, "Load more at the essay's end")
        XCTAssertGreaterThanOrEqual(more.frame.height, 43.5, "Load more is a finger's size")
        func cards(_ number: Int, _ when: String, line: UInt = #line) {
            var said: [String: Any] = [:]
            until("\(number) essays stand under Continue reading \(when), the page says \(said)", line: line) { said = pageSays(); return said["cards"] as? Int == number }
            XCTAssertEqual(said["bad"] as? Int, 0, "every essay there has its picture \(when)", line: line)
        }
        cards(4, "at first")
        tap(more, "Load more")
        cards(Essay.all.count, "after Load more: the others and the Gallery")
        XCTAssertFalse(isInReach(more), "Load more has gone")
        let law = cardAtTheEnd(.law)
        bring(law, "the Law at the essay's end")
        let stood = atRest(law)
        tapLink(law, "the Law at the essay's end")
        pageShown(.law)
        goBack()
        until("the essay's end is in sight again") { isInReach(law) }
        XCTAssertEqual(atRest(law).minY, stood.minY, accuracy: 12, "the essay's end stands where it was left")

        let share = app.pageShare
        bring(share, "Share this article at the essay's end")
        // Its name for VoiceOver is the website's: "Artificial Minds, the main site".
        let words = app.webViews.links.matching(NSPredicate(format: "label BEGINSWITH 'Artificial Minds, '")).firstMatch
        appears(words, "the words Artificial Minds at the essay's end")
        let w = atRest(words), s = atRest(share)
        say("the words \(w), Share \(s)")
        XCTAssertEqual(w.midY, s.midY, accuracy: 3, "the words stand on the line of Share this article")
        XCTAssertLessThan(w.maxX, s.minX, "the words stand at the left, Share at the right")
        // The link's frame is that of its words. Its room is 44 points high: a finger near its upper edge reaches it too.
        tapOver(words, up: 20, "the words Artificial Minds, near the upper edge of their room")
        homeIsFresh("after a tap on the words at an essay's end")
    }

    /// The app is quit in the middle of an essay and comes back to the same essay at the same place, in the text size the
    /// reader chose. The reader stands in a paragraph that is longer than a phone's screen, so no line starts in sight.
    func testAQuitKeepsThePlaceAndTheTextSize() {
        launch(.keeping)
        openEssay(.likelyStory)
        chooseTextSize(135)
        let words = app.webViews.staticTexts.matching(NSPredicate(format: "label CONTAINS 'until each drop seemed'")).firstMatch
        let paragraph = bringToTheMiddle(words, "the paragraph about the tent"), room = readable
        if !isPad { XCTAssertTrue(paragraph.minY < room.minY && paragraph.maxY > room.maxY, "the paragraph fills the screen, from \(paragraph.minY) to \(paragraph.maxY)") }
        guard let mark = whereTheReaderStands() else { return }
        let before = lineWidths()
        quitAndComeBack()
        pageShown(.likelyStory, within: Self.patienceAtStart)
        let size = growth(before, lineWidths())
        XCTAssertEqual(size, 1, accuracy: 0.02, "after the quit the letters are as large as the reader chose, not \(size) times that")
        standsWhereItStood(mark, "after the quit")
    }

    /// An update that changed an article keeps the reader's place in it. The reader of the Law stops at the heading
    /// "Tennessee". The words stand on that page several times, first in a closed list, and there the app of 24 December
    /// lost the place and opened the article at its top. The next start carries the page with new paragraphs above the
    /// place and other words at the place itself. It does not cover an update of the app: the build stays the same.
    func testAChangedPageKeepsThePlace() throws {
        launch(.keeping)
        openEssay(.law)
        goToChapter("sec2")
        let page = app.webViews.staticTexts
        let words = page.matching(NSPredicate(format: "label BEGINSWITH 'Under Tennessee'")).firstMatch
        bring(words, "the words under Tennessee")
        stand(words, at: 115, "the words under Tennessee")
        func heading(near y: CGFloat) -> CGRect? {
            pageItems().filter { $0.type == .staticText && $0.label == "Tennessee" && $0.frame.height > 4 }.map(\.frame)
                .min { abs($0.minY - y) < abs($1.minY - y) }
        }
        let before = try XCTUnwrap(heading(near: words.frame.minY), "the heading Tennessee")
        let mark = try XCTUnwrap(pageItems().first { $0.label.hasPrefix("California took a narrower approach") }, "the words of the next section")
        XCTAssertLessThan(abs(before.minY - words.frame.minY), 90, "the heading stands at its words")
        let new = "A paragraph that came with the update, above the place where the reader stopped. "
        let edits = [["<p class=\"r-body\">Idaho passed the first law", String(repeating: "<p class=\"r-body\">" + new + new + new + "</p>", count: 4) + "<p class=\"r-body\">Idaho passed the first law"],
                     ["<p class=\"r-body\">Utah’s ban reaches", "<p class=\"r-body\">The ban in Utah reaches"],
                     ["<p class=\"r-body\">Under Tennessee’s law, from Apr 2026,", "<p class=\"r-body\">By the law of Tennessee, from Apr 2026,"]]
        quitAndComeBack(["-uiTestingEditedPage", Essay.law.address, String(decoding: try JSONEncoder().encode(edits), as: UTF8.self)])
        pageShown(.law, within: Self.patienceAtStart)
        XCTAssertTrue(isThere(page.matching(NSPredicate(format: "label BEGINSWITH 'A paragraph that came with the update'")).firstMatch, within: 5), "the page is the changed one")
        XCTAssertFalse(words.exists, "the words at the place are other words now")
        standsWhereItStood(mark, "after the update")
        let after = try XCTUnwrap(heading(near: before.minY), "the heading Tennessee, after the update")
        say("Tennessee stood at \(Int(before.minY)) and stands at \(Int(after.minY))")
        XCTAssertEqual(after.minY, before.minY, accuracy: 40, "after the update the reader is at another height than under the heading Tennessee")
    }

    /// The owner's comment on build 11: a page moved up and down a little after it had opened. The app watches its own
    /// page on every frame for five seconds and nothing of it may move by more than half a point.
    func testAPageHoldsStillAfterItOpens() {
        launch(.fresh, ["-uiTestingLateAddress", Self.site + "about/about.html"], environment: ["AM_STEADY": "5"])
        let about = holdsStill("About", withHeading: true)
        XCTAssertLessThanOrEqual(about.offset, 0, "About opens at its top")
    }

    /// So does an essay as it opens, at the place that was kept in it and after a jump from Contents, and an experiment. In between
    /// it follows a finger. The Gallery is the app's own screen, so its first words are watched from outside.
    func testOtherPagesHoldStillToo() {
        launch(page: Essay.likelyStory.path, environment: ["AM_STEADY": "5"])
        let first = holdsStill("an essay")
        XCTAssertLessThanOrEqual(first.offset, 0, "an essay opens at its top")
        drag(-0.6 * readable.height)
        drag(-0.6 * readable.height)
        sleep(3)                             // the place is written down every two seconds at most
        leaveTheReader()
        openEssay(.likelyStory)
        let kept = holdsStill("an essay at its kept place", seen: first.line)
        XCTAssertGreaterThan(kept.offset, 100, "the essay opens where it was left")
        goToChapter("summary")
        let jumped = holdsStill("an essay after a jump", seen: kept.line)
        XCTAssertGreaterThan(jumped.offset, 1000, "the jump leads far down")
        XCTAssertGreaterThan(look(pagePart).ink, Self.blankInk, "words are drawn where the jump lands")
        leaveTheReader()
        openExperiment("grammar-trap")
        holdsStill("an experiment", seen: jumped.line)
        goBack()
        goTo("Gallery")
        let words = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'About Still Point'")).firstMatch
        appears(words, "the Gallery's first words")
        sleep(1)
        var tops: [CGFloat] = []
        let end = Date().addingTimeInterval(5)
        while Date() < end { tops.append(words.frame.minY) }
        XCTAssertLessThanOrEqual((tops.max() ?? .infinity) - (tops.min() ?? 0), 0.5, "the Gallery holds still, in \(tops.count) looks")
    }

    /// Every essay begins under the reader's bar, its title in sight and where its cover had it. All of it holds at 100 and at 135
    /// percent, with all its pictures and none of the website's own bars (`layoutScript`), and its sources stand open where Contents lands. Two tests, since each takes about two minutes.
    /// In the gate the first test here looks at one essay, and on every push layout-widths looks at every page in WebKit on Linux.
    func testEssaysHoldInTheApp() throws {
        launch(environment: ["AM_PROBE": try Self.layoutScript()])
        for essay in Essay.all.prefix(6) { check(essay) }
    }

    /// The other essays, and by their rows in Settings the privacy policy, and About with its globe, which turns.
    func testTheOtherPagesHoldInTheApp() throws {
        launch(environment: ["AM_PROBE": try Self.layoutScript()])
        for essay in Essay.all.dropFirst(6) { check(essay) }
        let list = openSettings(), row = buttons("Privacy policy").firstMatch
        bring(row, "Privacy policy in Settings", in: list)
        tap(row, "Privacy policy in Settings")
        articleShown("the privacy policy, its page")
        pageHolds("privacy.html", "the privacy policy")
        XCTAssertGreaterThanOrEqual(roomOverTheTitle("Privacy Policy"), 0, "the privacy policy: its title begins behind the bar")
        goBack()
        appears(any("settings-title"), "Settings again")
        let about = buttons("About Artificial Minds").firstMatch
        bring(about, "About in Settings", in: settingsList)
        tap(about, "About in Settings")
        articleShown("About")
        // Once it turns, the globe has no name for the tool. It stands under this heading, at the left, and nothing else there moves.
        let heading = app.webViews.staticTexts["About me"].firstMatch
        // On a phone the page ends there, with the globe in sight.
        if bring(heading, "the heading About me").maxY + 0.35 * window.height > window.maxY { stand(heading, at: readable.minY + 40, "the heading About me") }
        let h = atRest(heading), under = CGRect(x: h.minX, y: h.maxY, width: window.width * 0.4, height: window.height * 0.3), first = look(under)
        XCTAssertGreaterThan(first.ink, 0.02, "the globe is drawn")
        until("the globe turns", within: 6) { look(under).differs(from: first) > Self.sameLook }
    }

    private func check(_ essay: Essay) {
        openEssay(essay)
        coverStoodRight(essay.title)
        pageHolds(essay.path, essay.title)
        XCTAssertGreaterThanOrEqual(roomOverTheTitle(essay.title), 0, "\(essay.title): the title begins behind the bar")
        if let (part, words) = ["3": ("sources", "Milestones by 2 years"), "10": ("apx-d", "Optimizing LLM Accuracy")][essay.id] {
            goToChapter(part)
            until("\(essay.title): '\(words)' stands open where Contents lands") { pageWordsInSight().contains { $0.label.contains(words) } }
        }
        leaveTheReader()
    }

    /// So do the five experiments. Their pages reach the screen's foot, and a last button that stands there from the start is clear of the home
    /// indicator. Those that come later are asked for the same when they are pressed (`press(named:)`).
    func testExperimentsHoldInTheApp() throws {
        launch(environment: ["AM_PROBE": try Self.layoutScript()])
        for (id, page) in [("mirror-search", "c01-mirror-search"), ("human-or-machine", "c03-two-reports"), ("grammar-trap", "c05-grammar-trap"),
                           ("where-the-light-begins", "c08-where-light-begins"), ("stitched-movie", "c09-stitched-movie")] {
            openExperiment(id)
            pageHolds("/" + page + ".html", id)
            let web = pageItems().first
            XCTAssertEqual(web?.frame.maxY ?? 0, window.maxY, accuracy: 1, "\(id): no white band under the page")
            if let lowest = pageSays()["lowest"] as? String, !lowest.isEmpty {
                let button = app.webViews.buttons[lowest].firstMatch
                XCTAssertTrue(isInReach(button), "the last button of \(id) is in reach without a scroll")
                XCTAssertLessThanOrEqual(atRest(button).maxY, window.maxY - (window.height > 800 ? 20 : 0), "the last button of \(id) is clear of the home indicator")
            }
            goBack()
            goes(app.readerLogo, "\(id), after a swipe back")
        }
    }

    /// The appendix stands closed under the essay as a short list. A tap opens a part in place, alone. Far down in it the app's bar goes
    /// and comes back, the slim bar with the part's title and its X hangs under it, and the X brings the row back. A link in the essay opens
    /// its part, and "Back to the essay" returns to the line. After a quit with a part open the essay is where it was, its appendix closed.
    func testTheAppendixStandsClosedAndAPartOpensInPlace() {
        launch(.keeping)
        openEssay(.camera)
        goToChapter("conclusion")
        closeTheColumn()
        let first = partRow("How the adapters were trained"), last = partRow("Sources"), next = app.webViews.staticTexts["Continue reading"].firstMatch
        let inFirst = "Every adapter was trained between", inLast = "Optimizing LLM Accuracy"
        bring(first, "the first row of the appendix")
        XCTAssertFalse(pageHas(inFirst) || pageHas(inLast), "no part stands open, and what it holds is not read out")
        XCTAssertLessThan(next.frame.minY - first.frame.minY, 420, "the closed list of four is short")
        XCTAssertGreaterThanOrEqual(first.frame.height, 43.5, "a row is a finger's size")
        let stood = atRest(first), title = CGRect(x: stood.minX, y: stood.minY, width: stood.width * 0.7, height: stood.height)
        let closed = settledLook(title)
        // A tap is short, and the title is seen to give all the same: for a moment it looks neither as before nor as after.
        let film = watching(after: 0.6) { tap(first, "the first row of the appendix") }
        until("the first part stands open under its row") { pageHas(inFirst) }
        let opened = settledLook(title), given = film.map { look(title, in: $0) }.map { min($0.differs(from: closed), $0.differs(from: opened)) }
        say("the row's title in a short tap, as unlike the closed and the open one: \(given.map { String(format: "%.3f", $0) })")
        // Without the press the frame that comes round the open part made it 0.043 once.
        XCTAssertGreaterThan(given.max() ?? 0, 0.06, "the row gives under a short tap")
        XCTAssertEqual(atRest(first).minY, stood.minY, accuracy: 3, "the row stays where the finger met it")
        XCTAssertGreaterThan(next.frame.minY - first.frame.minY, 2000, "the part stands between the rows")

        let close = app.webViews.buttons["Close"].firstMatch, menu = app.buttons["Menu"].firstMatch
        for _ in 0..<3 { drag(-0.7 * readable.height) }
        appears(close, "the slim bar's X, far down in the part")
        until("the slim bar stands clear of the clock with the app's bar away, its X at \(close.frame)") { !isInReach(menu) && isInReach(close) && close.frame.minY < window.minY + 110 }
        XCTAssertGreaterThan(close.frame.minY, isPad ? 20 : 18, "the slim bar is not under the clock")
        showTheBar()
        until("the slim bar hangs under the app's bar, its X at \(close.frame), the Menu at \(menu.frame)") { isInReach(close) && isInReach(menu) && close.frame.minY >= menu.frame.maxY - 6 }
        tap(close, "the slim bar's X")
        until("the first part is closed and its row is in sight again") { !pageHas(inFirst) && isInReach(first) }

        bring(last, "the last row")
        tap(last, "the last row")
        until("the last part is open") { pageHas(inLast) }
        bring(first, "the first row, over the open part")
        tap(first, "the first row, over the open part")
        until("the first part is open, and the last has closed") { pageHas(inFirst) && !pageHas(inLast) }

        goToChapter("s2")
        closeTheColumn()
        let link = app.webViews.links.matching(NSPredicate(format: "label == 'Appendix B'")).firstMatch, strips = partRow("Where the strips sit inside")
        let line = bringToTheMiddle(link, "the link to Appendix B")
        tapLink(link, "the link to Appendix B")
        until("the part of the link stands open under the bar, its row at \(strips.frame)") { pageHas("A request passes through a table") && strips.frame.minY >= readable.minY - 2 && strips.frame.midY < window.midY }
        tap(app.webViews.buttons["Back to the essay"].firstMatch, "Back to the essay")
        until("the link is in reach again") { isInReach(link) }
        XCTAssertEqual(atRest(link).midY, line.midY, accuracy: 12, "at the line it was")
        XCTAssertFalse(pageHas("A request passes through a table"), "and the part is closed")

        showTheBar()                         // a small pull, and it moves the page
        sleep(1)
        guard let mark = whereTheReaderStands() else { return }
        goToChapter("apx-d")
        until("the last part is open before the quit") { pageHas(inLast) }
        quitAndComeBack()
        pageShown(.camera, within: Self.patienceAtStart)
        standsWhereItStood(mark, "after a quit with a part open")
        XCTAssertFalse(pageHas(inLast), "the appendix is closed again")
        leaveTheReader()
        goTo("Home")
        let strip = app.buttons["continue-reading"].firstMatch
        until("Home offers the essay still, and not '\(strip.label)'") { strip.label.contains(Essay.camera.title) }
        guard isPad else { return say("no iPhone's page is wider than 1000 points") }

        // Opened on an iPad that lies on its side, where the page is wider than 1000 points.
        turn(.landscapeLeft)
        openEssay(.toddler)
        goToChapter("sources")
        closeTheColumn()
        let row = atRest(partRow("Sources")), own = pageItems().filter { $0.type == .staticText && $0.frame.height > 4 && $0.label.count > 60 }.map(\.frame)
        say("on its side the row stands at \(row)")
        XCTAssertGreaterThan(row.width, 500, "the row is as wide as the text, on an iPad on its side")
        XCTAssertEqual(row.minX, own.map(\.minX).min() ?? 0, accuracy: 40, "and begins with it")
    }

    /// The drawings on the timeline of A Likely Story were missing for some readers. Each one that stands whole on the screen on the
    /// way down has ink.
    func testTheTimelineHasItsDrawings() {
        launch()
        openEssay(.likelyStory)
        goToChapter("timeline")
        let names = ["A privacy screen with typing terminals", "Manuscript slips and counting marks", "A vintage computer terminal", "Rearranged strips of text",
                     "A magnifier examining word patterns", "A speech note and a key", "A bracketed list", "An unnumbered gauge with a low needle", "A lowered toggle switch",
                     "Candidate tickets with one selected", "A visible label on a page", "A gavel and its block", "A page with a watermark and an embossing press"]
        var ink: [String: Double] = [:]
        let end = Date().addingTimeInterval(70), room = readable
        while ink.count < names.count, Date() < end {
            for d in pageItems() where names.contains(d.label) && room.contains(d.frame) && d.frame.height > 20 {
                // The faintest has a third of its points inked, blank old paper up to 21 in 100. A drawing has three seconds to come, as a reader would give it.
                // When the bar slides away the tool still gives a drawing's old place, up to 36 points too low (run 52074769639). The
                // column of drawings holds nothing else, and the next one is far, so each is looked for a little higher too.
                func seen() -> Double {
                    let shot = XCUIScreen.main.screenshot().image
                    return stride(from: 0, through: -36, by: -6).map { look(d.frame.offsetBy(dx: 0, dy: $0), in: shot).ink }.max() ?? 0
                }
                _ = comes(within: 3) { seen() > 0.25 }
                ink[d.label] = max(ink[d.label] ?? 0, seen())
            }
            drag(-0.5 * room.height)
            settledLook(pagePart, most: 2)
        }
        say("the drawings' ink: \(ink.mapValues { Int($0 * 100) })")
        XCTAssertGreaterThan(ink.count, 5, "drawings of the timeline stood on the screen")
        XCTAssertEqual(ink.filter { $0.value < 0.25 }.keys.sorted(), [], "drawings that are not drawn")
    }

    // MARK: The bar

    private func barStands(_ yes: Bool, _ when: String, line: UInt = #line) {
        let parts = ["reader-home", "Share", "Menu"].map { app.buttons[$0].firstMatch }
        until("the bar is \(yes ? "there" : "away") \(when)", within: 5, line: line) { parts.allSatisfy { ($0.exists && window.intersects($0.frame) && isInReach($0)) == yes } }
    }

    /// The bar goes away on reading on and comes back on a small pull. The page moves with the finger alone, and nothing where the bar was takes a tap.
    /// It is there at both ends, after a jump, after a turn and while an iPad's column is open. A tap on the clock goes to the top.
    func testTheBarGoesOnReadingOnAndComesBack() {
        launch(page: Essay.likelyStory.path, probe: Self.place)
        if app.scrollViews["contents-list"].firstMatch.exists {
            for (itself, name) in [(false, "beside the open column"), (true, "over the open column")] {
                drag(-0.4 * readable.height)
                barStands(true, "while the column of contents is open")
                XCTAssertGreaterThan(pagePlace(), 100, "the page has moved")
                tapTheClock(itself: itself)
                until("a tap on the clock goes to the top, \(name)") { pagePlace() <= 0 }
            }
            closeTheColumn()
        }
        let menu = app.buttons["Menu"].firstMatch.frame, logo = app.readerLogo.frame
        drag(-300)
        barStands(false, "after reading on")
        let away = pageSays()
        tapWhere(menu)
        sleep(1)
        XCTAssertFalse(menuIsUp, "the hidden Menu button takes no tap")
        barStands(false, "after a tap where it was")
        drag(40, from: CGPoint(x: pagePart.midX, y: window.midY), speed: 300)
        barStands(true, "after a small pull")
        XCTAssertEqual(app.readerLogo.frame, logo, "the bar is where it was")
        let back = pageSays()
        say("the page with the bar away \(away), and with it back \(back)")
        XCTAssertEqual(away["h"] as? Int, back["h"] as? Int, "the page is as long with the bar as without")
        XCTAssertEqual(away["pad"] as? String, back["pad"] as? String, "and starts at the same place")

        for side in [UIDeviceOrientation.landscapeLeft, .portrait] {
            drag(-0.4 * readable.height)
            // Beside a low, wide page the bar covers no words, so there it stays.
            let w = window, low = w.height < 760 && (440..<1000).contains(w.width)
            barStands(low, low ? "on a phone on its side" : "after reading on once more")
            turn(side)
            barStands(true, "after a turn")
            XCTAssertGreaterThan(upright(pagePart.integral).ink, Self.blankInk, "the page is drawn after a turn")
        }
        goToChapter("watermark")
        closeTheColumn()
        barStands(true, "after a jump")
        drag(-300)
        barStands(false, "after reading on from there")
        XCTAssertGreaterThan(pagePlace(), 600, "the page is far from its top")
        tapTheClock()
        until("a tap on the clock goes to the top") { pagePlace() <= 0 }
        barStands(true, "at the top")
        goToChapter("timeline")              // the page is 40 screens long, so the last of the way alone goes by finger
        closeTheColumn()
        bring(app.pageShare, "the page's last line")
        drag(-0.6 * readable.height)
        drag(-0.6 * readable.height)
        barStands(true, "at the page's end")
    }

    // MARK: What opens over a page

    /// A source opens as a note over the page, and its link leads to the other essay and back. At the largest text a long one can
    /// be closed after it was scrolled and the phone turned.
    func testASourceOpensAsANoteAndCloses() {
        launch(page: Essay.truck.path + "#s1")
        let two = app.webViews.links.matching(NSPredicate(format: "label == '2'")).firstMatch, note = app.scrollViews["reader-note"].firstMatch
        bring(two, "the number of source 2")
        tap(two, "the number of source 2")
        appears(note, "the source, over the page")
        let link = note.links.matching(NSPredicate(format: "label CONTAINS 'a-talking-machine-of-your-own.html'")).firstMatch
        tap(link, "the link in the source")
        goes(note, "the note, after a tap on its link")
        appears(app.webViews.staticTexts.matching(NSPredicate(format: "label CONTAINS 'Is it like your brain?'")).firstMatch, "the essay that the source names")
        goBack()
        until("the number of the source is in reach again") { isInReach(two) }
        XCTAssertFalse(note.exists, "the note does not come back")
        guard !isPad else { return say("an iPad has room for every note, so its Close is no question") }

        launch(page: Essay.toddler.path + "#ch5:~:text=J%C3%BCrgen%20Schmidhuber", textSize: "AccessibilityXXXL")
        let long = app.webViews.links.matching(NSPredicate(format: "label == '49'")).firstMatch, close = app.buttons["reader-note-close"].firstMatch
        bring(long, "the number of source 49")
        tap(long, "the number of source 49")
        appears(note, "the long source")
        drag(-0.5 * note.frame.height, in: note.frame.intersection(window))
        turn(.landscapeLeft)
        until("Close is in reach over the scrolled note after a turn") { isInReach(close) }
        XCTAssertGreaterThanOrEqual(min(close.frame.width, close.frame.height), 43.5, "Close is a finger's size")
        tap(close, "Close in the note")
        goes(note, "the note, after Close")
    }

    /// A book of the Canon opens over the shelf with the reader's bar there, also when it was away, and a swipe back returns to the shelf
    /// where it stood. The table of rankings that nobody opened is closed when the reader comes back to the Canon.
    /// The book's way to the shop is the shop's plain address, by the page's own word, and the page has no sentence about earning by it.
    /// The word is "plain" or "not plain": the address stands in no log, and nothing here opens it.
    func testABookOpensOverTheShelfAndBackReturns() {
        launch(environment: ["AM_PROBE": """
            (function () {
              var a = document.querySelector('#modal.open #modalBuy');
              return a ? JSON.stringify({ shop: /^https:\\/\\/www\\.amazon\\.com\\/dp\\/[0-9X]{10}$/.test(a.href) ? 'plain' : 'not plain' }) : '';
            })()
            """])
        openEssay(.canon)
        closeTheColumn()
        let card = app.webViews.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'Open details for Exhalation'")).firstMatch
        bringToTheMiddle(card, "a book on the shelf")
        drag(-120, speed: 400, hold: 0.5)
        barStands(false, "over the shelf")
        let stood = atRest(card)
        tap(card, "a book on the shelf")
        let buy = app.webViews.links.matching(NSPredicate(format: "label CONTAINS 'Find on Amazon'")).firstMatch
        appears(buy, "the book, with its way to a shop")
        barStands(true, "over the book")
        let told = app.staticTexts.matching(NSPredicate(format: "identifier == 'reader-trace-tail' AND label CONTAINS %@", "\"shop\":\"plain\"")).firstMatch
        appears(told, "the page's word that the way to the shop is the book's plain address", within: 5)
        goBack()
        goes(buy, "the book, after a swipe back")
        XCTAssertTrue(app.readerLogo.exists, "the Canon is still open")
        XCTAssertEqual(atRest(card).midY, stood.midY, accuracy: 12, "the shelf stands where it stood")

        goToChapter("advice-from-the-elders")
        flick()
        flick()
        sleep(3)                             // the place is written down every two seconds at most
        leaveTheReader()
        openEssay(.canon)
        let cell = app.webViews.descendants(matching: .any).matching(NSPredicate(format: "label == 'Fiction top 10'")).firstMatch
        XCTAssertFalse(cell.exists, "the table of rankings is closed, as nobody opened it")
        let words = { (part: String) in self.app.webViews.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", part)).firstMatch }
        XCTAssertTrue(words("Book links go to Amazon").exists, "the page says where its book links go")
        XCTAssertFalse(words("Amazon Associate").exists, "the page has no sentence about earning by them")
    }

    /// The cover shown while a page loads is that page's own top: its drawings and its title stand in the same places. An iPad is also
    /// looked at on its side. The titles of all essays are compared in the tests of the whole pages above.
    func testACoverIsItsPagesOwnTop() {
        for essay in [Essay.likelyStory, .attention, .toddler] {
            // This page never says that it is drawn, so its cover stays.
            launch(.fresh, ["-uiTestingForce", "NOPAINT", "-uiTestingLateAddress", Self.site + essay.path])
            until("the cover of \(essay.title)", within: Self.patienceAtStart) { app.readerLogo.exists }
            sleep(2)
            let cover = XCUIScreen.main.screenshot().image
            launch(page: essay.path)
            sleep(1)
            let title = pageItems().filter { $0.type == .staticText && $0.label.count > 3 }.prefix(10).first { seen in
                let a = essay.title.lowercased(), b = seen.label.lowercased()
                return a.contains(b) || b.contains(a)
            }
            guard let title else { return XCTFail("\(essay.title): no title on the page") }
            // The cover ends with the title. What stands under it on the page has no cover.
            let page = XCUIScreen.main.screenshot().image, all = pagePart, room = CGRect(x: all.minX, y: all.minY, width: all.width, height: title.frame.maxY - all.minY)
            // Shares of cells of 12 points: a drawing that is missing, or a word on another line, changes many of them.
            let a = cells(room, of: cover), b = cells(room, of: page), drawn = zip(a, b).filter { max($0, $1) > 0.02 }
            let differ = Double(drawn.filter { abs($0 - $1) > 0.08 }.count) / Double(max(1, drawn.count))
            say("\(essay.title): \(Int(differ * 100)) percent of \(drawn.count) cells differ")
            XCTAssertGreaterThan(drawn.count, 40, "\(essay.title): something is drawn")
            // A Likely Story's mechanical hand writes on the page and rests on the cover, 25.1 percent on an iPad: before the fix 33 and 40.
            XCTAssertLessThan(differ, essay.id == Essay.likelyStory.id ? 0.29 : 0.12, "\(essay.title): the cover is the page's own top")
        }
        guard isPad else { return say("a phone's covers are compared upright") }
        launch()
        turn(.landscapeLeft)
        for essay in [Essay.attention, .folding] {
            openEssay(essay)
            coverStoodRight(essay.title + " on its side")
            leaveTheReader()
        }
    }

    /// The mean darkness of each square of 12 points, 0 to 1.
    private func cells(_ part: CGRect, of shot: UIImage) -> [Double] {
        let rows = points(part.integral, in: shot)
        guard let wide = rows.first?.count else { return [] }
        var sums = [Double](repeating: 0, count: (rows.count / 12) * (wide / 12))
        for (y, row) in rows.enumerated() where y / 12 < rows.count / 12 {
            for (x, p) in row.enumerated() where x / 12 < wide / 12 { sums[y / 12 * (wide / 12) + x / 12] += Double(255 - Int(p)) / (255 * 144) }
        }
        return sums
    }

    /// How far under the bar's end the title of the open page begins. The title is the first of the page's words that
    /// belong to it; a long one stands there in several lines.
    private func roomOverTheTitle(_ title: String) -> CGFloat {
        func plain(_ s: String) -> String { String(s.lowercased().unicodeScalars.filter { CharacterSet.alphanumerics.contains($0) }) }
        var words: Seen?
        until("\(title): its title is on the page") {
            words = pageItems().filter { $0.type == .staticText && plain($0.label).count > 2 }.prefix(10)
                .first { plain(title).contains(plain($0.label)) || plain($0.label).contains(plain(title)) }
            return words != nil
        }
        guard let words else { return -1 }
        let bar = app.readerLogo.frame.maxY
        say("\(title): the bar ends at \(Int(bar)), the title begins at \(Int(words.frame.minY))")
        XCTAssertTrue(isInReach(app.readerLogo), "\(title): the bar stands over a page at its top")
        XCTAssertLessThan(words.frame.maxY, window.maxY, "\(title): the title is on the first screen")
        return words.frame.minY - bar
    }

    private static func pinScript(_ speed: Double) -> String { """
    (function () {
      var cards = Array.from(document.querySelectorAll('.placard'));
      if (!cards.length) return '';
      if (!window.amPins) {
        window.amPins = { ran: {} };
        (function each() {
          cards.forEach(function (c, i) { c.getAnimations({ subtree: true }).forEach(function (a) { amPins.ran[i + 1] = 1; if (a.playbackRate !== \(speed) && a.playState !== 'finished') a.playbackRate = \(speed); }); });
          requestAnimationFrame(each);
        })();
      }
      var on = function (q) { return cards.map(function (c, i) { return c.matches(q) || c.querySelector(q) ? i + 1 : 0; }).filter(Boolean).join(','); };
      var most = Math.max.apply(null, cards.map(function (c) { return c.querySelectorAll('.thread-pin').length; }));
      return 'PINS waiting ' + on('.waiting') + ' | pin over ' + on('.thread-pin') + ' (most in one ' + most + ') | ran ' + Object.keys(amPins.ran).join(',') + ' | in sight ' + cards.map(function (c, i) { var r = c.getBoundingClientRect(); return r.bottom > 0 && r.top < innerHeight ? (i + 1) + '@' + Math.round(r.top) : ''; }).filter(Boolean).join(',') + ' | hidden ' + document.hidden;
    })()
    """ }
    private var pins: String { trace.components(separatedBy: "\n").last { $0.contains("PINS") } ?? "no word" }
    private func shot(_ name: String) {
        let out = ProcessInfo.processInfo.environment["M46_OUT"] ?? "/tmp"
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: out + "/" + name + ".png"))
        say("\(name): \(pins)")
    }
    private func card(_ words: String) -> XCUIElement { app.webViews.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", words)).firstMatch }
    private static let first = "Every other clock in", ellen = "I heard Mr Finch arguing"

    func testPins1Motion() {
        launch(.fresh, environment: ["AM_PROBE": Self.pinScript(0.06)])
        openEssay(.finch)
        for (n, words) in [("first", Self.first), ("ellen", Self.ellen)] {
            bring(card(words), n)
            for k in 0..<14 { shot("1-\(n)-\(k)") }
            sleep(4); shot("1-\(n)-end")
        }
    }
    func testPins2OpensAtACard() {
        launch(.keeping, environment: ["AM_PROBE": Self.pinScript(1)])
        openEssay(.finch)
        bringToTheMiddle(card(Self.ellen), "Ellen's card")
        sleep(3); shot("2-before")
        quitAndComeBack(environment: ["AM_PROBE": Self.pinScript(0.06)])
        for k in 0..<12 { shot("2-back-\(k)") }
        pageShown(.finch); sleep(6); shot("2-back-end")
    }
    func testPins3Interrupted() {
        launch(.fresh, environment: ["AM_PROBE": Self.pinScript(0.06)])
        openEssay(.finch)
        bring(card(Self.first), "the first card"); shot("3-first")
        openMenu(); shot("3-menu"); sleep(2)
        tap(inFront(buttons("Close")), "Close"); shot("3-menu-closed"); sleep(12); shot("3-menu-end")
        bring(card(Self.ellen), "Ellen's card"); shot("3-ellen")
        leaveAndReturn(); shot("3-returned"); sleep(14); shot("3-returned-end")
    }
    func testPins4ProcessEnds() {
        launch(.fresh, ["-uiTestingKillWebOnce", "-uiTestingForce", "KILLFARDOWN"], environment: ["AM_PROBE": Self.pinScript(0.06)])
        openEssay(.finch)
        bringToTheMiddle(card(Self.ellen), "Ellen's card")
        for k in 0..<10 { shot("4-\(k)"); usleep(400_000) }
        sleep(12); shot("4-end")
    }
    func testPins5Largest() {
        launch(.fresh, textSize: "AccessibilityXXXL", step: 1.35, environment: ["AM_PROBE": Self.pinScript(0.06)])
        openEssay(.finch)
        bring(card(Self.ellen), "Ellen's card")
        for k in 0..<12 { shot("5-\(k)") }
        sleep(12); shot("5-end")
    }
}
