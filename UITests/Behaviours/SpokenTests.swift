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
        goTo("Gallery")
        guard let first = bringFirst("gallery-loaded-", "a picture of the collection") else { return }
        settledLook(readable, most: 2)
        tap(app.buttons[first.id].firstMatch, "the picture \(first.label)")
        let title = any("viewer-title")
        appears(title, "the picture's name")
        atRest(any("viewer-close"))
        XCTAssertEqual(spoken.last, "", "nothing is said by itself as a picture opens")
        let n = place()
        XCTAssertGreaterThan(n, 0, "the picture's number shows")
        XCTAssertLessThan(n, 96, "three more pictures follow this one")
        arrows(at: n)
        tap(arrow("Next picture"), "the arrow to the next picture")
        says(title, after: "the arrow to the next picture", number: n + 1)
        arrows(at: n + 1)
        swipe(toNext: true, across: atRest(app.descendants(matching: .any).matching(NSPredicate(format:
            "identifier BEGINSWITH 'viewer-picture-' AND label == %@", name(title))).firstMatch))
        says(title, after: "a swipe", number: n + 2)
        arrows(at: n + 2)
        tap(arrow("Previous picture"), "the arrow to the picture before")
        says(title, after: "the arrow to the picture before", number: n + 1)
        XCTAssertEqual(spoken.count, 3, "three changes, three titles")
    }

    /// Search says how many results it found once the reader has stopped typing, in the words on the screen, and says so too
    /// when it found nothing.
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
        tap(inFront(buttons("Clear")), "Clear")
        typeWords("qzxqzx", into: app.textFields["search-field"].firstMatch, "the search field")
        let none = app.staticTexts["Nothing on Artificial Minds has this word."].firstMatch
        appears(none, "the line that nothing was found")
        until("the line that nothing was found is spoken") { spoken.last == none.label }
        say("spoken: \(spoken)")
    }

    /// An article opened from Search keeps that search under it. The Menu's search over the article says its own count, and
    /// says so when it found nothing.
    func testTheMenusSearchOverAResultSaysItsCount() {
        launch()
        _ = search(for: "watermark")
        pressSearchKey()
        goes(app.keyboards.firstMatch, "the keyboard, after its Search key")
        let row = app.buttons.matching(identifier: "search-row").firstMatch
        bring(row, "the first result")
        tap(row, "the first result")
        articleShown("the article of the result")
        openMenu()
        typeWords("octopus", into: inFront(app.textFields.matching(NSPredicate(format: "identifier != 'search-field'"))), "the Menu's search field")
        let before = spoken.count
        pressSearchKey()
        let counts = app.staticTexts.matching(NSPredicate(format: "label MATCHES %@", "^[0-9,]+ results?$"))
        let field = inFront(app.textFields.matching(identifier: "search-field"))
        until("the Menu's search shows its results") { field.value as? String == "octopus" }
        XCTAssertTrue((inFront(app.buttons.matching(identifier: "search-group")).value as? String ?? "").hasSuffix(" results")
                      || (inFront(app.buttons.matching(identifier: "search-group")).value as? String ?? "").hasSuffix(" result"), "the Menu's search has the same cards, each with its count")
        until("the count of the Menu's search is spoken") { spoken.count > before && spoken.last == inFront(counts).label }
        say("spoken: \(spoken)")
        tap(inFront(buttons("Clear")), "Clear")
        typeWords("qzxqzx", into: inFront(app.textFields.matching(identifier: "search-field")), "the search field")
        until("the Menu's search says that nothing was found") { spoken.last == "Nothing on Artificial Minds has this word." }
        say("spoken: \(spoken)")
    }

    private func arrow(_ way: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", way)).firstMatch
    }

    /// "7" of "7 of 99" under the picture.
    private func place() -> Int {
        let place = app.descendants(matching: .any).matching(NSPredicate(format: "label MATCHES %@", "^[0-9]+,? +of [0-9]+$")).firstMatch
        return place.exists ? Int(place.label.prefix { $0.isNumber }) ?? 0 : 0
    }

    private func name(_ title: XCUIElement) -> String { title.label.trimmingCharacters(in: CharacterSet(charactersIn: "\u{201C}\u{201D}")) }

    private func arrows(at n: Int, file: StaticString = #filePath, line: UInt = #line) {
        let next = arrow("Next picture"), before = arrow("Previous picture")
        XCTAssertEqual(next.exists ? next.label : "", "Next picture, \(n + 1) of 99", "the arrow on at picture \(n)", file: file, line: line)
        XCTAssertEqual(before.exists ? before.label : "", n > 1 ? "Previous picture, \(n - 1) of 99" : "", "the arrow back at picture \(n)", file: file, line: line)
    }

    private func says(_ title: XCUIElement, after what: String, number: Int, file: StaticString = #filePath, line: UInt = #line) {
        until("\(what) leads to picture \(number)", file: file, line: line) { place() == number }
        until("the new title is spoken after \(what)", file: file, line: line) { spoken.last == name(title) }
        say("after \(what), picture \(number), spoken: \(spoken.last)")
    }
}
