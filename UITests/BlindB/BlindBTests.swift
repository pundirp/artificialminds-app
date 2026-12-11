import XCTest

/// Blind tester B: journeys on the smallest and largest iPad. Each test is independent and never stops on a failure.
final class BlindBTests: BlindBBase {

    var isPro: Bool { dev.contains("13") || dev.contains("pro") }

    // MARK: 1. environment, first launch

    func test01Environment() {
        launch()
        sleep(3)
        note("env", "screen: \(app.windows.firstMatch.frame)\nos: \(UIDevice.current.systemName) \(UIDevice.current.systemVersion)\nmodel: \(UIDevice.current.model) \(UIDevice.current.name)")
        shot("home-portrait")
        tree("home-portrait")
        buttonList("home-portrait")
        audit("home-portrait")
    }

    func test02FirstLaunch() {
        app.launchArguments = ["-uiTesting", "-uiTestingFreshFolder", "-introDismissed", "NO", "-latestLastVisit", ""]
        app.launch()
        for i in 0..<6 { shot(String(format: "first-%02d", i)); usleep(500_000) }
        _ = tab("Home").waitForExistence(timeout: 40)
        sleep(3)
        shot("first-home")
        rotate(.landscapeLeft)
        shot("first-home-landscape")
        // the introduction's close button
        let x = app.buttons["Close"].firstMatch
        if x.exists && x.isHittable { x.tap(); sleep(1); shot("first-intro-closed") }
        rotate(.portrait)
        shot("first-home-portrait-after")
        goTab("Latest"); sleep(2); shot("first-latest-new")
    }

    // MARK: 2. Home

    func homeWalk(_ o: String) {
        goTab("Home")
        sleep(2)
        shot("home-\(o)-top")
        for i in 1...8 {
            app.swipeUp(velocity: .slow)
            sleep(1)
            shot(String(format: "home-%@-scroll-%02d", o, i))
        }
        for _ in 0..<10 { app.swipeDown(velocity: .fast) }
        sleep(1)
        // open card 2 and card 7
        for t in ["Can Artificial Minds Feel", "The AI-Future Canon", "Same Camera"] {
            let b = button(containing: t)
            if findAndTap(t, swipes: 8) {
                sleep(2)
                shot("home-\(o)-open-\(t.prefix(12))")
                _ = b
            }
        }
        audit("home-\(o)")
    }

    func test03Home() {
        launch()
        homeWalk("portrait")
        tree("home-open")
        rotate(.landscapeLeft)
        shot("home-rotated-with-card-open")
        homeWalk("landscape")
        // a card's Read button
        let read = app.buttons["Read"].firstMatch
        if read.exists && read.isHittable {
            read.tap()
            _ = waitShown()
            shot("home-card-read-opened")
            back()
            shot("home-after-back")
        }
    }

    // MARK: 3. tabs, the sidebar

    func tabsWalk(_ o: String) {
        for t in ["Home", "Latest", "Gallery", "Experiments"] {
            goTab(t)
            sleep(3)
            shot("tab-\(o)-\(t)")
            if t != "Home" {
                for _ in 0..<15 { app.swipeUp(velocity: .fast) }
                sleep(2)
                shot("tab-\(o)-\(t)-bottom")
                for _ in 0..<15 { app.swipeDown(velocity: .fast) }
                audit("tab-\(o)-\(t)")
            }
        }
    }

    func test04TabsAndSidebar() {
        launch()
        tabsWalk("portrait")
        tree("tabs-portrait")
        rotate(.landscapeLeft)
        tabsWalk("landscape")
        tree("tabs-landscape")
        buttonList("tabs-landscape")
        // the sidebar: the adaptable tab bar's own button
        let side = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'sidebar' OR identifier CONTAINS[c] 'sidebar'")).firstMatch
        if side.waitForExistence(timeout: 3) {
            note("sidebar-button", "\(side.label) \(side.frame)")
            side.tap(); sleep(2)
            shot("sidebar-landscape-open")
            tree("sidebar-open")
            for t in ["Latest", "Gallery", "Experiments", "Home"] {
                let c = app.buttons[t].firstMatch
                if c.exists && c.isHittable { c.tap(); sleep(2); shot("sidebar-landscape-\(t)") }
            }
            rotate(.portrait)
            shot("sidebar-portrait")
            goTab("Gallery"); sleep(2); shot("sidebar-portrait-gallery")
            rotate(.landscapeRight)
            shot("sidebar-landscapeRight")
            let side2 = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'sidebar' OR identifier CONTAINS[c] 'sidebar'")).firstMatch
            if side2.exists && side2.isHittable { side2.tap(); sleep(2); shot("sidebar-closed-again") }
            rotate(.portrait); shot("sidebar-closed-portrait")
        } else {
            note("sidebar-button", "no sidebar button found")
            buttonList("no-sidebar")
        }
    }

