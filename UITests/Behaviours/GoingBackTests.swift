import XCTest

/// One page back, by the arrow in the bar and by a finger from the left edge, and to the top of a list.
final class GoingBackTests: FingerCase {
    private var arrowBack: XCUIElement { app.buttons["reader-back"].firstMatch }

    /// Where one page back is Home the logo stands alone, in the place it has on Home.
    private func theLogoStandsAlone(_ when: String, line: UInt = #line) {
        let logo = atRest(app.readerLogo)
        XCTAssertFalse(arrowBack.exists, "\(when): no arrow", line: line)
        XCTAssertEqual(app.readerLogo.label, "Home", "\(when): what VoiceOver calls the logo", line: line)
        let before = CGRect(x: window.minX, y: logo.minY, width: logo.minX - window.minX, height: logo.height)
        XCTAssertLessThan(look(before).ink, Self.blankInk, "\(when): nothing is drawn before the logo", line: line)
        XCTAssertGreaterThan(look(logo).ink, 0.01, "\(when): the logo is drawn", line: line)
    }

    private func theArrowIsThere(_ when: String, line: UInt = #line) {
        until("the arrow is in reach \(when)", line: line) { isInReach(arrowBack) }
        let a = arrowBack.frame
        XCTAssertEqual(arrowBack.label, "Back")
        XCTAssertGreaterThanOrEqual(min(a.width, a.height), 43.5, "\(when): the arrow is a finger's size", line: line)
        XCTAssertLessThan(a.maxX, app.readerLogo.frame.minX, "\(when): it stands before the logo", line: line)
    }

    /// The arrow in the bar goes back one page: to the first essay, to the list, to an experiment's row and to the results of a search, and
    /// it goes and comes with the bar. There is none where one page back is Home.
    func testTheArrowGoesBackOnePage() {
        launch()
        openFromItsCard(.talkingMachine)
        theLogoStandsAlone("in an essay from its card")
        let logo = app.readerLogo.frame
        openFromTheMenu(.law)
        theArrowIsThere("in a second essay")
        tap(arrowBack, "the arrow")
        until("the first essay is back") { isPage(.talkingMachine) }
        theLogoStandsAlone("in the first essay again")
        tap(app.readerLogo, "the logo")
        homeIsFresh("after the logo")
        let home = app.buttons["bar-title"].firstMatch.frame
        XCTAssertEqual(home.minX, logo.minX, accuracy: 1, "the logo stands where Home's does")
        XCTAssertEqual(home.minX, window.minX + 16, accuracy: 1, "16 points from the edge, where no window buttons are")
        XCTAssertEqual(home.width, logo.width, accuracy: 1, "and is as large")
        tap(app.buttons["continue-reading"].firstMatch, "Home's strip")
        articleShown("the essay of the strip")
        theLogoStandsAlone("in an essay from Home's strip")
        leaveTheReader()
        openFromTheMenu(.law)
        theLogoStandsAlone("in an essay from the Menu over Home")
        leaveTheReader()

        openEssay(.likelyStory)
        if isPad { theLogoStandsAlone("in an essay from the Home menu") }
        else { theArrowIsThere("in an essay from Latest") }
        openFromTheMenu(.law)
        tap(arrowBack, "the arrow")
        until("the first essay is back") { isPage(.likelyStory) }
        if isPad { tap(app.readerLogo, "the logo back to Home") }
        else { tap(arrowBack, "the arrow once more") }
        goes(app.readerLogo, "the essay, after the second tap")
        if isPad { homeIsFresh("Home after the nested articles") }
        else { XCTAssertTrue(tab("Latest").isSelected && isInReach(app.buttons["latest-" + Essay.likelyStory.id].firstMatch), "Latest, at the row") }

        openExperiment("mirror-search")
        if isPad {
            theLogoStandsAlone("in an experiment from Home")
            tap(app.readerLogo, "the experiment logo")
        } else {
            theArrowIsThere("in an experiment")
            tap(arrowBack, "the arrow")
        }
        goes(app.readerLogo, "the experiment, after the arrow")
        if isPad { homeIsFresh("Home after the experiment") }
        else { XCTAssertTrue(tab("Experiments").isSelected, "the list of experiments") }

        let field = searchInFull(for: "toddler"), row = found("search-row")
        tap(row, "the first result")
        articleShown("the article of the result")
        closeTheColumn()
        theArrowIsThere("over a search result")
        drag(-0.5 * readable.height)
        until("the arrow leaves with the bar") { !isInReach(arrowBack) }
        showTheBar()
        tap(arrowBack, "the arrow")
        until("the results are back") { isInReach(field) && row.exists }
        XCTAssertEqual(field.value as? String, "toddler", "with their word")
    }

