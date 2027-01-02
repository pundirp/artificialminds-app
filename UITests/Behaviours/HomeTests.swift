import XCTest

final class HomeTests: FingerCase {
    /// A tap on a closed card opens it in its place and closes the one that was open, also when three are tapped within a second.
    /// Read opens the essay, and a swipe back returns to the card, still open.
    func testACardOpensAndItsWordsOpenTheEssay() {
        launch()
        let essay = Essay.talkingMachine, all = cards()
        // From the lowest up, so that the cards over an open one stay where they are. The essay's own card is opened after them.
        let inSight = everything().filter { all.contains($0.id) && !$0.label.hasPrefix(essay.title) && readable.contains($0.frame) }.sorted { $0.frame.minY > $1.frame.minY }
        XCTAssertGreaterThanOrEqual(inSight.count, 2, "Home shows some cards on its first screen")
        tapInARow(inSight.prefix(3).map { any($0.id) })
        oneCardIsOpen(of: all, "after quick taps on \(min(3, inSight.count)) cards")
        XCTAssertFalse(app.readerLogo.exists, "quick taps on cards open no essay")
        let read = openCard(essay)
        oneCardIsOpen(of: all, "after a tap on another card")
        bring(read, "the open card's Read button")
        tap(read, "the open card's Read button")
        pageShown(essay)
        // The page's title is in two parts.
        let title = pageWordsInSight().map { $0.label.trimmingCharacters(in: .whitespaces) }.contains { $0.count > 12 && essay.title.hasPrefix($0) }
        XCTAssertTrue(title, "the page opens with its title on the screen")
        leaveTheReader()
        appears(read, "the open card, after a swipe back")
    }

    /// Every device replaces exactly one closed card with its expanded contents.
    private func oneCardIsOpen(of all: Set<String>, _ when: String, line: UInt = #line) {
        until("one card is open \(when)", line: line) {
            all.subtracting(cards()).count == 1 && app.buttons.matching(identifier: "open-card-read").count == 1
        }
    }

    /// What the open card says under its words: the month that the website gives this essay, and the minutes counted from its page.
    private func dateLine(_ essay: Essay) throws -> String {
        struct Art: Decodable { struct Card: Decodable { let address: String, when: String }; let cards: [Card] }
        struct Count: Decodable { let minutes: [String: Int] }
        func file<T: Decodable>(_ name: String) throws -> T { try JSONDecoder().decode(T.self, from: Data(contentsOf: Self.repository.appendingPathComponent("Starter/" + name))) }
        let art: Art = try file("home-art.json"), count: Count = try file("reading-minutes.json")
        let when = try XCTUnwrap(art.cards.first { $0.address == essay.address }?.when), minutes = try XCTUnwrap(count.minutes[essay.address])
        return "\(when) · \(minutes)\u{00A0}min"
    }

    /// The open card's drawing: ink in the 60 points that end 20 points over its title.
    private func theDrawingIsThere(over title: CGRect, _ essay: Essay, line: UInt = #line) {
        let part = title.insetBy(dx: 0, dy: title.height / 2 - 30).offsetBy(dx: 0, dy: -title.height / 2 - 50)
        until("\(essay.title): its drawing stands over the title, there is \(look(part).ink) ink", within: 4, line: line) { look(part).ink > 0.03 }
    }

