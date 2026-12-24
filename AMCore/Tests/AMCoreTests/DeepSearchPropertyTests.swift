import Foundation
import XCTest
@testable import AMCore

/// A seeded generator (SplitMix64), so every run of these tests sees the same inputs.
struct DeepRandom {
    var state: UInt64
    init(_ seed: UInt64) { state = seed }
    mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
    mutating func int(_ n: Int) -> Int { n <= 0 ? 0 : Int(next() % UInt64(n)) }
    mutating func chance(_ p: Double) -> Bool { Double(next() % 1_000_000) / 1_000_000 < p }
    mutating func pick<T>(_ a: [T]) -> T { a[int(a.count)] }
}

extension DeepSearch {
    /// The site's words of a to z, commonest first.
    static let words: [String] = {
        let e = DeepSearch.now
        return e.sorted.filter(SearchText.isAZ).sorted { e.vocab[$0]!.n != e.vocab[$1]!.n ? e.vocab[$0]!.n > e.vocab[$1]!.n : $0 < $1 }
    }()

    static func typo(_ w: String, _ r: inout DeepRandom) -> String {
        var a = Array(w)
        guard a.count >= 4 else { return w }
        let i = 1 + r.int(a.count - 2)
        switch r.int(4) {
        case 0: a.remove(at: i)
        case 1: a.swapAt(i, i + 1 < a.count ? i + 1 : i - 1)
        case 2: a.insert(r.pick(Array("aeiourstln")), at: i)
        default: a[i] = r.pick(Array("aeiourstln"))
        }
        return String(a)
    }

    /// Queries of one to three words: site words, typos, words cut short, quoted pairs.
    static func queries(_ n: Int, seed: UInt64) -> [String] {
        var r = DeepRandom(seed)
        let ws = words
        return (0..<n).map { _ in
            let k = 1 + r.int(3)
            var parts: [String] = []
            for _ in 0..<k {
                let common = r.chance(0.5)
                let w = r.pick(common ? Array(ws.prefix(1500)) : ws)
                let x = r.int(10)
                parts.append(x < 5 ? w : x < 7 ? typo(w, &r) : x < 9 ? String(w.prefix(1 + r.int(w.count))) : "\"" + w)
            }
            var q = parts.joined(separator: " ")
            if r.chance(0.1) { q = "\"" + q + "\"" }
            return q
        }
    }

    static let passes: [SearchPass] = [.typing, .paused, .entered]
}

/// Properties of the search that need no website: the same answer every time, on any engine and in any order, with
/// many threads at once; what the passes promise (search.js rule 4); and the invariants every answer keeps.
/// The claims about spaces, capitals and passes were first checked on the website's own search.js.
final class DeepSearchPropertyTests: XCTestCase {
    /// Results are deterministic: a second search, a fresh engine and the reverse order of queries change nothing
    /// (the engine keeps the nearest word of a typo between searches).
    func testSameAnswerEveryTimeOnEveryEngineInAnyOrder() {
        let qs = DeepSearch.queries(120, seed: 1)
        let a = SearchEngine(index: try! SearchIndex.decode(Fixture.data("search-index.json")))
        let b = SearchEngine(index: try! SearchIndex.decode(Fixture.data("search-index.json")))
        var first: [String: SearchResults] = [:]
        for q in qs { for p in DeepSearch.passes { first["\(p)|\(q)"] = a.search(q, pass: p) } }
        var bad: [String] = []
        for q in qs.reversed() {
            for p in DeepSearch.passes.reversed() {
                let k = "\(p)|\(q)"
                if b.search(q, pass: p) != first[k] || a.search(q, pass: p) != first[k] || DeepSearch.now.search(q, pass: p) != first[k] { bad.append(k) }
            }
        }
        if let s = bad.min(by: { $0.count < $1.count }) { print("DEEP not deterministic: \(DeepSearch.shown(s))") }
        XCTAssertEqual(bad, [])
    }

    /// One engine searched from eight threads at once gives the answers of one thread, typos included.
    func testConcurrentSearchesGiveTheSerialAnswers() {
        let qs = DeepSearch.queries(160, seed: 2)
        let serial = qs.map { DeepSearch.now.search($0, pass: .paused) }
        let shared = SearchEngine(index: try! SearchIndex.decode(Fixture.data("search-index.json")))
        final class Box: @unchecked Sendable {
            let lock = NSLock()
            var got: [Int: SearchResults] = [:]
            func put(_ i: Int, _ r: SearchResults) { lock.lock(); got[i] = r; lock.unlock() }
        }
        let box = Box()
        DispatchQueue.concurrentPerform(iterations: qs.count * 2) { i in
            let k = i % qs.count
            box.put(i, shared.search(qs[k], pass: .paused))
        }
        var bad: [String] = []
        for i in 0..<(qs.count * 2) where box.got[i] != serial[i % qs.count] { bad.append(qs[i % qs.count]) }
        if let s = bad.min(by: { $0.count < $1.count }) { print("DEEP concurrent answer differs: \"\(DeepSearch.shown(s))\"") }
        XCTAssertEqual(bad, [])
    }

