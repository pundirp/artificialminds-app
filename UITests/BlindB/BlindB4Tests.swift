import XCTest

/// Blind tester B, retest round (3336efd): the reader first, then the rest. One xcodebuild per test (see the workflow).
final class BlindB4Tests: BlindBBase {

    var isPro: Bool { dev.contains("13") || dev.contains("pro") }

    override func tab(_ name: String) -> XCUIElement {
        let inBar = app.tabBars.buttons[name]
        if inBar.exists { return inBar.firstMatch }
        for q in [app.buttons, app.cells] {
            let e = q.matching(NSPredicate(format: "label == %@", name)).firstMatch
            if e.exists && e.isHittable { return e }
        }
        return app.buttons[name].firstMatch
    }

    // MARK: helpers

    /// Screenshots at the given seconds after now (cumulative).
    func burst(_ tag: String, _ times: [Double]) {
        var t0 = 0.0
        for t in times {
            let d = max(0, t - t0)
            usleep(useconds_t(d * 1_000_000))
            t0 = t
            shot("\(tag)-\(String(format: "%.1fs", t))")
        }
    }

    func swipes(_ el: XCUIElement, up: Bool, n: Int, v: XCUIGestureVelocity = .fast) {
        for _ in 0..<n { if up { el.swipeUp(velocity: v) } else { el.swipeDown(velocity: v) } }
    }

    var web: XCUIElement { app.webViews.firstMatch }

    func has(_ label: String) -> Bool {
        let b = app.buttons[label].firstMatch
        return b.exists && b.isHittable
    }

    func barState(_ step: String) {
        let names = ["Back", "Contents", "Share", "More", "Close", "Done"]
        note(step + "-bar", names.map { "\($0)=\(has($0))" }.joined(separator: " ") + "\n" + String(traceText().suffix(400)))
    }

    func chapter(_ prefix: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", prefix)).firstMatch
    }

    func contentsIsOpen(_ probe: String) -> Bool {
        let c = chapter(probe)
        return c.exists && c.isHittable
    }

    func tapContents() {
        let c = app.buttons["Contents"].firstMatch
        if !(c.exists && c.isHittable) { web.swipeDown(velocity: .slow); sleep(1) }
        if c.exists && c.isHittable { c.tap(); sleep(2) } else { note("no-contents-button", "Contents not hittable") }
    }

    func jump(_ name: String, probe: String, tag: String) {
        if !contentsIsOpen(probe) { tapContents() }
        let c = chapter(name)
        if c.exists && !c.isHittable { c.swipeUp(); usleep(500_000) }
        if c.exists && c.isHittable {
            c.tap()
            burst(tag, [0.3, 1.0, 3.0])
            barState(tag)
        } else { note("\(tag)-missing", "chapter \(name) not reachable") }
    }

    func dismissPopover() {
        key(Self.esc)
        sleep(1)
        if app.otherElements["PopoverDismissRegion"].exists { app.otherElements["PopoverDismissRegion"].firstMatch.tap(); sleep(1) }
    }

    func openFromLatestTop(_ title: String) -> Bool {
        goTab("Latest"); sleep(1)
        for _ in 0..<3 { app.swipeDown(velocity: .fast) }
        return findAndTap(title, swipes: 10)
    }

    func relaunch(_ extra: [String] = []) {
        app.terminate()
        launch(extra)
        sleep(2)
    }

    // MARK: setup

    func test00FullScreen() {
        let prefs = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
        prefs.launch()
        sleep(2)
        let m = prefs.staticTexts["Multitasking & Gestures"].firstMatch
        if m.waitForExistence(timeout: 5) { m.tap(); sleep(2) }
        let f = prefs.staticTexts["Full Screen Apps"].firstMatch
        if f.exists { f.tap(); sleep(2) }
        shot("prefs-fullscreen")
        prefs.terminate()
    }

    // MARK: R01 the longest essay: Contents jumps, toggles, rotation, Share, keys, background

