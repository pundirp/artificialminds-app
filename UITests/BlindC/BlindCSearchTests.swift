import XCTest

/// Blind tester C: search under stress. Each query's count, note and the pieces in order are recorded as JSON,
/// to be compared with what the website's own search.js gives for the same query.
final class BlindCSearchTests: BlindCBase {

    private var field: XCUIElement { app.textFields["search-field"] }

    /// What the search sheet shows: the count, the note, the pieces (header buttons) and the lines, in order.
    private func state() -> [String: Any] {
        var count = "", notes: [String] = [], groups: [String] = [], rows: [String] = [], more: [String] = []
        guard let snap = try? app.snapshot() else { return ["error": "no snapshot"] }
        let skip: Set<String> = ["Done", "Clear", "Settings", "Search", "Home", "Latest", "Gallery", "Experiments"]
        func walk(_ s: XCUIElementSnapshot) {
            let l = s.label
            if s.elementType == .staticText {
                if l.range(of: "^[0-9][0-9,]* results?$", options: .regularExpression) != nil { count = l }
                else if l.hasPrefix("These results") || l.hasPrefix("Nothing") || l.hasPrefix("No sentence") || l.hasPrefix("Loading") || l.hasPrefix("The search") { notes.append(l) }
            }
            if s.elementType == .button {
                if s.identifier == "search-row" { rows.append(String(l.prefix(100))) }
                else if l.hasPrefix("Show ") { more.append(l) }
                else if !skip.contains(l) && !l.isEmpty { groups.append(String(l.prefix(120))) }
                return
            }
            for c in s.children { walk(c) }
        }
        walk(snap)
        return ["count": count, "notes": notes, "groups": groups, "rows": rows, "more": more,
                "field": (field.value as? String) ?? ""]
    }

    private func json(_ o: Any) -> String {
        guard let d = try? JSONSerialization.data(withJSONObject: o, options: [.prettyPrinted, .sortedKeys]) else { return "\(o)" }
        return String(decoding: d, as: UTF8.self)
    }

    private func clear() {
        let c = app.buttons["Clear"].firstMatch
        if c.exists && c.isHittable { c.tap() } else {
            let v = (field.value as? String) ?? ""
            field.tap()
            field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: v.count + 2))
        }
    }

    private func openSearch() {
        launch()
        app.buttons["Search"].firstMatch.tap()
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        sleep(1)
        let tip = app.buttons["Continue"]
        if tip.exists { tip.tap() }
    }

    func test1FiftyQueries() {
        openSearch()
        var all: [String: Any] = [:]
        for (i, q) in blindCQueries.enumerated() {
            clear()
            field.tap()
            let start = Date()
            field.typeText(q)
            let typed = Date().timeIntervalSince(start)
            sleep(1)
            let whileTyped = state()
            field.typeText("\n")
            sleep(1)
            var s = state()
            s["typedSeconds"] = typed
            s["afterPause"] = whileTyped
            all[q] = s
            shot(String(format: "q%02d", i))
        }
        note("search-results-json", json(all))
        // The keyboard: does Search dismiss it, and does the list scroll under it?
        clear(); field.tap(); field.typeText("the\n"); sleep(2)
        shot("the-after-enter")
        app.swipeUp(velocity: .fast); sleep(1); shot("the-scrolled")
        app.swipeUp(velocity: .fast); app.swipeUp(velocity: .fast); sleep(1); shot("the-scrolled-more")
        audit("search-the")
        // "Show N more"
        let more = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Show '")).firstMatch
        if more.exists && more.isHittable { more.tap(); sleep(1); shot("the-show-more") }
    }

    func test2RapidTyping() {
        openSearch()
        var log: [Any] = []
        let bursts: [(String, Int)] = [("toddler", 0), ("", 7), ("attention", 0), ("", 4), ("tion machine", 0), ("", 20),
                                       ("the", 0), ("", 1), ("hermostat", 0), ("", 30), ("xqz", 0), ("", 3), ("protein", 0)]
        field.tap()
        for (i, b) in bursts.enumerated() {
            if b.1 > 0 { field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: b.1)) }
            if !b.0.isEmpty { field.typeText(b.0) }
            usleep(150_000)
            shot(String(format: "burst%02d", i))
            log.append(state())
        }
        sleep(2)
        let final = state()
        log.append(["final": final])
        shot("burst-final")
        note("rapid-json", json(log))
        // Type and delete, fast, twenty times
        for _ in 0..<20 { field.typeText("ab"); field.typeText(XCUIKeyboardKey.delete.rawValue + XCUIKeyboardKey.delete.rawValue) }
        sleep(1); shot("typedelete-20"); note("typedelete-20", json(state()))
        XCTAssertEqual(app.state, .runningForeground)
        // A result opens the reader at its sentence
        clear(); field.tap(); field.typeText("Kalamang\n"); sleep(2)
        let rows = app.buttons.matching(identifier: "search-row")
        if rows.count > 2 {
            let label = rows.element(boundBy: 2).label
            rows.element(boundBy: 2).tap()
            let t = waitShown(40); sleep(4)
            note("kalamang-landed", "row: \(label)\nshown after \(t) s\n\(readerState())")
            shot("kalamang-landed")
            back(); sleep(1); shot("kalamang-back")
        }
        // A picture's result opens the viewer?
        if tapIf(app.buttons["Search"].firstMatch) {
            clear(); field.tap(); field.typeText("lichen\n"); sleep(2); shot("lichen")
            let r = app.buttons.matching(identifier: "search-row")
            if r.count > 0 { r.element(boundBy: 0).tap(); sleep(5); shot("lichen-opened"); tree("lichen-opened", maxLines: 200) }
        }
    }
}
