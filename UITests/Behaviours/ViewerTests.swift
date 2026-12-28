import XCTest

/// One picture on the whole screen: its note, saving it, and what a picture that cannot be read shows. The Gallery's list, the swipe,
/// the zoom and the line with its grip are in GalleryTests.
final class ViewerTests: FingerCase {
    /// The longest note under a wide picture, a tall picture's, and one of a square kind can be read whole over the title. The picture,
    /// the title, the arrows, the count and Close stay, nothing lies on the picture, and the title stands on the column's edge. The note
    /// is the picture's own, and an arrow pressed with it open goes on to the next picture without it. A picture without a note offers none.
    func testTheNoteOpensWholeOverTheArrows() {
        launch(.fresh, [Self.namedPictures])
        guard let _ = openAPicture() else { return }
        let close = any("viewer-close").frame
        goToPicture(1)                       // Eight Hundred Years on One Stone, with no arrow back
        openTheNote()
        showsWholeLines("picture 1")
        // Empty, All Three; The Black Meridian; Warm Room
        for (number, words) in [(9, "Three bottles"), (47, "The sun drawn as a tall black slit"), (54, "An empty grey room")] {
            goToPicture(number)
            let before = shownPicture(), title = any("viewer-title").frame, row = frames(of: "picture \(number)")
            XCTAssertEqual(any("viewer-close").frame, close, "Close stands in one place, also over picture \(number)")
            openTheNote()
            XCTAssertTrue(any("viewer-note").label.hasPrefix(words), "the note of picture \(number) is its own: \(any("viewer-note").label.prefix(50))")
            showsWholeLines("picture \(number)")
            readTheNoteToItsEnd("picture \(number)")
            XCTAssertEqual(shownPicture(), before, "picture \(number) stays where it is, and as large, when its note opens")
            XCTAssertEqual(any("viewer-title").frame, title, "and so does its title")
            XCTAssertEqual(frames(of: "picture \(number) with its note"), row, "the arrows and the count stay where they were")
            tap(any("viewer-about"), "the i")
            goes(any("viewer-note"), "the note, after a second tap on the i")
            XCTAssertEqual(shownPicture(), before, "picture \(number) stays where it is when its note closes")
        }
        openTheNote()
        tap(arrow("Next"), "the arrow to the next picture, with the note open")
        until("the arrow goes on with the note open") { placeInCollection() == 55 }
        goes(any("viewer-note"), "the note of the picture before, once the next one shows")
        for number in [25, 28] {             // The Twelve Wells; Night, Wearing Jasmine
            goToPicture(number)
            frames(of: "picture \(number)")
            XCTAssertFalse(any("viewer-about").exists || any("viewer-note").exists, "picture \(number) has no note and offers none")
        }
        launch(.fresh, [Self.namedPictures], textSize: "AccessibilityXXXL")
        guard let _ = openAPicture() else { return }
        goToPicture(9)
        let high = any("viewer-title").frame.minY
        openTheNote()
        XCTAssertLessThanOrEqual(any("viewer-title").frame.maxX, window.maxX - 11, "the largest title stays on the screen")
        XCTAssertLessThan(any("viewer-note").frame.minY, arrow("Next").frame.minY - 60, "the i brings the note into sight")
        readTheNoteToItsEnd("at the largest text")
        apart("at the largest text")
        // The words alone scroll under the picture there. A finger that brings them back to their top closes nothing.
        let end = Date().addingTimeInterval(30)
        repeat { drag(0.25 * window.height, from: CGPoint(x: window.midX, y: arrow("Next").frame.minY - 0.35 * window.height)) }
        while any("viewer-close").exists && any("viewer-title").frame.minY < high - 1 && Date() < end
        XCTAssertTrue(any("viewer-close").exists, "a finger that scrolls the words back to their top closes nothing")
        XCTAssertEqual(atRest(any("viewer-title")).minY, high, accuracy: 1, "and the title is at its place again")
    }

