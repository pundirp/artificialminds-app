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
            let lk = web.links.matching(NSPredicate(format: "label CONTAINS %@", "Exhalation")).firstMatch
            var tapped = false
            for _ in 0..<30 where !tapped {
                if lk.exists && lk.isHittable { note("\(tag)-canon-tap", "link '\(lk.label)'"); lk.tap(); tapped = true }
                else if card.exists && card.isHittable { note("\(tag)-canon-tap", "button '\(card.label)'"); card.tap(); tapped = true }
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
                if lk.exists && lk.isHittable { lk.tap() } else if card.exists && card.isHittable { card.tap() } else if link.exists && link.isHittable { link.tap() }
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

    // MARK: R07 the five experiments, played through

    func tapWeb(_ label: String, _ tag: String, exact: Bool = true) -> Bool {
        let q = exact ? web.buttons.matching(NSPredicate(format: "label == %@", label)) : web.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", label))
        var b = q.firstMatch
        for _ in 0..<8 {
            // the first hittable match
            let n = min(q.count, 30)
            for i in 0..<n { let e = q.element(boundBy: i); if e.exists && e.isHittable { b = e; break } }
            if b.exists && b.isHittable { break }
            web.swipeUp(velocity: .slow)
        }
        if b.exists && b.isHittable { b.tap(); usleep(900_000); shot(tag); return true }
        note("\(tag)-missing", "no hittable '\(label)'")
        return false
    }

    func playExperiment(_ i: Int, _ n: String) {
        let tag = "e\(i + 1)"
        goTab("Experiments"); sleep(1)
        for _ in 0..<3 { app.swipeDown(velocity: .fast) }
        guard findAndTap(n, swipes: 5) else { return }
        burst("\(tag)-open", [1.0, 3.0, 8.0])
        barState("\(tag)-open")
        switch i {
        case 0:
            _ = tapWeb("Begin", "\(tag)-begin")
            sleep(4); shot("\(tag)-running")
            let tf = web.textFields.firstMatch
            if tf.exists && tf.isHittable { tf.tap(); tf.typeText("a voice, a feeling of pressure"); sleep(1); shot("\(tag)-typed"); key(Self.ret) }
            sleep(2)
            _ = tapWeb("File it", "\(tag)-file-it")
            sleep(2); shot("\(tag)-after-file")
        case 1:
            for k in 0..<4 { _ = tapWeb(k % 2 == 0 ? "Human" : "Machine", "\(tag)-answer-\(k)") }
            sleep(2); shot("\(tag)-after-answers")
            _ = tapWeb("Reveal", "\(tag)-reveal", exact: false)
        case 2:
            // tap words in the passage: the first few links/static texts that read "I"
            let words = web.staticTexts.matching(NSPredicate(format: "label == 'I' OR label == 'I,' OR label == 'me' OR label == 'my'"))
            var t = 0
            for k in 0..<min(words.count, 12) where t < 4 { let w = words.element(boundBy: k); if w.exists && w.isHittable { w.tap(); t += 1; usleep(600_000) } }
            note("\(tag)-words", "tapped \(t) words of \(words.count)")
            shot("\(tag)-after-words")
            _ = tapWeb("Put them back", "\(tag)-put-back")
        case 3:
            _ = tapWeb("Start the flicker", "\(tag)-start")
            sleep(3); shot("\(tag)-flicker")
            _ = tapWeb("Pause", "\(tag)-pause")
            _ = tapWeb("Swap with no blank", "\(tag)-swap")
            _ = tapWeb("Close the gaps", "\(tag)-gaps")
        default:
            swipes(web, up: true, n: 2, v: .slow); sleep(1); shot("\(tag)-scale")
            let imgs = web.images.allElementsBoundByIndex.filter { $0.exists && $0.isHittable }
            note("\(tag)-images", imgs.prefix(20).map { "'\($0.label)' \($0.frame)" }.joined(separator: "\n"))
            let a = web.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.45))
            a.press(forDuration: 0.4, thenDragTo: web.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.65)))
            sleep(1); shot("\(tag)-drag-down")
            a.press(forDuration: 0.4, thenDragTo: web.coordinate(withNormalizedOffset: CGVector(dx: 0.75, dy: 0.45)))
            sleep(1); shot("\(tag)-drag-right")
        }
        swipes(web, up: true, n: 3, v: .default); sleep(1); shot("\(tag)-mid")
        swipes(web, up: true, n: 6); sleep(2); shot("\(tag)-end")
        rotate(isPro ? .portrait : .landscapeLeft); shot("\(tag)-rotated")
        rotate(isPro ? .landscapeLeft : .portrait)
        if i == 0 {
            let sh = app.buttons["Share"].firstMatch
            if sh.exists && sh.isHittable { sh.tap(); sleep(2); shot("\(tag)-share"); dismissPopover() }
            key(Self.esc); sleep(2); shot("\(tag)-after-esc"); barState("\(tag)-after-esc")
        }
        if has("Close") { app.buttons["Close"].firstMatch.tap(); sleep(2) }
    }

    func experimentsRun(_ which: [Int]) {
        launch()
        goTab("Experiments"); sleep(2)
        if which.first == 0 { shot("tab-P") }
        rotate(.landscapeLeft)
        if which.first == 0 { shot("tab-L") }
        if !isPro { rotate(.portrait) }
        for i in which { playExperiment(i, experiments[i]) }
    }
    func testR07aExperiments() { experimentsRun([0, 1]) }
    func testR07e1() { experimentsRun([0]) }
    func testR07e2() { experimentsRun([1]) }
    func testR07e3() { experimentsRun([2]) }
    func testR07e4() { experimentsRun([3]) }
    func testR07e5() { experimentsRun([4]) }
    func testR07bExperiments() { experimentsRun([2, 3]) }
    func testR07cExperiments() { experimentsRun([4]) }

    // MARK: R08 the viewer: note, keys, pull-down, zoom, share, Save to Photos

    func pictureFrame() -> String {
        let p = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'viewer-picture-'"))
        var out: [String] = []
        for i in 0..<min(p.count, 4) { let e = p.element(boundBy: i); if e.exists { out.append("\(e.identifier) \(e.frame) hit=\(e.isHittable)") } }
        return out.joined(separator: "\n")
    }

    func viewerControls(_ step: String) {
        var s = ["picture:\n" + pictureFrame()]
        for id in ["viewer-about", "viewer-close", "viewer-status", "viewer-note"] {
            let e = app.descendants(matching: .any)[id].firstMatch
            s.append("\(id): " + (e.exists ? "\(e.frame)" : "none"))
        }
        for l in ["More", "About this picture"] { let e = app.buttons[l].firstMatch; s.append("\(l): " + (e.exists ? "\(e.frame)" : "none")) }
        let arrows = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Picture '")).allElementsBoundByIndex
        s.append("arrows: " + arrows.map { "\($0.label) \($0.frame)" }.joined(separator: "; "))
        note(step + "-controls", s.joined(separator: "\n"))
    }

    func sbAlert(_ tag: String, choose: [String]) -> String {
        let sb = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let al = sb.alerts.firstMatch
        if al.waitForExistence(timeout: 4) {
            shot("\(tag)-system-alert")
            let labels = al.buttons.allElementsBoundByIndex.map { $0.label }
            for c in choose { let b = al.buttons[c].firstMatch; if b.exists { b.tap(); return "alert buttons \(labels); chose \(c)" } }
            al.buttons.element(boundBy: 0).tap(); return "alert buttons \(labels); chose first"
        }
        return "no system alert"
    }

    func saveToPhotos(_ tag: String, choose: [String]) {
        let more = app.buttons["More"].firstMatch
        guard more.exists && more.isHittable else { note("\(tag)-no-more", "no More"); return }
        more.tap(); sleep(1)
        let save = app.buttons["Save to Photos"].firstMatch
        guard save.waitForExistence(timeout: 3) else { shot("\(tag)-no-save"); dismissPopover(); return }
        save.tap()
        let r = sbAlert(tag, choose: choose)
        burst("\(tag)-after", [0.4, 1.5, 4.0])
        let status = app.descendants(matching: .any)["viewer-status"].firstMatch
        note("\(tag)-result", r + "\nstatus: " + (status.exists ? status.label : "none") + "\napp alert: " + (app.alerts.firstMatch.exists ? app.alerts.firstMatch.label : "none"))
        if app.alerts.firstMatch.exists { shot("\(tag)-app-alert"); let c = app.alerts.firstMatch.buttons["Cancel"].firstMatch; if c.exists { c.tap() } else { app.alerts.firstMatch.buttons.element(boundBy: 0).tap() }; sleep(1) }
    }

    func testR08aViewer() {
        launch()
        goTab("Gallery"); sleep(3)
        app.swipeUp(velocity: .slow); sleep(1)
        let cells = app.scrollViews.firstMatch.buttons.allElementsBoundByIndex.filter { $0.exists && $0.isHittable && $0.frame.height > 60 && $0.identifier != "gallery-today" }
        guard let first = cells.first else { shot("no-cells"); return }
        first.tap(); sleep(3)
        shot("P-open"); viewerControls("P-open")
        let about = app.buttons["About this picture"].firstMatch
        if about.exists && about.isHittable { about.tap(); sleep(2); shot("P-about"); viewerControls("P-about"); about.tap(); sleep(1) }
        key(Self.right); sleep(2); shot("P-key-right"); viewerControls("P-key-right")
        key(Self.left); sleep(2); shot("P-key-left")
        let img = app.images.firstMatch
        if img.exists { img.pinch(withScale: 2.5, velocity: 2); sleep(2); shot("P-pinch"); img.doubleTap(); sleep(2); shot("P-doubletap"); img.doubleTap(); sleep(1) }
        // share popover
        let more = app.buttons["More"].firstMatch
        if more.exists && more.isHittable {
            more.tap(); sleep(1); shot("P-more")
            let sh = app.buttons["Share"].firstMatch
            if sh.exists && sh.isHittable { sh.tap(); sleep(3); shot("P-share"); dismissPopover(); sleep(1) }
        }
        // landscape
        rotate(.landscapeLeft); shot("L-open"); viewerControls("L-open")
        if about.exists && about.isHittable { about.tap(); sleep(2); shot("L-about"); viewerControls("L-about"); about.tap(); sleep(1) }
        // pull-down and Escape
        rotate(.portrait)
        app.swipeDown(velocity: .fast); sleep(2); shot("P-pull-down"); note("pull-down", "viewer still open: \(app.buttons["About this picture"].exists || app.buttons["More"].exists)")
        if app.descendants(matching: .any)["viewer-close"].exists { key(Self.esc); sleep(2); shot("P-esc"); note("esc", "viewer still open: \(app.descendants(matching: .any)["viewer-close"].exists)") }
        // the last picture, then allow Photos
        if app.descendants(matching: .any)["viewer-close"].exists { app.descendants(matching: .any)["viewer-close"].firstMatch.tap(); sleep(2) }
        swipes(app, up: true, n: 25); sleep(2); shot("gallery-bottom")
        let last = app.scrollViews.firstMatch.buttons.allElementsBoundByIndex.filter { $0.exists && $0.isHittable && $0.frame.height > 60 }.last
        if let l = last { l.tap(); sleep(3); shot("last-open"); viewerControls("last"); key(Self.right); sleep(1); app.swipeLeft(); sleep(2); shot("last-after-next") }
    }

    func testR08bSave() {
        app.resetAuthorizationStatus(for: .photos)
        launch(); goTab("Gallery"); sleep(2)
        let t = app.buttons["gallery-today"].firstMatch; if t.exists { t.tap(); sleep(3) }
        shot("viewer")
        saveToPhotos("save-deny", choose: ["Don’t Allow", "Don't Allow"])
        saveToPhotos("save-deny-again", choose: ["Don’t Allow", "Don't Allow"])
        app.resetAuthorizationStatus(for: .photos)
        launch(); goTab("Gallery"); sleep(2)
        if t.exists { t.tap(); sleep(3) }
        saveToPhotos("save-allow", choose: ["Allow", "Allow Access", "Allow Full Access", "OK"])
        saveToPhotos("save-allow-again", choose: ["Allow"])
    }

    // MARK: R09 lists, bars, sidebar, Home taps

    func homeLabels(_ n: Int) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", "\(n). ")).firstMatch
    }

    func testR09aLists() {
        launch()
        for (o, ori) in ([("P", .portrait), ("L", .landscapeLeft)] as [(String, UIDeviceOrientation)]) {
            rotate(ori)
            goTab("Home"); sleep(2); shot("\(o)-home")
            goTab("Latest"); sleep(2); shot("\(o)-latest")
            goTab("Experiments"); sleep(2); shot("\(o)-experiments")
            goTab("Gallery"); sleep(2); shot("\(o)-gallery")
            tree("\(o)-chrome")
        }
        // sidebar in landscape, then portrait
        let toggle = app.buttons["ToggleSideBar"].firstMatch
        if toggle.exists && toggle.isHittable { toggle.tap(); sleep(2); shot("L-sidebar-toggled"); toggle.tap(); sleep(2) }
        shot("L-sidebar-state")
        for t in ["Latest", "Experiments", "Gallery", "Home"] {
            goTab(t); sleep(2); shot("L-sel-\(t)")
            if t == "Experiments" || t == "Latest" { app.swipeUp(); sleep(1); shot("L-sel-\(t)-scrolled"); app.swipeDown(); sleep(1) }
        }
        rotate(.portrait)
        if toggle.exists && toggle.isHittable { toggle.tap(); sleep(2); shot("P-sidebar-open"); goTab("Experiments"); sleep(2); shot("P-sidebar-experiments"); app.swipeUp(); sleep(1); shot("P-sidebar-experiments-scrolled"); if toggle.exists && toggle.isHittable { toggle.tap(); sleep(2) } }
    }

    func testR09bBarsHome() {
        launch()
        // bars: an experiment and the reader
        goTab("Experiments"); sleep(1)
        if findAndTap("The Grammar Trap", swipes: 4) { sleep(4); shot("bar-experiment"); if has("Close") { app.buttons["Close"].firstMatch.tap(); sleep(2) } }
        if openFromLatestTop("Who Learns Faster") { _ = waitShown(); web.swipeUp(velocity: .slow); web.swipeDown(velocity: .slow); sleep(1); shot("bar-reader"); back() }
        // Home: rapid taps on the columns, landscape (wide) and portrait
        for (o, ori) in ([("L", .landscapeLeft), ("P", .portrait)] as [(String, UIDeviceOrientation)]) {
            rotate(ori); goTab("Home"); sleep(2)
            for n in [3, 7, 2, 9, 5, 10, 1] { let e = homeLabels(n); if e.exists && e.isHittable { e.tap() } }
            shot("\(o)-home-rapid-0s"); sleep(2); shot("\(o)-home-rapid-2s")
            let e4 = homeLabels(4); if e4.exists && e4.isHittable { e4.tap(); sleep(2); shot("\(o)-home-card4-open") }
            tree("\(o)-home-open")
            // a tap on the open card's text
            let read = app.buttons["Read"].firstMatch
            if read.exists {
                let f = read.frame
                app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: f.midX, dy: f.minY - 60)).tap()
                sleep(3); shot("\(o)-home-text-tapped"); barState("\(o)-home-text-tapped")
                if has("Back") { back() }
                if has("Close") { app.buttons["Close"].firstMatch.tap(); sleep(2) }
            }
        }
    }

    // MARK: R10 settings and search (and Escape on each)

    func testR10SettingsSearch() {
        launch()
        app.buttons["Settings"].firstMatch.tap(); sleep(2)
        shot("settings"); buttonList("settings")
        rotate(.landscapeLeft); shot("settings-L"); rotate(.portrait)
        let larger = app.buttons["Larger"].firstMatch
        if larger.exists && larger.isHittable { larger.tap(); larger.tap(); sleep(1); shot("settings-larger") }
        let smaller = app.buttons["Smaller"].firstMatch
        if smaller.exists && smaller.isHittable { smaller.tap(); smaller.tap(); sleep(1) }
        let about = button(containing: "About Artificial Minds")
        if about.exists && about.isHittable { about.tap(); sleep(6); shot("about"); barState("about"); key(Self.esc); sleep(2); shot("about-esc"); barState("about-esc"); if has("Back") { back() } }
        if !app.buttons["Done"].exists { app.buttons["Settings"].firstMatch.tap(); sleep(2) }
        let pp = button(containing: "Privacy policy")
        if pp.exists && pp.isHittable { pp.tap(); sleep(6); shot("privacy"); barState("privacy"); if has("Back") { back() } }
        if !app.buttons["Done"].exists { app.buttons["Settings"].firstMatch.tap(); sleep(2) }
        key(Self.esc); sleep(2); shot("settings-esc"); note("settings-esc", "Done still shown: \(app.buttons["Done"].exists)")
        if app.buttons["Done"].exists { app.buttons["Done"].firstMatch.tap(); sleep(1) }
        // search from the Gallery tab with Command-F
        goTab("Gallery"); sleep(2)
        key("f", Self.cmd); sleep(2); shot("search-cmd-f-gallery"); note("cmd-f", "field: \(app.textFields["search-field"].exists)")
        let field = app.textFields["search-field"]
        if !field.exists { app.buttons["Search"].firstMatch.tap(); sleep(2) }
        shot("search-open")
        if field.exists { field.tap() }
        for (i, ch) in "attention".enumerated() { field.typeText(String(ch)); usleep(300_000); if i % 3 == 2 { shot("search-typed-\(i)") } }
        sleep(1); shot("search-many")
        rotate(.landscapeLeft); shot("search-many-L"); rotate(.portrait)
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 12) + "thermostat"); sleep(2); shot("search-one")
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 12) + "qqqzz"); sleep(2); shot("search-zero")
        key(Self.esc); sleep(2); shot("search-esc"); note("search-esc", "field after Esc: \(field.exists)")
        if field.exists { app.swipeDown(velocity: .fast); sleep(2); shot("search-swipe-down") }
    }

    // MARK: R11 without the animation-stop switch: Home live, reader, relaunch where left

    func testR11Live() {
        launch(["-uiTestingTrace"], uiTesting: false)
        burst("live-home", [0.5, 1.5, 3.0, 6.0, 10.0])
        rotate(.landscapeLeft); burst("live-home-L", [1.0, 4.0]); rotate(.portrait)
        for n in [2, 6, 9] { let e = homeLabels(n); if e.exists && e.isHittable { e.tap() } }
        burst("live-home-taps", [0.3, 1.0, 3.0])
        if openFromLatestTop("A Likely Story") {
            burst("live-reader-open", [0.2, 0.6, 1.2, 3.0])
            _ = waitShown(20); swipes(web, up: true, n: 4, v: .slow); sleep(1); shot("live-reader-mid")
            app.terminate(); sleep(1)
            launch(["-uiTestingTrace"], uiTesting: false); sleep(3); shot("relaunch-after-reader")
        }
        goTab("Gallery"); sleep(2); swipes(app, up: true, n: 6, v: .default); sleep(1); shot("live-gallery-scrolled")
        app.terminate(); sleep(1)
        launch(["-uiTestingTrace"], uiTesting: false); sleep(3); shot("relaunch-after-gallery")
        goTab("Latest"); sleep(2); swipes(app, up: true, n: 3, v: .default); shot("live-latest-scrolled")
        XCUIDevice.shared.press(.home); sleep(65); app.activate(); burst("latest-after-background", [0.5, 3.0])
    }

    // MARK: R12, R13 the chrome at XXXL and AX3

    func chromeTour(_ cat: String, _ tag: String) {
        launch(["-UIPreferredContentSizeCategoryName", cat])
        sleep(2)
        for (o, ori) in ([("P", .portrait), ("L", .landscapeLeft)] as [(String, UIDeviceOrientation)]) {
            rotate(ori)
            goTab("Home"); sleep(2); shot("\(tag)-\(o)-home")
            goTab("Latest"); sleep(2); shot("\(tag)-\(o)-latest")
            goTab("Experiments"); sleep(2); shot("\(tag)-\(o)-experiments")
            goTab("Gallery"); sleep(2); shot("\(tag)-\(o)-gallery")
        }
        rotate(.portrait)
        tree("\(tag)-tabs")
        if openFromLatestTop("A Likely Story") {
            _ = waitShown(); shot("\(tag)-reader")
            if !contentsIsOpen("1.") { tapContents() }
            shot("\(tag)-reader-contents"); back()
        }
        app.buttons["Settings"].firstMatch.tap(); sleep(2); shot("\(tag)-settings"); app.swipeUp(); sleep(1); shot("\(tag)-settings-scrolled")
        if app.buttons["Done"].exists { app.buttons["Done"].firstMatch.tap(); sleep(1) }
        app.buttons["Search"].firstMatch.tap(); sleep(2)
        app.textFields["search-field"].typeText("toddler"); sleep(2); shot("\(tag)-search")
        key(Self.esc); sleep(1); if app.buttons["Done"].exists { app.buttons["Done"].firstMatch.tap(); sleep(1) }
        goTab("Gallery"); sleep(1)
        let today = app.buttons["gallery-today"].firstMatch
        if today.exists { today.tap(); sleep(3); shot("\(tag)-viewer"); let a = app.buttons["About this picture"].firstMatch; if a.exists { a.tap(); sleep(1); shot("\(tag)-viewer-about") } }
    }

    func testR12ChromeXXXL() { chromeTour("UICTContentSizeCategoryXXXL", "xxxl") }
    func testR13ChromeAX3() { chromeTour("UICTContentSizeCategoryAccessibilityXL", "ax3") }

    // MARK: R14 accessibility audit

    func testR14Audit() {
        launch()
        audit("home"); goTab("Latest"); sleep(2); audit("latest"); goTab("Experiments"); sleep(2); audit("experiments")
        goTab("Gallery"); sleep(2); audit("gallery")
        let today = app.buttons["gallery-today"].firstMatch
        if today.exists { today.tap(); sleep(3); audit("viewer"); if has("Close") { app.buttons["Close"].firstMatch.tap(); sleep(2) } else { key(Self.esc); sleep(2) } }
        app.buttons["Settings"].firstMatch.tap(); sleep(2); audit("settings"); if app.buttons["Done"].exists { app.buttons["Done"].firstMatch.tap(); sleep(1) }
        app.buttons["Search"].firstMatch.tap(); sleep(2); app.textFields["search-field"].typeText("toddler"); sleep(2); audit("search")
        if app.buttons["Done"].exists { app.buttons["Done"].firstMatch.tap(); sleep(1) }
        if openFromLatestTop("Who Learns Faster") { _ = waitShown(); audit("reader") }
    }

    // MARK: R15 narrow windows

    func setWindowed(_ on: Bool) {
        let prefs = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
        prefs.launch(); sleep(2)
        let m = prefs.staticTexts["Multitasking & Gestures"].firstMatch
        if m.waitForExistence(timeout: 5) { m.tap(); sleep(2) }
        let f = prefs.staticTexts[on ? "Windowed Apps" : "Full Screen Apps"].firstMatch
        if f.exists { f.tap(); sleep(2) }
        prefs.terminate()
    }

    func resize(to width: CGFloat, _ tag: String) {
        let sb = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let w = app.windows.firstMatch.frame
        let origin = sb.coordinate(withNormalizedOffset: .zero)
        let start = origin.withOffset(CGVector(dx: w.maxX - 5, dy: w.maxY - 5))
        let end = origin.withOffset(CGVector(dx: w.minX + width, dy: w.maxY - 5))
        start.press(forDuration: 0.6, thenDragTo: end)
        sleep(3)
        windowInfo(tag)
    }

    func narrowTour(_ tag: String) {
        goTab("Home"); sleep(2); shot("\(tag)-home")
        goTab("Latest"); sleep(2); shot("\(tag)-latest")
        goTab("Gallery"); sleep(2); shot("\(tag)-gallery")
        goTab("Experiments"); sleep(2); shot("\(tag)-experiments")
        if openFromLatestTop("Your Order Is on the Truck") { _ = waitShown(); shot("\(tag)-reader"); tapContents(); shot("\(tag)-reader-contents-toggled"); if !has("Back") { tapContents(); if !has("Back") { app.swipeDown(velocity: .fast); sleep(1) } }; back() }
        if app.buttons["Search"].exists { app.buttons["Search"].firstMatch.tap(); sleep(2); app.textFields["search-field"].typeText("lens"); sleep(2); shot("\(tag)-search"); key(Self.esc); sleep(1)
            if app.buttons["Done"].exists { app.buttons["Done"].firstMatch.tap(); sleep(1) } }
    }

    func testR15Narrow() {
        setWindowed(true)
        launch(); sleep(2)
        shot("windowed-start"); windowInfo("start")
        for (i, wd) in [CGFloat(375), 520, 680].enumerated() { resize(to: wd, "w\(Int(wd))"); narrowTour("w\(i)-\(Int(wd))") }
        rotate(.landscapeLeft); sleep(2); resize(to: 600, "L-600"); narrowTour("L-600")
        setWindowed(false)
    }

    // MARK: R01b the reader's Share, keys, background, Escape (split from R01)

    func testR01bReaderKeys() {
        launch()
        guard openFromLatestTop("Your Order Is on the Truck") else { return }
        _ = waitShown()
        jump("Evaluation", probe: "Context window", tag: "eval")
        web.swipeDown(velocity: .slow); sleep(1)
        let share = app.buttons["Share"].firstMatch
        if share.exists && share.isHittable {
            share.tap(); burst("share", [1.0, 3.0, 6.0])
            dismissPopover(); shot("share-dismissed")
        }
        let more = app.buttons["More"].firstMatch
        if more.exists && more.isHittable { more.tap(); sleep(2); shot("more"); key(Self.esc); sleep(1); shot("more-esc"); if app.buttons["Larger"].exists { app.coordinate(withNormalizedOffset: CGVector(dx: 0.6, dy: 0.6)).tap(); sleep(1) } }
        shot("keys-start")
        key(" "); sleep(1); shot("key-space")
        key(" ", Self.shift); sleep(1); shot("key-shift-space")
        key(Self.down); key(Self.down); key(Self.down); sleep(1); shot("key-down-x3")
        key(Self.tabKey); sleep(1); shot("key-tab-1")
        key(Self.tabKey); sleep(1); shot("key-tab-2")
        XCUIDevice.shared.press(.home)
        sleep(62)
        app.activate()
        burst("after-background", [0.5, 3.0])
        key(Self.esc); sleep(2); shot("after-esc"); barState("after-esc")
    }

    // MARK: R03b an experiment's essay line, confirmed with its label

    func testR03bEssayLine() {
        var lines: [String] = []
        for (i, n) in [(0, "The Mirror Search"), (3, "The Stitched Movie")] {
            launch()
            goTab("Experiments"); sleep(1)
            guard findAndTap(n, swipes: 5) else { continue }
            sleep(6)
            let links = web.links.allElementsBoundByIndex.prefix(30).map { "'\($0.label)' \($0.frame) hit=\($0.isHittable)" }
            lines.append("\(n) links:\n" + links.joined(separator: "\n"))
            let from = web.links.matching(NSPredicate(format: "label CONTAINS[c] 'search me'")).firstMatch
            if from.exists && from.isHittable {
                lines.append("tapping '\(from.label)' \(from.frame)")
                from.tap(); burst("e\(i + 1)-line", [0.5, 3.0]); barState("e\(i + 1)-line")
            } else { lines.append("no hittable search-me link") }
            if has("Close") { app.buttons["Close"].firstMatch.tap(); sleep(2) }
        }
        note("essay-lines", lines.joined(separator: "\n"))
        // the tab's own "From the essay" card
        goTab("Experiments"); sleep(1)
        let card = button(containing: "From the essay")
        if card.exists && card.isHittable { card.tap(); burst("tab-from-essay", [0.5, 3.0]); barState("tab-from-essay") }
    }

    func testR15bNarrow() {
        setWindowed(true)
        launch(); sleep(2)
        for (i, wd) in [CGFloat(680), 520].enumerated() { resize(to: wd, "w\(Int(wd))"); narrowTour("w\(i)-\(Int(wd))") }
        rotate(.landscapeLeft); sleep(2); resize(to: 600, "L-600"); narrowTour("L-600")
        rotate(.portrait)
        setWindowed(false)
    }

    func testR16Escape() {
        launch()
        goTab("Gallery"); sleep(2)
        let t = app.buttons["gallery-today"].firstMatch
        if t.exists { t.tap(); sleep(3); shot("viewer"); key(Self.esc); sleep(2); shot("viewer-after-esc"); note("viewer-esc", "viewer open after Esc: \(app.descendants(matching: .any)["viewer-close"].exists)") }
        if app.descendants(matching: .any)["viewer-close"].exists { app.descendants(matching: .any)["viewer-close"].firstMatch.tap(); sleep(2) }
        goTab("Experiments"); sleep(1)
        if findAndTap("The Grammar Trap", swipes: 4) { sleep(5); key(Self.esc); sleep(2); shot("experiment-after-esc"); note("exp-esc", "Close after Esc: \(has("Close"))")
            let sh = app.buttons["Share"].firstMatch
            if sh.exists && sh.isHittable { sh.tap(); sleep(3); shot("experiment-share"); key(Self.esc); sleep(2); shot("experiment-share-esc") }
        }
    }
}