    func testR01Longest() {
        launch()
        guard openFromLatestTop("Your Order Is on the Truck") else { return }
        burst("open", [0.2, 0.6, 1.2])
        let ok = waitShown()
        note("shown", "shown=\(ok)")
        shot("top"); barState("top")
        note("contents-at-start", "open=\(contentsIsOpen("Context window"))")
        // B-03: far jumps
        jump("Evaluation", probe: "Context window", tag: "jump-evaluation")
        jump("The final reply", probe: "Context window", tag: "jump-final")
        // B-02: close and open the column at the final reply
        tapContents(); shot("final-contents-toggled-1"); note("t1", "open=\(contentsIsOpen("Context window"))")
        tapContents(); shot("final-contents-toggled-2"); note("t2", "open=\(contentsIsOpen("Context window"))")
        // B-01: rotation at the evaluation chapter
        jump("Evaluation", probe: "Context window", tag: "jump-evaluation-2")
        rotate(.landscapeLeft); sleep(1); shot("eval-L")
        rotate(.portrait); sleep(1); shot("eval-P")
        rotate(.landscapeLeft); sleep(1)
        tapContents(); shot("eval-L-contents-toggled")
        tapContents(); shot("eval-L-contents-toggled-back")
        rotate(.portrait); sleep(1); shot("eval-P-2")
        // mid-chapter place (no jump), rotate both ways
        swipes(web, up: true, n: 3, v: .slow); sleep(1); shot("mid-P")
        rotate(.landscapeRight); sleep(1); shot("mid-L")
        rotate(.portrait); sleep(1); shot("mid-P-2")
        // B-05: Share, More
        web.swipeDown(velocity: .slow); sleep(1); barState("before-share")
        let share = app.buttons["Share"].firstMatch
        if share.exists && share.isHittable {
            share.tap(); burst("share", [1.0, 3.0]); buttonList("share")
            dismissPopover(); shot("share-dismissed")
        } else { shot("share-not-hittable") }
        let more = app.buttons["More"].firstMatch
        if more.exists && more.isHittable { more.tap(); sleep(2); shot("more"); dismissPopover() }
        // keys
        key(" "); sleep(1); shot("key-space")
        key(" "); sleep(1); shot("key-space-2")
        key(" ", Self.shift); sleep(1); shot("key-shift-space")
        key(Self.down); key(Self.down); key(Self.down); sleep(1); shot("key-down-x3")
        key(Self.up); sleep(1); shot("key-up")
        key(Self.tabKey); sleep(1); shot("key-tab-1")
        key(Self.tabKey); sleep(1); shot("key-tab-2")
        // background 65 s
        shot("before-background")
        XCUIDevice.shared.press(.home)
        sleep(65)
        app.activate()
        burst("after-background", [0.5, 3.0])
        barState("after-background")
        // Escape in the reader
        key(Self.esc); sleep(2); shot("after-esc"); barState("after-esc")
        if has("Back") { back() }
        shot("after-back")
    }

    // MARK: R02 search: Command-F, AutoFill, landscape keyboard, landing, Back

