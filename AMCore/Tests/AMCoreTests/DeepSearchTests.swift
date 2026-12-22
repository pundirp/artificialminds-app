import Foundation
import XCTest
@testable import AMCore

/// Shared by the deep search tests: the engines, the fixtures made by Tests/tools/deep-search.mjs from the website's
/// own site-map/search.js, and the answer written as one string exactly as that script writes it.
enum DeepSearch {
    static let now = SearchParityTests.engine
    static let next = SearchEngine(index: try! SearchIndex.decode(Fixture.data("search-index-next.json")))

    struct Expected: Decodable {
        struct Family: Decodable { let name: String; let index: String; let passes: String; let cases: [[String]] }
        let families: [Family]
    }
    struct Text: Decodable {
        let fold: [[Int]]
        let spaces: [Int]
        let enc: [[String]]
        let landing: [[JSONValue]]
        let cuts: [[JSONValue]]
        let rows: [[String]]
    }
    static let expected = Fixture.json("deep-search-expected.json", as: Expected.self)
    static let text = Fixture.json("deep-search-text.json", as: Text.self)

    static func pass(_ c: Character) -> SearchPass { c == "t" ? .typing : c == "p" ? .paused : .entered }

    static let A = "\u{1}", G = "\u{2}", H = "\u{3}"

    static func kind(_ s: SearchStatus) -> String {
        switch s {
        case .tooShort: return "tooShort"
        case .quiet: return "quiet"
        case .results: return "results"
        case .noMatch: return "noMatch"
        case .loading: return "loading"
        case .failed: return "failed"
        }
    }

    static func spans(_ s: [MatchSpan]) -> String { s.map { "\($0.start)-\($0.end)" }.joined(separator: ",") }

    /// The whole answer, as deep-search.mjs `canonical` writes the website's.
    static func canonical(_ r: SearchResults) -> String {
        var out = kind(r.status) + A + r.noteLine + A + r.countLine + A + String(r.total)
        for g in r.groups {
            out += G + g.page.id + A + String(g.hits.count) + A + (g.named ? "1" : "0") + A + g.page.number + A + g.page.context + A
                + spans(g.titleSpans) + A + spans(g.contextSpans)
            for h in g.hits {
                let l = h.line
                out += H + l.text + A + l.fragment + A + (l.isHeading ? "1" : "0") + A + (l.isCard ? "1" : "0") + A + (l.chapter ?? "") + A
                    + (l.chapterFragment ?? "") + A + spans(h.spans)
            }
        }
        return out
    }

    /// FNV-1a, 32 bits, over UTF-16 code units, as deep-search.mjs `hash`.
    static func hash(_ s: String) -> String {
        var h: UInt32 = 0x811c9dc5
        for u in s.utf16 { h ^= UInt32(u); h = h &* 0x01000193 }
        let x = String(h, radix: 16)
        return String(repeating: "0", count: 8 - x.count) + x
    }

    /// A query as Swift source, so it can be pasted back into a test.
    static func shown(_ q: String, _ n: Int = 120) -> String {
        let s = q.unicodeScalars.map { $0.isASCII && $0.value >= 32 && $0.value != 92 ? String($0) : String(format: "\\u{%X}", $0.value) }.joined()
        return s.count > n ? String(s.prefix(n)) + "…" : s
    }

