import XCTest

final class ExperimentsTests: FingerCase {
    func testTheEmptyLineWarningFitsWithBothButtons() {
        launch(environment: ["AM_PROBE": Self.experiment])
        openExperiment("mirror-search")
        answerTheQuestions()
        press(part: "on")
        let keys = app.keyboards.firstMatch
        appears(keys, "the keyboard after the empty answer")
        let note = app.webViews.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Your line is empty")).firstMatch
        appears(note, "the warning about the empty line")
        let said = pageSays()
        let parts = [note, app.webViews.textViews.firstMatch] + ["answer", "on"].map { pressable(said[$0] as? String ?? "?") }
        for part in parts {
            let frame = atRest(part)
            XCTAssertFalse(frame.isEmpty)
            XCTAssertGreaterThanOrEqual(frame.minY, readable.minY)
            XCTAssertLessThanOrEqual(frame.maxY, keys.frame.minY, "the whole control stays above the keyboard")
        }
    }

    /// The Mirror Search takes a line typed on the keyboard, after a pause to think too. The box and both buttons stand above the keyboard, after a turn
    /// there and back too, and once the lower one is pressed the last screen has the line, and beside it the one by an artificial mind.
    func testTheMirrorSearchTakesATypedLineAndFilesIt() {
        launch(environment: ["AM_PROBE": Self.experiment])
        openExperiment("mirror-search")
        answerTheQuestions()
        let page = app.webViews, field = page.textViews.firstMatch, line = "blue sky"
        bring(field, "the box for one line")
        typeWords(line, into: field, "the box for one line", pause: 2)
        until("the box holds the typed line '\(line)'", within: 4) { (field.value as? String)?.lowercased() == line }
        say("the line is typed")
        let keys = app.keyboards.firstMatch, said = pageSays()
        let parts = [(field, "the box")] + ["answer", "on"].map({ (pressable(said[$0] as? String ?? "?"), "the button '\($0)'") })
        func stands(_ f: CGRect) -> Bool { keys.exists && f.maxY <= keys.frame.minY + 1 && f.minY >= readable.minY - 1 }
        for (e, what) in parts {
            let f = atRest(e)
            XCTAssertTrue(stands(f), "\(what) stands above the keyboard: it is at \(f), the keyboard at \(keys.frame)")
        }
        let foot = atRest(pressable(said["on"] as? String ?? "?")).maxY
        let over = window.divided(atDistance: foot, from: .minYEdge).remainder.divided(atDistance: max(4, keys.frame.minY - foot), from: .minYEdge).slice
        XCTAssertLessThan(share(of: over) { abs($0 - 252) < 3 && abs($1 - 238) < 3 && abs($2 - 235) < 3 }, 0.01, "no pink of a pulled page stands over the keyboard")
        // On its side a phone has hardly any room over the keyboard. Back upright all of it is in sight again, with no new letter.
        turn(.landscapeLeft)
        let way = turnAndWatch(.portrait, field, for: 5)     // WebKit moves the page once more when the turn seems over
        until("the box and both buttons stand above the keyboard after a turn there and back", within: 6) { parts.allSatisfy { stands($0.0.frame) } }
        // The box went under the app's bar there, stood for up to half a second and came back.
        XCTAssertGreaterThanOrEqual(way.filter { !$0.isEmpty }.count, 3, "three frames are needed to detect a second resting position")
        XCTAssertTrue(stands(field.frame), "after the turn the field is visible above the keyboard")
        let last = field.frame.minY, looks = way.map(\.minY)
        let elsewhere = looks.indices.dropFirst(2).filter { k in (k - 2...k).allSatisfy { abs(looks[$0] - looks[k]) < 1 } && abs(looks[k] - last) > 2 }
        say("the box in \(looks.count) looks after the turn, at \(Int(last)) in the end: \(looks.map { Int($0) })")
        XCTAssertEqual(elsewhere.map { Int(looks[$0]) }, [], "after the turn the box comes to rest once, at \(Int(last))")
        press(part: "on")
        goes(keys, "the keyboard, on the last screen")
        let pair = pageSays()["pair"] as? [String] ?? []
        XCTAssertTrue(pair.count == 2 && pair[0].lowercased() == line && pair[1].count > 10, "the last screen has the typed line and one by an artificial mind: \(pair)")
        for words in pair { appears(page.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", words)).firstMatch, "'\(words)' on the last screen", within: 6) }
        say("both lines are there")
        drag(-0.5 * readable.height)
        until("words stand on the screen after a scroll") { !pageWordsInSight().isEmpty }
    }

    /// Close leaves an experiment and returns to its row in the list, where it stood. So does a swipe back. The button at an experiment's end opens
    /// the essay at the place of the experiments.
    func testCloseReturnsToTheSameRow() {
        launch(environment: ["AM_PROBE": Self.experiment])
        let id = "where-the-light-begins", row = app.buttons["experiment-" + id].firstMatch
        for way in ["Close", "a swipe back"] {
            let stood = openExperiment(id)
            if way == "Close" { tap(app.buttons["Close"].firstMatch, "Close") } else { goBack() }
            goes(app.readerLogo, "the experiment, after \(way)")
            appears(row, "the row of the experiment, after \(way)")
            XCTAssertEqual(atRest(row).minY, stood.minY, accuracy: 2, "the list stands where it was left, after \(way)")
        }
        openExperiment("grammar-trap")
        for _ in 0..<4 { press(part: "answer") }
        press(part: "on")
        press(part: "essay")
        landedAtTheExperiments("the button at the end of The Grammar Trap")
    }

    /// At the largest text, with the device turned while the experiment is open, its card is in sight under the bar after
    /// Close, and also when the reader goes back by way of the essay. Turned there and back it stands where it stood.
    func testTheRowIsInSightAfterATurn() {
        let id = "stitched-movie", row = app.buttons["experiment-" + id].firstMatch     // its first screen has the way to the essay at every width
        for way in ["Close", "the essay", "Close after a turn there and back"] {
            // Upright at each start. Left on its side by the first round, nothing turned in the second, and the list rightly stood where it had
            // been left: with the middle of the card in sight, which is taller than the screen there.
            if way != "Close" { turn(.portrait) }
            launch(textSize: "AccessibilityXXXL")
            XCTAssertLessThan(window.width, window.height, "the device is upright before the turn")
            let stood = openExperiment(id)
            turn(.landscapeRight)
            if way != "the essay" {
                if way != "Close" { turn(.portrait) }
                tap(app.buttons["Close"].firstMatch, "Close")
            } else {
                let link = app.webViews.links.matching(NSPredicate(format: "label CONTAINS[c] 'From the essay'")).firstMatch
                bring(link, "From the essay")
                tap(link, "From the essay")
                pageShown(.searchMe)
                leaveTheReader()
            }
            goes(app.readerLogo, "the experiment, after \(way)")
            appears(row, "the card of the experiment, back by \(way)")
            if way == "Close after a turn there and back" {
                until("back by \(way): the card stands where it stood, at \(stood.minY) and not \(row.frame.minY)", within: 5) { abs(row.frame.minY - stood.minY) <= 3 }
                continue
            }
            let room = readable
            until("back by \(way): the card's title is clear of the bar, it stands at \(row.frame)", within: 5) { row.frame.minY >= room.minY - 3 }
            let f = atRest(row)
            say("back by \(way): the card at \(f) in \(room)")
            XCTAssertGreaterThanOrEqual(f.intersection(window).height, min(f.height - 3, window.height * 0.4), "back by \(way): the card is in sight")
        }
    }

    /// An experiment opened from its essay goes back to that essay by Close and by the button at its end, and one step back from there is Home.
    /// From the tab, From the essay opens it: at the place of the experiments.
    func testAnEssayAndItsExperimentLeadToEachOther() {
        launch(environment: ["AM_PROBE": Self.experiment])
        openFromItsCard(.searchMe)
        goToChapter("ch4")
        guard let link = lowestLink("Where the Light Begins") else { return XCTFail("the essay has no link to Where the Light Begins") }
        let line = app.webViews.sliders.firstMatch
        for way in ["Close", "the button at its end"] {
            bring(link, "the essay's link to Where the Light Begins")
            tap(link, "the essay's link to Where the Light Begins")
            appears(line, "the experiment over its essay", within: Self.patience)
            if way == "Close" { tap(inFront(buttons("Close")), "Close") } else {
                sleep(1)
                carry("black", to: 4)
                carry("red", to: 6)
                press(part: "on")
                press(part: "essay")
            }
            goes(app.webViews.sliders.firstMatch, "the experiment, after \(way)")
            until("the essay's link is in reach after \(way)") { isInReach(link) }
        }
        leaveTheReader()
        XCTAssertTrue(tab("Home").isSelected, "one step back from the essay is Home, with no second copy of it on the way")
        openExperiment("mirror-search")
        let from = app.webViews.links.matching(NSPredicate(format: "label CONTAINS[c] 'From the essay'")).firstMatch
        bring(from, "From the essay in the experiment")
        tap(from, "From the essay")
        goes(from, "the experiment, after From the essay")
        landedAtTheExperiments("From the essay")
    }

    /// The essay is open where it shows the experiments: the link to the first of them is on the screen, or one screen under it.
    private func landedAtTheExperiments(_ way: String) {
        pageShown(.searchMe)
        let first = lowestLink("The Mirror Search")
        until("\(way) leads to the experiments in the essay, the first of them stands at \(first?.frame ?? .null)") {
            guard let first, first.exists else { return false }
            return (readable.minY...readable.maxY + readable.height).contains(first.frame.minY)
        }
    }

    /// In Where the Light Begins a finger that moves over the list moves no line. One that takes a line's knob carries it, also a finger that
    /// goes off to the right, which is no swipe back, and one that throws the line. Two lines can lie at one place, and each can still be taken.
    func testAScrollOverTheColumnAnswersNothing() {
        launch(environment: ["AM_PROBE": Self.experiment])
        openExperiment("where-the-light-begins")
        let first = lines(), web = first.page, high = first.black.knob.y, low = first.red.knob.y
        XCTAssertTrue(first.black.waits && first.red.waits, "nothing is answered yet")
        for share in [0.3, 0.5, 0.7] as [CGFloat] {
            for up in [true, false] {
                drag(up ? -120 : 120, from: CGPoint(x: web.minX + web.width * share, y: (high + low) / 2 + (up ? 40 : -40)), speed: 700)
                let now = lines()
                XCTAssertTrue(now.black.waits && now.red.waits, "a finger that moves over the list at \(share) of the width answers nothing")
            }
        }
        let start = lines().down
        carry("black", to: 5)
        let after = lines(), black = after.black.knob, up = after.down - start, top = high - (after.down - first.down), foot = low - (after.down - first.down)
        move(from: black, to: CGPoint(x: min(web.maxX - 30, black.x + 220), y: black.y + 6), speed: 900)
        XCTAssertTrue(app.readerLogo.exists && lines().black.at == 5, "a finger that takes the black line to the right does not leave the experiment")
        // Thrown up over the list's head, and let go in the movement.
        let red = lines().red.knob
        move(from: red, to: CGPoint(x: red.x, y: top - 40), speed: 3000, hold: 0)
        let thrown = lines().red
        say("thrown, the red line is at \(thrown.at), its knob at \(thrown.knob)")
        XCTAssertTrue((0...9).contains(thrown.at) && thrown.knob.y >= top - 4 && thrown.knob.y < foot, "a line that is thrown stays on the list")
        carry("red", to: 5)
        let last = lines()
        XCTAssertEqual(last.black.at, 5, "the black line stays")
        XCTAssertEqual(last.down - start, up, accuracy: 1, "the page has moved up once at most, after the first line")
        XCTAssertGreaterThan(abs(last.red.knob.x - last.black.knob.x), 44, "both knobs can be taken")
        press(part: "on", atOnce: true)
        until("the last screen has its answer") { !(pageSays()["heading"] as? String ?? "").isEmpty }
    }

    /// The Stitched Movie from its first screen to its last: a tap beside the change finds nothing, one on it finds it. The picture stops when
    /// the reader leaves the app, waits until it is told to go on, and never turns grey more than twice in a second. The last screen has the score.
    func testTheStitchedMovieAnswersATapOnTheChange() {
        launch(environment: ["AM_PROBE": Self.experiment])
        openExperiment("stitched-movie")
        func says(_ key: String) -> Bool { pageSays()[key] as? Bool ?? false }
        press(part: "start")
        until("the picture blinks", within: 20) { says("blinks") }
        tapInThePage("beside", "the picture, far from the change")
        until("the page answers a tap beside the change", within: 6) { says("missed") }
        XCTAssertFalse(says("found"), "a tap beside the change does not find it")
        leaveAndComeBack()
        until("the picture waits for the reader who left the app", within: 10) { says("paused") && !says("blinks") }
        press(part: "hold")
        until("the picture blinks again", within: 10) { says("blinks") && !says("paused") }
        sleep(2)
        XCTAssertFalse(says("fast"), "two grey moments came within half a second")
        tapInThePage("change", "the thing that comes and goes")
        until("a tap on the change finds it") { says("found") }
        for number in 2...3 {
            press(part: "on", atOnce: true)
            until("picture \(number) blinks", within: 12) { says("blinks") }
            press(part: "show")
        }
        press(part: "on", atOnce: true)
        press(part: "gaps")
        press(part: "on", atOnce: true)
        let score = pageSays()["heading"] as? String ?? ""
        XCTAssertTrue(score.contains("1") && score.contains("3"), "the last screen says that 1 of 3 changes was found: '\(score)'")
        XCTAssertFalse(says("fast"), "two grey moments came within half a second")
    }
}
