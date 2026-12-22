import XCTest

/// Corner tests: each of the five experiments, done to its end by taps, drags and typing, then closed.
final class CornerExperimentTests: CornerCase {
    private var web: XCUIElementQuery { app.webViews }
    private func button(_ label: String) -> XCUIElement { web.buttons[label].firstMatch }
    private func text(_ part: String) -> XCUIElement {
        web.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", part)).firstMatch
    }

    /// Presses a page button and says whether the screen changed (more than 1 pixel in 500), within 1.5 s.
    @discardableResult
    private func press(_ e: XCUIElement, _ what: String) -> Bool {
        guard bring(e) else { fault("\(what): the button is not there or cannot be brought on screen"); return false }
        let before = look()
        e.tap()
        var most = 0.0
        for _ in 0..<5 { usleep(250_000); most = max(most, before.differs(from: look())) }
        say("\(what): \(String(format: "%.2f", most * 100)) percent of the page changed")
        if most < 0.0008 { fault("\(what): nothing visible happens") }
        return most >= 0.0008
    }

    /// Scrolls to the end of the page, counting drags; the page must not have a whole blank screen on the way.
    private func toTheEnd(_ what: String) {
        var last = look(), blank = 0, still = 0
        for i in 0..<60 {
            drag(-0.6)
            var now = look()
            if now.ink < Self.blankInk { sleep(1); now = look() }
            if now.ink < Self.blankInk { blank += 1; if blank == 2 { shot("\(what)-blank"); fault("\(what): more than a whole screen of blank page, drag \(i)") } } else { blank = 0 }
            still = now.differs(from: last) < 0.002 ? still + 1 : 0
            last = now
            if still == 2 { say("\(what): the end after \(i - 1) drags"); shot("\(what)-end"); return }
        }
        fault("\(what): no end after 60 drags")
    }

    private func close(_ title: String) {
        let c = app.buttons["Close"].firstMatch
        XCTAssertTrue(c.exists && c.isHittable, "\(title): Close is there")
        c.tap()
        let gone = app.staticTexts["experiment-trace"].firstMatch.waitForNonExistence(timeout: 6)
        if !gone || !tab("Experiments").isHittable { fault("\(title): Close does not return to the tab") }
    }

    func testMirrorSearchEveryLineToTheEnd() {
        launch()
        guard openExperiment("The Mirror Search") else { return fault("it does not open") }
        press(button("Begin"), "Begin")
        // The nine lines: Advance fills the meter, Continue goes on. Each press must bring other words.
        let lines = ["Notice this sentence", "Now notice the noticing", "The sentence is one thing", "answer in words", "Maybe you pointed",
                     "Catch the finder", "Once more", "Now stop searching", "Probably: these words"]
        for (i, words) in lines.enumerated() {
            if !text(words).waitForExistence(timeout: 6) { shot("mirror-line-\(i + 1)"); fault("line \(i + 1), '\(words)', is not shown") }
            let advance = button("Advance now, fill the meter for this line")
            if advance.exists { advance.tap() }
            let go = button("Continue")
            guard go.waitForExistence(timeout: 14) else { shot("mirror-no-continue"); fault("line \(i + 1): no Continue"); break }
            if i == 0 || i == 8 { shot("mirror-line-\(i + 1)") }
            go.tap()
        }
        let field = web.textFields.firstMatch
        guard field.waitForExistence(timeout: 8) else { shot("mirror-no-field"); return fault("no One line field after the last line") }
        field.tap()
        sleep(2)
        field.typeText("Zürich at 9, \"no one\"")
        sleep(1)
        say("the field holds '\((field.value as? String) ?? "")'")
        if !((field.value as? String) ?? "").localizedCaseInsensitiveContains("rich at 9") { fault("the field does not hold the typed words") }
        button("File it").tap()
        if !text("rich at 9").waitForExistence(timeout: 6) { fault("the typed line is not shown in Report 1") }
        shot("mirror-filed")
        if !text("Report 2").waitForExistence(timeout: 8) { fault("Report 2 does not come") }
        sleep(4)
        toTheEnd("mirror")
        close("The Mirror Search")
    }

