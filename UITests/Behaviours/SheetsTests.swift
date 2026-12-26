import XCTest

/// The Menu, Contents, Search, Share and Settings are one family (the owner, 25 December 2026). Tests/sheets/check_sheets.py
/// reads that each is built of the shared parts; these tests measure that they stand alike on the screen.
final class SheetsTests: FingerCase {
    /// One sheet as it stands: the way out, what stands at the header's left, the first thing under the header, a row of one
    /// line and an article's card.
    private struct Sheet {
        var name: String
        var close: CGRect, lead: CGRect, first: CGRect
        var row: CGRect?, card: CGRect?, heading: CGRect?
        /// From the margin to the first letter of the row's words.
        var words: CGFloat?
    }

    private func frame(_ e: XCUIElement, _ what: String, file: StaticString = #filePath, line: UInt = #line) -> CGRect {
        appears(e, what, file: file, line: line)
        return atRest(e)
    }

    /// Where the words of a row begin, from its left edge: the first ink after its mark.
    private func words(of row: CGRect, after: CGFloat) -> CGFloat? {
        let rest = row.divided(atDistance: after, from: .minXEdge).remainder.insetBy(dx: 0, dy: row.height / 5)
        let lines = points(rest, in: XCUIScreen.main.screenshot().image)
        guard let wide = lines.first?.count, let x = (0..<wide).first(where: { x in lines.contains { $0[x] < 150 } }) else { return nil }
        return after + CGFloat(x)
    }

    private func check(_ sheets: [Sheet], file: StaticString = #filePath, line: UInt = #line) {
        for s in sheets {
            say("\(s.name): close \(s.close), lead \(s.lead), first \(s.first), row \(s.row ?? .null), words \(s.words ?? -1), card \(s.card ?? .null), heading \(s.heading ?? .null)")
            let left = s.first.minX, right = s.close.midX + 18        // the circle is 36 points wide, the finger's room 44
            XCTAssertEqual(s.lead.midY, s.close.midY, accuracy: 1, "\(s.name): the header's title or field and its close button stand on one line", file: file, line: line)
            // The words in a field begin where the words of a row do, 40 points in from the margin.
            XCTAssertEqual(s.lead.minX - (s.name == "Menu" || s.name == "Search" ? 40 : 0), left, accuracy: 1, "\(s.name): what stands under the header begins at the margin, as its title or field does", file: file, line: line)
            XCTAssertEqual(s.first.minY - s.close.midY, 34, accuracy: 1, "\(s.name): the first line under the header", file: file, line: line)
            if let row = s.row {
                XCTAssertEqual(row.height, 48, accuracy: 1, "\(s.name): a row of one line", file: file, line: line)
                XCTAssertEqual(row.minX, left, accuracy: 1, "\(s.name): rows begin at the margin", file: file, line: line)
                XCTAssertEqual(row.maxX, right, accuracy: 1, "\(s.name): rows end where the close button does", file: file, line: line)
            }
            if let card = s.card {
                XCTAssertEqual(card.height, 70, accuracy: 1, "\(s.name): the article's card", file: file, line: line)
                XCTAssertEqual(card.minX, left, accuracy: 1, "\(s.name): cards begin at the margin", file: file, line: line)
                XCTAssertEqual(card.maxX, right, accuracy: 1, "\(s.name): cards end where the close button does", file: file, line: line)
            }
            if let heading = s.heading { XCTAssertEqual(heading.minX, left, accuracy: 1, "\(s.name): headings stand at the margin", file: file, line: line) }
        }
    }

