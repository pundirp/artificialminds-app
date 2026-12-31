import UIKit
import XCTest

final class LargestTextTests: FingerCase {
    /// At the largest text size of the system, no word and no button of the app's own screens is wider than the screen or
    /// lies over another.
    func testNothingIsWiderThanTheScreen() {
        launch(textSize: "AccessibilityXXXL")
        for name in Self.tabs {
            goTo(name)
            settledLook(readable, most: 2)
            check(name)
            for button in ["Menu", "Search", "Share"] { XCTAssertTrue(isInReach(inFront(buttons(button))), "\(name): \(button) in the bar is in reach") }
            drag(-0.7 * readable.height)
            settledLook(readable, most: 2)
            check(name + ", further down")
        }
        goTo("Latest")
        let title = app.staticTexts["The AI-Future Canon"].firstMatch
        bring(title, "a title in Latest")
        XCTAssertGreaterThan(title.frame.height, 45, "the text is at the largest size, else this test proves nothing")
        let list = openSettings()
        check("Settings")
        drag(-0.7 * list.height, in: list)
        settledLook(list, most: 2)
        check("Settings, further down")
    }

    private func check(_ screen: String) {
        let (looked, faults) = layoutFaults()
        say("\(screen): \(looked) things looked at, \(faults.count) faults")
        XCTAssertGreaterThan(looked, 4, "\(screen): something is on the screen")
        XCTAssertEqual(faults, [], screen)
    }

    /// The same for what opens over a tab: an open card, the Gallery's heading, Search with the keyboard up, where the field stops growing and
    /// the first result stands over the keys, its results, whose words are whole, Contents, and the share panel, whose last row is reached.
    /// "Link copied" there has room of its own.
    func testWhatOpensOverATabFitsAtTheLargestText() {
        launch(textSize: "AccessibilityXXXL")
        let read = openCard(.searchMe), date = any("open-card-date")
        bring(read, "the open card's Read")
        XCTAssertFalse(read.frame.intersects(date.frame), "Read goes under the date")
        check("an open card")

        goTo("Gallery")
        let heading = app.staticTexts["The Collection"].firstMatch, all = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH[c] 'All 99'")).firstMatch
        bring(heading, "the Gallery's heading")
        XCTAssertFalse(heading.frame.intersects(all.frame.insetBy(dx: 1, dy: 1)), "the heading and its count are clear of each other")
        check("the Gallery's heading")

        let field = search(for: "watermark"), group = found("search-group"), keys = app.keyboards.firstMatch
        appears(group, "the result")
        let f = atRest(group)
        XCTAssertLessThan(f.minY, keys.frame.minY, "the first result begins over the keyboard")
        XCTAssertLessThanOrEqual(field.frame.height, 80, "the field stops growing")
        if window.height <= 700 { XCTAssertGreaterThanOrEqual(keys.frame.minY - f.minY, 0.4 * (keys.frame.minY - window.minY), "the results keep two fifths of the room over the keys") }
        pressSearchKey()
        goes(keys, "the keyboard")
        check("Search")
        searchAgain(for: "memory")
        pressSearchKey()
        goes(keys, "the keyboard")
        resultsAreWhole()
        closeSearch()

        openEssay(.likelyStory)
        let list = openContents()
        check("Contents")
        tap(inFront(buttons("Close")), "Close in Contents")
        goes(list, "Contents")
        tap(inFront(buttons("Share")), "Share in the bar")
        let last = any("share-more"), panel = any("share-panel")
        appears(any("share-heading"), "the share panel")
        XCTAssertTrue(isInReach(any("share-close")), "Close in the share panel is in reach")
        bring(last, "the panel's last row", in: panel.frame.intersection(window))
        check("the share panel")

        let copy = app.buttons["Copy link"].firstMatch
        let row = bring(copy, "Copy link", in: panel.frame.intersection(window))     // after the tap the button's frame takes in the words beside it
        tap(copy, "Copy link")
        // Both places from one look at the screen: the words go after four seconds.
        var now: [Seen] = []
        func place(_ label: String, _ type: XCUIElement.ElementType) -> CGRect? { now.first { $0.type == type && $0.label == label }?.frame }
        until("the row says 'Link copied' after a tap", within: 3) { now = everything(); return place("Link copied", .staticText) != nil }
        guard let words = place("Link copied", .staticText), let next = place("Email", .button) else { return XCTFail("Link copied and the row under it are not both on the screen") }
        say("Link copied \(words), Copy link \(row), the next row \(next)")
        XCTAssertLessThan(words.intersection(row).height, 1, "Link copied lies over Copy link")
        XCTAssertLessThan(words.intersection(next).height, 1, "Link copied lies over the row under it")
        XCTAssertTrue(window.insetBy(dx: 15, dy: 0).contains(words), "Link copied is whole on the screen")
    }

