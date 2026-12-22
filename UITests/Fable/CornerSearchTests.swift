import XCTest

/// Corner tests: a finger that rests on a row and then scrolls opens nothing, in every list a reader opens articles
/// from; and Search's counts and its answer to a word nobody wrote.
final class CornerSearchTests: CornerCase {
    /// Twelve drags that begin with a finger at rest on a row (0.05 to 0.8 seconds), up and down by turns. `opened` says
    /// whether something opened. A tap at the end must still open a row, so the list is not simply dead.
    private func rest(_ list: String, _ row: @escaping () -> XCUIElementQuery, opened: @escaping () -> String?, leave: () -> Void) {
        let rests: [Double] = [0.05, 0.1, 0.1, 0.15, 0.2, 0.25, 0.3, 0.4, 0.5, 0.1, 0.6, 0.8]
        // Never back to the list's top: a pull down there closes a sheet, as it should.
        let ups = [true, true, false, true, false, true, false, true, true, false, true, false]
        var bad: [String] = [], moved = 0
        for (i, r) in rests.enumerated() {
            let up = ups[i], w = app.frame
            let all = row().allElementsBoundByIndex.filter { $0.isHittable && $0.frame.height > 20 }
            let aim = up ? w.height * 0.72 : w.height * 0.36
            guard let e = all.min(by: { abs($0.frame.midY - aim) < abs($1.frame.midY - aim) }) else { shot("rest-\(list)-no-row"); return fault("\(list): no row under the finger at drag \(i + 1)") }
            let f = e.frame, label = e.label
            let start = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: f.midX, dy: f.midY))
            start.press(forDuration: r, thenDragTo: start.withOffset(CGVector(dx: 0, dy: (up ? -0.24 : 0.24) * w.height)), withVelocity: .slow, thenHoldForDuration: 0.1)
            sleep(2)
            if let what = opened() {
                bad.append("drag \(i + 1) \(up ? "up" : "down"), \(r) s on '\(label.prefix(30))': \(what)")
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
        if opened() == nil { shot("rest-\(list)-dead"); fault("\(list): a plain tap on '\(e.label.prefix(30))' opens nothing") }
    }

    private var reading: Bool { app.buttons["Back"].firstMatch.exists }
    /// What stands on the screen in place of the list, told apart: a row that opened, or a sheet that only closed.
    private func instead(of sheet: String?) -> String? {
        if reading { return "an article opened" }
        if any("experiment-trace").exists { return "an experiment opened" }
        if let sheet, !app.buttons[sheet].firstMatch.exists { return tab("Gallery").isSelected ? "the Gallery opened" : "the sheet closed and nothing opened" }
        return nil
    }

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
        rest("search", { self.app.buttons.matching(identifier: "search-row") }, opened: { self.instead(of: nil) },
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
        rest("site map", rows, opened: { self.instead(of: "Full site map") }, leave: {
            for b in ["Back", "Close"] where app.buttons[b].firstMatch.exists { app.buttons[b].firstMatch.tap(); break }
            sleep(1)
            open()
        })
    }

    func testRestThenScrollInTheMenusTiles() {
        launch()
        func open() { app.buttons["Menu"].firstMatch.tap(); _ = app.buttons["Full site map"].firstMatch.waitForExistence(timeout: 8); sleep(1) }
        open()
        rest("menu tiles", { self.app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'tile-'")) }, opened: { self.instead(of: "Full site map") }, leave: {
            if app.buttons["Back"].firstMatch.exists { app.buttons["Back"].firstMatch.tap() }
            sleep(1)
            open()
        })
    }