    /// Retain the existing test identifier. Spring folds anywhere except Read.
    /// All tap locations, the press shade and the scroll guard are exercised.
    func testAnyPartOfTheOpenCardOpensTheEssay() throws {
        launch()
        let essay = Essay.talkingMachine, title = any("open-card-title"), date = any("open-card-date"), read = openCard(essay)
        for part in ["the picture", "the title", "the summary", "the date", "the space beside the date", "Read"] {
            bring(read, "the open card's last line")
            if part == "the picture" {
                theDrawingIsThere(over: bring(title, "the open card's title"), essay)
                XCTAssertEqual(date.label, try dateLine(essay), "the essay's own date and minutes")
            }
            let t = atRest(title), d = date.frame, r = read.frame
            XCTAssertGreaterThanOrEqual(d.minY, any("open-card-line").frame.maxY, "the date stands under the words")
            XCTAssertEqual(r.midY, d.midY, accuracy: 6, "Read stands on the date's line")
            XCTAssertGreaterThan(r.minX, d.maxX + 10, "Read stands at the right of the date")
            switch part {
            case "the picture": tapOver(title, up: t.height / 2 + 60, part)
            case "the title": tap(title, part)
            case "the summary": tap(any("open-card-line"), part)
            case "the date": tap(date, part)
            case "the space beside the date": tapOver(read, left: r.width / 2 + (r.minX - d.maxX) / 2, part)
            default: tap(read, part)
            }
            if part == "Read" {
                pageShown(essay)
                leaveTheReader()
                appears(read, "the open card again")
            } else {
                goes(read, "the card folds when tapping " + part)
                XCTAssertFalse(app.readerLogo.exists, "folding opens no essay")
                openCard(essay)
            }
        }

        bring(title, "the open card's title")
        let f = atRest(title), y = read.frame.minY
        func shade(_ shot: UIImage) -> UInt8 { points(f.divided(atDistance: 3, from: .minXEdge).slice.offsetBy(dx: -8, dy: 0), in: shot).joined().min() ?? 0 }
        for rest in [0.05, 0.3, 0.8] { drag(-0.15 * window.height, from: CGPoint(x: f.midX, y: f.midY), rest: rest) }
        XCTAssertFalse(app.readerLogo.exists, "a finger that scrolls over the card opens nothing")
        say("Read stood at \(y) and stands at \(read.frame.minY)")
        bring(title, "the open card's title")
        let now = atRest(title)
        let film = watching { restOn(CGPoint(x: now.midX, y: now.midY)) }
        say("the card's margin: \(film.map(shade))")
        XCTAssertGreaterThan(shade(film[0]), 246, "no grey is left after the fingers that scrolled")
        XCTAssertTrue(film.contains { (225...246).contains(shade($0)) }, "the card is grey under a finger")
        goes(read, "the card folds on release")
        XCTAssertFalse(app.readerLogo.exists, "a press on the title folds in place")
        let gallery = app.buttons.matching(NSPredicate(format: "identifier == 'open-card-read' AND label BEGINSWITH 'Open the gallery'")).firstMatch
        bring(any("band-1"), "the Gallery's card")
        tap(any("band-1"), "the Gallery's card")
        appears(gallery, "Open the gallery, on the Gallery's card")
        XCTAssertFalse(date.label.contains("min"), "the Gallery has no minutes: \(date.label)")
        XCTAssertGreaterThan(gallery.frame.minY, date.frame.maxY, "Open the gallery has a line of its own")
    }

    /// A card just over a phone's tab bar opens whole and in sight: its drawing, its title and Read.
    func testALowCardOpensWholeAndInSight() {
        launch()
        for essay in [Essay.camera, .folding, .attention] {
            let card = card(essay), room = readable, tall = bring(card, "the card of \(essay.title)").height
            stand(card, at: room.maxY - tall - 34, "the card of \(essay.title)")
            tap(card, "the card of \(essay.title), low on the screen")
            let read = readOfCard(essay), title = any("open-card-title")
            appears(read, "the open card's Read")
            // The list goes on by itself until the card is in sight.
            until("the card is in sight, Read stands at \(read.frame)", within: 4) { read.frame.maxY <= room.maxY + 1 }
            let r = atRest(read), t = atRest(title)
            say("\(essay.title): title \(t), Read \(r) in \(room)")
            XCTAssertLessThanOrEqual(r.maxY, room.maxY + 1, "\(essay.title): Read stands over the tab bar")
            XCTAssertGreaterThan(t.minY, room.minY + 90, "\(essay.title): the title is in sight, with its drawing over it")
            theDrawingIsThere(over: t, essay)
            tap(app.buttons["bar-title"].firstMatch, "the logo on Home")
            until("every card is closed") { !any("open-card-read").exists }
        }
    }