    /// In a window smaller than an iPad's screen the system draws its three window buttons over the top left corner. The bar stands clear of
    /// them, on Home and over an article, and one tap on the arrow leads back to the results with their word.
    /// So does the slim bar over a long part of an appendix, when the app's bar is away.
    func testTheArrowGoesBackInASmallWindow() {
        launch()
        makeTheWindowSmall()
        /// The three buttons and their room, from the window's left edge.
        let taken: CGFloat = 60
        let name = atRest(app.buttons["bar-title"].firstMatch)
        XCTAssertGreaterThan(name.minX, window.minX + taken, "on Home the name starts beside the window's buttons")
        XCTAssertLessThan(name.maxX, inFront(self.buttons("Search")).frame.minX + 1, "and ends before Search")

        let field = searchInFull(for: "memory")
        tap(found("search-row"), "the first result")
        articleShown("the article of the result")
        theArrowIsThere("in a small window")
        say("in a window at \(window) the name on Home at \(name), the arrow at \(arrowBack.frame), the logo at \(app.readerLogo.frame)")
        XCTAssertGreaterThan(arrowBack.frame.minX, window.minX + taken, "the arrow stands beside the window's buttons")
        tap(arrowBack, "the arrow")
        until("one tap brings the results back") { isInReach(field) && found("search-row").exists }
        XCTAssertEqual(field.value as? String, "memory", "with their word")

        // Far down in a part of an appendix the bar goes, and the website's slim bar comes up to the same place.
        // The page says itself where its words begin: the tool does not list them.
        launch(page: Essay.camera.path + "#apx-a", probe: """
        (function () { var bar = document.querySelector('.apx2-bar'), words = bar && !bar.hidden ? Array.from(bar.querySelectorAll('.apx2-bl, .apx2-bt')).map(function (e) { return e.getBoundingClientRect(); }) : [];
          return JSON.stringify({ left: words.length ? Math.round(Math.min.apply(null, words.map(function (r) { return r.left; }))) : -1, wide: words.length ? Math.round(words[1].width) : -1, top: words.length ? Math.round(bar.getBoundingClientRect().top) : -1, page: innerWidth }); })()
        """)
        sleep(1)
        knownWindow = nil                    // the app starts large, and now and then the system does not make its window small again
        if window.width > 500 { makeTheWindowSmall() }
        let close = app.webViews.buttons["Close"].firstMatch
        for _ in 0..<3 { drag(-0.6 * readable.height) }
        until("the slim bar stands at the window's top") { !isInReach(app.readerLogo) && isInReach(close) && close.frame.minY < window.minY + 60 }
        sleep(1)
        let slim = pageSays()
        say("the slim bar says \(slim), its X stands at \(close.frame)")
        XCTAssertGreaterThan(slim["left"] as? Int ?? -1, Int(taken), "the slim bar's words start beside the window's buttons")
        XCTAssertGreaterThan(slim["wide"] as? Int ?? 0, 120, "and there is room for its title")
        tap(close, "the slim bar's X")
        until("one tap closes the part") { !pageHas("Every adapter was trained between") }
    }