    /// The other side of the same guard: a reader who scrolls the Menu, lifts, and then taps a row must get that row.
    /// Every drag stays inside the Menu, which on the iPad is a window in the middle of the screen.
    func testATapAfterAScrollInTheMenuOpens() {
        launch()
        var lost: [String] = []
        // At its end the list stands still, so About's place is known beforehand and the tap can follow the lift at once.
        for (i, wait) in [0.0, 0.0, 0.0, 0.2, 0.5, 1.0].enumerated() {
            app.buttons["Menu"].firstMatch.tap()
            let map = app.buttons["Full site map"].firstMatch
            guard map.waitForExistence(timeout: 8) else { return fault("the Menu does not open") }
            sleep(1)
            let about = app.buttons["About Artificial Minds"].firstMatch
            let foot = isPad ? map.frame.maxY + app.frame.height * 0.36 : app.frame.height - 60
            // The list is at its end when a pull no longer moves About.
            func pull(_ dy: CGFloat) {
                let start = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: app.frame.midX, dy: (map.frame.maxY + foot) / 2 + 80))
                start.press(forDuration: 0.03, thenDragTo: start.withOffset(CGVector(dx: 0, dy: dy)), withVelocity: .slow, thenHoldForDuration: 0.1)
            }
            var pulls = 0, last = CGRect.null
            while pulls < 14, !(about.exists && about.frame == last) { last = about.exists ? about.frame : .null; pull(-150); pulls += 1 }
            let at = about.frame, w = app.frame
            guard at == last, at.midY < foot + 60 else { shot("menu-no-about"); return fault("About is not reached in the Menu: \(at), foot \(foot)") }
            let spot = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: at.midX - w.minX, dy: at.midY - w.minY))
            let start = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: w.midX, dy: (map.frame.maxY + foot) / 2 + 80))
            let end = start.withOffset(CGVector(dx: 0, dy: -120))
            start.press(forDuration: 0.03, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.1)
            let lifted = Date()
            if wait > 0 { usleep(UInt32(wait * 1_000_000)) }
            spot.tap()
            let after = Date().timeIntervalSince(lifted)
            let opened = app.buttons["Back"].firstMatch.waitForExistence(timeout: 5)
            say("try \(i + 1): \(pulls) scrolls, About at \(Int(at.midY)), the tap done \(String(format: "%.2f", after)) s after the lift (asked wait \(wait)): opened \(opened)")
            if !opened {
                shot("menu-tap-lost-\(i + 1)")
                lost.append("\(wait) s")
                sleep(3)
                if about.exists { spot.tap() }
                say("the same tap 3 s later: opened \(app.buttons["Back"].firstMatch.waitForExistence(timeout: 8))")
            }
            if app.buttons["Back"].firstMatch.exists { app.buttons["Back"].firstMatch.tap() }
            sleep(1)
            if app.buttons["Full site map"].firstMatch.exists { app.buttons["Close"].firstMatch.tap(); sleep(1) }
        }
        if !lost.isEmpty { fault("a tap after a scroll in the Menu opens nothing, waits \(lost)") }
    }

    /// The tool's own scroll: it brings About into sight by itself and taps in one breath. Told apart from a finger's.
    func testTheToolsOwnScrollAndTapInTheMenu() {
        launch()
        var opened: [Bool] = []
        for _ in 0..<3 {
            app.buttons["Menu"].firstMatch.tap()
            let about = app.buttons["About Artificial Minds"].firstMatch
            guard about.waitForExistence(timeout: 8) else { return fault("no About in the Menu") }
            sleep(1)
            about.tap()
            var up = app.buttons["Back"].firstMatch.waitForExistence(timeout: 5)
            opened.append(up)
            if !up { about.tap(); up = app.buttons["Back"].firstMatch.waitForExistence(timeout: 8); say("a second tap, the list standing still: opened \(up)") }
            if up { app.buttons["Back"].firstMatch.tap(); sleep(1) }
        }
        say("the tool's own scroll and tap: opened \(opened)")
        if opened.contains(false) { fault("the tool's own scroll and tap opens nothing: \(opened)") }
    }

    /// A pull down from the top of the Menu's list closes the Menu, as in every sheet, and opens nothing.
    /// (The fixer saw it stay open once on the SE, after 78441416 came in.)
    func testAPullFromTheTopClosesTheMenu() {
        launch()
        // The fixer's own pull first: a rest of 0.1 s, quick, held 0.2 s before the lift.
        let kinds: [(String, TimeInterval, XCUIGestureVelocity, TimeInterval)] = [
            ("rest 0.1, quick, held", 0.1, .fast, 0.2), ("a flick", 0.02, .fast, 0), ("slow, held", 0.05, .slow, 0.2), ("rest 0.4, slow", 0.4, .slow, 0)]
        var stayed: [String] = [], opened = 0
        for k in 0..<12 {
            let (kind, rest, speed, held) = kinds[k % 4], siteMap = k % 8 >= 4
            app.buttons["Menu"].firstMatch.tap()
            let map = app.buttons["Full site map"].firstMatch
            guard map.waitForExistence(timeout: 8) else { return fault("the Menu does not open") }
            sleep(1)
            if siteMap { map.tap(); sleep(1) }
            let w = app.frame, top = map.frame.maxY
            let from = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: map.frame.minX + 60 - w.minX, dy: top + 90 - w.minY))
            let dy = min(w.height * 0.55, w.maxY - top - 110)
            let before = top
            from.press(forDuration: rest, thenDragTo: from.withOffset(CGVector(dx: 0, dy: dy)), withVelocity: speed, thenHoldForDuration: held)
            sleep(2)
            let still = map.exists && map.isHittable, article = app.buttons["Back"].firstMatch.exists
            say("pull \(k + 1), \(siteMap ? "site map" : "tiles"), \(kind), \(Int(dy)) points: \(article ? "an article OPENED" : still ? "the Menu STAYS, its head at \(Int(map.frame.maxY)) from \(Int(before))" : "closed")")
            if article { opened += 1; app.buttons["Back"].firstMatch.tap(); sleep(2) }
            else if still { stayed.append(kind); shot("pull-stays-\(k + 1)"); app.buttons["Close"].firstMatch.tap(); sleep(1) }
        }
        say("12 pulls: \(stayed.count) left the Menu up, \(opened) opened an article")
        if opened > 0 { fault("a pull from the top opens an article, \(opened) of 12") }
        if !stayed.isEmpty { fault("a pull from the top leaves the Menu up, \(stayed.count) of 12: \(stayed)") }
    }

    /// Settings under a resting finger that then scrolls: no size is set and nothing opens; a tap still sets a size.
    func testRestThenScrollInSettings() {
        launch()
        func open() {
            app.buttons["Menu"].firstMatch.tap()
            XCTAssertTrue(app.buttons["Settings"].firstMatch.waitForExistence(timeout: 8))
            app.buttons["Settings"].firstMatch.tap()
            XCTAssertTrue(app.buttons["Done"].firstMatch.waitForExistence(timeout: 8))
            sleep(1)
        }
        let sizes = { self.app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'size-'")) }
        func chosen() -> String { sizes().allElementsBoundByIndex.first { $0.isSelected }?.identifier ?? "none" }
        func pull(_ x: CGFloat, _ y: CGFloat, _ dy: CGFloat, rest: TimeInterval) {
            let w = app.frame, a = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: x - w.minX, dy: y - w.minY))
            a.press(forDuration: rest, thenDragTo: a.withOffset(CGVector(dx: 0, dy: dy)), withVelocity: .slow, thenHoldForDuration: 0.2)
            sleep(1)
        }
        open()
        let first = chosen(), all = sizes().allElementsBoundByIndex.map(\.identifier)
        say("sizes offered \(all), chosen \(first)")
        var moved = 0, set = 0, left = 0, drags = 0
        for (i, id) in (all + all).enumerated() where id != first {
            let b = app.buttons[id].firstMatch
            guard b.isHittable else { continue }
            let f = b.frame   // always up: at its top the list cannot go the other way
            pull(f.midX, f.midY, -140, rest: [0.1, 0.4, 0.8][i % 3])
            drags += 1
            if !app.buttons["Done"].firstMatch.exists { left += 1; say("drag \(drags) on \(id): Settings is gone, a page is open \(app.buttons["Back"].firstMatch.exists)")
                if app.buttons["Back"].firstMatch.exists { app.buttons["Back"].firstMatch.tap(); sleep(2) }
                if !app.buttons["Done"].firstMatch.exists { open() }
                continue }
            if !b.exists || abs(b.frame.midY - f.midY) > 8 { moved += 1 }
            if chosen() != first && b.exists { set += 1; say("drag \(drags) on \(id) SET \(chosen())") }
            app.buttons["Done"].firstMatch.tap(); sleep(1)
            if app.buttons["Full site map"].firstMatch.exists { app.buttons["Close"].firstMatch.tap(); sleep(1) }
            open()
            if chosen() != first { set += 1; say("after drag \(drags) the size is \(chosen())"); app.buttons[first].firstMatch.tap(); sleep(1) }
        }
        say("Settings: \(drags) drags on a size, \(moved) moved the list, \(set) set a size, \(left) left Settings")
        if set > 0 { fault("a finger that scrolls Settings sets a text size, \(set) of \(drags)") }
        if left > 0 { fault("a finger that scrolls Settings leaves it, \(left) of \(drags)") }
        for name in ["About Artificial Minds", "Privacy policy"] {
            let row = app.buttons.matching(NSPredicate(format: "label ==[c] %@", name)).firstMatch
            for _ in 0..<8 where !(row.exists && row.isHittable && row.frame.maxY < app.frame.maxY - 40) { pull(app.frame.midX, app.frame.midY, -120, rest: 0.03) }
            guard row.exists, row.isHittable else { say("no row \(name) in reach"); continue }
            let f = row.frame
            pull(f.minX + 50, f.midY, f.midY > app.frame.midY ? 110 : -110, rest: 0.4)
            let gone = !app.buttons["Done"].firstMatch.exists
            say("a rest and a scroll on '\(name)': opened \(gone), moved from \(Int(f.midY)) to \(row.exists ? "\(Int(row.frame.midY))" : "nowhere")")
            if gone { fault("a finger that scrolls Settings opens '\(name)'"); if app.buttons["Back"].firstMatch.exists { app.buttons["Back"].firstMatch.tap(); sleep(2) }; if !app.buttons["Done"].firstMatch.exists { open() } }
        }
        app.buttons["Done"].firstMatch.tap(); sleep(1)
        if app.buttons["Full site map"].firstMatch.exists { app.buttons["Close"].firstMatch.tap(); sleep(1) }
        open()
        for id in [all.last ?? first, first] {
            app.buttons[id].firstMatch.tap(); sleep(1)
            say("a tap on \(id): chosen \(chosen())")
            if chosen() != id { fault("a tap on \(id) does not set it") }
        }
    }

    func testRestThenScrollInLatest() {
        launch()
        tab("Latest").tap()
        sleep(1)
        let titles = Self.titles.map(\.latest)
        rest("latest", { self.app.buttons.matching(NSPredicate(format: "NOT identifier BEGINSWITH 'band' AND identifier != 'Read' AND identifier != 'continue-reading' AND ("
            + titles.map { "label CONTAINS '\($0)'" }.joined(separator: " OR ") + ")")) }, opened: { self.instead(of: nil) }, leave: { app.buttons["Back"].firstMatch.tap() })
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
        for (step, words) in [("after Search", "qqzzxv\n"), ("while typing", "qqzzxv")] {
            app.buttons["Clear"].firstMatch.tap()
            field.typeText(words)
            sleep(2)
            // Every article is in the list, by reading the list to its end above the keyboard.
            var seen = Set<String>()
            for _ in 0..<16 {
                for i in everything() where i.type == .button && !i.inWeb { for t in Self.titles + [("1", "Still Point", "")] where i.label.contains(t.latest) && i.frame.intersects(window) { seen.insert(t.latest) } }
                if seen.count == 12 { break }
                let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.6, dy: 0.5))
                start.press(forDuration: 0.02, thenDragTo: start.withOffset(CGVector(dx: 0, dy: -window.height * 0.25)), withVelocity: .slow, thenHoldForDuration: 0.2)
            }
            say("nothing found, \(step): \(seen.count) of 12 articles listed")
            if seen.count < 12 { shot("nothing-found"); fault("a search with no result, \(step), lists \(seen.count) of 12 articles") }
        }
    }
}