    /// The widest picture, a square one, the tallest one, one with a long note and one with none have their middle on one line, halfway
    /// between the close button's bar and the title's row. Each has the whole width, or all the height that its own words leave. A
    /// note opens under its picture and closes, and the picture stays where it is, to the point. The model's name on a picture is
    /// tiny. A swipe with a note open brings the next picture on the same line, with its note closed, and nothing jumps.
    func testEveryPictureHasItsMiddleOnOneLine() {
        launch(.fresh, [Self.namedPictures])
        guard let _ = openAPicture() else { return }
        for number in [94, 1, 44, 65, 28] {  // The Bay Was Once a Tree; Eight Hundred Years on One Stone; Two Kinds of Air; What the Mirror Sees; no note
            goToPicture(number)
            let picture = shownPicture(), row = inFront(buttons("More")).frame, top = any("viewer-close").frame.maxY + 6
            let middle = (top + row.minY) / 2, whole = 2 * viewerMiddle - 24
            say("picture \(number): \(picture), the middle of its room \(middle), the whole width \(whole)")
            XCTAssertEqual(picture.midY, middle, accuracy: 1, "picture \(number) has its middle on the page's line")
            XCTAssertEqual(picture.midX, viewerMiddle, accuracy: 1, "picture \(number) stands in the middle from side to side")
            // "Astra 6.3" stands on still water: 29 points of it at the size of 5.25, and 54 at 10.5.
            if number == 44 { XCTAssertEqual(nameOn(picture), 29, accuracy: 4, "the name on the picture is half as large as it was") }
            guard any("viewer-about").exists else {
                XCTAssertTrue(picture.width > whole - 1 || picture.height > row.minY - top - 40, "picture \(number), with no note, is as large as the page allows")
                continue
            }
            openTheNote()
            let note = any("viewer-note").frame, title = any("viewer-title").frame, room = title.minY - picture.maxY
            say("picture \(number): its note is \(note.height) high and has \(room)")
            XCTAssertEqual(shownPicture(), picture, "picture \(number) stays where it is when its note opens")
            XCTAssertGreaterThanOrEqual(note.minY, picture.maxY, "the note of picture \(number) lies under the picture")
            XCTAssertGreaterThan(room, min(note.height, 40), "two lines of the note of picture \(number) are in sight, or all of it")
            XCTAssertTrue(picture.width > whole - 1 || room - note.height < 16, "picture \(number) is as large as its words allow")
            readTheNoteToItsEnd("picture \(number)")
            tap(any("viewer-about"), "the i")
            goes(any("viewer-note"), "the note, after a second tap on the i")
            XCTAssertEqual(shownPicture(), picture, "picture \(number) stays where it is when its note closes")
        }
        goToPicture(1)
        openTheNote()
        let first = shownPicture(), row = inFront(buttons("More")).frame, bar = any("viewer-close").frame.maxY + 6
        let film = watching(after: 1.5) { swipe(toNext: true, across: first) }
        until("a swipe with the note open goes on to picture 2") { placeInCollection() == 2 }
        let next = shownPicture(), over = CGRect(x: window.minX, y: bar, width: window.width, height: min(first.minY, next.minY) - bar - 2)
        XCTAssertFalse(any("viewer-note").exists, "the note stays with its picture")
        XCTAssertEqual(next.midY, first.midY, accuracy: 1, "the next picture has its middle on the same line")
        XCTAssertEqual(inFront(buttons("More")).frame, row, "the title's row stays")
        let dark = film.map { shot in look(over, in: shot).px.filter { $0 < 200 }.count }
        say("a swipe with the note open: \(film.count) pictures of it, dark places over the pictures \(dark.max() ?? -1), from \(first) to \(next)")
        XCTAssertGreaterThan(film.count, 3, "the swipe is on film")
        XCTAssertEqual(dark.max(), 0, "nothing jumps into the empty room over the pictures")
    }

    /// How wide the model's name is on a picture whose lower right corner is of one shade, in points. It ends 12 points from the side.
    private func nameOn(_ picture: CGRect) -> CGFloat {
        let room = CGSize(width: 76, height: 15)
        let corner = CGRect(x: picture.maxX - room.width - 11, y: picture.maxY - room.height - 9, width: room.width, height: room.height).integral
        let rows = points(corner, in: XCUIScreen.main.screenshot().image), shades = rows.flatMap { $0 }.sorted()
        let ground = shades.isEmpty ? 0 : Int(shades[shades.count / 2])
        let ink = rows.compactMap { row in row.firstIndex { abs(Int($0) - ground) > 16 } }.min()
        let wide = ink.map { corner.width - CGFloat($0) } ?? 0
        say("the name on the picture is \(wide) points wide")
        return wide
    }

