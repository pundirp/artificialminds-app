import XCTest

/// Step 4 tester "duo": loading and network states, addresses handed to the app, relaunch, Keep for offline, the
/// widget, and the journey without the test switch.
extension Step4DuoBase {

    // MARK: Without -uiTesting (the animations running)

    func liveJourney(_ tag: String) {
        launch(["-introDismissed", "NO"], waitHome: false)
        let t0 = Date()
        let up = app.buttons["Home"].firstMatch.waitForExistence(timeout: 40)
        note("\(tag)-launch", "Home after \(Date().timeIntervalSince(t0)) s: \(up)")
        for i in 1...5 { shot(String(format: "%@-home-%02d", tag, i)); usleep(700_000) }
        let intro = app.buttons["intro-close"].firstMatch
        if intro.exists { shot("\(tag)-intro"); intro.tap(); sleep(1); shot("\(tag)-intro-closed") }
        for (k, title) in ["Can Artificial Minds Feel", "Who Killed Aldous Finch", "Same Camera"].enumerated() {
            let band = btn(title)
            for _ in 0..<4 where !(band.exists && band.isHittable) { app.swipeUp(velocity: .slow); sleep(1) }
            if band.exists { band.tap(); for i in 1...4 { shot(String(format: "%@-card%d-%02d", tag, k, i)); usleep(600_000) } }
        }
        app.swipeUp(velocity: .fast); app.swipeUp(velocity: .fast); sleep(2); shot("\(tag)-home-end")
        tab("Latest").tap(); sleep(2); shot("\(tag)-latest")
        for title in ["Folding a Protein", "How Attention Works"] {
            if openFromLatest(title) {
                let t1 = Date()
                for i in 1...8 { shot(String(format: "%@-reader-%@-%02d", tag, String(title.prefix(8)).replacingOccurrences(of: " ", with: "_"), i)); usleep(500_000) }
                sleep(4); shot("\(tag)-reader-later"); note("\(tag)-reader-\(title.prefix(8))", "web view after \(Date().timeIntervalSince(t1)) s: \(app.webViews.firstMatch.exists)")
                readerScroll(3); sleep(1); shot("\(tag)-reader-scrolled")
                back(); sleep(1)
            }
        }
        tab("Gallery").tap(); sleep(3); shot("\(tag)-gallery")
        if tapIf(app.buttons["gallery-today"].firstMatch) {
            for i in 1...3 { shot(String(format: "%@-viewer-%02d", tag, i)); usleep(600_000) }
            app.swipeLeft(); sleep(2); shot("\(tag)-viewer-next")
            closeTop()
        }
        tab("Experiments").tap(); sleep(2); shot("\(tag)-experiments")
        if tapIf(btn("Where the Light Begins")) {
            for i in 1...6 { shot(String(format: "%@-experiment-%02d", tag, i)); usleep(700_000) }
            sleep(4); shot("\(tag)-experiment-later")
            closeTop()
        }
        searchChecks("\(tag)", landings: true)
        settingsLook("\(tag)")
        tab("Home").tap(); sleep(2); shot("\(tag)-home-again")
        // Quit and come back, as the owner will
        XCUIDevice.shared.press(.home); sleep(2)
        app.terminate(); sleep(1)
        app.launchArguments = []
        app.launch()
        for i in 1...4 { shot(String(format: "%@-relaunch-%02d", tag, i)); sleep(1) }
        whereAmI("\(tag)-relaunch")
    }

    // MARK: Keep for offline (R2-C-03, C-18, A20, A22, R2-a-03)

    func keepRows() -> String {
        var s: [String] = []
        for b in app.buttons.matching(NSPredicate(format: "label == 'Keep' OR label == 'Stop' OR label == 'Remove'")).allElementsBoundByIndex { s.append("button \(b.label) at \(Int(b.frame.minY))") }
        for t in app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'Keeping' OR label CONTAINS 'Kept' OR label CONTAINS 'MB' OR label CONTAINS 'GB' OR label CONTAINS 'space' OR label CONTAINS 'keeps'")).allElementsBoundByIndex { let f = t.frame; s.append("text \(t.label) at \(Int(f.minX)),\(Int(f.minY)) \(Int(f.width))x\(Int(f.height))") }
        return s.joined(separator: "\n")
    }

