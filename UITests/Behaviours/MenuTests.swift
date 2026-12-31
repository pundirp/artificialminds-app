import UIKit
import XCTest

final class MenuTests: FingerCase {
    /// A finger that rests on an article and then scrolls the list opens nothing, however long it rested. Nor does one that slides
    /// sideways. A plain tap right after a scroll opens the article.
    func testAFingerThatRestsAndThenScrollsOpensNothing() {
        launch()
        let list = openMenu()
        loadMoreArticles(in: list)
        var moved = 0
        for (rest, down) in [(0.1, true), (0.4, true), (0.8, false), (0.2, true), (0.5, false)] {
            // The article nearest the place where a thumb rests, low in the list or high in it.
            let thumb = list.minY + list.height * (down ? 0.75 : 0.3)
            let tiles = everything().filter { $0.id.hasPrefix("tile-") && list.contains($0.middle) }
            guard let under = tiles.min(by: { abs($0.middle.y - thumb) < abs($1.middle.y - thumb) }) else { return XCTFail("no article in the Menu's list") }
            drag((down ? -0.35 : 0.35) * list.height, in: list, from: under.middle, rest: rest, speed: 400)
            sleep(1)
            XCTAssertFalse(app.readerLogo.exists, "a finger that rested \(rest) seconds on '\(under.label)' and then scrolled opened an article")
            XCTAssertTrue(menuIsUp, "the Menu went away under a finger that rested \(rest) seconds and then scrolled")
            let now = app.buttons[under.id].firstMatch
            if !now.exists || abs(now.frame.midY - under.middle.y) > 20 { moved += 1 }
        }
        XCTAssertGreaterThanOrEqual(moved, 3, "the list follows the finger: it moved at \(moved) of 5 drags")
        let tile = app.buttons["tile-" + Essay.toddler.id].firstMatch, what = "the Menu's tile of \(Essay.toddler.title)"
        let f = bring(tile, what, in: list)
        move(from: CGPoint(x: f.minX + f.width * 0.2, y: f.midY), to: CGPoint(x: f.minX + f.width * 0.9, y: f.midY))
        XCTAssertTrue(menuIsUp && !app.readerLogo.exists, "a finger that slides sideways over an article opens nothing")
        bring(tile, what, in: list)
        tap(tile, what)
        pageShown(.toddler)
    }

    /// The same on the rows of the Menu's site map, and sideways on those of Search. A pull from the Menu's top closes it.
    func testAFingerThatScrollsTheSiteMapOpensNothing() {
        launch()
        var list = openTheMenusMap()
        let back = app.buttons["menu-articles"].firstMatch
        for (rest, speed, down) in [(0.05, 400, true), (0.1, 1200, true), (0.4, 400, false), (0.8, 400, true), (0.4, 1200, true), (0.1, 400, false)] as [(Double, CGFloat, Bool)] {
            drag((down ? -0.45 : 0.2) * list.height, in: list, x: list.minX + 60, rest: rest, speed: speed)
            sleep(1)
            XCTAssertTrue(back.exists && !app.readerLogo.exists, "the site map stays under a finger that rested \(rest) seconds and then scrolled")
        }
        let row = app.buttons[Essay.attention.title].firstMatch
        bring(row, "\(Essay.attention.title) in the site map", in: list)
        tap(row, "\(Essay.attention.title) in the site map")
        pageShown(.attention)
        leaveTheReader()
        list = openMenu()
        drag(0.8 * list.height, in: list, speed: 2400, hold: 0)
        until("a pull from its top closes the Menu") { !menuIsUp }
        XCTAssertFalse(app.readerLogo.exists, "and opens nothing")

        tap(inFront(buttons("Search")), "the Search button")
        appears(found("search-group"), "the site map in Search")
        guard let r = everything().first(where: { $0.id == "search-group" && searchList.contains($0.frame) })?.frame else { return XCTFail("no row of Search in sight") }
        for (from, to) in [(0.02, 0.7), (0.6, 0.1)] as [(CGFloat, CGFloat)] {
            move(from: CGPoint(x: r.minX + r.width * from, y: r.midY), to: CGPoint(x: r.minX + r.width * to, y: r.midY))
            sleep(1)
            XCTAssertFalse(app.readerLogo.exists, "a finger that slides sideways over a row of Search opens nothing")
        }
    }

