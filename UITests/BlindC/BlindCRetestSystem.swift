import XCTest

/// Blind tester C, retest round, part 2: background and process kill, Keep for offline, Spotlight and the widget
/// (cold start), the second half of the endurance journey and the monkey, a journey with the animations running.
final class BlindCRetestSystem: BlindCBase {

    let settingsApp = XCUIApplication(bundleIdentifier: "com.apple.Preferences")

    // MARK: Background 95 s in another app, and the page process killed

    private func away(_ label: String, seconds: UInt32, killWeb: Bool) {
        shot("\(label)-before")
        XCUIDevice.shared.press(.home); sleep(1)
        settingsApp.launch(); sleep(2); shot("\(label)-other-app")
        if killWeb { note("\(label)-killweb", host("killweb")) }
        sleep(seconds)
        app.activate()
        usleep(500_000); shot("\(label)-back-0.5s")
        sleep(2); shot("\(label)-back-2.5s")
        sleep(4); shot("\(label)-back-6.5s")
        whereAmI("\(label)-back")
    }

    func testB1Background() {
        launch()
        // The reader, part-way down
        if openFromLatest("Who Learns Faster") {
            waitShown(); sleep(2); readerScroll(8); sleep(2)
            away("reader-95s", seconds: 95, killWeb: false)
            readerScroll(2); sleep(1); shot("reader-95s-scrolled")
            back(); sleep(1); shot("reader-95s-after-back"); whereAmI("reader-95s-after-back")
        }
        // An experiment
        tab("Experiments").tap(); sleep(1)
        if tapIf(btn("Human or Machine")) {
            sleep(8)
            away("experiment-95s", seconds: 95, killWeb: false)
            closeTop(); sleep(1); shot("experiment-95s-after-close"); whereAmI("experiment-95s-after-close")
        }
        // The viewer
        if gotoPicture(6) {
            sleep(3); app.swipeLeft(); sleep(2)
            away("viewer-95s", seconds: 95, killWeb: false)
            closeTop(); sleep(1); shot("viewer-95s-after-close")
        }
        // The page process killed while in the background
        if openFromLatest("A Likely Story") {
            waitShown(); sleep(2); readerScroll(6); sleep(2)
            away("reader-killweb", seconds: 10, killWeb: true)
            sleep(5); shot("reader-killweb-later"); readerScroll(2); sleep(1); shot("reader-killweb-scrolled")
            back(); sleep(1); shot("reader-killweb-after-back"); whereAmI("reader-killweb-after-back")
        }
        tab("Experiments").tap(); sleep(1)
        if tapIf(btn("The Grammar Trap")) {
            sleep(8)
            away("experiment-killweb", seconds: 10, killWeb: true)
            sleep(5); shot("experiment-killweb-later")
            closeTop(); sleep(1); whereAmI("experiment-killweb-after-close")
        }
        // Killed in the foreground, in the reader
        if openFromLatest("Artificial Minds and the Law") {
            waitShown(); sleep(2); readerScroll(5); sleep(2); shot("fg-killweb-before")
            note("fg-killweb", host("killweb"))
            usleep(500_000); shot("fg-killweb-0.5s"); sleep(3); shot("fg-killweb-3.5s"); sleep(5); shot("fg-killweb-8.5s")
            whereAmI("fg-killweb")
            back(); sleep(1); shot("fg-killweb-after-back"); whereAmI("fg-killweb-after-back")
        }
    }

    // MARK: Keep for offline with a slow and a failing network

    private func keepRows(_ label: String) -> String {
        var s: [String] = []
        for b in app.buttons.matching(NSPredicate(format: "label == 'Keep' OR label == 'Stop' OR label == 'Remove'")).allElementsBoundByIndex { s.append("button \(b.label) at \(Int(b.frame.minY))") }
        for t in app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'Keeping' OR label CONTAINS 'Kept' OR label CONTAINS 'MB' OR label CONTAINS 'space' OR label CONTAINS 'connection' OR label CONTAINS 'load'")).allElementsBoundByIndex { s.append("text \(t.label) at \(Int(t.frame.minY))") }
        return s.joined(separator: " | ")
    }