    func testR02SearchLanding() {
        launch()
        key("f", Self.cmd); sleep(2); shot("cmd-f-home")
        let field = app.textFields["search-field"]
        if !field.exists { app.buttons["Search"].firstMatch.tap(); sleep(2) }
        shot("open")
        if field.exists { field.tap(); sleep(1) }
        shot("focused-empty")
        key(Self.esc); sleep(2); shot("esc-on-search"); note("esc-on-search", "field exists after Esc: \(field.exists)")
        if !field.exists { app.buttons["Search"].firstMatch.tap(); sleep(2); field.tap() }
        field.typeText("machine"); sleep(2); shot("machine")
        rotate(.landscapeLeft); sleep(1); shot("L-machine")
        field.typeText("\n"); sleep(1); shot("L-after-return")
        rotate(.portrait); sleep(1)
        field.tap()
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 10) + "toddler"); sleep(2); shot("toddler")
        let rows = app.buttons.matching(identifier: "search-row")
        if rows.count > 2 {
            let r = rows.element(boundBy: 2); let lab = r.label
            r.tap()
            burst("landing", [0.15, 0.4, 0.8, 1.5, 3.0])
            _ = waitShown(15)
            shot("landed"); note("landed-row", lab); barState("landed")
            web.swipeDown(velocity: .slow); sleep(1); shot("landed-small-up"); barState("landed-small-up")
            swipes(web, up: false, n: 15); sleep(2); shot("landed-top"); barState("landed-top")
            key(Self.esc); sleep(2); shot("landed-esc"); barState("landed-esc")
            if has("Back") { app.buttons["Back"].firstMatch.tap(); sleep(2) }
            shot("after-back")
            note("after-back", "search field shown: \(field.exists) value: \(field.exists ? String(describing: field.value ?? "") : "-")")
        }
        // Share from a reader opened from search
        if !field.exists { app.buttons["Search"].firstMatch.tap(); sleep(2) }
        if field.exists {
            field.tap(); field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 12) + "Kalamang"); sleep(2)
            let r = app.buttons.matching(identifier: "search-row").firstMatch
            if r.exists { r.tap(); _ = waitShown(15); sleep(1); shot("kalamang-landed"); barState("kalamang-landed")
                web.swipeDown(velocity: .slow); sleep(1)
                let sh = app.buttons["Share"].firstMatch
                if sh.exists && sh.isHittable { sh.tap(); sleep(2); shot("kalamang-share"); dismissPopover() }
            }
        }
    }

    // MARK: R03 "Can Artificial Minds Feel?": its five experiment links, and each experiment's essay line

    let experiments = ["The Mirror Search", "Human or Machine", "The Grammar Trap", "The Stitched Movie", "Where the Light Begins"]

    func testR03FeelLinks() {
        launch()
        guard openFromLatestTop("Can Artificial Minds Feel") else { return }
        _ = waitShown()
        shot("essay-top")
        var lines: [String] = []
        for (i, n) in experiments.enumerated() {
            let link = web.links.matching(NSPredicate(format: "label CONTAINS %@", n)).firstMatch
            var tries = 0
            while !(link.exists && link.isHittable) && tries < 40 { web.swipeUp(velocity: .default); tries += 1 }
            if !(link.exists && link.isHittable) { lines.append("\(n): link not reached"); continue }
            if i == 0 { shot("essay-links") }
            let start = Date()
            link.tap()
            let close = app.buttons["Close"].firstMatch
            let opened = close.waitForExistence(timeout: 10)
            let tOpen = Date().timeIntervalSince(start)
            let shownEl = app.staticTexts.matching(NSPredicate(format: "identifier == 'experiment-trace' AND label CONTAINS 'state: shown'")).firstMatch
            _ = shownEl.waitForExistence(timeout: 12)
            let tShown = Date().timeIntervalSince(start)
            shot("exp\(i + 1)-from-essay")
            lines.append(String(format: "%@: Close after %.1f s (opened=%@), state shown after %.1f s", n, tOpen, opened ? "yes" : "no", tShown))
            if close.exists && close.isHittable { close.tap(); sleep(2) }
            shot("exp\(i + 1)-closed-back-in-essay")
        }
        note("essay-to-experiments", lines.joined(separator: "\n"))
        // each experiment's essay line, from the Experiments tab
        lines = []
        for (i, n) in experiments.enumerated() {
            relaunch()
            goTab("Experiments"); sleep(1)
            guard findAndTap(n, swipes: 5) else { lines.append("\(n): row not found"); continue }
            burst("exp\(i + 1)-open", [1.0, 3.0, 8.0])
            swipes(web, up: false, n: 3)
            let from = web.links.matching(NSPredicate(format: "label CONTAINS[c] 'search me' OR label CONTAINS[c] 'back to the essay' OR label CONTAINS[c] 'from the essay'")).firstMatch
            var tries = 0
            while !(from.exists && from.isHittable) && tries < 6 { web.swipeUp(velocity: .slow); tries += 1 }
            if !(from.exists && from.isHittable) {
                tries = 0
                while !(from.exists && from.isHittable) && tries < 30 { web.swipeUp(velocity: .fast); tries += 1 }
            }
            if from.exists && from.isHittable {
                let lab = from.label
                let start = Date()
                from.tap()
                let back = app.buttons["Back"].firstMatch
                let got = back.waitForExistence(timeout: 10)
                let t = Date().timeIntervalSince(start)
                burst("exp\(i + 1)-essay-line", [0.5, 3.0])
                barState("exp\(i + 1)-essay-line")
                lines.append(String(format: "%@: tapped '%@' -> Back after %.1f s (%@)", n, lab, t, got ? "yes" : "no"))
            } else { lines.append("\(n): essay line not found"); shot("exp\(i + 1)-no-essay-line") }
        }
        note("experiments-to-essay", lines.joined(separator: "\n"))
    }

    // MARK: R04-R06 the reader at three text sizes: longest essay, tables, figures, the Canon's cards

    func readerTour(_ cat: String?, _ tag: String) {
        launch(cat.map { ["-UIPreferredContentSizeCategoryName", $0] } ?? [])
        // 1. longest essay: Contents open and closed, both orientations
        if openFromLatestTop("Your Order Is on the Truck") {
            _ = waitShown()
            shot("\(tag)-truck-P-top"); note("\(tag)-truck-contents", "open=\(contentsIsOpen("Context window"))")
            tapContents(); shot("\(tag)-truck-P-top-toggled")
            jump("Knowledge graph", probe: "Context window", tag: "\(tag)-truck-P-kg")
            rotate(.landscapeLeft); shot("\(tag)-truck-L-kg")
            tapContents(); shot("\(tag)-truck-L-kg-toggled")
            jump("Appendix", probe: "Context window", tag: "\(tag)-truck-L-appendix")
            swipes(web, up: true, n: 2, v: .slow); sleep(1); shot("\(tag)-truck-L-appendix-table")
            rotate(.portrait); shot("\(tag)-truck-P-appendix-table")
            back()
        }
        // 2. tables: the law essay
        if openFromLatestTop("Artificial Minds and the Law") {
            _ = waitShown()
            shot("\(tag)-law-P-top")
            jump("Outside the United States", probe: "Legal person", tag: "\(tag)-law-P-outside")
            swipes(web, up: false, n: 2, v: .slow); sleep(1); shot("\(tag)-law-P-table1")
            rotate(.landscapeLeft); shot("\(tag)-law-L-table1")
            tapContents(); shot("\(tag)-law-L-table1-toggled")
            rotate(.portrait); back()
        }
        // 3. figures
        if openFromLatestTop("Folding a Protein") {
            _ = waitShown()
            shot("\(tag)-fold-P-top")
            swipes(web, up: true, n: 4, v: .default); sleep(2); shot("\(tag)-fold-P-a")
            swipes(web, up: true, n: 6, v: .default); sleep(2); shot("\(tag)-fold-P-b")
            rotate(.landscapeLeft); shot("\(tag)-fold-L-b")
            swipes(web, up: true, n: 6, v: .default); sleep(2); shot("\(tag)-fold-L-c")
            rotate(.portrait); back()
        }
        // 4. the Canon: a book card, and the way back
        if openFromLatestTop("The AI-Future Canon") {
            _ = waitShown()
            shot("\(tag)-canon-top")
            let card = web.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Exhalation")).firstMatch
            let link = web.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Exhalation")).firstMatch
            var tapped = false
            for _ in 0..<30 where !tapped {
                if card.exists && card.isHittable { card.tap(); tapped = true }
                else if link.exists && link.isHittable { link.tap(); tapped = true }
                else { web.swipeUp(velocity: .default) }
            }
            sleep(2)
            shot("\(tag)-canon-card-open"); barState("\(tag)-canon-card-open")
            rotate(.landscapeLeft); shot("\(tag)-canon-card-open-L"); barState("\(tag)-canon-card-open-L")
            key(Self.esc); sleep(2); shot("\(tag)-canon-card-after-esc"); barState("\(tag)-canon-card-after-esc")
            rotate(.portrait)
            // open again and close with its own X, if any
            if tapped {
                if card.exists && card.isHittable { card.tap() } else if link.exists && link.isHittable { link.tap() }
                sleep(2); shot("\(tag)-canon-card-open-2")
                let x = web.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'close'")).firstMatch
                note("\(tag)-canon-x", x.exists ? "close: '\(x.label)' \(x.frame) hit=\(x.isHittable)" : "no close in page")
                if x.exists && x.isHittable { x.tap(); sleep(2); shot("\(tag)-canon-card-closed-x") }
            }
            back(); shot("\(tag)-canon-after-back")
        }
    }

    func testR04ReaderDefault() { readerTour(nil, "def") }
    func testR05ReaderXXXL() { readerTour("UICTContentSizeCategoryXXXL", "xxxl") }
    func testR06ReaderAX3() { readerTour("UICTContentSizeCategoryAccessibilityXL", "ax3") }
}
