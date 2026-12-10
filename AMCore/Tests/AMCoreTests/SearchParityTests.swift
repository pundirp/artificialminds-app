import XCTest
@testable import AMCore

/// The app's search against the website's search.js, query by query, on the real index.
/// Vectors: tools/search-vectors.mjs run on web2/site-new/site-map/search.js (9 December 2026).
final class SearchParityTests: XCTestCase {
    struct Vectors: Decodable {
        struct Group: Decodable {
            struct Hit: Decodable { let t: String; let sp: [[Int]] }
            let id: String; let named: Bool; let count: Int; let first: [Hit]
        }
        struct Case: Decodable { let q: String; let total: Int; let groups: [Group] }
        struct Fold: Decodable { let s: String; let f: String }
        let cases: [Case]
        let folds: [Fold]
    }

    static let engine = SearchEngine(index: try! SearchIndex.decode(Fixture.data("search-index.json")))

    func testFoldMatches() {
        let rules = WebsiteRulesV1()
        for f in Fixture.json("search-vectors.json", as: Vectors.self).folds {
            XCTAssertEqual(String(String.UnicodeScalarView(rules.fold(f.s))), f.f, f.s)
        }
    }

    func testEveryQueryMatchesTheWebsite() {
        let v = Fixture.json("search-vectors.json", as: Vectors.self)
        XCTAssertEqual(Self.engine.pages.count, 18)
        for c in v.cases {
            let r = Self.engine.search(c.q)
            XCTAssertEqual(r.total, c.total, "total for \(c.q)")
            XCTAssertEqual(r.groups.map(\.page.id), c.groups.map(\.id), "order for \(c.q)")
            for (g, want) in zip(r.groups, c.groups) {
                XCTAssertEqual(g.hits.count, want.count, "\(c.q) in \(want.id)")
                XCTAssertEqual(g.named, want.named, "\(c.q) named \(want.id)")
                for (h, w) in zip(g.hits.prefix(3), want.first) {
                    XCTAssertEqual(h.line.text, w.t, c.q)
                    XCTAssertEqual(h.spans.map { [$0.start, $0.end] }, w.sp, "spans for \(c.q): \(w.t)")
                }
            }
        }
    }

    func testCountLineAndShortQueries() {
        XCTAssertEqual(Self.engine.search("a"), .empty)
        XCTAssertEqual(Self.engine.search("zzqxv").countLine, "Nothing on Artificial Minds has this word.")
        XCTAssertEqual(Self.engine.search("thermostat").countLine, "1 result")
        XCTAssertEqual(Self.engine.search("the").countLine.hasSuffix(" results"), true)
        XCTAssertTrue(Self.engine.search("the").countLine.contains(","), "thousands are grouped as on the website")
    }

    /// The design's budget is 50 ms a keystroke on the oldest iPhone; this records the time here.
    func testSpeed() {
        let start = Date()
        for q in ["t", "th", "the", "the l", "the la", "the law"] { _ = Self.engine.search(q) }
        let ms = Date().timeIntervalSince(start) * 1000 / 6
        print(String(format: "search: %.1f ms a keystroke on this machine", ms))
    }
}