    /// Spaces before and after an entered query, and spaces before a query in any pass, change nothing. (Not U+3000:
    /// rule 2 counts every character from U+2070 on as a letter, so the website reads an ideographic space as part of
    /// a word; the app does the same, and the spaces family checks it.)
    func testOuterSpacesChangeNothing() {
        var bad: [String] = []
        for q in DeepSearch.queries(250, seed: 3) {
            if DeepSearch.now.search(q, pass: .entered) != DeepSearch.now.search(" \t" + q + " \n\u{2009}\u{A0}", pass: .entered) { bad.append("[e] " + q) }
            for p in DeepSearch.passes where DeepSearch.now.search(q, pass: p) != DeepSearch.now.search("\u{A0} \t" + q, pass: p) { bad.append("[\(p)] lead " + q) }
        }
        if let s = bad.min(by: { $0.count < $1.count }) { print("DEEP outer spaces change the answer: \"\(DeepSearch.shown(s))\"") }
        XCTAssertEqual(bad, [])
    }

    /// Capitals change nothing after Enter (rule 1 folds them), for queries of the site's own words.
    func testCapitalsChangeNothing() {
        var r = DeepRandom(4)
        var bad: [String] = []
        for _ in 0..<250 {
            let q = (0...r.int(3)).map { _ in r.pick(DeepSearch.words) }.joined(separator: " ")
            let a = DeepSearch.now.search(q, pass: .entered)
            for v in [q.uppercased(), q.split(separator: " ").map { $0.prefix(1).uppercased() + $0.dropFirst() }.joined(separator: " ")]
                where DeepSearch.now.search(v, pass: .entered) != a { bad.append(v) }
        }
        if let s = bad.min(by: { $0.count < $1.count }) { print("DEEP capitals change the answer: \"\(s)\"") }
        XCTAssertEqual(bad, [])
    }

    /// A space after the last word ends it: the typed pass then lists exactly what Enter lists, with the same correction.
    func testTypedQueryWithASpaceAfterItListsWhatEnterLists() {
        var bad: [String] = []
        for q in DeepSearch.queries(250, seed: 5) {
            let e = DeepSearch.now.search(q, pass: .entered)
            guard case .results(let total, let fix, _) = e.status else { continue }
            let t = DeepSearch.now.search(q + " ", pass: .typing)
            guard case .results(let t2, let fix2, let partial) = t.status, t2 == total, fix2 == fix, partial == nil, t.groups == e.groups else { bad.append(q); continue }
        }
        if let s = bad.min(by: { $0.count < $1.count }) { print("DEEP typed \"\(DeepSearch.shown(s)) \" differs from entered") }
        XCTAssertEqual(bad, [])
    }

    /// Rule 4: the pause only adds. While each letter of a query is typed, when the typed pass dropped no word, the
    /// paused pass shows the very same list and correction, and its first line only adds the partial-match sentence.
    func testThePauseOnlyAddsToWhatTypingShowed() {
        var bad: [String] = []
        var checked = 0
        for q in DeepSearch.queries(120, seed: 6) {
            let u = Array(q.utf16)
            for k in 2...max(2, u.count) where k <= u.count {
                let p = SearchText.str(Array(u[..<k]))
                if p.last == " " { continue }
                let t = DeepSearch.now.search(p, pass: .typing)
                guard case .results(let total, let fix, let partial) = t.status else { continue }
                XCTAssertNil(partial, "typing never says a partial match: \(p)")
                if DeepSearch.now.plan(p, final: false, complete: false).dropped > 0 { continue }
                checked += 1
                let z = DeepSearch.now.search(p, pass: .paused)
                guard case .results(let total2, let fix2, _) = z.status, total2 == total, fix2 == fix, z.groups == t.groups,
                      z.noteLine.hasPrefix(t.noteLine) else { bad.append(p); continue }
            }
        }
        print("pause checked on \(checked) typed prefixes")
        XCTAssertGreaterThan(checked, 1000)
        if let s = bad.min(by: { $0.count < $1.count }) { print("DEEP the pause changes what typing showed: \"\(DeepSearch.shown(s))\"") }
        XCTAssertEqual(bad, [])
    }

