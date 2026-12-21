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

    func testCombiningMarksInPastedQueries() throws {
        let json = #"""
        {"v":2,"stems":{},"pieces":[
          {"id":"test","t":"A séance","u":"test.html","s":[["Jürgen visits cafés.",-1,0,-1]]}
        ]}
        """#
        let engine = SearchEngine(index: try SearchIndex.decode(Data(json.utf8)))
        for pass in [SearchPass.typing, .paused, .entered] {
            for word in ["Jürgen", "cafés", "\"A séance\""] {
                let composed = engine.searchForReader(word, pass: pass)
                let pasted = engine.searchForReader(word.decomposedStringWithCanonicalMapping, pass: pass)
                XCTAssertGreaterThan(composed.total, 0)
                XCTAssertEqual(pasted, composed)
            }
        }
        let hit = try XCTUnwrap(engine.searchForReader("Ju\u{0308}rgen").groups.first?.hits.first)
        XCTAssertEqual(hit.line.text, "Jürgen visits cafés.")
        XCTAssertEqual(hit.spans.first, MatchSpan(start: 0, end: 6))
    }

    func testUpdatedCatalogWithDecomposedTextKeepsOriginalLinks() throws {
        let json = #"""
        {"v":2,"stems":{},"pieces":[
          {"id":"test","t":"A se\u0301ance","u":"test.html","s":[["Ju\u0308rgen visits Sa\u0303o Paulo.",-1,2,-1]]}
        ]}
        """#
        let engine = SearchEngine(index: try SearchIndex.decode(Data(json.utf8)))
        for pass in [SearchPass.typing, .paused, .entered] {
            for word in ["Jürgen", "São"] {
                let raw = word.decomposedStringWithCanonicalMapping
                let baseline = engine.search(raw, pass: pass)
                XCTAssertEqual(baseline.total, 1)
                XCTAssertEqual(engine.searchForReader(word, pass: pass), baseline)
                XCTAssertEqual(engine.searchForReader(raw, pass: pass), baseline)
                XCTAssertEqual(baseline.groups.first?.hits.first?.line.fragment, ":~:text=Ju%CC%88rgen%20visits")
            }
            let title = engine.searchForReader("\"A séance\"", pass: pass)
            XCTAssertEqual(title.groups.first?.page.id, "test")
            XCTAssertEqual(title.groups.first?.titleSpans.first?.end, 9)
        }
    }

    func testMixedSourcePreservesEveryOccurrenceAndScalarOffset() throws {
        let json = #"""
        {"v":2,"stems":{},"pieces":[
          {"id":"first","t":"First","u":"a.html","s":[["Jürgen begins.",-1,0,-1]]},
          {"id":"second","t":"Second","u":"b.html","s":[["Ju\u0308rgen stays.",-1,0,-1]]},
          {"id":"both","t":"Both","u":"c.html","s":[["Jürgen and Ju\u0308rgen.",-1,0,-1]]}
        ]}
        """#
        let engine = SearchEngine(index: try SearchIndex.decode(Data(json.utf8)))
        for pass in [SearchPass.typing, .paused, .entered] {
            let result = engine.searchForReader("Jürgen", pass: pass)
            XCTAssertEqual(result, engine.searchForReader("Ju\u{0308}rgen", pass: pass))
            XCTAssertEqual(result.total, 3)
            func spans(_ id: String) -> [MatchSpan]? {
                result.groups.first { $0.page.id == id }?.hits.first?.spans
            }
            XCTAssertEqual(spans("first"), [MatchSpan(start: 0, end: 6)])
            XCTAssertEqual(spans("second"), [MatchSpan(start: 0, end: 7)])
            XCTAssertEqual(spans("both"), [MatchSpan(start: 0, end: 6), MatchSpan(start: 11, end: 18)])
        }
    }

    func testMixedPhraseAndAccentInsensitiveSource() throws {
        let json = #"""
        {"v":2,"stems":{},"pieces":[
          {"id":"trip","t":"Trip","u":"a.html","s":[["Jürgen stays in Sa\u0303o Paulo.",-1,4,-1]]},
          {"id":"there","t":"There","u":"b.html","s":[["🙂 cafe\u0301 there.",-1,0,-1]]},
          {"id":"here","t":"Here","u":"c.html","s":[["cafe here.",-1,0,-1]]}
        ]}
        """#
        let engine = SearchEngine(index: try SearchIndex.decode(Data(json.utf8)))
        for pass in [SearchPass.typing, .paused, .entered] {
            for query in ["Jürgen stays in São", "\"Jürgen stays in São\""] {
                let result = engine.searchForReader(query, pass: pass)
                XCTAssertEqual(result.total, 1)
                XCTAssertEqual(result, engine.searchForReader(query.decomposedStringWithCanonicalMapping, pass: pass))
                let hit = try XCTUnwrap(result.groups.first?.hits.first)
                XCTAssertEqual(hit.spans.last?.end, 20)
                XCTAssertTrue(hit.line.fragment.contains("Sa%CC%83o"))
            }
            let result = engine.searchForReader("café", pass: pass)
            XCTAssertEqual(result.total, 2)
            let hit = result.groups.first { $0.page.id == "there" }?.hits.first
            XCTAssertEqual(hit?.spans, [MatchSpan(start: 2, end: 7)])
            let after = engine.searchForReader("\"there\"", pass: pass)
            XCTAssertEqual(after.groups.first?.hits.first?.spans, [MatchSpan(start: 8, end: 13)])
        }
    }
}