    /// A first visit begins with the introduction. Closed, it stays closed. Every piece has its card with its title.
    func testAFirstVisitHasTheIntroductionUntilItIsClosed() {
        launch(intro: true)
        let words = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Getting to know'")).firstMatch, close = any("intro-close")
        appears(words, "the introduction, on a first visit")
        XCTAssertTrue(readable.contains(atRest(words)), "the introduction stands on the first screen")
        let titles = everything().filter { $0.id.hasPrefix("band-") && !$0.id.hasPrefix("band-title-") }
        XCTAssertEqual(Set(titles.map(\.id)).count, Essay.all.count + 1, "a card for each essay and the Gallery")
        XCTAssertTrue(titles.allSatisfy { $0.label.count > 3 }, "each card has its title: \(titles.map(\.label))")
        XCTAssertFalse(any("open-card-read").exists, "Home starts without an extra panel")
        XCTAssertGreaterThanOrEqual(min(close.frame.width, close.frame.height), 43.5, "Close is a finger's size")
        let tab = any("intro-restore"), menuItem = any("menu-introduction")
        func checkMenu(hidden: Bool, restore: Bool = false) {
            openMenu()
            XCTAssertFalse(app.buttons["Close introduction"].exists, "only the X dismisses")
            if !isPad && hidden {
                appears(menuItem, "Show introduction in the phone menu")
                XCTAssertEqual(menuItem.label, "Show introduction")
                XCTAssertGreaterThanOrEqual(menuItem.frame.height, 43.5)
            } else {
                XCTAssertFalse(menuItem.exists, "no redundant introduction action")
            }
            if restore {
                tap(menuItem, "Show introduction")
                goes(menuItem, "the menu after restoring")
            } else { closeMenu() }
        }
        func checkHidden(_ when: String) {
            XCTAssertFalse(words.exists, "the introduction is hidden " + when)
            if isPad {
                appears(tab, "the folder " + when)
                XCTAssertGreaterThanOrEqual(min(tab.frame.width, tab.frame.height), 43.5)
            } else {
                XCTAssertFalse(tab.exists, "no phone folder " + when)
                XCTAssertTrue(self.tab("Home").exists, "the phone keeps Home " + when)
            }
        }
        func restore() {
            if isPad {
                bring(tab, "the folder on the deck")
                tap(tab, "restore from the folder")
            } else {
                checkMenu(hidden: true, restore: true)
            }
        }
        checkMenu(hidden: false)
        // The fresh launch sets a command-line default. Exercise durable writes without that override.
        launch(.keeping)
        if !close.exists { restore() }
        appears(close, "Close before explicit dismissal")
        tap(close, "Close beside the introduction")
        goes(words, "the introduction, after Close")
        checkHidden("after Close")
        checkMenu(hidden: true)
        turn(.landscapeLeft)
        checkHidden("after a turn")
        checkMenu(hidden: true)
        turn(.portrait)
        launch(.keeping)
        checkHidden("after restarting")
        restore()
        appears(words, "the restored introduction")
        goes(tab, "the tab while the introduction is open")
        checkMenu(hidden: false)
        launch(.keeping)
        appears(words, "the explicit restoration survives a restart")
        openCard(.likelyStory)
        goes(words, "an open card temporarily tucks the introduction away")
        let drawing = any("card-close")
        bring(drawing, "the open illustration")
        tap(drawing, "fold without explicitly restoring")
        appears(words, "folding restores the reader's preference")
        launch(.keeping)
        appears(words, "automatic tuck did not write a dismissal")
        openCard(.likelyStory)
        checkHidden("while reading a preview")
        restore()
        appears(words, "the introduction after restoring from an article")
        goes(any("open-card-read"), "restoring closes the article")
    }