    func keepCheck(_ tag: String) {
        launch(plainArgs + ["-uiTestingFreshFolder"])
        guard tapIf(app.buttons["Settings"].firstMatch) else { return }
        sleep(2)
        shot("\(tag)-keep-start"); note("\(tag)-keep-start", keepRows())
        let keeps = app.buttons.matching(NSPredicate(format: "label == 'Keep'"))
        if keeps.count > 0 { keeps.element(boundBy: 0).tap() }
        sleep(1)
        if keeps.count > 0 { keeps.element(boundBy: 0).tap() }
        var log: [String] = []
        let t0 = Date()
        while Date().timeIntervalSince(t0) < 75 {
            let t = Int(Date().timeIntervalSince(t0))
            let r = keepRows()
            log.append("\(t) s:\n" + r)
            if t % 12 < 3 { shot(String(format: "%@-keep-%03ds", tag, t)) }
            if !r.contains("Keeping") && !r.contains("button Keep") && t > 6 { break }
            sleep(3)
        }
        sleep(3)
        shot("\(tag)-keep-kept"); note("\(tag)-keep-log", log.joined(separator: "\n") + "\nend:\n" + keepRows())
        app.swipeUp(velocity: .slow); sleep(1); shot("\(tag)-keep-kept-down"); app.swipeDown(velocity: .slow); sleep(1)
        for _ in 0..<2 { let r = app.buttons["Remove"].firstMatch; if r.exists { r.tap(); sleep(3) } }
        shot("\(tag)-keep-removed"); note("\(tag)-keep-removed", keepRows())
        tapIf(app.buttons["Done"].firstMatch, wait: 2)
        XCUIDevice.shared.press(.home); sleep(1)
        app.terminate(); sleep(1)
        launch(plainArgs)
        if tapIf(app.buttons["Settings"].firstMatch) { sleep(3); shot("\(tag)-keep-relaunched"); note("\(tag)-keep-relaunched", keepRows()); tapIf(app.buttons["Done"].firstMatch, wait: 2) }
    }

    // MARK: Network states (H5-C04, H5-C08, C-03, C-09, R2-C-02)