    /// The same with the device on its side, where a phone has the note in a column beside the picture, at the usual text and the largest.
    func testTheNoteOpensWholeOnItsSide() {
        for size in ["L", "AccessibilityXXXL"] {
            launch(.fresh, [Self.namedPictures], textSize: size)
            guard let _ = openAPicture() else { return }
            goToPicture(47)
            turn(.landscapeLeft)
            openTheNote()
            apart("on its side at \(size)")
            if size == "L" { XCTAssertFalse(shownPicture().intersects(inFront(buttons("More")).frame), "the dots are not on the picture") }
            readTheNoteToItsEnd("on its side at \(size)")
            turn(.portrait)
        }
    }

    private func goToPicture(_ number: Int, line at: UInt = #line) {
        // Near the grip a press is one on the grip. So first to the other half of the line.
        let line = gripLine(), aside = number < 50 ? 85 : 15
        pressLine(line, at: aside)
        until("a press on the line goes to picture \(aside)", line: at) { placeInCollection() == aside }
        pressLine(line, at: number)
        until("a press on the line goes to picture \(number)", line: at) { placeInCollection() == number }
        settledLook(window, most: 2)
        XCTAssertFalse(any("picture-failed").exists, "picture \(number) says that it did not come", line: at)
    }

    /// Where the picture on show stands: its neighbours wait beside the screen.
    private func shownPicture() -> CGRect {
        everything().filter { $0.id.hasPrefix("viewer-picture-") && $0.frame.width > 10 && window.contains(CGPoint(x: $0.middle.x, y: window.midY)) }.first?.frame ?? .null
    }

    private func openTheNote() {
        tap(any("viewer-about"), "the i")
        appears(any("viewer-note"), "the note")
        XCTAssertEqual(atRest(any("viewer-note")).minX, any("viewer-title").frame.minX, accuracy: 1, "the note starts where the title does")
    }

    /// All of the note shows where it fits between the picture and the title. Of a longer one whole lines show, and never a part of one.
    private func showsWholeLines(_ what: String, line at: UInt = #line) {
        let note = any("viewer-note").frame, part = atRest(app.scrollViews.containing(.any, identifier: "viewer-note").firstMatch)
        let room = any("viewer-title").frame.minY - shownPicture().maxY, line = (note.height + 4) / ((note.height + 4) / 26).rounded(), lines = (part.height + 4) / line
        say("\(what): its note is \(note.height) high, \(part.height) of it show, \(lines) lines, between picture and title are \(room)")
        if note.height <= room - 3 { XCTAssertGreaterThan(part.height, note.height - 0.6, "\(what): the note fits between the picture and the title, and all of it shows", line: at) }
        XCTAssertEqual(lines, lines.rounded(), accuracy: 0.1, "\(what): the note ends on a whole line", line: at)
    }

    /// The arrows at the foot of the screen with the count between them, the title under the picture at the column's left edge and the dots at
    /// its right. Returns the places of the arrows and the count.
    @discardableResult
    private func frames(of what: String, line: UInt = #line) -> [CGRect] {
        let w = window, picture = shownPicture(), title = any("viewer-title").frame, dots = inFront(buttons("More")).frame
        let left = arrow("Previous").frame, right = arrow("Next").frame, count = pictureCount.frame, middle = viewerMiddle, column = min(2 * middle - 24, 640)
        say("\(what): picture \(picture), title \(title), dots \(dots), arrows \(left) \(right), count \(count)")
        for f in [left, right] {
            XCTAssertTrue(f.maxY <= w.maxY && f.maxY > w.maxY - 60, "\(what): an arrow stands at the foot of the screen", line: line)
            XCTAssertGreaterThanOrEqual(min(f.width, f.height), 43.5, "\(what): an arrow is a finger's size", line: line)
        }
        XCTAssertEqual(count.midX, middle, accuracy: 2, "\(what): the count stands in the middle", line: line)
        XCTAssertEqual(count.midY, left.midY, accuracy: 6, "\(what): the count stands on the arrows' line", line: line)
        XCTAssertEqual(left.minX, middle - column / 2, accuracy: 1, "\(what): the arrow back at the column's left edge", line: line)
        XCTAssertEqual(title.minX, left.minX, accuracy: 1, "\(what): the title at the column's left edge", line: line)
        XCTAssertEqual(dots.maxX, right.maxX, accuracy: 1, "\(what): the dots at the column's right edge", line: line)
        XCTAssertGreaterThanOrEqual(title.minY, picture.maxY - 0.5, "\(what): the title stands under the picture", line: line)
        XCTAssertFalse(picture.intersects(dots), "\(what): the dots are not on the picture", line: line)
        return [left, right, count]
    }