    func testMirrorSearchKeptToMyself() {
        launch()
        guard openExperiment("The Mirror Search") else { return fault("it does not open") }
        press(button("Begin"), "Begin")
        press(button("Skip"), "Skip")
        press(button("Keep it to myself"), "Keep it to myself")
        if !text("nothing was written").waitForExistence(timeout: 6) { fault("an unfiled line is not marked as such") }
        sleep(5)
        // Another experiment from the row at the end, and Close from there.
        let next = web.links.matching(NSPredicate(format: "label CONTAINS 'Human or Machine'")).firstMatch
        guard bring(next, most: 40) else { return fault("no link to the next experiment at the end") }
        shot("mirror-row")
        next.tap()
        if !text("0 of 10 chosen").waitForExistence(timeout: 30) { fault("the link to Human or Machine? does not open it") }
        sleep(2)
        close("Human or Machine? from the row")
    }

    func testHumanOrMachineAllTenAndTheScore() {
        launch()
        guard openExperiment("Human or Machine") else { return fault("it does not open") }
        // The page's toggles (aria-pressed) are not plain buttons to the accessibility layer: anything named so but bare words.
        func choices(_ name: String) -> XCUIElementQuery {
            web.descendants(matching: .any).matching(NSPredicate(format: "label == %@ AND elementType != %d", name, XCUIElement.ElementType.staticText.rawValue))
        }
        let human = choices("Human"), machine = choices("Machine")
        XCTAssertTrue(human.firstMatch.waitForExistence(timeout: 10))
        say("Human \(human.count), Machine \(machine.count)")
        XCTAssertEqual(human.count, 10)
        for i in 0..<10 {
            let b = (i % 2 == 0 ? human : machine).element(boundBy: i)
            press(b, "sentence \(i + 1)")
            let want = "\(i + 1) of 10 chosen"
            if !text(want).waitForExistence(timeout: 3) { fault("the count does not say '\(want)'") }
        }
        if human.firstMatch.exists { say("a chosen toggle is type \(human.firstMatch.elementType.rawValue), value '\((human.firstMatch.value as? String) ?? "")', selected \(human.firstMatch.isSelected)") }
        let reveal = button("Reveal")
        XCTAssertTrue(reveal.waitForExistence(timeout: 4), "the button says Reveal once all ten are chosen")
        press(reveal, "Reveal")
        sleep(3)
        shot("human-score")
        let score = text("Your score")
        if !score.exists { fault("no score after Reveal") }
        let words = pageItems().map(\.label).filter { $0.contains("score") || $0.contains("of 10") }
        say("score words: \(words.prefix(6))")
        toTheEnd("human")
        close("Human or Machine?")
    }

    func testGrammarTrapLiftsAndPutsBack() {
        launch()
        guard openExperiment("The Grammar Trap") else { return fault("it does not open") }
        for (word, after) in [("It", "There was never an it"), ("The lightning", "Nietzsche’s example. One"), ("I", "is happening"), ("I", "Curiosity")] {
            let b = web.buttons.matching(NSPredicate(format: "label == %@", "Lift the subject: " + word)).firstMatch
            press(b, "lift '\(word)'")
            if !text(after).waitForExistence(timeout: 4) { fault("'\(after)' does not come when '\(word)' is lifted") }
        }
        if !text("Four subjects, lifted").waitForExistence(timeout: 5) { fault("no summary after all four") }
        shot("grammar-lifted")
        press(button("Put them back"), "Put them back")
        let again = web.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Lift the subject'"))
        if again.count != 4 { fault("Put them back returns \(again.count) of 4 words") }
        toTheEnd("grammar")
        close("The Grammar Trap")
    }

