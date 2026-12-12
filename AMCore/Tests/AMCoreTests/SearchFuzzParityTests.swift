import XCTest
@testable import AMCore

/// The app's search against the website's on 580 hostile and random queries (Fixtures/fuzz-queries.json, made by
/// Tests/tools/fuzz-queries.mjs; answers in Fixtures/fuzz-expected.json, made by Tests/tools/search-expected.mjs from
/// the live site-map/search.js of 12 December 2026, byte for byte the one behind search-expected.json).
/// The queries: empty and space-only text, lone quotes and operators, regex and HTML characters, JavaScript property
/// names, accents, ligatures, full-width letters, zero-width and soft hyphens, eight scripts, emoji and joined emoji,
/// stacked combining marks, 300-letter words, 40-word queries, tabs and new lines, and 300 random queries built from
/// the index's own words with typos, capitals, cut-off words and stray quotes, in both passes.
final class SearchFuzzParityTests: XCTestCase {
    static let engine = SearchParityTests.engine

    func testHostileAndRandomQueriesAnswerAsTheWebsiteDoes() {
        let cases = Fixture.json("fuzz-expected.json", as: SearchParityTests.Expected.self).cases
        XCTAssertGreaterThan(cases.count, 500)
        var differ: [String] = []
        var worst = (ms: 0.0, q: "")
        for c in cases {
            let t0 = Date()
            let r = Self.engine.search(c.q, pass: c.typing ? .typing : .entered)
            let ms = Date().timeIntervalSince(t0) * 1000
            if ms > worst.ms { worst = (ms, c.q) }
            var why: [String] = []
            let kind: String
            switch r.status {
            case .tooShort: kind = "tooShort"
            case .quiet: kind = "quiet"
            case .results: kind = "results"
            case .noMatch: kind = "noMatch"
            case .loading, .failed: kind = "?"
            }
            if kind != c.kind { why.append("kind \(kind), website \(c.kind)") }
            if r.noteLine != c.note { why.append("note \"\(r.noteLine)\", website \"\(c.note)\"") }
            if r.countLine != c.count || r.total != c.total { why.append("count \(r.total), website \(c.total)") }
            if r.groups.map(\.page.id) != c.groups.map(\.id) {
                why.append("pages \(r.groups.map(\.page.id).prefix(6)), website \(c.groups.map(\.id).prefix(6))")
            } else {
                for (g, w) in zip(r.groups, c.groups) {
                    if g.hits.count != w.n || g.named != w.named { why.append("\(w.id): \(g.hits.count) lines, website \(w.n)") }
                    for (h, x) in zip(g.hits.prefix(3), w.first) {
                        if h.line.text != x.t { why.append("\(w.id) line differs") }
                        if h.line.fragment != x.frag { why.append("\(w.id) link \(h.line.fragment), website \(x.frag)") }
                        if h.spans != SearchEngine.scalarSpans(x.t, x.sp.map { ($0[0], $0[1]) }) { why.append("\(w.id) marks in \"\(x.t.prefix(40))\"") }
                    }
                }
            }
            if !why.isEmpty {
                let shown = c.q.unicodeScalars.map { $0.isASCII && $0.value >= 32 ? String($0) : String(format: "\\u{%X}", $0.value) }.joined()
                differ.append("[\(c.typing ? "typing" : "entered")] \"\(shown.prefix(80))\": " + why.prefix(3).joined(separator: "; "))
            }
        }
        print("search fuzz: \(cases.count - differ.count)/\(cases.count) answer as the website; slowest \(String(format: "%.1f", worst.ms)) ms (\"\(worst.q.prefix(40))\")")
        XCTAssertTrue(differ.isEmpty, "\(differ.count) queries differ from the website:\n" + differ.prefix(40).joined(separator: "\n"))
    }

    /// No single keystroke should stall the search field, whatever is typed or pasted.
    func testNoQueryIsPathologicallySlow() {
        let engine = Self.engine
        let long = String(repeating: "artificial minds ", count: 60)
        for q in [String(repeating: "x", count: 2000), long, String(repeating: "a ", count: 500),
                  String(repeating: "\"", count: 400), String(repeating: "🧠", count: 300),
                  String(repeating: "e\u{301}", count: 400), (0..<200).map { "w\($0)" }.joined(separator: " ")] {
            for pass in [SearchPass.typing, .paused, .entered] {
                let t0 = Date()
                _ = engine.search(q, pass: pass)
                let ms = Date().timeIntervalSince(t0) * 1000
                XCTAssertLessThan(ms, 1500, "\(q.prefix(20))… (\(q.count) characters, \(pass)) took \(Int(ms)) ms")
            }
        }
    }

    /// Every result line's marked places lie inside the line, in order and without overlap.
    func testMarkedPlacesStayInsideTheirLines() {
        let qs = Fixture.json("fuzz-queries.json", as: SearchParityTests.Queries.self).queries
        for t in qs {
            let r = Self.engine.search(t.q, pass: (t.typing ?? false) ? .typing : .entered)
            for g in r.groups { for h in g.hits {
                let n = h.line.text.unicodeScalars.count
                var last = 0
                for s in h.spans {
                    XCTAssertTrue(s.start >= last && s.start <= s.end && s.end <= n,
                                  "\(t.q.prefix(30)): span \(s.start)..<\(s.end) in a line of \(n) scalars")
                    last = s.end
                }
            } }
        }
    }
}
