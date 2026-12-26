import XCTest

final class SearchTests: FingerCase {
    /// A word is typed and the results stand under their articles, a result opens the article with the result's own line on
    /// the screen, and a swipe back returns to the same results.
    func testAResultOpensAtItsLineAndComesBackToTheResults() {
        launch()
        let field = search(for: "watermark")
        pressSearchKey()
        goes(app.keyboards.firstMatch, "the keyboard, after its Search key")
        let rows = app.buttons.matching(identifier: "search-row")
        let row = rows.firstMatch
        appears(row, "a result for 'watermark'")
        standsInItsBox(field)
        standsUnderItsArticle(row, "watermark")
        let around = app.scrollViews.containing(.button, identifier: "search-row").firstMatch
        let list = around.exists ? around.frame.intersection(window) : readable
        bring(row, "the first result", in: list)
        let result = row.label, stood = atRest(row), count = rows.count
        say("\(count) results made, the first: '\(result.prefix(100))'")
        tap(row, "the first result")
        articleShown("the article of the result")
        until("the result's own line is on the screen: '\(result.prefix(80))'", within: 12) {
            pageWordsInSight().contains { Self.wordsInCommon($0.label, result) >= 5 }
        }
        goBack()
        goes(app.readerLogo, "the article, after a swipe back")
        XCTAssertEqual(field.value as? String, "watermark", "the search still holds the word")
        appears(row, "the results, after a swipe back")
        XCTAssertEqual(row.label, result, "the first result is the same")
        XCTAssertEqual(atRest(row).minY, stood.minY, accuracy: 2, "and stands where it stood")
    }

    /// Duet's third walk, N1: a result was looked at for two seconds, and the same article, opened from the list later, came
    /// up at that line, near its end. A look that short leaves no place: the article opens at its title.
    func testALookAtAResultLeavesNoPlaceInTheArticle() {
        launch()
        _ = search(for: "shirt")
        pressSearchKey()
        let row = app.buttons.matching(NSPredicate(format: "identifier == 'search-row' AND label CONTAINS 'one transformer predicts how a protein'")).firstMatch
        bring(row, "the result near the end of \(Essay.attention.title)")
        tap(row, "that result")
        articleShown("the article of the result")
        sleep(2)
        goBack()
        goes(app.readerLogo, "the article, after a swipe back")
        tap(inFront(buttons("Close")), "Close in Search")
        openEssay(.attention)
        let title = app.webViews.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'How Attention'")).firstMatch
        appears(title, "the article's title")
        sleep(1)                             // a kept place is put back up to half a second after the page
        let at = atRest(title)
        XCTAssertTrue(window.contains(at), "the article opens at its title, which stands at \(Int(at.minY)) in a window \(Int(window.height)) high")
    }

    /// Words typed, Search closed, the device turned: Search and the Menu are paper and rows down to their foot.
    func testSearchAndTheMenuFillTheirSheetsAfterTypingAndATurn() {
        launch()
        let field = search(for: "mem")
        let list = app.scrollViews.containing(.button, identifier: "search-group").firstMatch
        for (words, side) in [("", UIDeviceOrientation.landscapeLeft), ("o", .portrait), ("r", .landscapeRight)] {
            if !words.isEmpty { typeWords(words, into: field, "the search field") }
            tap(inFront(buttons("Close")), "Close in Search")
            goes(field, "Search, after Close")
            turn(side)
            openMenu()
            reachesItsFoot(app.scrollViews.containing(.button, identifier: "tile-1").firstMatch, "the Menu, turned to \(side.rawValue)")
            tap(inFront(buttons("Close")), "Close in the Menu")
            goes(app.buttons["tile-1"].firstMatch, "the Menu, after Close")
            tap(inFront(buttons("Search")), "the Search button")
            appears(field, "the search field")
            atRest(field)
            reachesItsFoot(list, "Search, turned to \(side.rawValue)")
        }
    }

    /// With the keyboard up the list scrolls until its last result stands over the keys, also when all of it fits on a
    /// screen without a keyboard.
    func testTheLastResultComesOverTheKeyboard() {
        launch()
        _ = search(for: isPad ? "signals" : "lobster")
        appears(app.buttons.matching(identifier: "search-row").firstMatch, "results")
        sleep(1)                             // the fuller search, once typing has stopped
        let keys = app.keyboards.firstMatch
        let list = listInSight()
        var last: Seen?
        let end = Date().addingTimeInterval(60)
        while Date() < end {
            let low = everything().filter { ["search-row", "search-section", "search-more"].contains($0.id) }.max { $0.frame.minY < $1.frame.minY }
            guard let low, low.label != last?.label else { break }
            last = low
            say("lowest now '\(low.label.prefix(40))' at \(low.frame), the keys at \(keys.frame), the list \(list)")
            bring(app.buttons.matching(NSPredicate(format: "identifier == %@ AND label == %@", low.id, low.label)).firstMatch, "the lowest result", in: list)
        }
        guard let last else { return XCTFail("no result in the list") }
        let row = app.buttons.matching(NSPredicate(format: "identifier == %@ AND label == %@", last.id, last.label)).firstMatch
        XCTAssertTrue(keys.exists, "the keyboard is still up")
        XCTAssertLessThanOrEqual(row.frame.maxY, list.maxY, "the last result stands over the keyboard")
        XCTAssertTrue(row.isHittable, "a finger reaches the last result")
    }

