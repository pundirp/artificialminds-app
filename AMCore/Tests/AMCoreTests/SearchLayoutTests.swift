import XCTest
@testable import AMCore

/// The concordance layout of the website's search (search.js `put` and `marked`), as the app draws it.
final class SearchLayoutTests: XCTestCase {
    private func line(_ t: String, heading: Bool = false, chapter: String? = nil) -> SearchLine {
        SearchLine(text: t, isHeading: heading, isCard: false, chapter: chapter, chapterFragment: nil, fragment: "", headingID: nil)
    }
    private func hit(_ l: SearchLine, _ spans: [MatchSpan] = []) -> SearchHit { SearchHit(line: l, spans: spans) }

    func testChapterWrittenOncePerRun() {
        let rows = SearchLayout.rows([
            hit(line("One.", chapter: "I. Start")), hit(line("Two.", chapter: "I. Start")),
            hit(line("Three.", chapter: "II. Next")), hit(line("Four."))])
        XCTAssertEqual(rows.map(\.chapter), ["I. Start", nil, "II. Next", nil])
        XCTAssertEqual(rows.map(\.text), ["One.", "Two.", "Three.", "Four."])
    }

    func testMatchedChapterHeadingStandsAlone() {
        let head = hit(line("Thermostats", heading: true), [MatchSpan(start: 0, end: 10)])
        let rows = SearchLayout.rows([head, hit(line("A thermostat.", chapter: "Thermostats"))])
        XCTAssertEqual(rows.count, 2)
        XCTAssertTrue(rows[0].chapterIsHit)
        XCTAssertNil(rows[0].text)
        XCTAssertEqual(rows[0].spans, [MatchSpan(start: 0, end: 10)])
        // The line under it shares the run: no second chapter name.
        XCTAssertNil(rows[1].chapter)
    }

    func testLineThatIsItsChapterIsShownOnce() {
        let rows = SearchLayout.rows([hit(line("Start", chapter: "Start")), hit(line("start", chapter: "Start"))])
        XCTAssertEqual(rows.count, 1)
        XCTAssertNil(rows[0].text)
        XCTAssertFalse(rows[0].chapterIsHit)
    }

    func testLongSentenceIsCutAroundTheFirstMatch() {
        let words = (0..<120).map { "w\($0)" }.joined(separator: " ")   // 469 characters
        let target = words.range(of: "w50")!
        let start = words.distance(from: words.startIndex, to: target.lowerBound)
        let cut = SearchLayout.snippet(words, [MatchSpan(start: start, end: start + 3)])
        XCTAssertTrue(cut.text.hasPrefix("\u{2026}"))
        XCTAssertTrue(cut.text.hasSuffix("\u{2026}"))
        XCTAssertLessThanOrEqual(cut.text.unicodeScalars.count, 242)
        let s = Array(cut.text.unicodeScalars), m = cut.spans[0]
        XCTAssertEqual(String(String.UnicodeScalarView(s[m.start..<m.end])), "w50")
        // Short text is left alone.
        XCTAssertEqual(SearchLayout.snippet("short", [MatchSpan(start: 0, end: 5)]).text, "short")
    }

    func testRealResultsKeepEveryLine() throws {
        let rows = SearchLayout.rows(SearchParityTests.engine.search("toddler", pass: .entered).groups.first?.hits ?? [])
        XCTAssertFalse(rows.isEmpty)
        XCTAssertTrue(rows.allSatisfy { $0.text != nil || $0.chapter != nil })
    }
}
