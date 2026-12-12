import XCTest

/// Blind tester C, retest run 3: what runs 1 and 2 could not finish, and the re-checks they called for.
final class BlindCRetestThree: BlindCBase {

    // MARK: Links: the system (the app re-signed ad hoc with its associated domain), then the routes left over

    func testC1Links() {
        note("swc", host("swc"))
        launch()
        sleep(3)
        for k in ["essay", "picture", "experiment"] {
            let u = BlindCRetestPhone.addresses.first(where: { $0.0 == k })!.1
            goHomeTab(); sleep(1)
            XCUIDevice.shared.press(.home); sleep(1)
            let r = host("openurl \(u)")
            sleep(8)
            note("sys-\(k)", "\(u)\n\(r)\nsafari=\(safari.state.rawValue)")
            shot("sys-\(k)")
            if safari.state == .runningForeground { XCUIDevice.shared.press(.home); sleep(1) }
            app.activate(); sleep(1)
        }
        note("swc-after", host("swc"))
        // The routes not reached in run 1 (each app.open launches the app afresh: a cold start with the address)
        for k in ["chapter", "search", "home", "unknown", "www", "earlier"] {
            let u = BlindCRetestPhone.addresses.first(where: { $0.0 == k })!.1
            app.launchArguments = ["-uiTesting"]
            app.open(URL(string: u)!)
            sleep(2); shot("route-\(k)-2s")
            sleep(6); shot("route-\(k)-8s")
            sleep(8); shot("route-\(k)-16s")
            whereAmI("route-\(k)")
            if safari.state == .runningForeground { note("route-\(k)-safari", "Safari in front"); shot("route-\(k)-safari") }
        }
    }

    // MARK: Loading: the parts of run 1 not reached

    func testC2Loading() {
        // Slow: does Try again ever bring the essay? (the page needs about 20 s, the reader gives up at 15 s)
        launch(["-uiTesting", "-uiTestingNetSlow"])
        if openFromLatest("How Attention Works") {
            watchLoad("slow-reader", max: 24, shotsAt: [3, 10, 16, 22])
            if tapIf(app.buttons["Try again"].firstMatch, wait: 2) { watchLoad("slow-reader-tryagain", max: 45, shotsAt: [0.5, 5, 12, 18, 25, 35, 45], stopOn: ["shown"]) }
            sleep(10); shot("slow-reader-after-60s"); note("slow-reader-after-60s", readerState())
            back()
        }
        app.terminate()

        // Real cut, fresh folder: an essay never kept (C-03, C-08, C-09), Try again still cut, then the network back
        host("net-off")
        launch(["-uiTesting", "-uiTestingFreshFolder"])
        sleep(3); shot("cut-home")
        tab("Latest").tap(); sleep(2); shot("cut-latest")
        app.swipeUp(velocity: .slow); sleep(1)
        let protein = btn("Folding a Protein")
        if tapIf(protein, wait: 4) {
            watchLoad("cut-unkept", max: 40, shotsAt: [1, 5, 10, 16, 25, 40])
            whereAmI("cut-unkept")
            if tapIf(app.buttons["Try again"].firstMatch, wait: 2) { watchLoad("cut-unkept-tryagain-stillcut", max: 30, shotsAt: [0.3, 1, 3, 8, 16]) }
            if app.alerts.firstMatch.exists { shot("cut-unkept-alert"); app.alerts.firstMatch.buttons.firstMatch.tap(); sleep(1) }
            if app.buttons["Back"].firstMatch.exists { back() }
        } else { note("cut-unkept", "no row"); tree("cut-latest", maxLines: 200) }
        for t in ["Home", "Latest", "Gallery", "Experiments"] { tab(t).tap(); sleep(1); shot("cut-after-fail-\(t)") }
        // Leaving a page before it loads, the site cut: does the app call itself offline?
        tab("Experiments").tap(); sleep(1)
        if tapIf(btn("Human or Machine")) { watchLoad("cut-experiment", max: 25, traceID: "experiment-trace"); closeTop() }
        host("net-on"); sleep(3)
        tab("Latest").tap(); sleep(1); shot("netback-latest")
        app.swipeUp(velocity: .slow); sleep(1)
        if tapIf(protein, wait: 4) { watchLoad("netback-unkept", max: 45, shotsAt: [1, 5, 10, 20, 30]); back() }
        tab("Home").tap(); sleep(1); shot("netback-home")
        app.terminate()

        // Slow switch: leave before load, then look for the offline line
        launch(["-uiTesting", "-uiTestingNetSlow", "-uiTestingFreshFolder"])
        tab("Latest").tap(); sleep(1); app.swipeUp(velocity: .slow); sleep(1)
        if tapIf(protein, wait: 4) { sleep(1); back(); sleep(1) }
        for t in ["Home", "Latest"] { tab(t).tap(); sleep(2); shot("left-early-\(t)"); note("left-early-\(t)", "offline line: \(app.staticTexts["No connection. What is kept still opens."].exists)") }
        app.terminate()

        // C-04: the first visit, nothing bundled, the site cut; the network back; Try again
        host("net-off")
        launch(["-uiTesting", "-uiTestingFirstLaunch"], waitHome: false)
        sleep(10); shot("first-cut"); tree("first-cut", maxLines: 80)
        if tapIf(app.buttons["Try again"].firstMatch, wait: 2) { watchLoad("first-tryagain-stillcut", max: 20, shotsAt: [0.3, 1, 3, 8], stopOn: []) }
        host("net-on"); sleep(5)
        if tapIf(app.buttons["Try again"].firstMatch, wait: 3) {
            let t0 = Date()
            let home = tab("Home").waitForExistence(timeout: 40)
            note("first-tryagain-netback", "Home after Try again: \(home) after \(Date().timeIntervalSince(t0)) s")
            shot("first-tryagain-netback")
        } else { note("first-tryagain-netback", "no Try again button"); shot("first-no-tryagain") }
        host("net-on")
    }

