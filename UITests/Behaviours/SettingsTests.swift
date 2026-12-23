import XCTest

final class SettingsTests: FingerCase {
    /// A larger text size chosen in Settings, from inside an article, makes the lines of the open page grow by as much.
    func testALargerTextSizeMakesTheLinesOfTheOpenArticleGrow() {
        launch()
        openEssay(.law)
        chooseTextSize(100)
        let before = lineWidths()
        chooseTextSize(135)
        let grown = growth(before, lineWidths())
        say("the lines grew by \(grown)")
        XCTAssertEqual(grown, 1.35, accuracy: 0.05, "the lines are 35 percent wider at 135 percent")
    }
}