    /// A turn and the turn back leave Home where it stood. A switched card replaces the previous one in place.
    func testHomeStandsWhereItWasAfterATurn() throws {
        launch()
        let all = cards()
        openCard(.likelyStory)
        let list = any("band-3")
        if isPad { drag(-0.3 * readable.height, x: list.frame.midX) } else { drag(-0.7 * readable.height) }
        settledLook(readable)
        let first = any("band-1"), before = Set(cards().filter { isInReach(any($0)) })
        XCTAssertFalse(before.isEmpty, "cards are in sight before the turn")
        turn(.landscapeLeft)
        turn(.portrait)
        settledLook(readable)
        let after = Set(cards().filter { isInReach(any($0)) })
        say("in sight before \(before.sorted()), after \(after.sorted())")
        XCTAssertGreaterThanOrEqual(before.intersection(after).count * 2, before.count, "the cards that were in sight are in sight again")
        guard isPad else {
            XCTAssertFalse(isInReach(first), "Home is not back at its top")
            return try aPhoneKeepsItsPlaceTurnAfterTurn()
        }
        appears(readOfCard(.likelyStory), "the open article survives both turns")
        openCard(.talkingMachine)
        goes(readOfCard(.likelyStory), "the previous card after switching")
        oneCardIsOpen(of: all, "after switching to another article")
        let close = any("card-close")
        bring(close, "the open drawing")
        tap(close, "fold the article in place")
        goes(any("open-card-read"), "the open card after folding")
        XCTAssertEqual(cards(), all, "all cards are back in the deck")
        openCard(.law)
        oneCardIsOpen(of: all, "after choosing the third article")
        XCTAssertTrue(isInReach(any("card-close")), "the new article starts with its picture in view")
        theClockOverTheListIsRemembered()
    }

    /// The first card with its middle under the bar.
    private func topCard() -> String {
        let top = readable.minY
        return everything().filter { $0.id.hasPrefix("band-") && !$0.id.hasPrefix("band-title-") && $0.frame.midY > top }.min { $0.frame.minY < $1.frame.minY }?.id ?? "none"
    }

    /// A phone on its side has another Home, so each turn puts the place back. Three turns there and back move neither the top, with its
    /// introduction, nor a place further down, and the next start opens where the reader left it.
    private func aPhoneKeepsItsPlaceTurnAfterTurn() throws {
        // With a site that answers, as most readers have: the line that says there is no connection moves the cards and hid the fault.
        let first = ["-introDismissed", "NO", "-uiTestingSiteAt", try madeUpSite("AM_KEEP_PORT")]
        // A folder of its own. In the one that the tests share, the made-up site's list stayed behind, and changed-page-keeps-place met it (52960077009).
        let own = ["AM_SITE_TEST_ID": UUID().uuidString]
        let words = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Getting to know'")).firstMatch
        func turnThreeTimes(_ holds: (String) -> Void) {
            for n in 1...3 {
                turn(.landscapeLeft)
                turn(.portrait)
                settledLook(readable)
                holds("after \(n) turn\(n == 1 ? "" : "s") there and back")
            }
        }
        launch(.keeping, first, environment: own)
        let top = atRest(words).minY
        turnThreeTimes { XCTAssertEqual(atRest(words).minY, top, accuracy: 3, "the introduction stands at Home's top \($0), where \(topCard()) is the first card") }
        quitAndComeBack(first, environment: own)
        appears(any("band-1"), "Home, at the next start", within: Self.patienceAtStart)
        settledLook(readable)
        XCTAssertEqual(atRest(words).minY, top, accuracy: 3, "and Home opens at its top at the next start, with \(topCard()) first")

        for _ in 0..<4 where ["band-1", "band-2"].contains(topCard()) { drag(-0.7 * readable.height) }
        settledLook(readable)
        let card = topCard()
        XCTAssertFalse(["band-1", "band-2", "none"].contains(card), "a finger has gone down the list, to \(card)")
        turnThreeTimes { XCTAssertEqual(topCard(), card, "the same card is the first one \($0)") }
        quitAndComeBack(first, environment: own)
        appears(any("band-1"), "Home, at the next start", within: Self.patienceAtStart)
        settledLook(readable)
        XCTAssertEqual(topCard(), card, "and at the next start")

        // A tap on the clock is the system's own way to the top, with no finger on the list. That place is kept as well.
        tapTheClock()
        func atItsTop(_ when: String) {
            until("\(when) the introduction stands at Home's top, with \(topCard()) first") { words.exists && abs(words.frame.minY - top) <= 3 }
        }
        atItsTop("after a tap on the clock")
        turn(.landscapeLeft)
        turn(.portrait)
        settledLook(readable)
        atItsTop("after the clock and a turn there and back")
        quitAndComeBack(first, environment: own)
        appears(any("band-1"), "Home, at the next start", within: Self.patienceAtStart)
        settledLook(readable)
        atItsTop("after the clock and at the next start")
    }

