import XCTest
@testable import AMCore

/// Step 6, S4-ipads-02: "machine" shows 137 results while typing and 126 after Return. The cause, pinned: the website's
/// rule 4, ported as it is. While a word is being typed (and after the 400 ms pause) it also stands for the longer
/// words it begins ("machinery", "Machinehood"); after Return it is a whole word (with its own forms, "machines").
/// Every line the typing count has and the Return count lacks holds such a longer word and no form of the word itself.
/// The two counts cannot agree without changing that rule on the website and in the app together: 30 of the website's
/// 446 test queries count differently after the pause and after Return ("water" 85 and 33, "the" 56 and 3570).
final class SearchCountPassesTests: XCTestCase {
    static let engine = SearchEngine(index: try! SearchIndex.decode(Fixture.data("search-index.json")))

    private func lines(_ r: SearchResults) -> Set<String> {
        Set(r.groups.flatMap { g in g.hits.map { g.page.url.absoluteString + "|" + $0.line.text } })
    }

    func testMachineCountsAndWhy() {
        let e = Self.engine
        let typing = e.search("machine", pass: .typing), paused = e.search("machine", pass: .paused)
        let entered = e.search("machine", pass: .entered)
        XCTAssertEqual(typing.total, 137)
        XCTAssertEqual(paused.total, 137, "the pause keeps the typing pass's words")
        XCTAssertEqual(entered.total, 126)
        let extra = lines(typing).subtracting(lines(entered))
        XCTAssertEqual(extra.count, 11)
        XCTAssertTrue(lines(entered).isSubset(of: lines(typing)), "Return only takes the longer words away")
        for l in extra {
            let words = l.lowercased().split(whereSeparator: { !$0.isLetter }).map(String.init)
            XCTAssertTrue(words.contains { $0.hasPrefix("machine") && $0 != "machine" && $0 != "machines" }, "a longer word: \(l)")
            XCTAssertFalse(words.contains { $0 == "machine" || $0 == "machines" }, "no form of the word itself: \(l)")
        }
    }
}