    /// A finger that lands near the left edge, up to 28 points in, and goes across goes one page back, from an article and from an experiment. One
    /// that lands further in does not, nor with the share panel up.
    func testAFingerFromTheEdgeGoesOnePageBack() {
        launch()
        func across(from x: CGFloat, at share: CGFloat = 0.55) {
            let w = window, y = w.minY + w.height * share
            move(from: CGPoint(x: w.minX + x, y: y), to: CGPoint(x: w.minX + w.width * 0.7, y: y), hold: 0)
            sleep(1)
        }
        func acrossTheSharePanel(from x: CGFloat, over page: String, line: UInt = #line) {
            tap(inFront(buttons("Share")), "Share in the bar", line: line)
            appears(any("share-heading"), "the share panel over \(page)", line: line)
            across(from: x, at: 0.75)
            XCTAssertTrue(app.readerLogo.exists, "with the share panel up \(page) stays", line: line)
            if any("share-heading").exists { tap(any("share-close"), "Close in the share panel", line: line) }
            goes(any("share-heading"), "the share panel", line: line)
        }
        for x in [44, 28, 5] as [CGFloat] {
            openEssay(.toddler)
            if x == 28 { acrossTheSharePanel(from: x, over: "the article") }
            across(from: x)
            XCTAssertEqual(app.readerLogo.exists, x > 30, "a finger from \(Int(x)) points in")
            if app.readerLogo.exists { leaveTheReader() }
        }
        openExperiment("where-the-light-begins")
        acrossTheSharePanel(from: 22, over: "the experiment")
        across(from: 22, at: 0.3)
        goes(app.readerLogo, "the experiment, after a finger from 22 points in")
    }

