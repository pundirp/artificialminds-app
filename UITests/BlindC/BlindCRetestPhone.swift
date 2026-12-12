import XCTest

/// Blind tester C, retest round (3336efd), on a mid-size iPhone: the regression of C-01 to C-23 and the gaps of
/// round 1. Each test is run on its own by the workflow, with its own time limit.
final class BlindCRetestPhone: BlindCBase {

    static let addresses: [(String, String)] = [
        ("essay", "https://artificial-minds.org/artificial-minds-and-the-law/artificial-minds-and-the-law.html"),
        ("chapter", "https://artificial-minds.org/artificial-mind-of-your-own/a-talking-machine-of-your-own.html#ch2"),
        ("gallery", "https://artificial-minds.org/stillpoint/stillpoint.html"),
        ("picture", "https://artificial-minds.org/stillpoint/collection.html#nearer-now"),
        ("experiment", "https://artificial-minds.org/can-artificial-minds-feel/c05-grammar-trap.html"),
        ("earlier", "https://artificial-minds.org/did-ai-write-this/did-ai-write-this.html"),
        ("home", "https://artificial-minds.org/"),
        ("search", "https://artificial-minds.org/site-map/site-map.html#q=toddler"),
        ("unknown", "https://artificial-minds.org/no-such-page.html"),
        ("www", "https://www.artificial-minds.org/A-Salon-of-Witnesses/who-killed-aldous-finch.html"),
    ]

    // MARK: C-01 and cold-start routing

    func testA1Links() {
        // 1. What the system does with each address (simctl openurl = a tap in Messages or Notes), app running.
        host("swc")
        launch()
        for (k, u) in BlindCRetestPhone.addresses {
            goHomeTab(); sleep(1)
            XCUIDevice.shared.press(.home); sleep(1)
            let r = host("openurl \(u)")
            sleep(7)
            note("sys-\(k)", "\(u)\n\(r)\napp=\(app.state.rawValue) safari=\(safari.state.rawValue)")
            shot("sys-\(k)")
            if app.state == .runningForeground { whereAmI("sys-\(k)") }
            if safari.state == .runningForeground { tree("sys-\(k)-safari", root: safari, maxLines: 80) }
            app.activate(); sleep(1)
        }
        // The same, the app not running (cold start), for essay, picture and experiment.
        for k in ["essay", "picture", "experiment"] {
            let u = BlindCRetestPhone.addresses.first(where: { $0.0 == k })!.1
            app.terminate(); sleep(1)
            let r = host("openurl \(u)")
            sleep(9)
            note("sys-cold-\(k)", "\(u)\n\(r)\napp=\(app.state.rawValue) safari=\(safari.state.rawValue)")
            shot("sys-cold-\(k)")
        }
        // 2. The app's routing of each address, handed to the app itself (XCUIApplication.open), warm.
        app.terminate()
        launch()
        for (k, u) in BlindCRetestPhone.addresses {
            goHomeTab(); sleep(1)
            app.open(URL(string: u)!)
            sleep(2); shot("route-\(k)-2s")
            sleep(5); shot("route-\(k)-7s")
            whereAmI("route-\(k)")
            if safari.state == .runningForeground { note("route-\(k)-safari", "Safari in front"); app.activate(); sleep(1) }
        }
        // 3. Cold: the app not running, the address handed to it.
        for (k, u) in BlindCRetestPhone.addresses where ["essay", "chapter", "picture", "experiment", "search", "gallery"].contains(k) {
            app.terminate(); sleep(2)
            app.launchArguments = ["-uiTesting"]
            app.open(URL(string: u)!)
            sleep(3); shot("cold-\(k)-3s")
            sleep(6); shot("cold-\(k)-9s")
            whereAmI("cold-\(k)")
            if k == "essay" || k == "chapter" { back(); sleep(1); shot("cold-\(k)-after-back"); whereAmI("cold-\(k)-after-back") }
        }
    }

    // MARK: Loading screens: C-02, C-03, C-04, C-06 to C-09, Try again, leaving early

