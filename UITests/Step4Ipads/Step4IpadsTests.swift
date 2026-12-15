import XCTest

/// Step 4, tester "ipads": the final blind recheck on the iPad mini and the 13-inch iPad. One xcodebuild per test
/// (see .github/workflows/step4-ipads.yml); each test records what it sees and never fails on a finding.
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
        shot("prefs-fullscreen")
        prefs.terminate()
    }

    // MARK: A1 (mini) H5-B16, B-16, B-17, R2-B-07, A28, A29, R2-a-10, R2-C-04: the tab bar and words at large text,
    // beside the system's own tab view at the same sizes (the app's -uiTestingPlainTabs switch).

    func tabBarNote(_ step: String) {
        var s: [String] = ["tabBars: \(app.tabBars.count)"]
        for b in app.tabBars.allElementsBoundByIndex.prefix(2) { s.append(b.debugDescription) }
        for n in ["Home", "Latest", "Gallery", "Experiments", "More"] {
            let q = app.buttons.matching(NSPredicate(format: "label == %@", n))
            s.append("\(n): \(q.count) " + q.allElementsBoundByIndex.prefix(3).map { "\($0.frame) hit=\($0.isHittable)" }.joined(separator: "; "))
        }
        note(step + "-tabs", s.joined(separator: "\n"))
    }

    func testA1TabsLargeText() {
        launch(["-uiTestingPlainTabs"], wait: false)
        sleep(6)
        shot("default-plain-P"); tabBarNote("default-plain-P")
        app.terminate()
        for (cat, tag) in [(xxxl, "xxxl"), (ax3, "ax3")] {
            launch(["-uiTestingPlainTabs", "-UIPreferredContentSizeCategoryName", cat], wait: false)
            sleep(6)
            shot("\(tag)-plain-P"); tabBarNote("\(tag)-plain-P"); topButtons("\(tag)-plain-P")
            rotate(.landscapeLeft); shot("\(tag)-plain-L"); tabBarNote("\(tag)-plain-L")
            rotate(.portrait)
            app.terminate()
            launch(["-UIPreferredContentSizeCategoryName", cat])
            sleep(2)
            shot("\(tag)-app-home-P"); tabBarNote("\(tag)-app-P"); topButtons("\(tag)-app-P")
            rotate(.landscapeLeft); shot("\(tag)-app-home-L"); tabBarNote("\(tag)-app-L")
            rotate(.portrait)
            if tag == "ax3" {
                // B-17, R2-C-04: the Contents column's words and wrapped rows at AX3
                if openFromLatestTop("Your Order Is on the Truck") {
                    waitShown()
                    if !contentsIsOpen("Context window") { tapContents() }
                    shot("ax3-truck-contents")
                    rotate(.landscapeLeft); shot("ax3-truck-contents-L"); rotate(.portrait)
                    back()
                }
            } else {
                // B-02 at XXXL: closing Contents after a jump keeps the place?
                if openFromLatestTop("Your Order Is on the Truck") {
                    waitShown()
                    jump("Knowledge graph", probe: "Context window", tag: "xxxl-kg")
                    note("xxxl-kg-before-close", frameOf("Knowledge graph"))
                    tapContents(); sleep(1); shot("xxxl-kg-contents-closed")
                    note("xxxl-kg-after-close", "open=\(contentsIsOpen("Context window")) " + frameOf("Knowledge graph"))
                    tapContents(); sleep(1); shot("xxxl-kg-contents-reopened")
                    back()
                }
            }
            app.terminate()
        }
        // AX5, the largest: Home's intro (A28), search count and Clear (A29), Settings words (R2-a-10), Contents rows
        launch(["-UIPreferredContentSizeCategoryName", ax5])
        sleep(2)
        shot("ax5-home-P"); tabBarNote("ax5-app-P")
        app.swipeUp(); sleep(1); shot("ax5-home-P-scrolled")
        let search = app.buttons["Search"].firstMatch
        if search.exists && search.isHittable {
            search.tap(); sleep(2)
            let field = app.textFields["search-field"]
            if field.exists { field.typeText("toddler"); sleep(2); shot("ax5-search-toddler")
                field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 8) + "qqqzz"); sleep(2); shot("ax5-search-zero") }
            key(.escape); sleep(1)
            if app.buttons["Done"].exists { app.buttons["Done"].firstMatch.tap(); sleep(1) }
            if field.exists { app.swipeDown(velocity: .fast); sleep(1) }
        }
        let settings = app.buttons["Settings"].firstMatch
        if settings.exists && settings.isHittable {
            settings.tap(); sleep(2); shot("ax5-settings")
            app.swipeUp(); sleep(1); shot("ax5-settings-scrolled")
            if app.buttons["Done"].exists { app.buttons["Done"].firstMatch.tap(); sleep(1) }
        }
        if openFromLatestTop("Your Order Is on the Truck") {
            waitShown()
            if !contentsIsOpen("Context window") { tapContents() }
            shot("ax5-truck-contents")
            back()
        }
    }

    // MARK: B1 the viewer: B-07 keys and Escape, B-08 zoom, R2-B-02 share, R2-C-01 keyboard with More, pull down

    func pictureIds() -> String {
        let p = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'viewer-picture-'"))
        var out: [String] = []
        for i in 0..<min(p.count, 4) { let e = p.element(boundBy: i); if e.exists { out.append("\(e.identifier) \(e.frame)") } }
        let st = app.descendants(matching: .any)["viewer-status"].firstMatch
        out.append("status: " + (st.exists ? st.label : "none"))
        return out.joined(separator: "\n")
    }

    var viewerOpen: Bool { app.descendants(matching: .any)["viewer-close"].exists }

    func testB1Viewer() {
        launch()
        goTab("Gallery"); sleep(3)
        app.swipeUp(velocity: .slow); sleep(1)
        let cells = app.scrollViews.firstMatch.buttons.allElementsBoundByIndex.filter { $0.exists && $0.isHittable && $0.frame.height > 60 && $0.identifier != "gallery-today" }
        guard let first = cells.first else { shot("no-cells"); return }
        first.tap(); sleep(3)
        shot("open"); note("open", pictureIds())
        key(.rightArrow); sleep(2); shot("key-right"); note("key-right", pictureIds())
        key(.leftArrow); sleep(2); shot("key-left"); note("key-left", pictureIds())
        let img = app.images.firstMatch
        if img.exists {
            img.doubleTap(); sleep(2); shot("double-tap")
            img.doubleTap(); sleep(1)
            img.pinch(withScale: 2.5, velocity: 2); sleep(2); shot("pinch")
            img.pinch(withScale: 0.4, velocity: -2); sleep(1)
        }
        let more = app.buttons["More"].firstMatch
        if more.exists && more.isHittable {
            more.tap(); sleep(1); shot("more"); note("more", "keyboards: \(app.keyboards.count)\n" + pictureIds())
            let sh = app.buttons["Share"].firstMatch
            if sh.exists && sh.isHittable {
                sh.tap(); burst("share", [1.0, 3.0, 6.0]); buttonList("share")
                dismissPopover(); sleep(1); shot("share-dismissed")
            } else { dismissPopover() }
        }
        key(.escape); sleep(2); shot("esc"); note("esc", "viewer open after Escape: \(viewerOpen)")
        if viewerOpen {
            app.swipeDown(velocity: .fast); sleep(2); shot("pull-down"); note("pull-down", "viewer open after pull down: \(viewerOpen)")
        }
        if viewerOpen { app.descendants(matching: .any)["viewer-close"].firstMatch.tap(); sleep(2) }
        shot("after-close")
    }

    // MARK: C1, C2 (mini) NT-experiments: Human or Machine? and The Grammar Trap to their end, with B-23, B-14,
    // R2-B-01 (the essay line and the end link), R2-B-05 (Share)

    func openExperiment(_ n: String, tag: String) -> Bool {
        goTab("Experiments"); sleep(1)
        for _ in 0..<3 { app.swipeDown(velocity: .fast) }
        guard findAndTap(n, swipes: 6) else { return false }
        burst("\(tag)-open", [1.0, 3.0, 8.0])
        barState("\(tag)-open")
        return true
    }

    func webButtons(_ p: NSPredicate) -> XCUIElementQuery { web.buttons.matching(p) }

    func tally() -> String {
        let t = web.staticTexts.matching(NSPredicate(format: "label CONTAINS 'chosen'")).firstMatch
        return t.exists ? t.label : "no tally"
    }

    func testC1HumanOrMachine() {
        launch()
        guard openExperiment("Human or Machine", tag: "hm") else { return }
        topButtons("hm-bar")
        // the line at the top: "Can artificial minds feel? Search me." (R2-B-01)
        let top = web.links.matching(NSPredicate(format: "label CONTAINS[c] 'search me'")).firstMatch
        if top.exists { note("hm-top-line", "'\(top.label)' \(top.frame) hit=\(top.isHittable)") }
        var log: [String] = []
        let humans = webButtons(NSPredicate(format: "label == 'Human'"))
        let machines = webButtons(NSPredicate(format: "label == 'Machine'"))
        log.append("Human buttons: \(humans.count), Machine buttons: \(machines.count)")
        for i in 0..<10 {
            let q = (i % 3 == 0) ? machines : humans
            guard i < q.count else { log.append("\(i): no button"); continue }
            let b = q.element(boundBy: i)
            if scrollIntoView(b) {
                tapCenter(b); usleep(800_000)
                log.append("\(i + 1): \(i % 3 == 0 ? "Machine" : "Human") at \(b.frame) -> \(tally())")
                if i == 0 || i == 4 || i == 9 { shot("hm-answer-\(i + 1)") }
            } else { log.append("\(i + 1): not scrolled into view") }
        }
        note("hm-answers", log.joined(separator: "\n"))
        let reveal = webButtons(NSPredicate(format: "label BEGINSWITH 'Reveal'")).firstMatch
        if scrollIntoView(reveal) { note("hm-reveal", "'\(reveal.label)'"); tapCenter(reveal); sleep(2) }
        shot("hm-after-reveal")
        let score = web.staticTexts.matching(NSPredicate(format: "label CONTAINS 'Your score' OR label CONTAINS 'of 10'")).firstMatch
        note("hm-score", score.exists ? score.label : "no score text")
        swipes(web, up: true, n: 2, v: .slow); sleep(1); shot("hm-score-below")
        // the end link: "Back to the essay, at the experiments"
        let end = web.links.matching(NSPredicate(format: "label CONTAINS[c] 'back to the essay'")).firstMatch
        var tries = 0
        while !(end.exists && end.isHittable) && tries < 25 { web.swipeUp(velocity: .fast); tries += 1 }
        shot("hm-end")
        if end.exists {
            let start = Date()
            tapCenter(end)
            let backB = app.buttons["Back"].firstMatch
            let got = backB.waitForExistence(timeout: 12)
            note("hm-end-link", String(format: "Back after %.1f s: %@", Date().timeIntervalSince(start), got ? "yes" : "no"))
            burst("hm-end-link", [0.5, 3.0])
            barState("hm-end-link")
            if has("Back") { back() }
        } else { note("hm-end-link", "end link not found") }
        if has("Close") { closeCover() }
        // R2-B-01 again: the top line, from a fresh open; R2-B-05: Share
        guard openExperiment("Human or Machine", tag: "hm2") else { return }
        if top.exists {
            let start = Date()
            tapCenter(top)
            let got = app.buttons["Back"].firstMatch.waitForExistence(timeout: 10)
            note("hm-top-line-tap", String(format: "Back after %.1f s: %@", Date().timeIntervalSince(start), got ? "yes" : "no"))
            burst("hm-top-line", [0.5, 3.0])
            if has("Back") { back() }
        }
        if !has("Close") { _ = openExperiment("Human or Machine", tag: "hm3") }
        let sh = app.buttons["Share"].firstMatch
        if sh.exists && sh.isHittable { sh.tap(); burst("hm-share", [1.0, 3.0, 6.0]); key(.escape); sleep(1); shot("hm-share-esc"); dismissPopover() }
        key(.escape); sleep(2); shot("hm-esc"); note("hm-esc", "Close after Escape: \(has("Close"))")
        if has("Close") { closeCover() }
    }

    func testC2GrammarTrap() {
        launch()
        guard openExperiment("The Grammar Trap", tag: "gt") else { return }
        var log: [String] = []
        let lift = webButtons(NSPredicate(format: "label BEGINSWITH 'Lift the subject'"))
        for i in 0..<6 {
            let n = lift.count
            var target: XCUIElement? = nil
            for k in 0..<min(n, 8) { let e = lift.element(boundBy: k); if e.exists && e.frame.height > 0 { target = e; break } }
            guard let t = target else { log.append("\(i + 1): no red word left (\(n))"); break }
            let lab = t.label
            if scrollIntoView(t) {
                tapCenter(t); sleep(2)
                log.append("\(i + 1): tapped '\(lab)' -> red words left: \(lift.count)")
                shot("gt-lift-\(i + 1)")
            } else { log.append("\(i + 1): '\(lab)' not in view"); break }
        }
        let summary = web.staticTexts.matching(NSPredicate(format: "label CONTAINS 'Four subjects, lifted'")).firstMatch
        log.append("summary shown: \(summary.exists)")
        note("gt-lifts", log.joined(separator: "\n"))
        let put = webButtons(NSPredicate(format: "label == 'Put them back'")).firstMatch
        if scrollIntoView(put) { shot("gt-summary"); tapCenter(put); sleep(2); shot("gt-put-back")
            note("gt-put-back", "red words after Put them back: \(lift.count); summary shown: \(summary.exists)") }
        swipes(web, up: true, n: 4, v: .default); sleep(1); shot("gt-mid")
        let end = web.links.matching(NSPredicate(format: "label CONTAINS[c] 'back to the essay'")).firstMatch
        var tries = 0
        while !(end.exists && end.isHittable) && tries < 25 { web.swipeUp(velocity: .fast); tries += 1 }
        shot("gt-end")
        if end.exists {
            let start = Date()
            tapCenter(end)
            let got = app.buttons["Back"].firstMatch.waitForExistence(timeout: 12)
            note("gt-end-link", String(format: "Back after %.1f s: %@", Date().timeIntervalSince(start), got ? "yes" : "no"))
            burst("gt-end-link", [0.5, 3.0])
            if has("Back") { back() }
        }
        if has("Close") { closeCover() }
        shot("gt-closed")
    }

    // MARK: D1 (mini) NT-network-ipad, C-02, C-04, C-06, C-07, C-08, C-09, R2-C-02, and Try again counted

    func waitText(_ t: String, _ s: TimeInterval) -> Bool {
        app.staticTexts[t].firstMatch.waitForExistence(timeout: s)
    }

    func testD1Network() {
        // 1. every request fails
        launch(["-uiTestingNetFail"])
        sleep(3); shot("fail-home")
        if openFromLatestTop("How Attention Works") {
            let start = Date()
            let failed = waitText("This did not load.", 25)
            note("fail-reader", String(format: "failure line after %.1f s: %@", Date().timeIntervalSince(start), failed ? "yes" : "no"))
            shot("fail-reader"); barState("fail-reader")
            let again = app.buttons["Try again"].firstMatch
            if again.exists && again.isHittable { again.tap(); burst("fail-reader-try-again", [0.5, 3.0, 15.0]) }
            back()
        }
        if openExperiment("Human or Machine", tag: "fail-exp") {
            _ = waitText("This did not load.", 20); shot("fail-exp-20s")
            let again = app.buttons["Try again"].firstMatch
            if again.exists && again.isHittable { again.tap(); burst("fail-exp-try-again", [0.5, 3.0]) }
            if has("Close") { closeCover() }
        }
        goTab("Gallery"); sleep(2)
        let today = app.buttons["gallery-today"].firstMatch
        if today.exists { today.tap(); sleep(3); shot("fail-viewer"); if viewerOpen { app.descendants(matching: .any)["viewer-close"].firstMatch.tap(); sleep(2) } }
        app.terminate()

        // 2. every file slow, with the dry-run count on: does the reader show the page when it arrives? Try again counts?
        launch(["-uiTestingNetSlow", "-flag.countVisits", "YES"])
        sleep(3)
        if openFromLatestTop("How Attention Works") {
            burst("slow-reader", [2.0, 8.0, 16.0, 26.0])
            note("slow-reader-trace", String(traceText().suffix(900)))
            countNote("slow-reader")
            let again = app.buttons["Try again"].firstMatch
            if again.exists && again.isHittable {
                again.tap(); burst("slow-reader-try-again", [2.0, 12.0, 25.0])
                note("slow-reader-try-again-trace", String(traceText().suffix(900)))
                countNote("slow-reader-try-again")
            }
            back()
        }
        if openExperiment("The Grammar Trap", tag: "slow-exp") {
            burst("slow-exp-more", [14.0, 24.0])
            countNote("slow-exp")
            if has("Close") { closeCover() }
        }
        app.terminate()

        // 3. no connection at all
        launch(["-uiTestingOffline"])
        sleep(4); shot("offline-home")
        goTab("Latest"); sleep(2); shot("offline-latest")
        goTab("Gallery"); sleep(3); shot("offline-gallery")
        if today.exists { today.tap(); sleep(3); shot("offline-viewer"); key(.rightArrow); sleep(2); shot("offline-viewer-next")
            if viewerOpen { app.descendants(matching: .any)["viewer-close"].firstMatch.tap(); sleep(2) } }
        if openFromLatestTop("Who Killed Aldous Finch") {
            sleep(3)
            if app.alerts.firstMatch.exists { shot("offline-alert"); note("offline-alert", app.alerts.firstMatch.label); app.alerts.firstMatch.buttons.firstMatch.tap(); sleep(1) }
            else { waitShown(20); shot("offline-reader") ; back() }
        }
        app.terminate()

        // 4. the site does not answer while the system says the network is there (C-08)
        launch(["-uiTestingSiteDown"])
        sleep(5); shot("sitedown-home")
        goTab("Latest"); sleep(2); shot("sitedown-latest")
        goTab("Gallery"); sleep(3); shot("sitedown-gallery")
        if openFromLatestTop("A Likely Story") { waitShown(25); shot("sitedown-reader"); back() }
        app.terminate()

        // 5. a first visit with no connection (C-04)
        launch(["-uiTestingFirstLaunch", "-uiTestingFreshFolder", "-uiTestingSiteDown"], wait: false)
        sleep(8); shot("first-visit-sitedown"); buttonList("first-visit-sitedown")
        let again5 = app.buttons["Try again"].firstMatch
        if again5.exists && again5.isHittable { again5.tap(); burst("first-visit-try-again", [0.3, 2.0, 8.0]) }
        app.terminate()
        launch(["-uiTestingFirstLaunch", "-uiTestingFreshFolder", "-uiTestingOffline"], wait: false)
        sleep(8); shot("first-visit-offline")
    }

    // MARK: E1 NEW-counter: nothing sent by default; Send a message stays in the app; one count per page view

    func testE1Counter() {
        // 1. the default simulator build
        launch()
        sleep(4); countNote("default-home")
        let settings = app.buttons["Settings"].firstMatch
        if settings.exists { settings.tap(); sleep(2) }
        let msg = app.buttons["Send a message"].firstMatch
        if msg.waitForExistence(timeout: 5) {
            if !msg.isHittable { app.swipeUp(); sleep(1) }
            msg.tap(); sleep(3)
            let safari = XCUIApplication(bundleIdentifier: "com.apple.mobilesafari")
            shot("send-a-message")
            let tr = app.staticTexts["settings-trace"].firstMatch
            note("send-a-message", "app state: \(app.state.rawValue) (4 = foreground); Safari state: \(safari.state.rawValue)\nsettings-trace: " + (tr.exists ? tr.label : "none"))
        } else { note("send-a-message", "no Send a message row") }
        let about = app.buttons["About Artificial Minds"].firstMatch
        if !about.exists, settings.exists { settings.tap(); sleep(2) }
        if about.exists { about.tap(); waitShown(30); sleep(3); countNote("default-about"); note("default-about-trace", String(traceText().suffix(800))); back() }
        app.terminate()

        // 2. the dry run
        launch(["-flag.countVisits", "YES"])
        sleep(8); countNote("dry-home-8s")
        if openFromLatestTop("Artificial Minds and the Law") {
            waitForCounts(1); sleep(4); countNote("dry-law"); shot("dry-law")
            jump("The arguments", probe: "Legal person", tag: "dry-law-jump"); sleep(3); countNote("dry-law-jump")
            // reader text size Larger (does the page reload?)
            let more = app.buttons["More"].firstMatch
            if more.exists && more.isHittable { more.tap(); sleep(1)
                let larger = app.buttons["Larger"].firstMatch
                if larger.exists && larger.isHittable { larger.tap(); sleep(3) } else { dismissPopover() }
                countNote("dry-law-larger") }
            // the companion line at the top, to the Feel essay
            let comp = web.links.matching(NSPredicate(format: "label CONTAINS %@", "A companion to")).firstMatch
            if scrollIntoView(comp) {
                tapCenter(comp); waitForCounts(2); sleep(4); countNote("dry-feel"); shot("dry-feel")
                let card = web.links.matching(NSPredicate(format: "label CONTAINS %@", "Mirror Search")).firstMatch
                if scrollIntoView(card) {
                    tapCenter(card); waitForCounts(3); sleep(3); countNote("dry-mirror")
                    if has("Close") { closeCover(); sleep(2) }
                    countNote("dry-mirror-closed")
                }
                if has("Back") { back(); sleep(2) }
                countNote("dry-back-to-law")
            } else { note("dry-companion", "companion link not found") }
            if has("Back") { back(); sleep(2) }
            countNote("dry-left-reader")
        }
        // the same essay again from Latest: a new view
        if openFromLatestTop("Artificial Minds and the Law") { sleep(6); countNote("dry-law-again"); back() }
        // an experiment from the Experiments tab, then its top line to the essay
        if openExperiment("The Grammar Trap", tag: "dry-gt") {
            sleep(3); countNote("dry-gt")
            let top = web.links.matching(NSPredicate(format: "label CONTAINS[c] 'search me'")).firstMatch
            if top.exists { tapCenter(top); sleep(6); countNote("dry-gt-top-line"); if has("Back") { back() } }
            if has("Close") { closeCover() }
        }
        // a search landing
        let search = app.buttons["Search"].firstMatch
        if search.exists && search.isHittable {
            search.tap(); sleep(2)
            let field = app.textFields["search-field"]
            if field.exists { field.typeText("Kalamang"); sleep(2)
                let r = app.buttons.matching(identifier: "search-row").firstMatch
                if r.exists { r.tap(); sleep(7); countNote("dry-search-landing"); if has("Back") { back() } } }
            key(.escape); sleep(1)
            if app.buttons["Done"].exists { app.buttons["Done"].firstMatch.tap(); sleep(1) }
        }
        // About from Settings
        if settings.exists && settings.isHittable { settings.tap(); sleep(2)
            if about.exists { about.tap(); sleep(7); countNote("dry-about"); back() } }
        // the gallery viewer (no page)
        goTab("Gallery"); sleep(2)
        let today = app.buttons["gallery-today"].firstMatch
        if today.exists { today.tap(); sleep(3); countNote("dry-viewer"); if viewerOpen { app.descendants(matching: .any)["viewer-close"].firstMatch.tap(); sleep(1) } }
        // background and back in the reader
        if openFromLatestTop("A Likely Story") {
            sleep(6); countNote("dry-likely")
            XCUIDevice.shared.press(.home); sleep(20); app.activate(); sleep(4); countNote("dry-likely-after-background")
            back()
        }
        app.terminate()

        // 3. the page process killed once in the reader (a reload)
        launch(["-flag.countVisits", "YES", "-uiTestingKillWebOnce"])
        sleep(3)
        if openFromLatestTop("Folding a Protein") { sleep(15); shot("dry-killweb"); countNote("dry-killweb"); note("dry-killweb-trace", String(traceText().suffix(900))) }
    }

    // MARK: F1 (pro13) fresh eyes without -uiTesting: the intro, Home moving, reader, viewer, experiment, relaunch

    func testF1Live() {
        app.launchArguments = []
        app.launch()
        burst("live-launch", [0.5, 1.5, 3.0, 6.0])
        let intro = app.buttons["intro-close"].firstMatch
        if intro.exists { shot("live-intro"); if intro.isHittable { intro.tap(); sleep(2) } }
        burst("live-home", [0.5, 3.0, 8.0])
        rotate(.landscapeLeft); burst("live-home-L", [1.0, 5.0])
        let card = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", "3. ")).firstMatch
        if card.exists && card.isHittable { card.tap(); burst("live-card3", [0.3, 1.0, 3.0]) }
        rotate(.portrait); sleep(1); shot("live-card3-P")
        if openFromLatestTop("Who Killed Aldous Finch") {
            burst("live-reader", [0.2, 0.6, 1.2, 2.5, 5.0])
            swipes(web, up: true, n: 3, v: .slow); sleep(1); shot("live-reader-mid")
            back()
        }
        if openFromLatestTop("Can Artificial Minds Feel") {
            burst("live-feel", [0.3, 1.0, 2.0, 4.0])
            back()
        }
        goTab("Experiments"); sleep(2); shot("live-experiments")
        if findAndTap("Where the Light Begins", swipes: 5) { burst("live-light", [0.5, 1.5, 4.0]); if has("Close") { closeCover() } }
        goTab("Gallery"); sleep(2); shot("live-gallery")
        let today = app.buttons["gallery-today"].firstMatch
        if today.exists { today.tap(); burst("live-viewer", [0.3, 1.5]); app.swipeLeft(); sleep(2); shot("live-viewer-next"); app.swipeDown(velocity: .fast); sleep(2); shot("live-viewer-pulled") }
        goTab("Gallery"); sleep(1); swipes(app, up: true, n: 5, v: .default); sleep(1); shot("live-gallery-scrolled")
        app.terminate(); sleep(1)
        app.launch(); burst("live-relaunch-gallery", [1.0, 4.0])
        if openFromLatestTop("A Likely Story") {
            sleep(4); swipes(web, up: true, n: 4, v: .slow); sleep(1); shot("live-likely-mid")
            app.terminate(); sleep(1)
            app.launch(); burst("live-relaunch-reader", [1.0, 4.0])
        }
        let search = app.buttons["Search"].firstMatch
        if search.exists && search.isHittable { search.tap(); sleep(2); let f = app.textFields["search-field"]; if f.exists { f.typeText("finch"); sleep(2); shot("live-search") } }
    }

    // MARK: G1 (pro13) NEW-canon, NT-canon, C-23: a book card's pop-up with the elders' verdicts, and its way back

    func bookCard(_ title: String) -> XCUIElement {
        web.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", "Open details for \(title)")).firstMatch
    }

    var modalClose: XCUIElement { web.buttons.matching(NSPredicate(format: "label == 'Close'")).firstMatch }

    var modalTitle: XCUIElement { web.staticTexts.matching(NSPredicate(format: "label CONTAINS 'verdicts'")).firstMatch }

    func modalState(_ step: String) {
        note(step + "-modal", "modal Close: \(modalClose.exists) \(modalClose.exists ? "\(modalClose.frame) hit=\(modalClose.isHittable)" : "")\nverdicts heading: \(modalTitle.exists)\nwindow: \(app.windows.firstMatch.frame)")
        barState(step)
    }

    @discardableResult
    func openBook(_ title: String, _ tag: String) -> Bool {
        let c = bookCard(title)
        guard scrollIntoView(c) else { note("\(tag)-no-card", "no card for \(title)"); return false }
        note("\(tag)-card", "'\(c.label)' type=\(c.elementType.rawValue) \(c.frame) hit=\(c.isHittable)")
        shot("\(tag)-before")
        tapCenter(c)
        burst("\(tag)-open", [0.5, 1.5])
        modalState("\(tag)-open")
        return modalClose.exists
    }

    func canonTour(_ tag: String) {
        guard openFromLatestTop("The AI-Future Canon") else { return }
        waitShown()
        shot("\(tag)-top")
        // 1. open, read down to the verdicts, Close
        if openBook("Exhalation", "\(tag)-a") {
            for k in 0..<6 { web.swipeUp(velocity: .slow); sleep(1); if modalTitle.exists && modalTitle.isHittable { break }; if k == 2 { shot("\(tag)-a-reading") } }
            shot("\(tag)-a-verdicts")
            swipes(web, up: true, n: 1, v: .slow); sleep(1); shot("\(tag)-a-verdicts-2")
            let cb = bookCard("Exhalation")
            let cardBefore = cb.exists ? "\(cb.frame)" : "none"
            if modalClose.exists { tapCenter(modalClose); sleep(2) }
            shot("\(tag)-a-closed"); modalState("\(tag)-a-closed")
            let cardAfter = cb.exists ? "\(cb.frame)" : "none"
            note("\(tag)-a-place", "card frame (open details) while open: \(cardBefore); after close: \(cardAfter)")
        }
        // 2. Escape on the iPad keyboard
        if openBook("Exhalation", "\(tag)-b") {
            key(.escape); sleep(2); shot("\(tag)-b-esc"); modalState("\(tag)-b-esc")
            if modalClose.exists && modalClose.isHittable { tapCenter(modalClose); sleep(1) }
        }
        // 3. a second book, rotation with the pop-up open, then the app's Back
        if openBook("The Machine Stops", "\(tag)-c") {
            rotate(.landscapeLeft); shot("\(tag)-c-L"); modalState("\(tag)-c-L")
            rotate(.portrait); shot("\(tag)-c-P")
            if has("Back") { app.buttons["Back"].firstMatch.tap(); sleep(2) }
            shot("\(tag)-c-after-back"); modalState("\(tag)-c-after-back")
        }
        // 4. if still in the Canon (or back in it), an edge swipe with the pop-up open
        if !(web.exists && bookCard("Exhalation").exists) {
            if openFromLatestTop("The AI-Future Canon") { waitShown() }
        }
        if openBook("Player Piano", "\(tag)-d") {
            let w = app.windows.firstMatch
            w.coordinate(withNormalizedOffset: CGVector(dx: 0.003, dy: 0.5)).press(forDuration: 0.05, thenDragTo: w.coordinate(withNormalizedOffset: CGVector(dx: 0.85, dy: 0.5)))
            sleep(2); shot("\(tag)-d-edge-swipe"); modalState("\(tag)-d-edge-swipe")
        }
        if has("Back") { back() }
        shot("\(tag)-end")
    }

    func testG1Canon() {
        launch()
        canonTour("def")
        app.terminate()
        // the portraits with no connection (they must come from the app)
        launch(["-uiTestingOffline"])
        canonTour("off")
    }

    // MARK: H1 NEW-fig9: Figure 9 of the toddler essay, default size and the largest (AX5, then the reader's Larger)

    func fig9(_ tag: String) {
        guard openFromLatestTop("Who Learns Faster") else { return }
        waitShown()
        let take = web.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "A slow loop builds a fast one")).firstMatch
        let cap = web.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Pre-training, the slow outer loop")).firstMatch
        if scrollIntoView(take) {
            // put the figure's heading near the top
            let w = app.windows.firstMatch.frame
            for _ in 0..<4 where take.frame.minY > w.minY + w.height * 0.2 {
                web.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6)).press(forDuration: 0.05, thenDragTo: web.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.4)), withVelocity: .slow, thenHoldForDuration: 0.3)
            }
            shot("\(tag)-fig9-P"); note("\(tag)-fig9-P", "heading \(take.frame); caption \(cap.exists ? "\(cap.frame)" : "none"); window \(w)")
            let imgs = web.images.allElementsBoundByIndex.filter { $0.exists && $0.frame.minY > take.frame.minY && $0.frame.minY < take.frame.maxY + 300 }
            note("\(tag)-fig9-images", imgs.prefix(4).map { "'\($0.label.prefix(60))' \($0.frame)" }.joined(separator: "\n"))
            if cap.exists && cap.frame.maxY > w.maxY - 60 { web.swipeUp(velocity: .slow); sleep(1); shot("\(tag)-fig9-P-caption") }
            web.swipeLeft(); sleep(1); shot("\(tag)-fig9-P-swipe-left")
            rotate(.landscapeLeft)
            if scrollIntoView(take) { shot("\(tag)-fig9-L"); web.swipeUp(velocity: .slow); sleep(1); shot("\(tag)-fig9-L-2") }
            rotate(.portrait)
        } else { note("\(tag)-fig9", "heading not found") }
        back()
    }

    func testH1Fig9() {
        launch()
        fig9("def")
        app.terminate()
        launch(["-UIPreferredContentSizeCategoryName", ax5])
        fig9("ax5")
        // the reader's own Larger, as far as it goes
        if openFromLatestTop("Who Learns Faster") {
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
            note("ax5-larger", "Larger pressed \(n) times")
            back()
            fig9("ax5max")
        }
    }

    // MARK: I1 (pro13) H5-B19 reader keys, B-19 Escape, R2-B-03, B-05 reader Share, Command-F

    func testI1Keys() {
        launch()
        keyChar("f", .command); sleep(2); shot("cmd-f-home"); note("cmd-f-home", "search field: \(app.textFields["search-field"].exists)")
        if app.textFields["search-field"].exists {
            key(.escape); sleep(2); shot("search-esc"); note("search-esc", "search field after Escape: \(app.textFields["search-field"].exists)")
            if app.textFields["search-field"].exists { if app.buttons["Done"].exists { app.buttons["Done"].firstMatch.tap() } else { app.swipeDown(velocity: .fast) }; sleep(1) }
        }
        guard openFromLatestTop("Your Order Is on the Truck") else { return }
        waitShown()
        jump("Context window", probe: "Context window", tag: "ctx")
        if contentsIsOpen("Context window") { tapContents() }
        let probe = "Why the model made up the facts"
        func pos(_ s: String) { shot(s); note(s, "probe: " + frameOf(probe) + "\nbar: Back=\(has("Back"))") }
        pos("keys-start")
        // tap in the page first, so the page has the focus
        web.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap(); sleep(1); pos("after-tap-in-page")
        key(.space); pos("key-space")
        key(.space); pos("key-space-2")
        key(.space, .shift); pos("key-shift-space")
        key(.downArrow); key(.downArrow); key(.downArrow); pos("key-down-x3")
        key(.upArrow); key(.upArrow); pos("key-up-x2")
        key(.pageDown); pos("key-page-down")
        key(.pageUp); pos("key-page-up")
        key(.downArrow, .command); sleep(1); pos("key-cmd-down")
        key(.upArrow, .command); sleep(1); pos("key-cmd-up")
        key(.end); pos("key-end")
        key(.home); pos("key-home")
        key(.tab); pos("key-tab")
        // Escape in the reader
        key(.escape); sleep(2); pos("key-esc-reader")
        if !has("Back") && !has("Contents") { note("esc-left-reader", "the reader closed on Escape"); return }
        // More menu: Escape and Space (R2-B-03)
        let more = app.buttons["More"].firstMatch
        if !(more.exists && more.isHittable) { web.swipeDown(velocity: .slow); sleep(1) }
        if more.exists && more.isHittable {
            more.tap(); sleep(1); shot("more-open")
            key(.escape); sleep(1); shot("more-esc"); note("more-esc", "Larger shown after Escape: \(app.buttons["Larger"].exists)")
            if app.buttons["Larger"].exists { key(.space); sleep(1); shot("more-space"); dismissPopover() }
        }
        // B-05: Share
        let share = app.buttons["Share"].firstMatch
        if !(share.exists && share.isHittable) { web.swipeDown(velocity: .slow); sleep(1) }
        if share.exists && share.isHittable {
            share.tap(); burst("share", [1.0, 3.0, 6.0, 10.0]); buttonList("share")
            key(.escape); sleep(2); shot("share-esc")
            dismissPopover(); shot("share-dismissed")
        }
        back()
        // Escape in Settings and on About
        let settings = app.buttons["Settings"].firstMatch
        if settings.exists && settings.isHittable {
            settings.tap(); sleep(2); key(.escape); sleep(2); shot("settings-esc"); note("settings-esc", "Done still shown: \(app.buttons["Done"].exists)")
            if app.buttons["Done"].exists { app.buttons["Done"].firstMatch.tap(); sleep(1) }
        }
        // an experiment: Escape
        _ = findExperimentAndEsc()
    }

    func findExperimentAndEsc() -> Bool {
        goTab("Experiments"); sleep(1)
        guard findAndTap("The Mirror Search", swipes: 5) else { return false }
        sleep(5); key(.escape); sleep(2); shot("experiment-esc"); note("experiment-esc", "Close after Escape: \(has("Close"))")
        if has("Close") { closeCover() }
        return true
    }

    // MARK: J1 the longest essay's Contents: B-02, R2-B-06, B-01, and the edge swipe back (R2-a-12, R2-C-11)

    func testJ1Contents() {
        launch()
        guard openFromLatestTop("Your Order Is on the Truck") else { return }
        waitShown()
        shot("top"); note("contents-at-start", "open=\(contentsIsOpen("Context window"))")
        if !contentsIsOpen("Context window") { tapContents() }
        jump("Evaluation", probe: "Context window", tag: "jump-evaluation", times: [0.3, 1.0, 2.0, 4.0])
        jump("The final reply", probe: "Context window", tag: "jump-final", times: [0.3, 1.0, 2.0, 4.0])
        let probe = "The final reply, with a source"
        note("final-before-close", "probe " + frameOf(probe))
        tapContents(); sleep(1); shot("final-contents-closed"); note("final-closed", "open=\(contentsIsOpen("Context window")) probe " + frameOf(probe))
        tapContents(); sleep(1); shot("final-contents-reopened"); note("final-reopened", "open=\(contentsIsOpen("Context window")) probe " + frameOf(probe))
        rotate(.landscapeLeft); sleep(1); shot("final-L"); note("final-L", "probe " + frameOf(probe))
        tapContents(); sleep(1); shot("final-L-toggled"); note("final-L-toggled", "open=\(contentsIsOpen("Context window")) probe " + frameOf(probe))
        tapContents(); sleep(1)
        rotate(.portrait); sleep(1); shot("final-P"); note("final-P", "probe " + frameOf(probe))
        // the appendix's tables
        jump("Appendix", probe: "Context window", tag: "jump-appendix")
        swipes(web, up: true, n: 2, v: .slow); sleep(1); shot("appendix-table")
        // edge swipe from the left edge
        let w = app.windows.firstMatch
        w.coordinate(withNormalizedOffset: CGVector(dx: 0.003, dy: 0.55)).press(forDuration: 0.05, thenDragTo: w.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.55)))
        sleep(2); shot("edge-swipe"); barState("edge-swipe")
        if has("Back") { back() }
        shot("after-back")
        // the law essay's tables at the default size, landscape and portrait
        if openFromLatestTop("Artificial Minds and the Law") {
            waitShown()
            jump("Outside the United States", probe: "Legal person", tag: "law-outside")
            rotate(.landscapeLeft); shot("law-outside-L"); rotate(.portrait)
            back()
        }
    }

    // MARK: K1 search: AutoFill chip (B-26), keyboard (B-24, A23), landing (R2-a-02, R2-a-04, C-20), long query (R2-C-09)

    func testK1Search() {
        launch()
        let search = app.buttons["Search"].firstMatch
        guard search.waitForExistence(timeout: 5) else { return }
        search.tap(); sleep(2)
        let field = app.textFields["search-field"]
        if field.exists { field.tap(); sleep(1) }
        shot("focused-empty"); topButtons("focused-empty", maxY: 2000)
        field.typeText("machine"); sleep(2); shot("machine")
        rotate(.landscapeLeft); sleep(1); shot("machine-L-keyboard")
        let w = app.windows.firstMatch
        w.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.45)).press(forDuration: 0.05, thenDragTo: w.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.2)))
        sleep(1); shot("machine-L-dragged")
        field.typeText("\n"); sleep(1); shot("machine-L-return")
        rotate(.portrait); sleep(1)
        field.tap()
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 10) + "toddler"); sleep(2); shot("toddler")
        let rows = app.buttons.matching(identifier: "search-row")
        if rows.count > 2 {
            let r = rows.element(boundBy: 2); let lab = r.label
            r.tap()
            burst("landing", [0.1, 0.3, 0.6, 1.0, 1.6, 3.0])
            waitShown(15)
            shot("landed"); note("landed-row", lab + "\n" + String(traceText().suffix(600))); barState("landed")
            sleep(3); shot("landed-5s")
            if has("Back") { app.buttons["Back"].firstMatch.tap(); sleep(2) }
            shot("after-back")
            note("after-back", "search field shown: \(field.exists) value: \(field.exists ? String(describing: field.value ?? "") : "-")")
        }
        if !field.exists { search.tap(); sleep(2) }
        if field.exists {
            field.tap()
            let long = String(repeating: "machine minds feel ", count: 14)
            field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 12) + long); sleep(3)
            shot("long-query"); note("long-query", "typed \(long.count) characters; field value length: \(String(describing: field.value ?? "").count)\n" + app.staticTexts.allElementsBoundByIndex.prefix(30).map { $0.label }.joined(separator: " | "))
        }
    }

    // MARK: L1 (pro13) Settings: Keep and its figures (R2-a-03, C-18, R2-C-03, A20, A22), About and Privacy (A19),
    // then the return to the place on relaunch (C-21, R2-C-06) with -uiTestingRestore

    func keepState(_ step: String) {
        let size = app.staticTexts["kept-size"].firstMatch
        let rows = app.buttons.allElementsBoundByIndex.prefix(60).filter { $0.exists && ($0.label.contains("Kept") || $0.label.contains("Keep") || $0.label.contains("Remove")) }.map { "'\($0.label)'" }
        let texts = app.staticTexts.allElementsBoundByIndex.prefix(60).filter { $0.exists && ($0.label.contains("MB") || $0.label.contains("Keep")) }.map { "'\($0.label)'" }
        note(step + "-keep", "size: " + (size.exists ? size.label : "none") + "\nbuttons: " + rows.joined(separator: ", ") + "\ntexts: " + texts.joined(separator: ", "))
    }

    func testL1Settings() {
        launch(["-uiTestingFreshFolder"])
        app.buttons["Settings"].firstMatch.tap(); sleep(2)
        shot("settings"); keepState("start")
        rotate(.landscapeLeft); shot("settings-L"); rotate(.portrait)
        let keep = app.buttons["Keep"]
        var n = 0
        while keep.firstMatch.exists && keep.firstMatch.isHittable && n < 2 { keep.firstMatch.tap(); n += 1; sleep(1) }
        burst("keeping", [1.0, 4.0])
        keepState("keeping")
        let progress = app.staticTexts["keep-progress"]
        var quiet = 0
        for _ in 0..<150 { quiet = progress.exists ? 0 : quiet + 1; if quiet >= 6 { break }; sleep(1) }
        shot("kept"); keepState("kept")
        let remove = app.buttons["Remove"]
        n = 0
        while remove.firstMatch.exists && remove.firstMatch.isHittable && n < 2 { remove.firstMatch.tap(); n += 1; sleep(2) }
        sleep(2); shot("removed"); keepState("removed")
        let about = app.buttons["About Artificial Minds"].firstMatch
        if about.exists { about.tap(); sleep(6); shot("about"); barState("about"); back(); shot("about-back") }
        if !app.buttons["Done"].exists { app.buttons["Settings"].firstMatch.tap(); sleep(2) }
        let pp = button(containing: "Privacy")
        if pp.exists && pp.isHittable { pp.tap(); sleep(6); shot("privacy"); back(); shot("privacy-back") }
        if app.buttons["Done"].exists { app.buttons["Done"].firstMatch.tap(); sleep(1) }
        app.terminate()
        // relaunch where left (-uiTestingRestore, the return as shipped)
        launch(["-uiTestingRestore"])
        goTab("Latest"); sleep(1); swipes(app, up: true, n: 3, v: .default); sleep(1); shot("restore-latest-before")
        app.terminate(); launch(["-uiTestingRestore"]); sleep(2); shot("restore-latest-after")
        goTab("Experiments"); sleep(1); app.swipeUp(); sleep(1); shot("restore-exp-before")
        app.terminate(); launch(["-uiTestingRestore"]); sleep(2); shot("restore-exp-after")
        goTab("Gallery"); sleep(2)
        let cells = app.scrollViews.firstMatch.buttons.allElementsBoundByIndex.filter { $0.exists && $0.isHittable && $0.frame.height > 60 && $0.identifier != "gallery-today" }
        if cells.count > 3 { cells[3].tap(); sleep(3); shot("restore-viewer-before") }
        app.terminate(); launch(["-uiTestingRestore"]); sleep(2); shot("restore-viewer-after")
        if openFromLatestTop("Folding a Protein") { waitShown(); swipes(web, up: true, n: 5, v: .default); sleep(1); shot("restore-reader-before") }
        app.terminate(); launch(["-uiTestingRestore"]); sleep(3); shot("restore-reader-after")
        let cont = button(containing: "Continue reading")
        if cont.exists && cont.isHittable { cont.tap(); waitShown(20); sleep(1); shot("restore-continue-reading") }
    }

    // MARK: M1 the accessibility audit (B-27, A12, A26)

    func testM1Audit() {
        launch()
        audit("home"); goTab("Latest"); sleep(2); audit("latest"); goTab("Experiments"); sleep(2); audit("experiments")
        goTab("Gallery"); sleep(2); audit("gallery")
        let today = app.buttons["gallery-today"].firstMatch
        if today.exists { today.tap(); sleep(3); audit("viewer"); if viewerOpen { app.descendants(matching: .any)["viewer-close"].firstMatch.tap(); sleep(2) } }
        app.buttons["Settings"].firstMatch.tap(); sleep(2); audit("settings"); if app.buttons["Done"].exists { app.buttons["Done"].firstMatch.tap(); sleep(1) }
        app.buttons["Search"].firstMatch.tap(); sleep(2)
        if app.textFields["search-field"].exists { app.textFields["search-field"].typeText("toddler"); sleep(2); audit("search") }
        key(.escape); sleep(1); if app.buttons["Done"].exists { app.buttons["Done"].firstMatch.tap(); sleep(1) }
        if app.textFields["search-field"].exists { app.swipeDown(velocity: .fast); sleep(1) }
        if openFromLatestTop("Your Order Is on the Truck") { waitShown(); if !contentsIsOpen("Context window") { tapContents() }; audit("reader-contents"); back() }
        tree("home-tree")
    }

    // MARK: N1 lists and bars: B-10, B-29, B-14, A01, A04, R2-B-04, B-12, B-28

    func homeCard(_ n: Int) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", "\(n). ")).firstMatch
    }

    func testN1Lists() {
        launch()
        for (o, ori) in ([("P", .portrait), ("L", .landscapeLeft)] as [(String, UIDeviceOrientation)]) {
            rotate(ori)
            goTab("Home"); sleep(2); shot("\(o)-home")
            goTab("Latest"); sleep(2); shot("\(o)-latest"); app.swipeUp(); sleep(1); shot("\(o)-latest-scrolled")
            goTab("Experiments"); sleep(2); shot("\(o)-experiments")
            goTab("Gallery"); sleep(2); shot("\(o)-gallery")
        }
        let toggle = app.buttons["ToggleSideBar"].firstMatch
        if toggle.exists && toggle.isHittable { toggle.tap(); sleep(2); shot("L-sidebar-toggled")
            goTab("Latest"); sleep(2); shot("L-sidebar-latest"); goTab("Experiments"); sleep(2); shot("L-sidebar-experiments")
            toggle.tap(); sleep(2) }
        rotate(.portrait)
        // Home: open card 5, rotate (A04); a card's text (R2-B-04); the hand-over (A01)
        goTab("Home"); sleep(2)
        let c5 = homeCard(5)
        if c5.exists && c5.isHittable { c5.tap(); burst("card5", [0.3, 1.0, 2.5]) }
        rotate(.landscapeLeft); shot("card5-L"); rotate(.portrait); shot("card5-P")
        let c3 = homeCard(3)
        if c3.exists && c3.isHittable { c3.tap(); burst("card3", [0.2, 0.5, 1.0, 2.5]) }
        let read = app.buttons["Read"].firstMatch
        if read.exists {
            let f = read.frame
            app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: f.midX, dy: f.minY - 60)).tap()
            sleep(3); shot("card-text-tapped"); barState("card-text-tapped")
            if has("Back") { back() }
            if has("Close") { closeCover() }
        }
        // bars: an experiment and the reader
        goTab("Experiments"); sleep(1)
        if findAndTap("The Mirror Search", swipes: 4) { sleep(5); shot("bar-experiment-mirror"); rotate(.landscapeLeft); shot("bar-experiment-mirror-L"); rotate(.portrait); if has("Close") { closeCover() } }
        if openFromLatestTop("Who Learns Faster") { waitShown(); web.swipeUp(velocity: .slow); web.swipeDown(velocity: .slow); sleep(1); shot("bar-reader"); back() }
    }

    // MARK: P1 (pro13) the five experiments opened (B-23 timing, B-13 layout), then Human or Machine and the Grammar
    // Trap in landscape

    func testP1ExperimentsPro() {
        launch()
        rotate(.landscapeLeft)
        for n in ["The Mirror Search", "Human or Machine", "The Grammar Trap", "The Stitched Movie", "Where the Light Begins"] {
            goTab("Experiments"); sleep(1)
            if findAndTap(n, swipes: 4) {
                let tag = String(n.replacingOccurrences(of: " ", with: "").prefix(10))
                burst("\(tag)-open", [0.5, 1.5, 3.0, 6.0])
                note("\(tag)-trace", String((app.staticTexts["experiment-trace"].firstMatch.exists ? app.staticTexts["experiment-trace"].firstMatch.label : "no trace").suffix(500)))
                if has("Close") { closeCover() }
            }
        }
        rotate(.portrait)
        goTab("Experiments"); sleep(1)
        if findAndTap("The Mirror Search", swipes: 4) { sleep(5); shot("mirror-P"); if has("Close") { closeCover() } }
    }
}
