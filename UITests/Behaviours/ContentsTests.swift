import XCTest

final class ContentsTests: FingerCase {
    /// A tap on a chapter in Contents sets the chapter's heading under the bar, and Contents marks that chapter.
    func testAChapterLandsUnderTheBarAndIsMarked() {
        launch()
        openEssay(.law)
        let chapter = "Outside the United States"
        goToChapter("sec3")
        let bar = readable.minY, middle = window.midY
        var at: [CGRect] = []
        until("the heading '\(chapter)' stands between the bar and the middle of the screen, seen at \(at)") {
            at = pageItems().filter { $0.type == .staticText && $0.label == chapter && $0.frame.height > 4 }.map(\.frame)
            return at.contains { $0.minY >= bar - 2 && $0.midY < middle }
        }
        let row = openContents().buttons["contents-sec3"].firstMatch
        until("Contents marks the chapter '\(chapter)'") { row.exists && row.isSelected }
    }

    /// Duet's third walk, N4: a row of an article's own list of contents stayed underlined after a finger had scrolled over
    /// it, as if it had been chosen. In an experiment it stayed red as well.
    func testAFingerThatScrollsOverARowLeavesNoMark() {
        launch()
        openEssay(.toddler)
        let article = inkAfterAFinger(over: "45 million words against")
        XCTAssertEqual(article.after, article.before, accuracy: 0.02, "the article's row looks as it did before the finger scrolled over it")
        leaveTheReader()
        openExperiment("stitched-movie")
        let experiment = inkAfterAFinger(over: "A change in plain sight")
        XCTAssertEqual(experiment.after, experiment.before, accuracy: 0.02, "the experiment's row looks as it did before the finger scrolled over it")
    }

    /// How much of a row's box is not paper, before a finger lands on the row and scrolls the page, and after.
    private func inkAfterAFinger(over words: String) -> (before: Double, after: Double) {
        let row = app.webViews.links.matching(NSPredicate(format: "label CONTAINS %@", words)).firstMatch, what = "the row '\(words)'"
        let stood = bringToTheMiddle(row, what), room = readable
        let before = settledLook(stood)
        drag(-0.2 * room.height, from: CGPoint(x: stood.midX, y: stood.midY), speed: 400, hold: 0.5)
        let now = atRest(row)
        XCTAssertLessThan(now.midY, stood.midY - 20, "\(what): the finger on it scrolled the page")
        XCTAssertTrue(readable.contains(now), "\(what) is still in sight, at \(now)")
        let after = settledLook(now)
        say("\(what): ink \(before.ink) before, \(after.ink) after")
        return (before.ink, after.ink)
    }
}