    private func apart(_ what: String, line: UInt = #line) {
        let count = pictureCount.frame
        for way in ["Previous", "Next"] { XCTAssertFalse(arrow(way).frame.intersects(count), "\(what): the count is clear of the arrow \(way)", line: line) }
    }

    /// The note's last line shows, at once or after a finger has scrolled to it, over the title that stands under it, or over the arrows
    /// where title and note scroll together. The arrows stay.
    private func readTheNoteToItsEnd(_ what: String, line: UInt = #line) {
        let note = any("viewer-note"), title = any("viewer-title").frame, row = arrow("Next").frame.minY, tall = note.frame.height
        let foot = title.minY > note.frame.minY ? title.minY : row, end = Date().addingTimeInterval(40)
        while note.frame.maxY > foot, Date() < end {
            // From its last lines in sight: what has scrolled away lies under the picture, and right over the arrows a finger takes the grip.
            drag(-0.35 * window.height, from: CGPoint(x: note.frame.midX, y: foot - 44), hold: 0.3)
        }
        say("\(what): the note ends at \(note.frame.maxY), its room at \(foot), the arrows begin at \(row)")
        XCTAssertLessThanOrEqual(note.frame.maxY, foot, "\(what): the note's last line shows", line: line)
        XCTAssertEqual(note.frame.height, tall, accuracy: 0.5, "\(what): the note is laid out whole", line: line)
        XCTAssertEqual(arrow("Next").frame.minY, row, accuracy: 0.5, "\(what): the arrows stay", line: line)
    }

    /// Save to Photos says that it saved, asks before it saves the same picture again, and says so when the system refuses.
    func testSavingSaysWhatItDid() throws {
        let site = ["-uiTestingSiteAt", try madeUpSite("AM_KEEP_PORT")]
        func save() {
            tap(inFront(buttons("More")), "More")
            tap(app.buttons["Save to Photos"].firstMatch, "Save to Photos")
        }
        forgetTheAnswerAboutPhotos()
        launch(.fresh, site + [Self.namedPictures])
        guard let _ = openAPicture() else { return }
        save()
        XCTAssertTrue(allowIfTheSystemAsks(within: 10), "the system asks whether the app may add to the library")
        let said = any("viewer-status"), again = app.alerts.buttons["Save again"].firstMatch
        appears(said, "the words that the picture was saved", within: 12)
        XCTAssertEqual(said.label, "Saved to Photos")
        goes(said, "the words, after a while", within: 12)
        save()
        appears(again, "the app's question before a second copy")
        tap(app.alerts.buttons["Cancel"].firstMatch, "Cancel")
        goes(again, "the question, after Cancel")

        forgetTheAnswerAboutPhotos()
        launch(.fresh, site + [Self.namedPictures])
        guard let _ = openAPicture() else { return }
        save()
        if isThere(again, within: 3) { tap(again, "Save again") }
        XCTAssertTrue(allowIfTheSystemAsks(within: 10, answer: "Don\u{2019}t Allow"), "the system asks once more")
        let refused = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Photos access is off'")).firstMatch
        appears(refused, "the words that nothing was saved")
    }

    /// A picture whose file is no picture says so in its place in the collection, before and after its viewer was open, and the
    /// one beside it shows.
    func testAPictureThatCannotBeReadSaysSo() throws {
        launch(.fresh, ["-uiTestingFirstLaunch", "-uiTestingSiteAt", try madeUpSite("AM_BAD_GALLERY_PORT"), Self.namedPictures])
        goTo("Gallery")
        let bad = app.buttons["Eight Hundred Years on One Stone"].firstMatch, good = app.buttons["gallery-loaded-where-the-music-sits"].firstMatch
        bring(bad, "the picture that cannot be read")
        until("its place says that it did not load", within: 15) { bad.value as? String == "This did not load." }
        tap(bad, "the picture that cannot be read")
        appears(any("viewer-close"), "the viewer")
        tap(arrow("Next"), "the arrow to the next picture")
        until("the next picture") { placeInCollection() == 2 }
        tap(arrow("Previous"), "the arrow back")
        until("the first picture again") { placeInCollection() == 1 }
        closeThePicture()
        until("its place still says so", within: 15) { bad.value as? String == "This did not load." }
        appears(good, "the picture beside it, drawn")
        XCTAssertFalse(app.buttons["gallery-loaded-eight-hundred-years-on-one-stone"].firstMatch.exists, "the bad one never counts as drawn")
    }