    /// A short common word typed alone ("to" on the way to "token") counts only through the words it starts, in both
    /// passes, "so the pause never changes the list" (search.js `plan`); the typing pass never corrects the word being
    /// typed.
    func testThePauseNeverChangesAShortCommonWordOrCorrectsTheTypedWord() {
        let short = DeepSearch.now.sorted.filter { SearchText.isAZ($0) && (2...3).contains($0.count) && DeepSearch.now.common($0) }
        XCTAssertGreaterThan(short.count, 30)
        var bad: [String] = []
        for q in short {
            let t = DeepSearch.now.search(q, pass: .typing), p = DeepSearch.now.search(q, pass: .paused)
            if t.groups != p.groups || t.total != p.total { bad.append(q) }
        }
        if let s = bad.first { print("DEEP the pause changes the list of \"\(s)\" typed alone") }
        XCTAssertEqual(bad, [])
        var r = DeepRandom(9)
        for _ in 0..<400 {
            let w = DeepSearch.typo(r.pick(DeepSearch.words.filter { $0.count >= 5 }), &r)
            if case .results(_, let fix, _) = DeepSearch.now.search(w, pass: .typing).status { XCTAssertNil(fix, "typing corrected \(w)") }
        }
    }

    /// What each pass may say: too short below two characters other than spaces; quiet only while typing; no
    /// partial-match line and no no-match line while typing; results always with something to show.
    func testWhatEachPassMaySay() {
        var r = DeepRandom(7)
        var qs = DeepSearch.queries(200, seed: 8)
        let odd = [" ", "a", "I ", "\u{3000}x\u{3000}", "\u{301}\u{301}", "🧠", "a\u{200B}", "\"\"", "''", "-", "ab", "a b", "é", "e\u{301}"]
        for _ in 0..<150 { qs.append((0..<r.int(4)).map { _ in r.pick(odd) }.joined()) }
        for q in qs {
            let nonSpace = SearchText.fold(q.precomposedStringWithCanonicalMapping).filter { !SearchText.isSpace($0) }.count
            for p in DeepSearch.passes {
                let res = DeepSearch.now.search(q, pass: p)
                let tag = "[\(p)] \"\(DeepSearch.shown(q))\""
                if nonSpace < 2 { XCTAssertEqual(res, .empty, tag); continue }
                switch res.status {
                case .tooShort: XCTFail("too short with \(nonSpace) characters: \(tag)")
                case .quiet:
                    XCTAssertEqual(p, .typing, "quiet outside typing: \(tag)")
                    XCTAssertTrue(res.groups.isEmpty, tag)
                case .noMatch:
                    XCTAssertNotEqual(p, .typing, "a no-match line while typing: \(tag)")
                    XCTAssertTrue(res.groups.isEmpty && res.total == 0, tag)
                case .results(let total, let fix, let partial):
                    XCTAssertFalse(res.groups.isEmpty, tag)
                    XCTAssertEqual(total, res.total, tag)
                    if p == .typing { XCTAssertNil(partial, tag) }
                    if let fix { XCTAssertFalse(fix.isEmpty, tag) }
                case .loading, .failed: XCTFail(tag)
                }
            }
        }
    }