    /// Runs one family (or the cases `keep` chooses) and fails with the queries that answer otherwise than the website.
    static func run(_ name: String, keep: (Int) -> Bool = { _ in true }, only: Character? = nil, file: StaticString = #filePath, line: UInt = #line) {
        guard let fam = expected.families.first(where: { $0.name == name }) else { return XCTFail("no family \(name)", file: file, line: line) }
        let engine = fam.index == "next" ? next : now
        var bad: [(q: String, pass: Character, mine: String)] = []
        var n = 0
        for (i, c) in fam.cases.enumerated() where keep(i) {
            let q = c[0]
            for (k, p) in fam.passes.enumerated() where only == nil || only == p {
                n += 1
                let r = engine.search(q, pass: pass(p))
                let mine = canonical(r)
                if hash(mine) != c[k + 1] { bad.append((q, p, mine)) }
            }
        }
        print("deep search \(name)\(only.map { " [\($0)]" } ?? ""): \(n - bad.count)/\(n) answers as the website's")
        guard !bad.isEmpty else { return }
        let small = bad.min { $0.q.utf16.count != $1.q.utf16.count ? $0.q.utf16.count < $1.q.utf16.count : $0.q < $1.q }!
        print("DEEP \(name) [\(small.pass)] \"\(shown(small.q))\": app says \(shown(small.mine.replacingOccurrences(of: A, with: " | ").replacingOccurrences(of: G, with: " || ").replacingOccurrences(of: H, with: " ## "), 300))")
        XCTFail("\(bad.count) of \(n) answers differ from the website's in \(name)", file: file, line: line)
        for b in bad.prefix(6) {
            let mine = b.mine.replacingOccurrences(of: A, with: " | ").replacingOccurrences(of: G, with: " || ").replacingOccurrences(of: H, with: " ## ")
            XCTFail("[\(b.pass)] \"\(shown(b.q))\": app \(shown(mine, 600))", file: file, line: line)
        }
    }
}

/// The app's search against the website's own search.js on query families the older parity fixtures miss:
/// every word of the vocabulary alone, every prefix of the commonest words, accents and look-alike letters,
/// punctuation inside words, numbers, quoted phrases, other search fields' operators, every kind of space,
/// long queries, typos in the paused pass (which the website's own test never runs), scripts and emoji, and the
/// next index the website publishes. Each answer is compared whole: status, both lines, count, every page with its
/// number, context and marks, and every line with its text, link, chapter and marks.
final class DeepSearchParityTests: XCTestCase {
    func testEveryVocabularyWordEnteredFirstHalf() { DeepSearch.run("vocabulary", keep: { $0 % 2 == 0 }, only: "e") }
    func testEveryVocabularyWordEnteredSecondHalf() { DeepSearch.run("vocabulary", keep: { $0 % 2 == 1 }, only: "e") }
    func testEveryVocabularyWordTypedFirstHalf() { DeepSearch.run("vocabulary", keep: { $0 % 2 == 0 }, only: "t") }
    func testEveryVocabularyWordTypedSecondHalf() { DeepSearch.run("vocabulary", keep: { $0 % 2 == 1 }, only: "t") }
    func testEveryPrefixOfTheCommonestWords() { DeepSearch.run("prefixes") }
    func testAccentsDiacriticsAndLookAlikeLetters() {
        DeepSearch.run("accents")
        for pass in [SearchPass.typing, .paused, .entered] {
            XCTAssertEqual(DeepSearch.now.search("cafe\u{301}", pass: pass),
                           DeepSearch.now.search("café", pass: pass))
            XCTAssertEqual(DeepSearch.now.search("e\u{301}", pass: pass), .empty)
        }
    }
    func testPunctuationInsideWords() { DeepSearch.run("punctuation") }
    func testNumbers() { DeepSearch.run("numbers") }
    func testQuotedPhrases() { DeepSearch.run("phrases") }
    func testOperatorsOfOtherSearchFields() { DeepSearch.run("operators") }
    func testEveryKindOfSpace() { DeepSearch.run("spaces") }
    func testLongQueries() { DeepSearch.run("long") }
    func testTyposInEveryPassIncludingThePause() { DeepSearch.run("typos") }
    func testScriptsEmojiJoinersAndLineEnds() { DeepSearch.run("scripts") }
    func testNextIndexInEveryPass() { DeepSearch.run("next") }

    /// The vocabulary is the website's: the fixture lists exactly the words the engine learnt, in the same order.
    func testVocabularyIsTheWebsites() {
        guard let fam = DeepSearch.expected.families.first(where: { $0.name == "vocabulary" }) else { return XCTFail("no vocabulary") }
        let mine = DeepSearch.now.sorted
        let theirs = fam.cases.map { $0[0] }
        if mine != theirs {
            let only = Set(mine).symmetricDifference(theirs).sorted(by: SearchText.less)
            print("DEEP vocabulary differs: \(only.prefix(10).map { DeepSearch.shown($0) })")
        }
        XCTAssertEqual(mine.count, theirs.count)
        XCTAssertEqual(mine, theirs)
    }
}

/// The text rules under search, against the website's own functions: folding of every UTF-16 unit, JavaScript's
/// spaces, the link encoding, `landing` and `directive`, the cut of a long line (`marked`), and the rows (`put`).
final class DeepSearchTextTests: XCTestCase {
    /// Rule 1: one unit in, one out, for all 65,536 units, as search.js `fold`.
    func testFoldingOfEveryUTF16UnitIsTheWebsites() {
        var want = [UInt16](0...0xFFFF)
        for p in DeepSearch.text.fold { want[p[0]] = UInt16(clamping: p[1]) }
        var bad: [Int] = []
        for c in 0...0xFFFF {
            let f = SearchText.fold([UInt16(c)])
            if f.count != 1 || f[0] != want[c] { bad.append(c) }
        }
        if let first = bad.first {
            print("DEEP fold U+\(String(UInt32(first), radix: 16)): app \(SearchText.fold([UInt16(first)]).map { String(UInt32($0), radix: 16) }), website \(String(UInt32(want[first]), radix: 16))")
        }
        XCTAssertTrue(bad.isEmpty, "\(bad.count) units fold otherwise: " + bad.prefix(40).map { "U+" + String($0, radix: 16) + "→" + String(SearchText.fold([UInt16($0)]).first ?? 0, radix: 16) + " (web " + String(want[$0], radix: 16) + ")" }.joined(separator: " "))
    }