    private func keepRun(_ label: String, args: [String], cutAfter: UInt32? = nil, watch: Int = 90) {
        launch(args)
        guard tapIf(app.buttons["Settings"].firstMatch) else { return }
        sleep(2)
        for _ in 0..<2 { let r = app.buttons["Remove"].firstMatch; if r.exists { r.tap(); sleep(2) } }
        shot("\(label)-start"); note("\(label)-start", keepRows(label))
        let keeps = app.buttons.matching(NSPredicate(format: "label == 'Keep'"))
        if keeps.count > 0 { keeps.element(boundBy: 0).tap() }
        sleep(1)
        if keeps.count > 0 { keeps.element(boundBy: 0).tap() }   // the second row (the gallery) as well
        var log: [String] = []
        let t0 = Date()
        var cut = false
        while Date().timeIntervalSince(t0) < Double(watch) {
            let t = Int(Date().timeIntervalSince(t0))
            if let c = cutAfter, !cut, t >= Int(c) { host("net-off"); cut = true; log.append("\(t) s: NETWORK CUT") }
            log.append("\(t) s: " + keepRows(label))
            if t % 15 < 3 { shot(String(format: "%@-%03ds", label, t)) }
            sleep(3)
        }
        shot("\(label)-end"); note("\(label)-log", log.joined(separator: "\n"))
        tree("\(label)-end", maxLines: 300)
        if cut { host("net-on") }
        tapIf(app.buttons["Done"].firstMatch, wait: 2)
        app.terminate()
    }

    func testB2Keep() {
        keepRun("keep-slow", args: ["-uiTesting", "-uiTestingNetSlow"], watch: 75)
        keepRun("keep-fail", args: ["-uiTesting", "-uiTestingNetFail"], watch: 60)
        keepRun("keep-cut", args: ["-uiTesting"], cutAfter: 4, watch: 75)
        keepRun("keep-online", args: ["-uiTesting"], watch: 90)
    }

    // MARK: Cold start from Spotlight and from the widget

    private func spotlight(_ query: String, label: String) {
        app.terminate(); sleep(1)
        XCUIDevice.shared.press(.home); sleep(1)
        springboard.swipeDown(); sleep(2)
        let f = springboard.searchFields.firstMatch
        guard f.waitForExistence(timeout: 5) else { shot("\(label)-no-field"); return }
        f.tap(); f.typeText(query); sleep(4)
        shot("\(label)-results"); tree("\(label)-results", root: springboard, maxLines: 250)
        let hit = springboard.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS[c] %@ AND elementType != %d", query, XCUIElement.ElementType.searchField.rawValue))
        var tapped = false
        for i in 0..<min(hit.count, 6) where !tapped {
            let e = hit.element(boundBy: i)
            if e.isHittable && e.frame.minY > 120 { note("\(label)-tapped", e.label); e.tap(); tapped = true }
        }
        if !tapped { note("\(label)-tapped", "nothing to tap") ; return }
        sleep(3); shot("\(label)-opened-3s"); sleep(5); shot("\(label)-opened-8s")
        whereAmI("\(label)-opened")
    }

