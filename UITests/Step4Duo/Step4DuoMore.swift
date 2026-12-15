import XCTest

/// Step 4 tester "duo" (copied from blind/c): timing of loading screens, routing of addresses, and small helpers.
extension Step4DuoBase {

    func any(_ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

    func traceTail(_ id: String = "reader-trace", chars: Int = 240) -> String {
        let t = app.staticTexts.matching(identifier: id).firstMatch
        guard t.exists else { return "-" }
        return String(t.label.suffix(chars)).replacingOccurrences(of: "\n", with: " / ")
    }

    /// One look at the screen: what a loading screen is showing now.
    func loadLook() -> [String: Bool] {
        let web = app.webViews.firstMatch
        return [
            "shown": app.staticTexts.matching(NSPredicate(format: "identifier == 'reader-trace' AND label CONTAINS 'state: shown'")).firstMatch.exists,
            "webtext": web.exists && web.staticTexts.firstMatch.exists,
            "didNotLoad": app.staticTexts["This did not load."].exists,
            "needsConn": app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'needs a connection'")).firstMatch.exists,
            "tryAgain": app.buttons["Try again"].exists,
            "spinner": app.activityIndicators.firstMatch.exists,
            "offlineLine": app.staticTexts["No connection. What is kept still opens."].exists,
            "pictureFailed": any("picture-failed").exists,
        ]
    }

    /// Watches a loading screen for up to `max` seconds: a line per second with what shows, screenshots at the
    /// given seconds, and the first second each state appeared. Stops 3 s after content or a failure shows.
    @discardableResult
    func watchLoad(_ label: String, max: Double = 40, shotsAt: [Double] = [0.5, 2, 5, 10, 16, 25, 40],
                   traceID: String = "reader-trace", stopOn: [String] = ["shown", "webtext", "didNotLoad", "needsConn", "pictureFailed"]) -> [String: Double] {
        let t0 = Date()
        var first: [String: Double] = [:]
        var lines: [String] = []
        var pending = shotsAt.sorted()
        var endAt: Double? = nil
        while true {
            let t = Date().timeIntervalSince(t0)
            let look = loadLook()
            for (k, v) in look where v && first[k] == nil { first[k] = t }
            let on = look.filter { $0.value }.map(\.key).sorted().joined(separator: ",")
            lines.append(String(format: "%5.1f s  %@", t, on.isEmpty ? "(nothing)" : on))
            while let p = pending.first, p <= t { pending.removeFirst(); shot(String(format: "%@-%04.1fs", label, t)) }
            if endAt == nil, stopOn.contains(where: { look[$0] == true }) { endAt = t + 3 }
            if let e = endAt, t >= e { shot(String(format: "%@-end-%04.1fs", label, t)); break }
            if t >= max { shot(String(format: "%@-max-%04.1fs", label, t)); break }
            usleep(400_000)
        }
        let summary = first.sorted { $0.value < $1.value }.map { String(format: "%@ at %.1f s", $0.key, $0.value) }.joined(separator: "; ")
        note(label + "-timing", "first: " + (summary.isEmpty ? "nothing" : summary) + "\ntrace: " + traceTail(traceID) + "\n" + lines.joined(separator: "\n"))
        return first
    }

    func goHomeTab() {
        for _ in 0..<3 {
            if app.buttons["viewer-close"].firstMatch.exists { app.buttons["viewer-close"].firstMatch.tap(); sleep(1) }
            else if app.buttons["Back"].firstMatch.exists && app.buttons["Back"].firstMatch.isHittable { app.buttons["Back"].firstMatch.tap(); sleep(1) }
            else if app.buttons["Close"].firstMatch.exists && app.buttons["Close"].firstMatch.isHittable { app.buttons["Close"].firstMatch.tap(); sleep(1) }
            else if app.buttons["Done"].firstMatch.exists && app.buttons["Done"].firstMatch.isHittable { app.buttons["Done"].firstMatch.tap(); sleep(1) }
        }
        if tab("Home").exists { tab("Home").tap() }
    }

    /// What the screen is: the bar title, Back/Close present, the tab selected, the traces.
    func whereAmI(_ label: String) {
        var s: [String] = []
        let bar = any("bar-title")
        s.append("bar-title: " + (bar.exists ? bar.label : "-"))
        for b in ["Back", "Close", "viewer-close", "Done", "Contents", "Share", "More"] { s.append("\(b): \(app.buttons[b].firstMatch.exists)") }
        for t in ["Home", "Latest", "Gallery", "Experiments"] {
            let e = app.tabBars.buttons[t].firstMatch
            s.append("tab \(t): " + (e.exists ? (e.isSelected ? "selected" : "shown") : "-"))
        }
        s.append("search field: " + (app.textFields["search-field"].exists ? ((app.textFields["search-field"].value as? String) ?? "") : "-"))
        let cont = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS[c] 'Continue reading'")).firstMatch
        s.append("continue: " + (cont.exists ? cont.label : "-"))
        s.append("reader-trace: " + traceTail("reader-trace", chars: 400))
        s.append("app-trace: " + traceTail("app-trace", chars: 400))
        s.append("state: \(app.state.rawValue) safari: \(safari.state.rawValue)")
        note(label + "-where", s.joined(separator: "\n"))
    }

    func gotoPicture(_ index: Int) -> Bool {
        tab("Gallery").tap(); sleep(2)
        let pics = app.scrollViews.firstMatch.buttons
        var n = 0
        while pics.count <= index && n < 10 { app.swipeUp(velocity: .slow); n += 1 }
        guard pics.count > index else { return false }
        let p = pics.element(boundBy: index)
        for _ in 0..<12 {
            guard let f = try? p.snapshot().frame else { return false }
            if f.minY > 120 && f.maxY < app.windows.firstMatch.frame.maxY - 100 { break }
            app.swipeUp(velocity: .slow)
        }
        // The grid is lazy and its cells move: tap where the cell was last seen, never the element again.
        guard let f = try? p.snapshot().frame, f.height > 10 else { return false }
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: f.midX, dy: f.midY)).tap()
        return true
    }
}