    func testHomeStaysAtTheTopWhenTurnedOnTheWay() throws {
        let site = try madeUpSite("AM_KEEP_PORT")
        launch(.fresh, ["-uiTestingSiteAt", site], intro: true, environment: ["AM_SITE_TEST_ID": UUID().uuidString])
        let words = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Getting to know'")).firstMatch
        let top = atRest(words).minY

        // Turn before the return finishes. Intermediate bands must not become the saved place.
        // Keep the three short returns. Duet also started with a low card open.
        // Close it with the logo or leave it open with the tab. The two returns have different durations.
        let visits: [(byTab: Bool, delay: UInt32, low: Essay?)] = [
            (false, 80, nil), (false, 80, nil), (true, 80, nil),
            (false, 20, .camera), (false, 250, .camera), (false, 400, .camera), (true, 100, .camera)
        ]
        for (index, visit) in visits.enumerated() {
            let round = index + 1, byTab = visit.byTab
            if let low = visit.low {
                openCard(low)
            } else {
                drag(-0.8 * readable.height)
            }
            settledLook(readable)
            XCTAssertFalse(isInReach(words), "the introduction has gone above the screen")
            let target = atRest(byTab ? tab("Home") : app.buttons["bar-title"].firstMatch)
            ToolWaits.off()
            tapWhere(target)
            usleep(visit.delay * 1_000)
            turn(.landscapeLeft)
            turn(.portrait)
            settledLook(readable)
            let way = byTab ? "Home tab" : "logo"
            say("round \(round), \(way), delay \(visit.delay) ms, low card \(visit.low != nil), first \(topCard())")
            if byTab, let low = visit.low {
                appears(readOfCard(low), "reselecting Home preserves the open card")
                XCTAssertFalse(any("intro-restore").exists, "no folder on phones")
                XCTAssertTrue(isInReach(any("band-1")), "the first band comes back to the top")
                tap(app.buttons["bar-title"].firstMatch, "fold the card with the logo")
            }
            until("round \(round), \(way): the introduction is at its original height after turning there and back") {
                words.exists && abs(words.frame.minY - top) <= 3
            }
        }
    }

    /// Check the clock over portrait rows, before and after a turn into books.
    private func theClockOverTheListIsRemembered() {
        launch(.keeping)
        drag(-0.6 * readable.height, x: any("band-3").frame.midX)
        settledLook(readable)
        let card = topCard()
        XCTAssertFalse(["band-1", "none"].contains(card), "a finger has gone down the list, to \(card)")
        // Exercise the scrolling rows. Landscape books all fit at once.
        let over = any("band-3")
        tapOver(over, up: over.frame.midY - window.minY - 8, "the clock's band, over the list")
        until("a tap on the clock goes to the list's top, it is at \(topCard())") { topCard() == "band-1" }
        turn(.landscapeLeft)
        turn(.portrait)
        settledLook(readable)
        XCTAssertEqual(topCard(), "band-1", "the list is at its top after a turn there and back")
        quitAndComeBack()
        appears(any("band-3"), "Home, at the next start", within: Self.patienceAtStart)
        settledLook(readable)
        XCTAssertEqual(topCard(), "band-1", "and at the next start")

        drag(-0.6 * readable.height, x: any("band-3").frame.midX)
        settledLook(readable)
        XCTAssertFalse(["band-1", "none"].contains(topCard()), "the list has moved away from the top")
        tap(app.buttons["bar-title"].firstMatch, "the Home logo")
        until("the logo returns the list to the top") { topCard() == "band-1" }
    }

