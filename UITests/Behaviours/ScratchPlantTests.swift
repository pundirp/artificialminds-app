import XCTest

/// SCRATCH, taken back next: each must fail.
final class ScratchPlantTests: FingerCase {
    func testPlantTheTextSizeIsLost() {
        launch(.keeping)
        openEssay(.likelyStory)
        chooseTextSize(135)
        let words = app.webViews.staticTexts.matching(NSPredicate(format: "label CONTAINS 'until each drop seemed'")).firstMatch
        let paragraph = bringToTheMiddle(words, "the paragraph about the tent"), room = readable
        if !isPad { XCTAssertTrue(paragraph.minY < room.minY && paragraph.maxY > room.maxY, "the paragraph fills the screen, from \(paragraph.minY) to \(paragraph.maxY)") }
        guard let mark = whereTheReaderStands() else { return }
        let before = lineWidths()
        quitAndComeBack(["-textStep", "1"])
        pageShown(.likelyStory)
        let size = growth(before, lineWidths())
        XCTAssertEqual(size, 1, accuracy: 0.02, "after the quit the letters are as large as the reader chose, not \(size) times that")
        standsWhereItStood(mark, "after the quit")
    }

    func testPlantThePlaceIsLost() {
        launch(.keeping)
        openEssay(.likelyStory)
        chooseTextSize(135)
        let words = app.webViews.staticTexts.matching(NSPredicate(format: "label CONTAINS 'until each drop seemed'")).firstMatch
        let paragraph = bringToTheMiddle(words, "the paragraph about the tent"), room = readable
        if !isPad { XCTAssertTrue(paragraph.minY < room.minY && paragraph.maxY > room.maxY, "the paragraph fills the screen, from \(paragraph.minY) to \(paragraph.maxY)") }
        guard let mark = whereTheReaderStands() else { return }
        let before = lineWidths()
        quitAndComeBack(["-uiTestingFreshFolder"])
        pageShown(.likelyStory)
        let size = growth(before, lineWidths())
        XCTAssertEqual(size, 1, accuracy: 0.02, "after the quit the letters are as large as the reader chose, not \(size) times that")
        standsWhereItStood(mark, "after the quit")
    }

    func testPlantAnotherEssayOpens() {
        launch()
        openEssay(.toddler)
        XCTAssertTrue(isPage(.toddler), "the right page is known")
        pageShown(.finch)
    }
}
