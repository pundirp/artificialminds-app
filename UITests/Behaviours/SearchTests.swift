import XCTest

final class SearchTests: FingerCase {
    /// A word is typed, a result opens the article with the result's own line on the screen, and a swipe back returns to
    /// the same results.
    func testAResultOpensAtItsLineAndComesBackToTheResults() {
        launch()
        let field = searchInFull(for: "watermark"), row = found("search-row"), rows = app.buttons.matching(identifier: "search-row")
        appears(row, "a result for 'watermark'")
        let list = searchList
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
    /// up at that line, near its end. A look that short leaves no place: the article opens at its title, and Home's strip offers what
    /// it did before.
    func testALookAtAResultLeavesNoPlaceInTheArticle() {
        launch()
        // An essay counts as read after 20 seconds. Before any was, the strip offers whatever was opened last.
        openEssay(.truck)
        read(for: 24)
        leaveTheReader()
        goTo("Home")
        let strip = app.buttons["continue-reading"].firstMatch
        appears(strip, "the strip on Home")
        let offered = strip.label
        XCTAssertTrue(offered.contains(Essay.truck.title), "the strip offers the essay just read: \(offered)")
        searchInFull(for: "shirt")
        let row = found("search-row", "one transformer predicts how a protein")
        bring(row, "the result near the end of \(Essay.attention.title)")
        tap(row, "that result")
        articleShown("the article of the result")
        sleep(2)
        goBack()
        goes(app.readerLogo, "the article, after a swipe back")
        closeSearch()
        goTo("Home")
        appears(strip, "the strip on Home, after the look")
        XCTAssertEqual(strip.label, offered, "a look at another essay does not take the strip")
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

    // MARK: What the rows open

    /// Back in Search from what a row opened: a swipe, or Close over a picture.
    private func backToTheResults(_ row: XCUIElement, _ what: String, line: UInt = #line) {
        if any("viewer-close").exists { closeThePicture() } else { goBack() }
        until("\(what), its row is in reach again after going back", line: line) { isInReach(row) }
    }

    private func follow(_ row: XCUIElement, _ what: String, file: StaticString = #filePath, line: UInt = #line) {
        bring(row, what, in: searchList, file: file, line: line)
        tap(row, what, file: file, line: line)
    }

    /// Each kind of row of the site map in Search opens its own place: an article, a chapter, an experiment and the Gallery's introduction.
    func testEachRowOfTheMapOpensItsPlace() {
        launch()
        tap(inFront(buttons("Search")), "the Search button")
        let essay = found("search-group", Essay.searchMe.title), chapter = found("search-section", "The answer points back at humans"), mirror = found("search-section", "The Mirror Search")
        follow(essay, "an article")
        pageShown(.searchMe)
        backToTheResults(essay, "an article")
        follow(chapter, "a chapter")
        articleShown("the article of the chapter")
        until("the chapter's heading is in sight") { pageWordsInSight().contains { $0.label == "The answer points back at humans" } }
        backToTheResults(chapter, "a chapter")
        follow(mirror, "an experiment")
        appears(app.webViews.buttons["Begin"].firstMatch, "The Mirror Search")
        pageIsUp("The Mirror Search")
        backToTheResults(mirror, "an experiment")
        bring(found("search-group", "Still Point Gallery"), "the Gallery's row", in: searchList)
        let own = found("search-section")    // the first of all sections is the Gallery's own
        tap(own, "the Gallery's introduction")
        goes(app.textFields["search-field"].firstMatch, "Search, after a tap on the Gallery's row")
        appears(app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] 'Ninety-Nine Works'")).firstMatch, "the Gallery's introduction, open")
    }

    /// Each kind of find opens its own place: a figure's caption, tapped with the keyboard up, a picture's caption, a sentence of the
    /// Home page and one of the Gallery's introduction. Back leads to the results, with no keyboard over them.
    func testEachKindOfFindOpensItsPlace() {
        launch()
        let field = search(for: "slow outer loop"), caption = found("search-row", "slow outer loop")
        appears(caption, "the caption of a figure")
        tap(caption, "the caption of a figure, with the keyboard up")
        articleShown("the article of the figure")
        for wait in [1, 6] as [UInt32] {     // the page's pictures come in meanwhile, and must not push it away
            sleep(wait)
            XCTAssertTrue(pageWordsInSight().contains { $0.label.lowercased().contains("slow outer loop") }, "the figure's caption is in sight \(wait) seconds later")
        }
        backToTheResults(caption, "the caption of a figure")
        XCTAssertFalse(app.keyboards.firstMatch.exists, "no keyboard comes back over the results")
        XCTAssertEqual(field.value as? String, "slow outer loop", "the search still holds the words")

        searchAgain(for: "white egret")
        pressSearchKey()
        let egret = found("search-row", "white egret stands")
        follow(egret, "the caption of a picture")
        appears(any("viewer-title"), "the picture of the caption")
        XCTAssertEqual(pictureName, "The Egret, Listening")
        backToTheResults(egret, "the caption of a picture")

        searchAgain(for: "getting wet")
        pressSearchKey()
        let home = app.buttons.matching(NSPredicate(format: "identifier == 'search-group' AND label == 'Artificial Minds'")).firstMatch
        bring(home, "the Home page among the results", in: searchList)
        drag(-0.3 * searchList.height, in: searchList)
        guard let own = everything().filter({ $0.id == "search-row" && $0.frame.minY > home.frame.minY }).min(by: { $0.frame.minY < $1.frame.minY }) else { return XCTFail("no sentence of the Home page") }
        tapWhere(own.frame)
        until("the Home page is open at its sentence") {
            everything().contains { $0.type == .staticText && !$0.inButton && $0.label.lowercased().contains("getting wet") && readable.contains($0.middle) } && !isInReach(field)
        }
        XCTAssertFalse(any("intro-close").exists, "the introduction that was closed stays closed")
        tap(inFront(app.navigationBars["Home"].buttons), "the way back from the Home page")
        until("the results are back") { isInReach(field) }
        XCTAssertEqual(field.value as? String, "getting wet", "with their words")

        searchAgain(for: "zen teachers")
        pressSearchKey()
        follow(found("search-row", "zen teachers"), "a sentence of the Gallery's introduction")
        goes(field, "Search, after a tap on the Gallery's sentence")
        let words = app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] 'zen teachers'")).firstMatch
        until("the sentence is in the upper half of the screen") { isInReach(words) && words.frame.minY < window.midY }
    }

    // MARK: The map and the results

    /// The article that stands first in the list now, wholly in sight.
    private func firstArticle() -> Seen? {
        let part = searchList
        return everything().filter { $0.id == "search-group" && part.contains($0.frame) }.min { $0.frame.minY < $1.frame.minY }
    }

    /// Before a word is typed Search shows the whole site map: every article with its number, each row a finger's size, the numbers and the
    /// titles on one line. A word that nobody wrote shows the map too, and its pieces open. Clear brings it back.
    func testTheWholeSiteMapBeforeTyping() {
        launch()
        tap(inFront(buttons("Search")), "the Search button")
        appears(found("search-group"), "the site map in Search")
        let names = ["Still Point Gallery"] + Essay.all.map(\.title) + ["About Artificial Minds", "Privacy Policy"]
        var seen: [String] = [], starts: [CGFloat] = [], small: [String] = [], sections = 0
        let end = Date().addingTimeInterval(80), last = found("search-group", "Privacy Policy")
        var measured: Set<String> = []
        settledLook(window, most: 3)         // the sheet has come up
        while !seen.contains("Privacy Policy"), Date() < end {
            let part = searchList
            // A row counts when the list has made it. It is measured when it stands whole in sight.
            for r in everything().filter({ ["search-group", "search-section"].contains($0.id) }).sorted(by: { $0.frame.minY < $1.frame.minY }) {
                if r.id == "search-group", !seen.contains(r.label) { seen.append(r.label) }
                guard part.contains(r.frame), measured.insert(r.id + r.label).inserted else { continue }
                if r.frame.height < 43.5 { small.append(r.label) }
                if r.id == "search-section" { sections += 1 }
                if r.id == "search-group", !names.suffix(2).contains(r.label) { starts.append(titleStart(r.frame, numbered: true)) }
            }
            drag(-0.6 * part.height, in: part, speed: 400, hold: 0.5)       // slow, or rows glide past unseen
        }
        appears(last, "the map's last row")
        XCTAssertEqual(seen.count, names.count, "the articles of the map: \(seen)")
        for (a, b) in zip(seen, names) { XCTAssertTrue(a.hasPrefix(b), "'\(a)' stands where '\(b)' belongs") }
        XCTAssertEqual(small, [], "rows too low for a finger")
        XCTAssertGreaterThan(sections, 40, "the articles' parts are on the map")
        XCTAssertLessThan((starts.max() ?? 99) - (starts.min() ?? 0), 3, "the titles start on one line: \(starts)")

        let field = app.textFields["search-field"].firstMatch
        typeWords("zebra", into: field, "the search field")
        appears(app.staticTexts[Self.nothingFound].firstMatch, "the line that nobody wrote this word")
        XCTAssertFalse(found("search-row").exists, "there is no result")
        XCTAssertEqual(firstArticle()?.label, names[0], "the map starts at its top")
        pressSearchKey()
        let law = found("search-group", Essay.law.title)
        follow(law, "an article on the map under no result")
        pageShown(.law)
        backToTheResults(law, "an article on the map under no result")
        XCTAssertEqual(field.value as? String, "zebra", "the search still holds the word")
        tap(inFront(buttons("Clear")), "Clear")
        until("Clear brings the map back at its top") { firstArticle()?.label == names[0] && !app.staticTexts[Self.nothingFound].exists }
        XCTAssertFalse(buttons("Clear").firstMatch.exists, "there is nothing left to clear")
        let list = searchList, network = found("search-section", "Decipher a burnt scroll"), dozen = found("search-section", "The dozen networks")
        let inner = titleStart(bring(network, "one of the twelve networks", in: list), numbered: true)
        let outer = titleStart(bring(dozen, "the chapter of the networks", in: list), numbered: true)
        XCTAssertEqual(inner - outer, 30, accuracy: 3, "the networks stand one step in")
    }

    /// While a word is typed the same rows stay where they were and those without the word go. The word stands on a pale band in each
    /// sentence, and the articles keep their order. Words of the website's own buttons are found nowhere.
    func testTypingShrinksTheSameRows() {
        launch()
        tap(inFront(buttons("Search")), "the Search button")
        let essay = found("search-group", Essay.searchMe.title), field = app.textFields["search-field"].firstMatch
        bring(essay, "article 2 on the map", in: searchList)
        let before = titleStart(atRest(essay), numbered: true)
        typeWords("memory", into: field, "the search field")
        appears(app.staticTexts.matching(NSPredicate(format: "label MATCHES %@", "^[0-9,]+ results$")).firstMatch, "the count of the results")
        XCTAssertEqual(firstArticle()?.label, essay.label, "the list starts at the first article that has the word")
        XCTAssertEqual(titleStart(atRest(essay), numbered: true), before, accuracy: 0.6, "the row stands on the edge it had on the map")
        let line = found("search-row")
        XCTAssertTrue(line.label.lowercased().contains("memory"), "a sentence with the word: \(line.label)")
        let band = share(of: atRest(line)) { r, g, b in r > 235 && (15..<40).contains(r - g) && abs(g - b) < 8 }
        XCTAssertGreaterThan(band * line.frame.width * line.frame.height, 150, "the word stands on a pale band")
        pressSearchKey()
        var seen: [String] = []
        let end = Date().addingTimeInterval(45)
        var ended = false
        while !ended, Date() < end {
            let part = searchList, picture = look(part)
            for r in everything().filter({ $0.id == "search-group" && part.contains($0.middle) }).sorted(by: { $0.frame.minY < $1.frame.minY }) where !seen.contains(r.label) { seen.append(r.label) }
            drag(-0.6 * part.height, in: part)
            ended = settledLook(part, most: 1.5).differs(from: picture) < Self.sameLook
        }
        let places = seen.compactMap { s in Essay.all.firstIndex { s.hasPrefix($0.title) } }
        say("the articles that have the word: \(seen)")
        XCTAssertGreaterThanOrEqual(places.count, 5, "several articles have the word")
        XCTAssertTrue(zip(places, places.dropFirst()).allSatisfy { $0 < $1 }, "they stand in the order of the site")

        searchAgain(for: "free to use under cc by")
        XCTAssertFalse(found("search-row", "free to use under CC BY").exists, "the words of the website's own footer are no result")
    }

    // MARK: From one word to the next

    /// A new word starts at the first article that has it, with its sentences folded, also when the last word's list was left far down and
    /// unfolded. The Search key on the same word leaves the list where it is.
    func testNewQueryStartsAtFirstArticle() {
        launch()
        let field = searchInFull(for: "protein"), more = app.buttons.matching(NSPredicate(format: "label MATCHES 'Show [0-9]+ more'")).firstMatch
        appears(found("search-group"), "the results for protein")
        let first = firstArticle()?.label
        XCTAssertNotNil(first, "an article stands at the top of the results")
        bring(more, "Show more", in: searchList)
        let hidden = Int(more.label.filter(\.isNumber)) ?? 0, name = more.label
        tap(more, name)
        goes(app.buttons[name].firstMatch, "'\(name)', after a tap on it")
        say("\(hidden) more sentences")
        drag(-0.7 * searchList.height, in: searchList)
        let place = settledLook(searchList)
        XCTAssertNotEqual(firstArticle()?.label, first, "the list has gone on from its first article")
        tap(field, "the search field")
        pressSearchKey()
        goes(app.keyboards.firstMatch, "the keyboard, after its Search key")
        XCTAssertLessThan(settledLook(searchList).differs(from: place), 0.02, "the Search key on the same word leaves the list where it is")
        for word in ["folding", "protein"] {
            searchAgain(for: word)
            pressSearchKey()
            goes(app.keyboards.firstMatch, "the keyboard, after its Search key")
            let top = firstArticle()?.label, picture = settledLook(searchList)
            drag(0.3 * searchList.height, in: searchList)
            XCTAssertLessThan(settledLook(searchList).differs(from: picture), 0.02, "the results for \(word) start at their top")
            if word == "protein" {
                XCTAssertEqual(top, first, "the first article for protein, as before")
                bring(more, "Show more, once more", in: searchList)
                XCTAssertEqual(more.label, name, "the article's sentences are folded again")
            }
            drag(-0.7 * searchList.height, in: searchList)
        }
    }

    /// The Search key keeps what typing had found, and a search that is closed and opened again is as it was, submitted or not.
    func testReopeningPreservesSubmittedAndUnsubmittedSearches() {
        launch()
        let field = search(for: "art"), count = app.staticTexts.matching(NSPredicate(format: "label MATCHES %@", "^[0-9,]+ results?$")).firstMatch
        func settled() -> String {
            appears(count, "the count of the results")
            sleep(1)                         // the last letters are still being searched for
            return count.label
        }
        func reopened() -> String {
            closeSearch()
            tap(inFront(buttons("Search")), "the Search button")
            appears(field, "the search field")
            return settled()
        }
        let typed = settled()
        XCTAssertEqual(reopened(), typed, "typed, closed and opened: the same count")
        XCTAssertEqual(field.value as? String, "art")
        tap(field, "the search field")
        pressSearchKey()
        XCTAssertEqual(settled(), typed, "the Search key keeps what typing found")
        XCTAssertEqual(reopened(), typed, "searched for, closed and opened: the same count")
    }

    /// A finger that scrolls the results opens nothing, however long it rested and however fast it goes. Done stays in its place, and a tap
    /// on the field brings the keyboard back at the top of the list and further down.
    func testScrollingTheResultsOpensNothing() {
        launch()
        let field = searchInFull(for: "protein"), done = inFront(buttons("Done")), stood = done.frame
        for (rest, speed) in [(0.1, 400), (0.1, 1600), (0.4, 400), (0.02, 400)] as [(Double, CGFloat)] {
            for _ in ["down", "on"] {
                drag(-0.55 * searchList.height, in: searchList, rest: rest, speed: speed)
                sleep(1)
                XCTAssertFalse(app.readerLogo.exists, "a finger that rested \(rest) seconds and scrolled at \(speed) opened a page")
            }
            XCTAssertEqual(done.frame, stood, "Done stays where it is")
            tap(field, "the search field")
            appears(app.keyboards.firstMatch, "the keyboard, after a tap on the field over a scrolled list")
            pressSearchKey()
            goes(app.keyboards.firstMatch, "the keyboard, after its Search key")
        }
        guard let row = everything().first(where: { $0.id == "search-row" && searchList.contains($0.frame) }) else { return XCTFail("no result in sight") }
        tapWhere(row.frame)
        articleShown("the article of a result, by a tap after all the scrolling")
    }

    /// The Menu's search over an article that was opened from Search shows its own results. Done leaves the article, and one step back the first
    /// search is as it was. From Home the Menu's search does the same.
    func testTheMenusSearchLeavesTheFirstSearchAsItWas() {
        launch()
        let count = app.staticTexts.matching(NSPredicate(format: "label MATCHES %@", "^[0-9,]+ results?$"))
        func fromTheMenu(_ word: String) -> String {
            openMenu()
            typeWords(word, into: inFront(app.textFields.matching(NSPredicate(format: "identifier != 'search-field'"))), "the Menu's search field")
            pressSearchKey()
            let field = inFront(app.textFields.matching(identifier: "search-field"))
            until("the Menu's search holds its own word") { field.value as? String == word }
            appears(inFront(count), "its count")
            return inFront(count).label
        }
        let alone = fromTheMenu("octopus")
        closeSearch()
        let field = searchInFull(for: "protein"), article = found("search-group", Essay.folding.title), before = inFront(count).label
        follow(article, "an article among the results")
        pageShown(.folding)
        XCTAssertEqual(fromTheMenu("octopus"), alone, "the Menu's search finds the same from Home and over an article")
        tap(inFront(buttons("Done")), "Done in the Menu's search")
        until("the article is in front again") { isInReach(app.readerLogo) }
        goBack()
        until("the first search is back") { isInReach(field) }
        XCTAssertEqual(field.value as? String, "protein", "with its word")
        XCTAssertEqual(inFront(count).label, before, "and its results")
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
