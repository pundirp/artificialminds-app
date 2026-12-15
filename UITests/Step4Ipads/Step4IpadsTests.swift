// Run 5: Human or Machine? to its end (OCR parse fixed), the law end link by OCR, AX5 Settings, fig 9 at Larger max, lists on the 13-inch.
import XCTest

/// Step 4, tester "ipads": the final blind recheck on the iPad mini and the 13-inch iPad. One xcodebuild per test
/// (see .github/workflows/step4-ipads.yml); each test records what it sees (notes, OCR lines, colour maps, element
/// frames) and never fails on a finding. Tests are short, so a time limit loses little.
final class Step4IpadsTests: Step4IpadsBase {

    let xxxl = "UICTContentSizeCategoryXXXL"
    let ax3 = "UICTContentSizeCategoryAccessibilityXL"
    let ax5 = "UICTContentSizeCategoryAccessibilityXXXL"

    // MARK: setup: full-screen apps (iPadOS 27 starts windowed)

    func test00FullScreen() {
        let prefs = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
        prefs.launch()
        sleep(2)
        let m = prefs.staticTexts["Multitasking & Gestures"].firstMatch
        if m.waitForExistence(timeout: 5) { m.tap(); sleep(2) }
        let f = prefs.staticTexts["Full Screen Apps"].firstMatch
        if f.exists { f.tap(); sleep(2) }
        look("prefs-fullscreen", map: false)
        prefs.terminate()
    }

    // MARK: shared steps

    var viewerOpen: Bool { app.descendants(matching: .any)["viewer-close"].exists }

    func closeViewer() {
        if viewerOpen { app.descendants(matching: .any)["viewer-close"].firstMatch.tap(); sleep(2) }
    }

    func openExperiment(_ n: String, tag: String, times: [Double] = [1.0, 3.0]) -> Bool {
        goTab("Experiments"); sleep(1)
        for _ in 0..<2 { app.swipeDown(velocity: .fast) }
        guard findAndTap(n, swipes: 6) else { return false }
        burst("\(tag)-open", times)
        barState("\(tag)-open")
        return true
    }

    func webButtons(_ p: NSPredicate) -> XCUIElementQuery { web.buttons.matching(p) }

    func pageLink(_ contains: String) -> XCUIElement {
        web.links.matching(NSPredicate(format: "label CONTAINS[c] %@", contains)).firstMatch
    }

    /// Fast swipes until the element is on screen (no hittability check).
    @discardableResult
    func swipeTo(_ e: XCUIElement, up: Bool = true, max: Int = 20) -> Bool {
        var n = 0
        while !onScreen(e) && n < max { if up { web.swipeUp(velocity: .fast) } else { web.swipeDown(velocity: .fast) }; n += 1 }
        return onScreen(e)
    }

    /// Taps a page link and times the reader's Back button.
    func tapLinkTimed(_ e: XCUIElement, _ tag: String) {
        let lab = e.label
        let start = Date()
        tapCenter(e)
        let got = app.buttons["Back"].firstMatch.waitForExistence(timeout: 12)
        note(tag, String(format: "tapped '%@': Back after %.1f s: %@", lab, Date().timeIntervalSince(start), got ? "yes" : "no"))
        burst(tag, [0.5, 3.0])
        barState(tag)
    }

    // MARK: E NEW-counter: nothing sent by default; Send a message stays in the app; one count per page view

    func testE1CounterDefault() {
        launch()
        sleep(4); countNote("default-home")
        app.buttons["Settings"].firstMatch.tap(); sleep(2)
        let msg = app.buttons["Send a message"].firstMatch
        if msg.waitForExistence(timeout: 5) {
            note("send-row", "'\(msg.label)' value: \(String(describing: msg.value)) \(msg.frame)")
            msg.tap(); sleep(3)
            let safari = XCUIApplication(bundleIdentifier: "com.apple.mobilesafari")
            let tr = app.staticTexts["settings-trace"].firstMatch
            note("send-a-message", "app state: \(app.state.rawValue) (4 = running in front); Safari state: \(safari.state.rawValue) (1 = not running)\nsettings-trace: " + (tr.exists ? tr.label : "none"))
            look("send-a-message", map: false)
        } else { note("send-a-message", "no Send a message row") }
        let about = app.buttons["About Artificial Minds"].firstMatch
        if about.exists {
            about.tap(); waitShown(30); sleep(3)
            countNote("default-about")
            let fin = traceText().split(separator: "\n").filter { $0.contains("finished:") }.map(String.init)
            note("default-about-finished", fin.joined(separator: "\n"))
            back()
        }
    }

    func testE2CounterDry() {
        launch(["-flag.countVisits", "YES"])
        sleep(8); countNote("home-8s")
        guard openFromLatestTop("Artificial Minds and the Law") else { return }
        waitForCounts(1); sleep(4); countNote("law")
        jump("The arguments", probe: "Legal person", tag: "law-jump", times: [1.0]); sleep(3); countNote("law-jump")
        if contentsIsOpen("Legal person") && !isPro { tapContents() }
        let more = app.buttons["More"].firstMatch
        if !(more.exists && more.isHittable) { web.swipeDown(velocity: .slow); sleep(1) }
        if more.exists && more.isHittable {
            more.tap(); sleep(1)
            let larger = app.buttons["Larger"].firstMatch
            if larger.exists && larger.isHittable { larger.tap(); sleep(4) } else { dismissPopover() }
            if app.buttons["Larger"].exists { dismissPopover() }
            countNote("law-larger")
        }
        // the companion line near the top, to the Feel essay
        swipes(web, up: false, n: 12); sleep(1)
        let comp = pageLink("A companion to")
        if swipeTo(comp, max: 8) {
            tapCenter(comp); waitForCounts(2); sleep(4); countNote("feel")
            let card = pageLink("Mirror Search")
            if swipeTo(card, max: 25) {
                tapCenter(card); waitForCounts(3); sleep(4); countNote("mirror")
                if has("Close") { closeCover(); sleep(2) }
                countNote("mirror-closed")
            } else { note("mirror-card", "not reached") }
            if has("Back") { back(); sleep(2) }
            countNote("back-to-law")
        } else { note("companion", "companion link not on screen") }
        if has("Back") { back(); sleep(2) }
        countNote("left-reader")
        if openFromLatestTop("Artificial Minds and the Law") { waitForCounts(5, timeout: 12); sleep(3); countNote("law-again"); back() }
    }

    func testE3CounterMore() {
        launch(["-flag.countVisits", "YES"])
        sleep(4)
        if openExperiment("The Grammar Trap", tag: "gt") {
            waitForCounts(1, timeout: 12); sleep(2); countNote("gt")
            let top = pageLink("search me")
            if onScreen(top) { tapCenter(top); sleep(7); countNote("gt-top-line"); if has("Back") { back() } }
            else { note("gt-top-line", "top line not on screen") }
            if has("Close") { closeCover() }
            countNote("gt-closed")
        }
        let search = app.buttons["Search"].firstMatch
        if search.exists && search.isHittable {
            search.tap(); sleep(2)
            let field = app.textFields["search-field"]
            if field.exists {
                field.typeText("Kalamang"); sleep(2)
                let r = app.buttons.matching(identifier: "search-row").firstMatch
                if r.exists { r.tap(); sleep(8); countNote("search-landing"); if has("Back") { back() } }
            }
            key(.escape); sleep(1)
            if app.buttons["Done"].exists { app.buttons["Done"].firstMatch.tap(); sleep(1) }
            if app.textFields["search-field"].exists { app.swipeDown(velocity: .fast); sleep(1) }
        }
        let settings = app.buttons["Settings"].firstMatch
        if settings.exists && settings.isHittable {
            settings.tap(); sleep(2)
            let about = app.buttons["About Artificial Minds"].firstMatch
            if about.exists { about.tap(); sleep(8); countNote("about"); back() }
            if app.buttons["Done"].exists { app.buttons["Done"].firstMatch.tap(); sleep(1) }
        }
        goTab("Gallery"); sleep(2)
        let today = app.buttons["gallery-today"].firstMatch
        if today.exists { today.tap(); sleep(3); countNote("viewer"); closeViewer() }
        if openFromLatestTop("A Likely Story") {
            sleep(7); countNote("likely")
            XCUIDevice.shared.press(.home); sleep(15); app.activate(); sleep(4); countNote("likely-after-background")
            rotate(.landscapeLeft); sleep(2); countNote("likely-rotated"); rotate(.portrait)
            back()
        }
        countNote("end")
    }