    /// Every answer of every pass, for some 3,000 queries of the deep families: the count is the lines plus one per
    /// page shown by its name alone; no page twice; no line twice in a page; marks inside their text, in order,
    /// apart and never empty; every line holds a mark; links hold no spaces; every line is one of its page's lines.
    func testEveryAnswerKeepsItsInvariants() throws {
        let index = try SearchIndex.decode(Fixture.data("search-index.json"))
        var linesOf: [String: Set<String>] = [:]
        for p in index.pages {
            var s = Set(p.headings.map(\.text) + p.sentences.map(\.text))
            if let c = p.card { s.insert(c) }
            linesOf[p.id] = s
        }
        var qs: [String] = []
        for f in DeepSearch.expected.families where f.name != "vocabulary" && f.index == "now" {
            for (i, c) in f.cases.enumerated() where i % 3 == 0 { qs.append(c[0]) }
        }
        var problems: [String] = []
        func check(_ ok: Bool, _ what: @autoclosure () -> String) { if !ok && problems.count < 30 { problems.append(what()) } }
        func spansOK(_ sp: [MatchSpan], _ text: String) -> Bool {
            let n = text.unicodeScalars.count
            var last = 0
            for s in sp { if !(s.start >= last && s.start < s.end && s.end <= n) { return false }; last = s.end }
            return true
        }
        for q in qs {
            for p in DeepSearch.passes {
                let r = DeepSearch.now.search(q, pass: p)
                let tag = "[\(p)] \"\(DeepSearch.shown(q, 60))\""
                check(r.total == r.groups.reduce(0) { $0 + max(1, $1.hits.count) }, "total \(r.total): \(tag)")
                check(r.countLine == (r.groups.isEmpty ? "" : r.total == 1 ? "1 result" : SearchWords.many(r.total)), "count line: \(tag)")
                check(Set(r.groups.map(\.page.id)).count == r.groups.count, "a page twice: \(tag)")
                for g in r.groups {
                    check(DeepSearch.now.pages.indices.contains(g.page.order) && DeepSearch.now.pages[g.page.order] == g.page, "page \(g.page.id): \(tag)")
                    check(spansOK(g.titleSpans, g.page.title), "title marks \(g.titleSpans) in \(g.page.title): \(tag)")
                    check(spansOK(g.contextSpans, g.page.context), "context marks: \(tag)")
                    var keys = Set<[UInt16]>()
                    for h in g.hits {
                        check(keys.insert(SearchText.trim(SearchText.fold(h.line.text))).inserted, "line twice in \(g.page.id): \(tag)")
                        check(!h.spans.isEmpty, "unmarked line \"\(h.line.text.prefix(40))\": \(tag)")
                        check(spansOK(h.spans, h.line.text), "marks \(h.spans) in \"\(h.line.text.prefix(40))\": \(tag)")
                        check(!h.line.fragment.unicodeScalars.contains { SearchText.isSpace(UInt16(truncatingIfNeeded: $0.value)) && $0.value < 0x10000 },
                              "space in link \(h.line.fragment): \(tag)")
                        check(linesOf[g.page.id]?.contains(h.line.text) ?? false, "\"\(h.line.text.prefix(40))\" is not a line of \(g.page.id): \(tag)")
                        check(!h.line.isCard || (!h.line.isHeading && h.line.chapter == nil), "card line with a chapter: \(tag)")
                        check(h.line.chapter == nil || h.line.chapterFragment != nil, "chapter without a link: \(tag)")
                    }
                }
            }
        }
        print("invariants checked on \(qs.count * 3) answers")
        if let first = problems.first { print("DEEP " + first) }
        XCTAssertEqual(problems, [])
    }

    /// The count line groups thousands with commas, as the website's regular expression does, for every count.
    func testCountLineGroupsThousandsAsTheWebsite() {
        func reference(_ n: Int) -> String {
            if n < 1000 { return String(n) }
            let r = String(n % 1000)
            return reference(n / 1000) + "," + String(repeating: "0", count: 3 - r.count) + r
        }
        var bad: [Int] = []
        var ns = Array(0...20_000)
        var p = 1
        for _ in 0..<18 { p *= 10; ns += [p - 1, p, p + 1] }
        ns += [Int.max, Int(Int32.max), 1_234_567, 999_999_999]
        for n in ns where SearchWords.grouped(n) != reference(n) { bad.append(n) }
        if let s = bad.first { print("DEEP grouped(\(s)) = \(SearchWords.grouped(s)), website \(reference(s))") }
        XCTAssertEqual(bad, [])
        XCTAssertEqual(SearchWords.count(.results(total: 1, correction: nil, partial: nil)), "1 result")
        XCTAssertEqual(SearchWords.count(.results(total: 2, correction: nil, partial: nil)), "2 results")
        XCTAssertEqual(SearchWords.count(.results(total: 12_345, correction: nil, partial: nil)), "12,345 results")
    }

    /// The first line, for every status, as search.js `draw` writes it: the correction, then the partial-match line.
    func testFirstLineForEveryStatus() {
        let fixes: [String?] = [nil, "toddler", "\u{201C}quoted\u{201D}", ""]
        let partials: [SearchPartial?] = [nil, .mostWords, .chaptersOnly]
        for f in fixes {
            for p in partials {
                let s = SearchStatus.results(total: 3, correction: f, partial: p)
                var want: [String] = []
                if let f { want.append("These results are for \u{201C}\(f)\u{201D}.") }
                if p == .mostWords { want.append("Nothing has all these words. These results have the most of them.") }
                if p == .chaptersOnly { want.append("No sentence has all these words. These chapters do.") }
                XCTAssertEqual(SearchWords.note(s), want.joined(separator: " "))
                XCTAssertEqual(SearchWords.count(s), "3 results")
                XCTAssertEqual(SearchWords.spoken(s), (want + ["3 results"]).joined(separator: " "))
            }
        }
        XCTAssertEqual(SearchWords.note(.noMatch(severalWords: true)), "Nothing on Artificial Minds has these words.")
        XCTAssertEqual(SearchWords.note(.noMatch(severalWords: false)), "Nothing on Artificial Minds has this word.")
        for s in [SearchStatus.tooShort, .quiet, .noMatch(severalWords: true), .loading, .failed] { XCTAssertEqual(SearchWords.count(s), "") }
        XCTAssertEqual(SearchWords.note(.tooShort), "")
        XCTAssertEqual(SearchWords.note(.quiet), "")
        XCTAssertEqual(SearchWords.more(2), "Show 2 more")
    }

