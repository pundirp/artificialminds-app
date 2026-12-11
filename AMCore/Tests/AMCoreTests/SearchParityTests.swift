import XCTest
@testable import AMCore

/// The app's search against the website's, on the frozen search-index.json (format 2) of 10 December 2026.
/// 1. Every query of the website's queries.json (446), with the checks of the website's own test
///    (notes/f-search/tests/queries-node.js), field for field.
/// 2. The website's own output for each of those queries (Fixtures/search-expected.json, made by
///    Tests/tools/search-expected.mjs from the frozen search.js): status lines, count, every page in order,
///    lines per page, and the first three lines of each page with their links and marked places.
final class SearchParityTests: XCTestCase {
    static let engine = SearchEngine(index: try! SearchIndex.decode(Fixture.data("search-index.json")))

    struct Query: Decodable {
        let q: String
        let set: String?
        let page: String?, top: Int?, chapter: String?, fixed: String?, notfixed: String?, nofix: Bool?, none: Bool?
        let noneText: String?, some: Bool?, line: String?, notfirst: String?, max: Int?, sameAs: String?, quiet: Bool?
        let nolinewith: String?, noteNot: String?, firstHas: String?, minTotal: Int?, noteHas: String?, notline: String?
        let nodup: Bool?, mark: String?, typing: Bool?
    }
    struct Queries: Decodable { let queries: [Query] }

    struct State {
        struct G { let title: String; let all: [String]; let hits: [(t: String, ch: String)] }
        let groups: [G]; let note: String; let count: String; let total: Int; let none: Bool; let plan: SearchEngine.Plan
    }

    static func state(_ q: String, final: Bool) -> State {
        let r = engine.search(q, pass: final ? .entered : .typing)
        let pl = engine.plan(q, final: final, complete: final)
        var none = false
        if case .noMatch = r.status { none = true }
        return State(groups: r.groups.map { g in
            State.G(title: g.page.title, all: g.hits.map(\.line.text),
                    hits: g.hits.prefix(3).map { ($0.line.text, $0.line.chapter ?? ($0.line.isHeading ? $0.line.text : "")) })
        }, note: r.noteLine, count: r.countLine, total: r.total, none: none, plan: pl)
    }

    /// The website's test, check for check.
    func testAllQueriesOfTheWebsite() {
        let qs = Fixture.json("queries.json", as: Queries.self).queries
        XCTAssertEqual(qs.count, 446)
        var pass = 0
        var fails: [String] = []
        for t in qs {
            let s = Self.state(t.q, final: !(t.typing ?? false))
            var why: [String] = []
            let at = t.page.map { p in s.groups.firstIndex { $0.title.hasPrefix(p) } ?? -1 } ?? -1
            if t.page != nil {
                if at < 0 || at >= (t.top ?? 1) { why.append("page at \(at)") }
                else if let c = t.chapter, !s.groups[at].hits.contains(where: { $0.ch.hasPrefix(c) || $0.t.hasPrefix(c) }) { why.append("chapter") }
            }
            if let f = t.fixed, !s.note.contains("\u{201C}" + f + "\u{201D}") { why.append("fixed") }
            if let f = t.notfixed, s.note.lowercased().contains(f) { why.append("notfixed") }
            if t.nofix == true && s.note.contains("These results are for") { why.append("nofix") }
            if t.none == true && !s.none { why.append("none") }
            if let n = t.noneText, s.note != n { why.append("noneText") }
            if t.some == true && !(s.total > 0) { why.append("some") }
            if let l = t.line, !(s.groups.first?.hits.first?.t.hasPrefix(l) ?? false) { why.append("line") }
            if let n = t.notfirst, s.groups.first?.title == n { why.append("notfirst") }
            if let m = t.max, s.total > m { why.append("max \(s.total)") }
            if let a = t.sameAs, s.total != Self.state(a, final: true).total { why.append("sameAs") }
            if t.quiet == true && (s.note.contains("Nothing") || s.note.contains("These results are for")) { why.append("quiet") }
            if let w = t.nolinewith, at >= 0, at < s.groups.count, s.groups[at].hits.contains(where: { $0.t.contains(w) }) { why.append("nolinewith") }
            if let n = t.noteNot, s.note.contains(n) { why.append("noteNot") }
            if let h = t.firstHas, !(s.groups.first?.hits.first?.t.contains(h) ?? false) { why.append("firstHas") }
            if let m = t.minTotal, !(s.total >= m) { why.append("minTotal \(s.total)") }
            if let n = t.noteHas, !s.note.contains(n) { why.append("noteHas") }
            if let n = t.notline, s.groups.first?.hits.contains(where: { $0.t.hasPrefix(n) }) ?? false { why.append("notline") }
            if t.nodup == true && s.groups.contains(where: { Set($0.all).count != $0.all.count }) { why.append("nodup") }
            if let m = t.mark {
                // the website test folds with NFD, drops marks and lowers; then keeps a to z and digits
                let fm = String(String.UnicodeScalarView(m.decomposedStringWithCanonicalMapping.unicodeScalars
                    .filter { !($0.value >= 0x300 && $0.value <= 0x36F) })).lowercased()
                let key = String(fm.unicodeScalars.filter { ($0.value >= 97 && $0.value <= 122) || ($0.value >= 48 && $0.value <= 57) }.map(Character.init))
                let ok = s.plan.terms.contains { x in
                    x.words.ordered.contains { $0.0.hasPrefix(key) } || (!x.prefix.isEmpty && fm.hasPrefix(x.prefix))
                }
                if !ok { why.append("mark") }
            }
            if why.isEmpty { pass += 1 } else { fails.append("\(t.q): \(why.joined(separator: ",")) | \(s.note) | \(s.count)") }
        }
        print("search parity: \(pass)/\(qs.count) queries pass the website's checks")
        XCTAssertEqual(pass, qs.count, fails.joined(separator: "\n"))
    }

