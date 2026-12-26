import XCTest
@testable import AMCore

/// The list Search shows: the site map, and what is left of it when a word is typed.
final class SiteOutlineTests: XCTestCase {
    static let index = try! IndexDecoder.decode(Data(contentsOf: StarterTests.starter.appendingPathComponent("app.json")))
    static let engine = SearchEngine(index: try! SearchIndex.decode(Data(contentsOf: StarterTests.starter.appendingPathComponent("search-index.json"))))
    private var outline: SiteOutline { SiteOutline(index: Self.index) }

    private func found(_ q: String, expanded: Set<String> = []) -> (results: SearchResults, items: [OutlineItem]) {
        let r = Self.engine.searchForReader(q, pass: .paused)
        return (r, OutlineLayout.matches(outline, r, expanded: expanded))
    }

    func testTheMapHasTwelveNumberedArticlesAndTheirParts() throws {
        let o = outline
        XCTAssertEqual(o.articles.filter { !$0.number.isEmpty }.map(\.number), (1...12).map(String.init))
        XCTAssertEqual(o.articles.suffix(2).map(\.title), ["About Artificial Minds", "Privacy Policy"])
        let two = o.articles[1]
        XCTAssertEqual(two.rows.map(\.number), ["I", "II", "III", "IV", "1", "2", "3", "4", "5"])
        XCTAssertEqual(two.rows.filter { $0.part == .experiments }.count, 5)
        let five = o.articles[4].rows.filter { $0.part == .appendix }
        XCTAssertEqual(five.map(\.number), ["A", "B", "C"])
        XCTAssertEqual(five.map(\.title), ["Most-visited tools", "Sources", "Timeline"])
        XCTAssertEqual(o.articles[3].rows.filter { $0.part == .appendix }.map(\.title), ["Sources"])
        XCTAssertEqual(o.articles[0].rows.map(\.title), ["The story behind it", "The Collection"])
        XCTAssertTrue(two.rows[1].url.absoluteString.hasSuffix("can-artificial-minds-feel.html#ch2"))
    }

    func testTheTwelveNetworksStandUnderTheirChapter() {
        let rows = outline.articles[10].rows.filter { $0.part == .chapters }
        XCTAssertEqual(rows.map(\.number), ["I", "II"] + (1...12).map(String.init) + ["III", "IV"])
        XCTAssertEqual(rows.filter(\.nested).count, 12)
        XCTAssertEqual(rows.first { $0.nested }?.title, "Recognise a song")
        // Nothing else on the site is nested.
        XCTAssertEqual(outline.articles.flatMap(\.rows).filter(\.nested).count, 12)
    }

    func testTheMapDrawsARuleBetweenArticlesOnly() {
        let items = OutlineLayout.map(outline)
        XCTAssertEqual(items.filter { $0.kind == .article }.count, 14)
        XCTAssertEqual(items.filter { $0.kind == .rule }.count, 13)
        for (i, item) in items.enumerated() where item.kind == .rule { XCTAssertEqual(items[i + 1].kind, .article) }
        XCTAssertEqual(Set(items.map(\.id)).count, items.count)
    }

    func testMemoryShrinksTheMap() throws {
        let (r, items) = found("memory")
        XCTAssertEqual(r.countLine, "33 results")
        XCTAssertEqual(items.filter { $0.kind == .article }.map(\.number), ["2", "4", "6", "7", "9", "10", "12"])
        let four = outline.articles[3].id
        XCTAssertEqual(items.first { $0.kind == .more && $0.articleID == four }?.text, "Show 11 more")
        XCTAssertEqual(items.filter { $0.kind == .sentence && $0.articleID == four }.count, 3)
        let all = found("memory", expanded: [four]).items
        XCTAssertEqual(all.filter { $0.kind == .sentence && $0.articleID == four }.count, 14)
        XCTAssertFalse(all.contains { $0.kind == .more && $0.articleID == four })
    }

    /// The counts on the cards are the count over the list, part by part, and the site map has none.
    func testTheCountsOnTheCardsMakeTheTotal() {
        XCTAssertTrue(OutlineLayout.map(outline).allSatisfy { $0.count == 0 })
        for q in ["memory", "light", "octopus", "sources", "privacy", "the", "\"A Likely Story\""] {
            let (r, items) = found(q)
            XCTAssertEqual(items.map(\.count).reduce(0, +), r.total, q)
            for item in items { XCTAssertEqual(item.count > 0, item.kind == .article, "\(q): \(item.text)") }
        }
        XCTAssertEqual(SearchWords.counted(1), "1 result")
        XCTAssertEqual(SearchWords.counted(1234), "1,234 results")
    }