    /// Marked places are counted in Unicode scalars: a character past U+FFFF (two UTF-16 units) counts once.
    func testMarksCountCharactersPastUFFFFOnce() {
        let t = "a🧠b 🧠🧠c e\u{301}"
        // UTF-16: a=0, 🧠=1-2, b=3, space=4, 🧠=5-6, 🧠=7-8, c=9, space=10, e=11, U+0301=12, end 13
        XCTAssertEqual(SearchEngine.scalarSpans(t, [(0, 4), (5, 10), (11, 13)]),
                       [MatchSpan(start: 0, end: 3), MatchSpan(start: 4, end: 7), MatchSpan(start: 8, end: 10)])
        XCTAssertEqual(SearchEngine.scalarSpans(t, [(13, 99)]), [MatchSpan(start: 10, end: 10)])
        XCTAssertEqual(SearchEngine.scalarSpans("", []), [])
        // A real result: the emoji line of the index is marked on its words.
        let r = DeepSearch.now.search("🤝", pass: .entered)
        for g in r.groups { for h in g.hits {
            let s = Array(h.line.text.unicodeScalars)
            for m in h.spans { XCTAssertTrue(m.end <= s.count && m.start < m.end) }
        } }
    }
}

/// search-index.json, format 2: decoding the fixture, writing it out again and decoding that gives the same index and
/// the same answers; the order of keys, spacing and unknown fields change nothing.
final class DeepSearchIndexTests: XCTestCase {
    static func encode(_ idx: SearchIndex) -> Data {
        func land(_ l: SearchIndex.Landing?) -> Any {
            switch l {
            case .literal(let s)?: return s
            case let .range(id, prefix, first, last)?: return [id, prefix, first, last] as [Any]
            case nil: return NSNull()
            }
        }
        var pieces: [[String: Any]] = []
        for p in idx.pages {
            var o: [String: Any] = ["id": p.id, "t": p.title, "u": p.path, "k": p.kind, "a": p.anchors,
                                    "h": p.headings.map { [$0.text, $0.anchor, $0.isChapter ? 1 : 0, $0.near] as [Any] },
                                    "s": p.sentences.map { [$0.text, $0.heading, $0.linkWords, $0.anchor, $0.prefix] as [Any] }]
            if let n = p.number { o["n"] = n }
            if let x = p.parent { o["of"] = x }
            if let x = p.label { o["l"] = x }
            if let x = p.card { o["b"] = x }
            if p.headings.allSatisfy({ $0.landing != nil }) && !p.headings.isEmpty { o["xh"] = p.headings.map { land($0.landing) } }
            if p.sentences.allSatisfy({ $0.landing != nil }) && !p.sentences.isEmpty { o["x"] = p.sentences.map { land($0.landing) } }
            pieces.append(o)
        }
        return try! JSONSerialization.data(withJSONObject: ["v": idx.version, "stems": idx.stems, "pieces": pieces] as [String: Any])
    }

    func testIndexRoundTripsThroughJSON() throws {
        for name in ["search-index.json", "search-index-next.json"] {
            let a = try SearchIndex.decode(Fixture.data(name))
            let b = try SearchIndex.decode(Self.encode(a))
            XCTAssertEqual(a.pages.count, b.pages.count, name)
            for (x, y) in zip(a.pages, b.pages) where x != y { XCTFail("\(name): page \(x.id) changes in a round trip") }
            XCTAssertEqual(a.stems, b.stems, name)
            XCTAssertEqual(a, b, name)
            if a != b { print("DEEP \(name) does not round-trip") }
        }
        // The engine answers the same from the written-out file.
        let again = SearchEngine(index: try SearchIndex.decode(Self.encode(try SearchIndex.decode(Fixture.data("search-index.json")))))
        for q in DeepSearch.queries(60, seed: 11) { XCTAssertEqual(again.search(q, pass: .entered), DeepSearch.now.search(q, pass: .entered), q) }
    }