    // MARK: The website's menu of 23 December 2026

    /// The Menu's rows over the articles, from the top down.
    private func actions() -> [Seen] {
        let ids = ["menu-top", "menu-contents", "menu-map", "menu-about", "menu-still-point", "menu-settings"]
        return everything().filter { $0.type == .button && ids.contains($0.id) }.sorted { $0.frame.minY < $1.frame.minY }
    }

    /// The articles that the Menu shows, as a reader reads them.
    private func articles() -> [Seen] {
        everything().filter { $0.type == .button && $0.id.hasPrefix("tile-") }
            .sorted { abs($0.frame.minY - $1.frame.minY) < 2 ? $0.frame.minX < $1.frame.minX : $0.frame.minY < $1.frame.minY }
    }

    /// The rows, one under the other from the search field down, then the heading and the articles, and no other word.
    private func checkActions(_ names: [String], over page: String, file: StaticString = #filePath, line: UInt = #line) {
        let list = openMenu(file: file, line: line), rows = actions(), first = articles()
        settledLook(list)                    // the hair lines are read off the picture, and the sheet still comes up in it
        say("over \(page): \(rows.map { "\($0.label) \($0.frame)" }), list \(list)")
        XCTAssertEqual(rows.map(\.label), names, "the rows over \(page)", file: file, line: line)
        guard let top = rows.first, let foot = rows.last, let card = first.first else { return XCTFail("no rows", file: file, line: line) }
        XCTAssertEqual(top.frame.minY, list.minY + 8, accuracy: 2, "over \(page) the Menu opens at its top", file: file, line: line)
        for (a, b) in zip(rows, rows.dropFirst()) {
            XCTAssertEqual(b.frame.maxY, a.frame.maxY + 49, accuracy: 1.5, "\(b.label) stands right under \(a.label), a hair line between", file: file, line: line)
            XCTAssertEqual(b.frame.minX, a.frame.minX, accuracy: 1, "\(b.label) starts where \(a.label) does", file: file, line: line)
        }
        // 48 points and the hair lines at its edges.
        for r in rows { XCTAssertEqual(r.frame.height, 49, accuracy: 1.1, "\(r.label): the website's height", file: file, line: line) }
        let heading = app.staticTexts["Articles"].firstMatch
        XCTAssertTrue(heading.exists, "the heading over the articles", file: file, line: line)
        XCTAssertGreaterThan(heading.frame.minY, foot.frame.maxY, "the heading is under the rows", file: file, line: line)
        XCTAssertGreaterThan(card.frame.minY, heading.frame.maxY, "the articles are under their heading", file: file, line: line)
        XCTAssertLessThan(self.line(over: top, in: list), Self.blankInk, "no line stands over the first row over \(page)", file: file, line: line)
        XCTAssertGreaterThan(self.line(over: foot, in: list), 0.03, "a line stands over the last row over \(page)", file: file, line: line)
        let words = everything().filter { [.staticText, .button].contains($0.type) && $0.inList && !$0.inButton && list.contains($0.middle) && !$0.id.hasPrefix("tile-") && !Self.experimentIDs.map { "menu-" + $0 }.contains($0.id) }
        XCTAssertEqual(Set(words.map(\.label)).subtracting(names + ["Articles", "Load more", "Experiments"]), [], "no other word in the list", file: file, line: line)
    }

