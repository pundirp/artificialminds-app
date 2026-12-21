import XCTest
@testable import AMCore

final class ReaderSearchTests: XCTestCase {
    func testMapMatchesKeyboardPunctuationInTitlesAndChapters() {
        XCTAssertTrue(ReaderSearch.matches("Same Camera, New Lens LoRA Fine‑Tuning", query: "fine-tuning"))
        XCTAssertTrue(ReaderSearch.matches("Monday’s lesson is still there on Friday", query: "monday's lesson"))
        XCTAssertTrue(ReaderSearch.matches("What's really going on inside", query: "what’s really"))
        XCTAssertFalse(ReaderSearch.matches("Same Camera, New Lens LoRA Fine‑Tuning", query: "fine-turning"))
    }

    private func engine() throws -> SearchEngine {
        let json = #"""
        {"v":2,"stems":{},"pieces":[
          {"id":"story","t":"A Likely Story","u":"story.html","s":[["Readers pause.",-1,0,-1]]},
          {"id":"law","t":"Artificial Minds and the Law","u":"law.html","s":[["Read A Likely Story next.",-1,0,-1]]},
          {"id":"same","t":"An Exact Title","u":"same.html","s":[["An exact title appears here.",-1,0,-1]]}
        ]}
        """#
        return SearchEngine(index: try SearchIndex.decode(Data(json.utf8)))
    }

    func testQuotedTitleLeadsWithoutDroppingReferences() throws {
        let engine = try engine()
        for pass in [SearchPass.typing, .paused, .entered] {
            let result = engine.searchForReader("“a likely story”", pass: pass)
            XCTAssertEqual(result.groups.map(\.page.id), ["story", "law"])
            XCTAssertEqual(result.groups.last?.hits.first?.line.text, "Read A Likely Story next.")
            XCTAssertEqual(result.total, 2)
            XCTAssertEqual(result.noteLine, "")
        }
        let titleOnly = engine.searchForReader("\"Artificial Minds and the Law\"")
        XCTAssertEqual(titleOnly.groups.map(\.page.id), ["law"])
        XCTAssertEqual(titleOnly.total, 1)
        XCTAssertEqual(titleOnly.noteLine, "")
    }

    func testQuotedTitleWithExistingTextHitIsNotDuplicated() throws {
        let engine = try engine()
        let result = engine.searchForReader("\"An Exact Title\"")
        XCTAssertEqual(result.groups.map(\.page.id), ["same"])
        XCTAssertEqual(result.total, 1)
        XCTAssertEqual(result.groups.first?.hits.count, 1)
        for query in ["A Likely Story", "\"likely story\"", "\"A Likely Story\" next", "\"missing title\""] {
            XCTAssertEqual(engine.searchForReader(query), engine.search(query))
        }
    }
}
