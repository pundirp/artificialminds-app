import XCTest

/// What VoiceOver is given to say by itself (Duet's fifth walk, part 3). A simulator does not speak, so these tests read the
/// words that the app handed over, and the screen beside them.
final class SpokenTests: FingerCase {
    /// The last words handed over, and how many times something was, from the app's own list: "3 Nearer Now".
    private var spoken: (count: Int, last: String) {
        let trace = any("spoken-trace")
        guard trace.exists, let line = trace.label.split(separator: "\n").last else { return (0, "") }
        let number = line.prefix { $0.isNumber }
        return (Int(number) ?? 0, String(line.dropFirst(number.count + 1)))
    }

    /// The arrows under a picture say which way they go, and a new picture's title is spoken after an arrow and after a swipe.
    func testTheViewerSaysWhereItsArrowsGoAndEachNewTitle() {
        launch(.fresh, [Self.namedPictures])
        guard let _ = openAPicture() else { return }
        XCTAssertEqual(spoken.last, "", "nothing is said by itself as a picture opens")
        let n = placeInCollection()
        XCTAssertGreaterThan(n, 0, "the picture's number shows")
        XCTAssertLessThan(n, 96, "three more pictures follow this one")
        arrows(at: n)
        tap(arrow("Next"), "the arrow to the next picture")
        says(after: "the arrow to the next picture", number: n + 1)
        arrows(at: n + 1)
        swipe(toNext: true, across: atRest(app.descendants(matching: .any).matching(NSPredicate(format:
            "identifier BEGINSWITH 'viewer-picture-' AND label == %@", pictureName)).firstMatch))
        says(after: "a swipe", number: n + 2)
        arrows(at: n + 2)
        tap(arrow("Previous"), "the arrow to the picture before")
        says(after: "the arrow to the picture before", number: n + 1)
        XCTAssertEqual(spoken.count, 3, "three changes, three titles")
    }

    /// Search says how many results it found once the reader has stopped typing, in the words on the screen, and says so too
    /// when it found nothing. So does the Menu's search over an article that was opened from Search.
    func testSearchSaysHowManyResultsItFound() {
        launch()
        _ = search(for: "watermark")
        let count = app.staticTexts.matching(NSPredicate(format: "label MATCHES %@", "^[0-9,]+ results?$")).firstMatch
        appears(count, "the count of the results")
        until("the count on the screen is spoken after the last letter") { spoken.last == count.label }
        say("spoken: \(spoken)")
        sleep(2)                             // the last letters can have the same count, each said by itself
        let before = spoken.count
        pressSearchKey()
        until("the count is spoken again after the Search key") { spoken.count == before + 1 && spoken.last == count.label }
        searchAgain(for: "qzxqzx")
        let none = app.staticTexts[Self.nothingFound].firstMatch
        appears(none, "the line that nothing was found")
        until("the line that nothing was found is spoken") { spoken.last == none.label }

        searchAgain(for: "watermark")
        pressSearchKey()
        let row = found("search-row")
        bring(row, "the first result", in: searchList)
        tap(row, "the first result")
        articleShown("the article of the result")
        openMenu()
        typeWords("octopus", into: inFront(app.textFields.matching(NSPredicate(format: "identifier != 'search-field'"))), "the Menu's search field")
        let earlier = spoken.count, counts = app.staticTexts.matching(NSPredicate(format: "label MATCHES %@", "^[0-9,]+ results?$"))
        pressSearchKey()
        until("the count of the Menu's search is spoken") { spoken.count > earlier && spoken.last == inFront(counts).label }
    }

    /// On every screen each control has a name and a finger's size, and a list is read from its top down.
    func testEveryControlHasItsNameItsSizeAndItsPlace() {
        launch(.fresh, [Self.namedPictures])
        func check(_ screen: String, line: UInt = #line) {
            settledLook(window, most: 2)
            let all = everything().filter { !$0.inPage && $0.frame.width > 1 && $0.frame.height > 1 && window.contains($0.middle) }
            let controls = all.filter { [.button, .link, .switch, .textField, .searchField].contains($0.type) }
            XCTAssertGreaterThan(controls.count, 2, "\(screen): there are controls", line: line)
            // A name that is a picture's file, such as "am-close", is none. The system lays a menu's button in a second one that has its name.
            func named(_ f: CGRect) -> Bool { controls.contains { $0.frame == f && !$0.label.isEmpty } }
            XCTAssertEqual(controls.filter { !named($0.frame) || !$0.label.isEmpty }.filter { ($0.label.isEmpty && $0.type != .textField) || $0.label.hasPrefix("am-") }.map { "\($0.id) at \($0.frame)" }, [], "\(screen): controls with no name", line: line)
            let small = controls.filter { !Self.tabs.contains($0.label) && $0.type != .textField && min($0.frame.width, $0.frame.height) < 43.5 && readable.contains($0.middle) && $0.id != "open-card-read" && $0.id != "open-card-line" && $0.id != "open-card-date" }
            XCTAssertEqual(small.map { "\($0.label.prefix(30)) \(Int($0.frame.width)) by \(Int($0.frame.height))" }, [], "\(screen): controls too small for a finger", line: line)
            let rows = all.filter { $0.type == .button && $0.inList }
            for (a, b) in zip(rows, rows.dropFirst()) where b.frame.maxY < a.frame.minY - 1 && b.frame.minX <= a.frame.minX { XCTFail("\(screen): '\(b.label.prefix(30))' is read after '\(a.label.prefix(30))' and stands over it", line: line) }
            say("\(screen): \(controls.count) controls")
        }
        for name in Self.tabs { goTo(name); check(name) }
        guard let _ = openAPicture() else { return }
        check("a picture")
        closeThePicture()
        openMenu()
        check("the Menu")
        closeMenu()
        openSettings()
        check("Settings")
        closeSettings()
        tap(inFront(buttons("Search")), "the Search button")
        appears(found("search-group"), "the site map in Search")
        check("Search")
        closeSearch()
        openEssay(.law)
        _ = openContents()
        check("Contents over an essay")
    }

    /// The field in the Menu and the one in Search stand in a room 44 points high. A finger near its upper edge reaches them too.
    func testAFieldTakesAFingerOnItsWholeHeight() {
        for name in ["Search", "Menu"] {
            launch()
            tap(inFront(buttons(name)), "the \(name) button")
            let field = app.textFields.firstMatch, keys = app.keyboards.firstMatch
            appears(field, "\(name): its field")
            if keys.exists { continue }          // it opens ready to type
            tapOver(field, up: 18, "\(name): the field, near the upper edge of its room")
            appears(keys, "\(name): the keyboard, after a tap near the field's upper edge", within: 6)
        }
    }

    private func arrows(at n: Int, file: StaticString = #filePath, line: UInt = #line) {
        let next = arrow("Next"), before = arrow("Previous")
        XCTAssertEqual(next.exists ? next.label : "", "Next picture, \(n + 1) of 99", "the arrow on at picture \(n)", file: file, line: line)
        XCTAssertEqual(before.exists ? before.label : "", n > 1 ? "Previous picture, \(n - 1) of 99" : "", "the arrow back at picture \(n)", file: file, line: line)
    }

    private func says(after what: String, number: Int, file: StaticString = #filePath, line: UInt = #line) {
        until("\(what) leads to picture \(number)", file: file, line: line) { placeInCollection() == number }
        until("the new title is spoken after \(what)", file: file, line: line) { spoken.last == pictureName }
        say("after \(what), picture \(number), spoken: \(spoken.last)")
    }
}
