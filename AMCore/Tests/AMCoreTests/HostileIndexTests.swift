import XCTest
@testable import AMCore

/// The two files the app reads from the network, app.json and search-index.json, damaged in every way a bad
/// publish, a proxy or a half-finished download could damage them. The rule (technical design, section 6): a bad
/// file is refused or read in part, and the app never crashes on it. A crash here shows as this test process
/// stopping, which `swift test --parallel` reports against the test that was running.
final class HostileIndexTests: XCTestCase {
    static let goodApp = Fixture.appJSON
    static let goodSearch = Fixture.data("search-index.json")

    /// Values of every kind, for putting in the place of a field.
    static var junk: [Any] { [NSNull(), 0, -1, 1.5, 1e300, -1e300, Int64.max, "", " ", "x", "../../etc/passwd",
                              "javascript:alert(1)", "https://evil.example/x.html", String(repeating: "a", count: 10_000),
                              true, [Any](), [NSNull()], [String: Any](), ["nested": ["deeper": [1, 2, 3]]]] }

    // MARK: app.json

    func testTruncatedAndEmptyAppJSONIsRefusedNotCrashed() {
        let good = Data(String(decoding: Self.goodApp, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines).utf8)
        for cut in [0, 1, 2, 10, 100, good.count / 3, good.count / 2, good.count - 2, good.count - 1] {
            XCTAssertThrowsError(try IndexDecoder.decode(good.prefix(cut)), "cut at \(cut)")
        }
        for text in ["", " ", "null", "[]", "[1,2]", "\"app\"", "42", "{}", "{\"schema\":1}", "<html>Bad gateway</html>",
                     "\u{FEFF}{}", String(repeating: "[", count: 5_000) + String(repeating: "]", count: 5_000)] {
            XCTAssertThrowsError(try IndexDecoder.decode(Data(text.utf8)), text.prefix(30) + "")
        }
    }

    /// A schema number too large for Int must be refused like any unknown schema, not crash the conversion.
    func testHugeSchemaNumberIsRefused() {
        for schema: Any in [1e19, 1e300, 9.3e18, Double(Int.max)] {
            let data = Fixture.appJSON { $0["schema"] = schema }
            XCTAssertThrowsError(try IndexDecoder.decode(data), "schema \(schema)")
        }
        for schema: Any in ["99999999999999999999", "-1", "1e3", "", "one", "1.2.3"] {
            let data = Fixture.appJSON { $0["schema"] = schema }
            _ = try? IndexDecoder.decode(data)   // refused or read; never a crash
        }
    }

    /// Every field of every piece and picture, and every top-level field, replaced by every kind of junk.
    func testEveryFieldReplacedByJunk() throws {
        let top = try JSONSerialization.jsonObject(with: Self.goodApp) as! [String: Any]
        var tried = 0, read = 0
        func attempt(_ t: [String: Any]) {
            guard let d = try? JSONSerialization.data(withJSONObject: t) else { return }
            tried += 1
            if let idx = try? IndexDecoder.decode(d) {
                read += 1
                // Whatever is read must be usable: lists, links and the offline plan built from it.
                let router = LinkRouter(index: idx)
                for p in idx.pieces.prefix(3) { _ = router.route(p.url) }
                _ = HomeList.cards(idx)
                _ = LatestList.sections(idx, lastVisit: nil)
                _ = ExperimentList.groups(idx)
                _ = GalleryGrid.rows(idx.pictures, width: 390)
            }
        }
        // "schema" has its own test (a huge number crashes the reader), so it is left out here.
        for key in top.keys where key != "schema" { for j in Self.junk { var t = top; t[key] = j; attempt(t) } }
        for list in ["pieces", "pictures"] {
            guard let items = top[list] as? [[String: Any]], let first = items.first else { continue }
            for field in first.keys {
                for j in Self.junk {
                    var t = top
                    var copy = items
                    copy[0][field] = j
                    copy[copy.count - 1][field] = j
                    t[list] = copy
                    attempt(t)
                }
                var t = top; var copy = items; copy[0].removeValue(forKey: field); t[list] = copy; attempt(t)
            }
        }
        print("hostile app.json: \(tried) damaged files, \(read) read in part, the rest refused")
        XCTAssertGreaterThan(tried, 500)
    }