    func testE4CounterReload() {
        // the page process killed once in the reader: the reader reloads the page
        launch(["-flag.countVisits", "YES", "-uiTestingKillWebOnce"])
        sleep(3)
        if openFromLatestTop("Folding a Protein") {
            sleep(20); countNote("killweb"); look("killweb", map: false)
            let fin = traceText().split(separator: "\n").suffix(14).map(String.init)
            note("killweb-trace", fin.joined(separator: "\n"))
            back()
        }
        app.terminate()
        // every file slow: the failure line, Try again, and whether each attempt counts
        launch(["-uiTestingNetSlow", "-flag.countVisits", "YES"])
        sleep(3)
        if openFromLatestTop("How Attention Works") {
            for t in [3, 10, 17, 25] {
                sleep(t == 3 ? 3 : 7)
                let failed = app.staticTexts["This did not load."].firstMatch.exists
                note("slow-\(t)s", "failure line: \(failed); trace state: " + (traceText().contains("state: shown") ? "shown" : "not shown"))
                if t == 17 || t == 25 { look("slow-\(t)s", map: true) }
            }
            countNote("slow")
            let again = app.buttons["Try again"].firstMatch
            if again.exists && again.isHittable {
                again.tap()
                for t in [5, 15, 30] {
                    sleep(t == 5 ? 5 : (t == 15 ? 10 : 15))
                    note("slow-again-\(t)s", "failure line: \(app.staticTexts["This did not load."].firstMatch.exists)")
                    if t == 30 { look("slow-again-30s", map: true) }
                }
                countNote("slow-again")
            }
            note("slow-trace", traceText().split(separator: "\n").suffix(16).joined(separator: "\n"))
        }
    }

    // MARK: A (mini) H5-B16 and B-16: the tab bar at XXXL and AX3 beside the system's own tab view (the app's
    // -uiTestingPlainTabs switch); B-17, R2-B-07, A28, A29, R2-a-10, R2-C-04: words at large text

    func tabBarNote(_ step: String) {
        var s: [String] = ["tabBars: \(app.tabBars.count)"]
        for b in app.tabBars.allElementsBoundByIndex.prefix(2) { s.append(String(b.debugDescription.prefix(5000))) }
        for n in ["Home", "Latest", "Gallery", "Experiments", "More", "Search", "Settings"] {
            let q = app.buttons.matching(NSPredicate(format: "label == %@", n))
            s.append("\(n): \(q.count) " + q.allElementsBoundByIndex.prefix(3).map { "\($0.frame) hit=\($0.isHittable)" }.joined(separator: "; "))
        }
        note(step + "-tabs", s.joined(separator: "\n"))
    }

    func testA1Tabs() {
        for (cat, tag) in [("", "default"), (xxxl, "xxxl"), (ax3, "ax3")] {
            let size = cat.isEmpty ? [String]() : ["-UIPreferredContentSizeCategoryName", cat]
            launch(["-uiTestingPlainTabs"] + size, wait: false)
            sleep(6)
            look("\(tag)-plain-P"); tabBarNote("\(tag)-plain-P")
            if tag != "default" { rotate(.landscapeLeft); look("\(tag)-plain-L", map: false); tabBarNote("\(tag)-plain-L"); rotate(.portrait) }
            app.terminate()
            launch(size)
            sleep(2)
            look("\(tag)-app-P"); tabBarNote("\(tag)-app-P")
            if tag != "default" { rotate(.landscapeLeft); look("\(tag)-app-L", map: false); tabBarNote("\(tag)-app-L"); rotate(.portrait) }
            app.terminate()
        }
    }