    /// What can be done stands over the articles: Top of page over an article or the Gallery more than one screen down and nowhere else, Contents
    /// where the page has contents, About Still Point over the Gallery alone, and always the site map, About and Settings but over themselves.
    /// No line stands over the first row.
    func testTheRowsAreThoseOfThePageUnderTheMenu() {
        launch()
        let always = ["Full site map", "About Artificial Minds", "Settings"]
        checkActions(always, over: "Home")
        closeMenu()
        openEssay(.law)
        drag(-0.4 * readable.height)
        checkActions(["Contents"] + always, over: "an article less than one screen down")
        closeMenu()
        readPastOneScreen()
        checkActions(["Top of page", "Contents"] + always, over: "an article far down")
        tap(app.buttons["menu-about"].firstMatch, "About in the Menu")
        articleShown("About, by its row in the Menu")
        sleep(1)
        readPastOneScreen()
        checkActions(["Full site map", "Settings"], over: "About far down, which has no contents, no way to its top and no row to itself")
        tap(app.buttons["menu-map"].firstMatch, "Full site map in the Menu")
        appears(app.buttons["menu-articles"].firstMatch, "the site map, with its way back")
        XCTAssertFalse(app.buttons["menu-map"].exists, "the site map has no row to itself")
        tap(inFront(buttons("Close")), "Close in the Menu")
        showTheBar()
        tap(app.readerLogo, "the logo")
        goes(app.readerLogo, "the page, after a tap on the logo")
        readPastOneScreen()
        checkActions(always, over: "Home far down, which has no way to its top here")
        closeMenu()
        goTo("Gallery")
        settledLook(readable)
        let there = ["Full site map", "About Artificial Minds", "About Still Point", "Settings"]
        checkActions(there, over: "the Gallery's start")
        closeMenu()
        readPastOneScreen()
        checkActions(["Top of page"] + there, over: "the Gallery far down")
        // A page over the Gallery is not the Gallery.
        openFromTheOpenMenu("menu-about", "About Artificial Minds")
        checkActions(["Full site map", "Settings"], over: "About over the Gallery")
    }

    private func openFromTheOpenMenu(_ id: String, _ name: String) {
        tap(app.buttons[id].firstMatch, "\(name) in the Menu")
        articleShown("\(name), by its row in the Menu")
        sleep(1)
    }

    /// The hair line that a row has over it when another stands above: the share of its place that is not paper.
    private func line(over row: Seen, in list: CGRect) -> Double {
        let near = row.frame.height / 12, wide = list.width * 0.4
        return look(CGRect(x: list.midX, y: row.frame.minY - near, width: wide, height: near + near)).ink
    }

    /// Reads on by more than one screen, in drags that stop before the finger lifts.
    private func readPastOneScreen() {
        var gone: CGFloat = 0
        while gone < window.height * 1.5 { let step = readable.height * 0.6; drag(-step, speed: 1200); gone += step }
        settledLook(pagePart)
    }


    /// At first the Menu shows full rows alone, the open article in the last place. Load more shows all twelve in order and
    /// goes, and the next time the Menu starts again with that first view. Each card has its drawing on pink, its number and its whole
    /// title, and is as large as those beside it. The open article's has a folded corner, and a tap on it opens no second copy.
    func testTheFirstViewHoldsFullRowsAndLoadMoreShowsTheRest() {
        for times in [2, 3, 4, 5, 6] {
            launch(.fresh)
            let list = openMenu(), more = app.buttons["menu-more"].firstMatch
            bring(more, "Load more", in: list)
            let began = Date()
            tapQuickly(more, "Load more", times: times)
            let took = Date().timeIntervalSince(began)
            usleep(2_500_000)
            say("LOOK \(times) taps, \(took) s: article \(app.readerLogo.exists), cards \(articles().count), \(app.staticTexts["probe"].firstMatch.label)")
        }
        XCTFail("a look")
    }

