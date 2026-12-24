import XCTest

final class SearchTests: FingerCase {
    /// A word is typed, a result opens the article with the result's own line on the screen, and a swipe back returns to
    /// the same results.
    func testAResultOpensAtItsLineAndComesBackToTheResults() {
        launch()
        let field = search(for: "watermark")
        pressSearchKey()
        goes(app.keyboards.firstMatch, "the keyboard, after its Search key")
        let rows = app.buttons.matching(identifier: "search-row")
        let row = rows.firstMatch
        appears(row, "a result for 'watermark'")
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
        tap(inFront(buttons("Done")), "Done in Search")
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
            tap(inFront(buttons("Done")), "Done in Search")
            goes(field, "Search, after Done")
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

    /// While the keyboard shows, the last result can be scrolled to a place over it.
    func testTheLastResultComesOverTheKeyboard() {
        launch()
        if isPad { turn(.landscapeLeft) }
        _ = search(for: "watermark")
        let keys = app.keyboards.firstMatch, what = "the last result, over the keyboard"
        let list = app.scrollViews.containing(.button, identifier: "search-row").firstMatch
        let last = app.buttons.matching(NSPredicate(format: "identifier == 'search-row' AND label CONTAINS 'is a hidden pattern'")).firstMatch
        appears(last, "the glossary's line, the last result for 'watermark'")
        let stood = bring(last, what, in: list.frame.intersection(window))
        XCTAssertTrue(keys.exists, "the keyboard went away while the list was scrolled")
        XCTAssertLessThanOrEqual(stood.maxY, keys.frame.minY, "\(what): it stands at \(stood), the keyboard at \(keys.frame)")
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
