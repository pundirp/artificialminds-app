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
        launch(.keeping, [Self.namedPictures])
        for (name, prefix) in [("Latest", "latest-"), ("Gallery", "gallery-loaded-"), ("Experiments", "experiment-")] {
            goTo(name)
            settledLook(readable)
            let top = inSight(prefix)
            drag(-0.7 * readable.height)
            settledLook(readable)
            let before = inSight(prefix)
            quitAndComeBack([Self.namedPictures])
            until("the \(name) tab is back", within: Self.patienceAtStart) { tab(name).exists && tab(name).isSelected }
            XCTAssertTrue(comes(within: 1.5) { look(readable).ink > 0.03 }, "\(name) is drawn as soon as it is there")
            until("\(name) shows what it showed, \(before.sorted())") { before.intersection(inSight(prefix)).count * 2 >= before.count }
            say("\(name): \(before.count) things in sight before the quit, \(top.intersection(before).count) of them at its top")
        }
        for (name, prefix) in [("Latest", "latest-"), ("Gallery", "gallery-loaded-")] {
            goTo(name)
            flick()
            flick()
            settledLook(readable)
            let before = inSight(prefix)
            XCTAssertFalse(before.isEmpty, "\(name) shows something far down")
            goTo("Home")
            goTo(name)
            XCTAssertTrue(comes(within: 1) { look(readable).ink > 0.03 }, "\(name) is drawn at once after a look at Home")
            until("\(name) stands where it was, at \(before.sorted())", within: 3) { inSight(prefix) == before }
        }
        tap(tab("Gallery"), "the Gallery tab once more")
        let today = app.buttons["gallery-today"].firstMatch
        until("the Gallery is at its top") { isInReach(today) }
        quitAndComeBack()
        until("the Gallery tab is back", within: Self.patienceAtStart) { tab("Gallery").exists && tab("Gallery").isSelected }
        sleep(3)                             // a late scroll to the old row can follow the first picture
        XCTAssertTrue(isInReach(today), "a list that was sent to its top comes back at its top")
        goTo("Home")
        quitAndComeBack()
        until("Home is back", within: Self.patienceAtStart) { tab("Home").exists && tab("Home").isSelected }
        sleep(3)
        // Until a reader closes it, the introduction stands over the first card.
        XCTAssertTrue(isInReach(any("intro-close")) || isInReach(any("band-1")), "Home comes back at its top")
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
        appears(any("viewer-title"), "a picture, after a quit", within: Self.patienceAtStart)
        XCTAssertEqual(pictureName, tile.label, "the picture that was tapped last")
        for pause in [0, 1, 3, 6] {
            sleep(UInt32(pause))
            let c = any("viewer-close")
            say("DIAG pause \(pause): exists \(c.exists), frame \(c.exists ? c.frame : .null), hittable \(c.exists && c.isHittable), windows \(app.windows.count), alerts \(app.alerts.count)")
            guard c.exists else { break }
            tap(c, "Close, after \(pause)")
            let gone = comes(within: 5) { !any("viewer-close").exists }
            say("DIAG after pause \(pause): gone \(gone), title there \(any("viewer-title").exists)")
            if gone { break }
            let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); shot.lifetime = .keepAlways; add(shot)
        }
        let c = any("viewer-close")
        if c.exists { app.swipeDown(); say("DIAG after a pull down: gone \(comes(within: 5) { !any("viewer-close").exists })") }
        XCTFail("DIAG picture of the end")
        return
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
