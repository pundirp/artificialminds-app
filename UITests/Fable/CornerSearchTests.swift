import XCTest

/// Corner tests: a finger that rests on a row and then scrolls opens nothing, in every list a reader opens articles
/// from; and Search's counts and its answer to a word nobody wrote.
final class CornerSearchTests: CornerCase {
    /// Twelve drags that begin with a finger at rest on a row (0.05 to 0.8 seconds), up and down by turns. `opened` says
    /// whether something opened. A tap at the end must still open a row, so the list is not simply dead.
    private func rest(_ list: String, _ row: @escaping () -> XCUIElementQuery, opened: @escaping () -> Bool, leave: () -> Void) {
        let rests: [Double] = [0.05, 0.1, 0.1, 0.15, 0.2, 0.25, 0.3, 0.4, 0.5, 0.1, 0.6, 0.8]
        var bad: [String] = [], moved = 0
        for (i, r) in rests.enumerated() {
            let up = i % 2 == 0, w = app.frame
            let all = row().allElementsBoundByIndex.filter { $0.isHittable && $0.frame.height > 20 }
            let aim = up ? w.height * 0.72 : w.height * 0.36
            guard let e = all.min(by: { abs($0.frame.midY - aim) < abs($1.frame.midY - aim) }) else { shot("rest-\(list)-no-row"); return fault("\(list): no row under the finger at drag \(i + 1)") }
            let f = e.frame, label = e.label
            let start = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: f.midX, dy: f.midY))
            start.press(forDuration: r, thenDragTo: start.withOffset(CGVector(dx: 0, dy: (up ? -0.24 : 0.24) * w.height)), withVelocity: .slow, thenHoldForDuration: 0.1)
            sleep(2)
            if opened() {
                bad.append("drag \(i + 1), \(r) s on '\(label.prefix(30))'")
                shot("rest-\(list)-opened-\(i + 1)")
                leave()
                sleep(1)
            } else if !e.exists || abs(e.frame.midY - f.midY) > 20 { moved += 1 }
        }
        say("\(list): \(rests.count) drags, \(moved) moved the list, \(bad.count) opened something: \(bad)")
        if !bad.isEmpty { fault("\(list): \(bad.count) of \(rests.count) drags opened a row: \(bad)") }
        if moved < 6 { fault("\(list): only \(moved) drags moved the list, so this proves little") }
        guard let e = row().allElementsBoundByIndex.first(where: { $0.isHittable && $0.frame.height > 20 }) else { return fault("\(list): no row to tap") }
        e.tap()
        sleep(3)
        if !opened() { shot("rest-\(list)-dead"); fault("\(list): a plain tap on '\(e.label.prefix(30))' opens nothing") }
    }

    private var reading: Bool { app.buttons["Back"].firstMatch.exists }

    private func search(_ words: String) -> XCUIElement {
        app.buttons["Search"].firstMatch.tap()
        let field = app.textFields["search-field"].firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText(words)
        sleep(2)
        return field
    }

    func testRestThenScrollInSearchResults() {
        launch()
        _ = search("model\n")
        rest("search", { self.app.buttons.matching(identifier: "search-row") }, opened: { self.reading || self.app.buttons["Close"].exists && !self.app.textFields["search-field"].firstMatch.isHittable },
             leave: { (reading ? app.buttons["Back"] : app.buttons["Close"]).firstMatch.tap() })
    }

    func testRestThenScrollInTheMenusSiteMap() {
        launch()
        func open() {
            app.buttons["Menu"].firstMatch.tap()
            let map = app.buttons["Full site map"].firstMatch
            XCTAssertTrue(map.waitForExistence(timeout: 8))
            map.tap()
            sleep(1)
        }
        open()
        let titles = Self.titles.map(\.latest) + ["Still Point", "Mirror Search", "Human or Machine", "Grammar Trap", "Stitched Movie", "Where the Light"]
        let rows = { self.app.buttons.matching(NSPredicate(format: "NOT identifier BEGINSWITH 'band' AND NOT label BEGINSWITH 'Contents' AND identifier != 'continue-reading' AND ("
            + titles.map { "label BEGINSWITH '\($0)'" }.joined(separator: " OR ") + ")")) }
        rest("site map", rows, opened: { !self.app.buttons["Full site map"].firstMatch.exists }, leave: {
            for b in ["Back", "Close"] where app.buttons[b].firstMatch.exists { app.buttons[b].firstMatch.tap(); break }
            sleep(1)
            open()
        })
    }

    func testRestThenScrollInTheMenusTiles() {
        launch()
        func open() { app.buttons["Menu"].firstMatch.tap(); _ = app.buttons["Full site map"].firstMatch.waitForExistence(timeout: 8); sleep(1) }
        open()
        rest("menu tiles", { self.app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'tile-'")) }, opened: { !self.app.buttons["Full site map"].firstMatch.exists }, leave: {
            if app.buttons["Back"].firstMatch.exists { app.buttons["Back"].firstMatch.tap() }
            sleep(1)
            open()
        })
    }

    func testRestThenScrollInLatest() {
        launch()
        tab("Latest").tap()
        sleep(1)
        let titles = Self.titles.map(\.latest)
        rest("latest", { self.app.buttons.matching(NSPredicate(format: "NOT identifier BEGINSWITH 'band' AND identifier != 'Read' AND identifier != 'continue-reading' AND ("
            + titles.map { "label CONTAINS '\($0)'" }.joined(separator: " OR ") + ")")) }, opened: { self.reading }, leave: { app.buttons["Back"].firstMatch.tap() })
    }

    func testCountsAgreeAndNothingFoundListsEverything() {
        launch()
        let field = search("octopus")
        func count() -> String { app.staticTexts.matching(NSPredicate(format: "label MATCHES[c] %@", "^[0-9,]+ results?$")).firstMatch.label }
        let typing = count()
        let rows = app.buttons.matching(identifier: "search-row").count
        field.typeText("\n")
        sleep(2)
        let after = count(), rowsAfter = app.buttons.matching(identifier: "search-row").count
        say("octopus: '\(typing)' and \(rows) rows while typing, '\(after)' and \(rowsAfter) after Search")
        if typing != after || rows != rowsAfter { shot("octopus"); fault("octopus: \(typing), then \(after) after Search") }
        app.buttons["Clear"].firstMatch.tap()
        field.typeText("qqzzxv")
        for step in ["while typing", "after Search"] {
            sleep(2)
            // Every article is in the list, by reading the list to its end.
            var seen = Set<String>()
            for _ in 0..<12 {
                for i in everything() where i.type == .button && !i.inWeb { for t in Self.titles + [("1", "Still Point", "")] where i.label.contains(t.latest) && i.frame.intersects(window) { seen.insert(t.latest) } }
                if seen.count == 12 { break }
                drag(-0.4)
            }
            say("nothing found, \(step): \(seen.count) of 12 articles listed")
            if seen.count < 12 { shot("nothing-found"); fault("a search with no result, \(step), lists \(seen.count) of 12 articles") }
            if step == "while typing" { for _ in 0..<6 { drag(0.5) }; field.tap(); field.typeText("\n") }
        }
    }
}