    // MARK: 4. reader, the longest essay, Contents

    func contentsButtons() -> [XCUIElement] {
        // Contents column / sheet rows are buttons; take those inside the area left of or over the web view whose label is not a known control.
        let known: Set<String> = ["Back", "Contents", "Share", "More", "Close", "Home", "Latest", "Gallery", "Experiments", "Search", "Settings"]
        var out: [XCUIElement] = []
        let web = app.webViews.firstMatch
        let wf = web.exists ? web.frame : .zero
        for b in app.buttons.allElementsBoundByIndex.prefix(200) where b.exists {
            if known.contains(b.label) || b.label.isEmpty { continue }
            let f = b.frame
            if wf != .zero && wf.contains(CGPoint(x: f.midX, y: f.midY)) && f.minX > wf.minX + 2 { continue }
            out.append(b)
        }
        return out
    }

    func test05ReaderLongest() {
        launch()
        guard openFromLatest("Your Order Is on the Truck") else { return }
        for i in 0..<4 { shot(String(format: "open-%02d", i)); usleep(300_000) }
        let ok = waitShown()
        note("trace-open", "shown=\(ok)\n" + traceText())
        shot("reader-portrait-top")
        tree("reader-portrait")
        buttonList("reader-portrait")
        audit("reader-portrait")
        let contents = app.buttons["Contents"].firstMatch
        var chapters = contentsButtons()
        note("contents-before", chapters.map { "\($0.label) \($0.frame)" }.joined(separator: "\n"))
        if chapters.isEmpty && contents.exists {
            contents.tap(); sleep(2)
            shot("contents-opened")
            chapters = contentsButtons()
            note("contents-after-open", chapters.map { "\($0.label) \($0.frame)" }.joined(separator: "\n"))
        }
        if !chapters.isEmpty {
            let picks = [0, chapters.count / 2, chapters.count - 1]
            for (n, i) in picks.enumerated() {
                let all = contentsButtons()
                guard i < all.count else { continue }
                let c = all[i]
                let lab = c.label
                if !c.isHittable { c.swipeUp() }
                if c.exists && c.isHittable { c.tap() } else {
                    // a sheet may have closed: reopen
                    if contents.exists { contents.tap(); sleep(2) }
                    let again = app.buttons[lab].firstMatch
                    if again.exists && again.isHittable { again.tap() }
                }
                sleep(3)
                shot("jump-\(n)-\(lab.prefix(20))")
                note("jump-\(n)-trace", lab + "\n" + traceText())
            }
        }
        // rotate with Contents as it is now
        rotate(.landscapeLeft); shot("rot-landscape-contents-state")
        rotate(.portrait); shot("rot-portrait-contents-state")
        // toggle Contents and rotate again
        if contents.exists && contents.isHittable { contents.tap(); sleep(2); shot("contents-toggled") }
        rotate(.landscapeLeft); shot("rot-landscape-toggled")
        rotate(.portrait); shot("rot-portrait-toggled")
        if contents.exists && contents.isHittable { contents.tap(); sleep(2); shot("contents-toggled-back") }
        // reading place across rotation
        let web = app.webViews.firstMatch
        for _ in 0..<6 { web.swipeUp(velocity: .slow) }
        sleep(2)
        shot("place-before-rotate")
        rotate(.landscapeLeft); sleep(1); shot("place-after-landscape")
        rotate(.portrait); sleep(1); shot("place-after-portrait")
        rotate(.landscapeRight); sleep(1); shot("place-after-landscapeRight")
        rotate(.portrait); sleep(1)
        // share and more
        let share = app.buttons["Share"].firstMatch
        if share.exists && share.isHittable {
            share.tap(); sleep(3); shot("share-popover"); tree("share-popover")
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.05, dy: 0.95)).tap(); sleep(2)
            shot("share-dismissed")
        }
        let more = app.buttons["More"].firstMatch
        if more.exists && more.isHittable {
            more.tap(); sleep(2); shot("more-menu"); buttonList("more-menu")
            let larger = app.buttons["Larger"].firstMatch
            if larger.exists && larger.isHittable { larger.tap(); sleep(2); shot("text-larger") }
            if more.exists && more.isHittable { more.tap(); sleep(1) }
            let smaller = app.buttons["Smaller"].firstMatch
            if smaller.exists && smaller.isHittable { smaller.tap(); sleep(2); shot("text-smaller") } else {
                app.coordinate(withNormalizedOffset: CGVector(dx: 0.05, dy: 0.95)).tap()
            }
        }
        // the end of the piece
        for _ in 0..<60 { web.swipeUp(velocity: .fast) }
        sleep(3)
        shot("end-portrait")
        rotate(.landscapeLeft); sleep(2); shot("end-landscape")
        for _ in 0..<6 { web.swipeUp(velocity: .fast) }
        shot("end-landscape-bottom")
        // landscape, top to bottom with Contents column
        rotate(.portrait)
        // hardware keyboard in the reader
        for _ in 0..<40 { web.swipeDown(velocity: .fast) }
        sleep(2); shot("kb-top")
        key(Self.down); key(Self.down); key(Self.down); shot("kb-after-down3")
        key(" "); shot("kb-after-space")
        key(Self.down, Self.cmd); sleep(1); shot("kb-after-cmd-down")
        key(Self.up, Self.cmd); sleep(1); shot("kb-after-cmd-up")
        key("f", Self.cmd); sleep(2); shot("kb-after-cmd-f")
        key(Self.esc); sleep(1); shot("kb-after-esc")
        key(Self.tabKey); shot("kb-tab-1"); key(Self.tabKey); shot("kb-tab-2"); key(Self.tabKey); shot("kb-tab-3")
        key("[", Self.cmd); sleep(2); shot("kb-after-cmd-[")
        key(Self.esc); sleep(2); shot("kb-final")
    }

    // MARK: 5. more pieces

    func readPiece(_ title: String, _ o: String) {
        guard openFromLatest(title) else { return }
        let ok = waitShown()
        let tag = String(title.prefix(14)).replacingOccurrences(of: " ", with: "_")
        note("\(tag)-trace", "shown=\(ok)\n" + traceText())
        shot("\(tag)-\(o)-top")
        let web = app.webViews.firstMatch
        for _ in 0..<3 { web.swipeUp(velocity: .slow) }
        sleep(1); shot("\(tag)-\(o)-p2")
        for _ in 0..<5 { web.swipeUp(velocity: .default) }
        sleep(2); shot("\(tag)-\(o)-p3")
        for _ in 0..<12 { web.swipeUp(velocity: .default) }
        sleep(2); shot("\(tag)-\(o)-p4")
        for _ in 0..<50 { web.swipeUp(velocity: .fast) }
        sleep(3); shot("\(tag)-\(o)-end")
        back()
    }

    func test06Pieces() {
        launch()
        let o = isPro ? "landscape" : "portrait"
        if isPro { rotate(.landscapeLeft) }
        for t in ["A Likely Story", "Who Killed Aldous Finch", "Folding a Protein", "Who Learns Faster", "How Attention Works"] {
            readPiece(t, o)
        }
        shot("latest-after-pieces")
    }

    func test07PiecesOther() {
        launch()
        let o = isPro ? "portrait" : "landscape"
        if !isPro { rotate(.landscapeLeft) }
        for t in ["Same Camera", "Can Artificial Minds Feel", "A Talking Machine", "The AI-Future Canon", "Artificial Minds and the Law", "Still Point"] {
            readPiece(t, o)
        }
    }

    // MARK: 6. experiments

    func test08Experiments() {
        launch()
        let names = ["The Mirror Search", "Human or Machine", "The Grammar Trap", "The Stitched Movie", "Where the Light Begins"]
        for (i, n) in names.enumerated() {
            if i == 3 { rotate(.landscapeLeft) }
            goTab("Experiments")
            sleep(1)
            for _ in 0..<3 { app.swipeDown(velocity: .fast) }
            guard findAndTap(n) else { continue }
            sleep(10)
            let tag = n.replacingOccurrences(of: " ", with: "_")
            shot("\(tag)-open")
            let web = app.webViews.firstMatch
            if i == 0 { tree("\(tag)") }
            let wb = web.buttons.allElementsBoundByIndex
            note("\(tag)-webbuttons", wb.prefix(40).map { "'\($0.label)' \($0.frame)" }.joined(separator: "\n"))
            var tapped = 0
            for b in wb.prefix(12) where b.exists && b.isHittable && tapped < 3 {
                b.tap(); tapped += 1; sleep(2)
                shot("\(tag)-tap-\(tapped)")
            }
            for _ in 0..<4 { web.swipeUp(velocity: .default) }
            sleep(2); shot("\(tag)-mid")
            for _ in 0..<30 { web.swipeUp(velocity: .fast) }
            sleep(2); shot("\(tag)-end")
            if i == 1 { audit("\(tag)") }
            let share = app.buttons["Share"].firstMatch
            if i == 0 && share.exists && share.isHittable {
                share.tap(); sleep(3); shot("\(tag)-share")
                app.coordinate(withNormalizedOffset: CGVector(dx: 0.05, dy: 0.95)).tap(); sleep(2)
            }
            rotate(i % 2 == 0 ? .landscapeLeft : .portrait)
            shot("\(tag)-rotated")
            closeCover()
            rotate(i >= 2 ? .landscapeLeft : .portrait)
        }
        shot("experiments-after")
    }

    // MARK: 7. gallery and the picture viewer

    func gridCells() -> [XCUIElement] {
        let header = app.staticTexts["The Collection"].firstMatch
        let y = header.exists ? header.frame.maxY : 0
        return app.buttons.allElementsBoundByIndex.prefix(300).filter { $0.exists && $0.frame.minY > y && $0.frame.height > 40 && $0.identifier != "gallery-today" && !["Home", "Latest", "Gallery", "Experiments"].contains($0.label) }
    }

    func viewerTour(_ o: String) {
        shot("viewer-\(o)-open")
        tree("viewer-\(o)")
        audit("viewer-\(o)")
        let about = app.buttons["About this picture"].firstMatch
        if about.exists && about.isHittable { about.tap(); sleep(2); shot("viewer-\(o)-about"); about.tap(); sleep(1) }
        let more = app.buttons["More"].firstMatch
        if more.exists && more.isHittable {
            more.tap(); sleep(2); shot("viewer-\(o)-more"); buttonList("viewer-\(o)-more")
            let sh = app.buttons["Share"].firstMatch
            if sh.exists && sh.isHittable { sh.tap(); sleep(3); shot("viewer-\(o)-share"); app.coordinate(withNormalizedOffset: CGVector(dx: 0.03, dy: 0.5)).tap(); sleep(2) }
            else { key(Self.esc) }
        }
        // arrows
        let next = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Picture '")).allElementsBoundByIndex
        note("viewer-\(o)-arrows", next.map { "\($0.label) \($0.frame)" }.joined(separator: "\n"))
        if let r = next.last, r.isHittable { r.tap(); sleep(2); shot("viewer-\(o)-after-arrow") }
        // swipe
        app.swipeLeft(); sleep(2); shot("viewer-\(o)-after-swipe-left")
        app.swipeRight(); sleep(2); shot("viewer-\(o)-after-swipe-right")
        // keyboard arrows
        key(Self.right); sleep(1); shot("viewer-\(o)-key-right")
        key(Self.left); sleep(1); shot("viewer-\(o)-key-left")
        // zoom
        let img = app.images.firstMatch
        if img.exists { img.pinch(withScale: 2.5, velocity: 2); sleep(2); shot("viewer-\(o)-pinch"); img.doubleTap(); sleep(2); shot("viewer-\(o)-doubletap") }
        // pull down to dismiss
        app.swipeDown(velocity: .fast); sleep(2); shot("viewer-\(o)-after-pull-down")
        if app.buttons["About this picture"].exists { key(Self.esc); sleep(2); shot("viewer-\(o)-after-esc") }
        if app.buttons["About this picture"].exists { closeCover() }
    }

    func galleryRun(_ o: String) {
        goTab("Gallery")
        sleep(3)
        shot("gallery-\(o)-top")
        app.swipeUp(velocity: .slow); sleep(2); shot("gallery-\(o)-grid")
        let cells = gridCells()
        note("gallery-\(o)-cells", "\(cells.count) visible cells\n" + cells.map { "\($0.label) \($0.frame)" }.joined(separator: "\n"))
        if let first = cells.first { first.tap(); sleep(3); viewerTour("\(o)-first") }
        // middle
        for _ in 0..<6 { app.swipeUp(velocity: .default) }
        sleep(2); shot("gallery-\(o)-middle-grid")
        let mid = gridCells()
        if mid.count > 2 { mid[mid.count / 2].tap(); sleep(3); shot("viewer-\(o)-middle"); key(Self.right); sleep(1); shot("viewer-\(o)-middle-next"); closeCover() }
        for _ in 0..<30 { app.swipeUp(velocity: .fast) }
        sleep(2); shot("gallery-\(o)-bottom")
        let last = gridCells()
        note("gallery-\(o)-bottom-cells", last.map { "\($0.label) \($0.frame)" }.joined(separator: "\n"))
        if let l = last.last { l.tap(); sleep(3); shot("viewer-\(o)-last"); tree("viewer-last-\(o)"); app.swipeLeft(); sleep(2); shot("viewer-\(o)-last-swipe-left"); closeCover() }
        for _ in 0..<30 { app.swipeDown(velocity: .fast) }
        let today = app.buttons["gallery-today"].firstMatch
        if today.waitForExistence(timeout: 3) { today.tap(); sleep(3); shot("viewer-\(o)-today"); closeCover() }
    }

    func test09Gallery() {
        launch()
        galleryRun("portrait")
        rotate(.landscapeLeft)
        galleryRun("landscape")
    }

    // MARK: 8. search

    func test10Search() {
        launch()
        let s = app.buttons["Search"].firstMatch
        guard s.waitForExistence(timeout: 5) else { return }
        s.tap(); sleep(2)
        shot("search-open")
        tree("search-open")
        audit("search-open")
        let field = app.textFields["search-field"]
        if field.exists { field.tap() }
        sleep(1); shot("search-focused")
        for ch in "attention" {
            field.typeText(String(ch))
            usleep(400_000)
            shot("search-typed-\(ch)")
        }
        sleep(2); shot("search-many")
        key(Self.ret); sleep(2); shot("search-after-return")
        audit("search-results")
        field.tap()
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 12) + "thermostat")
        sleep(2); shot("search-one")
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 12) + "zqxwv")
        sleep(2); shot("search-zero")
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 12) + "toddler")
        sleep(2); shot("search-toddler")
        rotate(.landscapeLeft); shot("search-landscape")
        rotate(.portrait)
        let rows = app.buttons.matching(identifier: "search-row")
        if rows.count > 1 {
            let r = rows.element(boundBy: 1); let lab = r.label
            r.tap()
            let ok = waitShown()
            sleep(2)
            shot("search-landed")
            note("search-landed", "row: \(lab)\nshown=\(ok)\n" + traceText())
            back()
            shot("search-after-back")
        }
        // dismiss with Escape, then reopen and swipe down
        key(Self.esc); sleep(2); shot("search-after-esc")
        if !app.textFields["search-field"].exists {
            s.tap(); sleep(2)
        }
        app.swipeDown(velocity: .fast); sleep(2); shot("search-after-swipe-down")
        if app.textFields["search-field"].exists {
            let done = app.buttons["Done"].firstMatch
            if done.exists { done.tap(); sleep(2); shot("search-after-done") }
        }
        // Command-F from a tab
        key("f", Self.cmd); sleep(2); shot("search-cmd-f")
    }

    // MARK: 9. settings

    func test11Settings() {
        launch()
        let s = app.buttons["Settings"].firstMatch
        guard s.waitForExistence(timeout: 5) else { return }
        s.tap(); sleep(2)
        shot("settings-open")
        tree("settings")
        buttonList("settings")
        audit("settings")
        app.swipeUp(); sleep(1); shot("settings-scrolled")
        let larger = app.buttons["Larger"].firstMatch
        if larger.exists && larger.isHittable { larger.tap(); larger.tap(); sleep(1); shot("settings-larger") }
        let smaller = app.buttons["Smaller"].firstMatch
        if smaller.exists && smaller.isHittable { smaller.tap(); smaller.tap(); sleep(1); shot("settings-smaller") }
        rotate(.landscapeLeft); shot("settings-landscape")
        rotate(.portrait)
        for row in ["Privacy policy", "About"] {
            let r = button(containing: row)
            if r.exists && r.isHittable {
                r.tap(); sleep(5); shot("settings-\(row)")
                let b = app.navigationBars.buttons.firstMatch
                if app.buttons["Back"].exists { app.buttons["Back"].firstMatch.tap() } else if b.exists { b.tap() }
                sleep(2)
                if !app.buttons["Done"].exists { closeCover() }
                shot("settings-after-\(row)")
            }
        }
        let done = app.buttons["Done"].firstMatch
        if done.exists { done.tap(); sleep(2); shot("settings-done") }
        s.tap(); sleep(2)
        key(Self.esc); sleep(2); shot("settings-after-esc")
        if app.buttons["Done"].exists { app.swipeDown(velocity: .fast); sleep(2); shot("settings-after-swipe") }
        // Send a message leaves the app
        if !app.buttons["Done"].exists { s.tap(); sleep(2) }
        let msg = button(containing: "Send a message")
        if msg.exists && msg.isHittable {
            msg.tap()
            let safari = XCUIApplication(bundleIdentifier: "com.apple.mobilesafari")
            _ = safari.wait(for: .runningForeground, timeout: 20)
            sleep(10)
            shot("settings-message-safari")
            app.activate(); sleep(3); shot("settings-back-in-app")
        }
    }

    // MARK: 10. text sizes

    func sizeTour(_ cat: String, _ tag: String) {
        launch(["-UIPreferredContentSizeCategoryName", cat])
        sleep(3)
        shot("\(tag)-home")
        app.swipeUp(); sleep(1); shot("\(tag)-home-scrolled")
        goTab("Latest"); sleep(2); shot("\(tag)-latest")
        goTab("Gallery"); sleep(2); shot("\(tag)-gallery")
        app.swipeUp(); sleep(1); shot("\(tag)-gallery-scrolled")
        goTab("Experiments"); sleep(2); shot("\(tag)-experiments")
        rotate(.landscapeLeft); shot("\(tag)-experiments-landscape")
        goTab("Latest"); sleep(1); shot("\(tag)-latest-landscape")
        rotate(.portrait)
        if openFromLatest("A Likely Story") {
            _ = waitShown(); shot("\(tag)-reader")
            let c = app.buttons["Contents"].firstMatch
            if c.exists && c.isHittable { c.tap(); sleep(2); shot("\(tag)-reader-contents-toggled") }
            back()
        }
        app.buttons["Settings"].firstMatch.tap(); sleep(2); shot("\(tag)-settings")
        audit("\(tag)-settings")
        app.buttons["Done"].firstMatch.tap(); sleep(1)
        app.buttons["Search"].firstMatch.tap(); sleep(2)
        app.textFields["search-field"].typeText("toddler"); sleep(2); shot("\(tag)-search")
        key(Self.esc); sleep(1)
        goTab("Gallery"); sleep(1)
        let today = app.buttons["gallery-today"].firstMatch
        if today.exists { today.tap(); sleep(3); shot("\(tag)-viewer"); let a = app.buttons["About this picture"].firstMatch; if a.exists { a.tap(); sleep(1); shot("\(tag)-viewer-about") }; closeCover() }
        audit("\(tag)-gallery")
    }

    func test12SizeXXXL() { sizeTour("UICTContentSizeCategoryXXXL", "xxxl") }
    func test13SizeAX3() { sizeTour("UICTContentSizeCategoryAccessibilityXL", "ax3") }

    // MARK: 11. without the test switch (animations running)

    func test14LiveAnimations() {
        app.launchArguments = ["-introDismissed", "YES"]
        app.launch()
        sleep(8)
        for i in 0..<6 { shot(String(format: "live-home-%02d", i)); usleep(700_000) }
        let latest = app.buttons["Latest"].firstMatch
        if latest.waitForExistence(timeout: 10) { latest.tap() }
        sleep(3); shot("live-latest")
        app.buttons["Home"].firstMatch.tap(); sleep(3)
        let band = button(containing: "Folding a Protein")
        if band.exists { band.tap(); sleep(2); for i in 0..<4 { shot(String(format: "live-card9-%02d", i)); usleep(700_000) } }
        rotate(.landscapeLeft); sleep(2); shot("live-landscape")
    }

    // MARK: 12. dark appearance (run by the workflow after `simctl ui appearance dark`)

    func testZ1Dark() {
        launch()
        sleep(3)
        shot("dark-home")
        goTab("Latest"); sleep(2); shot("dark-latest")
        goTab("Gallery"); sleep(2); shot("dark-gallery")
        goTab("Experiments"); sleep(2); shot("dark-experiments")
        app.buttons["Settings"].firstMatch.tap(); sleep(2); shot("dark-settings")
        app.buttons["Done"].firstMatch.tap(); sleep(1)
        app.buttons["Search"].firstMatch.tap(); sleep(2)
        app.textFields["search-field"].typeText("mind"); sleep(2); shot("dark-search")
        key(Self.esc); sleep(1)
        if openFromLatest("A Likely Story") { _ = waitShown(); shot("dark-reader"); back() }
        goTab("Gallery"); sleep(1)
        let today = app.buttons["gallery-today"].firstMatch
        if today.exists { today.tap(); sleep(3); shot("dark-viewer"); closeCover() }
    }

    // MARK: 13. multitasking (run last: it changes the simulator's windowing setting)

    func testZ2Multitasking() {
        launch()
        sleep(2)
        let sb = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        tree("springboard-with-app", sb)
        windowInfo("full")
        // Settings app: Multitasking
        let prefs = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
        prefs.launch()
        sleep(3)
        shot("prefs-root")
        for label in ["Multitasking & Gestures", "Multitasking", "Home Screen & Multitasking", "Home Screen & App Library"] {
            let c = prefs.staticTexts[label].firstMatch
            if c.exists {
                if !c.isHittable { prefs.swipeUp() }
                c.tap(); sleep(2); shot("prefs-\(label)")
                tree("prefs-multitasking", prefs)
                break
            }
        }
        var chose = "none"
        for opt in ["Windowed Apps", "Stage Manager"] {
            let o = prefs.staticTexts[opt].firstMatch
            let b = prefs.buttons[opt].firstMatch
            if b.exists && b.isHittable { b.tap(); chose = opt; break }
            if o.exists && o.isHittable { o.tap(); chose = opt; break }
        }
        sleep(2); shot("prefs-chose-\(chose)")
        app.activate()
        sleep(4)
        shot("windowed-app")
        windowInfo("windowed")
        tree("springboard-windowed", sb)
        tree("app-windowed")
        // try the window's resize corner: drag from the window's bottom-right inward
        let w = app.windows.firstMatch.frame
        if w.width > 0 {
            let screen = sb.windows.firstMatch.frame
            let start = sb.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: w.maxX - 6, dy: w.maxY - 6))
            for (i, frac) in [0.55, 0.4].enumerated() {
                let end = sb.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: w.minX + screen.width * frac, dy: w.maxY - 6))
                start.press(forDuration: 0.6, thenDragTo: end)
                sleep(3)
                shot("resized-\(i)")
                windowInfo("resized-\(i)")
            }
        }
        // window control buttons (traffic lights) in the app or springboard
        let controls = sb.buttons.allElementsBoundByIndex.prefix(80).map { "'\($0.label)' id='\($0.identifier)' \($0.frame)" }
        note("sb-buttons", controls.joined(separator: "\n"))
        // take what width we got through the app
        goTab("Latest"); sleep(2); shot("narrow-latest")
        goTab("Gallery"); sleep(2); shot("narrow-gallery")
        if openFromLatest("Your Order Is on the Truck") { _ = waitShown(); shot("narrow-reader"); back() }
        // put the setting back
        prefs.activate(); sleep(2)
        let full = prefs.buttons["Full Screen Apps"].firstMatch
        let fullT = prefs.staticTexts["Full Screen Apps"].firstMatch
        if full.exists && full.isHittable { full.tap() } else if fullT.exists && fullT.isHittable { fullT.tap() }
        sleep(1); shot("prefs-restored")
    }
}
