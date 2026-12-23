import XCTest

final class SettingsTests: FingerCase {
    /// A larger text size chosen in Settings, from inside an article, makes the lines of the open page grow by as much.
    func testALargerTextSizeMakesTheLinesOfTheOpenArticleGrow() {
        launch()
        openEssay(.law)
        choose(100)
        let before = lineWidths()
        choose(135)
        let after = lineWidths()
        let grown = before.compactMap { words, width in after[words].map { $0 / width } }.sorted()
        XCTAssertGreaterThanOrEqual(grown.count, 5, "enough short lines to compare")
        let middle = Double(grown[grown.count / 2])
        say("\(grown.count) lines, the middle one grew by \(middle)")
        XCTAssertEqual(middle, 1.35, accuracy: 0.05, "the lines are 35 percent wider at 135 percent")
    }

    private func choose(_ percent: Int) {
        let list = openSettings(), size = app.buttons["size-\(percent)"].firstMatch, what = "the text size \(percent) percent"
        bring(size, what, in: list)
        tap(size, what)
        until("\(what) is marked as chosen") { size.isSelected }
        closeSettings()
        settledLook(pagePart)
    }

    /// The width of the page's short lines by their words: it grows with the size of the letters.
    private func lineWidths() -> [String: CGFloat] {
        let short = pageItems().filter { $0.type == .staticText && (4...30).contains($0.label.count) && $0.frame.width > 8 && $0.frame.height < 50 }
        let times = Dictionary(short.map { ($0.label, 1) }, uniquingKeysWith: +)
        return Dictionary(short.filter { times[$0.label] == 1 }.map { ($0.label, $0.frame.width) }, uniquingKeysWith: { a, _ in a })
    }
}