    /// The decoded index holds every page, heading and sentence of the file, with their texts.
    func testDecodeKeepsEveryLineOfTheFile() throws {
        let raw = try JSONSerialization.jsonObject(with: Fixture.data("search-index.json")) as! [String: Any]
        let pieces = raw["pieces"] as! [[String: Any]]
        let idx = try SearchIndex.decode(Fixture.data("search-index.json"))
        XCTAssertEqual(idx.pages.map(\.id), pieces.map { $0["id"] as! String })
        for (p, r) in zip(idx.pages, pieces) {
            XCTAssertEqual(p.headings.map(\.text), (r["h"] as! [[Any]]).map { $0[0] as! String }, p.id)
            XCTAssertEqual(p.sentences.map(\.text), (r["s"] as! [[Any]]).map { $0[0] as! String }, p.id)
            XCTAssertEqual(p.card, r["b"] as? String, p.id)
            XCTAssertEqual(p.url, URL(string: r["u"] as! String, relativeTo: SiteURL.root)!.absoluteURL, p.id)
        }
        XCTAssertEqual(idx.stems.count, (raw["stems"] as! [String: Any]).count)
    }

    /// A page whose address holds a space, an accent or a "#" stays searchable, as on the website (`new URL(p.url,
    /// siteRoot)` takes any of them).
    func testPageWithAnUnusualAddressIsKept() throws {
        var top = try JSONSerialization.jsonObject(with: Fixture.data("search-index.json")) as! [String: Any]
        var pieces = top["pieces"] as! [[String: Any]]
        let i = pieces.firstIndex { $0["id"] as? String == "who-learns-faster-a-toddler-or-a-chatbot" }!
        for u in ["why so much data/toddler.html", "pourquoi/tout-petit-\u{E9}t\u{E9}.html", "why-so-much-data/toddler.html?x=1#top", "100%/toddler.html"] {
            pieces[i]["u"] = u
            top["pieces"] = pieces
            let idx = try SearchIndex.decode(try JSONSerialization.data(withJSONObject: top))
            if !idx.pages.contains(where: { $0.id == "who-learns-faster-a-toddler-or-a-chatbot" }) { print("DEEP page with address \"\(u)\" is dropped from the search") }
            XCTAssertEqual(idx.pages.count, pieces.count, u)
            XCTAssertEqual(SearchEngine(index: idx).search("toddler", pass: .entered).countLine, "8 results", u)
        }
    }

    /// Key order, spacing and fields the app does not know change nothing.
    func testKeyOrderSpacingAndUnknownFieldsChangeNothing() throws {
        let data = Fixture.data("search-index.json")
        let a = try SearchIndex.decode(data)
        var top = try JSONSerialization.jsonObject(with: data) as! [String: Any]
        top["future"] = ["x": 1]
        top["pieces"] = (top["pieces"] as! [[String: Any]]).map { var p = $0; p["zz"] = [1, 2, 3]; p["w"] = "new"; return p }
        for opts: JSONSerialization.WritingOptions in [[.sortedKeys], [.prettyPrinted], [.sortedKeys, .prettyPrinted]] {
            let b = try SearchIndex.decode(try JSONSerialization.data(withJSONObject: top, options: opts))
            XCTAssertEqual(a, b, "\(opts)")
        }
    }
}

