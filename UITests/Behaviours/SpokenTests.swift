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
