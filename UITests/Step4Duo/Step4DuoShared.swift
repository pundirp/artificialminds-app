import XCTest

/// Step 4 tester "duo": journeys shared by the iPhone Duo and the iPhone 17 (the Canon's book card, Figure 9, the
/// visit counter, turning, the experiments' links, the viewer and the share sheets).
extension Step4DuoBase {

    var plainArgs: [String] { ["-uiTesting", "-latestLastVisit", "", "-introDismissed", "YES"] }

    // MARK: Scrolling a web element into view (as VisitCountTests and JourneyTests do)

    @discardableResult
    func scrollIntoView(_ e: XCUIElement, in web: XCUIElement, steps: Int = 50) -> Bool {
        guard e.waitForExistence(timeout: 8) else { return false }
        let w = app.windows.firstMatch.frame
        let top = w.minY + w.height * 0.22, bottom = w.maxY - w.height * 0.22
        for _ in 0..<steps {
            guard e.exists else { return false }
            let y = e.frame.midY
            if e.frame.height <= 0 { web.swipeUp(velocity: .slow); continue }
            if y >= top, y <= bottom { return true }
            if abs(y - (y < top ? top : bottom)) > w.height * 3 {
                if y > bottom { web.swipeUp(velocity: .fast) } else { web.swipeDown(velocity: .fast) }
                sleep(1)
                continue
            }
            let from = web.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: y > bottom ? 0.7 : 0.35))
            let to = web.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: y > bottom ? 0.35 : 0.7))
            from.press(forDuration: 0.05, thenDragTo: to, withVelocity: .slow, thenHoldForDuration: 0.3)
        }
        let y = e.frame.midY
        return e.frame.height > 0 && y >= top && y <= bottom
    }

    func webLink(_ text: String) -> (link: XCUIElement, page: XCUIElement) {
        let p = NSPredicate(format: "elementType == %d AND label CONTAINS %@", XCUIElement.ElementType.link.rawValue, text)
        return (app.links.matching(p).firstMatch, app.webViews.containing(p).firstMatch)
    }

    /// Every button and text outside the web views (sheets, bars, menus), with frames, from one snapshot.
    func controlsNote(_ label: String, root: XCUIElement? = nil) {
        guard let snap = try? (root ?? app).snapshot() else { return }
        let kinds: [XCUIElement.ElementType] = [.button, .staticText, .textField, .searchField, .switch]
        var lines: [String] = []
        func walk(_ x: XCUIElementSnapshot) {
            if x.elementType == .webView { return }
            if kinds.contains(x.elementType), !(x.label.isEmpty && x.identifier.isEmpty), x.frame.width > 0 {
                let f = x.frame
                lines.append("\(Step4DuoBase.typeNames[x.elementType.rawValue] ?? "?")|\(x.identifier)|\(x.label.prefix(90).replacingOccurrences(of: "\n", with: " / "))|\(Int(f.minX)),\(Int(f.minY)),\(Int(f.width))x\(Int(f.height))")
            }
            for c in x.children { walk(c) }
        }
        walk(snap)
        note(label + "-controls", lines.prefix(120).joined(separator: "\n"))
    }

    /// Every image under an element, with its label and frame, from one snapshot.
    func snapImages(_ root: XCUIElement) -> [(String, CGRect)] {
        guard let snap = try? root.snapshot() else { return [] }
        var out: [(String, CGRect)] = []
        func walk(_ x: XCUIElementSnapshot) {
            if x.elementType == .image, x.frame.height > 30 { out.append((x.label, x.frame)) }
            for c in x.children { walk(c) }
        }
        walk(snap)
        return out
    }

    func tapCentre(_ e: XCUIElement) { e.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap() }

    func edgeSwipe() {
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.005, dy: 0.55))
        start.press(forDuration: 0.1, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.55)), withVelocity: .fast, thenHoldForDuration: 0.1)
        sleep(2)
    }

    // MARK: The visit counter's hidden trace

    func countHeader() -> String {
        let el = app.staticTexts["count-trace"].firstMatch
        return el.exists ? (el.label.split(separator: "\n").first.map(String.init) ?? "") : "no count trace on this screen"
    }

    func countLines() -> [String] {
        let el = app.staticTexts["count-trace"].firstMatch
        guard el.exists else { return [] }
        return el.label.split(separator: "\n").dropFirst().map(String.init)
    }

    @discardableResult
    func waitCounts(_ n: Int, timeout: TimeInterval = 30) -> [String] {
        let start = Date()
        var c = countLines()
        while c.count < n && Date().timeIntervalSince(start) < timeout { sleep(1); c = countLines() }
        return c
    }

    /// Notes the trace's header and every count line, with what is on the screen.
    @discardableResult
    func countNote(_ label: String) -> Int {
        let c = countLines()
        note(label + "-counts", "header: \(countHeader())\nlines: \(c.count)\n" + c.joined(separator: "\n")
             + "\nbar: \(any("bar-title").exists ? any("bar-title").label : "-") back: \(app.buttons["Back"].firstMatch.exists) close: \(app.buttons["Close"].firstMatch.exists)"
             + "\nreader: \(traceTail("reader-trace", chars: 300))")
        return c.count
    }

    // MARK: The Canon's book card (NEW-canon, NT-canon)

    func canonCard(_ title: String) -> XCUIElement {
        app.webViews.firstMatch.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", "Open details for \(title)")).firstMatch
    }

    func modalIsOpen() -> Bool {
        let w = app.webViews.firstMatch
        return w.staticTexts["What it is about"].exists || w.buttons["Close"].exists
    }

    func modalLook(_ label: String) {
        let w = app.webViews.firstMatch
        let close = w.buttons["Close"].firstMatch
        let title = w.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Exhalation")).firstMatch
        let backB = app.buttons["Back"].firstMatch
        let bar = any("bar-title")
        var s = "modal open: " + String(modalIsOpen())
        s += "\nweb Close: " + (close.exists ? "\(close.frame) hittable \(close.isHittable)" : "none")
        s += "\napp Back: " + (backB.exists ? "\(backB.frame) hittable \(backB.isHittable)" : "none")
        s += "\nbar-title: " + (bar.exists ? bar.label + " \(bar.frame)" : "-")
        s += "\ntitle text: " + (title.exists ? title.label + " \(title.frame)" : "-")
        for n in ["The Historian", "The Builder", "The Sage"] {
            let e = w.staticTexts[n].firstMatch
            s += "\n\(n): \(e.exists ? "\(e.frame)" : "-")"
        }
        // One snapshot of the page instead of a query per image (the Canon page holds many covers).
        let win = app.windows.firstMatch.frame
        let all = snapImages(w)
        s += "\nimages: " + all.prefix(14).map { "\($0.0.prefix(40))|\(Int($0.1.minX)),\(Int($0.1.minY)),\(Int($0.1.width))x\(Int($0.1.height))" }.joined(separator: " ; ")
        // The portraits and covers on screen: what the pixels inside each image frame are (a blank image is all paper).
        let shown = all.filter { $0.1.maxY > win.minY + 20 && $0.1.minY < win.maxY - 20 }.prefix(6)
        if !shown.isEmpty { look(label + "-images", regions: shown.map { (String($0.0.prefix(30)), $0.1.intersection(win)) }, cols: 0) }
        s += "\nreader: \(traceTail("reader-trace", chars: 300))"
        note(label + "-modal", s)
    }

    /// Opens the Exhalation card by a tap at its middle; returns true when the pop-up shows.
    @discardableResult
    func openCanonCard(_ label: String) -> Bool {
        let web = app.webViews.firstMatch
        var card = canonCard("Exhalation")
        if !card.waitForExistence(timeout: 6) {
            card = web.staticTexts["Exhalation: Stories"].firstMatch
        }
        guard scrollIntoView(card, in: web) else { note(label + "-card", "card not brought into view; exists \(card.exists)"); shot(label + "-card-missing"); return false }
        note(label + "-card", "card: \(card.label) \(card.frame)")
        shot(label + "-card-in-view")
        tapCentre(card)
        usleep(400_000); shot(label + "-tap-0.4s")
        sleep(2)
        if !modalIsOpen() {
            // Second try: the book's title inside the card.
            let t = web.staticTexts["Exhalation: Stories"].firstMatch
            if t.exists && t.isHittable { tapCentre(t); sleep(2) }
        }
        shot(label + "-open")
        modalLook(label + "-open")
        return modalIsOpen()
    }

    func canonJourney(_ tag: String, escape: Bool = true) {
        guard openFromLatest("The AI-Future Canon") else { note("\(tag)-canon", "no Canon row"); return }
        waitShown(); sleep(3)
        shot("\(tag)-canon-top")
        let web = app.webViews.firstMatch
        // 1. Open, read down to the elders' verdicts, Close
        if openCanonCard("\(tag)-1") {
            for k in 1...8 {
                web.swipeUp(velocity: .slow); sleep(1)
                shot(String(format: "%@-1-scroll%02d", tag, k))
                if web.staticTexts["The Sage"].exists && web.staticTexts["The Sage"].frame.maxY < app.windows.firstMatch.frame.maxY - 80 { break }
            }
            sleep(2); shot("\(tag)-1-verdicts"); modalLook("\(tag)-1-verdicts")
            web.swipeUp(velocity: .slow); sleep(1); shot("\(tag)-1-verdicts-end")
            let close = web.buttons["Close"].firstMatch
            if close.exists {
                note("\(tag)-1-close-frame", "\(close.frame) hittable \(close.isHittable); app bar back \(app.buttons["Back"].firstMatch.exists ? "\(app.buttons["Back"].firstMatch.frame)" : "-")")
                tapCentre(close); sleep(2)
            } else { note("\(tag)-1-close", "no Close in the page") }
            shot("\(tag)-1-after-close"); modalLook("\(tag)-1-after-close")
            whereAmI("\(tag)-1-after-close")
        }
        // 2. Open, Close at once (from the top of the pop-up): back at the same place?
        let before = canonCard("Exhalation")
        let f0 = before.exists ? before.frame : .zero
        if openCanonCard("\(tag)-2") {
            let close = web.buttons["Close"].firstMatch
            if close.exists { tapCentre(close); sleep(2) }
            let f1 = before.exists ? before.frame : .zero
            shot("\(tag)-2-after-close")
            note("\(tag)-2-place", "card frame before \(f0) after \(f1); modal open \(modalIsOpen())")
        }
        // 3. Escape (a hardware key; on a phone the simulator still sends it)
        if escape, openCanonCard("\(tag)-3") {
            web.typeKey(XCUIKeyboardKey.escape, modifierFlags: [])
            sleep(2); shot("\(tag)-3-after-escape"); modalLook("\(tag)-3-after-escape")
            if modalIsOpen() { let c = web.buttons["Close"].firstMatch; if c.exists { tapCentre(c); sleep(2) } }
        }
        // 4. A tap on the dimmed page beside the pop-up
        if openCanonCard("\(tag)-4") {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.97)).tap(); sleep(2)
            shot("\(tag)-4-after-tap-outside"); modalLook("\(tag)-4-after-tap-outside")
            if modalIsOpen() { let c = web.buttons["Close"].firstMatch; if c.exists { tapCentre(c); sleep(2) } }
        }
        // 5. An edge swipe while the pop-up is open
        if openCanonCard("\(tag)-5") {
            edgeSwipe()
            shot("\(tag)-5-after-edge-swipe"); modalLook("\(tag)-5-after-edge-swipe"); whereAmI("\(tag)-5-after-edge-swipe")
            if modalIsOpen() { let c = web.buttons["Close"].firstMatch; if c.exists { tapCentre(c); sleep(2) } }
        }
        // 6. The app's Back while the pop-up is open, then the Canon again: where does it come back?
        if app.buttons["Back"].firstMatch.exists, openCanonCard("\(tag)-6") {
            let b = app.buttons["Back"].firstMatch
            note("\(tag)-6-back", "Back \(b.frame) hittable \(b.isHittable)")
            if b.isHittable { b.tap() } else { tapCentre(b) }
            sleep(2); shot("\(tag)-6-after-back"); whereAmI("\(tag)-6-after-back")
            if openFromLatest("The AI-Future Canon") {
                waitShown(); sleep(3); shot("\(tag)-6-canon-again"); modalLook("\(tag)-6-canon-again")
                back()
            }
        } else if app.buttons["Back"].firstMatch.exists { back() }
    }

    // MARK: Figure 9 on the toddler essay (NEW-fig9)

    func fig9(_ tag: String, args: [String], larger: Int) {
        launch(args)
        guard openFromLatest("Who Learns Faster") else { note("\(tag)-fig9", "no toddler essay"); return }
        waitShown(); sleep(3)
        shot("\(tag)-top")
        for _ in 0..<larger {
            app.swipeDown(velocity: .slow)
            if tapIf(app.buttons["More"].firstMatch, wait: 3) {
                usleep(600_000)
                let l = app.buttons["Larger"].firstMatch
                if l.exists && l.isEnabled { l.tap() } else { tapAway(); break }
                usleep(800_000)
            }
        }
        if larger > 0 { sleep(2); shot("\(tag)-top-larger"); note("\(tag)-larger", traceTail("reader-trace", chars: 300)) }
        let web = app.webViews.firstMatch
        let take = web.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "A slow loop builds a fast one")).firstMatch
        let cap = web.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Figure 9")).firstMatch
        var found = scrollIntoView(take, in: web, steps: 80)
        if !found { found = scrollIntoView(cap, in: web, steps: 40) }
        sleep(2)
        let winMaxY = app.windows.firstMatch.frame.maxY
        let imgs = snapImages(web).filter { $0.1.height > 100 && $0.1.maxY > 0 && $0.1.minY < winMaxY }
        note("\(tag)-fig9", "found: \(found)\ntake: \(take.exists ? "\(take.frame)" : "-")\ncaption: \(cap.exists ? "\(cap.label.prefix(80)) \(cap.frame)" : "-")\nimages in view: " + imgs.map { "\($0.0.prefix(60))|\($0.1)" }.joined(separator: " ; ") + "\nwindow \(app.windows.firstMatch.frame)")
        shot("\(tag)-fig9-a")
        fig9Pixels("\(tag)-fig9-a")
        // The figure's middle at the middle of the screen, then its caption
        let drag = web.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.7))
        drag.press(forDuration: 0.05, thenDragTo: web.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)), withVelocity: .slow, thenHoldForDuration: 0.3)
        sleep(1); shot("\(tag)-fig9-b"); fig9Pixels("\(tag)-fig9-b")
        drag.press(forDuration: 0.05, thenDragTo: web.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.45)), withVelocity: .slow, thenHoldForDuration: 0.3)
        sleep(1); shot("\(tag)-fig9-c"); fig9Pixels("\(tag)-fig9-c")
        // A sideways drag on the figure: does the page pan?
        let mid = web.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.4))
        mid.press(forDuration: 0.05, thenDragTo: web.coordinate(withNormalizedOffset: CGVector(dx: 0.1, dy: 0.4)), withVelocity: .slow, thenHoldForDuration: 0.3)
        sleep(1); shot("\(tag)-fig9-after-sideways"); fig9Pixels("\(tag)-fig9-after-sideways")
        note("\(tag)-fig9-after-sideways", "take: \(take.exists ? "\(take.frame)" : "-") caption: \(cap.exists ? "\(cap.frame)" : "-")")
        back()
        app.terminate()
    }

    // MARK: Turning: the app and two of the system's own apps (H5-C13)

    func turnProbe(_ target: XCUIApplication, _ label: String) {
        let turns: [(String, UIDeviceOrientation)] = [("p", .portrait), ("l", .landscapeLeft), ("r", .landscapeRight)]
        for (n, o) in turns {
            XCUIDevice.shared.orientation = o
            sleep(3)
            let img = XCUIScreen.main.screenshot().image
            shot("\(label)-\(n)")
            let w = target.windows.firstMatch
            let sb = springboard.statusBars.firstMatch
            let tb = target.tabBars.firstMatch
            note("\(label)-\(n)", "asked \(o.rawValue), device now \(XCUIDevice.shared.orientation.rawValue)\nscreen image \(img.size) scale \(img.scale)\nwindow \(w.exists ? "\(w.frame)" : "none")\ntab bar \(tb.exists ? "\(tb.frame)" : "-")\nstatus bar \(sb.exists ? "\(sb.frame)" : "-")\nstate \(target.state.rawValue)\n" + (n == "l" ? host("orient", timeout: 30) : ""))
        }
        XCUIDevice.shared.orientation = .portrait
        sleep(1)
    }

    func turningProof() {
        XCUIDevice.shared.orientation = .portrait
        launch(plainArgs)
        sleep(2)
        turnProbe(app, "app-home")
        if openFromLatest("Artificial Minds and the Law") { waitShown(); sleep(2); turnProbe(app, "app-reader"); back() }
        app.terminate()
        // The system's own tab view with the app's four tab names (the app's switch)
        app.launchArguments = ["-uiTesting", "-uiTestingPlainTabs"]
        app.launch(); sleep(4)
        turnProbe(app, "plaintabs")
        app.terminate()
        // The home screen itself
        XCUIDevice.shared.press(.home); sleep(2)
        turnProbe(springboard, "springboard")
        // One of the system's own apps: Safari on its start page (no address). The site is cut from the Mac while
        // Safari is up, so that no page of the live site can load in it. (Last: a launch that fails ends the test.)
        host("net-off")
        safari.launch(); sleep(5)
        tree("safari-start", root: safari, maxLines: 60)
        turnProbe(safari, "safari")
        safari.terminate()
        host("net-on")
    }

    // MARK: Share sheets, timed

    func waitShare(_ label: String) {
        let t0 = Date()
        var seen = -1.0
        var shots: [Double] = [1, 3, 6]
        while Date().timeIntervalSince(t0) < 14 {
            let t = Date().timeIntervalSince(t0)
            if let s = shots.first, t >= s { shots.removeFirst(); shot(String(format: "%@-share-%02.0fs", label, s)) }
            if app.otherElements["ActivityListView"].exists || app.buttons["Copy"].exists || app.cells["Copy"].exists || app.navigationBars["UIActivityContentView"].exists || app.staticTexts["cellTitleLabel"].exists {
                seen = t; break
            }
            usleep(250_000)
        }
        sleep(1); shot("\(label)-share"); tree("\(label)-share", maxLines: 250)
        note("\(label)-share-time", "share sheet seen after \(seen) s")
        let x = app.buttons.matching(NSPredicate(format: "label == 'Close' OR identifier == 'Close'"))
        if seen >= 0 { if x.count > 0 { x.element(boundBy: x.count - 1).tap() } else { app.swipeDown() } }
        sleep(1)
    }

    // MARK: The experiments' links back to the essay, their timing and Share (R2-a-01, R2-B-01, R2-B-05, A14, B-23)

    func experimentChecks(_ tag: String, names: [String]) {
        for (i, name) in names.enumerated() {
            tab("Experiments").tap(); sleep(1)
            let row = btn(name)
            guard row.waitForExistence(timeout: 6) else { note("\(tag)-e\(i)", "no row \(name)"); continue }
            for _ in 0..<6 where !row.isHittable { app.swipeUp(velocity: .slow) }
            row.tap()
            let t0 = Date()
            for s in [0.5, 1.0, 2.0, 3.0, 5.0] {
                let wait = s - Date().timeIntervalSince(t0)
                if wait > 0 { usleep(UInt32(wait * 1_000_000)) }
                shot(String(format: "%@-e%d-open-%.1fs", tag, i, s))
            }
            sleep(3)
            note("\(tag)-e\(i)-trace", traceTail("experiment-trace", chars: 300))
            // The line under the title: "From the essay ..."
            let fromP = NSPredicate(format: "elementType == %d AND label CONTAINS %@", XCUIElement.ElementType.link.rawValue, "From the essay")
            let page = app.webViews.containing(fromP).firstMatch
            let from = app.links.matching(fromP).firstMatch
            if from.waitForExistence(timeout: 6), scrollIntoView(from, in: page, steps: 15) {
                shot("\(tag)-e\(i)-from-line")
                let fromLabel = from.label
                tapCentre(from)
                let opened = app.buttons["Back"].firstMatch.waitForExistence(timeout: 12)
                sleep(2); shot("\(tag)-e\(i)-from-line-tapped")
                note("\(tag)-e\(i)-from-line", "link \(fromLabel.prefix(90)); essay opened (Back shown): \(opened)")
                whereAmI("\(tag)-e\(i)-from-line")
                if opened { back(); sleep(1) }
            } else { note("\(tag)-e\(i)-from-line", "no From the essay link (exists \(from.exists))") }
            // Still on the experiment? Run 4: Back from the essay gave the Experiments list. Open the experiment again.
            whereAmI("\(tag)-e\(i)-before-share")
            let inExp = app.buttons["Close"].firstMatch.exists || app.buttons["Share"].firstMatch.exists
            note("\(tag)-e\(i)-after-essay-back", "experiment still open after Back from the essay: \(inExp)")
            if !inExp {
                tab("Experiments").tap(); sleep(1)
                let again = btn(name)
                if again.waitForExistence(timeout: 6) {
                    for _ in 0..<6 where !again.isHittable { app.swipeUp(velocity: .slow) }
                    again.tap(); sleep(5); shot("\(tag)-e\(i)-reopened"); whereAmI("\(tag)-e\(i)-reopened")
                    controlsNote("\(tag)-e\(i)-reopened-controls", root: app)
                }
            }
            do {
                if i == 0, tapIf(app.buttons["Share"].firstMatch, wait: 2) { waitShare("\(tag)-e\(i)") }
                let endP = NSPredicate(format: "elementType == %d AND label CONTAINS %@", XCUIElement.ElementType.link.rawValue, "Back to the essay")
                let end = app.links.matching(endP).firstMatch
                let endPage = app.webViews.containing(endP).firstMatch
                if end.waitForExistence(timeout: 4), scrollIntoView(end, in: endPage, steps: 60) {
                    shot("\(tag)-e\(i)-end-line")
                    let endLabel = end.label
                    tapCentre(end)
                    let t1 = Date()
                    let opened = app.buttons["Back"].firstMatch.waitForExistence(timeout: 30)
                    note("\(tag)-e\(i)-end-line", "link \(endLabel.prefix(90)); essay opened (Back) \(opened) after \(Date().timeIntervalSince(t1)) s")
                    sleep(3); shot("\(tag)-e\(i)-end-line-tapped"); whereAmI("\(tag)-e\(i)-end-line")
                    if opened { back(); sleep(1) }
                } else { note("\(tag)-e\(i)-end-line", "no end link in view") }
            }
            goHomeTab()
        }
    }

    // MARK: The viewer: double tap, pinch, More and the keyboard, Share and Copy (R2-a-06, B-08, R2-C-01, R2-C-08)

    func viewerChecks(_ tag: String) {
        tab("Gallery").tap(); sleep(2)
        guard tapIf(app.buttons["gallery-today"].firstMatch) else { note("\(tag)-viewer", "no today"); return }
        sleep(3); shot("\(tag)-viewer")
        let pic = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'viewer-picture-'")).firstMatch
        let f0 = pic.exists ? pic.frame : .zero
        if pic.exists { pic.doubleTap() } else { app.doubleTap() }
        sleep(2); shot("\(tag)-viewer-doubletap")
        note("\(tag)-viewer-doubletap", "picture \(pic.exists ? pic.identifier : "-") before \(f0) after \(pic.exists ? "\(pic.frame)" : "-")")
        if pic.exists { pic.doubleTap(); sleep(2) }
        if pic.exists { pic.pinch(withScale: 2.5, velocity: 1.5) }
        sleep(2); shot("\(tag)-viewer-pinch")
        note("\(tag)-viewer-pinch", "after pinch \(pic.exists ? "\(pic.frame)" : "-")")
        if pic.exists { pic.pinch(withScale: 0.4, velocity: -1.5) }
        sleep(2)
        if tapIf(app.buttons["More"].firstMatch) {
            sleep(1); shot("\(tag)-viewer-more"); note("\(tag)-viewer-more-keyboard", "keyboard: \(app.keyboards.firstMatch.exists); picture \(pic.exists ? "\(pic.frame)" : "-")")
            tree("\(tag)-viewer-more", maxLines: 200)
            tapAway(); sleep(1); note("\(tag)-viewer-more-closed", "keyboard: \(app.keyboards.firstMatch.exists)")
        }
        if !app.buttons["More"].firstMatch.exists { app.tap(); sleep(1) }
        if tapIf(app.buttons["More"].firstMatch) {
            sleep(1)
            let share = app.buttons.matching(NSPredicate(format: "label == 'Share'")).firstMatch
            // Run 4: the sheet was already up when the Share item was looked for; take it as it is.
            let sheetUp = app.otherElements["ActivityListView"].exists || app.staticTexts["cellTitleLabel"].exists
            if sheetUp { note("\(tag)-viewer-sheet-already-up", "a share sheet was up before Share was tapped") }
            if sheetUp || tapIf(share, wait: 3) {
                host("pbclear")
                waitShareCopy("\(tag)-viewer")
            } else { note("\(tag)-viewer-share", "no Share in More"); tree("\(tag)-viewer-more2", maxLines: 120); tapAway() }
        } else { note("\(tag)-viewer-more2", "no More button the second time"); whereAmI("\(tag)-viewer-more2") }
        app.swipeDown(velocity: .fast); sleep(2); shot("\(tag)-viewer-pulled-down")
        if app.buttons["viewer-close"].firstMatch.exists { closeTop() }
    }

    /// A share sheet timed, then Copy, then what the clipboard holds.
    func waitShareCopy(_ label: String) {
        let t0 = Date()
        var seen = -1.0
        while Date().timeIntervalSince(t0) < 14 {
            if app.otherElements["ActivityListView"].exists || app.buttons["Copy"].exists || app.cells["Copy"].exists || app.staticTexts["cellTitleLabel"].exists { seen = Date().timeIntervalSince(t0); break }
            usleep(250_000)
        }
        sleep(1); shot("\(label)-share"); tree("\(label)-share", maxLines: 250)
        let copy = app.buttons["Copy"].firstMatch
        let copyCell = app.cells["Copy"].firstMatch
        // In this system's sheet the action is a labelled cell title, not a button.
        let copyText = app.staticTexts.matching(NSPredicate(format: "label == 'Copy' AND identifier == 'cellTitleLabel'")).firstMatch
        var how = "none"
        if copy.exists { copy.tap(); how = "button" } else if copyCell.exists { copyCell.tap(); how = "cell" } else if copyText.exists { tapCentre(copyText); how = "title" }
        note("\(label)-copy-tapped", how)
        sleep(2)
        note("\(label)-share-copy", "sheet after \(seen) s\nclipboard: " + host("pbpaste"))
        if app.otherElements["ActivityListView"].exists || app.staticTexts["cellTitleLabel"].exists {
            let x = app.buttons.matching(NSPredicate(format: "label == 'Close' OR identifier == 'Close'"))
            if x.count > 0 { x.element(boundBy: x.count - 1).tap() } else { app.swipeDown() }
            sleep(1)
        }
    }

    // MARK: The reader's own checks: Share timed, More and the keyboard, an edge swipe, Contents with long titles

    func readerChecks(_ tag: String) {
        goHomeTab()
        if !openFromLatest("Artificial Minds and the Law") { note("\(tag)-reader-start", "law essay row not found"); whereAmI("\(tag)-reader-start"); shot("\(tag)-reader-start") }
        else {
            waitShown(); sleep(2)
            if tapIf(app.buttons["Share"].firstMatch) { waitShare("\(tag)-law") } else { note("\(tag)-law-share", "no Share button"); whereAmI("\(tag)-law-noshare") }
            if tapIf(app.buttons["More"].firstMatch) {
                sleep(1); shot("\(tag)-law-more"); note("\(tag)-law-more-keyboard", "keyboard: \(app.keyboards.firstMatch.exists)")
                tree("\(tag)-law-more", maxLines: 200)
                tapAway(); sleep(1); note("\(tag)-law-more-closed", "keyboard: \(app.keyboards.firstMatch.exists)")
            }
            readerScroll(3); sleep(1)
            shot("\(tag)-law-before-edge")
            edgeSwipe()
            shot("\(tag)-law-edge-swipe"); whereAmI("\(tag)-law-edge-swipe")
            if app.buttons["Back"].firstMatch.exists { back() }
        }
        if openFromLatest("Who Learns Faster") {
            waitShown(); sleep(2)
            app.swipeDown(velocity: .slow); sleep(1)
            if tapIf(app.buttons["Contents"].firstMatch, wait: 3) {
                sleep(2); shot("\(tag)-toddler-contents"); controlsNote("\(tag)-toddler-contents")
                closeTop()
            }
            back()
        }
        if openFromLatest("Your Order Is on the Truck") {
            waitShown(); sleep(2)
            app.swipeDown(velocity: .slow); sleep(1)
            if tapIf(app.buttons["Contents"].firstMatch, wait: 3) {
                sleep(2); shot("\(tag)-truck-contents"); controlsNote("\(tag)-truck-contents")
                app.swipeUp(velocity: .slow); sleep(1); shot("\(tag)-truck-contents-down")
                closeTop()
            }
            back()
        }
    }

    // MARK: Search and Settings (C-16, R2-C-05, B-26, A22, R2-a-02, R2-a-04, A21)

    func searchChecks(_ tag: String, landings: Bool) {
        guard tapIf(app.buttons["Search"].firstMatch) else { note("\(tag)-search", "no Search"); return }
        sleep(2)
        let f = app.textFields["search-field"]
        guard f.waitForExistence(timeout: 4) else { shot("\(tag)-search-nofield"); return }
        f.tap(); sleep(2); shot("\(tag)-search-focused-empty"); controlsNote("\(tag)-search-focused-empty")
        let af = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS[c] 'AutoFill'"))
        note("\(tag)-search-autofill", "AutoFill elements: \(af.count); keyboard \(app.keyboards.firstMatch.exists)")
        f.typeText("toddler"); sleep(2); shot("\(tag)-search-typed")
        f.typeText("\n"); sleep(2); shot("\(tag)-search-results"); controlsNote("\(tag)-search-results")
        // The results drag under the field
        app.swipeUp(velocity: .slow); sleep(1); shot("\(tag)-search-results-dragged")
        app.swipeDown(velocity: .slow); sleep(1)
        if landings {
            let row = app.buttons.matching(identifier: "search-row").firstMatch
            if row.waitForExistence(timeout: 4) {
                let rowLabel = row.label
                note("\(tag)-search-row", rowLabel)
                row.tap()
                let t0 = Date()
                for s in [0.2, 0.5, 0.9, 1.5, 3.0, 6.0] {
                    let w = s - Date().timeIntervalSince(t0)
                    if w > 0 { usleep(UInt32(w * 1_000_000)) }
                    shot(String(format: "%@-landing-%.1fs", tag, s))
                }
                whereAmI("\(tag)-landing")
                // R2-a-04: is the landed line marked? Its frame and the pixels behind it (a mark shows as a paper
                // colour other than the page's, or as coloured ink).
                let key = String(rowLabel.prefix(28))
                let line = app.webViews.firstMatch.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", key)).firstMatch
                if line.exists, let lf = try? line.snapshot().frame {
                    let win = app.windows.firstMatch.frame
                    let r = lf.intersection(win)
                    note("\(tag)-landing-line", "line frame \(lf) window \(win)")
                    if !r.isNull && r.height > 4 { lookRegion("\(tag)-landing-line", r, cols: 24); lookRegion("\(tag)-landing-line-wider", r.insetBy(dx: -8, dy: -10).intersection(win), cols: 24) }
                } else { note("\(tag)-landing-line", "line not found in the page: \(key)") }
                back(); sleep(2); shot("\(tag)-landing-after-back"); whereAmI("\(tag)-landing-after-back")
            }
        }
        // A long query (R2-C-09)
        if f.exists {
            f.tap()
            let clear = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Clear'")).firstMatch
            if clear.exists { clear.tap(); sleep(1) }
            let long = String(repeating: "machine learning minds ", count: 11) + "law"
            f.tap(); f.typeText(long + "\n"); sleep(3)
            shot("\(tag)-search-long"); controlsNote("\(tag)-search-long")
            note("\(tag)-search-long", "typed \(long.count) characters; field value length \(((f.value as? String) ?? "").count)")
        }
        tapIf(app.buttons["Done"].firstMatch, wait: 2); sleep(1)
    }

    func settingsLook(_ tag: String) {
        guard tapIf(app.buttons["Settings"].firstMatch) else { return }
        sleep(2); shot("\(tag)-settings"); controlsNote("\(tag)-settings")
        app.swipeUp(velocity: .slow); sleep(1); shot("\(tag)-settings-down")
        tapIf(app.buttons["Done"].firstMatch, wait: 2); sleep(1)
    }
}
