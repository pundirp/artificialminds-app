import XCTest

final class ExperimentsTests: FingerCase {
    /// The Mirror Search takes a line typed on the keyboard, after a pause to think too. File it stands above the
    /// keyboard, and once pressed the page shows the line, asks its question and goes on after the answer.
    func testTheMirrorSearchTakesATypedLineAndFilesIt() {
        launch()
        openExperiment("mirror-search")
        let page = app.webViews
        XCTAssertTrue(isInReach(page.buttons["Begin"].firstMatch), "Begin can be pressed without a scroll")
        for name in ["Begin", "Skip"] {
            let b = page.buttons[name].firstMatch
            bring(b, "\(name) in The Mirror Search")
            tap(b, "\(name) in The Mirror Search")
            say("\(name) is pressed")          // it once hung for three minutes and left no word of where
        }
        let field = page.textFields.firstMatch, line = "blue sky"
        appears(field, "the field for one line")
        bring(field, "the field for one line")
        typeWords(line, into: field, "the field for one line", pause: 2)
        until("the field holds the typed line '\(line)'", within: 4) { (field.value as? String)?.lowercased() == line }
        say("the line is typed")
        let file = page.buttons["File it"].firstMatch, keys = app.keyboards.firstMatch
        appears(file, "File it")
        let f = atRest(file)
        XCTAssertTrue(keys.exists && f.maxY <= keys.frame.minY + 1 && f.minY >= readable.minY - 1, "File it stands above the keyboard: it is at \(f), the keyboard at \(keys.frame)")
        tap(file, "File it")
        let shown = page.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", line)).firstMatch
        appears(shown, "the filed line on the page", within: 6)
        say("the line is filed")
        appears(page.staticTexts["Did you find the one doing the looking?"].firstMatch, "the page's question")
        for name in ["Yes", "No", "Skip"] { XCTAssertTrue(page.buttons[name].firstMatch.exists, "the answer \(name)") }
        let unsure = page.buttons["I'm not sure"].firstMatch
        bring(unsure, "the answer I'm not sure")
        tap(unsure, "the answer I'm not sure")
        appears(page.staticTexts.matching(NSPredicate(format: "label CONTAINS 'I find only more describing'")).firstMatch, "the next report, after the answer")
        drag(-0.5 * readable.height)
        until("words stand on the screen after a scroll") { !pageWordsInSight().isEmpty }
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

    /// At the largest text, with the device turned while the experiment is open, its card is in sight under the bar after
    /// Close, and also when the reader goes back by way of the essay.
    func testTheRowIsInSightAfterATurn() {
        let id = "where-the-light-begins", row = app.buttons["experiment-" + id].firstMatch
        for way in ["Close", "the essay"] {
            // Upright at each start. Left on its side by the first round, nothing turned in the second, and the list rightly stood where it had
            // been left: with the middle of the card in sight, which is taller than the screen there.
            if way == "the essay" { turn(.portrait) }
            launch(textSize: "AccessibilityXXXL")
            XCTAssertLessThan(window.width, window.height, "the device is upright before the turn")
            openExperiment(id)
            turn(.landscapeRight)
            if way == "Close" { tap(app.buttons["Close"].firstMatch, "Close") } else {
                let link = app.webViews.links.matching(NSPredicate(format: "label CONTAINS[c] 'From the essay'")).firstMatch
                bring(link, "From the essay")
                tap(link, "From the essay")
                pageShown(.searchMe)
                leaveTheReader()
            }
            goes(app.readerLogo, "the experiment, after \(way)")
            appears(row, "the card of the experiment, back by \(way)")
            let room = readable
            until("back by \(way): the card's title is clear of the bar, it stands at \(row.frame)", within: 5) { row.frame.minY >= room.minY - 3 }
            let f = atRest(row)
            say("back by \(way): the card at \(f) in \(room)")
            XCTAssertGreaterThanOrEqual(f.intersection(window).height, min(f.height - 3, window.height * 0.4), "back by \(way): the card is in sight")
        }
    }

    /// An experiment opened from its essay goes back to that essay by Close and by From the essay, and one step back from there is
    /// Home. From the tab, From the essay opens it, and so does the link at an experiment's end.
    func testAnEssayAndItsExperimentLeadToEachOther() {
        launch()
        let from = app.webViews.links.matching(NSPredicate(format: "label CONTAINS[c] 'From the essay'")).firstMatch
        func goToTheEssay() {
            bring(from, "From the essay in the experiment")
            tap(from, "From the essay")
            goes(from, "the experiment, after From the essay")
        }
        openFromItsCard(.searchMe)
        goToChapter("ch4")
        let link = app.webViews.links.matching(NSPredicate(format: "label CONTAINS 'Where the Light Begins'")).firstMatch
        for way in ["Close", "From the essay"] {
            bring(link, "the essay's link to Where the Light Begins")
            tap(link, "the essay's link to Where the Light Begins")
            appears(from, "the experiment over its essay")
            if way == "Close" { tap(inFront(buttons("Close")), "Close") } else { goToTheEssay() }
            goes(from, "the experiment, after \(way)")
            until("the essay's link is in reach after \(way)") { isInReach(link) }
        }
        leaveTheReader()
        XCTAssertTrue(tab("Home").isSelected, "one step back from the essay is Home, with no second copy of it on the way")
        openExperiment("mirror-search")
        goToTheEssay()
        pageShown(.searchMe)
        leaveTheReader()
        openExperiment("grammar-trap")
        let end = app.webViews.links.matching(NSPredicate(format: "label CONTAINS[c] 'back to the essay'")).firstMatch
        // The tool cannot say whether a finger reaches this link, so its place is looked at, and the finger goes there.
        let stop = Date().addingTimeInterval(30)
        while !(end.exists && readable.contains(end.frame)), Date() < stop { drag(-0.5 * readable.height) }
        XCTAssertTrue(end.exists && readable.contains(end.frame), "Back to the essay stands at the experiment's end")
        tapLink(end, "Back to the essay")
        pageShown(.searchMe)
    }

    /// In Where the Light Begins a finger that scrolls over the column answers nothing. One that takes the marker carries it, and a
    /// tap places the line.
    func testAScrollOverTheColumnAnswersNothing() {
        launch()
        openExperiment("where-the-light-begins")
        func words(_ s: String) -> XCUIElement { app.webViews.staticTexts[s].firstMatch }
        let noLine = words("Drag the red line."), noMarker = words("Then drag the marker."), bee = words("Bee")
        bringToTheMiddle(bee, "the column of animals", x: bring(bee, "the column of animals").midX)      // beside the marker, which a finger would carry
        XCTAssertTrue(noLine.exists && noMarker.exists, "nothing is answered yet")
        let part = readable
        // The line's band at the left, the middle, and the marker's band at the right.
        for share in [0.13, 0.5, 0.78] as [CGFloat] {
            for up in [true, false] {
                let row = bee.frame, start = CGPoint(x: part.minX + part.width * share, y: min(max(row.midY + (up ? 40 : -40), part.minY + 60), part.maxY - 60))
                drag(up ? -150 : 150, from: start, speed: 700)
                let went = atRest(bee).midY - row.midY
                XCTAssertGreaterThan(up ? -went : went, 60, "the page follows a finger at \(share) of its width")
                XCTAssertTrue(noLine.exists && noMarker.exists, "a finger that scrolls at \(share) of the width answers nothing")
            }
        }
        let marker = app.webViews.sliders.matching(NSPredicate(format: "label BEGINSWITH 'Marker for artificial minds'")).firstMatch
        let held = bring(marker, "the marker for artificial minds")
        drag(-0.3 * part.height, from: CGPoint(x: held.maxX - 40, y: held.midY), rest: 0.2)
        goes(noMarker, "the words that ask for the marker, once it is carried up")
        XCTAssertTrue(noLine.exists, "the line is not placed with it")
        bring(words("Dog"), "the word Dog")
        tap(words("Dog"), "the word Dog on the column")
        goes(noLine, "the words that ask for the line, after a tap on the column")
    }

    /// The Stitched Movie: a tap beside the change finds nothing, one on the shelf finds it, and the blank goes and comes back.
    func testTheStitchedMovieAnswersATapOnTheChange() {
        launch()
        openExperiment("stitched-movie")
        let page = app.webViews, start = page.buttons["Start the flicker"].firstMatch
        bring(start, "Start the flicker")
        tap(start, "Start the flicker")
        appears(page.buttons["Remove the blank"].firstMatch, "Remove the blank, once it runs")
        let room = page.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'A room at night'")).firstMatch
        bring(room, "the picture of the room")
        let f = atRest(room)
        tapOver(room, up: -0.2 * f.height, left: -0.3 * f.width, "the room, beside the change")
        appears(page.staticTexts["That part stays put. Try another spot."].firstMatch, "the answer to a tap beside the change")
        // The picture is 640 by 409; the shelf that changes is its part from 22 to 250 and from 63 to 152.
        tapOver(room, up: f.height * (0.5 - 107.0 / 409), left: f.width * (0.5 - 136.0 / 640), "the shelf in the room")
        appears(page.staticTexts["Yes, there."].firstMatch, "the answer to a tap on the shelf")
        let back = page.buttons["Put the blank back"].firstMatch
        bring(back, "Put the blank back")
        tap(back, "Put the blank back")
        appears(page.buttons["Remove the blank"].firstMatch, "Remove the blank again")
    }
    func testAgain01() { testTheRowIsInSightAfterATurn() }
    func testAgain02() { testTheRowIsInSightAfterATurn() }
    func testAgain03() { testTheRowIsInSightAfterATurn() }
    func testAgain04() { testTheRowIsInSightAfterATurn() }
    func testAgain05() { testTheRowIsInSightAfterATurn() }
    func testAgain06() { testTheRowIsInSightAfterATurn() }
    func testAgain07() { testTheRowIsInSightAfterATurn() }
    func testAgain08() { testTheRowIsInSightAfterATurn() }
    func testAgain09() { testTheRowIsInSightAfterATurn() }
    func testAgain10() { testTheRowIsInSightAfterATurn() }
}
