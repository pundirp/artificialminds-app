import XCTest

/// Blind tester B, round 3: the reader, more pieces, the viewer in landscape, search and settings on the big iPad,
/// the sidebar, text sizes and narrow windows. Each test runs in its own xcodebuild invocation (see the workflow).
final class BlindB3Tests: BlindBBase {

    var isPro: Bool { dev.contains("13") || dev.contains("pro") }

    /// A tab, in the tab bar or in the sidebar.
    override func tab(_ name: String) -> XCUIElement {
        let inBar = app.tabBars.buttons[name]
        if inBar.exists { return inBar.firstMatch }
        for q in [app.buttons, app.cells, app.staticTexts] {
            let e = q.matching(NSPredicate(format: "label == %@", name)).firstMatch
            if e.exists && e.isHittable { return e }
        }
        return app.buttons[name].firstMatch
    }

    func swipeIn(_ el: XCUIElement, up: Bool, n: Int, v: XCUIGestureVelocity = .fast) {
        for _ in 0..<n { if up { el.swipeUp(velocity: v) } else { el.swipeDown(velocity: v) } }
    }

    // MARK: setup: full-screen apps (the default here is windowed apps)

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

    // MARK: the longest essay, Contents

    func chapter(_ prefix: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", prefix)).firstMatch
    }

    func ensureContentsOpen() {
        if !chapter("Context window").exists {
            let c = app.buttons["Contents"].firstMatch
            if c.exists && c.isHittable { c.tap(); sleep(2) }
        }
    }

