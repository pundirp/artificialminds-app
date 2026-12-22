import XCTest
@testable import AMCore

final class QuizSearchTests: XCTestCase {
    private func fixture() throws -> SearchIndex {
        try SearchIndex.decode(Data(#"""
        {"v":2,"pieces":[{"id":"c03-two-reports","t":"Human or Machine?","u":"quiz.html","k":"experiment",
          "h":[["Before","before"],["Conclusion","after"],["Later","more"]],
          "s":[["Introduction",-1],["Prompt",0],["Bahiya",1],["Tally",1],["Appendix",2]],
          "x":["","grid","after","after","more"]}]}
        """#.utf8))
    }

    func testOnlyRevealSectionDisappearsFromGlobalResults() throws {
        let source = try fixture()
        var index = source
        index.pages[0].omitQuizReveal()
        XCTAssertEqual(index.pages[0].headings.map(\.anchor), ["before", "more"])
        XCTAssertEqual(index.pages[0].sentences.map(\.text), ["Introduction", "Prompt", "Appendix"])
        XCTAssertEqual(index.pages[0].sentences.map(\.heading), [-1, 0, 1])
        XCTAssertEqual(SearchEngine(index: source).searchForReader("Bahiya").total, 1)
        let engine = SearchEngine(index: index)
        for pass in [SearchPass.typing, .paused, .entered] {
            XCTAssertEqual(engine.searchForReader("Bahiya", pass: pass).total, 0)
            XCTAssertEqual(engine.searchForReader("Conclusion", pass: pass).total, 0)
            XCTAssertEqual(engine.searchForReader("Prompt", pass: pass).total, 1)
        }
        XCTAssertEqual(engine.searchForReader("Appendix").groups.first?.hits.first?.line.fragment, "more")
        XCTAssertEqual(engine.searchForReader("\"Human or Machine?\"").total, 1)
    }

    func testOtherPagesAndLegacyScore() throws {
        var page = try fixture().pages[0]
        page.id = "another"
        let original = page
        page.omitQuizReveal()
        XCTAssertEqual(page, original)
        page.id = "c03-two-reports"
        page.kind = "essay"
        let essay = page
        page.omitQuizReveal()
        XCTAssertEqual(page, essay)
        page.kind = "experiment"
        page.headings = []
        page.sentences = Array(page.sentences.prefix(2))
        page.sentences[1].text = "Your score: 0 of 10where"
        page.omitQuizReveal()
        XCTAssertEqual(page.sentences.map(\.text), ["Introduction"])
    }
}