    /// JavaScript's `\s`, unit for unit (the too-short rule, the typing rule and `trim` all use it).
    func testSpacesAreJavaScripts() {
        let js = Set(DeepSearch.text.spaces)
        let bad = (0...0xFFFF).filter { SearchText.isSpace(UInt16($0)) != js.contains($0) }
        if let first = bad.first { print("DEEP space U+\(String(first, radix: 16)): app \(SearchText.isSpace(UInt16(first))), website \(js.contains(first))") }
        XCTAssertEqual(bad, [])
        XCTAssertEqual(SearchText.trim(Array(" \u{3000}\u{FEFF}a b\u{2028}\t".utf16)), Array("a b".utf16))
    }

    /// encodeURIComponent with "-" as %2D, as the website writes a text link.
    func testLinkEncodingIsTheWebsites() {
        for c in DeepSearch.text.enc { XCTAssertEqual(SearchText.enc(c[0]), c[1], DeepSearch.shown(c[0])) }
    }

    /// search.js `landing` (the links of the index of 11 December 2026) and `directive` (older indexes).
    func testLandingAndDirectiveLinksAreTheWebsites() throws {
        for c in DeepSearch.text.landing {
            let words = try XCTUnwrap(c[0].string)
            if c.count == 3 {
                let x = c[1], want = c[2].string
                if let a = x.array, a.count == 4, let last = a[3].int, last > words.components(separatedBy: " ").count { continue }
                let got = SearchIndex.Landing.from(x)?.link(words) ?? ""
                XCTAssertEqual(got, want, "landing \(x) on \"\(words)\"")
            } else {
                let k = try XCTUnwrap(c[1].int), pre = try XCTUnwrap(c[2].string)
                XCTAssertEqual(SearchText.directive(words, k, pre), c[3].string, "directive \(k) \"\(pre)\" on \"\(words)\"")
            }
        }
    }

    /// search.js `marked(..., cut: true)`: a line over 240 characters is cut around its first match at word breaks.
    /// 400 generated lines and 44 of the site's own long sentences, cut by the website's own function.
    func testLongLinesAreCutAsTheWebsiteCutsThem() throws {
        var bad: [(String, String, String)] = []
        for c in DeepSearch.text.cuts {
            let text = try XCTUnwrap(c[0].string)
            let sp = (c[1].array ?? []).map { MatchSpan(start: $0.array![0].int!, end: $0.array![1].int!) }
            let want = try XCTUnwrap(c[2].string)
            let wantMarks = (c[3].array ?? []).map { MatchSpan(start: $0.array![0].int!, end: $0.array![1].int!) }
            let got = SearchLayout.snippet(text, sp)
            if got.text != want || got.spans != wantMarks { bad.append((text, got.text, want)) }
        }
        // The smallest case: the 241st character is a space, and an earlier space lies after the match.
        let small = "ab " + String(repeating: "c", count: 10) + " " + String(repeating: "c", count: 226) + " dd"
        let got = SearchLayout.snippet(small, [MatchSpan(start: 0, end: 2)])
        let website = String(small.prefix(240)) + "\u{2026}"
        if got.text != website {
            print("DEEP snippet(\"ab \" + 10 × c + \" \" + 226 × c + \" dd\", [0..<2]): app keeps \(got.text.count - 1) characters (\"\(got.text)\"), website 240 (the word that ends at the limit stays)")
        }
        XCTAssertEqual(got.text, website)
        XCTAssertTrue(bad.isEmpty, "\(bad.count) of \(DeepSearch.text.cuts.count) cut lines differ, e.g. app \"\(bad.first.map { String($0.1.suffix(40)) } ?? "")\", website \"\(bad.first.map { String($0.2.suffix(40)) } ?? "")\"")
    }

    /// search.js `put`: the rows of the first four pages of 370 queries (lines of 240 characters or fewer).
    func testRowsAreTheWebsites() {
        var bad: [String] = []
        for c in DeepSearch.text.rows {
            let r = DeepSearch.now.search(c[0], pass: .entered)
            let s = r.groups.prefix(4).map { g in
                SearchLayout.rows(g.hits).map { row in
                    (row.chapter ?? "\u{0}") + DeepSearch.A + (row.chapterIsHit ? "1" : "0") + DeepSearch.A + (row.text ?? "\u{0}") + DeepSearch.A + DeepSearch.spans(row.spans)
                }.joined(separator: DeepSearch.H)
            }.joined(separator: DeepSearch.G)
            if DeepSearch.hash(s) != c[1] { bad.append(c[0]) }
        }
        if let small = bad.min(by: { $0.utf16.count < $1.utf16.count }) { print("DEEP rows differ for \"\(DeepSearch.shown(small))\"") }
        XCTAssertTrue(bad.isEmpty, "rows differ for: " + bad.prefix(10).map { "\"\(DeepSearch.shown($0))\"" }.joined(separator: ", "))
    }
}