    func test10ReaderLongest() {
        launch()
        guard openFromLatest("Your Order Is on the Truck") else { return }
        for i in 0..<3 { shot(String(format: "open-%02d", i)); usleep(400_000) }
        let ok = waitShown()
        note("trace", "shown=\(ok)\n" + traceText())
        shot("top")
        let contentsOpenAtStart = chapter("Context window").exists
        note("contents-at-start", "Contents open at start: \(contentsOpenAtStart)")
        ensureContentsOpen()
        shot("contents-open")
        let appendix = app.buttons.matching(NSPredicate(format: "label MATCHES %@", "^[A-H]\\. .*"))
        note("contents-labels", (0..<min(appendix.count, 12)).map { appendix.element(boundBy: $0).label }.joined(separator: "\n"))
        let lastLabel = appendix.count > 0 ? appendix.element(boundBy: appendix.count - 1).label : "The final reply"
        for (n, p) in [(0, "Context window"), (1, "Knowledge graph"), (2, lastLabel)] {
            ensureContentsOpen()
            let c = n == 2 ? app.buttons[lastLabel].firstMatch : chapter(p)
            if c.exists && !c.isHittable { c.swipeUp() }
            if c.exists && c.isHittable { c.tap() } else { note("jump-\(n)-missing", p) }
            sleep(3)
            shot("jump-\(n)")
            note("jump-\(n)-trace", p + "\n" + String(traceText().suffix(600)))
        }
        // rotation with Contents as the jump left it, then with it toggled
        rotate(.landscapeLeft); shot("L-after-jumps")
        rotate(.portrait); shot("P-after-jumps")
        let c = app.buttons["Contents"].firstMatch
        if c.exists && c.isHittable { c.tap(); sleep(2); shot("P-contents-toggled") }
        rotate(.landscapeLeft); shot("L-contents-toggled")
        if c.exists && c.isHittable { c.tap(); sleep(2); shot("L-contents-toggled-again") }
        rotate(.portrait); shot("P-contents-toggled-again")
        // place across rotation, mid essay
        let web = app.webViews.firstMatch
        swipeIn(web, up: false, n: 3)
        swipeIn(web, up: true, n: 2, v: .slow)
        sleep(2); shot("place-0-portrait")
        rotate(.landscapeLeft); sleep(1); shot("place-1-landscape")
        rotate(.portrait); sleep(1); shot("place-2-portrait")
        // bars: tap the page, scroll up a little
        web.swipeDown(velocity: .slow); sleep(1); shot("bars-after-small-scroll-up")
        // share and more, anchors
        let share = app.buttons["Share"].firstMatch
        if share.exists && share.isHittable {
            share.tap(); sleep(3); shot("share-popover")
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.97)).tap(); sleep(2)
        } else { shot("share-not-hittable") }
        let more = app.buttons["More"].firstMatch
        if more.exists && more.isHittable {
            more.tap(); sleep(2); shot("more-menu")
            let larger = app.buttons["Larger"].firstMatch
            if larger.exists { larger.tap(); sleep(2); shot("after-larger") }
        }
        // keyboard
        key(Self.down); key(Self.down); key(" "); sleep(1); shot("kb-down-space")
        key(Self.esc); sleep(2); shot("kb-esc")
        // the end of the piece
        swipeIn(web, up: true, n: 45)
        sleep(3); shot("end-portrait")
        rotate(.landscapeLeft); swipeIn(web, up: true, n: 6); sleep(2); shot("L-end")
        rotate(.portrait)
        back()
        shot("after-back")
    }

    // MARK: pieces

    func readPiece(_ title: String, _ o: String) {
        guard openFromLatest(title) else { return }
        let ok = waitShown()
        let tag = String(title.prefix(12)).replacingOccurrences(of: " ", with: "_")
        if !ok { note("\(tag)-not-shown", traceText()) }
        shot("\(tag)-\(o)-top")
        let web = app.webViews.firstMatch
        swipeIn(web, up: true, n: 3, v: .slow); sleep(1); shot("\(tag)-\(o)-a")
        swipeIn(web, up: true, n: 8, v: .default); sleep(2); shot("\(tag)-\(o)-b")
        swipeIn(web, up: true, n: 12, v: .default); sleep(2); shot("\(tag)-\(o)-c")
        swipeIn(web, up: true, n: 35); sleep(3); shot("\(tag)-\(o)-end")
        back()
    }

    func test11Pieces() {
        launch()
        let set = isPro ? ["A Likely Story", "Folding a Protein", "Who Learns Faster"] : ["Who Killed Aldous Finch", "How Attention Works", "The AI-Future Canon"]
        for t in set { readPiece(t, "P") }
        rotate(.landscapeLeft)
        let set2 = isPro ? ["Artificial Minds and the Law"] : ["Folding a Protein"]
        for t in set2 { readPiece(t, "L") }
    }

    // MARK: experiments (each of the five, controls operated)

    func test12Experiments() {
        launch()
        let names = ["The Mirror Search", "Human or Machine", "The Grammar Trap", "The Stitched Movie", "Where the Light Begins"]
        if isPro { rotate(.landscapeLeft) }
        for n in names {
            goTab("Experiments")
            sleep(1)
            guard findAndTap(n, swipes: 4) else { continue }
            sleep(8)
            let tag = n.replacingOccurrences(of: " ", with: "_")
            shot("\(tag)-open")
            let web = app.webViews.firstMatch
            let wb = web.buttons
            var tapped = 0
            for i in 0..<min(wb.count, 10) where tapped < 4 {
                let b = wb.element(boundBy: i)
                if b.exists && b.isHittable { b.tap(); tapped += 1; sleep(2); shot("\(tag)-tap-\(tapped)-\(b.label.prefix(14))") }
            }
            if n == "Where the Light Begins" {
                // drag on the scale if there is one
                let s = web.sliders.firstMatch
                if s.exists { s.adjust(toNormalizedSliderPosition: 0.7); sleep(1); shot("\(tag)-slider") }
                else { web.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.5)).press(forDuration: 0.3, thenDragTo: web.coordinate(withNormalizedOffset: CGVector(dx: 0.7, dy: 0.5))); sleep(1); shot("\(tag)-drag") }
            }
            swipeIn(web, up: true, n: 4, v: .default); sleep(2); shot("\(tag)-mid")
            swipeIn(web, up: true, n: 25); sleep(2); shot("\(tag)-end")
            closeCover()
        }
    }

    // MARK: gallery and viewer in landscape, last picture, keyboard

    func gridCellsQ() -> [XCUIElement] {
        let header = app.staticTexts["The Collection"].firstMatch
        let y = header.exists ? header.frame.maxY : 0
        let q = app.scrollViews.firstMatch.buttons
        var out: [XCUIElement] = []
        for i in 0..<min(q.count, 60) {
            let b = q.element(boundBy: i)
            if b.exists && b.frame.minY > y && b.frame.height > 40 && b.identifier != "gallery-today" && b.isHittable { out.append(b) }
        }
        return out
    }

    func test13GalleryLandscape() {
        launch()
        rotate(.landscapeLeft)
        goTab("Gallery"); sleep(3)
        shot("L-gallery-top")
        app.swipeUp(velocity: .slow); sleep(2); shot("L-gallery-grid")
        if let first = gridCellsQ().first {
            first.tap(); sleep(3); shot("L-viewer-first")
            let about = app.buttons["About this picture"].firstMatch
            if about.exists { about.tap(); sleep(2); shot("L-viewer-about"); about.tap(); sleep(1) }
            let more = app.buttons["More"].firstMatch
            if more.exists { more.tap(); sleep(2); shot("L-viewer-more")
                let sh = app.buttons["Share"].firstMatch
                if sh.exists && sh.isHittable { sh.tap(); sleep(3); shot("L-viewer-share") }
                app.coordinate(withNormalizedOffset: CGVector(dx: 0.03, dy: 0.5)).tap(); sleep(2)
            }
            key(Self.right); sleep(2); shot("L-viewer-key-right")
            app.swipeLeft(); sleep(2); shot("L-viewer-swipe-left")
            rotate(.portrait); shot("P-viewer-rotated")
            rotate(.landscapeLeft); shot("L-viewer-rotated-back")
            app.swipeDown(velocity: .fast); sleep(2); shot("L-viewer-pull-down")
            key(Self.esc); sleep(2); shot("L-viewer-esc")
            if app.buttons["About this picture"].exists { closeCover() }
        }
        swipeIn(app, up: true, n: 25); sleep(2); shot("L-gallery-bottom")
        let cells = gridCellsQ()
        note("L-bottom-cells", cells.map { "\($0.label) \($0.frame)" }.joined(separator: "\n"))
        if let l = cells.last { l.tap(); sleep(3); shot("L-viewer-last"); app.swipeLeft(); sleep(2); shot("L-viewer-last-swipe-left"); closeCover() }
        rotate(.portrait); sleep(2); shot("P-gallery-bottom")
        let pc = gridCellsQ()
        if let l = pc.last { l.tap(); sleep(3); shot("P-viewer-last"); closeCover() }
    }

    // MARK: search on iPad, keyboard

    func test14Search() {
        launch()
        let s = app.buttons["Search"].firstMatch
        guard s.waitForExistence(timeout: 5) else { return }
        key("f", Self.cmd); sleep(2); shot("cmd-f-from-home")
        if !app.textFields["search-field"].exists { s.tap(); sleep(2) }
        shot("open")
        let field = app.textFields["search-field"]
        // the hardware keyboard reaches the field?
        key("m"); key("i"); key("n"); key("d"); sleep(2); shot("typed-by-keys")
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 6))
        for (i, ch) in "machine".enumerated() { field.typeText(String(ch)); usleep(250_000); if i % 2 == 0 { shot("typed-\(i)-\(ch)") } }
        sleep(1); shot("many")
        rotate(.landscapeLeft); shot("L-many")
        key(Self.ret); sleep(1); shot("L-after-return")
        key(Self.tabKey); sleep(1); shot("L-after-tab")
        rotate(.portrait)
        field.tap(); field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 10) + "thermostat"); sleep(2); shot("one")
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 12) + "qqqzz"); sleep(2); shot("zero")
        let clear = app.buttons["Clear"].firstMatch
        if clear.exists { clear.tap(); sleep(1); shot("cleared") }
        field.typeText("toddler"); sleep(2)
        let rows = app.buttons.matching(identifier: "search-row")
        if rows.count > 2 {
            let r = rows.element(boundBy: 2); let lab = r.label
            r.tap(); _ = waitShown(); sleep(2)
            shot("landed"); note("landed", lab)
            let web = app.webViews.firstMatch
            web.tap(); sleep(2); shot("landed-after-tap")
            web.swipeDown(velocity: .slow); sleep(2); shot("landed-after-scroll-up")
            swipeIn(web, up: false, n: 20); sleep(2); shot("landed-at-top")
            let b = app.buttons["Back"].firstMatch
            note("landed-back", "Back exists=\(b.exists) hittable=\(b.exists && b.isHittable)")
            if b.exists && b.isHittable { b.tap(); sleep(2); shot("after-back") }
        }
        if !app.textFields["search-field"].exists && app.buttons["Search"].exists { app.buttons["Search"].firstMatch.tap(); sleep(2) }
        shot("search-again")
        key(Self.esc); sleep(2); shot("after-esc")
    }

    // MARK: settings on the big iPad

    func test15Settings() {
        launch()
        app.buttons["Settings"].firstMatch.tap(); sleep(2)
        shot("open")
        rotate(.landscapeLeft); shot("L-open")
        rotate(.portrait)
        let about = button(containing: "About Artificial Minds")
        if about.exists && about.isHittable { about.tap(); sleep(12); shot("about"); app.webViews.firstMatch.swipeUp(); sleep(1); shot("about-scrolled"); back() }
        if !app.buttons["Done"].exists { app.buttons["Settings"].firstMatch.tap(); sleep(2) }
        let pp = button(containing: "Privacy policy")
        if pp.exists && pp.isHittable { pp.tap(); sleep(12); shot("privacy"); app.webViews.firstMatch.swipeUp(); sleep(1); shot("privacy-scrolled"); back(); shot("after-privacy-back") }
        if !app.buttons["Done"].exists { app.buttons["Settings"].firstMatch.tap(); sleep(2) }
        let keep = app.buttons["Keep"].firstMatch
        if keep.exists && keep.isHittable { keep.tap(); sleep(2); shot("keeping"); sleep(6); shot("keeping-later") }
        let stop = app.buttons["Stop"].firstMatch
        if stop.exists && stop.isHittable { stop.tap(); sleep(1); shot("stopped") }
        let rem = app.buttons["Remove"].firstMatch
        if rem.exists && rem.isHittable { rem.tap(); sleep(2); shot("after-remove") }
        key(Self.esc); sleep(2); shot("after-esc")
    }

    // MARK: the sidebar

    func test16Sidebar() {
        launch()
        let toggle = app.buttons["ToggleSideBar"].firstMatch
        shot("P-start")
        if toggle.exists { toggle.tap(); sleep(2); shot("P-sidebar-open"); tree("P-sidebar-open") }
        for t in ["Latest", "Gallery", "Experiments"] {
            let e = tab(t); if e.exists && e.isHittable { e.tap(); sleep(2); shot("P-sidebar-\(t)") }
        }
        app.swipeUp(); sleep(1); shot("P-sidebar-after-scroll")
        rotate(.landscapeLeft); shot("L-sidebar")
        let t2 = app.buttons["ToggleSideBar"].firstMatch
        if t2.exists && t2.isHittable { t2.tap(); sleep(2); shot("L-sidebar-toggled") ; t2.tap(); sleep(2); shot("L-sidebar-toggled-back") }
        let lat = tab("Latest"); if lat.exists && lat.isHittable { lat.tap(); sleep(2); shot("L-latest") }
        app.swipeUp(); sleep(1); app.swipeDown(); sleep(1); shot("L-latest-after-scroll")
        rotate(.portrait); shot("P-back")
        if toggle.exists && toggle.isHittable { toggle.tap(); sleep(2); shot("P-sidebar-closed") }
    }

    // MARK: text sizes

    func sizeTour(_ cat: String, _ tag: String) {
        launch(["-UIPreferredContentSizeCategoryName", cat])
        sleep(3)
        shot("\(tag)-home")
        goTab("Latest"); sleep(2); shot("\(tag)-latest")
        goTab("Experiments"); sleep(2); shot("\(tag)-experiments")
        goTab("Gallery"); sleep(2); shot("\(tag)-gallery")
        let today = app.buttons["gallery-today"].firstMatch
        if today.exists { today.tap(); sleep(3); shot("\(tag)-viewer"); let a = app.buttons["About this picture"].firstMatch; if a.exists { a.tap(); sleep(1); shot("\(tag)-viewer-about") }; closeCover() }
        rotate(.landscapeLeft); shot("\(tag)-L-gallery")
        goTab("Home"); sleep(2); shot("\(tag)-L-home")
        rotate(.portrait)
        if openFromLatest("Who Learns Faster") { _ = waitShown(); shot("\(tag)-reader") ; back() }
        app.buttons["Settings"].firstMatch.tap(); sleep(2); shot("\(tag)-settings")
        app.swipeUp(); sleep(1); shot("\(tag)-settings-scrolled")
        let d = app.buttons["Done"].firstMatch; if d.exists { d.tap(); sleep(1) }
        app.buttons["Search"].firstMatch.tap(); sleep(2)
        app.textFields["search-field"].typeText("toddler"); sleep(2); shot("\(tag)-search")
    }

    func test17SizeXXXL() { sizeTour("UICTContentSizeCategoryXXXL", "xxxl") }
    func test18SizeAX3() { sizeTour("UICTContentSizeCategoryAccessibilityXL", "ax3") }

    // MARK: narrow windows (windowed apps), several widths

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
        if openFromLatest("Same Camera") { _ = waitShown(); shot("\(tag)-reader"); let c = app.buttons["Contents"].firstMatch; if c.exists && c.isHittable { c.tap(); sleep(2); shot("\(tag)-reader-contents") ; c.tap(); sleep(1) }; back() }
        app.buttons["Search"].firstMatch.tap(); sleep(2)
        app.textFields["search-field"].typeText("lens"); sleep(2); shot("\(tag)-search")
        key(Self.esc); sleep(1)
        let d = app.buttons["Done"].firstMatch; if d.exists && d.isHittable { d.tap(); sleep(1) }
    }

    func testZ5NarrowWindows() {
        setWindowed(true)
        launch()
        sleep(2)
        shot("windowed-start"); windowInfo("start")
        let sb = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let screenW = sb.windows.firstMatch.frame.width
        let widths: [CGFloat] = isPro ? [screenW * 0.34, screenW * 0.5, screenW * 0.7] : [screenW * 0.5, screenW * 0.7]
        for (i, wd) in widths.enumerated() {
            resize(to: wd, "w\(i)")
            narrowTour("w\(i)")
        }
        // window controls menu (Slide Over, tiling)
        let ctl = sb.buttons["window-controls:org.artificial-minds.app"].firstMatch
        if ctl.exists { ctl.tap(); sleep(2); shot("window-controls"); note("window-controls-buttons", sb.buttons.allElementsBoundByIndex.prefix(40).map { "'\($0.label)' \($0.frame)" }.joined(separator: "\n"))
            for lab in ["Slide Over", "Move to Slide Over", "Left", "Tile Left"] {
                let b = sb.buttons.matching(NSPredicate(format: "label CONTAINS %@", lab)).firstMatch
                if b.exists && b.isHittable { b.tap(); sleep(3); shot("after-\(lab)"); windowInfo("after-\(lab)"); goTab("Latest"); sleep(2); shot("after-\(lab)-latest"); break }
            }
        }
        rotate(.landscapeLeft); sleep(2); shot("L-windowed"); windowInfo("L")
        resize(to: sb.windows.firstMatch.frame.width * 0.5, "L-half")
        narrowTour("L-half")
        setWindowed(false)
    }
}
