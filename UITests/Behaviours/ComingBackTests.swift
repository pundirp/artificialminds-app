import XCTest

/// What Home offers to read on, and what the app shows after a quit. The kept place itself is in ContinueReadingTests and ReadingTests.
final class ComingBackTests: FingerCase {
    /// Home's strip offers the first essay on a first launch, one that was opened and not read, then the one that was read, also after a look
    /// at its sources by Contents, with the device turned there in the middle of a swipe, which leaves the reader's place where it was. It goes back to
    /// that one when another was read to the end of its own text, with a part of the appendix open and still ahead. What it offers when nothing is left
    /// unfinished is held by the unit tests of the rule (ContinueReading in AMCoreTests).
    func testTheStripOffersWhatWasRead() {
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
        showTheBar()                         // a small pull, and it moves the page
        sleep(1)
        guard let mark = whereTheReaderStands() else { return }
        goToChapter("sources")
        let sources = partRow("Sources")
        until("the sources stand open") { pageHas("Milestones by 2 years") }
        // The page is longer upright. A swipe that still glides as it turns stands in the middle of the essay for a moment.
        turn(.landscapeLeft)
        drag(-0.42 * window.height, speed: 850, hold: 0.05)
        turn(.portrait)
        let close = app.webViews.buttons["Close"].firstMatch
        if !isInReach(close) { bring(sources, "the row of the sources") }
        tap(isInReach(close) ? close : sources, "the X of the sources")
        until("the sources are closed") { !pageHas("Milestones by 2 years") }
        sleep(3)                             // the place is written down every two seconds at most
        leaveTheReader()
        offers(.toddler, "after it was read, with a look at its sources and a turn there")
        tap(strip, "the strip")
        pageShown(.toddler)
        standsWhereItStood(mark, "after a look at the sources")
    }

    /// An essay that was read to its end gives way to the unfinished one before it, which opens where it was left.
    func testAFinishedEssayGivesWay() {
        launch()
        let strip = app.buttons["continue-reading"].firstMatch
        openEssay(.toddler)
        read(for: 22)                        // under 20 seconds it counts as a glance
        showTheBar()
        sleep(3)                             // the place is written down every two seconds at most
        guard let mark = whereTheReaderStands() else { return }
        leaveTheReader()
        openEssay(.attention)
        read(for: 20)
        goToChapter("conclusion")
        let part = partRow("Glossary")
        bring(part, "the glossary's row in the appendix")
        tap(part, "the glossary's row in the appendix")
        until("the glossary stands open") { pageHas("The position table holds") }
        XCTAssertFalse(isInReach(app.webViews.staticTexts["Continue reading"].firstMatch), "the page goes on far below")
        sleep(3)                             // the place is written down every two seconds at most
        leaveTheReader()
        goTo("Home")
        until("Home offers \(Essay.toddler.title) after another essay was finished, and not '\(strip.label)'") { strip.label.contains(Essay.toddler.title) }
        tap(strip, "the strip")
        pageShown(.toddler)
        standsWhereItStood(mark, "after another essay was finished")
    }

    private func inSight(_ prefix: String) -> Set<String> {
        let part = readable
        return Set(everything().filter { $0.id.hasPrefix(prefix) && part.contains($0.middle) }.map(\.id))
    }

    private func restored(_ name: String) -> Bool {
        if !isPad { return tab(name).exists && tab(name).isSelected }
        guard !app.tabBars.firstMatch.exists else { return false }
        switch name {
        case "Gallery": return any("reader-back").exists && (any("gallery-today").exists || !inSight("gallery-loaded-").isEmpty)
        case "Experiments": return any("reader-back").exists && !inSight("experiment-").isEmpty
        default: return any("band-1").exists && !any("reader-back").exists
        }
    }

    private func galleryTop() {
        if isPad {
            let menu = openMenu()
            let top = any("menu-top")
            bring(top, "Top of page", in: menu)
            tap(top, "Top of page")
        } else {
            tap(tab("Gallery"), "the Gallery tab once more")
        }
    }

    /// After a quit each tab comes back at the pictures or rows that were in sight, drawn at once. So do Latest and the Gallery after a look at
    /// another tab.
    func testATabComesBackWhereItWasLeft() {
        launch(.keeping, [Self.namedPictures])
        let lists = [("Latest", "latest-"), ("Gallery", "gallery-loaded-"), ("Experiments", "experiment-")]
        for (name, prefix) in lists {
            if isPad && name != "Gallery" {
                // Simulate a saved destination from the four-tab build before the upgrade.
                launch(.comingBack, [Self.namedPictures, "-lastTab", name.lowercased()])
                until("the saved destination for " + name, within: Self.patienceAtStart) { restored(name) }
                if name == "Latest" {
                    homeIsFresh("retired Latest opens Home")
                    continue
                }
            } else {
                goTo(name)
            }
            settledLook(readable)
            let top = inSight(prefix)
            drag(-0.7 * readable.height)
            settledLook(readable)
            let before = inSight(prefix)
            quitAndComeBack([Self.namedPictures])
            until("the \(name) tab is back", within: Self.patienceAtStart) { restored(name) }
            XCTAssertTrue(comes(within: 1.5) { look(readable).ink > 0.03 }, "\(name) is drawn as soon as it is there")
            until("\(name) shows what it showed, \(before.sorted())") { before.intersection(inSight(prefix)).count * 2 >= before.count }
            say("\(name): \(before.count) things in sight before the quit, \(top.intersection(before).count) of them at its top")
        }
        if isPad { goTo("Home") }
        for (name, prefix) in lists.prefix(2) {
            if isPad && name == "Latest" {
                openEssay(.likelyStory)
                leaveTheReader()
                appears(any("band-1"), "Home under the article from the Menu")
                continue
            }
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
    }

    /// A list that was sent to its top stays there after a quit, Home's too.
    func testAListSentToItsTopComesBackAtItsTop() {
        launch(.keeping, [Self.namedPictures])
        goTo("Gallery")
        flick()
        flick()
        settledLook(readable)
        XCTAssertFalse(isInReach(app.buttons["gallery-today"].firstMatch), "the Gallery is far down")
        galleryTop()
        let today = app.buttons["gallery-today"].firstMatch
        until("the Gallery is at its top") { isInReach(today) }
        quitAndComeBack()
        until("the Gallery tab is back", within: Self.patienceAtStart) { restored("Gallery") }
        sleep(3)                             // a late scroll to the old row can follow the first picture
        XCTAssertTrue(isInReach(today), "a list that was sent to its top comes back at its top")
        goTo("Home")
        quitAndComeBack()
        until("Home is back", within: Self.patienceAtStart) { restored("Home") }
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
        galleryTop()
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
        until("the Gallery tab is back", within: Self.patienceAtStart) { restored("Gallery") }
        sleep(3)
        XCTAssertFalse(any("viewer-close").exists, "a picture that was closed stays closed")

        openMenu()
        tap(app.buttons["menu-about"].firstMatch, "About in the Menu")
        articleShown("About")
        quitAndComeBack()
        articleShown("About, after a quit", within: Self.patienceAtStart)
        leaveTheReader()
        XCTAssertTrue(restored("Gallery"), "with the Gallery under it")
    }
}