    /// Every word of the first results is as wide as its row at most, and each row is as high as all its lines.
    private func resultsAreWhole() {
        func large(_ size: CGFloat, _ style: UIFont.TextStyle) -> UIFont {
            UIFontMetrics(forTextStyle: style).scaledFont(for: UIFont(name: "Iowan Old Style", size: size) ?? .systemFont(ofSize: size),
                                                          compatibleWith: UITraitCollection(preferredContentSizeCategory: .accessibilityExtraExtraExtraLarge))
        }
        var seen = Set<String>()
        let end = Date().addingTimeInterval(40)
        while Date() < end, seen.count < 7 {
            settledLook(window, most: 2)
            for e in everything() where ["search-group", "search-section", "search-row"].contains(e.id) && seen.insert(e.id + e.label).inserted {
                let card = e.id == "search-group", font = card || e.id == "search-row" ? large(15, .subheadline) : large(17, .body), room = e.frame.width - (card ? 16 : 0)
                let widest = e.label.split(separator: " ").map { ($0 as NSString).size(withAttributes: [.font: font]).width }.max() ?? 0
                let high = (e.label as NSString).boundingRect(with: CGSize(width: room, height: 9_000), options: .usesLineFragmentOrigin, attributes: [.font: font], context: nil).height
                XCTAssertLessThanOrEqual(widest, room, "a word of '\(e.label.prefix(40))' is wider than its row")
                // A card has its drawing over the words: 54 points, 8 under it and 8 at the edges.
                XCTAssertGreaterThanOrEqual(e.frame.height, high + (card ? 78 : 0), "'\(e.label.prefix(40))' has no room for all its lines")
            }
            drag(-0.6 * searchList.height, in: searchList)
        }
        XCTAssertGreaterThanOrEqual(seen.count, 7, "enough results")
    }

    /// At no text size is a title on Home broken inside a word: the app says what the longest word of each needs and what it has. Nor is the longest one
    /// in the Menu, and the names of the experiments are whole there, in their cards, and at an accessibility size in plain rows. A title of one line stands level with its picture.
    func testNoTitleIsBrokenInsideAWord() {
        for size in ["L", "XXXL", "AccessibilityXL"] {
            launch(textSize: size)
            func fits(_ how: String) {
                let said = any("app-trace").label.components(separatedBy: "\n").filter { $0.contains("words need") }
                if !isPad { XCTAssertGreaterThan(said.count, 5, "\(size), \(how): the app measured its titles") }
                for line in said {
                    let n = line.components(separatedBy: CharacterSet.decimalDigits.inverted).compactMap { Int($0) }
                    if n.count > 1 { XCTAssertGreaterThanOrEqual(n[n.count - 1] + 1, n[n.count - 2], "\(size), \(how): a word is broken: \(line)") }
                }
            }
            fits("upright")
            if size == "L" {
                let card = card(.likelyStory)
                bring(card, "a card with a title of one line")
                let f = atRest(card), left = f.divided(atDistance: f.width * 0.4, from: .minXEdge).slice, rows = points(left.insetBy(dx: f.width / 50, dy: 1).integral, in: XCUIScreen.main.screenshot().image)
                let inked = rows.indices.filter { y in rows[y].contains { $0 < 110 } }
                let middle = Double((inked.first ?? 0) + (inked.last ?? 0)) / 2 / Double(max(1, rows.count))
                XCTAssertEqual(middle, 0.5, accuracy: 0.08, "a title of one line stands in the middle of its card")
            }
            turn(.landscapeLeft)
            fits("on its side")
            turn(.portrait)
        }
        launch(textSize: "XXXL")
        let list = openMenu()
        // The room for the words is the card's width less its margins and the number.
        let size = UIFontMetrics(forTextStyle: .subheadline).scaledValue(for: 15, compatibleWith: UITraitCollection(preferredContentSizeCategory: .extraExtraExtraLarge))
        let font = UIFont(name: "Iowan Old Style", size: size) ?? .systemFont(ofSize: size)
        func wide(_ s: String) -> CGFloat { (s as NSString).size(withAttributes: [.font: font]).width }
        XCTAssertGreaterThan(app.buttons["tile-1"].firstMatch.frame.width - 16 - wide("12") - 7, wide("Transformer"), "the longest word of a title fits in the Menu's card")
        experimentCards("menu-", inARow: 3, in: list, margins: list.minX...list.maxX, letters: font, opens: [2, 3, 4]) { _ = openMenu() }

        launch(textSize: "AccessibilityM")
        let rows = openMenu(), traits = UITraitCollection(preferredContentSizeCategory: .accessibilityMedium)
        let letter = UIFontMetrics(forTextStyle: .body).scaledValue(for: 17, compatibleWith: traits)
        experimentRows("menu-", in: rows, letters: UIFont(name: "Iowan Old Style", size: letter) ?? .systemFont(ofSize: letter)) { _ = openMenu() }
    }

    /// On an iPad the four tabs stay in the bar at every text size, while the screens keep the reader's size.
    func testAnIPadsTabsStayInTheBar() throws {
        try XCTSkipUnless(isPad, "a phone's tab bar holds its four tabs as pictures")
        var heights: [CGFloat] = []
        for size in ["L", "XXXL", "AccessibilityXXXL"] {
            launch(textSize: size)
            for name in Self.tabs { XCTAssertTrue(isInReach(tab(name)), "\(size): \(name) is in the bar") }
            goTo("Experiments")
            goTo("Latest")
            let title = app.staticTexts["The AI-Future Canon"].firstMatch
            heights.append(bring(title, "a title in Latest").height)
        }
        XCTAssertGreaterThan(heights[1], heights[0] * 1.1, "the titles grow with the text: \(heights)")
        XCTAssertGreaterThan(heights[2], heights[0] * 1.8, "and do so at the largest: \(heights)")
    }
}