    /// Today's picture stands whole in the middle of its room, also with an iPad on its side. One quiet line on the first screen opens the
    /// introduction and closes it, at the usual text and the largest.
    func testTodaysPictureAndTheIntroduction() {
        for size in ["L", "AccessibilityXXXL"] {
            launch(textSize: size)
            goTo("Gallery")
            let today = app.buttons["gallery-today"].firstMatch, fold = app.buttons.matching(NSPredicate(format: "label CONTAINS 'About Still Point'")).firstMatch
            appears(today, "today's picture")
            appears(fold, "the line About Still Point")
            let line = atRest(fold), room = readable
            say("\(size): today's picture \(today.frame), the line \(line) in \(room)")
            XCTAssertTrue(line.maxY <= room.maxY && line.maxX <= window.maxX && isInReach(fold), "\(size): the line can be tapped with no scroll")
            if size == "L", isPad {
                XCTAssertEqual(today.frame.midX, window.midX, accuracy: 2, "today's picture stands in the middle")
                XCTAssertLessThan(today.frame.maxY, window.maxY, "today's picture shows whole")
                turn(.landscapeLeft)
                goTo("Gallery")
                // On its side an iPad can show the tabs beside the page: the middle is that of the room beside them.
                XCTAssertEqual(atRest(today).midX, fold.frame.midX, accuracy: 2, "and so it does on its side")
                turn(.portrait)
            }
            todaysPictureIsDrawn(size)
            bring(fold, "the line About Still Point, over today's picture")
            let first = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH[c] 'A Catalogue of Ninety-Nine Works'")).firstMatch
            let last = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'The goal is stillness.'")).firstMatch
            XCTAssertFalse(last.exists, "\(size): the introduction is closed at first")
            tap(fold, "the line About Still Point")
            appears(first, "\(size): the introduction, after a tap on the line")
            for words in ["\u{201C}At the still point", "T. S. Eliot", "The pictures in Still Point Gallery"] {
                XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", words)).firstMatch.exists, "\(size): the introduction has '\(words)'")
            }
            XCTAssertTrue(last.label.hasSuffix("stay with the pictures that hold you."), "\(size): the introduction is whole")
            let f = bring(last, "\(size): the introduction's last words")
            XCTAssertTrue(f.minX >= 0 && f.maxX <= window.maxX, "\(size): the introduction stays between the screen's sides")
            bring(fold, "the line About Still Point, further up")
            tap(fold, "the line About Still Point")
            goes(last, "\(size): the introduction, after a second tap on the line")
        }
    }

    /// The picture has come, with no connection too, and stands on the glass. Another one comes each day, and some are nearly white. So
    /// nothing is asked of how dark it is: its place while it waits, or when nothing came, has one shade from edge to edge, and each of the
    /// 99 has 47 shades of grey or more in its first 250 points (28 December 2026, on a phone's width).
    private func todaysPictureIsDrawn(_ size: String) {
        let place = any("app-trace-today")
        until("\(size): today's picture has come, and not '\(place.label)'") { place.label == "loaded" }
        // At the largest text it begins at the screen's foot. A drag can glide on, so each one starts from where the picture is by then.
        var f = atRest(place), room = readable, seen = f.intersection(room)
        let need = min(250, f.height - 1)
        for _ in 0..<10 where seen.isNull || seen.height < need {
            let gap = f.midY > room.midY ? min(room.height * 0.5, max(40, f.maxY - room.maxY + 14)) : -min(room.height * 0.5, max(40, room.minY - f.minY + 14))
            drag(-gap, speed: 400, hold: 0.5)
            (f, room) = (atRest(place), readable)
            seen = f.intersection(room)
        }
        guard !seen.isNull, seen.height >= need else { return XCTFail("\(size): today's picture does not come into sight: \(f) in \(room)") }
        let shades = Set(look(seen.insetBy(dx: 3, dy: 3)).px).count
        say("\(size): today's picture has \(shades) shades in \(seen)")
        XCTAssertGreaterThan(shades, 20, "\(size): today's picture is drawn, and its place is not one flat shade")
    }
}