    /// The header, the close button, the margins, a row, its words and an article's card stand alike on all five sheets.
    func testTheFiveSheetsShareTheirEdges() {
        launch()
        openEssay(.toddler)
        openMenu()
        let field = app.textFields["menu-field"].firstMatch
        let map = frame(app.buttons["menu-map"].firstMatch, "Full site map"), top = frame(app.buttons["menu-contents"].firstMatch, "Contents in the Menu")
        let menu = Sheet(name: "Menu", close: frame(inFront(buttons("Close")), "Close"), lead: frame(field, "the Menu's field"), first: top, row: map,
                         heading: frame(app.staticTexts["Articles"].firstMatch, "the heading Articles"), words: words(of: map, after: 34))
        tap(app.buttons["menu-settings"].firstMatch, "Settings in the Menu")
        let size = frame(app.buttons["size-100"].firstMatch, "the size Standard"), reading = frame(any("settings-reading"), "the heading Reading")
        let settings = Sheet(name: "Settings", close: frame(inFront(buttons("Close")), "the way out of Settings"), lead: frame(any("settings-title"), "the title Settings"),
                             first: reading, row: size, heading: reading, words: words(of: size, after: 0))
        closeSettings()

        let list = openContents(), card = frame(list.buttons["contents-card"].firstMatch, "the card in Contents")
        let chapter = list.buttons["contents-sources"].firstMatch
        bring(chapter, "Sources, a row of one line", in: list.frame.intersection(window))
        let one = atRest(chapter)
        let contents = Sheet(name: "Contents", close: frame(inFront(app.buttons.matching(NSPredicate(format: "label == 'Close'"))), "Close in Contents"),
                             lead: frame(any("contents-heading"), "the title Contents"), first: card, row: one, card: card,
                             heading: frame(list.staticTexts["Chapters"].firstMatch, "the heading Chapters"), words: words(of: one, after: 34))
        if !isPad { tap(inFront(buttons("Close")), "Close in Contents"); goes(list, "Contents, after Close") }

        showTheBar()
        tap(inFront(buttons("Share")), "Share")
        let copy = frame(app.buttons["Copy link"].firstMatch, "Copy link"), shared = frame(any("share-card"), "the card in Share")
        let share = Sheet(name: "Share", close: frame(any("share-close"), "Close in Share"), lead: frame(any("share-heading"), "Share's title"), first: shared,
                          row: copy, card: shared, words: words(of: copy, after: 34))
        if isPad {
            // On the iPad Share is a white card on a white page: the cards' line goes round it.
            let panel = any("share-panel").frame
            for (edge, side) in [(CGRectEdge.minXEdge, "left"), (.maxXEdge, "right")] {
                let strip = panel.insetBy(dx: -2, dy: 60).divided(atDistance: 4, from: edge).slice
                XCTAssertGreaterThan(hairLine(in: strip), 0.12, "the hair line at the \(side) of Share's card")
            }
        }
        tap(any("share-close"), "Close in Share")
        goes(any("share-close"), "Share, after Close")

        showTheBar()
        tap(app.readerLogo, "the logo")
        goes(app.readerLogo, "the article, after a tap on the logo")
        tap(inFront(buttons("Search")), "the Search button")
        let searchField = frame(app.textFields["search-field"].firstMatch, "the search field")
        appears(app.keyboards.firstMatch, "the keyboard")
        let first = frame(app.buttons.matching(identifier: "search-group").firstMatch, "the first article"), page = frame(app.buttons["The story behind it"].firstMatch, "a page")
        let search = Sheet(name: "Search", close: frame(inFront(buttons("Close")), "the way out of Search"), lead: atRest(app.textFields["search-field"].firstMatch),
                           first: first, row: page, card: first, heading: frame(app.staticTexts["Pages"].firstMatch, "the heading Pages"), words: words(of: page, after: 34))
        let all = [menu, contents, search, share, settings]
        check(all)
        // The words stand 40 points from the margin where rows have marks, and on it in Settings, where none has. A letter has
        // up to 2 points of its own before its ink.
        for s in all {
            let edge: CGFloat = s.name == "Settings" ? 0 : 40
            XCTAssertNotNil(s.words, "\(s.name): the row's words")
            XCTAssertEqual(s.words ?? -1, edge + 1, accuracy: 1.6, "\(s.name): the edge of the words")
        }
        // The two fields are one, in the same place and of the same size.
        XCTAssertEqual(searchField.height, menu.lead.height, accuracy: 0.6, "the two fields are as high")
        // On a phone all sheets but Share are as high, so their headers stand at one height.
        if !isPad { for s in [contents, search, settings] { XCTAssertEqual(s.close.midY, menu.close.midY, accuracy: 1, "\(s.name): its header stands as high as the Menu's") } }
    }

