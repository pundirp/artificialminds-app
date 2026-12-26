import UIKit
import XCTest

final class MenuTests: FingerCase {
    /// A tap on an article in the Menu opens that article.
    func testAnArticleInTheMenuOpens() {
        launch()
        let list = openMenu(), tile = app.buttons["tile-" + Essay.toddler.id].firstMatch, what = "the Menu's tile of \(Essay.toddler.title)"
        loadMoreArticles(in: list)
        bring(tile, what, in: list)
        tap(tile, what)
        pageShown(.toddler)
    }

    /// A finger that rests on an article and then scrolls the list opens nothing, however long it rested.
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
    }

    // MARK: The website's menu of 23 December 2026

    /// The Menu's rows over the articles, from the top down.
    private func actions() -> [Seen] {
        let ids = ["menu-top", "menu-contents", "menu-map", "menu-about", "menu-settings"]
        return everything().filter { $0.type == .button && ids.contains($0.id) }.sorted { $0.frame.minY < $1.frame.minY }
    }

    /// The articles that the Menu shows, as a reader reads them.
    private func articles() -> [Seen] {
        everything().filter { $0.type == .button && $0.id.hasPrefix("tile-") }
            .sorted { abs($0.frame.minY - $1.frame.minY) < 2 ? $0.frame.minX < $1.frame.minX : $0.frame.minY < $1.frame.minY }
    }

    private func closeMenu(file: StaticString = #filePath, line: UInt = #line) {
        tap(inFront(buttons("Close")), "Close in the Menu", file: file, line: line)
        goes(app.buttons["tile-1"].firstMatch, "the Menu, after Close", file: file, line: line)
    }

    /// The rows, one under the other from the search field down, then the heading and the articles, and no other word.
    private func checkActions(_ names: [String], over page: String, file: StaticString = #filePath, line: UInt = #line) {
        let list = openMenu(file: file, line: line), rows = actions(), first = articles()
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
        let words = everything().filter { [.staticText, .button].contains($0.type) && $0.inList && !$0.inButton && list.contains($0.middle) && !$0.id.hasPrefix("tile-") }
        XCTAssertEqual(Set(words.map(\.label)).subtracting(names + ["Articles", "Load more"]), [], "no other word in the list", file: file, line: line)
    }

    /// What can be done stands over the articles: Top of page over a page, Contents where the page has contents, and always
    /// the site map, About and Settings.
    func testTheActionsStandOverTheArticles() {
        launch()
        checkActions(["Full site map", "About Artificial Minds", "Settings"], over: "Home")
        closeMenu()
        openEssay(.law)
        checkActions(["Contents", "Full site map", "About Artificial Minds", "Settings"], over: "an article at its start")
        tap(app.buttons["menu-about"].firstMatch, "About in the Menu")
        articleShown("About, by its row in the Menu")
        sleep(1)
        checkActions(["Full site map", "Settings"], over: "About, which has no contents and no row to itself")
        tap(app.buttons["menu-map"].firstMatch, "Full site map in the Menu")
        appears(app.buttons["menu-articles"].firstMatch, "the site map, with its way back")
        XCTAssertFalse(app.buttons["menu-map"].exists, "the site map has no row to itself")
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

    /// Top of page is there on an article and in the Gallery, and there alone more than one screen down. Without it the next
    /// row is the first, with no line over it. Home and About have it at no place.
    func testTopOfPageIsThereFarDownAlone() {
        launch()
        openEssay(.law)
        func check(_ expected: Bool, _ place: String, line at: UInt = #line) {
            let list = openMenu(), rows = actions()
            guard let first = rows.first, let last = rows.last else { return XCTFail("no rows \(place)", line: at) }
            say("\(place): \(rows.map(\.label)), ink over the first \(line(over: first, in: list)), over the last \(line(over: last, in: list))")
            XCTAssertEqual(first.id == "menu-top", expected, "Top of page \(place)", line: at)
            XCTAssertEqual(rows.contains { $0.id == "menu-top" }, expected, "Top of page \(place)", line: at)
            XCTAssertLessThan(line(over: first, in: list), Self.blankInk, "no line stands over the first row \(place)", line: at)
            XCTAssertGreaterThan(line(over: last, in: list), 0.03, "a line stands over the last row \(place)", line: at)
        }
        drag(-0.4 * readable.height)
        check(false, "less than one screen down an article")
        closeMenu()
        readPastOneScreen()
        check(true, "far down an article")
        closeMenu()
        checkActions(["Top of page", "Contents", "Full site map", "About Artificial Minds", "Settings"], over: "an article far down")
        tap(app.buttons["menu-about"].firstMatch, "About in the Menu")
        articleShown("About, by its row in the Menu")
        sleep(1)
        readPastOneScreen()
        check(false, "far down About")
        closeMenu()
        showTheBar()
        tap(app.readerLogo, "the logo")
        goes(app.readerLogo, "the page, after a tap on the logo")
        readPastOneScreen()
        check(false, "far down Home")
        closeMenu()
        goTo("Gallery")
        settledLook(readable)
        let start = app.staticTexts["Still Point Gallery"].firstMatch, stood = start.frame.minY
        check(false, "at the Gallery's start")
        closeMenu()
        readPastOneScreen()
        check(true, "far down the Gallery")
        tap(app.buttons["menu-top"].firstMatch, "Top of page in the Menu")
        goes(app.buttons["tile-1"].firstMatch, "the Menu, after Top of page")
        until("the Gallery is at its start again") { start.exists && abs(start.frame.minY - stood) < 2 }
    }

    /// At first the Menu shows full rows alone, the open article in the last place. Load more shows all twelve in order and
    /// goes, and the next time the Menu starts again with that first view.
    func testTheFirstViewHoldsFullRowsAndLoadMoreShowsTheRest() {
        launch()
        let columns = isPad ? 3 : 2, few = isPad ? 3 : 4
        func numbers() -> [Int] { articles().compactMap { Int($0.label.prefix { $0 != "," }) } }
        func check(_ expected: [Int], _ when: String, line: UInt = #line) {
            let cards = articles()
            say("\(when): \(cards.map { "\($0.label) \($0.frame)" })")
            XCTAssertEqual(numbers(), expected, when, line: line)
            for (k, c) in cards.enumerated() { XCTAssertEqual(c.frame.minY, cards[k - k % columns].frame.minY, accuracy: 1, "\(when): \(columns) in a row", line: line) }
            XCTAssertEqual(cards.count % columns, 0, "\(when): full rows alone", line: line)
        }
        let list = openMenu(), more = app.buttons["menu-more"].firstMatch
        check(Array(1...few), "the first view from Home")
        bring(more, "Load more", in: list)
        XCTAssertEqual(more.label, "Load more")
        XCTAssertGreaterThanOrEqual(more.frame.height, 43.5, "a finger has room on Load more")
        XCTAssertEqual(more.frame.midX, list.midX, accuracy: 2, "Load more stands in the middle")
        XCTAssertGreaterThanOrEqual(more.frame.minY, (articles().last?.frame.maxY ?? .infinity) - 1, "Load more is under the cards")
        loadMoreArticles(in: list)
        check(Array(1...12), "after Load more")
        // The label has the number, so the value says it no second time.
        for card in articles() { XCTAssertEqual(app.buttons[card.id].firstMatch.value as? String ?? "", "", "\(card.label): VoiceOver says the number once") }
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
        closeMenu()
        showTheBar()
        tap(app.readerLogo, "the logo")
        openEssay(.law)
        openMenu()
        check(Array(1...few), "over article 3, which is among the first")
        XCTAssertTrue(app.buttons["tile-" + Essay.law.id].firstMatch.isSelected, "the open article is marked")
    }

    /// Top of page takes a page that was read to its start and closes the Menu. Contents closes it and opens the contents,
    /// and never closes an iPad's column that stands open.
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
    }

    /// At the largest text four articles are shown, and the rows hold their words whole.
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
        loadMoreArticles(in: list)
        XCTAssertEqual(articles().count, 12, "all twelve after Load more")
    }

    /// While the reader types, the list holds what the words find and none of the rows, the heading or the cards. An empty
    /// field brings them back.
    func testTypingInTheMenuFindsArticlesAndChapters() {
        launch()
        openMenu()
        let field = app.textFields.firstMatch
        typeWords("fold", into: field, "the Menu's search field")
        appears(app.buttons["Predict how a protein folds"].firstMatch, "a chapter that has the word")
        XCTAssertFalse(menuIsUp, "no cards while the reader types")
        XCTAssertFalse(app.buttons["menu-settings"].exists || app.buttons["menu-more"].exists || app.staticTexts["Articles"].exists, "no rows while the reader types")
        XCTAssertTrue(app.buttons["menu-map"].firstMatch.exists, "the site map is offered under the finds")
        until("the field is empty again", within: 20) {
            tap(app.keyboards.keys["delete"].firstMatch, "the delete key")
            return ["", "Search Artificial Minds"].contains(field.value as? String ?? "")      // an empty field reads as its grey words
        }
        appears(app.buttons["tile-1"].firstMatch, "the cards, when the field is empty again")
        XCTAssertEqual(actions().map(\.label), ["Full site map", "About Artificial Minds", "Settings"])
    }
}
