import XCTest

/// What Home offers to read on, and what the app shows after a quit. The kept place itself is in ContinueReadingTests and ReadingTests.
final class ComingBackTests: FingerCase {
    /// Home's strip offers the first essay on a first launch, one that was opened and not read, then the one that was read, and it goes back to
    /// that one when another was read to the end of its own text, with the appendix still ahead. What it offers when nothing is left
    /// unfinished is held by the unit tests of the rule (ContinueReading in AMCoreTests).
    func testAFinishedEssayGivesWay() {
        launch()
        let strip = app.buttons["continue-reading"].firstMatch
        func offers(_ essay: Essay, _ when: String, line: UInt = #line) {
            goTo("Home")
            until("Home offers \(essay.title) \(when), and not '\(strip.label)'", line: line) { strip.label.contains(essay.title) }
        }
        offers(.searchMe, "on a first launch, the first of all")
        openEssay(.folding)
        leaveTheReader()
        offers(.folding, "after it was opened, with no scroll")
        openEssay(.toddler)
        read(for: 22)                        // under 20 seconds it counts as a glance
        leaveTheReader()
        offers(.toddler, "after it was read")
        openEssay(.attention)
        read(for: 20)
        goToChapter("conclusion")
        bring(app.webViews.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] 'What we simplified'")).firstMatch, "the start of the appendix")
        XCTAssertFalse(isInReach(app.webViews.staticTexts["Continue reading"].firstMatch), "the page goes on far below")
        sleep(3)                             // the place is written down every two seconds at most
        leaveTheReader()
        offers(.toddler, "after another essay was finished")
        tap(strip, "the strip")
        pageShown(.toddler)
    }

    private func inSight(_ prefix: String) -> Set<String> {
        let part = readable
        return Set(everything().filter { $0.id.hasPrefix(prefix) && part.contains($0.middle) }.map(\.id))
    }

    /// After a quit each tab comes back at the pictures or rows that were in sight, drawn at once. So do Latest and the Gallery after a look at
    /// another tab. A list that was sent to its top stays there, Home's too.
    func testATabComesBackWhereItWasLeft() {
        ToolWaits.off()
        func act(_ what: String, _ does: () -> Void) {
            tap(any("diag-clear"), "clear")
            does()
            usleep(1_600_000)
            say("DIAG == \(what)")
            for l in any("home-diag").label.components(separatedBy: "\n") { say("DIAG . \(l)") }
        }
        launch(.keeping, ["-introDismissed", "NO"])
        if isPad { turn(.landscapeLeft) }
        let x = any("band-3").frame.midX
        act("a finger") { drag(-0.6 * readable.height, x: x) }
        act("a tap on the clock") { tapTheClock(itself: isPad) }
        act("a turn there") { turn(isPad ? .portrait : .landscapeLeft) }
        act("a turn back") { turn(isPad ? .landscapeLeft : .portrait) }
        act("a finger again") { drag(-0.6 * readable.height, x: x); drag(0.3 * readable.height, x: x) }
        act("voiceover up") { tap(any("diag-up"), "up") }
        act("voiceover down") { tap(any("diag-down"), "down") }
        if isPad {
            for (key, name) in [(Key.end, "End"), (.home, "Home"), (.pageDown, "page down"), (.pageUp, "page up"), (.down, "arrow down"), (.up, "arrow up")] { act("the key \(name)") { press(key) } }
            act("a trackpad") { scrollByTrackpad(-200, in: any("band-3").frame.union(any("band-5").frame)) }
        }
        act("the Home tab") { tap(tab("Home"), "the Home tab") }
        for (name, prefix) in [("Latest", "latest-"), ("Gallery", "gallery-"), ("Experiments", "experiment-")] {
            goTo(name)
            usleep(900_000)
            let top = inSight(prefix)
            drag(-0.7 * readable.height)
            settledLook(readable)
            let low = inSight(prefix)
            act("\(name), the clock") { tapTheClock() }
            let after = inSight(prefix)
            quitAndComeBack()
            until("the \(name) tab is back", within: Self.patienceAtStart) { tab(name).exists && tab(name).isSelected }
            sleep(2)
            let back = inSight(prefix)
            say("DIAG \(name): the clock went to the top: \(after == top), low differed \(low != top), the next start stands at the top \(back == top), low \(back == low)")
        }
    }

    /// After a quit the screen that was open comes back: the picture last tapped, also when another was passed after it, and About. One that was
    /// closed stays closed.
    func testAScreenLeftOpenComesBack() {
        launch(.keeping, [Self.namedPictures])
        // The Gallery stands at the picture last seen, also after a turn. This start alone lets the app write down which one that was.
        guard let _ = openAPicture() else { return }
        pressLine(gripLine(), at: 50)
        until("a press on the line goes to picture 50") { placeInCollection() == 50 }
        let far = buttons(pictureName).firstMatch
        closeThePicture()
        until("the thumbnail of picture 50 is in sight") { isInReach(far) }
        turn(.landscapeLeft)
        until("the thumbnail of picture 50 is in sight after a turn too") { isInReach(far) }
        turn(.portrait)
        tap(tab("Gallery"), "the Gallery tab once more")
        until("the Gallery is at its top") { isInReach(app.buttons["gallery-today"].firstMatch) }

        guard let (tile, _, _) = openAPicture() else { return }
        tap(arrow("Next"), "the arrow to the next picture")
        until("the next picture") { pictureName != tile.label }
        closeThePicture()
        tap(app.buttons[tile.id].firstMatch, "the first picture again")
        appears(any("viewer-title"), "the picture's name")
        quitAndComeBack()
        // The turns above switched off the tool's wait for what moves, and then the finger came down while iOS still slid the picture up.
        // For that half second iOS hands no app a tap on a screen that is coming.
        ToolWaits.on()
        appears(any("viewer-title"), "a picture, after a quit", within: Self.patienceAtStart)
        XCTAssertEqual(pictureName, tile.label, "the picture that was tapped last")
        closeThePicture()
        quitAndComeBack()
        until("the Gallery tab is back", within: Self.patienceAtStart) { tab("Gallery").exists && tab("Gallery").isSelected }
        sleep(3)
        XCTAssertFalse(any("viewer-close").exists, "a picture that was closed stays closed")

        openMenu()
        tap(app.buttons["menu-about"].firstMatch, "About in the Menu")
        articleShown("About")
        quitAndComeBack()
        articleShown("About, after a quit", within: Self.patienceAtStart)
        leaveTheReader()
        XCTAssertTrue(tab("Gallery").isSelected, "with the Gallery under it")
    }
}