    /// Before typing, and when nothing is found, the list is the whole site map: each article's card, then its groups by name
    /// with their numbers.
    func testTheSiteMapStandsBeforeTypingAndWhenNothingIsFound() {
        launch()
        tap(inFront(buttons("Search")), "the Search button")
        let field = app.textFields["search-field"].firstMatch
        appears(field, "the search field")
        standsInItsBox(field)
        XCTAssertFalse(app.buttons["Clear"].exists, "nothing to clear")
        map("before typing")
        // Article 11's networks belong to the chapter over them, so no line cuts them off from it.
        let network = app.buttons.matching(NSPredicate(format: "identifier == 'search-section' AND label == 'Recognise a song'")).firstMatch
        bring(network, "the first network of article 11", in: listInSight())
        let chapter = app.buttons.matching(NSPredicate(format: "identifier == 'search-section' AND label == 'The dozen networks'")).firstMatch
        XCTAssertGreaterThan(hairLine(over: chapter), 0.2, "a hair line stands over the chapter of the networks")
        XCTAssertLessThan(hairLine(over: network), 0.02, "none stands over a network")
        typeWords("xylophone", into: field, "the search field")
        let none = app.staticTexts["Nothing on Artificial Minds has this word."].firstMatch
        appears(none, "the line that nothing was found")
        XCTAssertGreaterThan(none.frame.minY, field.frame.maxY, "it stands under the field")
        XCTAssertGreaterThan(share(of: none.frame) { r, _, _ in r < 80 }, 0.01, "in ink")
        map("nothing found")
        tap(app.buttons["Clear"].firstMatch, "Clear")
        goes(none, "the line that nothing was found, after Clear")
        XCTAssertFalse(app.buttons["Clear"].exists, "nothing to clear")
        let story = app.buttons.matching(identifier: "search-section").firstMatch
        XCTAssertGreaterThanOrEqual(story.frame.height, 44, "a row has a finger's height")
        tap(story, "'\(story.label)'")
        goes(field, "Search, after a tap on a row")
    }

    /// At the largest text every word of the results is whole and has its room.
    func testResultsAtTheLargestTextAreNotCut() {
        launch(textSize: "AccessibilityXXXL")
        _ = search(for: "memory")
        pressSearchKey()
        appears(app.buttons.matching(identifier: "search-group").firstMatch, "the first article")
        let list = app.scrollViews.containing(.button, identifier: "search-group").firstMatch.frame.intersection(window)
        var seen = Set<String>()
        let end = Date().addingTimeInterval(50)
        while Date() < end, seen.count < 12 {
            settledLook(window, most: 2)
            XCTAssertEqual(layoutFaults().faults, [], "after \(seen.count) rows")
            for e in everything() where ["search-group", "search-section", "search-row"].contains(e.id) && seen.insert(e.id + e.label).inserted {
                let card = e.id == "search-group", small = card || e.id == "search-row"
                let font = Self.large(small ? 15 : 17, small ? .subheadline : .body), room = e.frame.width - (card ? 16 : 0)
                let widest = e.label.split(separator: " ").map { ($0 as NSString).size(withAttributes: [.font: font]).width }.max() ?? 0
                let high = (e.label as NSString).boundingRect(with: CGSize(width: room, height: 9_000), options: .usesLineFragmentOrigin, attributes: [.font: font], context: nil).height
                // A card has its drawing over the words: 54 points, 8 under it and 8 at the edges.
                XCTAssertLessThanOrEqual(widest, room, "a word of '\(e.label.prefix(40))' is wider than its row")
                XCTAssertGreaterThanOrEqual(e.frame.height, high + (card ? 78 : 0), "'\(e.label.prefix(40))' has no room for all its lines")
            }
            drag(-0.6 * list.height, in: list)
        }
        say("\(seen.count) rows looked at")
        XCTAssertGreaterThan(seen.count, 6, "enough rows")
    }

    private static func large(_ size: CGFloat, _ style: UIFont.TextStyle) -> UIFont {
        UIFontMetrics(forTextStyle: style).scaledFont(for: UIFont(name: "Iowan Old Style", size: size) ?? .systemFont(ofSize: size),
                                                      compatibleWith: UITraitCollection(preferredContentSizeCategory: .accessibilityExtraExtraExtraLarge))
    }

    /// The share of the strip along a row's top that has the hair line's grey.
    private func hairLine(over row: XCUIElement) -> Double {
        let strip = atRest(row).insetBy(dx: 0, dy: -1).divided(atDistance: 3, from: .minYEdge).slice
        return share(of: strip) { r, g, b in abs(r - 217) < 10 && abs(g - 217) < 10 && abs(b - 217) < 10 }
    }