    func old() {
        launch()
        let columns = isPad ? 3 : 2, few = isPad ? 3 : 4
        func numbers() -> [Int] { articles().compactMap { Int($0.label.prefix { $0 != "," }) } }
        func check(_ expected: [Int], _ when: String, line: UInt = #line) {
            let cards = articles()
            say("\(when): \(cards.map { "\($0.label) \($0.frame)" })")
            XCTAssertEqual(numbers(), expected, when, line: line)
            for (k, c) in cards.enumerated() {
                let first = cards[k - k % columns].frame
                XCTAssertEqual(c.frame.minY, first.minY, accuracy: 1, "\(when): \(columns) in a row", line: line)
                XCTAssertEqual(c.frame.height, first.height, accuracy: 1, "\(when): \(c.label) is as tall as its row", line: line)
                XCTAssertEqual(c.frame.width, first.width, accuracy: 1, "\(when): \(c.label) is as wide as the others", line: line)
            }
            XCTAssertEqual(cards.count % columns, 0, "\(when): full rows alone", line: line)
        }
        let list = openMenu(), more = app.buttons["menu-more"].firstMatch
        check(Array(1...few), "the first view from Home")
        XCTAssertTrue(articles().prefix(columns).allSatisfy { list.contains($0.frame) }, "a whole row of cards stands on the Menu's first screen, in \(list)")
        XCTAssertFalse(app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'tile-' AND selected == true")).firstMatch.exists, "no article is marked over Home")
        bring(more, "Load more", in: list)
        XCTAssertEqual(more.label, "Load more")
        XCTAssertGreaterThanOrEqual(more.frame.height, 43.5, "a finger has room on Load more")
        XCTAssertEqual(more.frame.midX, list.midX, accuracy: 2, "Load more stands in the middle")
        XCTAssertGreaterThanOrEqual(more.frame.minY, (articles().last?.frame.maxY ?? .infinity) - 1, "Load more is under the cards")
        let heading = app.staticTexts["menu-experiments"].firstMatch, first = app.buttons["tile-1"].firstMatch
        XCTAssertEqual(heading.label, "Experiments")
        let before = heading.frame.minY - first.frame.minY
        // On an iPad four quick taps in half a second: a card comes up under the finger, and takes none of them. On a phone the gap between two does.
        tapQuickly(more, "Load more", times: isPad ? 4 : 1)
        goes(more, "Load more, after the taps")
        XCTAssertFalse(app.readerLogo.exists, "the taps after the first open no article")
        check(Array(1...12), "after Load more")
        XCTAssertGreaterThan(heading.frame.minY - first.frame.minY, before + 300, "Load more pushes the experiments down")
        XCTAssertGreaterThan(heading.exists ? heading.frame.minY : 0, articles().last?.frame.maxY ?? .infinity, "the experiments stand under all the articles")
        for card in articles() where list.contains(card.frame) {
            // The drawing fills the card's upper part, three to two, and the number and the title stand under it.
            let part = card.frame.insetBy(dx: 8, dy: 8).divided(atDistance: (card.frame.width - 16) / 1.5, from: .minYEdge)
            XCTAssertGreaterThan(look(part.slice).ink, 0.02, "\(card.label): its drawing")
            XCTAssertGreaterThan(share(of: part.slice) { r, g, b in r > 249 && (241...249).contains(g) && (239...247).contains(b) }, 0.2, "\(card.label): the pale pink ground")
            let foot = card.frame.insetBy(dx: 8, dy: 3).divided(atDistance: 3, from: .maxYEdge).slice
            XCTAssertLessThan(share(of: foot) { r, _, _ in r < 110 }, 0.001, "\(card.label): the title ends inside its card")
            XCTAssertGreaterThan(look(part.remainder).ink, 0.02, "\(card.label): its number and title")
            // The label has the number, so the value says it no second time.
            XCTAssertEqual(app.buttons[card.id].firstMatch.value as? String ?? "", "", "\(card.label): VoiceOver says the number once")
        }
        closeMenu()
        openMenu()
        check(Array(1...few), "when the Menu opens again")
        XCTAssertTrue(more.exists, "Load more is back when the Menu opens again")
        closeMenu()
        openEssay(.talkingMachine)
        openMenu()
        check(Array(1..<few) + [6], "over article 6")
        let mine = app.buttons["tile-" + Essay.talkingMachine.id].firstMatch
        XCTAssertTrue(mine.isSelected, "the open article is marked")
        // Its corner is folded over, in red.
        func red(_ e: XCUIElement) -> Double {
            let f = atRest(e)
            return share(of: f.divided(atDistance: 30, from: .maxXEdge).slice.divided(atDistance: 30, from: .minYEdge).slice) { r, g, _ in r - g > 100 }
        }
        XCTAssertGreaterThan(red(mine), 0.05, "the open article's card has a folded corner")
        XCTAssertLessThan(red(app.buttons["tile-1"].firstMatch), 0.01, "another card has none")
        tap(mine, "the card of the article that is open")
        until("the Menu closes") { !menuIsUp }
        leaveTheReader()                     // one step: no second copy was opened
        openEssay(.talkingMachine)
        showTheBar()
        tap(app.readerLogo, "the logo")
        openEssay(.law)
        openMenu()
        check(Array(1...few), "over article 3, which is among the first")
        XCTAssertTrue(app.buttons["tile-" + Essay.law.id].firstMatch.isSelected, "the open article is marked")
        experimentCards("menu-", inARow: 3, in: list, margins: list.minX...list.maxX, opens: [])
    }

    /// Top of page takes a page that was read to its start and closes the Menu. Contents closes it and opens the contents,
    /// and never closes an iPad's column that stands open. The Gallery goes to its start as an article does. About Still Point opens the
    /// Gallery's introduction at the top of the screen from far down, closed or open.
    func testTopOfPageAndContentsDoTheirWork() {
        launch()
        openEssay(.law)
        guard let mark = pageWordsInSight().first(where: { $0.label.count > 3 }) else { return XCTFail("no words at the page's top") }
        readPastOneScreen()
        let away = pageItems().first { $0.type == .staticText && $0.label == mark.label }?.frame.minY ?? -.infinity
        XCTAssertLessThan(away, mark.frame.minY - 300, "the page has moved")
        openMenu()
        tap(app.buttons["menu-top"].firstMatch, "Top of page in the Menu")
        goes(app.buttons["tile-1"].firstMatch, "the Menu, after Top of page")
        settledLook(pagePart)
        standsWhereItStood(mark, "the page's first words, after Top of page")
        XCTAssertTrue(isInReach(app.readerLogo), "with the page's bar over them")

        let list = app.scrollViews["contents-list"].firstMatch
        if isPad {
            XCTAssertTrue(list.exists, "an iPad opens an article with its contents beside it")
            openMenu()
            tap(app.buttons["menu-contents"].firstMatch, "Contents in the Menu")
            goes(app.buttons["tile-1"].firstMatch, "the Menu, after Contents")
            sleep(1)
            XCTAssertTrue(list.exists, "the open column stays")
            tap(inFront(buttons("Contents")), "Contents in the bar")
            goes(list, "the column, after a tap on Contents in the bar")
        }
        openMenu()
        tap(app.buttons["menu-contents"].firstMatch, "Contents in the Menu")
        appears(list, "the contents, by their row in the Menu")
        XCTAssertFalse(menuIsUp, "the Menu is closed")
        if !isPad { tap(inFront(buttons("Close")), "Close in Contents") }
        leaveTheReader()

        goTo("Gallery")
        settledLook(readable)
        let start = app.staticTexts["Still Point Gallery"].firstMatch, stood = start.frame.minY
        tapInTheMenuOverAGlidingList("menu-top", "Top of page in the Menu")
        until("the Gallery is at its start again") { start.exists && abs(start.frame.minY - stood) < 2 }

        let line = app.descendants(matching: .any).matching(NSPredicate(format: "label == 'About Still Point' AND identifier != 'menu-still-point'")).firstMatch
        let story = app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] 'Ninety-Nine Works'")).firstMatch
        XCTAssertFalse(story.exists, "the introduction is closed at first")
        for state in ["closed", "open"] {
            tapInTheMenuOverAGlidingList("menu-still-point", "About Still Point in the Menu, with the introduction \(state)")
            goes(app.buttons["tile-1"].firstMatch, "the Menu, after About Still Point")
            until("the introduction, which was \(state), is open in sight") { isInReach(story) }
            settledLook(readable)
            let at = line.frame, top = readable.minY
            say("the introduction, \(state) before: its line at \(at), its first words at \(story.frame), the list from \(top)")
            XCTAssertTrue(at.minY >= top - 2 && at.minY < top + 60, "its line stands at the top, at \(at)")
            XCTAssertGreaterThan(story.frame.minY, at.midY, "its words begin under that line")
            XCTAssertLessThan(story.frame.minY, top + 140, "and right under it")
        }
    }