/// SearchLayout's promises, for lines of every length and every place of the first match, and for runs of chapters.
final class DeepSearchLayoutTests: XCTestCase {
    /// For every length from 0 to 600 scalars and first matches all along the line: a line of 240 or fewer is left
    /// alone; a longer one is at most 240 plus an ellipsis at each cut end, is a piece of the line, cut at a space
    /// where one is near, shows its first match, and its marks sit on the same letters as before.
    func testCutLineKeepsItsPromisesForEveryLength() {
        var r = DeepRandom(21)
        let pieces = ["a", "bc", "def", "ghij", "🧠", "e\u{301}", "שלום", "x", "lmnopq", "—", "\u{200B}"]
        var bad: [String] = []
        func fail(_ s: String) { if bad.count < 20 { bad.append(s) } }
        for len in 0...600 {
            var s: [Unicode.Scalar] = []
            while s.count < len {
                s += r.pick(pieces).unicodeScalars
                if r.chance(0.7) { s.append(" ") }
                if r.chance(0.01) { s += Array(repeating: Unicode.Scalar(UInt8(122)), count: 80 + r.int(200)) }
            }
            s = Array(s.prefix(len))
            let text = String(String.UnicodeScalarView(s))
            let n = s.count
            for at in stride(from: 0, to: max(1, n), by: max(1, n / 23)) where n > 0 {
                let e1 = min(n, at + 1 + r.int(15))
                var spans = [MatchSpan(start: at, end: e1)]
                if e1 + 5 < n { let a2 = e1 + 1 + r.int(n - e1 - 1); spans.append(MatchSpan(start: a2, end: min(n, a2 + 1 + r.int(9)))) }
                let cut = SearchLayout.snippet(text, spans)
                let o = Array(cut.text.unicodeScalars)
                let tag = "len \(n), match \(at)..<\(e1)"
                if n <= 240 { if cut.text != text || cut.spans != spans { fail("changed a short line: \(tag)") }; continue }
                let pre = o.first == "\u{2026}" && s.first != "\u{2026}", post = o.last == "\u{2026}" && s.last != "\u{2026}"
                let body = Array(o.dropFirst(pre ? 1 : 0).dropLast(post ? 1 : 0))
                if body.count > 240 { fail("\(body.count) scalars: \(tag)"); continue }
                // the piece of the line it shows
                // where the piece starts: at most 70 scalars before the first match (search.js `marked`)
                var from = -1
                for f in max(0, at - 70)...at where f + body.count <= n && (f > 0) == pre && (f + body.count < n) == post {
                    var same = true
                    for j in 0..<body.count where s[f + j] != body[j] { same = false; break }
                    if same { from = f; break }
                }
                if from < 0 { fail("not a piece of the line near its first match: \(tag)"); continue }
                let to = from + body.count
                if pre && s[from - 1] != " " && s[max(0, at - 70)..<at].contains(" ") { fail("cut inside a word at the start: \(tag)") }
                if post && s[to] != " " && e1 + 1 < to && s[(e1 + 1)..<to].contains(" ") { fail("cut inside a word at the end: \(tag)") }
                let shift = (pre ? 1 : 0) - from
                guard let m = cut.spans.first, m.start == at + shift else { fail("first match not shown: \(tag)"); continue }
                var last = 0
                for m in cut.spans {
                    if !(m.start >= last && m.start < m.end && m.end <= o.count - (post ? 1 : 0) && m.start >= (pre ? 1 : 0)) { fail("mark \(m) out of place: \(tag)"); break }
                    if Array(o[m.start..<m.end]) != Array(s[(m.start - shift)..<(m.end - shift)]) { fail("mark moved: \(tag)"); break }
                    last = m.end
                }
                let kept = spans.filter { max($0.start, from) < min($0.end, to) }.count
                if kept != cut.spans.count { fail("\(cut.spans.count) marks kept of \(kept) visible: \(tag)") }
            }
        }
        if let f = bad.first { print("DEEP " + f) }
        XCTAssertEqual(bad, [])
    }

    /// Rows: one per shown line in order, a chapter's name only at the start of its run, a matched chapter heading
    /// alone and marked, a line that is its chapter's name never twice.
    func testRowsKeepTheirPromises() {
        var r = DeepRandom(22)
        let chapters: [String?] = [nil, "I. Start", "II. Next", "Notes"]
        for round in 0..<3000 {
            var hits: [SearchHit] = []
            for _ in 0..<r.int(12) {
                let ch = r.pick(chapters)
                let kind = r.int(6)
                let line: SearchLine
                if kind == 0, let c = ch {
                    line = SearchLine(text: c, isHeading: true, isCard: false, chapter: nil, chapterFragment: nil, fragment: "", headingID: nil)
                } else if kind == 1, let c = ch {
                    line = SearchLine(text: c.uppercased(), isHeading: false, isCard: false, chapter: c, chapterFragment: "c", fragment: "", headingID: nil)
                } else {
                    line = SearchLine(text: "line \(r.int(1000)) words", isHeading: kind == 2, isCard: false, chapter: ch, chapterFragment: ch == nil ? nil : "c", fragment: "", headingID: nil)
                }
                hits.append(SearchHit(line: line, spans: [MatchSpan(start: 0, end: 1)]))
            }
            let rows = SearchLayout.rows(hits)
            let tag = "round \(round)"
            XCTAssertLessThanOrEqual(rows.count, hits.count, tag)
            var at = -1
            var run: String?? = .none
            for row in rows {
                guard let i = hits[(at + 1)...].firstIndex(where: { $0 == row.hit }) else { XCTFail("row out of order: \(tag)"); break }
                // the lines skipped since the last row were in the run already open, so they change no run
                at = i
                let l = row.hit.line
                let own = l.isHeading && l.chapter == nil
                let ch = own ? l.text : l.chapter
                let fresh: Bool
                if case .some(let prev) = run { fresh = prev != ch } else { fresh = true }
                run = .some(ch)
                if row.chapterIsHit { XCTAssertTrue(own && row.text == nil && row.chapter == l.text && row.spans == row.hit.spans, tag) }
                if row.text == nil {
                    // a chapter heading or a line that is its chapter's name: alone, and only at the start of a run
                    XCTAssertEqual(row.chapter, ch, tag)
                    XCTAssertTrue(fresh, "a chapter alone inside its run: \(tag)")
                } else {
                    XCTAssertEqual(row.text, l.text, tag)
                    XCTAssertEqual(row.spans, row.hit.spans, tag)
                    XCTAssertFalse(row.chapterIsHit, tag)
                    // the chapter's name is written once, above the first line of a run
                    XCTAssertEqual(row.chapter, fresh ? ch : nil, tag)
                }
            }
        }
    }

