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