    /// The field has one light border at rest, with the keyboard and with a word in it, in the Menu and in Search. The lens
    /// goes from grey to ink with the keyboard.
    func testTheFieldKeepsItsBorder() {
        launch()
        openMenu()
        looksTheSame(app.textFields["menu-field"].firstMatch, "the Menu's field", word: "law")
        tap(inFront(buttons("Close")), "Close in the Menu")
        goes(app.textFields["menu-field"].firstMatch, "the Menu, after Close")
        tap(inFront(buttons("Search")), "the Search button")
        appears(app.keyboards.firstMatch, "the keyboard")
        pressSearchKey()
        looksTheSame(app.textFields["search-field"].firstMatch, "Search's field", word: "law")
    }

    private func looksTheSame(_ field: XCUIElement, _ what: String, word: String) {
        goes(app.keyboards.firstMatch, "the keyboard")
        border(field, what + " at rest")
        let grey = lens(field)
        tap(field, what)
        appears(app.keyboards.firstMatch, "the keyboard")
        border(field, what + " with the keyboard")
        until("\(what): the lens is in ink with the keyboard, it was \(grey)") { lens(field) > grey + 0.005 }
        XCTAssertLessThan(grey, 0.005, "\(what): the lens is grey at rest")
        typeWords(word, into: field, what)
        border(field, what + " with a word")
        XCTAssertTrue(inFront(buttons("Clear")).exists, "\(what): Clear, once there is a word")
    }

    /// The share of ink in the lens, left of the words. At half its strength ink is 136 at its darkest.
    private func lens(_ field: XCUIElement) -> Double {
        let f = atRest(field)
        return share(of: f.offsetBy(dx: -40, dy: 0).divided(atDistance: 30, from: .minXEdge).slice.insetBy(dx: 3, dy: 6)) { r, _, _ in r < 115 }
    }

    /// The share of the cards' warm hair line, #d9d0cc, in a strip.
    private func hairLine(in strip: CGRect) -> Double {
        share(of: strip) { r, g, b in abs(r - 217) < 8 && abs(g - 208) < 8 && abs(b - 204) < 8 }
    }

    /// The line over the field and the line under it are the cards' warm hair line, and nothing darker is there.
    private func border(_ field: XCUIElement, _ what: String) {
        let f = atRest(field)
        for (edge, side) in [(CGRectEdge.minYEdge, "over"), (.maxYEdge, "under")] {
            let strip = f.insetBy(dx: 0, dy: -2).divided(atDistance: 4, from: edge).slice
            until("\(what): the hair line \(side) it", within: 3) { hairLine(in: strip) > 0.12 }
            XCTAssertLessThan(share(of: strip) { r, _, _ in r < 190 }, 0.01, "\(what): nothing darker \(side) it")
        }
    }

    /// Each of the four text sizes in Settings is a row, and the chosen one alone has the dot at its end.
    func testTheChosenTextSizeHasTheDot() {
        launch()
        let list = openSettings()
        for percent in [135, 100, 120, 110] {
            let chosen = app.buttons["size-\(percent)"].firstMatch
            bring(chosen, "the size \(percent)", in: list)
            tap(chosen, "the size \(percent)")
            until("the size \(percent) is chosen") { chosen.isSelected }
            for other in [100, 110, 120, 135] {
                let row = app.buttons["size-\(other)"].firstMatch
                bring(row, "the size \(other)", in: list)
                let end = atRest(row).divided(atDistance: 18, from: .maxXEdge).slice.insetBy(dx: 2, dy: 12)
                XCTAssertEqual(row.isSelected, other == percent, "\(percent) is chosen, not \(other)")
                XCTAssertEqual(share(of: end) { r, _, _ in r < 60 } > 0.05, other == percent, "\(percent) is chosen: the dot of \(other)")
            }
        }
    }
}
