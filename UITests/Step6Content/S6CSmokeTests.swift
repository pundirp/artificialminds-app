import XCTest

/// Step 6 content, run 1: the smoke run (brief section 6.2) and three probes that teach the later journeys what the
/// screens hold: the accessibility trees of the native screens, the reader's links as the tree exposes them, and one
/// long essay scrolled from top to end (how many screens, how long).
final class S6CSmokeTests: S6CBase {

    func testA1Smoke() {
        let t0 = Date()
        app.launchArguments = ["-uiTesting", "-uiTestingFreshFolder", "-uiTestingForgetPlace"]
        app.launch()
        say("launched in \(String(format: "%.2f", Date().timeIntervalSince(t0))) s")
        shot("launch-plus-0s")
        sleep(3)
        shot("launch-plus-3s")
        sleep(5)
        shot("launch-plus-8s")
        say("EVIDENCE buttons=\(app.buttons.count) staticTexts=\(app.staticTexts.count) home=\(tab("Home").exists)")
    }

    func testA2Trees() {
        launch()
        sleep(4)
        tree("home", cap: 250)
        for t in ["Latest", "Experiments", "Gallery"] {
            tab(t).tap()
            sleep(3)
            shot("tab-\(t)")
            tree(t.lowercased(), cap: 250)
        }
        tab("Home").tap()
        sleep(1)
        let settings = app.buttons["Settings"].firstMatch
        if settings.waitForExistence(timeout: 5) {
            settings.tap()
            sleep(2)
            shot("settings")
            tree("settings", cap: 200)
            let done = app.buttons.matching(NSPredicate(format: "label IN {'Done', 'Close'}")).firstMatch
            if done.exists { done.tap() } else { app.swipeDown() }
            sleep(1)
        }
        let search = app.buttons["Search"].firstMatch
        if search.waitForExistence(timeout: 5) {
            search.tap()
            sleep(2)
            let f = app.textFields["search-field"].firstMatch
            if f.waitForExistence(timeout: 5) {
                f.tap(); usleep(500_000)
                f.typeText("toddler")
                sleep(3)
                shot("search-toddler")
                tree("search", cap: 200)
            }
        }
    }

    func testA3ReaderTree() {
        launch()
        sleep(3)
        openAddress("A-Salon-of-Witnesses/who-killed-aldous-finch.html")
        let shown = waitShown(40)
        sleep(3)
        say("EVIDENCE aldous shown after \(shown) s, bar title '\(barTitle())'")
        shot("aldous-top")
        tree("reader-native", cap: 120, filter: { !$0.contains("WebView") && ($0.contains("Button") || $0.contains("NavigationBar") || $0.contains("identifier")) })
        tree("reader-links", app.webViews.firstMatch, cap: 400, filter: { $0.hasPrefix("Link") || $0.contains("Link,") })
        tree("reader-buttons", app.webViews.firstMatch, cap: 120, filter: { $0.contains("Button,") || $0.contains("Slider") || $0.contains("TextField") })
        let contents = app.buttons["Contents"].firstMatch
        if contents.waitForExistence(timeout: 5) {
            contents.tap()
            sleep(2)
            shot("aldous-contents")
            tree("contents", cap: 120, filter: { !$0.contains("WebView") })
            let rows = app.buttons.allElementsBoundByIndex.filter { $0.label.contains("clockmaker") }
            if let r = rows.first {
                r.tap()
                sleep(3)
                shot("aldous-after-chapter-1")
                say("EVIDENCE after chapter jump: " + readerTrace().components(separatedBy: "\n").suffix(6).joined(separator: " | "))
            }
        }
        say("TRACE " + trace().components(separatedBy: "\n").suffix(25).joined(separator: " | "))
        // The viewer, its tree.
        openAddress("stillpoint/collection.html#eight-hundred-years-on-one-stone")
        if any("viewer-close").waitForExistence(timeout: 30) {
            sleep(3)
            shot("viewer-first")
            let about = any("viewer-about")
            if about.exists { about.tap(); sleep(1); shot("viewer-first-note") }
            tree("viewer", cap: 150, filter: { !$0.contains("WebView") })
        }
    }

    func testA4ScrollLongest() {
        launch()
        sleep(3)
        openAddress("feeding-an-ai-agent-the-facts/your-order-is-on-the-truck.html")
        let shown = waitShown(40)
        sleep(3)
        say("EVIDENCE truck shown after \(shown) s")
        scrollThrough("truck", maxScreens: 220)
    }
}