    func testA2Loading() {
        // Slow (test switch)
        launch(["-uiTesting", "-uiTestingNetSlow"])
        if openFromLatest("How Attention Works") { watchLoad("slow-reader", max: 45); back() }
        tab("Experiments").tap(); sleep(1)
        if tapIf(btn("The Grammar Trap")) { watchLoad("slow-experiment", max: 45, traceID: "experiment-trace"); closeTop() }
        if gotoPicture(9) { watchLoad("slow-viewer", max: 25, shotsAt: [0.5, 3, 8, 15, 25]); closeTop() }
        // Leaving a page before it loads must not mark the app offline
        if openFromLatest("Who Learns Faster") { sleep(1); back() }
        tab("Experiments").tap(); sleep(1)
        if tapIf(btn("The Mirror Search")) { sleep(1); closeTop() }
        for t in ["Home", "Latest", "Gallery", "Experiments"] { tab(t).tap(); sleep(2); shot("left-early-\(t)"); note("left-early-\(t)", "offline line: \(app.staticTexts["No connection. What is kept still opens."].exists)") }
        app.terminate()

        // Failing (test switch), with Try again timed
        launch(["-uiTesting", "-uiTestingNetFail"])
        if openFromLatest("How Attention Works") {
            watchLoad("fail-reader", max: 40)
            if tapIf(app.buttons["Try again"].firstMatch, wait: 2) { watchLoad("fail-reader-tryagain", max: 40, shotsAt: [0.2, 1, 3, 8, 16]) }
            back()
        }
        tab("Experiments").tap(); sleep(1)
        if tapIf(btn("The Grammar Trap")) {
            watchLoad("fail-experiment", max: 40, traceID: "experiment-trace")
            if tapIf(app.buttons["Try again"].firstMatch, wait: 2) { watchLoad("fail-experiment-tryagain", max: 40, shotsAt: [0.2, 1, 3, 8, 16], traceID: "experiment-trace") }
            closeTop()
        }
        if gotoPicture(9) { watchLoad("fail-viewer", max: 25, shotsAt: [0.5, 3, 8, 15, 25]); closeTop() }
        for t in ["Home", "Latest"] { tab(t).tap(); sleep(1); shot("fail-tab-\(t)") }
        app.terminate()

        // Offline switch, fresh folder: C-06, C-07
        launch(["-uiTesting", "-uiTestingOffline", "-uiTestingFreshFolder"])
        sleep(3); shot("off-home")
        tab("Latest").tap(); sleep(2); shot("off-latest")
        if tapIf(btn("Folding a Protein")) { watchLoad("off-unkept-essay", max: 20); whereAmI("off-unkept-essay"); if app.buttons["Back"].firstMatch.exists { back() } }
        tab("Experiments").tap(); sleep(1)
        if tapIf(btn("The Mirror Search")) { watchLoad("off-experiment", max: 30, traceID: "experiment-trace"); closeTop() }
        if gotoPicture(9) { watchLoad("off-viewer", max: 20, shotsAt: [0.5, 3, 8, 15]); closeTop() }
        app.terminate()

        // Real cut (site unreachable): C-08 offline line, C-02/C-09 timing, then Try again after the network is back.
        host("net-off")
        launch(["-uiTesting"])
        sleep(3); shot("cut-home")
        if openFromLatest("A Talking Machine of Your Own") {
            watchLoad("cut-reader", max: 40)
            host("net-on"); sleep(2)
            if tapIf(app.buttons["Try again"].firstMatch, wait: 2) { watchLoad("cut-reader-tryagain-netback", max: 40, shotsAt: [0.3, 2, 5, 10]) }
            back()
        }
        host("net-off")
        tab("Experiments").tap(); sleep(1)
        if tapIf(btn("Where the Light Begins")) {
            watchLoad("cut-experiment", max: 40, traceID: "experiment-trace")
            if tapIf(app.buttons["Try again"].firstMatch, wait: 2) { watchLoad("cut-experiment-tryagain-stillcut", max: 30, shotsAt: [0.2, 1, 3, 8], traceID: "experiment-trace") }
            host("net-on"); sleep(2)
            if tapIf(app.buttons["Try again"].firstMatch, wait: 2) { watchLoad("cut-experiment-tryagain-netback", max: 30, shotsAt: [0.3, 2, 5, 10], traceID: "experiment-trace") }
            closeTop()
        }
        host("net-off")
        if gotoPicture(14) { watchLoad("cut-viewer", max: 25, shotsAt: [0.5, 3, 8, 15, 25]); closeTop() }
        for t in ["Home", "Latest", "Gallery", "Experiments"] { tab(t).tap(); sleep(1); shot("cut-tab-\(t)") }
        // C-03: the network back, no relaunch, an essay never opened
        host("net-on")
        if openFromLatest("Folding a Protein") { watchLoad("cut-back-essay", max: 45); back() }
        tab("Home").tap(); sleep(1); shot("cut-back-home")
        app.terminate()

        // C-04: first visit, nothing bundled, real cut, then the network back and Try again
        host("net-off")
        launch(["-uiTesting", "-uiTestingFirstLaunch"], waitHome: false)
        sleep(8); shot("first-cut"); tree("first-cut", maxLines: 100)
        host("net-on"); sleep(5)
        if tapIf(app.buttons["Try again"].firstMatch, wait: 3) {
            let t0 = Date()
            let home = tab("Home").waitForExistence(timeout: 40)
            note("first-tryagain", "Home after Try again: \(home) in \(Date().timeIntervalSince(t0)) s")
            shot("first-tryagain-after")
        } else { note("first-tryagain", "no Try again") }
        host("net-on")
    }

