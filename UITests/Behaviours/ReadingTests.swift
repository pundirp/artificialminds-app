import XCTest

final class ReadingTests: FingerCase {
    /// An essay opens from Latest and a finger flicks through it to its end: the page moves at every flick, no screen on
    /// the way is empty, and the end offers what to read next.
    func testAnEssayCanBeReadToItsEnd() {
        launch()
        openEssay(.finch)
        XCTAssertGreaterThanOrEqual(roomOverTheTitle(Essay.finch.title), 0, "the title begins behind the bar")
        let end = app.webViews.staticTexts["Continue reading"].firstMatch
        appears(end, "the end of the essay, somewhere down the page")
        let part = pagePart, room = readable, far = end.frame.minY
        XCTAssertGreaterThan(far, room.height * 6, "the whole essay is there: its end is \(Int(far)) points down")
        var last = settledLook(part), flicks = 0
        let stop = Date().addingTimeInterval(110)
        while !room.contains(CGPoint(x: end.frame.midX, y: end.frame.maxY)) {
            guard Date() < stop else { return XCTFail("after \(flicks) flicks the end of the essay is still \(Int(end.frame.minY)) points away") }
            let away = end.frame.minY - room.maxY
            if away < -room.height { drag(0.6 * room.height) }               // the last flick went past it
            else if away < room.height { drag(-0.6 * room.height) } else { flick() }
            flicks += 1
            var now = settledLook(part, most: 3)
            if now.ink < Self.blankInk { sleep(1); now = look(part) }        // the web view may still be drawing
            XCTAssertGreaterThan(now.ink, Self.blankInk, "after \(flicks) flicks the screen is empty")
            XCTAssertGreaterThan(now.differs(from: last), Self.sameLook, "flick \(flicks) did not move the page, and its end is \(Int(end.frame.minY)) points away")
            last = now
        }
        say("the end, \(Int(far)) points down, reached with \(flicks) flicks")
        drag(-0.6 * room.height)
        let next = pageItems().filter { $0.type == .link && $0.frame.minY > end.frame.minY && room.contains($0.middle) }
        XCTAssertFalse(next.isEmpty, "links to other essays stand on the screen under Continue reading")
    }

    /// The words "Artificial Minds" at an essay's end stand beside "Share this article", with room for a finger, and go Home as
    /// the logo does: with every card closed.
    func testTheWordsAtTheFootGoHome() {
        launch()
        let essay = Essay.finch
        let card = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'band-' AND label == %@", essay.title)).firstMatch
        bring(card, "the card of \(essay.title)")
        tap(card, "the card of \(essay.title)")
        let read = app.buttons.matching(NSPredicate(format: "identifier == 'open-card-read' AND label CONTAINS %@", essay.title)).firstMatch
        appears(read, "the open card's Read")
        bring(read, "the open card's Read")
        tap(read, "the open card's Read")
        pageShown(essay)
        goToChapter("the-story-was-a-transformer-acted-out-in-a-country-house")
        let share = app.pageShare
        bring(share, "Share this article at the essay's end")
        // Its name for VoiceOver is the website's: "Artificial Minds, the main site".
        let words = app.webViews.links.matching(NSPredicate(format: "label BEGINSWITH 'Artificial Minds'")).firstMatch
        appears(words, "the words Artificial Minds at the essay's end")
        bring(words, "the words Artificial Minds at the essay's end")
        let w = atRest(words), s = atRest(share)
        say("the words \(w), Share \(s)")
        XCTAssertGreaterThanOrEqual(w.height, 43.5, "a finger has room on the words")
        XCTAssertEqual(w.midY, s.midY, accuracy: 3, "the words stand on the line of Share this article")
        XCTAssertLessThan(w.maxX, s.minX, "the words stand at the left, Share at the right")
        tap(words, "the words Artificial Minds")
        goes(app.readerLogo, "the essay, after a tap on the words")
        XCTAssertTrue(tab("Home").isSelected, "Home is shown")
        until("Home's first card is on the screen") { isInReach(any("band-1")) }
        XCTAssertFalse(read.exists, "every card is closed")
    }