    /// A row of the Menu, tapped far down a list that still glides. The tool would wait until the list has come to rest, which a reader
    /// does not, so the place of the Menu's button is read before the flicks.
    private func tapInTheMenuOverAGlidingList(_ row: String, _ what: String) {
        let button = inFront(buttons("Menu")).frame
        ToolWaits.off()
        for _ in 0..<3 { drag(-0.55 * readable.height, in: readable, rest: 0.02, speed: 4000, hold: 0) }
        tapWhere(button)
        let first = app.buttons["tile-1"].firstMatch      // a sheet that is still rising takes no tap
        appears(first, "the Menu's articles")
        atRest(first)
        tap(app.buttons[row].firstMatch, what)
        ToolWaits.on()
    }

    /// At the largest text four articles are shown, and the rows and the cards hold their words whole.
    func testTheMenuAtTheLargestText() {
        launch(textSize: "AccessibilityXXXL")
        openEssay(.law)
        readPastOneScreen()
        let list = openMenu(), cards = articles()
        XCTAssertEqual(cards.count, 4, "four articles at the largest text")
        if !isPad { for (a, b) in zip(cards, cards.dropFirst()) { XCTAssertGreaterThan(b.frame.minY, a.frame.maxY, "one card in a row") } }
        let (looked, faults) = layoutFaults()
        say("\(looked) things looked at, \(faults.count) faults")
        XCTAssertEqual(faults, [], "the Menu at the largest text")
        // The words of a row have the width that the icon leaves, and the longest word fits in it.
        let traits = UITraitCollection(preferredContentSizeCategory: .accessibilityExtraExtraExtraLarge)
        let letter = UIFontMetrics(forTextStyle: .body).scaledValue(for: 17, compatibleWith: traits)
        let font = UIFont(name: "Iowan Old Style", size: letter) ?? .systemFont(ofSize: letter)
        for id in ["menu-top", "menu-contents", "menu-map", "menu-about", "menu-settings"] {
            let row = app.buttons[id].firstMatch, f = bring(row, row.label, in: list)
            let widest = row.label.split(separator: " ").map { (String($0) as NSString).size(withAttributes: [.font: font]).width }.max() ?? 0
            say("\(row.label): \(f), its widest word \(widest)")
            XCTAssertLessThan(widest, f.width - 28 - 14, "\(row.label): no word is broken")
            // As tall as its lines: a line that did not fit would be cut with dots.
            let lines = (row.label as NSString).boundingRect(with: CGSize(width: f.width - 42, height: 2000), options: .usesLineFragmentOrigin,
                                                             attributes: [.font: font], context: nil).height / font.lineHeight
            XCTAssertGreaterThan(f.height, (lines.rounded() - 0.5) * font.lineHeight, "\(row.label): no line is cut")
        }
        // A card's words have its width there, with the number in their line.
        let small = UIFontMetrics(forTextStyle: .subheadline).scaledValue(for: 15, compatibleWith: traits)
        let longest = ("Transformer" as NSString).size(withAttributes: [.font: UIFont(name: "Iowan Old Style", size: small) ?? .systemFont(ofSize: small)]).width
        XCTAssertGreaterThan((cards.first?.frame.width ?? 0) - 16, longest, "the longest word of a title fits in its card")
        loadMoreArticles(in: list)
        XCTAssertEqual(articles().count, 12, "all twelve after Load more")
    }

