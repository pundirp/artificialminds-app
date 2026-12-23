import XCTest

/// Each of the twelve: the tile in the menu opens it, one section in Contents and one sentence in Search land where they say.
@MainActor
final class V3PlacesTests: V3Base {
    func testArticles02to05() { run(2...5) }
    func testArticles06to09() { run(6...9) }
    func testArticles10to12() { run(10...12) }

    private func run(_ range: ClosedRange<Int>) {
        for a in v3Articles where range.contains(a.n) { contents(a); search(a) }
    }
    private func contents(_ a: V3Article) {
        open(nil, section: a.section)
        openMenu()
        let tile = app.buttons["tile-" + a.id].firstMatch
        let field = app.textFields.firstMatch.frame
        check(bring(tile, x: field.midX, top: field.maxY, foot: isPad ? field.maxY + 480 : W.height - 10), "\(a.n): its row in the menu")
        tile.tap()
        guard pageUp("\(a.n) from the menu") else { return }
        sleep(1); shot("\(a.n)-1-top")
        let first = page()
        check(num(first, "bar") == 0 && num(first, "cr") == 0, "\(a.n): no site bar, no site Continue reading")
        check(num(first, "over") <= 0, "\(a.n): the page is as wide as the screen: \(num(first, "over"))")
        if !list.exists { app.buttons["Contents"].firstMatch.tap() }
        check(list.waitForExistence(timeout: 8), "\(a.n): Contents"); sleep(1)
        shot("\(a.n)-2-contents")
        let row = app.buttons["contents-" + a.section].firstMatch, l = list.frame
        check(bring(row, x: l.midX, top: l.minY, foot: min(l.maxY, W.height - 20)), "\(a.n): the row \(a.sectionTitle)")
        row.tap(); sleep(3)
        let p = page(), y = top(p, "sec")
        shot("\(a.n)-3-section")
        check(y > 20 && y < Int(W.height * 0.4), "\(a.n): Contents lands at \(a.section): its top at \(y), page \(num(p, "y")) of \(num(p, "h"))")
        guard !a.last.isEmpty else { return }
        if !list.exists { barBack(); app.buttons["Contents"].firstMatch.tap(); _ = list.waitForExistence(timeout: 8); sleep(1) }
        let end = app.buttons["contents-" + a.last].firstMatch
        check(bring(end, x: l.midX, top: l.minY, foot: min(l.maxY, W.height - 20)), "\(a.n): the last row")
        shot("\(a.n)-4-contents-end")
        end.tap(); sleep(3)
        shot("\(a.n)-5-last")
    }
    private func search(_ a: V3Article) {
        app.terminate()
        open(nil, section: a.section)
        app.buttons["Search"].firstMatch.tap()
        search(a.phrase)
        shot("\(a.n)-6-search")
        let rows = app.buttons.matching(identifier: "search-row")
        let line = rows.matching(NSPredicate(format: "label CONTAINS[c] %@", a.phrase)).firstMatch
        guard line.waitForExistence(timeout: 8), reach(line) else { return check(false, "\(a.n): a sentence for '\(a.phrase)', \(rows.count) rows") }
        line.tap()
        guard pageUp("\(a.n) from the sentence") else { return }
        sleep(1)
        let p = page(), y = top(p, "tint")
        shot("\(a.n)-7-sentence")
        let words = (p["words"] as? String) ?? ""
        let seen = app.webViews.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", a.phrase)).allElementsBoundByIndex.contains { $0.frame.minY > 20 && $0.frame.minY < self.W.height - 40 }
        check(y > 20 && y < Int(W.height * 0.75), "\(a.n): the sentence is marked at \(y), words on the screen \(seen): \(words)")
        check(num(p, "bar") == 0 && num(p, "cr") == 0, "\(a.n): no site bar after the landing")
        app.terminate()
    }

    /// Article 1, the gallery: its introduction and one picture.
    func testGallery() {
        open(nil)
        app.buttons["Search"].firstMatch.tap()
        search("What Lay Here")
        shot("1-search-picture")
        let r = app.buttons.matching(NSPredicate(format: "identifier IN {'search-row','search-section'} AND label CONTAINS 'What Lay Here'")).firstMatch
        check(r.waitForExistence(timeout: 8) && reach(r), "the picture's row")
        r.tap(); sleep(4); shot("1-picture")
        check(any("viewer-title").exists && any("viewer-title").label.contains("What Lay Here"), "the picture opens: \(any("viewer-title").exists ? any("viewer-title").label : "none")")
        any("viewer-close").tap(); sleep(2)
        shot("1-search-again")
        let story = app.buttons.matching(NSPredicate(format: "label CONTAINS 'The story behind it'")).firstMatch
        app.buttons["Clear"].firstMatch.tap(); sleep(1)
        check(reach(story), "The story behind it"); story.tap(); sleep(4); shot("1-story")
    }
}