    // MARK: C-10, C-11 share and Photos

    func testA3ShareAndPhotos() {
        launch()
        if openFromLatest("Artificial Minds and the Law") {
            waitShown(); sleep(2)
            if tapIf(app.buttons["Share"].firstMatch) { _ = shareSheet("reader-law") }
            app.swipeDown(velocity: .slow)
            if tapIf(app.buttons["Contents"].firstMatch, wait: 3) { sleep(1); tapIf(btn("3. "), wait: 2); sleep(3) }
            app.swipeDown(velocity: .slow)
            if tapIf(app.buttons["Share"].firstMatch) { _ = shareSheet("reader-law-ch3") }
            back()
        }
        tab("Experiments").tap(); sleep(1)
        if tapIf(btn("Where the Light Begins")) {
            sleep(6)
            if tapIf(app.buttons["Share"].firstMatch) { _ = shareSheet("experiment-light") }
            closeTop()
        }
        tab("Gallery").tap(); sleep(2)
        if tapIf(app.buttons["gallery-today"].firstMatch) {
            sleep(3)
            if tapIf(app.buttons["More"].firstMatch) { sleep(1); shot("picture-more"); if tapIf(app.buttons["Share"].firstMatch, wait: 2) { _ = shareSheet("picture-today") } }
            app.swipeLeft(); app.swipeLeft(); sleep(2)
            if tapIf(app.buttons["More"].firstMatch) { sleep(1); if tapIf(app.buttons["Share"].firstMatch, wait: 2) { _ = shareSheet("picture-plus2") } }
            closeTop()
        }
        // Photos: deny, again, allow, again
        host("privacy reset photos-add")
        tab("Gallery").tap(); sleep(2)
        if tapIf(app.buttons["gallery-today"].firstMatch) {
            sleep(3)
            if tapIf(app.buttons["More"].firstMatch) { sleep(1); tapIf(app.buttons["Save to Photos"].firstMatch, wait: 2) }
            _ = systemAlert(tap: "Don", label: "photos-first")
            sleep(1); shot("photos-after-deny"); tree("photos-after-deny", maxLines: 150)
            if app.alerts.firstMatch.exists { tapIf(app.alerts.firstMatch.buttons["Cancel"].firstMatch, wait: 1) }
            if tapIf(app.buttons["More"].firstMatch) { sleep(1); tapIf(app.buttons["Save to Photos"].firstMatch, wait: 2) }
            sleep(1); shot("photos-second-after-deny"); tree("photos-second-after-deny", maxLines: 150)
            if app.alerts.firstMatch.exists { tapIf(app.alerts.firstMatch.buttons["Cancel"].firstMatch, wait: 1) }
            closeTop()
        }
        host("privacy grant photos-add")
        if tapIf(app.buttons["gallery-today"].firstMatch) {
            sleep(3)
            if tapIf(app.buttons["More"].firstMatch) { sleep(1); tapIf(app.buttons["Save to Photos"].firstMatch, wait: 2) }
            usleep(600_000); shot("photos-allowed-save"); tree("photos-allowed-save", maxLines: 150)
            sleep(2)
            if tapIf(app.buttons["More"].firstMatch) { sleep(1); tapIf(app.buttons["Save to Photos"].firstMatch, wait: 2) }
            usleep(600_000); shot("photos-second-save"); tree("photos-second-save", maxLines: 150)
            if app.alerts.firstMatch.exists { tapIf(app.alerts.firstMatch.buttons["Cancel"].firstMatch, wait: 1) }
            closeTop()
        }
    }

    // MARK: C-14, C-15, C-17, C-18, C-19, C-20, C-23