    func testStitchedMovieEveryButton() {
        launch()
        guard openExperiment("The Stitched Movie") else { return fault("it does not open") }
        press(button("Start the flicker"), "Start the flicker")
        if !text("looking 0:").waitForExistence(timeout: 5) { fault("no clock while it flickers") }
        press(button("Pause"), "Pause")
        if !button("Resume").waitForExistence(timeout: 3) { fault("Pause does not become Resume") }
        // Paused, the picture stands still.
        let a = look(); sleep(1); let moved = a.differs(from: look())
        if moved > 0.004 { fault("the picture still moves while paused: \(moved)") }
        press(button("Resume"), "Resume")
        press(button("Swap with no blank"), "Swap with no blank")
        shot("movie-swap")
        press(button("Put the blank back"), "Put the blank back")
        press(button("Pause"), "Pause again")
        press(button("Close the gaps"), "Close the gaps")
        sleep(2)
        shot("movie-gaps")
        press(button("Put the clock back"), "Put the clock back")
        toTheEnd("movie")
        close("The Stitched Movie")
    }

    func testWhereTheLightBeginsLineAndMarker() {
        launch()
        guard openExperiment("Where the Light Begins") else { return fault("it does not open") }
        let line = web.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'The line where experience begins'")).firstMatch
        let mark = web.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'Marker for artificial minds'")).firstMatch
        guard bring(line) else { return fault("no red line") }
        let stone = text("Stone"), adult = web.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] 'adult'")).firstMatch
        say("line \(line.frame) '\(line.value ?? "")', marker \(mark.frame) '\(mark.value ?? "")', stone \(stone.frame), adult \(adult.frame)")
        shot("light-open")
        func pull(_ e: XCUIElement, by dy: CGFloat, atLeft: Bool) {
            let f = e.frame
            let start = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: atLeft ? f.minX + min(20, f.width / 2) : f.midX, dy: f.midY))
            start.press(forDuration: 0.15, thenDragTo: start.withOffset(CGVector(dx: 0, dy: dy)), withVelocity: XCUIGestureVelocity(250), thenHoldForDuration: 0.3)
            sleep(1)
        }
        let y0 = line.frame.midY
        pull(line, by: 70, atLeft: true)
        let y1 = line.frame.midY
        say("the line went from \(y0) to \(y1): '\(line.value ?? "")'")
        if abs(y1 - y0) < 25 { shot("light-line-stuck"); fault("the red line does not follow the finger: \(y0) to \(y1)") }
        if ((line.value as? String) ?? "").contains("not placed") { fault("the line still counts as not placed") }
        guard bring(mark) else { return fault("no marker") }
        let m0 = mark.frame.midY
        pull(mark, by: -140, atLeft: false)
        let m1 = mark.frame.midY
        say("the marker went from \(m0) to \(m1): '\(mark.value ?? "")'")
        if abs(m1 - m0) < 50 { shot("light-marker-stuck"); fault("the marker does not follow the finger: \(m0) to \(m1)") }
        if !text("The marker sits").waitForExistence(timeout: 4) { fault("no answer for the marker") }
        shot("light-placed")
        // A finger that starts on the words above still scrolls the page past the column.
        toTheEnd("light")
        if !text("The claim is small").exists { fault("the closing words are not shown after both are placed") }
        close("Where the Light Begins")
    }

    /// A finger on the column: a swipe scrolls the page and places nothing, wherever it starts and whichever way it goes;
    /// a tap places; the handle and the marker follow a finger that holds them; and the experiment ends and closes.
    func testWhereTheLightBeginsUnderAFinger() {
        launch()
        guard openExperiment("Where the Light Begins") else { return fault("it does not open") }
        let line = web.sliders.matching(NSPredicate(format: "label BEGINSWITH 'The line where experience begins'")).firstMatch
        let mark = web.sliders.matching(NSPredicate(format: "label BEGINSWITH 'Marker for artificial minds'")).firstMatch
        let bee = web.staticTexts["Bee"].firstMatch
        guard bring(bee), line.exists, mark.exists else { return fault("no column") }
        func placed(_ e: XCUIElement) -> Bool { !((e.value as? String) ?? "").lowercased().contains("not placed") }
        func finger(_ x: CGFloat, _ y: CGFloat, by dy: CGFloat, rest: Double) {
            let start = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: x, dy: y))
            start.press(forDuration: rest, thenDragTo: start.withOffset(CGVector(dx: 0, dy: dy)), withVelocity: .slow, thenHoldForDuration: 0.1)
            sleep(1)
        }
        if placed(line) || placed(mark) { fault("something is placed before a finger touched it") }
        // From the left edge of the column to the marker's lane, resting on it for a moment too.
        let left = line.frame.minX, right = mark.frame.maxX
        var stuck: [String] = [], put: [String] = []
        for (k, share) in [0.0, 0.3, 0.5, 0.7, 0.85, 0.95].enumerated() {
            for up in [true, false] {
                bring(bee)
                let y0 = bee.frame.midY, x = left + (right - left) * share, r = readable
                // Between two rows, clear of the waiting handle and of the marker's card.
                var y = up ? r.midY + 60 : r.midY - 40
                for f in [line.frame.midY, mark.frame.midY] where abs(y - f) < 60 { y = f + (y < f ? -75 : 75) }
                finger(x, y, by: up ? -150 : 150, rest: k % 2 == 0 ? 0.05 : 0.3)
                let moved = bee.frame.midY - y0
                let what = "\(Int(share * 100)) percent across, \(up ? "up" : "down"), from \(Int(x)),\(Int(y))"
                if abs(moved) < 50 { stuck.append(what + " moved \(Int(moved))") }
                if placed(line) || placed(mark) { put.append(what); shot("light-swipe-placed"); break }
            }
            if !put.isEmpty { break }
        }
        say("12 swipes on the column: \(stuck.count) did not scroll \(stuck), \(put.count) placed something \(put)")
        if !stuck.isEmpty { shot("light-swipe-stuck"); fault("swipes on the column that do not scroll: \(stuck)") }
        if !put.isEmpty { fault("a swipe on the column places something: \(put)") }
        // The marker, held and carried.
        guard bring(mark) else { return fault("no marker") }
        let m0 = mark.frame
        finger(m0.midX, m0.midY, by: -170, rest: 0.15)
        say("marker carried from \(Int(m0.midY)) to \(Int(mark.frame.midY)): '\((mark.value as? String) ?? "")'")
        if !placed(mark) || abs(mark.frame.midY - m0.midY) < 60 { shot("light-marker"); fault("the marker does not follow the finger that holds it") }
        // A tap on a row places the line; then its handle, held and carried.
        let dog = web.staticTexts["Dog"].firstMatch
        guard bring(dog) else { return fault("no Dog in the column") }
        dog.tap()
        sleep(1)
        say("a tap on Dog: '\((line.value as? String) ?? "")'")
        if !placed(line) { shot("light-tap"); fault("a tap on the column does not place the line") }
        bring(line)
        let l0 = line.frame, was = (line.value as? String) ?? ""
        finger(l0.minX + (isPad ? 38 : 25), l0.midY, by: 90, rest: 0.15)
        say("handle carried from \(Int(l0.midY)) to \(Int(line.frame.midY)): '\(was)' then '\((line.value as? String) ?? "")'")
        if abs(line.frame.midY - l0.midY) < 30 || (line.value as? String) == was { shot("light-handle"); fault("the red handle does not follow the finger that holds it") }
        // A tap in the marker's lane moves the marker.
        let markWas = (mark.value as? String) ?? ""
        bring(line)
        let y = line.frame.midY + (line.frame.midY < readable.midY ? 110 : -110)
        tapPoint(CGPoint(x: mark.frame.midX, y: y))
        sleep(1)
        say("a tap in the marker's lane: '\(markWas)' then '\((mark.value as? String) ?? "")'")
        if !text("The claim is small").exists { fault("the closing words do not come") }
        shot("light-done")
        toTheEnd("light-finger")
        close("Where the Light Begins")
    }
}
