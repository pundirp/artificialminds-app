import XCTest

final class ContinueReadingTests: FingerCase {
    /// The strip on Home follows the reader: an essay read for 20 seconds takes it, and a tap on it opens the essay where it
    /// was left. The reader leaves with the top of the page's room inside a picture, the river in the Law, and the next words
    /// start under it. In that state the app once lost the place: it came back with those words at the top, the height of the
    /// picture too far (150 points on an iPhone SE, 230 on an iPad). It does not cover an essay that was opened and not read.
    func testHomeOffersTheEssayLastReadWhereItWasLeft() {
        launch()
        let strip = app.buttons["continue-reading"].firstMatch
        appears(strip, "the strip on Home")
        XCTAssertFalse(strip.label.contains(Essay.law.title), "before reading, the strip offers something else: \(strip.label)")
        openEssay(.law)
        read(for: 20)
        let words = app.webViews.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'A river cannot speak for itself'")).firstMatch
        let river = app.webViews.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'A pen drawing of a river'")).firstMatch
        bring(words, "the words under the picture of the river")
        appears(river, "the picture of the river")
        readOn(until: words, isAbove: river.frame.height + 40, "the words under the picture of the river")
        // The app keeps the place by what stands 16 points under its bar, which is between 36 and 90 points down.
        let picture = atRest(river)
        XCTAssertTrue(picture.minY < 36 && picture.maxY > 130 && words.frame.minY > 130, "the picture lies over the line that the app keeps, at \(picture), the words at \(words.frame.minY)")
        guard let mark = whereTheReaderStands() else { return }
        sleep(2)                             // the place is written down every two seconds at most
        leaveTheReader()
        goTo("Home")
        appears(strip, "the strip on Home, after reading")
        XCTAssertTrue(strip.label.hasPrefix("Continue reading, " + Essay.law.title), "the strip names the essay just read, not: \(strip.label)")
        tap(strip, "the strip")
        pageShown(.law)
        standsWhereItStood(mark, "the essay opened from the strip")
    }
}
