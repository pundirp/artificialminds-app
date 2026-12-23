import XCTest
@testable import AMCore

/// The copies bundled with the app (Starter/) are ones AMCore reads, so search and Home work on a first launch.
final class StarterTests: XCTestCase {
    static let starter = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("Starter")

    func testBundledSearchIndexIsFormat2AndSearches() throws {
        let d = try Data(contentsOf: Self.starter.appendingPathComponent("search-index.json"))
        let engine = SearchEngine(index: try SearchIndex.decode(d))
        let r = engine.search("thermostat")
        XCTAssertGreaterThan(r.groups.count, 0)
        // The UI test waits for this line.
        XCTAssertEqual(r.countLine, "1 result")
    }

    func testBundledIndexDecodes() throws {
        let d = try Data(contentsOf: Self.starter.appendingPathComponent("app.json"))
        XCTAssertGreaterThan(try IndexDecoder.decode(d).pieces.count, 10)
    }
}

/// The minutes on Home's open card: every essay has a number, and nothing else has (tools/reading-minutes.py).
final class ReadingMinutesTests: XCTestCase {
    func testEveryEssayHasMinutes() throws {
        struct File: Decodable { var minutes: [String: Int] }
        let d = try Data(contentsOf: StarterTests.starter.appendingPathComponent("reading-minutes.json"))
        let m = try JSONDecoder().decode(File.self, from: d).minutes
        let index = try IndexDecoder.decode(Data(contentsOf: StarterTests.starter.appendingPathComponent("app.json")))
        let essays = index.pieces.filter { $0.kind == .essay && $0.status.isShown }
        XCTAssertEqual(Set(m.keys), Set(essays.map(\.url.absoluteString)))
        XCTAssertTrue(m.values.allSatisfy { (5...60).contains($0) }, "\(m)")
    }
}

/// Settings' sizes before keeping (sitting 7): the measured sizes stand in while the index lists no files.
final class KeepSizeTests: XCTestCase {
    func testMeasuredSizesStandInForTheIndex() throws {
        let d = try Data(contentsOf: StarterTests.starter.appendingPathComponent("keep-sizes.json"))
        let m = OfflinePolicy.measuredSizes(d)
        let index = try IndexDecoder.decode(Data(contentsOf: StarterTests.starter.appendingPathComponent("app.json")))
        let essays = try XCTUnwrap(OfflinePolicy.size(of: .essaysAndExperiments, index: index, measured: m))
        XCTAssertGreaterThan(essays, 20_000_000)
        XCTAssertGreaterThan(try XCTUnwrap(OfflinePolicy.size(of: .galleryPictures, index: index, measured: m)), 40_000_000)
        // With nothing measured, the index's own (smaller) figure, as before.
        XCTAssertEqual(OfflinePolicy.size(of: .essaysAndExperiments, index: index, measured: [:]),
                       OfflinePolicy.size(of: .essaysAndExperiments, index: index))
        XCTAssertNil(OfflinePolicy.size(of: .galleryPictures, index: index, measured: [:]))
    }
}

/// The website's next search index adds `x` and `xh` to every page (links only). The app reads it and answers
/// exactly as with today's file (sitting 8).
final class SearchIndexNextTests: XCTestCase {
    func testAdditiveFieldsChangeNoAnswer() throws {
        let now = SearchEngine(index: try SearchIndex.decode(Fixture.data("search-index.json")))
        let next = SearchEngine(index: try SearchIndex.decode(Fixture.data("search-index-next.json")))
        for q in ["thermostat", "toddler", "consciousness", "attention", "lora", "stillpoint", "who killed"] {
            let a = now.search(q, pass: .entered), b = next.search(q, pass: .entered)
            XCTAssertEqual(a.countLine, b.countLine, q)
            XCTAssertEqual(a.groups.map(\.page.id), b.groups.map(\.page.id), q)
            XCTAssertEqual(a.groups.map { $0.hits.map(\.line.text) }, b.groups.map { $0.hits.map(\.line.text) }, q)
        }
        // The website's own search.js on the live file (node, sitting 8): toddler 8, consciousness 22, thermostat 1.
        XCTAssertEqual(next.search("toddler", pass: .entered).countLine, "8 results")
        XCTAssertEqual(next.search("consciousness", pass: .entered).countLine, "22 results")
        XCTAssertEqual(next.search("thermostat", pass: .entered).countLine, "1 result")
    }
}
