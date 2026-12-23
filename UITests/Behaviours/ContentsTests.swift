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
}