    /// The Menu's field finds what Search finds, at each letter and with the keyboard up: a word of a sentence too, as "therm", which no title and no
    /// chapter has. Over a tab and over an article. No row of the Menu's own is left then, and an empty field brings them back. A result over an
    /// article comes back to that article, and one over a tab to the results. A word that nobody wrote is said to be one.
    func testTypingInTheMenuFindsWhatSearchFinds() {
        launch()
        // The app has just started for the first time.
        let first = search(for: "therm")
        appears(found("search-row"), "a sentence that has 'therm', in Search")
        XCTAssertEqual(first.value as? String, "therm", "no letter is lost")
        sleep(1)
        let count = resultCount.label, sentence = found("search-row").label
        say("Search finds \(count) for 'therm', the first: \(sentence)")
        closeSearch()

        func finds(over place: String, line: UInt = #line) {
            openMenu(line: line)
            let field = app.textFields["menu-field"].firstMatch
            typeWords("t", into: field, "the Menu's search field over \(place)", line: line)
            appears(found("search-group"), "the site map, at the first letter", line: line)
            XCTAssertTrue(app.keyboards.firstMatch.exists, "the keyboard stays as the list changes", line: line)
            for ch in "herm" { tapKey(ch, line: line) }
            until("the field holds 'therm' over \(place), it holds '\(field.value as? String ?? "")'", within: 4, line: line) { field.value as? String == "therm" }
            until("the Menu over \(place) finds as much as Search, \(count)", line: line) { resultCount.exists && resultCount.label == count }
            XCTAssertTrue(app.keyboards.firstMatch.exists, "the keyboard is still up", line: line)
            XCTAssertEqual(found("search-row").label, sentence, "and the same sentence first", line: line)
            XCTAssertFalse(menuIsUp || app.buttons["menu-settings"].exists || app.buttons["menu-more"].exists || app.staticTexts["Articles"].exists, "none of the Menu's own rows while the reader types", line: line)
        }
        finds(over: "Home")
        let field = app.textFields["menu-field"].firstMatch
        until("the field is empty again", within: 20) {
            tap(app.keyboards.keys["delete"].firstMatch, "the delete key")
            return ["", field.placeholderValue].contains(field.value as? String ?? "")      // an empty field reads as its grey words
        }
        appears(app.buttons["tile-1"].firstMatch, "the cards, when the field is empty again")
        XCTAssertTrue(app.keyboards.firstMatch.exists, "the keyboard is still up")
        XCTAssertEqual(actions().map(\.label), ["Full site map", "About Artificial Minds", "Settings"])
        tap(app.buttons["menu-map"].firstMatch, "Full site map, with the keyboard up")
        appears(app.buttons["menu-articles"].firstMatch, "the whole site map")
        goes(app.keyboards.firstMatch, "the keyboard over the site map")
        typeWords("zebra", into: field, "the Menu's search field")
        appears(app.staticTexts[Self.nothingFound].firstMatch, "the line that nobody wrote this word")
        XCTAssertFalse(found("search-row").exists, "there is no result")
        tap(inFront(buttons("Clear")), "Clear in the Menu's field")
        appears(app.buttons["menu-articles"].firstMatch, "what stood there before the word")
        tap(inFront(buttons("Close")), "Close in the Menu")
        goes(field, "the Menu, after Close")

        // Over a tab Close in an experiment leads back to the results, and to the tab under them.
        guard let (words, line) = try? Self.wordsOfAnExperiment() else { return XCTFail("no two words stand in one sentence of an experiment alone") }
        goTo("Latest")
        openMenu()
        typeWords(words, into: field, "the Menu's search field over Latest")
        let row = found("search-row", line)
        appears(row, "a sentence of an experiment")
        let few = resultCount.label
        bring(row, "a sentence of an experiment, over the keyboard", in: searchList)
        tap(row, "a sentence of an experiment, with the keyboard up")
        pageIsUp("the experiment of the sentence")
        tap(inFront(buttons("Close")), "Close in the experiment")
        until("the results are back") { isInReach(row) && resultCount.label == few }
        XCTAssertFalse(app.keyboards.firstMatch.exists, "with no keyboard over them")
        closeSearch()
        XCTAssertTrue(tab("Latest").isSelected, "and Latest under them")

        openEssay(.law)
        closeTheColumn()
        finds(over: "an article")
        let other = found("search-row", "Thermodynamics")
        bring(other, "a sentence of another article", in: searchList)
        tap(other, "a sentence of another article")
        goes(field, "the Menu, after a tap on a result")
        until("another page stands over the article") { isInReach(app.readerLogo) && !isPage(.law) }
        sleep(1)
        goBack()
        until("one step back is the article again") { isPage(.law) }
    }