    /// The page keeps every other drag that starts near its edge: a scroll, a short one, a slanting one, and on a phone one over a wide drawing
    /// until the drawing is back at its start.
    func testThePageKeepsItsOwnDragsAtTheEdge() {
        launch(page: Essay.attention.path + "#stack", probe: """
        (function () { var e = document.querySelector('div.scroll'), r = e.getBoundingClientRect();
          return JSON.stringify({ y: Math.round(scrollY), left: Math.round(e.scrollLeft), top: Math.round(r.top), high: Math.round(r.height) }); })()
        """)
        closeTheColumn()
        let w = window
        func stays(_ what: String, line: UInt = #line) { XCTAssertTrue(app.readerLogo.exists, "\(what): the article stays", line: line) }
        func drawing(_ key: String) -> CGFloat { CGFloat(pageSays()[key] as? Int ?? -1) }
        for x in [8, 24] as [CGFloat] {
            let was = pagePlace()
            drag(-0.35 * w.height, from: CGPoint(x: w.minX + x, y: w.midY + w.height * 0.2))
            stays("a scroll from \(Int(x)) points in")
            XCTAssertGreaterThan(pagePlace() - was, 100, "a scroll from \(Int(x)) points in moves the page")
        }
        let edge = CGPoint(x: w.minX + 24, y: w.midY)
        move(from: edge, to: CGPoint(x: edge.x + 46, y: edge.y))
        stays("a short drag")
        move(from: edge, to: CGPoint(x: edge.x + 76, y: edge.y + w.height * 0.3))
        stays("a drag that goes down more than across")
        guard !isPad else { return say("the drawing fits on an iPad") }

        let end = Date().addingTimeInterval(40), goal = w.height * 0.35
        while abs(drawing("top") - goal) > 60, Date() < end { drag(max(-w.height * 0.45, min(w.height * 0.45, goal - drawing("top"))), from: CGPoint(x: w.maxX - 12, y: w.midY), speed: 400, hold: 0.5) }
        let y = w.minY + drawing("top") + min(drawing("high"), 180) / 2
        move(from: CGPoint(x: w.maxX * 0.8, y: y), to: CGPoint(x: w.maxX * 0.3, y: y))
        let away = drawing("left")
        XCTAssertGreaterThan(away, 60, "the drawing scrolls sideways")
        move(from: CGPoint(x: edge.x, y: y), to: CGPoint(x: edge.x + 96, y: y))
        stays("a drag over a drawing that is not at its start")
        XCTAssertLessThan(drawing("left"), away - 40, "that drag moved the drawing")
        while drawing("left") > 0, Date() < end { move(from: CGPoint(x: w.midX, y: y), to: CGPoint(x: w.maxX * 0.9, y: y)) }
        move(from: CGPoint(x: edge.x, y: y), to: CGPoint(x: w.maxX * 0.7, y: y), hold: 0)
        goes(app.readerLogo, "the article, by the same drag once the drawing is at its start")
    }

    /// A tap on the tab that is chosen goes to the top of its list, however far down it was, and a turn afterwards stays there.
    func testATapOnTheChosenTabGoesToTheTop() {
        launch()
        goTo("Latest")
        let first = app.buttons["latest-" + Essay.law.id].firstMatch, today = app.buttons["gallery-today"].firstMatch
        appears(first, "the first row of Latest")
        for (name, top) in [("Latest", first), ("Gallery", today)] {
            goTo(name)
            appears(top, "the top of \(name)")
            let end = Date().addingTimeInterval(12)
            while Date() < end { flick() }
            XCTAssertFalse(isInReach(top), "\(name) has gone far down")
            tap(tab(name), "the \(name) tab once more")
            until("\(name) is at its top") { isInReach(top) }
        }
        turn(.landscapeLeft)
        until("the Gallery is still at its top after a turn") { isInReach(today) }
        turn(.portrait)
    }

    /// A tap on the clock, the system's own way with no finger on the list, does the same for each list, also after something in it was opened, and
    /// at the next start.
    func testATapOnTheClockGoesToTheTop() {
        launch(.keeping, [Self.namedPictures])
        let first = app.buttons["latest-" + Essay.law.id].firstMatch, today = app.buttons["gallery-today"].firstMatch
        var tops: [(name: String, top: XCUIElement, y: CGFloat)] = []
        func atItsTop(_ list: (name: String, top: XCUIElement, y: CGFloat), _ when: String, line: UInt = #line) {
            until("\(list.name) is at its top \(when), its first thing at \(list.top.exists ? list.top.frame.minY : -1) and not \(list.y)", line: line) { list.top.exists && abs(list.top.frame.minY - list.y) <= 3 }
        }
        for (name, top) in [("Latest", first), ("Gallery", today), ("Experiments", app.buttons["experiment-mirror-search"].firstMatch)] {
            goTo(name)
            appears(top, "the top of \(name)")
            let list = (name: name, top: top, y: atRest(top).minY)
            tops.append(list)
            drag(-0.7 * readable.height)
            drag(-0.7 * readable.height)
            settledLook(readable)
            let far = !top.exists || top.frame.minY < list.y - 100
            if isPad, name == "Experiments", !far { say("all of \(name) fits on this screen"); continue }
            XCTAssertTrue(far, "\(name) has gone down")
            // Something is opened from there and closed again: the list keeps in mind what it was.
            if name == "Gallery" {
                guard let _ = openAPicture() else { return }
                closeThePicture()
            } else if let row = everything().filter({ $0.id.hasPrefix(name == "Latest" ? "latest-" : "experiment-") && readable.insetBy(dx: 0, dy: 20).contains($0.middle) }).first {
                tap(app.buttons[row.id].firstMatch, "a row of \(name)")
                appears(app.readerLogo, "what it opens")
                sleep(1)
                goBack()
                goes(app.readerLogo, "what was opened from \(name)")
            } else { XCTFail("\(name) has no row in sight") }
            tapTheClock()
            atItsTop(list, "after a tap on the clock")
            turn(.landscapeLeft)
            turn(.portrait)
            sleep(1)                         // a late move to the old row comes up to 0.8 seconds after the turn
            atItsTop(list, "after the clock and a turn there and back")
        }
        quitAndComeBack([Self.namedPictures])
        until("the last tab is back", within: Self.patienceAtStart) { tab("Experiments").exists && tab("Experiments").isSelected }
        for list in tops.reversed() {
            goTo(list.name)
            sleep(1)
            atItsTop(list, "after the clock and at the next start")
        }
    }
}
