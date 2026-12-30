import XCTest

final class SearchTests: FingerCase {
    /// A word is typed and the results stand under their articles, a result opens the article with the result's own line on
    /// the screen, and a swipe back returns to the same results.
    func testAResultOpensAtItsLineAndComesBackToTheResults() {
        launch()
        let field = searchInFull(for: "watermark"), row = found("search-row"), rows = app.buttons.matching(identifier: "search-row")
        appears(row, "a result for 'watermark'")
        standsUnderItsArticle(row, "watermark")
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

    /// From the top down: how many results there are, the article's card with its picture and its number, a chapter with its number, and
    /// the sentence in grey with the typed word in ink.
    private func standsUnderItsArticle(_ row: XCUIElement, _ word: String) {
        let field = app.textFields["search-field"].firstMatch, card = found("search-group"), chapter = found("search-section")
        let total = app.staticTexts.matching(NSPredicate(format: "label MATCHES %@", "^[0-9,]+ results?$")).firstMatch
        appears(total, "the count of all results")
        let c = atRest(card)
        XCTAssertGreaterThanOrEqual(total.frame.minY, field.frame.maxY, "the count stands under the field")
        XCTAssertGreaterThan(c.minY, total.frame.maxY - 1, "the first article stands under the count")
        XCTAssertNotNil(Int(card.value as? String ?? ""), "the card has the article's number and nothing else: '\(card.value ?? "")'")
        let pink = share(of: c.insetBy(dx: 9, dy: 9).divided(atDistance: 70, from: .minXEdge).slice) { r, g, b in r > 249 && (241...249).contains(g) && (239...247).contains(b) }
        XCTAssertGreaterThan(pink, 0.2, "the card has its picture on the pale pink ground")
        XCTAssertNotEqual(chapter.value as? String ?? "", "", "the chapter '\(chapter.label)' has its number")
        XCTAssertGreaterThan(chapter.frame.midY, c.maxY, "and stands under the card")
        // Grey letters are 102 at their darkest.
        let f = bring(row, "the first sentence", in: searchList), ink = share(of: f) { r, _, _ in r < 80 }, all = share(of: f) { r, _, _ in r < 170 }
        say("the count '\(total.label)', the card at \(c), the chapter '\(chapter.value ?? "")', ink \(ink) of \(all)")
        XCTAssertTrue(row.label.localizedCaseInsensitiveContains(word))
        XCTAssertGreaterThan(ink, 0.002, "the typed word stands in ink")
        XCTAssertLessThan(ink, all * 0.6, "and the rest of the sentence in grey")
    }

    /// Duet's third walk, N1: a result was looked at for two seconds, and the same article, opened from the list later, came
    /// up at that line, near its end. A look that short leaves no place: the article opens at its title, and Home's strip offers what
    /// it did before. So it does after a tap on the word "Appendix" in an essay's own list of contents, and after a turn in the middle of
    /// a swipe, far down an essay: neither is its end (Duet's ninth walk).
    func testALookAtAResultLeavesNoPlaceInTheArticle() {
        launch()
        // An essay counts as read after 20 seconds. Before any was, the strip offers whatever was opened last.
        openEssay(.truck)
        read(for: 24)
        let word = app.webViews.links.matching(NSPredicate(format: "label == 'Appendix'")).firstMatch
        bring(word, "the word Appendix in the list of contents")
        tapLink(word, "the word Appendix in the list of contents")
        let first = partRow("Twelve RAG methods")
        until("the list of the appendix is in reach") { isInReach(first) }
        sleep(3)                             // the place is written down every two seconds at most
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
        goToChapter("putting-it-together")
        sleep(18)                            // long enough to count as read
        drag(-0.42 * window.height, speed: 850, hold: 0.05)
        turn(.landscapeLeft)
        leaveTheReader()
        goTo("Home")
        until("Home offers \(Essay.attention.title) after a turn in a swipe, and not '\(strip.label)'") { strip.label.contains(Essay.attention.title) }
    }

    /// Words typed, Search closed, the device turned: Search and the Menu are paper and rows down to their foot.
    func testSearchAndTheMenuFillTheirSheetsAfterTypingAndATurn() {
        launch()
        let field = search(for: "mem")
        let list = app.scrollViews.containing(.button, identifier: "search-group").firstMatch
        for (words, side) in [("", UIDeviceOrientation.landscapeLeft), ("o", .portrait), ("r", .landscapeRight)] {
            if !words.isEmpty { typeWords(words, into: field, "the search field") }
            closeSearch()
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
        appears(app.webViews.staticTexts["The Mirror Search"].firstMatch, "The Mirror Search")
        pageIsUp("The Mirror Search")
        backToTheResults(mirror, "an experiment")
        bring(found("search-group", "Still Point Gallery"), "the Gallery's row", in: searchList)
        let own = found("search-section")    // the first of all sections is the Gallery's own
        tap(own, "the Gallery's introduction")
        goes(app.textFields["search-field"].firstMatch, "Search, after a tap on the Gallery's row")
        appears(app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] 'Ninety-Nine Works'")).firstMatch, "the Gallery's introduction, open")
    }

    /// Two words that stand together in one sentence of an experiment and in no other of the website's index, and that sentence. The index is asked, so that
    /// the website may write its experiments anew.
    private static func wordsOfAnExperiment() throws -> (words: String, sentence: String) {
        let file = try JSONSerialization.jsonObject(with: Data(contentsOf: repository.appendingPathComponent("Starter/search-index.json"))) as? [String: Any]
        let pieces = file?["pieces"] as? [[String: Any]] ?? []
        func lines(_ p: [String: Any]) -> [String] { ["s", "h"].flatMap { p[$0] as? [[Any]] ?? [] }.compactMap { $0.first as? String } + ["t", "b", "l"].compactMap { p[$0] as? String } }
        let all = pieces.flatMap(lines).map { $0.lowercased() }
        for sentence in pieces.filter({ $0["k"] as? String == "experiment" }).flatMap({ ($0["s"] as? [[Any]] ?? []).compactMap { $0.first as? String } }) {
            // As they stand, in small letters: the finger types them so, and the page is asked for the first of them.
            let words = sentence.split(separator: " ").map(String.init).filter { $0.count > 4 && $0.allSatisfy { ("a"..."z").contains($0) } }
            for (i, a) in words.enumerated() {
                for b in words[(i + 1)...] where a != b && all.filter({ $0.contains(a.prefix(5)) && $0.contains(b.prefix(5)) }).count == 1 { return (a + " " + b, sentence) }
            }
        }
        throw XCTSkip("no such words")
    }

    /// Each kind of find opens its own place: a figure's caption, tapped with the keyboard up, a picture's caption, a sentence of an
    /// experiment, one of the Home page and two of the Gallery's introduction. Back leads to the results, with no keyboard over them.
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

        // A sentence in a part of an appendix, which is closed until the result opens it.
        searchAgain(for: "tax on the credulous")
        pressSearchKey()
        let lottery = found("search-row", "credulous")
        follow(lottery, "a sentence of an appendix")
        articleShown("the article of the appendix")
        for wait in [1, 4] as [UInt32] {
            sleep(wait)
            XCTAssertTrue(pageWordsInSight().contains { $0.label.contains("credulous") }, "the sentence is in sight \(wait) seconds later, in its open part")
        }
        backToTheResults(lottery, "a sentence of an appendix")

        searchAgain(for: "white egret")
        pressSearchKey()
        let egret = found("search-row", "white egret stands")
        follow(egret, "the caption of a picture")
        appears(any("viewer-title"), "the picture of the caption")
        XCTAssertEqual(pictureName, "The Egret, Listening")
        backToTheResults(egret, "the caption of a picture")

        guard let (words, sentence) = try? Self.wordsOfAnExperiment() else { return XCTFail("no two words stand in one sentence of an experiment alone") }
        searchAgain(for: words)
        pressSearchKey()
        let kept = found("search-row", sentence)
        follow(kept, "a sentence of an experiment")
        pageIsUp("the experiment of the sentence")
        until("the sentence is in sight") { pageWordsInSight().contains { $0.label.contains(words.components(separatedBy: " ")[0]) } }
        backToTheResults(kept, "a sentence of an experiment")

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

        // The second one is found with the introduction open already, further up.
        for (words, again) in [("zen teachers", true), ("four quartets", false)] {
            if again { searchAgain(for: words) } else { _ = search(for: words) }
            pressSearchKey()
            follow(found("search-row", words), "'\(words)' in the Gallery's introduction")
            goes(field, "Search, after a tap on the Gallery's sentence")
            let line = app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", words)).firstMatch
            until("'\(words)' is in the upper half of the screen") { isInReach(line) && line.frame.minY < window.midY }
        }
    }

    // MARK: The map and the results

    /// The article that stands first in the list now, wholly in sight.
    private func firstArticle() -> Seen? {
        let part = searchList
        return everything().filter { $0.id == "search-group" && part.contains($0.frame) }.min { $0.frame.minY < $1.frame.minY }
    }

    /// Before a word is typed Search shows the whole site map: every article's card with its number, then its groups by name, each row a
    /// finger's size and the titles on one line. A word that nobody wrote shows the map too, and its pieces open. Clear brings it back.
    func testTheWholeSiteMapBeforeTyping() {
        launch()
        tap(inFront(buttons("Search")), "the Search button")
        appears(found("search-group"), "the site map in Search")
        let names = ["Still Point Gallery"] + Essay.all.map(\.title) + ["About Artificial Minds", "Privacy Policy"]
        var seen: [String] = [], starts: [[CGFloat]] = [[], []], small: [String] = [], sections = 0
        let end = Date().addingTimeInterval(80), last = found("search-group", "Privacy Policy")
        var measured: Set<String> = []
        settledLook(window, most: 3)         // the sheet has come up
        let gallery = found("search-group"), group = app.staticTexts["Pages"].firstMatch
        XCTAssertEqual(gallery.value as? String, "1", "the first article's number")
        XCTAssertTrue(group.exists && group.frame.minY >= gallery.frame.maxY && group.frame.maxY <= found("search-section").frame.midY, "the first group's name stands between the card and its rows")
        XCTAssertFalse(found("search-row").exists, "there is no sentence")
        while !seen.contains("Privacy Policy"), Date() < end {
            let part = searchList
            // A row counts when the list has made it. It is measured when it stands whole in sight.
            for r in everything().filter({ ["search-group", "search-section"].contains($0.id) }).sorted(by: { $0.frame.minY < $1.frame.minY }) {
                if r.id == "search-group", !seen.contains(r.label) { seen.append(r.label) }
                guard part.contains(r.frame), measured.insert(r.id + r.label).inserted else { continue }
                if r.frame.height < 43.5 { small.append(r.label) }
                if r.id == "search-section" { sections += 1 }
                // A title stands close after its number, so those of 1 to 9 share a line, and those of 10 to 12 another.
                if r.id == "search-group", let n = names.firstIndex(where: { r.label.hasPrefix($0) }), n < 12 { starts[n < 9 ? 0 : 1].append(titleStart(r.frame, numbered: true, card: true)) }
            }
            drag(-0.6 * part.height, in: part, speed: 400, hold: 0.5)       // slow, or rows glide past unseen
        }
        appears(last, "the map's last row")
        XCTAssertEqual(seen.count, names.count, "the articles of the map: \(seen)")
        for (a, b) in zip(seen, names) { XCTAssertTrue(a.hasPrefix(b), "'\(a)' stands where '\(b)' belongs") }
        XCTAssertEqual(small, [], "rows too low for a finger")
        XCTAssertGreaterThan(sections, 40, "the articles' parts are on the map")
        for some in starts { XCTAssertLessThan((some.max() ?? 99) - (some.min() ?? 0), 3, "the titles start on one line: \(starts)") }

        let field = app.textFields["search-field"].firstMatch
        typeWords("zebra", into: field, "the search field")
        let none = app.staticTexts[Self.nothingFound].firstMatch
        appears(none, "the line that nobody wrote this word")
        XCTAssertGreaterThan(none.frame.minY, field.frame.maxY, "it stands under the field")
        XCTAssertGreaterThan(share(of: none.frame) { r, _, _ in r < 80 }, 0.01, "it stands in ink")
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
        func ruled(_ f: CGRect) -> Double { hairLine(in: f.insetBy(dx: 0, dy: -1).divided(atDistance: 3, from: .minYEdge).slice, warm: false) }
        // The networks belong to the chapter over them, so no line cuts them off from it.
        let outer = bring(dozen, "the chapter of the networks", in: list), start = titleStart(outer, numbered: true)
        XCTAssertGreaterThan(ruled(outer), 0.2, "a hair line stands over the chapter of the networks")
        let inner = bring(network, "one of the twelve networks", in: list)
        XCTAssertEqual(network.value as? String, "7", "the network's number")
        XCTAssertLessThan(ruled(inner), 0.02, "none stands over a network")
        XCTAssertEqual(titleStart(inner, numbered: true), start, accuracy: 3, "the words of all rows start on one line")
    }

    /// While a word is typed the same rows stay where they were and those without the word go. The articles keep their order. Words of the website's own buttons are found nowhere.
    func testTypingShrinksTheSameRows() {
        launch()
        tap(inFront(buttons("Search")), "the Search button")
        let essay = found("search-group", Essay.searchMe.title), field = app.textFields["search-field"].firstMatch
        bring(essay, "article 2 on the map", in: searchList)
        let before = titleStart(atRest(essay), numbered: true, card: true)
        typeWords("memory", into: field, "the search field")
        appears(app.staticTexts.matching(NSPredicate(format: "label MATCHES %@", "^[0-9,]+ results$")).firstMatch, "the count of the results")
        XCTAssertEqual(firstArticle()?.label, essay.label, "the list starts at the first article that has the word")
        XCTAssertEqual(titleStart(atRest(essay), numbered: true, card: true), before, accuracy: 0.6, "the row stands on the edge it had on the map")
        let line = found("search-row")
        XCTAssertTrue(line.label.lowercased().contains("memory"), "a sentence with the word: \(line.label)")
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
        appears(app.staticTexts["Nothing has all these words. These results have the most of them."].firstMatch, "the line that no page has all the words")
        XCTAssertFalse(found("search-row", "free to use under CC BY").exists, "the words of the website's own footer are no result")
        searchAgain(for: "curator")
        appears(found("search-row", "human curation"), "a sentence with a word near to it")
        XCTAssertFalse(found("search-row", "curator").exists, "the names over the Gallery's introduction are no result")
        searchAgain(for: "very convincing dead end")
        goes(found("search-row", "human curation"), "the results of the last word")
        XCTAssertFalse(found("search-row", "convincing dead end").exists, "the website's error page is no result")
    }

    // MARK: From one word to the next

    /// Show more brings an article's other sentences. A new word starts at the first article that has it, with its sentences folded, also when
    /// the last word's list was left far down and unfolded. The Search key on the same word leaves the list where it is.
    func testNewQueryStartsAtFirstArticle() {
        launch()
        let field = searchInFull(for: "protein"), more = app.buttons.matching(NSPredicate(format: "label MATCHES 'Show [0-9]+ more'")).firstMatch
        appears(found("search-group"), "the results for protein")
        let first = firstArticle()?.label
        XCTAssertNotNil(first, "an article stands at the top of the results")
        let stood = bring(more, "Show more", in: searchList)
        let hidden = Int(more.label.filter(\.isNumber)) ?? 0, name = more.label
        tap(more, name)
        goes(app.buttons[name].firstMatch, "'\(name)', after a tap on it")
        say("\(hidden) more sentences")
        until("a sentence stands where '\(name)' stood") { everything().contains { $0.id == "search-row" && $0.frame.intersects(stood) } }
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
        searchAgain(for: "art")
        pressSearchKey()
        XCTAssertEqual(settled(), typed, "typed and searched for at once: the same count")
    }

    /// With the keyboard up the list scrolls until its last result stands over the keys, also a list that would fit on a screen without them.
    /// A finger that scrolls the results opens nothing, however long it rested and however fast it goes. Close stays in its place, and a tap
    /// on the field brings the keyboard back at the top of the list and further down.
    func testScrollingTheResultsOpensNothing() {
        launch()
        let field = search(for: isPad ? "signals" : "lobster")
        appears(found("search-row"), "results")
        sleep(1)                             // the fuller search, once typing has stopped
        var last = ""
        let end = Date().addingTimeInterval(60)
        while Date() < end, let low = everything().filter({ ["search-row", "search-section", "search-more"].contains($0.id) }).max(by: { $0.frame.minY < $1.frame.minY }), low.label != last {
            last = low.label
            bring(app.buttons.matching(NSPredicate(format: "identifier == %@ AND label == %@", low.id, low.label)).firstMatch, "the lowest result, over the keyboard", in: searchList)
        }
        XCTAssertNotEqual(last, "", "there was a last result")
        XCTAssertTrue(app.keyboards.firstMatch.exists, "the keyboard is still up")

        searchAgain(for: "protein")
        pressSearchKey()
        goes(app.keyboards.firstMatch, "the keyboard, after its Search key")
        let done = inFront(buttons("Close")), stood = done.frame
        for (rest, speed) in [(0.1, 400), (0.1, 1600), (0.4, 400), (0.02, 400)] as [(Double, CGFloat)] {
            for _ in ["down", "on"] {
                drag(-0.55 * searchList.height, in: searchList, rest: rest, speed: speed)
                sleep(1)
                XCTAssertFalse(app.readerLogo.exists, "a finger that rested \(rest) seconds and scrolled at \(speed) opened a page")
            }
            XCTAssertEqual(done.frame, stood, "Close stays where it is")
            tap(field, "the search field")
            appears(app.keyboards.firstMatch, "the keyboard, after a tap on the field over a scrolled list")
            pressSearchKey()
            goes(app.keyboards.firstMatch, "the keyboard, after its Search key")
        }
        guard let row = everything().first(where: { $0.id == "search-row" && searchList.contains($0.frame) }) else { return XCTFail("no result in sight") }
        tapWhere(row.frame)
        articleShown("the article of a result, by a tap after all the scrolling")
    }

    /// The Menu's search over an article that was opened from Search shows its own results. Close leaves the article, and one step back the first
    /// search is as it was. From Home the Menu's search does the same, and Back from a result of it returns to its results.
    func testTheMenusSearchLeavesTheFirstSearchAsItWas() {
        launch()
        func fromTheMenu(_ word: String) -> String {
            openMenu()
            let field = app.textFields["menu-field"].firstMatch
            typeWords(word, into: field, "the Menu's search field")
            pressSearchKey()
            until("the Menu's search holds its own word") { field.value as? String == word }
            until("its count") { resultCount.exists }
            return resultCount.label
        }
        let alone = fromTheMenu("octopus"), hit = found("search-row")
        follow(hit, "the first result of the Menu's search")
        pageIsUp("the page of the result")
        backToTheResults(hit, "the first result of the Menu's search")
        XCTAssertEqual(resultCount.label, alone, "the results of the Menu's search are there again")
        XCTAssertEqual(fieldInFront.value as? String, "octopus", "with their word")
        // A result far down the list: Back leads to that row.
        closeSearch()
        _ = fromTheMenu("protein")
        settledLook(searchList)
        func inSight() -> [(label: String, frame: CGRect)] {
            everything().filter { $0.id == "search-row" && searchList.contains($0.frame) }.map { ($0.label, $0.frame) }
        }
        let atTheTop = inSight().map(\.label)
        for _ in 0..<3 { drag(-0.6 * searchList.height, in: searchList) }
        settledLook(searchList)
        guard let far = inSight().last(where: { !atTheTop.contains($0.label) }) else { return XCTFail("no sentence far down") }
        tapWhere(far.frame)
        pageIsUp("the article of a result far down")
        goBack()
        goes(app.readerLogo, "the article of a result far down, after a step back")
        let same = app.buttons.matching(NSPredicate(format: "identifier == 'search-row' AND label == %@", far.label)).firstMatch
        until("the result far down is in sight again") { isInReach(same) && searchList.contains(same.frame) }
        let now = inSight()
        say("far down: \(atTheTop.count) sentences stood at the top; '\(far.label.prefix(40))' stood at \(far.frame) and stands at \(same.frame) in \(searchList); \(now.filter { atTheTop.contains($0.label) }.count) of the first are in sight now")
        closeSearch()
        let field = searchInFull(for: "protein"), article = found("search-group", Essay.folding.title), before = resultCount.label
        follow(article, "an article among the results")
        pageShown(.folding)
        XCTAssertEqual(fromTheMenu("octopus"), alone, "the Menu's search finds the same from Home and over an article")
        tap(inFront(buttons("Close")), "Close in the Menu's search")
        until("the article is in front again") { isInReach(app.readerLogo) }
        goBack()
        until("the first search is back") { isInReach(field) }
        XCTAssertEqual(field.value as? String, "protein", "with its word")
        XCTAssertEqual(resultCount.label, before, "and its results")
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
