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

    /// The numbers are those that each page prints (the quick check holds the index against the pages). An article's own Contents has the
    /// numbered sections that its page lists, one step in, and the site map has the chapters alone.
    func testTheChaptersOfEachArticleHaveThePagesNumbers() throws {
        let numbers = outline.articles.map { $0.rows.filter { $0.part == .chapters && !$0.nested }.map { $0.number.isEmpty ? "-" : $0.number }.joined(separator: " ") }
        XCTAssertEqual(numbers.prefix(12), ["", "I II III IV", "1 2 3 4 5 -", "1 2 3 4 - -", "1 2 3 - - -", "1 2 3 4 5 6", "- 1 2 3 4 5 -", "1 2 3 -",
                                            "- - -", "1 2 3 4 5 6 7 8 -", "I II III IV", "1 2 3 4 -"])
        let law = try XCTUnwrap(Self.index.pieces.first { $0.id == "2b" }), rows = SiteOutline.rows(of: law, in: Self.index, sections: true)
        XCTAssertEqual(rows.filter { $0.part == .chapters }.map(\.number), ["1", "1.1", "1.2", "2", "2.1", "2.2", "2.3", "2.4", "2.5", "3", "3.1", "3.2", "3.3", "3.4",
                                                                             "4", "4.1", "4.2", "4.3", "5", "5.1", "5.2", ""])
        XCTAssertTrue(rows.allSatisfy { $0.section == $0.number.contains(".") && $0.nested == $0.section })
        XCTAssertEqual(rows.first { $0.number == "2.5" }?.url.fragment, "ch6b")
        XCTAssertEqual(rows.filter { !$0.section }, SiteOutline.rows(of: law, in: Self.index), "without its sections it is the site map's list")
        XCTAssertEqual(law.chapters.flatMap(\.withSections).map(\.id), rows.filter { $0.part == .chapters }.map(\.id), "the page is told of each")
        var sections: [String: String] = [:]
        for p in Self.index.pieces {
            let all = SiteOutline.rows(of: p, in: Self.index, sections: true)
            XCTAssertEqual(all.filter { !$0.section }, SiteOutline.rows(of: p, in: Self.index), p.id)
            XCTAssertEqual(Set(all.map(\.id)).count, all.count, "\(p.id): each row once")
            let own = all.filter(\.section).map(\.number).joined(separator: " ")
            if !own.isEmpty { sections[p.id] = own }
        }
        XCTAssertEqual(sections, ["2b": "1.1 1.2 2.1 2.2 2.3 2.4 2.5 3.1 3.2 3.3 3.4 4.1 4.2 4.3 5.1 5.2", "4": "1.1 1.2 1.3 2.1 2.2 2.3 2.4 2.5 3.1 3.2",
                                  "6b": "1.1 1.2 1.3 2.1 2.2 2.3 3.1 3.2", "10": "1.1 1.2 2.1 2.2 3.1 3.2 3.3 4.1 4.2"])
    }

    /// An index that knows no sections and no numbers gives the chapters as before. A section without a title or an id is left out.
    func testAnIndexWithoutSectionsStillWorks() throws {
        func law(_ change: ([String: Any]) -> [String: Any]) throws -> [SiteOutline.Row] {
            var top = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(contentsOf: StarterTests.starter.appendingPathComponent("app.json"))) as? [String: Any])
            Fixture.piece(&top, "2b") { $0["chapters"] = ($0["chapters"] as? [[String: Any]] ?? []).map(change) }
            let index = try IndexDecoder.decode(JSONSerialization.data(withJSONObject: top))
            return SiteOutline.rows(of: try XCTUnwrap(index.pieces.first { $0.id == "2b" }), in: index, sections: true).filter { $0.part == .chapters }
        }
        let old = try law { c in c.filter { $0.key == "title" || $0.key == "id" } }
        XCTAssertEqual(old.map(\.id), ["sec1", "sec2", "sec3", "sec4", "sec5", "conclusion"])
        XCTAssertTrue(old.allSatisfy { $0.number.isEmpty && !$0.nested })
        let odd = try law { c in c.merging(["sections": [["num": "9.1", "title": "Good", "id": (c["id"] as? String ?? "") + "-a"], ["title": "", "id": "x"], ["num": "9.3"], 7] as [Any]]) { $1 } }
        XCTAssertEqual(odd.count, 12)
        XCTAssertEqual(odd.filter(\.section).map(\.title), Array(repeating: "Good", count: 6))
        XCTAssertEqual(try law { c in c.merging(["sections": "no list"]) { $1 } }.count, 6)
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

    /// A hair line stands over every row but the first of its group, and the line under a card knows it.
    func testTheFirstRowOfEachGroupIsKnown() throws {
        for items in [OutlineLayout.map(outline), found("memory").items, found("light").items] {
            var open = false
            for (i, item) in items.enumerated() {
                if item.kind == .article || item.kind == .label { open = false }
                if item.kind == .section { XCTAssertEqual(item.first, !open, item.id); open = true }
                XCTAssertEqual(item.underCard, i > 0 && items[i - 1].kind == .article, item.id)
            }
        }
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