    func networkChecks(_ tag: String, slow: Bool) {
        // C-08 with the site really cut, a fresh folder
        host("net-off")
        launch(plainArgs + ["-uiTestingFreshFolder"])
        sleep(4)
        for t in ["Home", "Latest", "Gallery", "Experiments"] { tab(t).tap(); sleep(2); shot("\(tag)-cut-\(t)"); note("\(tag)-cut-\(t)", "offline line: \(app.staticTexts["No connection. What is kept still opens."].exists); texts: " + app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] 'connection'")).allElementsBoundByIndex.map(\.label).joined(separator: " | ")) }
        // C-03: an essay opened with the site cut, then with the site back
        if openFromLatest("Folding a Protein") {
            watchLoad("\(tag)-cut-protein", max: 30, shotsAt: [1, 5, 12, 25])
            whereAmI("\(tag)-cut-protein")
            if app.alerts.firstMatch.exists { shot("\(tag)-cut-protein-alert"); app.alerts.firstMatch.buttons.firstMatch.tap(); sleep(1) }
            if app.buttons["Back"].firstMatch.exists { back() }
        }
        // A picture and an experiment with the site cut
        tab("Gallery").tap(); sleep(2)
        if gotoPicture(20) { sleep(4); shot("\(tag)-cut-picture20"); note("\(tag)-cut-picture20", "failed mark: \(any("picture-failed").exists)"); closeTop() }
        tab("Experiments").tap(); sleep(1)
        if tapIf(btn("Where the Light Begins")) { watchLoad("\(tag)-cut-experiment", max: 25, traceID: "experiment-trace"); closeTop() }
        for t in ["Home", "Latest"] { tab(t).tap(); sleep(2); shot("\(tag)-cut-after-\(t)"); note("\(tag)-cut-after-\(t)", "offline line: \(app.staticTexts["No connection. What is kept still opens."].exists)") }
        host("net-on"); sleep(4)
        if openFromLatest("Folding a Protein") { watchLoad("\(tag)-netback-protein", max: 30, shotsAt: [1, 5, 15]); back() }
        tab("Home").tap(); sleep(2); shot("\(tag)-netback-home")
        app.terminate()

        // C-08 with the app's own switch for a site that does not answer
        launch(plainArgs + ["-uiTestingSiteDown", "-uiTestingFreshFolder"])
        sleep(4)
        for t in ["Home", "Latest", "Gallery"] { tab(t).tap(); sleep(2); shot("\(tag)-sitedown-\(t)"); note("\(tag)-sitedown-\(t)", "offline line: \(app.staticTexts["No connection. What is kept still opens."].exists)") }
        if openFromLatest("Folding a Protein") { watchLoad("\(tag)-sitedown-protein", max: 25, shotsAt: [1, 5, 15]); if app.buttons["Back"].firstMatch.exists { back() } }
        tab("Gallery").tap(); sleep(1)
        if gotoPicture(30) { sleep(4); shot("\(tag)-sitedown-picture30"); closeTop() }
        for t in ["Home", "Latest"] { tab(t).tap(); sleep(2); shot("\(tag)-sitedown-after-\(t)"); note("\(tag)-sitedown-after-\(t)", "offline line: \(app.staticTexts["No connection. What is kept still opens."].exists)") }
        app.terminate()

        // C-04: the first visit with the site cut; Try again while cut; the site back; Try again
        host("net-off")
        launch(["-uiTesting", "-uiTestingFirstLaunch"], waitHome: false)
        sleep(10); shot("\(tag)-first-cut"); tree("\(tag)-first-cut", maxLines: 80)
        if tapIf(app.buttons["Try again"].firstMatch, wait: 2) { watchLoad("\(tag)-first-tryagain-stillcut", max: 20, shotsAt: [0.3, 1, 3, 8], stopOn: []) }
        host("net-on"); sleep(5)
        if tapIf(app.buttons["Try again"].firstMatch, wait: 3) {
            let t0 = Date()
            for s in [0.5, 2.0, 5.0] { let w = s - Date().timeIntervalSince(t0); if w > 0 { usleep(UInt32(w * 1_000_000)) }; shot(String(format: "%@-first-netback-%.1fs", tag, s)) }
            let home = tab("Home").waitForExistence(timeout: 40)
            note("\(tag)-first-tryagain-netback", "Home after Try again: \(home) after \(Date().timeIntervalSince(t0)) s")
            shot("\(tag)-first-tryagain-netback")
        } else { note("\(tag)-first-tryagain-netback", "no Try again button"); shot("\(tag)-first-no-tryagain") }
        app.terminate()
        guard slow else { return }

        // C-09 / R2-C-02: the slow switch in the reader; Try again
        launch(plainArgs + ["-uiTestingNetSlow"])
        if openFromLatest("How Attention Works") {
            watchLoad("\(tag)-slow-reader", max: 30, shotsAt: [3, 10, 16, 22])
            if tapIf(app.buttons["Try again"].firstMatch, wait: 2) { watchLoad("\(tag)-slow-reader-tryagain", max: 60, shotsAt: [0.5, 5, 12, 20, 30, 45], stopOn: ["shown"]) }
            sleep(5); shot("\(tag)-slow-reader-end"); note("\(tag)-slow-reader-end", readerState())
            back()
        }
        // The slow switch in an experiment, and leaving early
        tab("Experiments").tap(); sleep(1)
        if tapIf(btn("The Stitched Movie")) { watchLoad("\(tag)-slow-experiment", max: 40, traceID: "experiment-trace"); closeTop() }
        if openFromLatest("Same Camera") { sleep(1); back() }
        for t in ["Home", "Latest"] { tab(t).tap(); sleep(2); note("\(tag)-slow-left-early-\(t)", "offline line: \(app.staticTexts["No connection. What is kept still opens."].exists)") }
        shot("\(tag)-slow-left-early")
        app.terminate()
    }

    // MARK: Addresses handed to the app (C-01, R2-C-10). The site is cut from the Mac while they run, so that an
    // address handed on to Safari could not reach the live site.

    static let addresses: [(String, String)] = [
        ("essay", "https://artificial-minds.org/artificial-minds-and-the-law/artificial-minds-and-the-law.html"),
        ("chapter", "https://artificial-minds.org/artificial-mind-of-your-own/a-talking-machine-of-your-own.html#ch2"),
        ("gallery", "https://artificial-minds.org/stillpoint/stillpoint.html"),
        ("picture", "https://artificial-minds.org/stillpoint/collection.html#nearer-now"),
        ("experiment", "https://artificial-minds.org/can-artificial-minds-feel/c05-grammar-trap.html"),
        ("earlier", "https://artificial-minds.org/did-ai-write-this/did-ai-write-this.html"),
        ("home", "https://artificial-minds.org/"),
        ("search", "https://artificial-minds.org/site-map/site-map.html#q=toddler"),
        ("www", "https://www.artificial-minds.org/A-Salon-of-Witnesses/who-killed-aldous-finch.html"),
    ]

    func linksCheck(_ tag: String) {
        host("net-off")
        for (k, u) in Step4DuoBase.addresses {
            app.terminate(); sleep(1)
            app.launchArguments = plainArgs
            app.open(URL(string: u)!)
            sleep(2); shot("\(tag)-route-\(k)-2s")
            sleep(6); shot("\(tag)-route-\(k)-8s")
            if k == "chapter" || k == "essay" { sleep(8); shot("\(tag)-route-\(k)-16s") }
            whereAmI("\(tag)-route-\(k)")
            if safari.state == .runningForeground { note("\(tag)-route-\(k)-safari", "Safari in front"); shot("\(tag)-route-\(k)-safari"); safari.terminate() }
        }
        // The chapter address while the app is already running (warm)
        app.terminate(); launch(plainArgs)
        app.open(URL(string: Step4DuoBase.addresses[1].1)!)
        sleep(3); shot("\(tag)-route-chapter-warm-3s"); sleep(8); shot("\(tag)-route-chapter-warm-11s"); whereAmI("\(tag)-route-chapter-warm")
        host("net-on")
    }

    /// R2-C-10: where the chapter address lands (the heading of chapter 2 against the window), cold and warm; then the
    /// addresses the first round did not reach in time.
    func chapterCheck(_ tag: String) {
        host("net-off")
        func headingNote(_ label: String) {
            let h = app.webViews.firstMatch.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "How does it learn")).firstMatch
            let c2 = app.webViews.firstMatch.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Chapter 2")).firstMatch
            let win = app.windows.firstMatch.frame
            note(label + "-heading", "window \(win)\nheading 'How does it learn?': \(h.exists ? "\(h.frame)" : "not found")\n'Chapter 2': \(c2.exists ? "\(c2.frame)" : "not found")\nreader: \(traceTail("reader-trace", chars: 500))")
        }
        app.terminate(); sleep(1)
        app.launchArguments = plainArgs
        app.open(URL(string: Step4DuoBase.addresses[1].1)!)
        sleep(4); shot("\(tag)-ch-cold-4s"); headingNote("\(tag)-ch-cold-4s")
        sleep(8); shot("\(tag)-ch-cold-12s"); headingNote("\(tag)-ch-cold-12s")
        app.terminate(); launch(plainArgs); sleep(2)
        app.open(URL(string: Step4DuoBase.addresses[1].1)!)
        sleep(4); shot("\(tag)-ch-warm-4s"); headingNote("\(tag)-ch-warm-4s")
        sleep(8); shot("\(tag)-ch-warm-12s"); headingNote("\(tag)-ch-warm-12s")
        for (k, u) in Step4DuoBase.addresses where ["home", "search", "www"].contains(k) {
            app.terminate(); sleep(1)
            app.launchArguments = plainArgs
            app.open(URL(string: u)!)
            sleep(8); shot("\(tag)-route-\(k)-8s")
            whereAmI("\(tag)-route-\(k)")
            if safari.state == .runningForeground { note("\(tag)-route-\(k)-safari", "Safari in front"); safari.terminate() }
        }
        host("net-on")
    }

    // MARK: Relaunch (R2-C-06, C-21)

    func relaunchCheck(_ tag: String) {
        let restoreArgs = ["-uiTesting", "-uiTestingRestore", "-introDismissed", "YES", "-textStep", "1"]
        func cycle(_ label: String) {
            shot("\(tag)-before-\(label)")
            XCUIDevice.shared.press(.home); sleep(2)
            app.terminate(); sleep(1)
            app.launchArguments = restoreArgs
            app.launch(); sleep(6)
            shot("\(tag)-after-\(label)"); whereAmI("\(tag)-after-\(label)")
        }
        launch(restoreArgs)
        tab("Latest").tap(); sleep(1); for _ in 0..<3 { app.swipeUp(velocity: .slow) }; sleep(1); cycle("latest-scrolled")
        tab("Experiments").tap(); sleep(1); for _ in 0..<2 { app.swipeUp(velocity: .slow) }; sleep(1); cycle("experiments-scrolled")
        tab("Gallery").tap(); sleep(2); for _ in 0..<3 { app.swipeUp(velocity: .slow) }; sleep(1); cycle("gallery-scrolled")
        if tapIf(app.buttons["gallery-today"].firstMatch) { sleep(2); for _ in 0..<3 { app.swipeLeft(); usleep(800_000) }; sleep(2); cycle("viewer") }
        goHomeTab()
        tab("Experiments").tap(); sleep(1)
        if tapIf(btn("Human or Machine")) { sleep(8); cycle("experiment") }
        goHomeTab()
        if openFromLatest("Who Learns Faster") {
            waitShown(); sleep(2); readerScroll(8); sleep(3); cycle("reader")
            if !app.buttons["Back"].firstMatch.exists {
                tab("Home").tap(); sleep(1)
                let cont = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Continue reading'")).firstMatch
                if cont.exists { cont.tap(); waitShown(30); sleep(3); shot("\(tag)-continue-tapped"); whereAmI("\(tag)-continue-tapped"); back() } else { note("\(tag)-continue", "no Continue reading on Home") }
            }
        }
    }

    // MARK: The widget (R2-C-12, R2-C-13)

    func widgetCheck(_ tag: String) {
        launch(plainArgs)
        sleep(20)
        app.terminate()
        XCUIDevice.shared.press(.home); sleep(2)
        springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6)).press(forDuration: 2.0); sleep(2)
        shot("\(tag)-w-jiggle")
        let edit = springboard.buttons.matching(NSPredicate(format: "label == 'Edit'")).firstMatch
        if edit.waitForExistence(timeout: 3) { edit.tap(); sleep(2) }
        let add = springboard.buttons.matching(NSPredicate(format: "label CONTAINS 'Add Widget' OR label == 'Widgets'")).firstMatch
        if add.waitForExistence(timeout: 3) { add.tap(); sleep(3) } else {
            let m = springboard.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Widget'")).firstMatch
            if m.exists { m.tap(); sleep(3) }
        }
        shot("\(tag)-w-gallery"); tree("\(tag)-w-gallery", root: springboard, maxLines: 120)
        let cell = springboard.cells["Artificial Minds"].firstMatch
        for _ in 0..<4 where !(cell.exists && cell.isHittable) { springboard.swipeUp(velocity: .slow); sleep(1) }
        if cell.exists { cell.tap(); sleep(3) } else { note("\(tag)-w", "no Artificial Minds cell") }
        shot("\(tag)-w-sizes")
        let addB = springboard.buttons.matching(NSPredicate(format: "label CONTAINS 'Add Widget'")).firstMatch
        if addB.waitForExistence(timeout: 4) { addB.tap(); sleep(3) } else { note("\(tag)-w", "no Add Widget button") }
        shot("\(tag)-w-added")
        let done = springboard.buttons["Done"].firstMatch
        if done.waitForExistence(timeout: 3) { done.tap() } else { XCUIDevice.shared.press(.home) }
        for s in [5, 15, 30] { sleep(s == 5 ? 5 : (s == 15 ? 10 : 15)); shot("\(tag)-w-home-\(s)s") }
        tree("\(tag)-w-home", root: springboard, maxLines: 250)
        let w = springboard.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS[c] 'Artificial Minds' OR label CONTAINS[c] 'picture' OR identifier CONTAINS[c] 'widget'"))
        var tapped = false
        for i in 0..<min(w.count, 8) where !tapped {
            let e = w.element(boundBy: i)
            if e.isHittable && e.frame.width > 100 && e.frame.height > 100 {
                note("\(tag)-w-tapped", "\(e.label) \(e.identifier) \(e.frame)")
                lookRegion("\(tag)-w-widget-pixels", e.frame, cols: 16)
                e.tap(); tapped = true
            }
        }
        if !tapped { note("\(tag)-w-tapped", "no widget found to tap"); return }
        for s in [1.0, 3.0, 6.0, 10.0] { sleep(s == 1.0 ? 1 : (s == 3.0 ? 2 : (s == 6.0 ? 3 : 4))); shot(String(format: "%@-w-opened-%.0fs", tag, s)) }
        whereAmI("\(tag)-w-opened"); controlsNote("\(tag)-w-opened")
        closeTop(); sleep(1); shot("\(tag)-w-after-close")
    }

    /// H5-C04 control: the same first visit (nothing bundled, an empty folder) with the site reachable from the start.
    /// If Home comes here, the first visit's Try again after a cut is what fails.
    func firstVisitOnline(_ tag: String) {
        launch(["-uiTesting", "-uiTestingFirstLaunch"], waitHome: false)
        let t0 = Date()
        for s in [1.0, 3.0, 8.0] { let w = s - Date().timeIntervalSince(t0); if w > 0 { usleep(UInt32(w * 1_000_000)) }; shot(String(format: "%@-first-online-%.0fs", tag, s)) }
        let home = tab("Home").waitForExistence(timeout: 50)
        note("\(tag)-first-online", "Home shown: \(home) after \(Date().timeIntervalSince(t0)) s; needs-connection text: \(app.staticTexts["The first visit needs a connection."].exists); Try again: \(app.buttons["Try again"].exists)")
        shot("\(tag)-first-online-end")
        if !home, tapIf(app.buttons["Try again"].firstMatch, wait: 2) {
            let t1 = Date()
            let h2 = tab("Home").waitForExistence(timeout: 40)
            note("\(tag)-first-online-tryagain", "Home after Try again (site reachable): \(h2) after \(Date().timeIntervalSince(t1)) s")
            shot("\(tag)-first-online-tryagain")
        }
        app.terminate()
    }
}