    /// The app is quit in the middle of an essay and comes back to the same essay at the same place, in the text size the
    /// reader chose. The reader stands in a paragraph that is longer than a phone's screen, so no line starts in sight.
    func testAQuitKeepsThePlaceAndTheTextSize() {
        launch(.keeping)
        openEssay(.likelyStory)
        chooseTextSize(135)
        let words = app.webViews.staticTexts.matching(NSPredicate(format: "label CONTAINS 'until each drop seemed'")).firstMatch
        let paragraph = bringToTheMiddle(words, "the paragraph about the tent"), room = readable
        if !isPad { XCTAssertTrue(paragraph.minY < room.minY && paragraph.maxY > room.maxY, "the paragraph fills the screen, from \(paragraph.minY) to \(paragraph.maxY)") }
        guard let mark = whereTheReaderStands() else { return }
        let before = lineWidths()
        quitAndComeBack()
        pageShown(.likelyStory, within: Self.patienceAtStart)
        let size = growth(before, lineWidths())
        XCTAssertEqual(size, 1, accuracy: 0.02, "after the quit the letters are as large as the reader chose, not \(size) times that")
        standsWhereItStood(mark, "after the quit")
    }

    /// The owner's comment on build 11: a page moved up and down a little after it had opened. The app watches its own
    /// page on every frame for five seconds (AM_STEADY) and nothing of it may move by more than half a point.
    func testAPageHoldsStillAfterItOpens() throws {
        launch(.fresh, ["-uiTestingLateAddress", Self.site + "about/about.html"], environment: ["AM_STEADY": "5"])
        let tail = app.staticTexts.matching(NSPredicate(format: "identifier ENDSWITH '-tail' AND label CONTAINS 'STEADY {'")).firstMatch
        appears(tail, "the app's own measurement of the open page", within: 45)
        let text = tail.label.components(separatedBy: "\n").last { $0.contains("STEADY {") }?.components(separatedBy: "STEADY ").last ?? ""
        let read = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(text.utf8)) as? [String: Any], "the measurement cannot be read")
        XCTAssertGreaterThan(read["frames"] as? Int ?? 0, 120, "enough frames were read")
        let after = read["after"] as? [String: Any] ?? [:]
        for (key, name) in [("offset", "the page's place"), ("drawn", "the page as drawn"), ("webTop", "the page's top edge"),
                            ("page.head", "the page's heading"), ("page.text", "the page's first words")] {
            let v = try XCTUnwrap(after[key] as? [Any], "\(name) was not measured")
            let least = v.first as? Double ?? 0, most = v.count > 1 ? v[1] as? Double ?? .infinity : least
            XCTAssertLessThanOrEqual(most - least, 0.5, "\(name) moved by \(most - least) points with no finger on it")
        }
    }

    /// Every essay begins under the reader's bar, its title in sight. The site's pages of 23 December 2026 took the room
    /// for the bar away, and the first 108 points of each lay behind it. These two belong to the
    /// full run, since they take four minutes. In the gate the test above looks at one essay, and on every push
    /// layout-widths looks at every page in WebKit.
    func testEssaysBeginUnderTheBar() {
        launch()
        for essay in Essay.all.prefix(6) {
            openEssay(essay)
            XCTAssertGreaterThanOrEqual(roomOverTheTitle(essay.title), 0, "\(essay.title): the title begins behind the bar")
            leaveTheReader()
        }
    }

    /// The other essays, and the privacy policy by its row in Settings.
    func testTheOtherPagesBeginUnderTheBar() {
        launch()
        for essay in Essay.all.dropFirst(6) {
            openEssay(essay)
            XCTAssertGreaterThanOrEqual(roomOverTheTitle(essay.title), 0, "\(essay.title): the title begins behind the bar")
            leaveTheReader()
        }
        let list = openSettings(), row = buttons("Privacy policy").firstMatch
        bring(row, "Privacy policy in Settings", in: list)
        tap(row, "Privacy policy in Settings")
        articleShown("the privacy policy, its page")
        XCTAssertGreaterThanOrEqual(roomOverTheTitle("Privacy Policy"), 0, "the privacy policy: its title begins behind the bar")
    }

    /// How far under the bar's end the title of the open page begins. The title is the first of the page's words that
    /// belong to it; a long one stands there in several lines.
    private func roomOverTheTitle(_ title: String) -> CGFloat {
        func plain(_ s: String) -> String { String(s.lowercased().unicodeScalars.filter { CharacterSet.alphanumerics.contains($0) }) }
        var words: Seen?
        until("\(title): its title is on the page") {
            words = pageItems().filter { $0.type == .staticText && plain($0.label).count > 2 }.prefix(10)
                .first { plain(title).contains(plain($0.label)) || plain($0.label).contains(plain(title)) }
            return words != nil
        }
        guard let words else { return -1 }
        let bar = app.readerLogo.frame.maxY
        say("\(title): the bar ends at \(Int(bar)), the title begins at \(Int(words.frame.minY))")
        XCTAssertTrue(isInReach(app.readerLogo), "\(title): the bar stands over a page at its top")
        XCTAssertLessThan(words.frame.maxY, window.maxY, "\(title): the title is on the first screen")
        return words.frame.minY - bar
    }
}