    /// The list's part of the screen, over the keyboard when one is up. The keyboard's ground begins some 20 points over the
    /// frame of its keys, and a finger that lands there scrolls nothing.
    private func listInSight() -> CGRect {
        var list = app.scrollViews.containing(.button, identifier: "search-group").firstMatch.frame.intersection(window)
        let keys = app.keyboards.firstMatch
        if keys.exists { list.size.height = min(list.maxY, keys.frame.minY - 24) - list.minY }
        return list
    }

    /// The field stands in a box with the cards' light border.
    private func standsInItsBox(_ field: XCUIElement) {
        for (edge, side) in [(CGRectEdge.minYEdge, "over"), (.maxYEdge, "under")] {
            until("a hair line \(side) the search field", within: 3) {
                share(of: atRest(field).insetBy(dx: 0, dy: -2).divided(atDistance: 4, from: edge).slice) { r, g, b in abs(r - 217) < 8 && abs(g - 208) < 8 && abs(b - 204) < 8 } > 0.12
            }
        }
    }

    /// From the top down: how many results there are, the article's card with its picture, and its number, a chapter
    /// with its number, and the sentence in grey with the typed word in ink.
    private func standsUnderItsArticle(_ row: XCUIElement, _ word: String) {
        let field = app.textFields["search-field"].firstMatch
        let total = app.staticTexts.matching(NSPredicate(format: "label MATCHES %@", "^[0-9,]+ results?$")).firstMatch
        let card = app.buttons.matching(identifier: "search-group").firstMatch, chapter = app.buttons.matching(identifier: "search-section").firstMatch
        appears(total, "the count of all results")
        let c = atRest(card)
        XCTAssertGreaterThanOrEqual(total.frame.minY, field.frame.maxY, "the count stands under the field")
        XCTAssertGreaterThan(c.minY, total.frame.maxY - 1, "the first article stands under the count")
        let says = card.value as? String ?? ""
        XCTAssertNotNil(Int(says), "the card has the article's number and nothing else: '\(says)'")
        let pink = share(of: c.insetBy(dx: 9, dy: 9).divided(atDistance: 70, from: .minXEdge).slice) { r, g, b in r > 249 && (241...249).contains(g) && (239...247).contains(b) }
        XCTAssertGreaterThan(pink, 0.2, "the card has its picture on the pale pink ground")
        XCTAssertNotEqual(chapter.value as? String ?? "", "", "the chapter '\(chapter.label)' has its number")
        XCTAssertGreaterThan(chapter.frame.midY, c.maxY, "and stands under the card")
        // Grey letters are 102 at their darkest.
        bring(row, "the first sentence")
        let ink = share(of: row.frame) { r, _, _ in r < 80 }, all = share(of: row.frame) { r, _, _ in r < 170 }
        say("the count '\(total.label)', the card '\(says)' at \(c), the chapter '\(chapter.value as? String ?? "")', ink \(ink) of \(all)")
        XCTAssertTrue(row.label.localizedCaseInsensitiveContains(word))
        XCTAssertGreaterThan(ink, 0.002, "the typed word stands in ink")
        XCTAssertLessThan(ink, all * 0.6, "and the rest of the sentence in grey")
    }

    /// The list begins as the site map does, and goes on to the second article's chapters. It stays there: typing and Clear
    /// bring the list to its top.
    private func map(_ when: String) {
        let first = app.buttons.matching(identifier: "search-group").firstMatch
        appears(first, "\(when): the first article")
        XCTAssertEqual(first.label, "Still Point Gallery", when)
        XCTAssertEqual(first.value as? String, "1", "\(when): its number")
        XCTAssertFalse(app.buttons.matching(identifier: "search-row").firstMatch.exists, "\(when): no sentence")
        let pages = app.staticTexts["Pages"].firstMatch, story = app.buttons.matching(identifier: "search-section").firstMatch
        XCTAssertTrue(pages.exists, "\(when): the name of the first group")
        XCTAssertGreaterThan(pages.frame.minY, first.frame.maxY - 1, when)
        XCTAssertGreaterThan(story.frame.midY, pages.frame.maxY, when)
        let list = listInSight()
        let chapter = app.buttons.matching(NSPredicate(format: "identifier == 'search-section' AND label == 'Is there anyone in there to feel? Now, humans'")).firstMatch
        bring(chapter, "\(when): the second chapter of the second article", in: list)
        XCTAssertEqual(chapter.value as? String, "II", when)
    }

    /// The longest run of words that two texts share.
    static func wordsInCommon(_ a: String, _ b: String) -> Int {
        func split(_ s: String) -> [String] { s.lowercased().components(separatedBy: CharacterSet.alphanumerics.inverted).filter { !$0.isEmpty } }
        let x = split(a), y = split(b)
        var best = 0, row = [Int](repeating: 0, count: y.count + 1)
        for word in x {
            var next = [Int](repeating: 0, count: y.count + 1)
            for (j, other) in y.enumerated() where other == word { next[j + 1] = row[j] + 1; best = max(best, row[j] + 1) }
            row = next
        }
        return best
    }
}