    /// The logo in the reader's bar goes Home in one step from the second article, with every card closed. Home's name then juggles its dots
    /// once. The juggle is held at 300 milliseconds here, so that a tap on the logo falls in the middle of it: that tap does its job too.
    func testTheLogoGoesHomeFromTheSecondArticleWithEveryCardClosed() {
        launch(.fresh, ["-uiTestingJuggleAt", "300"])
        let all = cards()
        XCTAssertGreaterThan(all.count, 1, "Home shows its cards")
        let name = nameAndAir(), rest = settledLook(name.all)
        openFromItsCard(.talkingMachine)
        openFromTheMenu(.law)
        showTheBar()
        XCTAssertEqual(juggles, 0, "the name moves for a tap on the logo alone")
        ToolWaits.off()                      // the tool would wait for the name to come to rest, which a reader does not
        tap(app.readerLogo, "the logo in the reader's bar")
        homeIsFresh("after a tap on the logo")
        XCTAssertEqual(cards(), all, "every card stands closed in the list, as before")
        dotsFly(over: name.air, "over Home")
        openCard(.attention)
        dotsFly(over: name.air, "with a card open")
        tapOver(app.buttons["bar-title"].firstMatch, left: 30, "the logo, with its dots in the air")
        homeIsFresh("after a tap on the logo in the middle of its juggle")
        until("Home's name stands as before", within: 25) { look(name.all).differs(from: rest) < Self.sameLook }
        XCTAssertEqual(juggles, 1, "it has juggled its dots once")
    }

    private func dotsFly(over air: CGRect, _ when: String, line: UInt = #line) {
        until("\(when) the dots are in the air, there is \(look(air).ink) ink", line: line) { look(air).ink > 0.02 }
    }

    /// How often the name in Home's bar has juggled its dots since the start. The app says it half a second after each.
    private var juggles: Int {
        let told = any("app-trace-icons")
        return told.exists ? told.label.components(separatedBy: ", ").filter { $0.hasPrefix("juggle ") }.count : 0
    }

    /// The drawn name in Home's bar with the room over it, that room alone, where only thrown dots come, and its first letter.
    private func nameAndAir() -> (all: CGRect, air: CGRect, letter: CGRect) {
        let f = atRest(app.buttons["bar-title"].firstMatch), h = f.width * 276 / 2203, top = f.midY - h / 2
        return (CGRect(x: f.minX - 2, y: top - h * 0.75, width: f.width + 4, height: h * 1.75 + 2),
                CGRect(x: f.minX + f.width * 0.25, y: top - h * 0.7, width: f.width * 0.5, height: h * 0.62),
                CGRect(x: f.minX, y: top, width: f.width * 0.12, height: h))
    }

