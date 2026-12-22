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
            drag(-0.55)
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
}