    /// Nothing from a damaged index may point the app off the site or at a file name outside the store.
    func testDamagedFieldsNeverLeaveTheSite() throws {
        let evil = ["https://evil.example/x.html", "//evil.example/x.html", "javascript:alert(1)", "file:///etc/passwd",
                    "https://artificial-minds.org.evil.example/x.html", "https://artificial-minds.org@evil.example/x.html"]
        for e in evil {
            let data = Fixture.appJSON { top in
                Fixture.piece(&top, "10") { $0["url"] = e; $0["hash"] = "../../../../Library/Preferences/x" }
                var g = top["gallery"] as! [String: Any]; g["url"] = e; top["gallery"] = g
            }
            guard let idx = try? IndexDecoder.decode(data) else { continue }
            for p in idx.pieces {
                XCTAssertTrue(SiteURL.isOwn(p.url), "\(e) gave \(p.url)")
                if let h = p.hash { XCTAssertTrue(h.count == 64 && h.allSatisfy(\.isHexDigit), "hash \(h)") }
            }
            if let g = idx.gallery { XCTAssertTrue(SiteURL.isOwn(g.url), "gallery \(g.url)") }
        }
    }

    // MARK: search-index.json

    func testTruncatedSearchIndexIsRefused() {
        let good = Data(String(decoding: Self.goodSearch, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines).utf8)
        for cut in [0, 1, 50, good.count / 2, good.count - 1] {
            XCTAssertThrowsError(try SearchIndex.decode(good.prefix(cut)), "cut at \(cut)")
        }
        for text in ["{}", "{\"v\":2}", "{\"v\":2,\"pieces\":[]}", "{\"v\":3,\"pieces\":[{}]}", "{\"v\":\"2\"}", "[]"] {
            XCTAssertThrowsError(try SearchIndex.decode(Data(text.utf8)), text)
        }
    }

    /// Every field of the first pages and of their headings and sentences replaced by junk, then searched.
    func testDamagedSearchIndexStillSearches() throws {
        var top = try JSONSerialization.jsonObject(with: Self.goodSearch) as! [String: Any]
        // The first two pages and the last, so each damaged index reads quickly.
        let all = top["pieces"] as! [[String: Any]]
        let pieces = [all[0], all[1], all[all.count - 1]]
        top["pieces"] = pieces
        let numbers: [Any] = [NSNull(), -1, -999_999, 999_999, 1e300, "-9223372036854775808", "9223372036854775807",
                              "x", [Any](), [String: Any]()]
        var tried = 0
        func run(_ t: [String: Any]) {
            guard let d = try? JSONSerialization.data(withJSONObject: t), let idx = try? SearchIndex.decode(d) else { return }
            tried += 1
            let e = SearchEngine(index: idx)
            for q in ["mind", "artificial minds", "\"a machine\"", "todler", "rain"] { _ = e.search(q, pass: .entered) }
        }
        for i in [0, 1, pieces.count - 1] {
            for field in pieces[i].keys {
                for j in Self.junk { var t = top; var c = pieces; c[i][field] = j; t["pieces"] = c; run(t) }
            }
            // Positions inside a heading [text, anchor, chapter, near] and a sentence [text, heading, words, anchor, prefix].
            for (list, width) in [("h", 4), ("s", 5)] {
                guard let rows = pieces[i][list] as? [[Any]], !rows.isEmpty else { continue }
                for pos in 0..<width {
                    for n in numbers {
                        var row = rows[0]
                        while row.count <= pos { row.append(0) }
                        row[pos] = n
                        var c = pieces; var rs = rows; rs[0] = row; c[i][list] = rs
                        var t = top; t["pieces"] = c; run(t)
                    }
                }
            }
        }
        print("hostile search index: \(tried) damaged indexes read and searched")
        XCTAssertGreaterThan(tried, 100)
    }
}