    /// The logo and the Home tab bring Home to its top at any moment after a card was opened, and the card does not fetch the list back. Two taps on
    /// the logo in 100 closed the card and left the list at its end, and a tap on the tab while the card was opening was undone in most tries.
    func testHomeReachesItsTopWhileACardOpens() {
        launch()
        let first = any("band-1"), top = atRest(first).minY, low = atRest(card(.likelyStory)), logo = atRest(app.buttons["bar-title"].firstMatch), home = atRest(tab("Home"))
        XCTAssertTrue(readable.contains(CGPoint(x: low.midX, y: low.midY)), "the fifth card is in sight on a new Home, at \(low) in \(readable)")
        ToolWaits.off()                      // the tool would wait until the card has opened
        func isAtItsTop() -> Bool { first.exists && abs(first.frame.minY - top) < 2 }
        var lost: [String] = [], tries = 0, tabs = 0, opened = 0
        let end = Date().addingTimeInterval(110)
        while tries < 30, Date() < end {
            let byTab = tries % 3 == 2, way = byTab ? "the Home tab" : "the logo"
            tapWhere(low)
            usleep(UInt32(tries % 5) * 90_000)
            tapWhere(byTab ? home : logo)
            let came = comes(within: 2.5) { isAtItsTop() }
            usleep(500_000)                  // time enough for a card that would fetch the list back
            if !came || !isAtItsTop() { lost.append("try \(tries + 1), \(way): the first card at \(first.exists ? "\(Int(first.frame.minY))" : "no place") and not at \(Int(top))") }
            tries += 1
            // After a tap on the tab the card stays open: so it is known that the first tap opened it.
            if byTab { tabs += 1; opened += any("open-card-read").exists ? 1 : 0 }
            if byTab || !lost.isEmpty { tapWhere(logo); comes(within: 3) { isAtItsTop() }; usleep(500_000) }
        }
        say("Home was sent to its top \(tries) times while a card opened, and \(lost.count) times it did not stand there; the card was open in \(opened) of \(tabs) looks")
        XCTAssertEqual(lost, [], "Home stands at its top after a tap on the logo or on its tab")
        XCTAssertGreaterThan(tries, 15, "tries in the time")
        XCTAssertGreaterThan(opened * 2, tabs, "the first tap opened the card in most tries")
    }

    /// So it does from an experiment over an essay, from Latest, from a search result and from About over Settings, and no sheet comes back.
    /// On Home itself it closes the open card and goes to the top.
    func testTheLogoGoesHomeFromEverywhereElse() {
        launch()
        openFromItsCard(.searchMe)
        // Not the row of the same name in an iPad's column of contents, behind the Menu.
        let map = openTheMenusMap(), mirror = app.scrollViews.containing(.button, identifier: "menu-articles").buttons["The Mirror Search"].firstMatch
        bring(mirror, "The Mirror Search in the site map", in: map)
        tap(mirror, "The Mirror Search in the site map")
        appears(app.buttons["Close"].firstMatch, "the experiment, with its Close")
        pageIsUp("The Mirror Search")
        // The essay under it has a logo too, which a folded Duo's experiment covers at another place than its own.
        tap(inFront(app.buttons.matching(identifier: "reader-home")), "the logo over an experiment")
        homeIsFresh("from an experiment")

        openCard(.talkingMachine)
        if isPad { openFromTheMenu(.likelyStory) } else { openEssay(.likelyStory) }
        tap(app.readerLogo, "the logo over an essay reached from outside the deck")
        homeIsFresh("from an essay in Latest, with a card left open on Home")

        searchInFull(for: "toddler")
        tap(found("search-row"), "the first result")
        articleShown("the article of the result")
        tap(app.readerLogo, "the logo over a result")
        homeIsFresh("from a search result")

        let list = openSettings(), about = buttons("About Artificial Minds").firstMatch
        bring(about, "About in Settings", in: list)
        tap(about, "About in Settings")
        articleShown("About")
        tap(app.readerLogo, "the logo over About")
        homeIsFresh("from About over Settings")
        XCTAssertFalse(any("settings-title").exists, "Settings does not come back")

        openCard(.attention)
        tap(app.buttons["bar-title"].firstMatch, "the logo on Home")
        homeIsFresh("on Home itself")
        until("each of the five taps has juggled the name once, and not \(juggles)") { juggles == 5 }
        theNameJugglesAndComesToRest()
    }

