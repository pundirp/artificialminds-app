import XCTest

final class ExperimentsTests: FingerCase {
    /// The Mirror Search takes a line typed on the keyboard, after a pause to think too. File it stands above the
    /// keyboard, and once pressed the page shows the line.
    func testTheMirrorSearchTakesATypedLineAndFilesIt() {
        launch()
        openExperiment("mirror-search")
        let page = app.webViews
        for name in ["Begin", "Skip"] {
            let b = page.buttons[name].firstMatch
            bring(b, "\(name) in The Mirror Search")
            tap(b, "\(name) in The Mirror Search")
        }
        let field = page.textFields.firstMatch, line = "blue sky"
        appears(field, "the field for one line")
        bring(field, "the field for one line")
        typeWords(line, into: field, "the field for one line", pause: 2)
        until("the field holds the typed line '\(line)'", within: 4) { (field.value as? String)?.lowercased() == line }
        let file = page.buttons["File it"].firstMatch, keys = app.keyboards.firstMatch
        appears(file, "File it")
        let f = atRest(file)
        XCTAssertTrue(keys.exists && f.maxY <= keys.frame.minY + 1 && f.minY >= readable.minY - 1, "File it stands above the keyboard: it is at \(f), the keyboard at \(keys.frame)")
        tap(file, "File it")
        let shown = page.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", line)).firstMatch
        appears(shown, "the filed line on the page", within: 6)
    }

    /// Close leaves an experiment and returns to its row in the list, where it stood. So does a swipe back.
    func testCloseReturnsToTheSameRow() {
        launch()
        let id = "where-the-light-begins", row = app.buttons["experiment-" + id].firstMatch
        for way in ["Close", "a swipe back"] {
            let stood = openExperiment(id)
            if way == "Close" { tap(app.buttons["Close"].firstMatch, "Close") } else { goBack() }
            goes(app.readerLogo, "the experiment, after \(way)")
            appears(row, "the row of the experiment, after \(way)")
            XCTAssertEqual(atRest(row).minY, stood.minY, accuracy: 2, "the list stands where it was left, after \(way)")
        }
    }
}
