import XCTest

final class ExperimentsTests: FingerCase {
    /// The Mirror Search takes a line typed on the keyboard, after a pause to think too. The box, Keep it to myself and See both lines stand
    /// above the keyboard, and once pressed the last screen has the line beside the one by an artificial mind.
    func testTheMirrorSearchTakesATypedLineAndFilesIt() {
        launch()
        openExperiment("mirror-search")
        answerTheSixQuestions()
        let page = app.webViews, field = page.textViews.firstMatch, line = "blue sky"
        appears(field, "the box for one line")
        bring(field, "the box for one line")
        typeWords(line, into: field, "the box for one line", pause: 2)
        until("the box holds the typed line '\(line)'", within: 4) { (field.value as? String)?.lowercased() == line }
        say("the line is typed")
        let both = page.buttons["See both lines"].firstMatch, keys = app.keyboards.firstMatch
        for (e, what) in [(field, "the box"), (page.buttons["Keep it to myself"].firstMatch, "Keep it to myself"), (both, "See both lines")] {
            let f = atRest(e)
            XCTAssertTrue(keys.exists && f.maxY <= keys.frame.minY + 1 && f.minY >= readable.minY - 1, "\(what) stands above the keyboard: it is at \(f), the keyboard at \(keys.frame)")
        }
        tap(both, "See both lines")
        goes(keys, "the keyboard, after See both lines")
        for words in [line, "Written by you, just now", "When I look for the one who experiences, I find only more describing."] {
            appears(page.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", words)).firstMatch, "'\(words)' on the last screen", within: 6)
        }
        say("both lines are there")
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
    /// Close, and also when the reader goes back by way of the essay. Turned there and back it stands where it stood.
    func testTheRowIsInSightAfterATurn() {
        let id = "where-the-light-begins", row = app.buttons["experiment-" + id].firstMatch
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

    /// An experiment opened from its essay goes back to that essay by Close and by Back to the essay on its last screen, and one step back from
    /// there is Home. From the tab, From the essay opens it, and so does the link at an experiment's end: at the place of the experiments.
    func testAnEssayAndItsExperimentLeadToEachOther() {
        launch(environment: ["AM_PROBE": Self.linesProbe])
        openFromItsCard(.searchMe)
        goToChapter("ch4")
        let link = app.webViews.links.matching(NSPredicate(format: "label CONTAINS 'Where the Light Begins'")).firstMatch
        let what = app.webViews.buttons["What does this mean?"].firstMatch
        for way in ["Close", "Back to the essay"] {
            bring(link, "the essay's link to Where the Light Begins")
            tap(link, "the essay's link to Where the Light Begins")
            appears(what, "the experiment over its essay", within: Self.patience)
            if way == "Close" { tap(inFront(buttons("Close")), "Close") } else {
                pageIsUp("Where the Light Begins")
                carry("black", to: 4)
                carry("red", to: 6)
                tap(what, "What does this mean?")
                toTheEssay("Where the Light Begins")
            }
            goes(what, "the experiment, after \(way)")
            until("the essay's link is in reach after \(way)") { isInReach(link) }
        }
        leaveTheReader()
        XCTAssertTrue(tab("Home").isSelected, "one step back from the essay is Home, with no second copy of it on the way")
        openExperiment("mirror-search")
        let from = app.webViews.links.matching(NSPredicate(format: "label CONTAINS[c] 'From the essay'")).firstMatch
        bring(from, "From the essay in the experiment")
        tap(from, "From the essay")
        goes(from, "the experiment, after From the essay")
        pageShown(.searchMe)
        landedAtTheExperiments("From the essay")
        leaveTheReader()
        openExperiment("grammar-trap")
        for word in ["It", "The lightning", "I", "I"] {
            let b = app.webViews.buttons["Lift out “\(word)”"].firstMatch
            bring(b, "the red word \(word)")
            tap(b, "the red word \(word)")
        }
        until("all four words are out") { app.webViews.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Put “'")).count == 4 }
        bring(what, "What does this mean?")
        tap(what, "What does this mean?")
        appears(app.webViews.staticTexts["English needs a subject, even for rain"].firstMatch, "the last screen of The Grammar Trap")
        toTheEssay("The Grammar Trap")
        pageShown(.searchMe)
        landedAtTheExperiments("Back to the essay")
    }

    /// Down to the end of an experiment's last screen, and by its button to the essay.
    private func toTheEssay(_ name: String) {
        let back = app.webViews.links["Back to the essay"].firstMatch
        bring(back, "Back to the essay in \(name)")
        tap(back, "Back to the essay in \(name)")
    }

    private func landedAtTheExperiments(_ way: String) {
        let title = app.webViews.staticTexts["The experiments"].firstMatch
        until("\(way) leads to the experiments in the essay") { title.exists && readable.insetBy(dx: 0, dy: -8).contains(title.frame) }
    }

    /// Where the two lines of Where the Light Begins stand, by the page's own word: the middle of each knob, the place of each line in the list,
    /// and whether it still waits to be moved.
    private static let linesProbe = """
    (function () {
      var full = document.getElementById('full'); if (!full) return '';
      var o = { step: full.getBoundingClientRect().height / 10, top: full.getBoundingClientRect().top };
      ['black', 'red'].forEach(function (n) {
        var e = document.getElementById(n), k = e.querySelector('.knob').getBoundingClientRect();
        o[n] = { x: Math.round(k.x + k.width / 2), y: Math.round(k.y + k.height / 2), at: +e.getAttribute('aria-valuenow'), waits: e.classList.contains('wait') };
      });
      return JSON.stringify(o);
    })()
    """

    private struct Line { var knob: CGPoint, at: Int, waits: Bool }

    /// The page of the experiment, also when the essay it was opened from stands under it.
    private var linesPage: CGRect { app.webViews.containing(NSPredicate(format: "label == 'What does this mean?'")).firstMatch.frame }

    private func lines(file: StaticString = #filePath, line: UInt = #line) -> (black: Line, red: Line, step: CGFloat) {
        let said = pageSays(file: file, line: line), web = linesPage
        func one(_ name: String) -> Line {
            let l = said[name] as? [String: Any] ?? [:]
            func n(_ k: String) -> CGFloat { l[k] as? CGFloat ?? -1 }
            return Line(knob: CGPoint(x: web.minX + n("x"), y: web.minY + n("y")), at: l["at"] as? Int ?? -1, waits: l["waits"] as? Bool ?? false)
        }
        return (one("black"), one("red"), said["step"] as? CGFloat ?? 0)
    }

    /// A finger takes the line's knob and carries it to a place in the list, 0 over the adult and 10 under the stone.
    private func carry(_ name: String, to place: Int, file: StaticString = #filePath, line number: UInt = #line) {
        let all = lines(file: file, line: number), was = name == "black" ? all.black : all.red
        let goal = CGPoint(x: was.knob.x, y: was.knob.y + CGFloat(place - was.at) * all.step)
        move(from: was.knob, to: goal, speed: 500, hold: 0.4)
        let after = lines(file: file, line: number), now = name == "black" ? after.black : after.red
        say("the \(name) line went from \(was.at) to \(now.at), its knob to \(now.knob)")
        XCTAssertEqual(now.at, place, "the \(name) line is where the finger brought it", file: file, line: number)
        XCTAssertFalse(now.waits, "the \(name) line has been moved", file: file, line: number)
        XCTAssertEqual(now.knob.y, goal.y, accuracy: 8, "the \(name) line's knob is under the finger", file: file, line: number)
    }

    /// In Where the Light Begins a finger that moves over the list moves no line. One that takes a line's knob carries it, also a finger that
    /// goes off to the right, which is no swipe back, and one that throws the line. Two lines can lie at one place, and the last screen says so.
    func testAScrollOverTheColumnAnswersNothing() {
        launch(environment: ["AM_PROBE": Self.linesProbe])
        openExperiment("where-the-light-begins")
        let first = lines(), web = linesPage, high = first.black.knob.y, low = first.red.knob.y
        XCTAssertTrue(first.black.waits && first.red.waits, "nothing is answered yet")
        for share in [0.3, 0.5, 0.7] as [CGFloat] {
            for up in [true, false] {
                drag(up ? -120 : 120, from: CGPoint(x: web.minX + web.width * share, y: (high + low) / 2 + (up ? 40 : -40)), speed: 700)
                let now = lines()
                XCTAssertTrue(now.black.waits && now.red.waits, "a finger that moves over the list at \(share) of the width answers nothing")
            }
        }
        carry("black", to: 5)
        let black = lines().black.knob
        move(from: black, to: CGPoint(x: min(web.maxX - 30, black.x + 220), y: black.y + 6), speed: 900)
        XCTAssertTrue(app.readerLogo.exists && lines().black.at == 5, "a finger that takes the black line to the right does not leave the experiment")
        // Thrown up over the list's head, and let go in the movement.
        let red = lines().red.knob
        move(from: red, to: CGPoint(x: red.x, y: high - 40), speed: 3000, hold: 0)
        let thrown = lines().red
        say("thrown, the red line is at \(thrown.at), its knob at \(thrown.knob)")
        XCTAssertTrue((0...9).contains(thrown.at) && thrown.knob.y >= high - 4 && thrown.knob.y < low, "a line that is thrown stays on the list")
        carry("red", to: 5)
        let last = lines()
        XCTAssertEqual(last.black.at, 5, "the black line stays")
        XCTAssertGreaterThan(abs(last.red.knob.x - last.black.knob.x), 44, "both knobs can be taken")
        let what = app.webViews.buttons["What does this mean?"].firstMatch
        tap(what, "What does this mean?")
        appears(app.webViews.staticTexts.matching(NSPredicate(format: "label CONTAINS 'right where feeling begins'")).firstMatch, "the last screen, with both lines at one place")
    }

    /// What The Stitched Movie shows, by the page's own word: how far the change is from the middle of the picture, whether the picture blinks, how soon two grey moments came after
    /// each other, and whether it said that there is no change at a place.
    private static let movieProbe = """
    (function () {
      var ring = document.getElementById('ring'), grey = document.getElementById('blank'); if (!ring) return '';
      if (!window.amGrey) {
        window.amGrey = []; window.amLeast = 1e6;
        new MutationObserver(function () {
          if (grey.hidden) return;
          var now = performance.now(); if (amGrey.length) amLeast = Math.min(amLeast, now - amGrey[amGrey.length - 1]); amGrey.push(now);
        }).observe(grey, { attributes: true, attributeFilter: ['hidden'] });
        var miss = document.getElementById('miss');
        new MutationObserver(function () { if (!miss.hidden) window.amMiss = true; }).observe(miss, { attributes: true, attributeFilter: ['hidden'] });
      }
      var box = (ring.getAttribute('viewBox') || '0 0 1 1').split(' ').map(Number), n = (ring.lastElementChild.getAttribute('d') || '').match(/[0-9.]+/g) || [0, 0];
      var mid = function (i) { var a = n.filter(function (_, k) { return k % 2 === i; }).map(Number); return (Math.min.apply(0, a) + Math.max.apply(0, a)) / 2; };
      var p = document.getElementById('pic').getBoundingClientRect(), last = amGrey[amGrey.length - 1] || 0;
      return JSON.stringify({ left: Math.round((.5 - (mid(0) - box[0]) / box[2]) * p.width), up: Math.round((.5 - (mid(1) - box[1]) / box[3]) * p.height),
        wide: Math.round(p.width), blinks: performance.now() - last < 900 && amGrey.length > 1, some: amGrey.length > 5, fast: amLeast < 500, missed: !!window.amMiss,
        paused: !document.getElementById('paused').hidden });
    })()
    """

    /// The Stitched Movie from its first screen to its last: a tap beside the change finds nothing, one on it finds it. The picture stops when
    /// the reader leaves the app, waits for Go on, and never turns grey more than twice in a second. The strips close, and the score is right.
    func testTheStitchedMovieAnswersATapOnTheChange() {
        launch(environment: ["AM_PROBE": Self.movieProbe])
        openExperiment("stitched-movie")
        let page = app.webViews
        func press(_ name: String) {
            let b = page.buttons[name].firstMatch
            bring(b, name)
            tap(b, name)
        }
        func says(_ key: String) -> Bool { pageSays()[key] as? Bool ?? false }
        press("Start")
        until("the picture blinks", within: 20) { says("blinks") && says("some") }
        let there = pageSays(), picture = page.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH '58 eggs in rows'")).firstMatch
        func n(_ k: String) -> CGFloat { there[k] as? CGFloat ?? 0 }
        XCTAssertEqual(atRest(picture).width, n("wide"), accuracy: 2, "the picture is what the finger aims at")
        tapOver(picture, up: 0.35 * picture.frame.height, left: 0.35 * n("wide"), "the eggs, beside the change")
        until("the page answers a tap beside the change", within: 6) { says("missed") }
        leaveAndComeBack()
        until("the picture waits for the reader who left the app", within: 10) { says("paused") && !says("blinks") }
        press("Go on")
        until("the picture blinks again", within: 10) { says("blinks") && !says("paused") }
        sleep(2)
        XCTAssertFalse(says("fast"), "two grey moments came within half a second")
        tapOver(picture, up: n("up"), left: n("left"), "the egg that comes and goes")
        appears(page.staticTexts.matching(NSPredicate(format: "label CONTAINS 'You found it.'")).firstMatch, "the answer to a tap on the change")
        press("Next picture")
        until("the second picture blinks", within: 10) { says("blinks") }
        press("Show me")
        press("Next picture")
        until("the third picture blinks", within: 10) { says("blinks") }
        press("Show me")
        press("Next: Close the gaps")
        press("Close all the gaps")
        press("What does this mean?")
        appears(page.staticTexts["You found 1 of 3 changes"].firstMatch, "the score on the last screen")
        XCTAssertFalse(says("fast"), "two grey moments came within half a second")
    }
}