    /// The juggle is stopped at 300 milliseconds, with the dots in the air over the name. A second tap changes nothing, another tab, a turn, which
    /// ends it, and another app leave the name at rest and right, and a swipe back to Home moves nothing.
    private func theNameJugglesAndComesToRest() {
        ToolWaits.off()                      // the tool would wait for the name to come to rest, which a reader does not
        launch(.fresh, ["-uiTestingJuggleAt", "300"])
        let at = nameAndAir(), rest = settledLook(at.all), letter = look(at.letter), logo = app.buttons["bar-title"].firstMatch
        XCTAssertLessThan(look(at.air).ink, Self.blankInk, "nothing stands over the name at rest")
        func isAtRest(_ when: String, line: UInt = #line) {
            XCTAssertLessThan(settledLook(at.all).differs(from: rest), Self.sameLook, "\(when) the name stands as before", line: line)
        }
        openFromItsCard(.talkingMachine)
        tap(app.readerLogo, "the logo over an essay")
        dotsFly(over: at.air, "over Home, after a tap in an essay,")
        XCTAssertFalse(app.readerLogo.exists, "Home stands before its name moves")
        XCTAssertLessThan(look(at.letter).differs(from: letter), Self.sameLook, "the A keeps still")
        say("the tool finds the logo in a finger's reach while its dots are in the air: \(logo.isHittable)")
        tapOver(logo, left: 30, "the logo, with its dots in the air")
        dotsFly(over: at.air, "after a second tap on it")
        goTo("Latest")
        goTo("Home")
        isAtRest("after another tab")

        tap(logo, "the logo on Home")
        dotsFly(over: at.air, "on Home itself")
        thePrintedDotsLeaveNoTrace(at)
        // The device turns in the middle of the juggle, which is over with that. Else its dots would still stand in the air here.
        turn(.landscapeLeft)
        XCTAssertLessThan(upright(nameAndAir().air).ink, Self.blankInk, "on its side the name is at rest, with nothing over it")
        turn(.portrait)
        leaveAndReturn()
        isAtRest("after a turn and another app")
        until("two juggles, one for each tap at rest, and not \(juggles)") { juggles == 2 }

        openFromItsCard(.talkingMachine)
        leaveTheReader()
        sleep(2)
        isAtRest("after a swipe back")
        XCTAssertEqual(juggles, 2, "a swipe back moves nothing")
    }

    /// While the dots fly, paper stands where the drawing has them, to the last pixel: before a finger rests on the name, while it is
    /// pressed, and when the finger has slid off. A pressed name stands lower and is smaller (InkStamp), which its first letter tells.
    private func thePrintedDotsLeaveNoTrace(_ at: (all: CGRect, air: CGRect, letter: CGRect), line: UInt = #line) {
        let a = at.letter, k: CGFloat = (at.all.width - 4) / 2203, middle = CGPoint(x: a.minX + 1101.5 * k, y: a.midY)
        func trace(_ shot: UIImage, pressed: Bool) -> Int {
            let unit: CGFloat = pressed ? k * 0.967 : k, line: CGFloat = pressed ? middle.y + a.height * 0.1 : middle.y
            return [CGFloat(547), 981, 1664].map { (x: CGFloat) -> Int in
                let left: CGFloat = middle.x + (x - 1101.5 - 32) * unit
                return darkest(CGRect(x: left, y: line - 118 * unit, width: 64 * unit, height: 56 * unit), in: shot)
            }.min() ?? 0
        }
        settledLook(at.air)                  // the dots have come to where the juggle is stopped, and none is on its way over a place of its own
        let first = XCUIScreen.main.screenshot().image
        let film = watching { drag(readable.height * 0.4, from: middle, rest: 2) }
        let held = film.filter { darkest(CGRect(x: a.minX, y: a.minY, width: a.width, height: a.height * 0.1), in: $0) > 240 }
        let seen = [trace(first, pressed: false)] + held.map { trace($0, pressed: true) } + [trace(XCUIScreen.main.screenshot().image, pressed: false)]
        say("the darkest pixel where the printed dots lie, before, pressed and after: \(seen)")
        XCTAssertGreaterThan(held.count, 2, "the press is on film", line: line)
        XCTAssertGreaterThan(seen.min() ?? 0, 250, "no trace of the printed dots while they fly", line: line)
        dotsFly(over: at.air, "and they still fly then", line: line)
    }
}
