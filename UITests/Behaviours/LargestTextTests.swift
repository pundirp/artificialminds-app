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
    /// the first result stands over the keys, its results, Contents, and the share panel, whose last row is reached.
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

        let field = search(for: "thermostat"), group = found("search-group"), keys = app.keyboards.firstMatch
        appears(group, "the result")
        let f = atRest(group)
        XCTAssertLessThan(f.minY, keys.frame.minY, "the first result begins over the keyboard")
        XCTAssertLessThanOrEqual(field.frame.height, 80, "the field stops growing")
        if window.height <= 700 { XCTAssertGreaterThanOrEqual(keys.frame.minY - f.minY, 0.4 * (keys.frame.minY - window.minY), "the results keep two fifths of the room over the keys") }
        pressSearchKey()
        goes(keys, "the keyboard")
        check("Search")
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
    }

    /// At no text size is a title on Home broken inside a word: the app says what the longest word of each needs and what it has. Nor is the longest one
    /// in the Menu. A title of one line stands level with its picture.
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
        openMenu()
        // The room for the words is the card's width less its margins and the number.
        let traits = UITraitCollection(preferredContentSizeCategory: .extraExtraExtraLarge), rem: CGFloat = isPad ? 17.5 : 17
        let scale = UIFontMetrics(forTextStyle: .body).scaledValue(for: 100, compatibleWith: traits) / 100, font = UIFont(name: "Iowan Old Style", size: rem * 0.82 * scale) ?? .systemFont(ofSize: rem * scale)
        let word = ("Transformer" as NSString).size(withAttributes: [.font: font]).width, card = app.buttons["tile-1"].firstMatch.frame.width
        XCTAssertGreaterThan(card - (isPad ? 14 : 10) - rem * (isPad ? 1.55 : 1.4) * scale, word, "the longest word of a title fits in the Menu's card")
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
