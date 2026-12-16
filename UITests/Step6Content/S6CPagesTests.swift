import XCTest

/// Step 6 content, Part H pages and offline completeness. Every bundled essay and experiment (and About and Privacy),
/// each on a fresh install with no network (`-uiTestingOffline -uiTestingFreshFolder`: the bundle as shipped, an empty
/// folder, no connection), scrolled from top to end with one picture per screen; then every control the page exposes
/// is used once and the screen is compared before and after.
class S6CPagesBase: S6CBase {

    static let pages: [String: String] = [
        "2a": "can-artificial-minds-feel/can-artificial-minds-feel.html",
        "x1": "can-artificial-minds-feel/c01-mirror-search.html",
        "x2": "can-artificial-minds-feel/c03-two-reports.html",
        "x3": "can-artificial-minds-feel/c05-grammar-trap.html",
        "x4": "can-artificial-minds-feel/c09-stitched-movie.html",
        "x5": "can-artificial-minds-feel/c08-where-light-begins.html",
        "2b": "artificial-minds-and-the-law/artificial-minds-and-the-law.html",
        "03": "why-so-much-data/who-learns-faster-a-toddler-or-a-chatbot.html",
        "04": "did-ai-write-this/a-likely-story.html",
        "05": "artificial-mind-of-your-own/a-talking-machine-of-your-own.html",
        "6a": "A-Salon-of-Witnesses/who-killed-aldous-finch.html",
        "6b": "A-Salon-of-Witnesses/how-attention-works-in-a-transformer.html",
        "07": "AI-future-canon/ai-future-canon.html",
        "08": "feeding-an-ai-agent-the-facts/your-order-is-on-the-truck.html",
        "09": "folding-a-protein-folding-a-shirt/folding-a-protein-folding-a-shirt.html",
        "10": "lora-fine-tuning/same-camera-new-lens.html",
        "ab": "about/about.html",
        "pr": "privacy/privacy.html",
    ]

    var offlineArgs: [String] { ["-uiTesting", "-uiTestingOffline", "-uiTestingFreshFolder", "-uiTestingForgetPlace"] }

    /// Opens a page on a fresh offline install and scrolls it whole.
    func whole(_ key: String, maxScreens: Int = 200, controls: Bool = false) {
        guard let path = Self.pages[key] else { return }
        launch(offlineArgs)
        sleep(2)
        let line = app.staticTexts["No connection. What is kept still opens."].firstMatch
        say("OFFLINE line on Home: \(line.exists)")
        openAddress(path)
        let t = waitShown(45)
        sleep(3)
        let rt = readerTrace() + "\n" + (app.staticTexts.matching(identifier: "experiment-trace").allElementsBoundByIndex.last?.label ?? "")
        let bad = rt.components(separatedBy: "\n").filter { $0.localizedCaseInsensitiveContains("fail") || $0.localizedCaseInsensitiveContains("error") || $0.contains("did not load") }
        say("PAGE \(key) \(path) shown=\(String(format: "%.1f", t)) bar='\(barTitle())' needsConnection=\(app.staticTexts["This needs a connection."].firstMatch.exists) didNotLoad=\(app.staticTexts["This did not load."].firstMatch.exists) traceBad=\(bad.prefix(4).joined(separator: " | "))")
        scrollThrough(key, maxScreens: maxScreens)
        if controls { useControls(key) }
    }

    /// Every button and slider the web page exposes, used once from the top of the page; the screen is compared before
    /// and after (mean grey difference of the middle of the screen). A tap that leaves the page is undone with Back.
    func useControls(_ key: String, cap: Int = 40) {
        // Back to the top.
        for _ in 0..<3 { app.swipeDown(velocity: .fast) }
        let web = app.webViews.firstMatch
        let buttons = web.buttons.allElementsBoundByIndex
        let sliders = web.sliders.allElementsBoundByIndex
        let fields = web.textFields.allElementsBoundByIndex
        say("CONTROLS \(key) buttons=\(buttons.count) sliders=\(sliders.count) fields=\(fields.count)")
        let title0 = barTitle()
        var i = 0
        for b in buttons.prefix(cap) {
            i += 1
            guard b.exists else { continue }
            let label = b.label.isEmpty ? (b.identifier.isEmpty ? "(no label)" : b.identifier) : b.label
            let before = thumb(XCUIScreen.main.screenshot())
            b.tap()
            usleep(1_200_000)
            let after = thumb(XCUIScreen.main.screenshot())
            let d = diff(before, after)
            let title = barTitle()
            say("CONTROL \(key) button \(i)\t'\(label.prefix(60))'\tframe=\(b.frame)\tchange=\(String(format: "%.1f", d))\tbar='\(title)'")
            shot(String(format: "%@-btn%02d", key, i))
            if title != title0 && !title0.isEmpty {
                let back = app.buttons["Back"].firstMatch
                if back.exists && back.isHittable { back.tap(); sleep(2) }
                let close = app.buttons["Close"].firstMatch
                if barTitle() != title0, close.exists, close.isHittable { close.tap(); sleep(2) }
            }
        }
        for (k, s) in sliders.prefix(10).enumerated() {
            guard s.exists else { continue }
            let before = thumb(XCUIScreen.main.screenshot())
            s.adjust(toNormalizedSliderPosition: 0.85)
            usleep(900_000)
            let d = diff(before, thumb(XCUIScreen.main.screenshot()))
            say("CONTROL \(key) slider \(k + 1)\t'\(s.label.prefix(60))'\tvalue=\(s.value ?? "-")\tchange=\(String(format: "%.1f", d))")
            shot(String(format: "%@-slider%02d", key, k + 1))
        }
    }
}

final class S6CPagesTests: S6CPagesBase {
    func testP2a() { whole("2a") }
    func testP2b() { whole("2b") }
    func testP03() { whole("03") }
    func testP04() { whole("04") }
    func testP05() { whole("05") }
    func testP6a() { whole("6a") }
    func testP6b() { whole("6b") }
    func testP07() { whole("07") }
    func testP08() { whole("08", maxScreens: 260) }
    func testP09() { whole("09", maxScreens: 260) }
    func testP10() { whole("10") }
    func testPab() { whole("ab", maxScreens: 40) }
    func testPpr() { whole("pr", maxScreens: 40) }
    func testPx1() { whole("x1", maxScreens: 40, controls: true) }
    func testPx2() { whole("x2", maxScreens: 40, controls: true) }
    func testPx3() { whole("x3", maxScreens: 40, controls: true) }
    func testPx4() { whole("x4", maxScreens: 40, controls: true) }
    func testPx5() { whole("x5", maxScreens: 40, controls: true) }

    /// The combination the coordinator named: no network and `-uiTestingFirstLaunch`, which the app reads as a first
    /// launch of a build with nothing bundled (App/Shell/AppPaths.swift). What does the owner-to-be see, and can an
    /// essay open?
    func testPFirstLaunchOffline() {
        launch(["-uiTesting", "-uiTestingOffline", "-uiTestingFirstLaunch"], waitHome: false)
        sleep(8)
        shot("firstlaunch-offline-8s")
        tree("firstlaunch-offline", cap: 60, filter: { !$0.contains("WebView") })
        openAddress(Self.pages["6a"]!)
        sleep(10)
        shot("firstlaunch-offline-essay")
        say("FIRSTLAUNCH bar='\(barTitle())' home=\(tab("Home").exists) needsConnection=\(app.staticTexts["The first visit needs a connection."].firstMatch.exists)")
    }
}