    /// One key of the keyboard that is up.
    private func tapKey(_ ch: Character, line: UInt = #line) {
        let keys = app.keyboards.firstMatch.keys
        guard let key = [String(ch), String(ch).uppercased()].map({ keys[$0] }).first(where: { $0.exists }) else { return XCTFail("no key for '\(ch)': the keyboard has gone", line: line) }
        tapWhere(key.frame)
    }

    /// The site map in the Menu is Search's: the same names, numbers and edges. Its first row goes back to the articles, a chapter in it opens
    /// its place, and its last row is the privacy policy.
    func testTheMenusSiteMapIsSearchs() {
        launch()
        func rows(_ part: CGRect) -> [(name: String, number: String, start: CGFloat)] {
            everything().filter { $0.type == .button && part.contains($0.frame) && $0.frame.height > 40 && !$0.id.hasPrefix("menu-") }.sorted { $0.frame.minY < $1.frame.minY }.map {
                let number = app.buttons.matching(NSPredicate(format: "label == %@", $0.label)).firstMatch.value as? String ?? ""
                return ($0.label, number, titleStart($0.frame, numbered: !number.isEmpty, card: $0.frame.height > 60) - $0.frame.minX)
            }
        }
        var list = openTheMenusMap()
        let mine = rows(list)
        tap(app.buttons["menu-articles"].firstMatch, "Articles, over the site map")
        appears(app.buttons["tile-1"].firstMatch, "the articles again")
        tap(inFront(buttons("Close")), "Close in the Menu")
        goes(app.buttons["menu-articles"].firstMatch, "the Menu, after Close")
        tap(inFront(buttons("Search")), "the Search button")
        appears(found("search-group"), "the site map in Search")
        settledLook(window)
        let theirs = rows(searchList), n = min(mine.count, theirs.count)
        say("the Menu's \(mine), Search's \(theirs)")
        XCTAssertGreaterThanOrEqual(n, 4, "enough rows to compare")
        for (a, b) in zip(mine, theirs) {
            XCTAssertEqual(a.name, b.name, "the same rows in the same order")
            XCTAssertEqual(a.number, b.number, "\(a.name): the same number")
            XCTAssertEqual(a.start, b.start, accuracy: 2, "\(a.name): the same edge")
        }
        closeSearch()
        list = openTheMenusMap()
        let last = app.buttons["Privacy Policy"].firstMatch, chapter = app.buttons["The answer points back at humans"].firstMatch
        bring(chapter, "a chapter in the site map", in: list)
        bring(last, "the map's last row", in: list)
        XCTAssertFalse(app.buttons["menu-about"].exists, "nothing stands under the map")
        bring(chapter, "a chapter in the site map", in: list)
        tap(chapter, "a chapter in the site map")
        articleShown("the essay of the chapter")
        until("the chapter is in sight") { pageWordsInSight().contains { $0.label == "The answer points back at humans" } }
    }
}
