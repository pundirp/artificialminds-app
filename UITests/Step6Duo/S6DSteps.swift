import XCTest

/// Step 6 duo: user steps shared by the journeys (some from step4/test-duo, renamed).
extension S6DBase {
    static let essays: [(id: String, title: String, url: String)] = [
        ("2a", "Can Artificial Minds Feel", "can-artificial-minds-feel/can-artificial-minds-feel.html"),
        ("2b", "Artificial Minds and the Law", "artificial-minds-and-the-law/artificial-minds-and-the-law.html"),
        ("3", "Who Learns Faster", "why-so-much-data/who-learns-faster-a-toddler-or-a-chatbot.html"),
        ("4", "A Likely Story", "did-ai-write-this/a-likely-story.html"),
        ("5", "A Talking Machine of Your Own", "artificial-mind-of-your-own/a-talking-machine-of-your-own.html"),
        ("6a", "Who Killed Aldous Finch", "A-Salon-of-Witnesses/who-killed-aldous-finch.html"),
        ("6b", "How Attention Works", "A-Salon-of-Witnesses/how-attention-works-in-a-transformer.html"),
        ("7", "The AI-Future Canon", "AI-future-canon/ai-future-canon.html"),
        ("8", "Your Order Is on the Truck", "feeding-an-ai-agent-the-facts/your-order-is-on-the-truck.html"),
        ("9", "Folding a Protein", "folding-a-protein-folding-a-shirt/folding-a-protein-folding-a-shirt.html"),
        ("10", "Same Camera, New Lens", "lora-fine-tuning/same-camera-new-lens.html"),
    ]
    static let experiments = ["The Mirror Search", "Human or Machine?", "The Grammar Trap", "The Stitched Movie", "Where the Light Begins"]

    var winFrame: CGRect { app.windows.firstMatch.frame }

    /// What the screen is: bar title, the main buttons, the tab selected, the traces.
    func whereAmI(_ label: String) {
        var s: [String] = []
        let bar = any("bar-title")
        s.append("bar=" + (bar.exists ? bar.label : "-"))
        for b in ["Back", "Close", "viewer-close", "Contents", "Share", "More", "Search", "Settings"] where app.buttons[b].firstMatch.exists { s.append(b) }
        for t in ["Home", "Latest", "Gallery", "Experiments"] {
            let e = tab(t)
            if e.exists && e.isSelected { s.append("tab=\(t)") }
        }
        let cont = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS[c] 'Continue reading'")).firstMatch
        if cont.exists { s.append("continue=" + cont.label.prefix(80)) }
        if app.webViews.firstMatch.exists { s.append("webview") }
        let pic = app.images.matching(NSPredicate(format: "identifier BEGINSWITH 'viewer-picture-'")).firstMatch
        if pic.exists { s.append("viewer=" + pic.identifier) }
        s.append("state=\(app.state.rawValue)")
        say("\(label) where: " + s.joined(separator: " "))
        let rt = trace("reader-trace", chars: 220); if !rt.hasPrefix("no ") { say("\(label) reader-trace: \(rt)") }
        let at = trace("app-trace", chars: 220); if !at.hasPrefix("no ") { say("\(label) app-trace: \(at)") }
    }

    func leaveToTabs() {
        for _ in 0..<4 {
            if app.buttons["viewer-close"].firstMatch.exists { app.buttons["viewer-close"].firstMatch.tap(); sleep(1); continue }
            let b = app.buttons["Back"].firstMatch
            if b.exists && b.isHittable { b.tap(); sleep(1); continue }
            let c = app.buttons["Close"].firstMatch
            if c.exists && c.isHittable { c.tap(); sleep(1); continue }
            let d = app.buttons["Done"].firstMatch
            if d.exists && d.isHittable { d.tap(); sleep(1); continue }
            break
        }
    }

    // MARK: Home

    func band(_ n: Int) -> XCUIElement { any("band-\(n)") }

    /// Scrolls Home until band n sits in the visible part of the cover (towards it, never past it).
    func bringBand(_ n: Int) -> Bool {
        let b = band(n)
        let top: CGFloat = 60, bottom = winFrame.maxY - 80
        for _ in 0..<14 {
            guard b.exists else { app.swipeDown(velocity: .fast); continue }
            let f = b.frame
            if f.minY > top && f.minY < bottom - 40 && b.isHittable { return true }
            if f.minY <= top { app.swipeDown(velocity: .slow) } else { app.swipeUp(velocity: .slow) }
            usleep(250_000)
        }
        return b.exists && b.isHittable
    }

    /// Closes an open Home card: its Close button, else a swipe down.
    func closeCard() {
        let c = app.buttons["Close"].firstMatch
        if c.waitForExistence(timeout: 3) && c.isHittable { c.tap() } else { app.swipeDown(velocity: .fast) }
        sleep(1)
    }

    // MARK: Search

    func openSearch() -> XCUIElement {
        let field = app.textFields["search-field"].firstMatch
        if field.exists && field.isHittable { return field }
        let s = app.buttons["Search"].firstMatch
        if s.waitForExistence(timeout: 5) { s.tap() } else { say("no Search button") }
        _ = field.waitForExistence(timeout: 6)
        return field
    }