    func testA2LargeWords() {
        for (cat, tag) in [(ax3, "ax3"), (ax5, "ax5")] {
            launch(["-UIPreferredContentSizeCategoryName", cat])
            sleep(2)
            if tag == "ax5" { look("ax5-home", map: false); app.swipeUp(); sleep(1); look("ax5-home-scrolled", map: false) }
            if openFromLatestTop("Your Order Is on the Truck") {
                waitShown()
                if !contentsIsOpen("Context window") { tapContents() }
                look("\(tag)-truck-contents", map: false)
                back()
            }
            if tag == "ax5" {
                goTab("Latest"); sleep(1); look("ax5-latest", map: false)
                goTab("Experiments"); sleep(1); look("ax5-experiments", map: false)
                let search = app.buttons["Search"].firstMatch
                if search.exists && search.isHittable {
                    search.tap(); sleep(2)
                    let field = app.textFields["search-field"]
                    if field.exists {
                        field.typeText("toddler"); sleep(2); look("ax5-search-toddler", map: false)
                        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 8) + "qqqzz"); sleep(2); look("ax5-search-zero", map: false)
                    }
                    key(.escape); sleep(1)
                    if app.buttons["Done"].exists { app.buttons["Done"].firstMatch.tap(); sleep(1) }
                    if app.textFields["search-field"].exists { app.swipeDown(velocity: .fast); sleep(1) }
                }
                let settings = app.buttons["Settings"].firstMatch
                if settings.exists && settings.isHittable {
                    settings.tap(); sleep(2); look("ax5-settings", map: false)
                    app.swipeUp(); sleep(1); look("ax5-settings-scrolled", map: false)
                    if app.buttons["Done"].exists { app.buttons["Done"].firstMatch.tap(); sleep(1) }
                }
            }
            app.terminate()
        }
    }

    // MARK: C NT-experiments: Human or Machine? and The Grammar Trap played to their end, with B-23, B-14,
    // R2-B-01 (the essay line and the end link), R2-B-05 (Share)

    /// OCR items of the current screen: frame in points and text.
    func ocrItems() -> [(CGRect, String)] {
        let lines = ocrLines(XCUIScreen.main.screenshot().image).dropFirst()
        var out: [(CGRect, String)] = []
        let rx = try! NSRegularExpression(pattern: "^\\s*(-?[0-9]+),\\s*(-?[0-9]+)\\s+([0-9]+)x\\s*([0-9]+) (.*)$")
        for l in lines {
            let ns = l as NSString
            guard let m = rx.firstMatch(in: l, range: NSRange(location: 0, length: ns.length)), m.numberOfRanges == 6 else { continue }
            let v = (1...4).map { Double(ns.substring(with: m.range(at: $0))) ?? 0 }
            out.append((CGRect(x: v[0], y: v[1], width: v[2], height: v[3]), ns.substring(with: m.range(at: 5)).trimmingCharacters(in: .whitespaces)))
        }
        return out
    }

    func tally() -> String {
        let t = app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'chosen'")).firstMatch
        return t.exists ? t.label : "no tally"
    }

    func testC1HumanOrMachine() {
        launch()
        guard openExperiment("Human or Machine", tag: "hm", times: [1.0, 3.0]) else { return }
        look("hm-open-3s")
        topButtons("hm-bar")
        var log: [String] = []
        var tapped = 0
        for screen in 0..<14 {
            let items = ocrItems()
            let tally = items.first { $0.1.contains("of 10 chosen") }?.1 ?? "-"
            let answers = items.filter { ($0.1 == "Human" || $0.1 == "Machine") && $0.0.midY > 120 && $0.0.midY < app.windows.firstMatch.frame.height - 110 }
            let mid = app.windows.firstMatch.frame.width / 2
            for a in answers {
                let left = a.0.midX < mid
                let want = left ? "Human" : "Machine"
                guard a.1 == want else { continue }
                app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: a.0.midX, dy: a.0.midY)).tap()
                tapped += 1
                usleep(400_000)
            }
            log.append("screen \(screen): tally before '\(tally)', answers seen \(answers.count), taps so far \(tapped)")
            if tally.hasPrefix("10 of 10") || (answers.isEmpty && screen > 3) { break }
            let w = app.windows.firstMatch
            w.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.75)).press(forDuration: 0.05, thenDragTo: w.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.4)), withVelocity: .slow, thenHoldForDuration: 0.4)
            sleep(1)
        }
        let after = ocrItems()
        log.append("after: " + after.filter { $0.1.contains("chosen") || $0.1.hasPrefix("Reveal") }.map { "\($0.0) \($0.1)" }.joined(separator: "; "))
        note("hm-answers", log.joined(separator: "\n"))
        look("hm-before-reveal")
        if let r = after.first(where: { $0.1.hasPrefix("Reveal") }) {
            app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: r.0.midX, dy: r.0.midY)).tap(); sleep(2)
        }
        look("hm-after-reveal")
        for _ in 0..<3 { web.swipeUp(velocity: .slow); sleep(1); look("hm-after-reveal-down", map: false) }
        let end = pageLink("back to the essay")
        swipeTo(end, max: 25)
        look("hm-end", map: false)
        if onScreen(end) { tapLinkTimed(end, "hm-end-link"); look("hm-end-link-3s", map: false); if has("Back") { back() } }
        else { note("hm-end-link", "end link not on screen") }
        if has("Close") { closeCover() }
        // the top line from a fresh open (R2-B-01), then Share (R2-B-05) and Escape
        guard openExperiment("Human or Machine", tag: "hm2", times: [2.0]) else { return }
        let top = pageLink("search me")
        if onScreen(top) { tapLinkTimed(top, "hm-top-line"); if has("Back") { back() } } else { note("hm-top-line", "not on screen") }
        if !has("Close") { _ = openExperiment("Human or Machine", tag: "hm3", times: [2.0]) }
        let sh = app.buttons["Share"].firstMatch
        if sh.exists && sh.isHittable {
            sh.tap(); sleep(1); look("hm-share-1s", map: false); sleep(2); look("hm-share-3s", map: false); sleep(3); look("hm-share-6s")
            key(.escape); sleep(1); note("hm-share-esc", "share sheet after Escape (Copy button): \(app.buttons["Copy"].exists)")
            dismissPopover()
        }
        key(.escape); sleep(2); note("hm-esc", "Close after Escape: \(has("Close"))")
        if has("Close") { closeCover() }
    }

    /// Human or Machine? played to its end by OCR positions: Human in the left cards, Machine in the right ones.
    func testC3HumanOrMachineEnd() {
        launch()
        guard openExperiment("Human or Machine", tag: "hm", times: [3.0]) else { return }
        var log: [String] = []
        var done = Set<String>()
        var stale = 0
        let win = app.windows.firstMatch.frame
        for screen in 0..<16 {
            let items = ocrItems()
            let tally = items.first { $0.1.lowercased().contains("of 10 chosen") }?.1 ?? "-"
            let nums = items.filter { Int($0.1) != nil && Int($0.1)! >= 1 && Int($0.1)! <= 10 && $0.0.width < 45 }
            let answers = items.filter { ($0.1 == "Human" || $0.1 == "Machine") && $0.0.midY > 120 && $0.0.midY < win.height - 100 }
            var tappedNow: [String] = []
            for a in answers {
                let left = a.0.midX < win.width / 2
                guard a.1 == (left ? "Human" : "Machine") else { continue }
                let num = nums.filter { abs($0.0.midY - a.0.midY) < 18 && ($0.0.midX < win.width / 2) == left && $0.0.midX < a.0.midX }.first?.1 ?? "?\(Int(a.0.midY))"
                if done.contains(num) { continue }
                app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: a.0.midX, dy: a.0.midY)).tap()
                done.insert(num); tappedNow.append("\(num)=\(a.1)")
                usleep(500_000)
            }
            log.append("screen \(screen): tally '\(tally)', answers seen \(answers.count), tapped \(tappedNow.joined(separator: ","))")
            if tally.lowercased().hasPrefix("10 of 10") { break }
            if tappedNow.isEmpty { stale += 1 } else { stale = 0 }
            if stale >= 4 && screen > 4 { break }
            let w = app.windows.firstMatch
            w.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.72)).press(forDuration: 0.05, thenDragTo: w.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.45)), withVelocity: .slow, thenHoldForDuration: 0.4)
            sleep(1)
        }
        let after = ocrItems()
        log.append("after: " + after.filter { $0.1.lowercased().contains("chosen") || $0.1.lowercased().hasPrefix("reveal") }.map { "\(Int($0.0.minX)),\(Int($0.0.minY)) \($0.1)" }.joined(separator: "; "))
        note("hm-answers", log.joined(separator: "\n"))
        look("hm-before-reveal")
        if let r = after.first(where: { $0.1.lowercased().hasPrefix("reveal") && !$0.1.lowercased().contains("whenever") }) {
            app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: r.0.midX, dy: r.0.midY)).tap(); sleep(2)
            note("hm-reveal", "tapped '\(r.1)'")
        } else { note("hm-reveal", "no Reveal on screen") }
        look("hm-after-reveal")
        let w = app.windows.firstMatch
        for i in 1...4 {
            w.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.8)).press(forDuration: 0.05, thenDragTo: w.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.25)), withVelocity: .slow, thenHoldForDuration: 0.3)
            sleep(1); look("hm-after-reveal-\(i)", map: i == 1)
        }
        for i in 1...4 {
            w.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.25)).press(forDuration: 0.05, thenDragTo: w.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.8)), withVelocity: .slow, thenHoldForDuration: 0.3)
            sleep(1); look("hm-after-reveal-up-\(i)", map: false)
        }
        if has("Close") { closeCover() }
    }

    /// The law essay's end link to the Feel essay, found by OCR (R2-a-11, R2-a-07).
    func testR2LawLink() {
        launch()
        guard openFromLatestTop("Artificial Minds and the Law") else { return }
        waitShown()
        jump("Conclusion", probe: "Legal person", tag: "law-conclusion", times: [1.0])
        if contentsIsOpen("Legal person") && !isPro { tapContents() }
        let w = app.windows.firstMatch
        var target: CGRect? = nil
        for k in 0..<16 {
            let items = ocrItems()
            if let it = items.first(where: { $0.1.uppercased().contains("SEARCH ME") && $0.0.midY > 110 && $0.0.midY < w.frame.height - 60 }) {
                target = it.0; note("law-link-found", "after \(k) drags: '\(it.1)' at \(Int(it.0.minX)),\(Int(it.0.minY))"); break
            }
            if items.contains(where: { $0.1.uppercased().hasPrefix("APPENDIX") || $0.1.uppercased().contains("KEY BILLS AND LAWS") && $0.0.minX > 200 }) && k > 2 { note("law-link-found", "reached the appendix after \(k) drags, no link seen"); break }
            w.coordinate(withNormalizedOffset: CGVector(dx: 0.6, dy: 0.75)).press(forDuration: 0.05, thenDragTo: w.coordinate(withNormalizedOffset: CGVector(dx: 0.6, dy: 0.4)), withVelocity: .slow, thenHoldForDuration: 0.3)
            sleep(1)
        }
        look("law-end-link", map: false)
        guard let r = target else { return }
        let start = Date()
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: r.midX, dy: r.midY)).tap()
        var shownAt = -1.0
        for t in [1.0, 3.0, 6.0, 10.0, 16.0, 25.0] {
            let d = t - Date().timeIntervalSince(start)
            if d > 0 { usleep(useconds_t(d * 1_000_000)) }
            let tr = traceText()
            if shownAt < 0 && tr.contains("can-artificial-minds-feel") && tr.contains("cover lifted") { shownAt = Date().timeIntervalSince(start) }
            look(String(format: "law-to-feel-%.1fs", Date().timeIntervalSince(start)), ocr: true, map: t <= 3.0)
        }
        note("law-to-feel", "cover lifted seen by \(shownAt) s\n" + String(traceText().suffix(1200)))
    }

    func testC2GrammarTrap() {
        launch()
        guard openExperiment("The Grammar Trap", tag: "gt", times: [1.0, 3.0]) else { return }
        look("gt-open")
        var log: [String] = []
        let lift = webButtons(NSPredicate(format: "label BEGINSWITH 'Lift the subject'"))
        for i in 0..<6 {
            let n = lift.count
            guard n > 0 else { log.append("\(i + 1): no red word left"); break }
            let t = lift.element(boundBy: 0)
            let lab = t.label
            if scrollIntoView(t, steps: 8) {
                tapCenter(t); sleep(2)
                log.append("\(i + 1): tapped '\(lab)' -> red words left: \(lift.count)")
                if i == 0 || i == 3 { look("gt-lift-\(i + 1)", map: i == 3) }
            } else { log.append("\(i + 1): '\(lab)' not in view"); break }
        }
        let summary = web.staticTexts.matching(NSPredicate(format: "label CONTAINS 'Four subjects, lifted'")).firstMatch
        log.append("summary shown: \(summary.exists)")
        note("gt-lifts", log.joined(separator: "\n"))
        let put = webButtons(NSPredicate(format: "label == 'Put them back'")).firstMatch
        if scrollIntoView(put, steps: 8) {
            look("gt-summary", map: false); tapCenter(put); sleep(2); look("gt-put-back", map: false)
            note("gt-put-back", "red words after Put them back: \(lift.count); summary shown: \(summary.exists)")
        }
        let end = pageLink("back to the essay")
        swipeTo(end, max: 25)
        look("gt-end", map: false)
        if onScreen(end) { tapLinkTimed(end, "gt-end-link"); if has("Back") { back() } } else { note("gt-end-link", "not on screen") }
        if has("Close") { closeCover() }
    }

    // MARK: D NT-network-ipad: C-02, C-04, C-06, C-07, C-08, C-09, R2-C-02

    func waitText(_ t: String, _ s: TimeInterval) -> Bool {
        app.staticTexts[t].firstMatch.waitForExistence(timeout: s)
    }

    func testD1NetFail() {
        launch(["-uiTestingNetFail"])
        sleep(3); look("fail-home", map: false)
        if openFromLatestTop("How Attention Works") {
            let start = Date()
            let failed = waitText("This did not load.", 25)
            note("fail-reader", String(format: "failure line after %.1f s: %@", Date().timeIntervalSince(start), failed ? "yes" : "no"))
            look("fail-reader"); barState("fail-reader")
            let again = app.buttons["Try again"].firstMatch
            if again.exists && again.isHittable { again.tap(); sleep(1); look("fail-reader-again-1s", map: false); sleep(12); look("fail-reader-again-13s", map: false) }
            back()
        }
        if openExperiment("Human or Machine", tag: "fail-exp", times: [3.0]) {
            _ = waitText("This did not load.", 20); look("fail-exp")
            let again = app.buttons["Try again"].firstMatch
            if again.exists && again.isHittable { again.tap(); sleep(3); look("fail-exp-again", map: false) }
            if has("Close") { closeCover() }
        }
        goTab("Gallery"); sleep(2)
        let today = app.buttons["gallery-today"].firstMatch
        if today.exists { today.tap(); sleep(3); look("fail-viewer"); closeViewer() }
    }

    func testD2Offline() {
        launch(["-uiTestingOffline"])
        sleep(4); look("offline-home")
        goTab("Latest"); sleep(2); look("offline-latest", map: false)
        goTab("Gallery"); sleep(3); look("offline-gallery")
        let today = app.buttons["gallery-today"].firstMatch
        if today.exists { today.tap(); sleep(3); look("offline-viewer"); key(.rightArrow); app.swipeLeft(); sleep(2); look("offline-viewer-next"); closeViewer() }
        if openFromLatestTop("Who Killed Aldous Finch") {
            sleep(3)
            if app.alerts.firstMatch.exists { look("offline-alert", map: false); app.alerts.firstMatch.buttons.firstMatch.tap(); sleep(1) }
            else { waitShown(20); look("offline-reader"); back() }
        }
        app.terminate()
        // the site does not answer while the system says the network is there (C-08)
        launch(["-uiTestingSiteDown"])
        sleep(5); look("sitedown-home")
        goTab("Latest"); sleep(2); look("sitedown-latest", map: false)
        if openFromLatestTop("A Likely Story") { waitShown(25); look("sitedown-reader", map: false); back() }
        app.terminate()
        // a first visit with no connection (C-04)
        launch(["-uiTestingFirstLaunch", "-uiTestingFreshFolder", "-uiTestingSiteDown"], wait: false)
        sleep(8); look("first-visit-sitedown"); buttonList("first-visit-sitedown")
        let again = app.buttons["Try again"].firstMatch
        if again.exists && again.isHittable { again.tap(); sleep(1); look("first-visit-again-1s", map: false); sleep(8); look("first-visit-again-9s", map: false) }
        app.terminate()
        launch(["-uiTestingFirstLaunch", "-uiTestingFreshFolder", "-uiTestingOffline"], wait: false)
        sleep(8); look("first-visit-offline")
    }

    // MARK: B the viewer: B-07 keys and Escape, B-08 zoom, R2-B-02 share, R2-C-01 keyboard with More, pull down

    func pictureIds() -> String {
        let p = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'viewer-picture-'"))
        var out: [String] = []
        for i in 0..<min(p.count, 4) { let e = p.element(boundBy: i); if e.exists { out.append("\(e.identifier) \(e.frame)") } }
        let st = app.descendants(matching: .any)["viewer-status"].firstMatch
        out.append("status: " + (st.exists ? st.label : "none"))
        out.append("images: " + app.images.allElementsBoundByIndex.prefix(4).map { "\($0.frame)" }.joined(separator: "; "))
        return out.joined(separator: "\n")
    }

    func testB1Viewer() {
        launch()
        goTab("Gallery"); sleep(3)
        app.swipeUp(velocity: .slow); sleep(1)
        let cells = app.scrollViews.firstMatch.buttons.allElementsBoundByIndex.prefix(40).filter { $0.exists && $0.isHittable && $0.frame.height > 60 && $0.identifier != "gallery-today" }
        guard let first = cells.first else { look("no-cells"); return }
        first.tap(); sleep(3)
        look("open"); note("open", pictureIds())
        key(.rightArrow); sleep(2); note("key-right", pictureIds())
        key(.leftArrow); sleep(2); note("key-left", pictureIds())
        let img = app.images.firstMatch
        if img.exists {
            img.doubleTap(); sleep(2); note("double-tap", pictureIds()); look("double-tap", ocr: false)
            img.doubleTap(); sleep(1)
            img.pinch(withScale: 2.5, velocity: 2); sleep(2); note("pinch", pictureIds()); look("pinch", ocr: false)
            img.pinch(withScale: 0.4, velocity: -2); sleep(1)
        }
        let more = app.buttons["More"].firstMatch
        if more.exists && more.isHittable {
            more.tap(); sleep(1); note("more", "keyboards: \(app.keyboards.count)\n" + pictureIds()); look("more")
            let sh = app.buttons["Share"].firstMatch
            if sh.exists && sh.isHittable {
                sh.tap(); sleep(3); look("share-3s"); buttonList("share")
                dismissPopover(); sleep(1)
            } else { dismissPopover() }
        }
        key(.escape); sleep(2); note("esc", "viewer open after Escape: \(viewerOpen)")
        if viewerOpen { app.swipeDown(velocity: .fast); sleep(2); note("pull-down", "viewer open after pull down: \(viewerOpen)") }
        closeViewer()
    }

    // MARK: F fresh eyes without -uiTesting: the intro, Home moving, reader, experiment, viewer, relaunch

    func testF2Live() {
        app.launchArguments = []
        app.launch()
        sleep(2); look("launch-2s")
        let intro = app.buttons["intro-close"].firstMatch
        if intro.exists { look("intro"); if intro.isHittable { intro.tap(); sleep(2) } }
        look("home-0s", ocr: false); sleep(3); look("home-3s")
        let card = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", "3. ")).firstMatch
        if card.exists && card.isHittable { card.tap(); usleep(300_000); look("card3-0.3s", ocr: false); sleep(2); look("card3-2.5s") }
        if openFromLatestTop("Who Killed Aldous Finch") {
            usleep(400_000); look("reader-0.5s", ocr: false); sleep(1); look("reader-1.5s", ocr: false); sleep(3); look("reader-4.5s")
            back()
        }
        goTab("Experiments"); sleep(2); look("experiments", map: false)
        if findAndTap("Where the Light Begins", swipes: 5) { sleep(1); look("light-1s", ocr: false); sleep(3); look("light-4s"); if has("Close") { closeCover() } }
        goTab("Gallery"); sleep(2); look("gallery", map: false)
        let today = app.buttons["gallery-today"].firstMatch
        if today.exists { today.tap(); sleep(2); look("viewer"); app.swipeLeft(); sleep(2); look("viewer-next", map: false); app.swipeDown(velocity: .fast); sleep(2); note("viewer-pulled", "viewer open: \(viewerOpen)") }
        closeViewer()
        goTab("Latest"); sleep(1); swipes(app, up: true, n: 3, v: .default); sleep(1); look("latest-scrolled", map: false)
        app.terminate(); sleep(1)
        app.launch(); sleep(4); look("relaunch-latest", map: false)
        if openFromLatestTop("A Likely Story") {
            sleep(4); swipes(web, up: true, n: 4, v: .slow); sleep(1); look("likely-mid", map: false)
            app.terminate(); sleep(1)
            app.launch(); sleep(4); look("relaunch-reader", map: false)
        }
    }

    // MARK: G NEW-canon, NT-canon, C-23: a book card's pop-up with the elders' verdicts, and its way back

    func bookCard(_ title: String) -> XCUIElement {
        web.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", "Open details for \(title)")).firstMatch
    }

    var modalClose: XCUIElement { web.buttons.matching(NSPredicate(format: "label == 'Close'")).firstMatch }

    var verdictsHeading: XCUIElement { web.staticTexts.matching(NSPredicate(format: "label CONTAINS 'verdicts'")).firstMatch }

    func modalState(_ step: String) {
        let c = modalClose
        note(step + "-modal", "modal Close: \(c.exists) " + (c.exists ? "\(c.frame)" : "") + "\nwindow: \(app.windows.firstMatch.frame)")
        barState(step)
    }

    @discardableResult
    func openBook(_ title: String, _ tag: String) -> Bool {
        let c = bookCard(title)
        guard scrollIntoView(c) else { note("\(tag)-no-card", "no card for \(title) on screen"); return false }
        note("\(tag)-card", "'\(c.label)' type=\(c.elementType.rawValue) \(c.frame)")
        tapCenter(c)
        sleep(2)
        look("\(tag)-open", map: false)
        modalState("\(tag)-open")
        return modalClose.exists
    }

    func portraits(_ step: String) {
        var s: [String] = []
        for n in ["The Historian", "The Builder", "The Sage"] {
            let t = web.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", n)).firstMatch
            guard t.exists else { s.append("\(n): no name text"); continue }
            let f = t.frame
            s.append("\(n) name at \(f); above it: " + regionStats(CGRect(x: f.minX, y: f.minY - 95, width: 100, height: 90)))
        }
        note(step + "-portraits", s.joined(separator: "\n"))
    }

    func canonTour(_ tag: String, full: Bool) {
        guard openFromLatestTop("The AI-Future Canon") else { return }
        waitShown()
        // 1. open, read down to the verdicts, Close
        if openBook("Exhalation", "\(tag)-a") {
            var k = 0
            while !onScreen(verdictsHeading) && k < 8 { web.swipeUp(velocity: .slow); k += 1 }
            web.swipeUp(velocity: .slow); sleep(2)
            look("\(tag)-a-verdicts"); portraits("\(tag)-a-verdicts")
            if modalClose.exists { tapCenter(modalClose); sleep(2) }
            modalState("\(tag)-a-closed")
            let cb = bookCard("Exhalation")
            note("\(tag)-a-place", "card after close: " + (cb.exists ? "\(cb.frame)" : "none"))
            look("\(tag)-a-closed", map: false)
        }
        // 2. Escape on the iPad keyboard, as a key and as the escape character
        if openBook("Exhalation", "\(tag)-b") {
            key(.escape); sleep(2); modalState("\(tag)-b-esc")
            if modalClose.exists { keyChar("\u{1b}"); sleep(2); modalState("\(tag)-b-esc-char") }
            if modalClose.exists { tapCenter(modalClose); sleep(1) }
        }
        // 3. an edge swipe with the pop-up open
        if openBook("Exhalation", "\(tag)-d") {
            let w = app.windows.firstMatch
            w.coordinate(withNormalizedOffset: CGVector(dx: 0.003, dy: 0.5)).press(forDuration: 0.05, thenDragTo: w.coordinate(withNormalizedOffset: CGVector(dx: 0.85, dy: 0.5)))
            sleep(2); modalState("\(tag)-d-edge-swipe"); look("\(tag)-d-edge-swipe", map: false)
            if modalClose.exists { tapCenter(modalClose); sleep(1) }
        }
        guard full else { if has("Back") { back() }; return }
        // 4. rotation with the pop-up open, then the app's Back
        if openBook("Exhalation", "\(tag)-c") {
            rotate(.landscapeLeft); look("\(tag)-c-L", map: false); modalState("\(tag)-c-L")
            rotate(.portrait)
            if has("Back") { app.buttons["Back"].firstMatch.tap(); sleep(2) }
            modalState("\(tag)-c-after-back"); look("\(tag)-c-after-back", map: false)
        }
        if has("Back") { back() }
    }

    func testG1Canon() {
        launch()
        canonTour("def", full: true)
    }

    func testG2CanonOffline() {
        launch(["-uiTestingOffline"])
        canonTour("off", full: false)
    }

    // MARK: H NEW-fig9: Figure 9 of the toddler essay, default size and the largest

    func fig9(_ tag: String) {
        guard openFromLatestTop("Who Learns Faster") else { return }
        waitShown()
        jump("Monday", probe: "Monday", tag: "\(tag)-jump", times: [1.0])
        if contentsIsOpen("Monday") && !isPro { tapContents() }
        let take = web.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "A slow loop builds a fast one")).firstMatch
        var k = 0
        while !onScreen(take) && k < 6 { web.swipeDown(velocity: .slow); k += 1 }
        sleep(1)
        let w = app.windows.firstMatch.frame
        let top = take.exists ? take.frame.minY - 5 : 0
        let fig = web.images.allElementsBoundByIndex.prefix(80).filter { $0.exists && $0.frame.width > 150 && $0.frame.minY > top }.first
        note("\(tag)-fig9", "window \(w); heading " + (take.exists ? "\(take.frame)" : "none") + "; figure image " + (fig.map { "\($0.frame) label '\($0.label.prefix(80))'" } ?? "none") + "; caption " + frameOf("Pre-training, the slow outer loop"))
        look("\(tag)-fig9-P")
        if let f = fig { note("\(tag)-fig9-region", regionStats(f.frame)) }
        if let f = fig, f.frame.maxY > w.maxY - 40 { web.swipeUp(velocity: .slow); sleep(1); look("\(tag)-fig9-P-lower") }
        rotate(.landscapeLeft); sleep(1)
        var j = 0
        while !onScreen(take) && j < 6 { web.swipeDown(velocity: .slow); j += 1 }
        let top2 = take.exists ? take.frame.minY - 5 : 0
        let f2 = web.images.allElementsBoundByIndex.prefix(80).filter { $0.exists && $0.frame.width > 150 && $0.frame.minY > top2 }.first
        note("\(tag)-fig9-L", "window \(app.windows.firstMatch.frame); figure image " + (f2.map { "\($0.frame)" } ?? "none"))
        look("\(tag)-fig9-L")
        rotate(.portrait)
        back()
    }

    func testH1Fig9() {
        launch()
        fig9("def")
        app.terminate()
        launch(["-UIPreferredContentSizeCategoryName", ax5])
        fig9("ax5")
    }

    func testH2Fig9Larger() {
        launch(["-UIPreferredContentSizeCategoryName", ax5])
        guard openFromLatestTop("Who Learns Faster") else { return }
        waitShown()
        var n = 0
        for _ in 0..<6 {
            let more = app.buttons["More"].firstMatch
            if !(more.exists && more.isHittable) { web.swipeDown(velocity: .slow); sleep(1) }
            guard more.exists && more.isHittable else { break }
            more.tap(); sleep(1)
            let larger = app.buttons["Larger"].firstMatch
            if larger.exists && larger.isHittable && larger.isEnabled { larger.tap(); n += 1; sleep(2) } else { dismissPopover(); break }
            if app.buttons["Larger"].exists { dismissPopover() }
        }
        note("larger", "Larger pressed \(n) times")
        back()
        fig9("max")
    }

    // MARK: I H5-B19 reader keys, B-19 Escape, R2-B-03, B-05 reader Share, Command-F

    func testI1Keys() {
        launch()
        keyChar("f", .command); sleep(2); note("cmd-f-home", "search field: \(app.textFields["search-field"].exists)")
        if app.textFields["search-field"].exists {
            key(.escape); sleep(2); note("search-esc", "search field after Escape: \(app.textFields["search-field"].exists)")
            if app.textFields["search-field"].exists { if app.buttons["Done"].exists { app.buttons["Done"].firstMatch.tap() } else { app.swipeDown(velocity: .fast) }; sleep(1) }
        }
        guard openFromLatestTop("Your Order Is on the Truck") else { return }
        waitShown()
        jump("Context window", probe: "Context window", tag: "ctx", times: [1.0])
        if contentsIsOpen("Context window") && !isPro { tapContents() }
        let probe = "Why the model made up the facts"
        func pos(_ s: String) { note(s, "probe: " + frameOf(probe) + "  bar: Back=\(has("Back")) Contents=\(has("Contents"))") }
        pos("keys-start")
        web.coordinate(withNormalizedOffset: CGVector(dx: 0.6, dy: 0.5)).tap(); sleep(1); pos("after-tap-in-page")
        key(.space); pos("key-space")
        key(.space); pos("key-space-2")
        key(.space, .shift); pos("key-shift-space")
        key(.downArrow); key(.downArrow); key(.downArrow); pos("key-down-x3")
        key(.upArrow); key(.upArrow); pos("key-up-x2")
        key(.pageDown); pos("key-page-down")
        key(.pageUp); pos("key-page-up")
        key(.downArrow, .command); sleep(1); pos("key-cmd-down")
        key(.upArrow, .command); sleep(1); pos("key-cmd-up")
        key(.end); sleep(1); pos("key-end")
        key(.home); sleep(1); pos("key-home")
        key(.escape); sleep(2); pos("key-esc-reader")
        if !has("Back") && !has("Contents") { note("esc-left-reader", "no reader bar after Escape"); return }
        // More menu: Escape and Space (R2-B-03)
        let more = app.buttons["More"].firstMatch
        if !(more.exists && more.isHittable) { web.swipeDown(velocity: .slow); sleep(1) }
        if more.exists && more.isHittable {
            more.tap(); sleep(1); note("more-open", "Larger shown: \(app.buttons["Larger"].exists); keyboards: \(app.keyboards.count)")
            key(.escape); sleep(1); note("more-esc", "Larger shown after Escape: \(app.buttons["Larger"].exists)")
            if !app.buttons["Larger"].exists { more.tap(); sleep(1) }
            if app.buttons["Larger"].exists { pos("more-before-space"); key(.space); sleep(1); pos("more-space"); note("more-space", "Larger shown after Space: \(app.buttons["Larger"].exists)"); dismissPopover() }
        }
        // B-05: Share
        let share = app.buttons["Share"].firstMatch
        if !(share.exists && share.isHittable) { web.swipeDown(velocity: .slow); sleep(1) }
        if share.exists && share.isHittable {
            share.tap()
            for t in [1, 3, 6, 10] {
                sleep(t == 1 ? 1 : (t == 3 ? 2 : (t == 6 ? 3 : 4)))
                note("share-\(t)s", "Copy button: \(app.buttons["Copy"].exists) \(app.buttons["Copy"].exists ? "\(app.buttons["Copy"].firstMatch.frame)" : "")")
            }
            look("share-10s"); buttonList("share")
            key(.escape); sleep(2); note("share-esc", "Copy button after Escape: \(app.buttons["Copy"].exists)")
            dismissPopover()
        }
        back()
        let settings = app.buttons["Settings"].firstMatch
        if settings.exists && settings.isHittable {
            settings.tap(); sleep(2); key(.escape); sleep(2); note("settings-esc", "Done still shown: \(app.buttons["Done"].exists)")
            if app.buttons["Done"].exists { app.buttons["Done"].firstMatch.tap(); sleep(1) }
        }
        goTab("Gallery"); sleep(2)
        let today = app.buttons["gallery-today"].firstMatch
        if today.exists { today.tap(); sleep(3); key(.escape); sleep(2); note("viewer-esc", "viewer open after Escape: \(viewerOpen)"); closeViewer() }
        goTab("Experiments"); sleep(1)
        if findAndTap("The Mirror Search", swipes: 5) {
            sleep(5); key(.escape); sleep(2); note("experiment-esc", "Close after Escape: \(has("Close"))")
            if has("Close") { closeCover() }
        }
    }

    // MARK: J the longest essay's Contents: B-02, R2-B-06, B-01, and the edge swipe back (R2-a-12, R2-C-11)

    func testJ1Contents() {
        launch()
        guard openFromLatestTop("Your Order Is on the Truck") else { return }
        waitShown()
        note("contents-at-start", "open=\(contentsIsOpen("Context window"))")
        if !contentsIsOpen("Context window") { tapContents() }
        jump("Evaluation", probe: "Context window", tag: "jump-evaluation", times: [0.3])
        look("jump-evaluation-0.6s", ocr: false); sleep(1); look("jump-evaluation-2s")
        jump("The final reply", probe: "Context window", tag: "jump-final", times: [1.0])
        let probe = "The final reply, with a source"
        note("final-before-close", "open=\(contentsIsOpen("Context window")) probe " + frameOf(probe))
        tapContents(); sleep(1); note("final-toggled", "open=\(contentsIsOpen("Context window")) probe " + frameOf(probe)); look("final-toggled", map: false)
        tapContents(); sleep(1); note("final-toggled-2", "open=\(contentsIsOpen("Context window")) probe " + frameOf(probe))
        rotate(.landscapeLeft); sleep(1); note("final-L", "probe " + frameOf(probe))
        tapContents(); sleep(1); note("final-L-toggled", "open=\(contentsIsOpen("Context window")) probe " + frameOf(probe))
        tapContents(); sleep(1); note("final-L-toggled-2", "open=\(contentsIsOpen("Context window")) probe " + frameOf(probe))
        rotate(.portrait); sleep(1); note("final-P", "probe " + frameOf(probe))
        let w = app.windows.firstMatch
        w.coordinate(withNormalizedOffset: CGVector(dx: 0.003, dy: 0.55)).press(forDuration: 0.05, thenDragTo: w.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.55)))
        sleep(2); barState("edge-swipe"); note("edge-swipe", "still in the reader: \(has("Contents"))")
        if has("Back") { back() }
        app.terminate()
        launch(["-UIPreferredContentSizeCategoryName", xxxl])
        if openFromLatestTop("Your Order Is on the Truck") {
            waitShown()
            jump("Knowledge graph", probe: "Context window", tag: "xxxl-kg", times: [1.0])
            note("xxxl-kg-before", "open=\(contentsIsOpen("Context window")) probe " + frameOf("Knowledge graph"))
            tapContents(); sleep(1); note("xxxl-kg-toggled", "open=\(contentsIsOpen("Context window")) probe " + frameOf("Knowledge graph")); look("xxxl-kg-toggled", map: false)
            tapContents(); sleep(1); note("xxxl-kg-toggled-2", "open=\(contentsIsOpen("Context window")) probe " + frameOf("Knowledge graph"))
        }
    }

    // MARK: K search: AutoFill chip (B-26), keyboard (B-24, A21, A23), landing (R2-a-02, R2-a-04, C-20), long query (R2-C-09)

    func testK1Search() {
        launch()
        let search = app.buttons["Search"].firstMatch
        guard search.waitForExistence(timeout: 5) else { return }
        search.tap(); sleep(2)
        let field = app.textFields["search-field"]
        if field.exists { field.tap(); sleep(1) }
        look("focused-empty"); topButtons("focused-empty", maxY: 3000)
        field.typeText("machine"); sleep(2); look("machine", map: false)
        rotate(.landscapeLeft); sleep(1); look("machine-L-keyboard"); note("machine-L", "keyboards: \(app.keyboards.count) \(app.keyboards.count > 0 ? "\(app.keyboards.firstMatch.frame)" : "")")
        let w = app.windows.firstMatch
        w.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.4)).press(forDuration: 0.05, thenDragTo: w.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.15)))
        sleep(1); look("machine-L-dragged", map: false)
        field.typeText("\n"); sleep(1); look("machine-L-return", map: false)
        rotate(.portrait); sleep(1)
        field.tap()
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 10) + "toddler"); sleep(2); look("toddler", map: false)
        let rows = app.buttons.matching(identifier: "search-row")
        if rows.count > 2 {
            let r = rows.element(boundBy: 2); let lab = r.label
            r.tap()
            usleep(100_000); look("landing-0.1s", ocr: true, map: false)
            usleep(200_000); look("landing-0.4s", ocr: true, map: false)
            usleep(400_000); look("landing-0.9s", ocr: true, map: false)
            waitShown(15)
            look("landed"); note("landed-row", lab + "\n" + String(traceText().suffix(600))); barState("landed")
            if has("Back") { app.buttons["Back"].firstMatch.tap(); sleep(2) }
            note("after-back", "search field shown: \(field.exists) value: \(field.exists ? String(describing: field.value ?? "") : "-")")
            look("after-back", map: false)
        }
        if !field.exists { search.tap(); sleep(2) }
        if field.exists {
            field.tap()
            let long = String(repeating: "machine minds feel ", count: 14)
            field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 12) + long); sleep(3)
            note("long-query", "typed \(long.count) characters; field value length: \(String(describing: field.value ?? "").count)")
            look("long-query", map: false)
        }
    }

    // MARK: L Settings: Keep and its figures (R2-a-03, C-18, R2-C-03, A20, A22), About and Privacy (A19), then the
    // return to the place on relaunch (C-21, R2-C-06) with -uiTestingRestore

    func keepState(_ step: String) {
        let size = app.staticTexts["kept-size"].firstMatch
        let rows = app.buttons.allElementsBoundByIndex.prefix(60).filter { $0.exists && ($0.label.contains("Kept") || $0.label.contains("Keep") || $0.label.contains("Remove")) }.map { "'\($0.label)'" }
        let texts = app.staticTexts.allElementsBoundByIndex.prefix(60).filter { $0.exists && ($0.label.contains("MB") || $0.label.contains("Keep")) }.map { "'\($0.label)'" }
        note(step + "-keep", "size: " + (size.exists ? size.label : "none") + "\nbuttons: " + rows.joined(separator: ", ") + "\ntexts: " + texts.joined(separator: ", "))
    }

    func testL1Settings() {
        launch(["-uiTestingFreshFolder"])
        app.buttons["Settings"].firstMatch.tap(); sleep(2)
        look("settings"); keepState("start")
        let keep = app.buttons["Keep"]
        var n = 0
        while keep.firstMatch.exists && keep.firstMatch.isHittable && n < 2 { keep.firstMatch.tap(); n += 1; sleep(1) }
        sleep(3); keepState("keeping")
        let progress = app.staticTexts["keep-progress"]
        var quiet = 0
        for _ in 0..<120 { quiet = progress.exists ? 0 : quiet + 1; if quiet >= 6 { break }; sleep(1) }
        look("kept", map: false); keepState("kept")
        let remove = app.buttons["Remove"]
        n = 0
        while remove.firstMatch.exists && remove.firstMatch.isHittable && n < 2 { remove.firstMatch.tap(); n += 1; sleep(2) }
        sleep(2); look("removed", map: false); keepState("removed")
        let about = app.buttons["About Artificial Minds"].firstMatch
        if about.exists { about.tap(); sleep(6); barState("about"); back(); note("about-back", "Settings shown: \(app.buttons["Done"].exists)") }
        if !app.buttons["Done"].exists { app.buttons["Settings"].firstMatch.tap(); sleep(2) }
        let pp = button(containing: "Privacy")
        if pp.exists && pp.isHittable { pp.tap(); sleep(6); back(); note("privacy-back", "Settings shown: \(app.buttons["Done"].exists)") }
        if app.buttons["Done"].exists { app.buttons["Done"].firstMatch.tap(); sleep(1) }
        app.terminate()
        launch(["-uiTestingRestore"])
        goTab("Latest"); sleep(1); swipes(app, up: true, n: 3, v: .default); sleep(1); look("restore-latest-before", map: false)
        app.terminate(); launch(["-uiTestingRestore"]); sleep(2); look("restore-latest-after", map: false)
        goTab("Gallery"); sleep(2)
        let cells = app.scrollViews.firstMatch.buttons.allElementsBoundByIndex.prefix(40).filter { $0.exists && $0.isHittable && $0.frame.height > 60 && $0.identifier != "gallery-today" }
        if cells.count > 3 { cells[3].tap(); sleep(3); note("restore-viewer-before", pictureIds()) }
        app.terminate(); launch(["-uiTestingRestore"]); sleep(2); note("restore-viewer-after", "viewer open: \(viewerOpen)\n" + pictureIds()); look("restore-viewer-after", map: false)
        closeViewer()
        if openFromLatestTop("Folding a Protein") { waitShown(); swipes(web, up: true, n: 5, v: .default); sleep(1); look("restore-reader-before", map: false) }
        app.terminate(); launch(["-uiTestingRestore"]); sleep(3); look("restore-reader-after", map: false)
        let cont = button(containing: "Continue reading")
        if cont.exists && cont.isHittable { cont.tap(); waitShown(20); sleep(1); look("restore-continue-reading", map: false) }
    }

    // MARK: M the accessibility audit (B-27, A12, A26)

    func testM1Audit() {
        launch()
        audit("home"); goTab("Latest"); sleep(2); audit("latest"); goTab("Experiments"); sleep(2); audit("experiments")
        goTab("Gallery"); sleep(2); audit("gallery")
        let today = app.buttons["gallery-today"].firstMatch
        if today.exists { today.tap(); sleep(3); audit("viewer"); closeViewer() }
        app.buttons["Settings"].firstMatch.tap(); sleep(2); audit("settings"); if app.buttons["Done"].exists { app.buttons["Done"].firstMatch.tap(); sleep(1) }
        app.buttons["Search"].firstMatch.tap(); sleep(2)
        if app.textFields["search-field"].exists { app.textFields["search-field"].typeText("toddler"); sleep(2); audit("search") }
        key(.escape); sleep(1); if app.buttons["Done"].exists { app.buttons["Done"].firstMatch.tap(); sleep(1) }
        if app.textFields["search-field"].exists { app.swipeDown(velocity: .fast); sleep(1) }
        if openFromLatestTop("Your Order Is on the Truck") { waitShown(); if !contentsIsOpen("Context window") { tapContents() }; audit("reader-contents"); back() }
    }

    // MARK: N lists and bars: B-10, B-29, B-14, A01, A04, R2-B-04, B-12, B-28

    func homeCard(_ n: Int) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", "\(n). ")).firstMatch
    }

    func testN1Lists() {
        launch()
        for (o, ori) in ([("P", .portrait), ("L", .landscapeLeft)] as [(String, UIDeviceOrientation)]) {
            rotate(ori)
            goTab("Home"); sleep(2); look("\(o)-home", map: o == "L")
            goTab("Latest"); sleep(2); look("\(o)-latest")
            goTab("Experiments"); sleep(2); look("\(o)-experiments", map: o == "L")
            goTab("Gallery"); sleep(2); look("\(o)-gallery", ocr: false)
        }
        rotate(.portrait)
        goTab("Home"); sleep(2)
        let c5 = homeCard(5)
        if c5.exists && c5.isHittable { c5.tap(); sleep(2); look("card5", map: false) }
        rotate(.landscapeLeft); look("card5-L", map: false); rotate(.portrait); look("card5-P", map: false)
        let c3 = homeCard(3)
        if c3.exists && c3.isHittable { c3.tap(); usleep(300_000); look("card3-0.3s", ocr: true, map: false); sleep(2); look("card3-2.5s", map: false) }
        let read = app.buttons["Read"].firstMatch
        if read.exists {
            let f = read.frame
            app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: f.midX, dy: f.minY - 60)).tap()
            sleep(3); barState("card-text-tapped")
            if has("Back") { back() }
            if has("Close") { closeCover() }
        }
        goTab("Experiments"); sleep(1)
        if findAndTap("The Mirror Search", swipes: 4) { sleep(5); look("bar-experiment-mirror", map: false); topButtons("bar-experiment"); if has("Close") { closeCover() } }
        if openFromLatestTop("Who Learns Faster") { waitShown(); web.swipeUp(velocity: .slow); web.swipeDown(velocity: .slow); sleep(1); topButtons("bar-reader"); back() }
    }

    // MARK: P the five experiments opened (B-23 timing), B-13 layout of the Mirror Search on the 13-inch

    func testP1ExperimentsOpen() {
        launch()
        rotate(.landscapeLeft)
        for n in ["The Mirror Search", "Human or Machine", "The Grammar Trap", "The Stitched Movie", "Where the Light Begins"] {
            goTab("Experiments"); sleep(1)
            if findAndTap(n, swipes: 4) {
                let tag = String(n.replacingOccurrences(of: " ", with: "").prefix(10))
                usleep(500_000); look("\(tag)-0.5s", ocr: false); sleep(1); look("\(tag)-1.5s", ocr: false); sleep(2); look("\(tag)-3.5s", ocr: n == "The Mirror Search")
                if has("Close") { closeCover() }
            }
        }
        rotate(.portrait)
        goTab("Experiments"); sleep(1)
        if findAndTap("The Mirror Search", swipes: 4) { sleep(5); look("mirror-P"); if has("Close") { closeCover() } }
    }

    // MARK: S share sheets timed by what the screen shows (B-05, R2-C-07, R2-B-05, R2-B-02, R2-C-08)

    func shareTimed(_ tag: String, _ button: XCUIElement) {
        guard button.exists && button.isHittable else { note("\(tag)-no-share", "no Share button"); return }
        let start = Date()
        button.tap()
        for t in [0.5, 1.0, 2.0, 3.0, 6.0] {
            let d = t - Date().timeIntervalSince(start)
            if d > 0 { usleep(useconds_t(d * 1_000_000)) }
            look(String(format: "%@-share-%.1fs", tag, Date().timeIntervalSince(start)), map: t == 1.0 || t == 6.0)
        }
        dismissPopover(); sleep(1)
    }

    func testS1Shares() {
        launch()
        if openFromLatestTop("Your Order Is on the Truck") {
            waitShown(); sleep(2)
            shareTimed("truck", app.buttons["Share"].firstMatch)
            back()
        }
        if openFromLatestTop("Artificial Minds and the Law") {
            waitShown(); sleep(2)
            shareTimed("law", app.buttons["Share"].firstMatch)
            back()
        }
        if openExperiment("Human or Machine", tag: "hm", times: [3.0]) {
            sleep(2)
            shareTimed("hm", app.buttons["Share"].firstMatch)
            if has("Close") { closeCover() }
        }
        goTab("Gallery"); sleep(2)
        let today = app.buttons["gallery-today"].firstMatch
        if today.exists {
            today.tap(); sleep(3)
            let more = app.buttons["More"].firstMatch
            if more.exists && more.isHittable {
                more.tap(); sleep(1); look("viewer-more", map: false)
                shareTimed("viewer", app.buttons["Share"].firstMatch)
            }
            closeViewer()
        }
    }

    // MARK: W the widget as the app draws it (R2-C-12, in-app preview only)

    func testW1Widget() {
        launch(["-uiTestingWidgets"], wait: false)
        sleep(6)
        look("widget")
        let b = app.staticTexts["widget-bundle-only"].firstMatch
        note("widget-bundle-only", b.exists ? b.label : "no label")
    }

    // MARK: R reader landings: the Feel essay from Latest (C-19, R2-a-09), the law essay's end link (R2-a-11, R2-a-07)

    func testR1Landings() {
        launch()
        for i in 1...3 {
            guard openFromLatestTop("Can Artificial Minds Feel") else { break }
            let start = Date()
            for t in [0.8, 1.5, 3.5, 6.0] {
                let d = t - Date().timeIntervalSince(start)
                if d > 0 { usleep(useconds_t(d * 1_000_000)) }
                look(String(format: "feel-%d-%.1fs", i, Date().timeIntervalSince(start)), ocr: t >= 3.5, map: true)
            }
            note("feel-\(i)-trace", String(traceText().suffix(500)))
            back()
        }
        guard openFromLatestTop("Artificial Minds and the Law") else { return }
        waitShown()
        jump("Conclusion", probe: "Legal person", tag: "law-conclusion", times: [1.0])
        if contentsIsOpen("Legal person") && !isPro { tapContents() }
        let link = pageLink("Search Me")
        var k = 0
        while !onScreen(link) && k < 14 { web.swipeUp(velocity: .slow); k += 1 }
        look("law-end-link", map: false)
        if onScreen(link) {
            let lab = link.label
            let start = Date()
            tapCenter(link)
            var shownAt = -1.0
            for t in [1.0, 3.0, 8.0, 15.0, 25.0] {
                let d = t - Date().timeIntervalSince(start)
                if d > 0 { usleep(useconds_t(d * 1_000_000)) }
                if shownAt < 0 && traceText().contains("Can Artificial Minds Feel") && traceShown.exists { shownAt = Date().timeIntervalSince(start) }
                look(String(format: "law-to-feel-%.1fs", Date().timeIntervalSince(start)), ocr: true, map: t <= 3.0)
            }
            note("law-to-feel", "tapped '\(lab)'; shown seen at \(shownAt) s\n" + String(traceText().suffix(900)))
        } else { note("law-end-link", "no Search Me link on screen") }
    }

    // MARK: A3 AX5 Settings (R2-a-10) and search at AX5 count (A29)

    func testA3Ax5Settings() {
        launch(["-UIPreferredContentSizeCategoryName", ax5])
        let settings = app.buttons["Settings"].firstMatch
        if settings.waitForExistence(timeout: 5) && settings.isHittable {
            settings.tap(); sleep(2); look("ax5-settings", map: false)
            for i in 1...3 { app.swipeUp(); sleep(1); look("ax5-settings-\(i)", map: false) }
        } else { note("ax5-settings", "Settings not reachable") }
    }

    // MARK: G3 the canon pop-up and an edge swipe; M2 the audit of the other screens

    func testG3CanonSwipe() {
        launch()
        guard openFromLatestTop("The AI-Future Canon") else { return }
        waitShown()
        if openBook("Exhalation", "sw") {
            let w = app.windows.firstMatch
            w.coordinate(withNormalizedOffset: CGVector(dx: 0.003, dy: 0.5)).press(forDuration: 0.05, thenDragTo: w.coordinate(withNormalizedOffset: CGVector(dx: 0.85, dy: 0.5)))
            sleep(2); modalState("sw-edge-swipe"); look("sw-edge-swipe", map: false)
        }
    }

    func testM2AuditRest() {
        launch()
        goTab("Gallery"); sleep(2); audit("gallery")
        let today = app.buttons["gallery-today"].firstMatch
        if today.exists { today.tap(); sleep(3); audit("viewer"); closeViewer() }
        app.buttons["Settings"].firstMatch.tap(); sleep(2); audit("settings"); if app.buttons["Done"].exists { app.buttons["Done"].firstMatch.tap(); sleep(1) }
        app.buttons["Search"].firstMatch.tap(); sleep(2)
        if app.textFields["search-field"].exists { app.textFields["search-field"].typeText("toddler"); sleep(2); audit("search") }
    }
}