    /// The rows of real answers: a line of 240 characters or fewer is shown whole with its marks.
    func testRowsOfRealAnswersShowShortLinesWhole() {
        for q in DeepSearch.queries(150, seed: 23) {
            for g in DeepSearch.now.search(q, pass: .entered).groups {
                for row in SearchLayout.rows(g.hits) where row.text != nil && row.hit.line.text.unicodeScalars.count <= SearchLayout.snip {
                    XCTAssertEqual(row.text, row.hit.line.text, q)
                    XCTAssertEqual(row.spans, row.hit.spans, q)
                }
            }
        }
    }
}

/// Worst cases for speed, on a fresh engine (no nearest word kept from before). The budgets are for this test's
/// debug build on a shared Linux runner, some 20 times the phone budget of 50 ms (README, "Speed"): they catch a
/// query that stalls the field, not a slow one.
final class DeepSearchSpeedTests: XCTestCase {
    func testWorstCaseQueriesStayWithinBudget() {
        let e = SearchEngine(index: try! SearchIndex.decode(Fixture.data("search-index.json")))
        let ws = DeepSearch.words
        let long = ws.filter { $0.count >= 9 }.prefix(40)
        var cases: [String] = []
        let typos: [String] = long.map { String($0.prefix(3)) + "q" + String($0.dropFirst(4)) }
        cases.append(typos.joined(separator: " "))                                   // 40 typos to look up
        cases.append(ws.prefix(60).joined(separator: " "))                            // 60 common words
        cases.append("\"" + ws.prefix(40).joined(separator: " ") + "\"")              // a 40-word phrase
        let phrases: [String] = ws.prefix(20).map { "\"" + $0 + " the\"" }
        cases.append(phrases.joined(separator: " "))                                  // 20 phrases
        cases += ["consciousnessmachine", "artificialmindstoddlerchatbot", "phphphphphph", "ffffffffff", "the", "the the the", "th", "e e e e e"]
        cases.append(String(repeating: "toddler ", count: 200))
        let numbered: [String] = (0..<300).map { "w" + String($0) + "x" }
        cases.append(numbered.joined(separator: " "))
        var worst = (ms: 0.0, q: "")
        _ = e.search("warm", pass: .entered)   // the first search's one-time costs are not a query's
        for q in cases {
            for p in DeepSearch.passes {
                let t0 = Date()
                _ = e.search(q, pass: p)
                let ms = Date().timeIntervalSince(t0) * 1000
                if ms > worst.ms { worst = (ms, "[\(p)] " + q) }
                if ms > 3000 { print("DEEP slow: \(Int(ms)) ms for [\(p)] \"\(DeepSearch.shown(q, 80))\"") }
                XCTAssertLessThan(ms, 3000, "[\(p)] \(q.prefix(60))")
            }
        }
        print("slowest worst case: \(Int(worst.ms)) ms (\(worst.q.prefix(60)))")
    }

    /// Every two-letter start typed alone (the field's first results: up to 120 longer words each). The engine is
    /// made and warmed first (its first search pays for loading the index, which is not a query's cost: "aa" took
    /// 1.9 s under ASan for that alone), and each start's cost is the median of three, so one slow moment on a shared
    /// runner is not a slow query.
    func testEveryTwoLetterStartIsQuick() {
        let letters = Array("abcdefghijklmnopqrstuvwxyz")
        _ = DeepSearch.now.search("zz", pass: .typing)
        var total = 0.0, worst = (ms: 0.0, q: "")
        for a in letters { for b in letters {
            let q = String([a, b])
            let runs = (0..<3).map { _ -> Double in
                let t0 = Date()
                _ = DeepSearch.now.search(q, pass: .typing)
                return Date().timeIntervalSince(t0) * 1000
            }.sorted()
            let ms = runs[1]
            total += ms
            if ms > worst.ms { worst = (ms, q) }
        } }
        print("two-letter starts: \(Int(total)) ms for 676, slowest \(Int(worst.ms)) ms (\(worst.q))")
        if worst.ms >= 1500 { print("DEEP slow two-letter start \"\(worst.q)\": \(Int(worst.ms)) ms") }
        XCTAssertLessThan(worst.ms, 1500)
        XCTAssertLessThan(total, 60_000)
    }
}