    func searchFor(_ q: String, submit: Bool = false) -> Int {
        let f = openSearch()
        guard f.exists else { return -1 }
        f.tap()
        if let v = f.value as? String, !v.isEmpty, v != "Search" {
            f.press(forDuration: 1.0)
            let sel = app.menuItems["Select All"].firstMatch
            if sel.waitForExistence(timeout: 2) { sel.tap(); f.typeText(XCUIKeyboardKey.delete.rawValue) }
        }
        f.typeText(q + (submit ? "\n" : ""))
        sleep(2)
        let rows = app.descendants(matching: .any).matching(identifier: "search-row")
        _ = rows.firstMatch.waitForExistence(timeout: 6)
        return rows.count
    }

    func firstResult() -> XCUIElement { app.descendants(matching: .any).matching(identifier: "search-row").firstMatch }

    func clearSearchAndClose() {
        let x = app.buttons["Close"].firstMatch
        if x.exists && x.isHittable { x.tap(); sleep(1) }
        let d = app.buttons["Done"].firstMatch
        if d.exists && d.isHittable { d.tap(); sleep(1) }
    }

    // MARK: Web content

    func webText(_ t: String) -> XCUIElement {
        app.webViews.firstMatch.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", t)).firstMatch
    }

    /// Scrolls the reader until e is in the middle part of the screen.
    @discardableResult
    func scrollTo(_ e: XCUIElement, steps: Int = 60) -> Bool {
        let w = app.webViews.firstMatch
        let win = winFrame
        for _ in 0..<steps {
            if e.exists {
                let f = e.frame
                if f.minY > win.minY + 60 && f.maxY < win.maxY - 60 { return true }
                if f.minY < win.minY + 60 { w.swipeDown(velocity: .slow) } else { w.swipeUp(velocity: .default) }
            } else { w.swipeUp(velocity: .fast) }
            usleep(200_000)
        }
        return e.exists && e.frame.minY > win.minY && e.frame.maxY < win.maxY
    }

    // MARK: Gallery

    func openPicture(_ index: Int) -> Bool {
        goTab("Gallery"); sleep(2)
        let pics = app.scrollViews.firstMatch.buttons
        var n = 0
        while pics.count <= index && n < 30 { app.swipeUp(velocity: .fast); n += 1 }
        guard pics.count > index else { say("gallery has \(pics.count) buttons, wanted \(index)"); return false }
        let p = pics.element(boundBy: index)
        for _ in 0..<40 {
            guard let f = try? p.snapshot().frame else { return false }
            if f.minY > 120 && f.maxY < winFrame.maxY - 100 { break }
            if f.minY <= 120 { app.swipeDown(velocity: .slow) } else { app.swipeUp(velocity: .slow) }
        }
        guard let f = try? p.snapshot().frame, f.height > 10 else { return false }
        tapAt(f.midX, f.midY)
        return app.buttons["viewer-close"].firstMatch.waitForExistence(timeout: 8)
    }

    func viewerPicture() -> XCUIElement {
        app.images.matching(NSPredicate(format: "identifier BEGINSWITH 'viewer-picture-'")).firstMatch
    }

    func viewerState(_ label: String) {
        let p = viewerPicture()
        let st = any("viewer-status")
        say("\(label) viewer picture=\(p.exists ? p.identifier + " " + p.label + " \(p.frame)" : "-") status=\(st.exists ? st.label : "-")")
    }

    // MARK: Share

    /// Taps a Share control, then watches for the system sheet; pictures at fixed times. Returns seconds to the sheet or -1.
    @discardableResult
    func shareAndWatch(_ label: String, button: XCUIElement) -> Double {
        guard button.waitForExistence(timeout: 5) else { say("\(label) no share button"); return -1 }
        let t0 = Date()
        button.tap()
        var seen = -1.0
        var marks: [Double] = [0.5, 1.0, 2.0, 4.0]
        while Date().timeIntervalSince(t0) < 12 {
            let t = Date().timeIntervalSince(t0)
            if let m = marks.first, t >= m { marks.removeFirst(); shot(String(format: "%@-share-%.1fs", label, m)) }
            if seen < 0 && (app.otherElements["ActivityListView"].exists || app.navigationBars["UIActivityContentView"].exists || app.cells["Copy"].exists) {
                seen = t; say(String(format: "%@ share sheet in tree at %.2f s", label, t))
            }
            if marks.isEmpty && seen >= 0 { break }
            usleep(150_000)
        }
        shot("\(label)-share-final")
        let x = app.buttons.matching(NSPredicate(format: "label == 'Close' OR identifier == 'Close'"))
        if seen >= 0 { if x.count > 0 { x.element(boundBy: x.count - 1).tap() } else { app.swipeDown() } }
        sleep(2)
        return seen
    }

    // MARK: Text size

    static let sizes: [String: String] = [
        "XS": "UICTContentSizeCategoryXS", "L": "UICTContentSizeCategoryL", "XXXL": "UICTContentSizeCategoryXXXL",
        "AX3": "UICTContentSizeCategoryAccessibilityXL", "AX5": "UICTContentSizeCategoryAccessibilityXXXL",
    ]
    func sizeArgs(_ s: String) -> [String] { ["-UIPreferredContentSizeCategoryName", S6DBase.sizes[s] ?? "UICTContentSizeCategoryL"] }
}