    func testA4Misc() {
        launch()
        sleep(20)
        if tapIf(app.buttons["Settings"].firstMatch) {
            sleep(2); screen("settings")
            app.swipeUp(velocity: .slow); sleep(1); shot("settings-down")
            if tapIf(btn("About Artificial Minds")) {
                waitShown(30); sleep(2); shot("about")
                for i in 1...4 { readerScroll(3); sleep(1); shot("about-down\(i)") }
                back(); sleep(1); whereAmI("about-back")
            }
            if app.buttons["Done"].firstMatch.exists { app.buttons["Done"].firstMatch.tap(); sleep(1) }
        }
        // C-20: a search result, then Back
        if tapIf(app.buttons["Search"].firstMatch) {
            let f = app.textFields["search-field"]
            f.tap(); f.typeText("Kalamang\n"); sleep(2); shot("kalamang")
            let rows = app.buttons.matching(identifier: "search-row")
            if rows.count > 2 {
                rows.element(boundBy: 2).tap(); waitShown(30); sleep(3); shot("kalamang-landed")
                back(); sleep(2); shot("kalamang-back"); whereAmI("kalamang-back")
                if app.buttons["Done"].firstMatch.exists { app.buttons["Done"].firstMatch.tap(); sleep(1) }
            }
        }
        // C-23: the Canon's book card
        if openFromLatest("The AI-Future Canon") {
            waitShown(); sleep(2)
            let card = app.webViews.firstMatch.buttons.matching(NSPredicate(format: "label CONTAINS 'Exhalation'")).firstMatch
            let link = app.webViews.firstMatch.staticTexts.matching(NSPredicate(format: "label CONTAINS 'Exhalation'")).firstMatch
            var tapped = false
            for _ in 0..<30 where !tapped {
                if card.exists && card.isHittable { card.tap(); tapped = true }
                else if link.exists && link.isHittable { link.tap(); tapped = true }
                else { app.webViews.firstMatch.swipeUp(velocity: .fast) }
            }
            sleep(2); shot("canon-card"); whereAmI("canon-card")
            // Edge swipe back first, then Back
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.0, dy: 0.5)).press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.5)))
            sleep(2); shot("canon-card-edgeswipe"); whereAmI("canon-card-edgeswipe")
            if app.buttons["Back"].firstMatch.exists { back(); sleep(1) }
            shot("canon-after-back"); whereAmI("canon-after-back")
            goHomeTab()
        }
        app.terminate()
        // C-19: no test switch, an essay opened
        launch([], waitHome: false)
        _ = tab("Home").waitForExistence(timeout: 40)
        sleep(3)
        tab("Latest").tap(); sleep(2)
        if tapIf(btn("How Attention Works")) {
            for i in 1...10 { shot(String(format: "live-reader-%02d", i)); usleep(600_000) }
            sleep(6); shot("live-reader-later")
            back()
        }
        if tapIf(btn("Your Order Is on the Truck")) {
            for i in 1...8 { shot(String(format: "live-truck-%02d", i)); usleep(600_000) }
            sleep(5); shot("live-truck-later")
            back()
        }
    }

    // MARK: C-21, C-22, relaunch from each place (the return asked for: -uiTestingRestore)

    private let restoreArgs = ["-uiTesting", "-uiTestingRestore", "-introDismissed", "YES"]

    private func relaunch(_ label: String, viaHome: Bool = true) {
        shot("before-\(label)")
        if viaHome { XCUIDevice.shared.press(.home); sleep(2) }
        app.terminate(); sleep(1)
        app.launchArguments = restoreArgs
        app.launch()
        sleep(6)
        shot("after-\(label)")
        whereAmI("after-\(label)")
    }

    func testA5Relaunch() {
        launch(restoreArgs)
        app.swipeUp(velocity: .slow); app.swipeUp(velocity: .slow); sleep(1)
        relaunch("home-scrolled")
        tab("Latest").tap(); sleep(1); app.swipeUp(); app.swipeUp(); sleep(1); relaunch("latest-scrolled")
        tab("Gallery").tap(); sleep(2); app.swipeUp(); app.swipeUp(); app.swipeUp(); sleep(1); relaunch("gallery-scrolled")
        tab("Experiments").tap(); sleep(1); app.swipeUp(); sleep(1); relaunch("experiments")
        tab("Gallery").tap(); sleep(2)
        if tapIf(app.buttons["gallery-today"].firstMatch) {
            sleep(2); for _ in 0..<4 { app.swipeLeft(); usleep(800_000) }
            sleep(2); relaunch("viewer-5")
            goHomeTab()
        }
        tab("Experiments").tap(); sleep(1)
        if tapIf(btn("The Stitched Movie")) { sleep(8); relaunch("experiment"); goHomeTab() }
        if openFromLatest("Artificial Minds and the Law") {
            waitShown(); sleep(2); readerScroll(10); sleep(3)
            relaunch("reader-mid")
            let cont = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Continue reading'")).firstMatch
            if cont.exists { cont.tap(); waitShown(30); sleep(3); shot("continue-tapped"); whereAmI("continue-tapped") }
            goHomeTab()
        }
        if tapIf(app.buttons["Search"].firstMatch) {
            let f = app.textFields["search-field"]; f.tap(); f.typeText("toddler\n"); sleep(2)
            relaunch("search"); goHomeTab()
        }
        // C-22: ended in the reader without going to the background first
        if openFromLatest("A Likely Story") {
            waitShown(); sleep(2); readerScroll(6); sleep(4)
            relaunch("killed-in-reader", viaHome: false)
            goHomeTab(); sleep(1); shot("killed-in-reader-home")
        }
    }
}
