import XCTest
@testable import AMCore

final class ExperimentPanelSearchTests: XCTestCase {
    private func fixture() throws -> SearchIndex {
        try SearchIndex.decode(Data(#"""
        {"v":2,"pieces":[
          {"id":"c01-mirror-search","t":"The Mirror Search","u":"mirror.html","k":"experiment",
           "a":["p-intro","p-input"],
           "s":[["Ninety seconds.",-1,2,0],["It is only you, and this.",-1,4,0],
                ["Catch the finder.",-1,4,0],["Your report",-1,4,1]]},
          {"id":"c08-where-light-begins","t":"Column","u":"column.html","k":"experiment",
           "a":["row","body"],"s":[["An adult and a stone.",-1,4,-1],["Adult",-1,1,0],
               ["Dog",-1,1,0],["Stone",-1,1,0],["Other",-1,1,1],["New",-1,1,0]],
           "x":["","","","", "body","named-cell"]}
        ]}
        """#.utf8))
    }

    func testMirrorKeepsOnlyVisibleIntroduction() throws {
        var index = try fixture()
        index.pages[0].preparePanelResults()
        XCTAssertEqual(index.pages[0].sentences.map(\.text), ["Ninety seconds.", "It is only you, and this."])
        let engine = SearchEngine(index: index)
        XCTAssertEqual(engine.searchForReader("finder").total, 0)
        XCTAssertEqual(engine.searchForReader("report").total, 0)
        XCTAssertEqual(engine.searchForReader("Ninety").total, 1)
        XCTAssertEqual(engine.searchForReader("\"The Mirror Search\"").total, 1)
    }

    func testMissingIntroductionBoundaryKeepsTitleOnly() throws {
        var page = try fixture().pages[0]
        page.sentences.remove(at: 1)
        page.preparePanelResults()
        XCTAssertTrue(page.sentences.isEmpty)
        XCTAssertEqual(page.title, "The Mirror Search")
    }

    func testColumnLabelsKeepTheirScope() throws {
        var index = try fixture()
        index.pages[1].sentences[2].landing = .range(id: "", prefix: "", first: 1, last: 0)
        index.pages[1].preparePanelResults()
        let engine = SearchEngine(index: index)
        for label in ["Adult", "Stone", "Dog"] {
            let hits = engine.searchForReader(label).groups.flatMap(\.hits)
            XCTAssertEqual(hits.first { $0.line.text == label }?.line.fragment, "row:~:text=" + label)
        }
        let lines = index.pages[1].sentences
        XCTAssertEqual(lines[0].landing, .literal(""))
        XCTAssertEqual(lines[4].landing, .literal("body"))
        XCTAssertEqual(lines[5].landing, .literal("named-cell"))
    }

    func testOtherExperimentsRemainUntouched() throws {
        var page = try fixture().pages[0]
        page.id = "another"
        let original = page
        page.preparePanelResults()
        XCTAssertEqual(page, original)
    }
}