    func testB3SpotlightAndWidget() {
        launch()
        sleep(25)   // the app indexes its pieces for Spotlight
        app.terminate()
        spotlight("Who Killed Aldous Finch", label: "spot-essay")
        spotlight("The Grammar Trap", label: "spot-experiment")
        spotlight("Stitched Movie", label: "spot-experiment2")
        app.terminate()

        // The widget on the home screen, then tapped with the app not running
        XCUIDevice.shared.press(.home); sleep(2)
        springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6)).press(forDuration: 2.0); sleep(2)
        shot("w-jiggle")
        let edit = springboard.buttons.matching(NSPredicate(format: "label == 'Edit'")).firstMatch
        if edit.waitForExistence(timeout: 3) { edit.tap(); sleep(2) }
        let add = springboard.buttons.matching(NSPredicate(format: "label CONTAINS 'Add Widget' OR label == 'Widgets'")).firstMatch
        if add.waitForExistence(timeout: 3) { add.tap(); sleep(3) } else {
            let m = springboard.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Widget'")).firstMatch
            if m.exists { m.tap(); sleep(3) }
        }
        shot("w-gallery"); tree("w-gallery", root: springboard, maxLines: 120)
        let cell = springboard.cells["Artificial Minds"].firstMatch
        for _ in 0..<4 where !(cell.exists && cell.isHittable) { springboard.swipeUp(velocity: .slow); sleep(1) }
        if cell.exists { cell.tap(); sleep(3) } else { note("w", "no Artificial Minds cell") }
        shot("w-sizes"); tree("w-sizes", root: springboard, maxLines: 200)
        let addB = springboard.buttons.matching(NSPredicate(format: "label CONTAINS 'Add Widget'")).firstMatch
        if addB.waitForExistence(timeout: 4) { addB.tap(); sleep(3) } else { note("w", "no Add Widget button") }
        shot("w-added")
        let done = springboard.buttons["Done"].firstMatch
        if done.waitForExistence(timeout: 3) { done.tap() } else { XCUIDevice.shared.press(.home) }
        sleep(15); shot("w-home"); tree("w-home", root: springboard, maxLines: 250)
        let w = springboard.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS[c] 'Artificial Minds' OR label CONTAINS[c] 'picture' OR identifier CONTAINS[c] 'widget'"))
        var tapped = false
        for i in 0..<min(w.count, 8) where !tapped {
            let e = w.element(boundBy: i)
            if e.isHittable && e.frame.width > 100 && e.frame.height > 100 { note("w-tapped", "\(e.label) \(e.identifier) \(e.frame)"); e.tap(); tapped = true }
        }
        if !tapped { note("w-tapped", "no widget found to tap") ; return }
        sleep(3); shot("w-opened-3s"); sleep(5); shot("w-opened-8s"); whereAmI("w-opened")
        closeTop(); sleep(1); shot("w-after-close")
    }

    // MARK: Endurance, second half, and the monkey

    func testB4SecondHalf() {
        launch()
        var log: [String] = []
        let t0 = Date()
        let essays = ["The AI-Future Canon", "Your Order Is on the Truck", "Folding a Protein", "Same Camera"]
        for (n, title) in essays.enumerated() {
            guard openFromLatest(title) else { log.append("\(title): no row"); continue }
            let shown = waitShown(45); sleep(1)
            shot(String(format: "e%02d-open", n))
            log.append(String(format: "%.0f s  %@: shown after %.1f s", Date().timeIntervalSince(t0), title, shown))
            guard tapIf(app.buttons["Contents"].firstMatch, wait: 4) else { log.append("  no Contents"); back(); continue }
            sleep(1)
            let rows = app.buttons.matching(NSPredicate(format: "label MATCHES '^[0-9]+\\\\. .*'"))
            let chapters = rows.allElementsBoundByIndex.map(\.label)
            log.append("  contents (\(chapters.count)): " + chapters.joined(separator: " | "))
            shot(String(format: "e%02d-contents", n))
            closeTop()
            for (k, ch) in chapters.enumerated() {
                app.swipeDown(velocity: .slow)
                guard tapIf(app.buttons["Contents"].firstMatch, wait: 3) else { log.append("  \(ch): Contents gone"); whereAmI(String(format: "e%02d-ch%02d-lost", n, k + 1)); continue }
                let b = app.buttons[ch].firstMatch
                if b.waitForExistence(timeout: 3) {
                    for _ in 0..<6 where !b.isHittable { app.swipeUp(velocity: .slow) }
                    b.tap(); sleep(2)
                    shot(String(format: "e%02d-ch%02d", n, k + 1))
                    log.append("  ch \(k + 1) \(ch): \(traceTail(chars: 80))")
                } else { log.append("  \(ch): not found"); closeTop() }
            }
            back()
            if app.buttons["Back"].firstMatch.exists { log.append("  still in reader after Back"); shot(String(format: "e%02d-still", n)); back() }
        }
        let experiments = ["The Mirror Search", "Human or Machine", "The Grammar Trap", "The Stitched Movie", "Where the Light Begins"]
        for (n, e) in experiments.enumerated() {
            tab("Experiments").tap(); sleep(1)
            if tapIf(btn(e)) {
                let f = watchLoad(String(format: "x%02d", n), max: 25, shotsAt: [1, 6], traceID: "experiment-trace", stopOn: ["webtext", "didNotLoad"])
                for i in 1...3 { app.swipeUp(velocity: .slow); sleep(1); shot(String(format: "x%02d-down%d", n, i)) }
                log.append("experiment \(e): \(f)")
                closeTop()
                if app.buttons["Close"].firstMatch.exists { log.append("  Close did not close"); closeTop() }
            } else { log.append("experiment \(e): no row") }
        }
        tab("Gallery").tap(); sleep(2)
        if tapIf(app.buttons["gallery-today"].firstMatch) {
            sleep(2)
            for i in 0..<31 {
                let arrows = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Picture '"))
                let next = arrows.count > 1 ? arrows.element(boundBy: 1) : arrows.firstMatch
                if next.exists && next.isHittable { next.tap() } else { app.swipeLeft() }
                usleep(1_500_000)
                shot(String(format: "p%02d", i))
            }
            closeTop()
        }
        log.append(String(format: "total %.0f s, state %d", Date().timeIntervalSince(t0), app.state.rawValue))
        note("journey-log", log.joined(separator: "\n"))
        host("crash")
    }

    func testB5Monkey() {
        launch()
        var g = SystemRandomNumberGenerator()
        var log: [String] = []
        let end = Date().addingTimeInterval(300)
        var n = 0, relaunches = 0, noWayOut = 0
        while Date() < end {
            n += 1
            if app.state != .runningForeground {
                log.append("\(n): app state \(app.state.rawValue)")
                shot(String(format: "m-%04d-left-app", n))
                if app.state == .notRunning { relaunches += 1; launch() } else { app.activate() }
                continue
            }
            let x = Double.random(in: 0.05...0.95, using: &g), y = Double.random(in: 0.06...0.97, using: &g)
            let p = app.coordinate(withNormalizedOffset: CGVector(dx: x, dy: y))
            let r = Int.random(in: 0..<100, using: &g)
            var what = ""
            switch r {
            case 0..<55: p.tap(); what = "tap"
            case 55..<65: app.swipeUp(velocity: .fast); what = "swipeUp"
            case 65..<72: app.swipeDown(velocity: .fast); what = "swipeDown"
            case 72..<78: app.swipeLeft(); what = "swipeLeft"
            case 78..<84: app.swipeRight(); what = "swipeRight"
            case 84..<88: p.doubleTap(); what = "doubleTap"
            case 88..<91: p.press(forDuration: 1.0); what = "longPress"
            case 91..<95:
                app.coordinate(withNormalizedOffset: CGVector(dx: 0.0, dy: y)).press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: y))); what = "edgeSwipeBack"
            case 95..<98:
                let tabs = ["Home", "Latest", "Gallery", "Experiments"]
                let t = tabs[Int.random(in: 0..<4, using: &g)]
                if tab(t).exists && tab(t).isHittable { tab(t).tap() }; what = "tab \(t)"
            default:
                if app.keyboards.firstMatch.exists { app.typeText("ai "); what = "type" } else { p.tap(); what = "tap" }
            }
            log.append(String(format: "%d %@ %.2f,%.2f", n, what, x, y))
            usleep(UInt32.random(in: 150_000...600_000, using: &g))
            if n % 20 == 0 {
                shot(String(format: "m-%04d", n))
                let out = ["Back", "Close", "viewer-close", "Done", "Cancel"].contains { app.buttons[$0].firstMatch.exists } || app.tabBars.firstMatch.exists
                if !out { noWayOut += 1; log.append("\(n): NO WAY OUT VISIBLE"); tree(String(format: "m-%04d-noway", n), maxLines: 200) }
            }
        }
        shot("m-end"); whereAmI("m-end")
        // Find the way home from wherever the monkey left the app
        goHomeTab(); sleep(1); shot("m-home-again")
        note("monkey-log", "actions \(n), relaunches \(relaunches), checks with no way out \(noWayOut)\n" + log.joined(separator: "\n"))
        host("crash")
    }

    // MARK: The animations running (no -uiTesting), timed by the trace switch

    func testB6LiveJourney() {
        launch(["-uiTestingTrace", "-introDismissed", "NO"], waitHome: false)
        _ = tab("Home").waitForExistence(timeout: 40)
        for i in 1...4 { shot(String(format: "live-home-%02d", i)); usleep(700_000) }
        let band = btn("Who Killed Aldous Finch")
        if band.waitForExistence(timeout: 5) { band.tap(); sleep(2); shot("live-card6") }
        for title in ["Can Artificial Minds Feel", "Same Camera", "How Attention Works"] {
            if openFromLatest(title) {
                watchLoad("live-" + title.prefix(12).replacingOccurrences(of: " ", with: "-"), max: 30, shotsAt: [0.3, 1, 2, 4, 8])
                readerScroll(4); sleep(1); shot("live-scrolled")
                back(); sleep(1)
            }
        }
        tab("Experiments").tap(); sleep(2); shot("live-experiments")
        if tapIf(btn("The Stitched Movie")) { watchLoad("live-x-stitched", max: 25, shotsAt: [0.3, 1, 3, 8], traceID: "experiment-trace", stopOn: ["webtext", "didNotLoad"]); closeTop() }
        tab("Gallery").tap(); sleep(3); shot("live-gallery")
        if tapIf(app.buttons["gallery-today"].firstMatch) { sleep(1); shot("live-viewer-1s"); sleep(3); shot("live-viewer-4s"); closeTop() }
        if tapIf(app.buttons["Search"].firstMatch) {
            let f = app.textFields["search-field"]; f.tap(); f.typeText("lichen\n"); sleep(2); shot("live-search")
            let r = app.buttons.matching(identifier: "search-row")
            if r.count > 0 { r.element(boundBy: 0).tap(); sleep(4); shot("live-search-opened"); whereAmI("live-search-opened"); goHomeTab() }
        }
        tab("Home").tap(); sleep(2); shot("live-home-end")
    }

    // MARK: Run 4: Keep from an empty store, and a monkey that moves about

    func testB7KeepFresh() {
        keepRun("fresh-fail", args: ["-uiTesting", "-uiTestingNetFail", "-uiTestingFreshFolder"], watch: 50)
        keepRun("fresh-slow", args: ["-uiTesting", "-uiTestingNetSlow", "-uiTestingFreshFolder"], watch: 75)
        keepRun("fresh-cut", args: ["-uiTesting", "-uiTestingFreshFolder"], cutAfter: 3, watch: 75)
        // Remove, then what the device holds
        launch(["-uiTesting"])
        if tapIf(app.buttons["Settings"].firstMatch) {
            sleep(2)
            let k = app.buttons.matching(NSPredicate(format: "label == 'Keep'"))
            if k.count > 0 { k.element(boundBy: 0).tap(); sleep(1) }
            if k.count > 0 { k.element(boundBy: 0).tap() }
            for _ in 0..<20 where app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Keeping'")).count > 0 { sleep(3) }
            shot("remove-0-kept"); note("remove-0-kept", keepRows("r"))
            for _ in 0..<2 { let r = app.buttons["Remove"].firstMatch; if r.exists { r.tap(); sleep(2); if app.alerts.firstMatch.exists || app.sheets.firstMatch.exists { shot("remove-confirm"); tree("remove-confirm", maxLines: 60) } } }
            sleep(2); shot("remove-1-after"); note("remove-1-after", keepRows("r"))
            tapIf(app.buttons["Done"].firstMatch, wait: 2)
        }
        app.terminate(); launch(["-uiTesting"])
        if tapIf(app.buttons["Settings"].firstMatch) { sleep(3); shot("remove-2-relaunched"); note("remove-2-relaunched", keepRows("r")) }
    }

    func testB8Monkey() {
        launch()
        var g = SystemRandomNumberGenerator()
        var log: [String] = []
        let end = Date().addingTimeInterval(300)
        var n = 0, noWay = 0
        let places = ["Home", "Latest", "Gallery", "Experiments"]
        while Date() < end {
            n += 1
            if app.state != .runningForeground { log.append("\(n): state \(app.state.rawValue)"); shot(String(format: "k-%04d-left", n)); if app.state == .notRunning { launch() } else { app.activate() }; continue }
            let r = Int.random(in: 0..<100, using: &g)
            let x = Double.random(in: 0.05...0.95, using: &g), y = Double.random(in: 0.12...0.9, using: &g)
            var what = ""
            switch r {
            case 0..<40: app.coordinate(withNormalizedOffset: CGVector(dx: x, dy: y)).tap(); what = "tap"
            case 40..<52: app.swipeUp(velocity: .fast); what = "up"
            case 52..<58: app.swipeDown(velocity: .fast); what = "down"
            case 58..<66: app.swipeLeft(); what = "left"
            case 66..<72: app.swipeRight(); what = "right"
            case 72..<80:
                app.coordinate(withNormalizedOffset: CGVector(dx: 0.005, dy: y)).press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: y)), withVelocity: .fast, thenHoldForDuration: 0.05); what = "edge"
            case 80..<90:
                let t = places[Int.random(in: 0..<4, using: &g)]
                if tab(t).exists && tab(t).isHittable { tab(t).tap() }; what = "tab \(t)"
            case 90..<95:
                for b in ["Back", "Close", "viewer-close", "Done"] { let e = app.buttons[b].firstMatch; if e.exists && e.isHittable { e.tap(); what = "out \(b)"; break } }
            default:
                app.coordinate(withNormalizedOffset: CGVector(dx: x, dy: y)).doubleTap(); what = "double"
            }
            log.append(String(format: "%d %@ %.2f,%.2f", n, what, x, y))
            if n % 10 == 0 {
                shot(String(format: "k-%04d", n))
                let out = ["Back", "Close", "viewer-close", "Done", "Cancel", "OK"].contains { app.buttons[$0].firstMatch.exists } || app.tabBars.firstMatch.exists
                if !out { noWay += 1; log.append("\(n): NO WAY OUT"); tree(String(format: "k-%04d-noway", n), maxLines: 150) }
            }
        }
        XCUIDevice.shared.orientation = .portrait
        shot("k-end"); whereAmI("k-end")
        note("monkey-log", "actions \(n), no-way-out checks \(noWay)\n" + log.joined(separator: "\n"))
        host("crash")
    }
}
