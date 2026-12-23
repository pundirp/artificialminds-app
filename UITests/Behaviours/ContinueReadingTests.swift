import XCTest

final class ContinueReadingTests: FingerCase {
    /// The strip on Home follows the reader: an essay read for 20 seconds takes it, and a tap on it opens the essay where it
    /// was left. The reader leaves it at the eight portraits, which fill a phone's screen, so the place is no line of the
    /// text: coming back to a picture is where the place was once lost.
    func testHomeOffersTheEssayLastReadWhereItWasLeft() {
        launch()
        let strip = app.buttons["continue-reading"].firstMatch
        appears(strip, "the strip on Home")
        XCTAssertFalse(strip.label.contains(Essay.finch.title), "before reading, the strip offers something else: \(strip.label)")
        openEssay(.finch)
        read(for: 20)
        readOn(until: app.webViews.staticTexts["The gardener"].firstMatch, isAbove: window.midY, "the fourth of the eight portraits")
        if !isPad {
            let room = readable, first = app.webViews.staticTexts["The valet"].firstMatch.frame, 
                last = app.webViews.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Miss Finch, the dead'")).firstMatch.frame
            XCTAssertTrue(first.maxY < room.minY && last.maxY > room.maxY - 60, "the portraits fill the screen, from \(first.minY) to \(last.maxY)")
        }
        guard let mark = whereTheReaderStands() else { return }
        sleep(2)                             // the place is written down every two seconds at most
        leaveTheReader()
        goTo("Home")
        appears(strip, "the strip on Home, after reading")
        XCTAssertTrue(strip.label.hasPrefix("Continue reading, " + Essay.finch.title), "the strip names the essay just read, not: \(strip.label)")
        tap(strip, "the strip")
        pageShown(.finch)
        standsWhereItStood(mark, "the essay opened from the strip")
    }
}
