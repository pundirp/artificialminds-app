import XCTest

final class ContinueReadingTests: FingerCase {
    /// The strip on Home follows the reader: an essay read for 20 seconds takes it, and a tap on it opens the essay at the
    /// line that was left.
    func testHomeOffersTheEssayLastReadAtTheLineLeft() {
        launch()
        let strip = app.buttons["continue-reading"].firstMatch
        appears(strip, "the strip on Home")
        XCTAssertFalse(strip.label.contains(Essay.likelyStory.title), "before reading, the strip offers something else: \(strip.label)")
        openEssay(.likelyStory)
        read(for: 22)
        guard let line = lineBeingRead() else { return }
        sleep(2)                             // the place is written down every two seconds at most
        leaveTheReader()
        goTo("Home")
        appears(strip, "the strip on Home, after reading")
        XCTAssertEqual(strip.label, "Continue reading, " + Essay.likelyStory.title, "the strip names the essay just read")
        tap(strip, "the strip")
        pageShown(.likelyStory)
        until("the line that was left, '\(line.label.prefix(40))', is on the screen again") { pageWordsInSight().contains { $0.label == line.label } }
    }
}