    // MARK: Share sheets timed, Photos allowed, the keyboard under More, the Canon card, edge swipe back

    private func waitShare(_ label: String) {
        let t0 = Date()
        var seen = -1.0
        while Date().timeIntervalSince(t0) < 12 {
            if app.otherElements["ActivityListView"].exists || app.buttons["Copy"].exists || app.cells["Copy"].exists || app.navigationBars["UIActivityContentView"].exists {
                seen = Date().timeIntervalSince(t0); break
            }
            usleep(300_000)
        }
        sleep(1); shot("\(label)-share"); tree("\(label)-share", maxLines: 250)
        note("\(label)-share-time", "share sheet seen after \(seen) s")
        let x = app.buttons.matching(NSPredicate(format: "label == 'Close' OR identifier == 'Close'"))
        if seen >= 0 { if x.count > 0 { x.element(boundBy: x.count - 1).tap() } else { app.swipeDown() } }
        sleep(1)
    }

    func testC3ShareMoreCanon() {
        launch()
        // Reader share, timed
        if openFromLatest("Artificial Minds and the Law") {
            waitShown(); sleep(2)
            if tapIf(app.buttons["Share"].firstMatch) { waitShare("reader-law") }
            // The keyboard under More
            if tapIf(app.buttons["More"].firstMatch) { sleep(1); shot("reader-more"); note("reader-more-keyboard", "keyboard: \(app.keyboards.firstMatch.exists)"); tapAway(); sleep(1); shot("reader-more-closed"); note("reader-more-closed-keyboard", "keyboard: \(app.keyboards.firstMatch.exists)") }
            // Edge swipe back
            let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.005, dy: 0.55))
            start.press(forDuration: 0.1, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.55)), withVelocity: .fast, thenHoldForDuration: 0.1)
            sleep(2); shot("reader-edge-swipe"); whereAmI("reader-edge-swipe")
            if app.buttons["Back"].firstMatch.exists { back() }
        }
        // Viewer: More, the keyboard, then Share
        tab("Gallery").tap(); sleep(2)
        if tapIf(app.buttons["gallery-today"].firstMatch) {
            sleep(3); shot("viewer")
            if tapIf(app.buttons["More"].firstMatch) {
                sleep(1); shot("viewer-more"); note("viewer-more-keyboard", "keyboard: \(app.keyboards.firstMatch.exists)")
                tapAway(); sleep(1); shot("viewer-more-closed"); note("viewer-more-closed-keyboard", "keyboard: \(app.keyboards.firstMatch.exists)")
            }
            if tapIf(app.buttons["More"].firstMatch) { sleep(1); tapIf(app.buttons["Copy link"].firstMatch, wait: 2); usleep(400_000); shot("viewer-copylink"); note("viewer-copylink", host("pbpaste")) }
            host("privacy grant photos-add")
            if tapIf(app.buttons["More"].firstMatch) { sleep(1); tapIf(app.buttons["Save to Photos"].firstMatch, wait: 2); usleep(500_000); shot("photos-save-1"); tree("photos-save-1", maxLines: 120) }
            sleep(3)
            if tapIf(app.buttons["More"].firstMatch) { sleep(1); tapIf(app.buttons["Save to Photos"].firstMatch, wait: 2); usleep(800_000); shot("photos-save-2"); tree("photos-save-2", maxLines: 120) }
            if app.alerts.firstMatch.exists { app.alerts.firstMatch.buttons["Cancel"].firstMatch.tap(); sleep(1) }
            if tapIf(app.buttons["More"].firstMatch) { sleep(1); if tapIf(app.buttons["Share"].firstMatch, wait: 2) { waitShare("viewer") } }
            closeTop()
        }
        // The Canon: tap a book's cover, then look for the way back
        if openFromLatest("The AI-Future Canon") {
            waitShown(); sleep(2)
            let web = app.webViews.firstMatch
            for _ in 0..<4 { web.swipeUp(velocity: .slow) }
            sleep(1); shot("canon-list")
            let imgs = web.images
            var tapped = "none"
            for i in 0..<min(imgs.count, 30) {
                let im = imgs.element(boundBy: i)
                if im.isHittable && im.frame.height > 80 { tapped = im.label; im.tap(); break }
            }
            sleep(2); shot("canon-card"); whereAmI("canon-card"); note("canon-tapped", tapped)
            tree("canon-card", maxLines: 120)
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.005, dy: 0.55)).press(forDuration: 0.1, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.55)), withVelocity: .fast, thenHoldForDuration: 0.1)
            sleep(2); shot("canon-edge"); whereAmI("canon-edge")
            goHomeTab(); sleep(1); shot("canon-out")
        }
    }

    // MARK: Relaunch, each from a fresh start on its tab

    private let restoreArgs = ["-uiTesting", "-uiTestingRestore", "-introDismissed", "YES"]

    private func cycle(_ label: String) {
        shot("before-\(label)")
        XCUIDevice.shared.press(.home); sleep(2)
        app.terminate(); sleep(1)
        app.launchArguments = restoreArgs
        app.launch(); sleep(6)
        shot("after-\(label)"); whereAmI("after-\(label)")
    }

    func testC4Relaunch() {
        launch(restoreArgs)
        tab("Home").tap(); sleep(1)
        let card = btn("Who Killed Aldous Finch")
        if tapIf(card) { sleep(2) }
        app.swipeUp(velocity: .slow); sleep(1)
        cycle("home-card6-scrolled")
        tab("Latest").tap(); sleep(1); for _ in 0..<3 { app.swipeUp(velocity: .slow) }; sleep(1); cycle("latest-scrolled")
        tab("Experiments").tap(); sleep(1); for _ in 0..<2 { app.swipeUp(velocity: .slow) }; sleep(1); cycle("experiments-scrolled")
        tab("Gallery").tap(); sleep(2)
        if tapIf(app.buttons["gallery-today"].firstMatch) { sleep(2); for _ in 0..<3 { app.swipeLeft(); usleep(800_000) }; sleep(2); cycle("viewer") }
        goHomeTab()
        if openFromLatest("Who Learns Faster") {
            waitShown(); sleep(2); readerScroll(8); sleep(3); cycle("reader")
            tab("Home").tap(); sleep(1)
            let cont = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Continue reading'")).firstMatch
            if cont.exists { cont.tap(); waitShown(30); sleep(3); shot("continue-tapped"); whereAmI("continue-tapped"); back() } else { note("continue", "no Continue reading button on Home") }
        }
    }
}
