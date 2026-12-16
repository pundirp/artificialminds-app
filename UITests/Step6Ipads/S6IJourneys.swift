import XCTest

/// Step 6 ipads: steps the journeys share (search, the viewer, the Canon's pop-up, share sheets, the return after a quit).
class S6IJourneys: S6ISettingsBase {

    // MARK: search

    var searchField: XCUIElement { app.descendants(matching: .any)["search-field"].firstMatch }
    var firstRow: XCUIElement { app.buttons.matching(identifier: "search-row").firstMatch }

    @discardableResult
    func openSearch() -> Bool {
        let s = app.buttons["Search"].firstMatch
        guard s.waitForExistence(timeout: 6), s.isHittable else { say("no Search button"); return false }
        s.tap()
        let ok = searchField.waitForExistence(timeout: 6)
        sleep(1)
        return ok
    }

    func typeSearch(_ text: String) {
        let f = searchField
        if !f.exists { say("no search field"); return }
        if app.keyboards.count == 0 { f.tap(); usleep(500_000) }
        clearField(f)
        f.typeText(text)
        sleep(2)
    }

    func clearSearch() { clearField(searchField) }

    /// Empties a text field: select all with the keyboard, delete, and if text is left, delete it letter by letter.
    func clearField(_ f: XCUIElement) {
        guard f.exists else { return }
        let v0 = (f.value as? String) ?? ""
        let ph = f.placeholderValue ?? ""
        if v0.isEmpty || v0 == ph { return }
        if !f.hasKeyboardFocusS6 { f.tap(); usleep(400_000) }
        f.typeKey("a", modifierFlags: .command); usleep(200_000)
        f.typeText(XCUIKeyboardKey.delete.rawValue); usleep(300_000)
        let v1 = (f.value as? String) ?? ""
        if !v1.isEmpty && v1 != ph { f.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: v1.count + 2)) }
        say("search field cleared: '\(v0.prefix(40))' -> '\(((f.value as? String) ?? "").prefix(40))'")
    }

    func closeSearch() {
        let d = app.buttons["Done"].firstMatch
        if d.exists && d.isHittable { d.tap(); sleep(1) } else { app.swipeDown(velocity: .fast); sleep(1) }
    }

    func countLabel() -> String {
        let q = app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] 'result' OR label CONTAINS[c] 'nothing'"))
        return q.allElementsBoundByIndex.prefix(3).map { $0.label }.joined(separator: " / ")
    }

    /// Search `query`, tap the first line result (or the first page result), and record the landing: a burst of
    /// screenshots from the tap (luma per frame, frames saved at the given times), and a look at 4 s.
    func searchLanding(_ query: String, tag: String, row: Int = 0) {
        guard openSearch() else { return }
        typeSearch(query)
        shot("\(tag)-results")
        say("\(tag) count: \(countLabel()) rows=\(app.buttons.matching(identifier: "search-row").count)")
        let rows = app.buttons.matching(identifier: "search-row")
        var target = rows.count > row ? rows.element(boundBy: row) : app.buttons.matching(identifier: "search-group").firstMatch
        if !target.exists { target = app.buttons.matching(identifier: "search-group").firstMatch }
        guard target.exists else { say("\(tag): no result to tap"); closeSearch(); return }
        say("\(tag) tapping '\(target.label.prefix(120))'")
        mark("land-\(tag)")
        target.tap()
        _ = burst("\(tag)-land", seconds: 2.6, saveAt: [0.05, 0.2, 0.4, 0.7, 1.2, 2.4], keepOdd: 3)
        sleep(1)
        look("\(tag)-landed-4s")
        sleep(7)
        look("\(tag)-landed-12s")
        traceTail("\(tag)-landing", lines: 10)
    }

    // MARK: the viewer

    var viewerUp: Bool { any("viewer-close").exists }

    var shownPicture: XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'viewer-picture-'")).firstMatch
    }

    func pictureNote(_ step: String) {
        let q = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'viewer-picture-'"))
        var s: [String] = []
        for e in q.allElementsBoundByIndex.prefix(4) where e.exists { s.append("\(e.identifier) '\(e.label)' \(e.frame) hit=\(e.isHittable)") }
        let st = any("viewer-status")
        say("viewer \(step): \(s.joined(separator: "; ")) status='\(st.exists ? st.label : "-")'")
    }

    func openTodaysPicture() -> Bool {
        goTab("Gallery"); sleep(2)
        let t = any("gallery-today")
        for _ in 0..<3 where !(t.exists && t.isHittable) { app.swipeDown(velocity: .fast) }
        guard t.exists else { say("no gallery-today"); return false }
        say("today: '\(t.label)'")
        t.tap()
        return any("viewer-close").waitForExistence(timeout: 10)
    }

    func dismissPopover() {
        let r = app.otherElements["PopoverDismissRegion"].firstMatch
        if r.exists { r.tap(); sleep(1); return }
        let r2 = app.descendants(matching: .any)["PopoverDismissRegion"].firstMatch
        if r2.exists { r2.tap(); sleep(1); return }
        tapAt(30, app.windows.firstMatch.frame.height - 30); sleep(1)
    }

    /// Taps the share control and records what the screen shows: a burst, and the app's own share trace.
    func shareTimed(_ tag: String, control: XCUIElement) {
        guard control.exists && control.isHittable else { say("\(tag): no share control"); return }
        mark("share-\(tag)")
        let t0 = Date()
        control.tap()
        let tapRet = Date().timeIntervalSince(t0)
        let sheet = app.descendants(matching: .any).matching(NSPredicate(format: "label == 'Copy' OR identifier == 'Copy' OR label CONTAINS 'Reading List'")).firstMatch
        let up = sheet.waitForExistence(timeout: 12)
        let tUp = Date().timeIntervalSince(t0)
        say(String(format: "%@ share: tap returned %.2f s, sheet element %@ at %.2f s", tag, tapRet, up ? "found" : "NOT found", tUp))
        shot("\(tag)-share-up")
        say("share trace \(tag)\n" + (traceText().split(separator: "\n").filter { $0.contains("share") || $0.contains("Share") }.suffix(6).joined(separator: "\n")))
        say("share trace app \(tag)\n" + (traceText("app-trace").split(separator: "\n").filter { $0.lowercased().contains("share") }.suffix(6).joined(separator: "\n")))
        dismissPopover()
    }

    // MARK: the reader's More menu

    func readerMore(_ item: String, times: Int = 1) {
        for _ in 0..<times {
            let m = app.buttons["More"].firstMatch
            if !(m.exists && m.isHittable) { web.swipeDown(velocity: .slow); sleep(1) }
            guard m.exists && m.isHittable else { say("no More"); return }
            m.tap(); sleep(1)
            let it = app.buttons.matching(NSPredicate(format: "label == %@", item)).firstMatch
            if it.exists && it.isHittable { it.tap(); sleep(2) } else { say("More: no '\(item)'"); dismissPopover(); return }
        }
    }

    // MARK: the Canon's book pop-up

    /// Opens the pop-up of the book card whose text holds `book` (a tap on the card's text, as yesterday).
    @discardableResult
    func openBook(_ book: String) -> Bool {
        let e = pageText(book)
        guard e.waitForExistence(timeout: 10) else { say("no '\(book)' on the page"); return false }
        swipeTo(e, max: 30)
        guard onScreen(e) else { say("'\(book)' not brought on screen"); return false }
        tapCenter(e)
        sleep(2)
        let close = web.buttons["Close"].firstMatch
        let up = close.waitForExistence(timeout: 5)
        say("book '\(book)' pop-up: \(up) close=\(up ? "\(close.frame)" : "-")")
        return up
    }

    func scrollPopupToVerdicts() {
        let v = pageText("VERDICTS")
        let alt = pageText("Verdicts")
        for _ in 0..<10 {
            if onScreen(v) || onScreen(alt) { break }
            let w = app.windows.firstMatch.frame
            app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: w.midX, dy: w.height * 0.7))
                .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: w.midX, dy: w.height * 0.3)), withVelocity: .default, thenHoldForDuration: 0.2)
        }
        say("verdicts on screen: \(onScreen(v) || onScreen(alt))")
    }

    // MARK: the return after a quit (as a person: Home, then the app switcher's swipe)

    func quitAsPerson() {
        XCUIDevice.shared.press(.home)
        sleep(2)
        app.terminate()
        sleep(2)
    }

    func relaunchTimed(_ tag: String, mode: Mode, extra: [String] = []) {
        var a: [String] = []
        if mode == .test { a = ["-uiTesting", "-introDismissed", "YES", "-uiTestingRestore"] }
        if mode == .trace { a = ["-uiTestingTrace"] }
        app.launchArguments = a + extra
        mark("relaunch-\(tag)")
        app.launch()
        _ = burst("\(tag)-relaunch", seconds: 4, saveAt: [0.3, 1.5, 3.8], keepOdd: 2)
        sleep(2)
        look("\(tag)-relaunch-6s")
        barState("\(tag)-relaunch")
        sleep(9)
        look("\(tag)-relaunch-15s")
    }

    // MARK: Home

    func band(_ n: Int) -> XCUIElement { any("band-\(n)") }

    /// Scrolls Home until band n is hittable.
    @discardableResult
    func reachBand(_ n: Int) -> Bool {
        let b = band(n)
        for i in 0..<14 {
            if b.exists && b.isHittable {
                let f = b.frame, w = app.windows.firstMatch.frame
                // Bands stand side by side on the large iPad (tall columns); there any hittable band is reached.
                if f.height > w.height * 0.4 { return true }
                if f.minY > w.minY + 90 && f.maxY < w.maxY - 90 { return true }
            }
            let w = app.windows.firstMatch.frame
            let up = !b.exists || b.frame.midY > w.midY
            let from = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: w.midX, dy: w.height * (up ? 0.7 : 0.35)))
            let to = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: w.midX, dy: w.height * (up ? 0.4 : 0.65)))
            from.press(forDuration: 0.05, thenDragTo: to, withVelocity: .default, thenHoldForDuration: 0.2)
            if i == 13 { say("band \(n) not reached") }
        }
        return b.exists && b.isHittable
    }

    func dismissIntro() {
        let c = any("intro-close")
        if c.waitForExistence(timeout: 4) && c.isHittable { c.tap(); sleep(1); say("intro closed") } else { say("no intro shown") }
    }

    func repoFile(_ rel: String) -> String? {
        guard !repoDir.isEmpty else { return nil }
        return try? String(contentsOfFile: repoDir + "/" + rel, encoding: .utf8)
    }

    /// The picture id for a title, from the bundled index on the host.
    func pictureID(title: String) -> String? {
        guard let s = repoFile("Starter/app.json"), let d = s.data(using: .utf8),
              let j = try? JSONSerialization.jsonObject(with: d) as? [String: Any],
              let pics = j["pictures"] as? [[String: Any]] else { return nil }
        return pics.first { ($0["title"] as? String) == title }?["id"] as? String
    }
}

extension XCUIElement {
    var hasKeyboardFocusS6: Bool { (value(forKey: "hasKeyboardFocus") as? Bool) ?? false }
}