    struct Expected: Decodable {
        struct Hit: Decodable { let t: String; let frag: String; let sp: [[Int]] }
        struct Group: Decodable { let id: String; let n: Int; let named: Bool; let first: [Hit] }
        struct Case: Decodable {
            let q: String; let typing: Bool; let kind: String; let note: String; let count: String; let total: Int; let groups: [Group]
        }
        let cases: [Case]
    }

    /// The website's own answer for each query, compared in full.
    func testSameAnswersAsTheWebsite() {
        var differ = 0
        for c in Fixture.json("search-expected.json", as: Expected.self).cases {
            let r = Self.engine.search(c.q, pass: c.typing ? .typing : .entered)
            var ok = true
            func check(_ a: Bool, _ what: String) { if !a { ok = false; XCTFail("\(c.q): \(what)") } }
            let kind: String
            switch r.status {
            case .tooShort: kind = "tooShort"
            case .quiet: kind = "quiet"
            case .results: kind = "results"
            case .noMatch: kind = "noMatch"
            case .loading, .failed: kind = "?"
            }
            check(kind == c.kind, "kind \(kind), website \(c.kind)")
            check(r.noteLine == c.note, "note \"\(r.noteLine)\", website \"\(c.note)\"")
            check(r.countLine == c.count && r.total == c.total, "count \(r.countLine), website \(c.count)")
            check(r.groups.map(\.page.id) == c.groups.map(\.id), "pages \(r.groups.map(\.page.id)), website \(c.groups.map(\.id))")
            for (g, w) in zip(r.groups, c.groups) {
                check(g.hits.count == w.n && g.named == w.named, "\(w.id): \(g.hits.count) lines, named \(g.named)")
                for (h, x) in zip(g.hits.prefix(3), w.first) {
                    check(h.line.text == x.t, "\(w.id) line \(h.line.text)")
                    check(h.line.fragment == x.frag, "\(w.id) link \(h.line.fragment), website \(x.frag)")
                    let sp = SearchEngine.scalarSpans(x.t, x.sp.map { ($0[0], $0[1]) })
                    check(h.spans == sp, "\(w.id) marks in \(x.t)")
                }
            }
            if !ok { differ += 1 }
        }
        XCTAssertEqual(differ, 0)
    }

    func testFolding() {
        for (s, f) in [("Ünïcödé “quotes” \u{2014} dash", "unicode \"quotes\" - dash"), ("İı ß ﬁ Æ", "iı ß ﬁ æ"),
                       ("Jürgen’s naïve café", "jurgen's naive cafe")] {
            XCTAssertEqual(SearchText.str(SearchText.fold(s)), f, s)
        }
    }

    /// The project number search.js draws beside each article (`num`: the page's own, else its parent's).
    func testProjectNumbers() {
        let byID = Dictionary(Self.engine.pages.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        XCTAssertEqual(byID["artificial-minds-and-the-law"]?.number, "2b")
        XCTAssertEqual(byID["c01-mirror-search"]?.number, "2a")
        XCTAssertEqual(byID["stillpoint"]?.number, "1")
        XCTAssertEqual(byID["index"]?.number, "")
        XCTAssertEqual(byID["artificial-minds-and-the-law"]?.numberParts?.digits, "2")
        XCTAssertEqual(byID["artificial-minds-and-the-law"]?.numberParts?.letters, "b")
        XCTAssertNil(byID["index"]?.numberParts)
        XCTAssertFalse(Self.engine.search("thermostat").groups.first?.page.number.isEmpty ?? true)
    }

    func testStatusLinesComeFromOnePlace() {
        XCTAssertEqual(Self.engine.search("a"), .empty)
        XCTAssertEqual(SearchWords.note(.loading), "Loading the search.")
        XCTAssertEqual(Self.engine.search("zzqxv").status, .noMatch(severalWords: false))
        XCTAssertEqual(Self.engine.search("zzqxv").noteLine, SearchWords.none)
        XCTAssertEqual(Self.engine.search("thermostat").countLine, "1 result")
        XCTAssertEqual(SearchWords.many(1234), "1,234 results")
        if case .results(_, let c, _) = Self.engine.search("todler").status { XCTAssertEqual(c, "toddler") } else { XCTFail("todler") }
    }

    /// The slowest query of the 446, each in its own pass, on a fresh engine (no correction kept from before).
    func testSpeed() {
        let t0 = Date()
        let engine = SearchEngine(index: try! SearchIndex.decode(Fixture.data("search-index.json")))
        print("search index read in \(Int(Date().timeIntervalSince(t0) * 1000)) ms")
        var worst = (ms: 0.0, q: "")
        var sum = 0.0
        let qs = Fixture.json("queries.json", as: Queries.self).queries
        for t in qs {
            let start = Date()
            _ = engine.search(t.q, pass: (t.typing ?? false) ? .typing : .entered)
            let ms = Date().timeIntervalSince(start) * 1000
            sum += ms
            if ms > worst.ms { worst = (ms, t.q) }
        }
        print("search speed: slowest \(String(format: "%.1f", worst.ms)) ms (\"\(worst.q)\"), mean \(String(format: "%.2f", sum / Double(qs.count))) ms over \(qs.count) queries")
    }
}