    /// Among results the chapters need no name over them, unless another group stands over them already.
    func testChaptersHaveTheirNameOnlyAfterAnotherGroup() {
        XCTAssertFalse(found("memory").items.contains { $0.text == "Chapters" && $0.kind == .label })
        for q in ["memory", "light", "sources", "mirror", "reader"] {
            for a in Dictionary(grouping: found(q).items, by: \.articleID).values {
                let labels = a.filter { $0.kind == .label }.map(\.text)
                if let k = labels.firstIndex(of: "Chapters") { XCTAssertGreaterThan(k, 0, q) }
            }
        }
    }

    /// Everything the engine found is in the list, once, for many words.
    func testNothingFoundIsLost() {
        let ids = Set(outline.articles.map(\.id) + Self.engine.pages.map { "other-" + $0.id })
        for q in ["memory", "light", "message", "attention", "appendix", "sources", "experiment", "folding", "the", "wet", "network",
                  "still point", "artificial minds", "mirror search", "collection", "octopus", "privacy", "glossary", "transformer"] {
            let (r, items) = found(q, expanded: ids)
            XCTAssertEqual(Set(items.map(\.id)).count, items.count, "\(q): each row once")
            let sentences = items.filter { $0.kind == .sentence }.map { $0.line!.text }
            let names = Set(items.filter { [.article, .section, .label].contains($0.kind) }.map { SiteOutline.fold($0.text) })
            for g in r.groups {
                for h in g.hits where !sentences.contains(h.line.text) {
                    let name = SiteOutline.fold(SiteOutline.lettered(h.line.text).title)
                    XCTAssertTrue(names.contains(name), "\(q): \(h.line.text)")
                }
            }
            XCTAssertFalse(items.contains { $0.kind == .more }, q)
            let numbers = items.filter { $0.kind == .article }.compactMap { Int($0.number) }
            XCTAssertEqual(numbers, numbers.sorted(), "\(q): the articles keep their order")
            for item in items {
                for s in item.spans { XCTAssertLessThanOrEqual(s.end, item.text.unicodeScalars.count, "\(q): \(item.text)") }
            }
        }
    }

    func testFourMatchesShowWholeAndFiveShowThree() {
        for q in ["memory", "light", "attention", "robot", "court", "sleep", "language"] {
            let (_, short) = found(q)
            let every = found(q, expanded: Set(short.map(\.articleID))).items
            for a in Set(short.map(\.articleID)) {
                let n = { (items: [OutlineItem]) in items.filter { $0.kind == .sentence && $0.articleID == a }.count }
                XCTAssertEqual(n(short), n(every) <= 4 ? n(every) : 3, "\(q) \(a)")
                XCTAssertEqual(short.contains { $0.kind == .more && $0.articleID == a }, n(every) > 4, "\(q) \(a)")
            }
        }
    }

    func testAnExperimentWithTheWordInItsTitleComesFirst() throws {
        let items = found("light").items
        let two = items.filter { $0.articleID == outline.articles[1].id && ($0.kind == .label || $0.kind == .section) }
        XCTAssertEqual(two.first?.text, "Experiments")
        XCTAssertEqual(two.dropFirst().first?.text, "Where the Light Begins")
        XCTAssertFalse(two[1].spans.isEmpty)
        XCTAssertEqual(items.filter { $0.text == "Where the Light Begins" }.count, 1)
    }

    func testANetworkThatMatchesKeepsItsChapterOverIt() throws {
        let items = found("scroll").items.filter { $0.articleID == outline.articles[10].id }
        let k = try XCTUnwrap(items.firstIndex { $0.text == "Decipher a burnt scroll" })
        XCTAssertTrue(items[k].nested)
        XCTAssertTrue(items[..<k].contains { $0.kind == .section && $0.text == "The dozen networks" })
    }

    func testMarksFallOnTheWord() throws {
        let items = found("sources").items.filter { $0.kind == .section && $0.text == "Sources" }
        XCTAssertGreaterThan(items.count, 5)
        XCTAssertTrue(items.allSatisfy { $0.spans == [MatchSpan(start: 0, end: 7)] })
    }
}
