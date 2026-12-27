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

    /// The header, the close button, the margins, a row, its words and an article's card stand alike on all five sheets. Settings alone has
    /// no hair lines: space parts its sections.
    func testTheFiveSheetsShareTheirEdges() {
        launch()
        if isPad { settingsIsWhole("over Home") }
        openEssay(.toddler)
        openMenu()
        let field = app.textFields["menu-field"].firstMatch
        let map = frame(app.buttons["menu-map"].firstMatch, "Full site map"), top = frame(app.buttons["menu-contents"].firstMatch, "Contents in the Menu")
        let menu = Sheet(name: "Menu", close: frame(inFront(buttons("Close")), "Close"), lead: frame(field, "the Menu's field"), first: top, row: map,
                         heading: frame(app.staticTexts["Articles"].firstMatch, "the heading Articles"), words: words(of: map, after: 34))
        tap(app.buttons["menu-settings"].firstMatch, "Settings in the Menu")
        let size = frame(buttons("Privacy policy").firstMatch, "the row Privacy policy"), reading = frame(any("settings-reading"), "the heading Reading")
        let settings = Sheet(name: "Settings", close: frame(inFront(buttons("Close")), "the way out of Settings"), lead: frame(any("settings-title"), "the title Settings"),
                             first: reading, row: size, heading: reading, words: words(of: size, after: 0))
        settingsStandsInSections()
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
        if isPad {
            closeSearch()
            for way in [UIDeviceOrientation.landscapeLeft, .portrait] {
                turn(way)
                settingsIsWhole(way == .portrait ? "upright again" : "on its side")
            }
        }
    }

    /// An iPad has room for all of Settings, so its panel is as tall as what it holds: each time it opens, the last row stands whole
    /// over the space that every sheet has at its foot, and no finger has scrolled.
    private func settingsIsWhole(_ when: String, file: StaticString = #filePath, line: UInt = #line) {
        openSettings(file: file, line: line)
        let last = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Send a message'")).firstMatch
        let list = atRest(app.scrollViews.containing(.any, identifier: "size-slider").firstMatch), row = atRest(last)
        say("Settings \(when): its list \(list), its last row \(row) in \(window.size)")
        XCTAssertTrue(isInReach(last), "\(when): the last row of Settings is in sight as it opens", file: file, line: line)
        // 44, then the app's two lines for the tests, 16 high, and up to 20 where the system keeps room for the home indicator.
        XCTAssertTrue((43...81).contains(list.maxY - row.maxY), "\(when): the space under the last row of Settings is \(list.maxY - row.maxY)", file: file, line: line)
        closeSettings(file: file, line: line)
    }

    /// No hair line stands in Settings. Its three sections are parted by 40 points over a heading after a row,
    /// which brings 12 of its own, and by 56 after the preview box. 8 stand under each heading. In the last
    /// one the row that leaves the app stands under the two that do not.
    private func settingsStandsInSections() {
        let list = settingsList, slider = sizeSlider
        let inside = app.scrollViews.containing(.any, identifier: "size-slider").firstMatch
        noHairLineStands("the top of Settings", in: list, but: slider)
        let second = atRest(inside.staticTexts["On this device"].firstMatch), keep = any("keep-gallery").frame
        say("the preview ends at \(slider.preview.maxY), the second heading \(second), its row \(keep)")
        XCTAssertEqual(second.minY - slider.preview.maxY, 56, accuracy: 1.5, "the space over the second section")
        XCTAssertEqual(keep.minY - second.maxY, 8, accuracy: 1.5, "the space under its heading")
        let last = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Send a message'")).firstMatch
        bring(last, "Send a message, the last row", in: list)
        let third = atRest(inside.staticTexts["Artificial Minds"].firstMatch), about = buttons("About Artificial Minds").firstMatch.frame, over = any("keep-gallery").frame
        say("the switch's row \(over), the third heading \(third), its first row \(about)")
        XCTAssertEqual(third.minY - over.maxY, 40, accuracy: 1.5, "the space over the third section")
        XCTAssertEqual(about.minY - third.maxY, 8, accuracy: 1.5, "the space under its heading")
        // The two rows that open here stand together, and the one that opens in Safari comes after them.
        let privacy = buttons("Privacy policy").firstMatch.frame
        XCTAssertEqual(privacy.minY, about.maxY, accuracy: 1, "Privacy policy follows About Artificial Minds")
        XCTAssertEqual(atRest(last).minY, privacy.maxY, accuracy: 1, "Send a message follows Privacy policy")
        noHairLineStands("the foot of Settings", in: list, but: slider)
    }

    /// A line is a row of the picture that is a light grey over more than half of the sheet's width.
    private func noHairLineStands(_ what: String, in list: CGRect, but control: SizeSlider, file: StaticString = #filePath, line: UInt = #line) {
        settledLook(list, most: 2)
        // Left out are the slider with its own line, and the words of the preview, which fade through every shade.
        let slider = control.element.frame, preview = control.preview
        let part = CGRect(x: slider.minX, y: list.minY.rounded(), width: slider.width.rounded(), height: (list.height - 1).rounded())
        let rows = points(part, in: XCUIScreen.main.screenshot().image)
        XCTAssertGreaterThan(rows.count, 200, "\(what): a picture of it", file: file, line: line)
        let lines = rows.indices.filter { y in
            let there = part.minY + CGFloat(y)
            return !(slider.minY...slider.maxY).contains(there) && !(preview.minY...preview.maxY).contains(there) && rows[y].filter { (195...243).contains($0) }.count * 2 > rows[y].count
        }
        XCTAssertEqual(lines.map { Int(part.minY) + $0 }, [], "\(what): a hair line stands there", file: file, line: line)
    }
}
