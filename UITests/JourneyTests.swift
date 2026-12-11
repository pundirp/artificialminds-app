import XCTest

/// Every screen of the app as UI tests, at the simulators CI chooses (an iPhone, an iPad and the iPhone Duo), with a
/// screenshot of each kept as an attachment named `<device>-<screen>`, the names the mock's screenshots carry, so CI's
/// pictures pair with the mock's (tools/pairs.py). CI exports the attachments from the .xcresult bundles as PNG files.
final class JourneyTests: XCTestCase {
    var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = true
        app = XCUIApplication()
        // A first visit every time: Latest shows "New" on the newest piece, Home shows its introduction.
        app.launchArguments += ["-uiTesting", "-latestLastVisit", "", "-introDismissed", "NO"]
    }

    /// "iphone", "ipad" or "duo": CI says which (TEST_RUNNER_AM_DEVICE); otherwise the idiom.
    private var device: String {
        if let d = ProcessInfo.processInfo.environment["AM_DEVICE"], !d.isEmpty { return d }
        return UIDevice.current.userInterfaceIdiom == .pad ? "ipad" : "iphone"
    }

    private func shot(_ name: String) {
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = "\(device)-\(name)"
        a.lifetime = .keepAlways
        add(a)
    }

    private func note(_ name: String, _ text: String) {
        let t = XCTAttachment(string: text)
        t.name = "\(device)-\(name)"
        t.lifetime = .keepAlways
        add(t)
    }

    /// A tab's button. On the iPad (iOS 27) the floating tab bar exposes each tab twice, as a cell
    /// and as a button, so the query takes the first match (sitting 2, CI run 1).
    private func tab(_ name: String) -> XCUIElement {
        let inBar = app.tabBars.buttons[name]
        return inBar.exists ? inBar.firstMatch : app.buttons[name].firstMatch
    }

    private func launch(_ extra: [String] = []) {
        app.launchArguments += extra
        app.launch()
        XCTAssertTrue(tab("Home").waitForExistence(timeout: 30))
    }

    private func button(containing text: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }

    private func openLawEssay() -> Bool { openFromLatest("Artificial Minds and the Law") }

    private func openFromLatest(_ title: String) -> Bool {
        tab("Latest").tap()
        let row = button(containing: title)
        guard row.waitForExistence(timeout: 10) else { return false }
        row.tap()
        return true
    }

    func testHome() {
        launch()
        sleep(4)
        shot("01-home")
        let band = button(containing: "Can Artificial Minds Feel")
        if band.waitForExistence(timeout: 5) {
            band.tap()
            // The opening as frames: the band grows, the slice fades, the words come in (700 ms).
            for i in 1...6 { shot(String(format: "13-opening-%02d", i)); usleep(120_000) }
            sleep(2)
            shot("01-home-open")
            // "Also in this project", the website's short card (sitting 13), further down the open card.
            app.swipeUp(velocity: .slow)
            sleep(2)
            shot("01-home-open-also")
            app.swipeDown(velocity: .slow)
            sleep(1)
            // Card 4's hand and card 6's lamp move while their card is open.
            let manor = button(containing: "Who Killed Aldous Finch")
            if manor.waitForExistence(timeout: 3) {
                manor.tap()
                sleep(2)
                for i in 1...4 { shot(String(format: "14-card6-lamp-%02d", i)); usleep(700_000) }
            }
        }
    }

    /// Cards 2 to 10 opened one after another, four frames of each drawing 0.7 s apart, so every card motion is
    /// seen (tools/strip.py makes the strips). Named <device>-17-cardN-NN.
    func testCardMotions() {
        launch()
        sleep(3)
        let titles = [2: "Can Artificial Minds Feel", 3: "Who Learns Faster", 4: "A Likely Story", 5: "A Talking Machine",
                      6: "Who Killed Aldous Finch", 7: "The AI-Future Canon", 8: "Your Order Is on the Truck",
                      9: "Folding a Protein", 10: "Same Camera"]
        for n in 2...10 {
            let band = button(containing: titles[n]!)
            guard band.waitForExistence(timeout: 5) else {
                note(String(format: "17-card%02d-missing", n), "no band for card \(n)")
                continue
            }
            band.tap()
            sleep(2)   // the opening (700 ms) and the drawing's pictures
            for i in 1...4 { shot(String(format: "17-card%02d-%02d", n, i)); usleep(700_000) }
        }
    }

    /// Tester A01: band 3 opened while card 2 is open (with and without the test's animation stop).
    func testHomeCardAfterCard() {
        launch()
        sleep(3)
        for title in ["Still Point", "Can Artificial Minds Feel", "Who Learns Faster"] {
            let b = button(containing: title)
            if b.waitForExistence(timeout: 5) { b.tap() }
            sleep(1)
        }
        sleep(2)
        shot("20-home-card-after-card")
    }

    func testTabsAndViewer() {
        launch()
        for name in ["Latest", "Gallery", "Experiments"] {
            tab(name).tap()
            sleep(4)
            shot("02-\(name.lowercased())")
        }
        tab("Gallery").tap()
        let today = app.buttons["gallery-today"].firstMatch
        if today.waitForExistence(timeout: 5) {
            today.tap()
            sleep(4)
            shot("06-viewer")
            // The share sheet with the picture's preview (sitting 13).
            let more = app.buttons["More"].firstMatch
            if more.waitForExistence(timeout: 3) {
                more.tap()
                let share = app.buttons["Share"].firstMatch
                if share.waitForExistence(timeout: 3) {
                    share.tap()
                    sleep(4)
                    shot("06-viewer-share")
                    let close = app.buttons["Close"].firstMatch
                    if close.exists { close.tap() } else { app.swipeDown() }
                    sleep(2)
                }
            }
            if app.buttons["Close"].firstMatch.exists { app.buttons["Close"].firstMatch.tap() }
        }
    }

    func testReader() {
        launch()
        guard openLawEssay() else { return XCTFail("no law essay in Latest") }
        // The hand-over from cover to page, as a strip of frames (tools/strip.py puts them side by side).
        for i in 1...10 {
            shot(String(format: "12-handover-%02d", i))
            usleep(250_000)
        }
        // Wait until the page is shown (the hidden trace ends "state: shown"): the first load of an essay comes from
        // the network, and on CI it took longer than a fixed wait once (sitting 3, run 2).
        let shown = app.staticTexts.matching(NSPredicate(format: "identifier == 'reader-trace' AND label CONTAINS 'state: shown'")).firstMatch
        _ = shown.waitForExistence(timeout: 45)
        sleep(3)
        shot("03-reader")
        // What the web view did, from the app's hidden trace (AppModel.readerTrace).
        let trace = app.staticTexts["reader-trace"].firstMatch
        note("03-reader-trace", trace.exists ? trace.label : "no trace label")
        // Scroll the essay: the bars hide as in the mock, and the place is saved.
        app.webViews.firstMatch.swipeUp(velocity: .slow)
        app.webViews.firstMatch.swipeUp(velocity: .slow)
        sleep(2)
        shot("03-reader-scrolled")
        app.webViews.firstMatch.swipeDown(velocity: .slow)
        sleep(2)
        note("03-reader-trace-after-scroll", trace.exists ? trace.label : "no trace label")
        let contents = app.buttons["Contents"].firstMatch
        XCTAssertTrue(contents.waitForExistence(timeout: 5), "Contents button")
        // On the iPad, Contents already stands open as a column (sitting 9); elsewhere the button opens the sheet.
        if !app.buttons["The arguments"].firstMatch.exists { contents.tap() }
        sleep(2)
        shot("03-reader-contents")
        let chapter = app.buttons["The arguments"].firstMatch
        if chapter.waitForExistence(timeout: 3) {
            chapter.tap()
            sleep(2)
            shot("03-reader-chapter")
        }
        // The page's foot: its own links with the website's arrow, no site menu or share button (sitting 13).
        for _ in 0..<40 { app.swipeUp(velocity: .fast) }
        sleep(2)
        shot("03-reader-foot")
    }

    func testSearch() {
        launch()
        app.buttons["Search"].firstMatch.tap()
        app.textFields["search-field"].tap()
        app.textFields["search-field"].typeText("thermostat")
        sleep(1)
        shot("04-search")
        XCTAssertTrue(app.staticTexts["1 result"].waitForExistence(timeout: 5))
        // Sentences: "toddler" finds 8 lines on 4 pages, as the website's own search does (sitting 8).
        let field = app.textFields["search-field"]
        field.tap()
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 12) + "toddler\n")
        XCTAssertTrue(app.staticTexts["8 results"].waitForExistence(timeout: 5))
        let tip = app.buttons["Continue"]
        if tip.exists { tip.tap() }
        sleep(1)
        shot("04-search-sentences")
        // A sentence opens the reader at that sentence.
        // The third line ("On that measure the toddler wins by a mile."), far enough down the page to see the jump.
        let rows = app.buttons.matching(identifier: "search-row")
        let row = rows.count > 2 ? rows.element(boundBy: 2) : rows.element(boundBy: 0)
        guard row.waitForExistence(timeout: 5) else { return XCTFail("no sentence row") }
        let said = row.label
        row.tap()
        let shown = app.staticTexts.matching(NSPredicate(format: "identifier == 'reader-trace' AND label CONTAINS 'state: shown'")).firstMatch
        _ = shown.waitForExistence(timeout: 45)
        sleep(4)
        shot("04-search-landed")
        let t = app.staticTexts["reader-trace"].firstMatch
        note("04-search-landed", "row: \(said)\n" + (t.exists ? t.label : "no trace label"))
    }

    func testSettingsAndMessage() {
        launch()
        app.buttons["Settings"].firstMatch.tap()
        sleep(2)
        shot("07-settings")
        let message = button(containing: "Send a message")
        if message.waitForExistence(timeout: 5) {
            message.tap()
            // The owner's route (NOTES, sitting 7): the About page's form opens in Safari.
            let safari = XCUIApplication(bundleIdentifier: "com.apple.mobilesafari")
            _ = safari.wait(for: .runningForeground, timeout: 20)
            // Safari's first launch on a fresh simulator draws black for a while (sitting 7): wait for the page.
            _ = safari.webViews.firstMatch.waitForExistence(timeout: 40)
            sleep(6)
            // Facts only, read once (a list of Safari's buttons failed as they changed under the query, sitting 8).
            note("07-message-safari", "web view: \(safari.webViews.firstMatch.exists)")
            shot("07-message")
        }
    }

    func testOfflineFirstLaunchUsesTheBundledIndex() {
        app.launchArguments += ["-uiTestingOffline"]
        app.launch()
        sleep(3)
        shot("05-offline")
        XCTAssertTrue(app.staticTexts["No connection. What is kept still opens."].waitForExistence(timeout: 10))
    }

    /// The iPhone Duo closed, upright and turned (the simulator cannot be unfolded from a test: NOTES, sitting 4).
    func testDuoPostures() throws {
        guard device == "duo" else { throw XCTSkip("Duo only") }
        launch()
        XCUIDevice.shared.orientation = .landscapeLeft
        sleep(3)
        shot("11-turned-home")
        guard openLawEssay() else { return XCTFail("no law essay in Latest") }
        let shown = app.staticTexts.matching(NSPredicate(format: "identifier == 'reader-trace' AND label CONTAINS 'state: shown'")).firstMatch
        _ = shown.waitForExistence(timeout: 45)
        sleep(2)
        app.webViews.firstMatch.swipeUp(velocity: .slow)
        sleep(2)
        shot("11-turned-reader-scrolled")
        XCUIDevice.shared.orientation = .portrait
        sleep(3)
        shot("11-upright-reader-scrolled")
    }

    /// The top of the page as the owner asked (sitting 8): no line, no space, the companion line after the date.
    /// The law essay is in testReader; here an essay whose line sits under its byline, and an experiment.
    func testTopOfPages() {
        launch()
        guard openFromLatest("How Attention Works") else { return XCTFail("no essay 6b in Latest") }
        usleep(400_000)
        shot("19-top-essay-6b-cover")   // the cover, before the page (sitting 12)
        let shown = app.staticTexts.matching(NSPredicate(format: "identifier == 'reader-trace' AND label CONTAINS 'state: shown'")).firstMatch
        _ = shown.waitForExistence(timeout: 45)
        sleep(3)
        shot("19-top-essay-6b")
        let t6 = app.staticTexts["reader-trace"].firstMatch
        note("19-top-essay-6b-trace", t6.exists ? t6.label : "no trace label")
        app.buttons["Back"].firstMatch.tap()
        sleep(2)
        // A one-line title (sitting 10: the cover's lines against the page's).
        if openFromLatest("A Likely Story") {
            usleep(400_000)
            shot("19-top-essay-4-cover")
            _ = shown.waitForExistence(timeout: 45)
            sleep(3)
            shot("19-top-essay-4")
            let t4 = app.staticTexts["reader-trace"].firstMatch
            note("19-top-essay-4-trace", t4.exists ? t4.label : "no trace label")
            app.buttons["Back"].firstMatch.tap()
            sleep(2)
        }
        tab("Experiments").tap()
        let row = button(containing: "Human or Machine")
        guard row.waitForExistence(timeout: 10) else { return XCTFail("no experiment row") }
        row.tap()
        sleep(10)
        shot("19-top-experiment")
    }

    /// Tester B-18: the essay's text follows the largest accessibility size (to the reader's ceiling of 135 percent).
    func testReaderAtAX3() {
        launch(["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        guard openLawEssay() else { return XCTFail("no law essay") }
        let shown = app.staticTexts.matching(NSPredicate(format: "identifier == 'reader-trace' AND label CONTAINS 'state: shown'")).firstMatch
        _ = shown.waitForExistence(timeout: 45)
        app.swipeUp(velocity: .slow)
        sleep(3)
        shot("21-reader-ax3")
        let t = app.staticTexts["reader-trace"].firstMatch
        note("21-reader-ax3-trace", t.exists ? t.label : "no trace label")
    }

    /// Testers A14, C-02, B-23: The Mirror Search drawn (not a blank page) after 8 s.
    func testMirrorSearchDrawn() {
        launch()
        tab("Experiments").tap()
        let row = button(containing: "The Mirror Search")
        guard row.waitForExistence(timeout: 10) else { return XCTFail("no Mirror Search") }
        row.tap()
        sleep(8)
        shot("22-mirror-search")
    }

    /// Tester C-19: the reader as the owner sees it, with no test switch (animations running).
    func testReaderWithoutTestSwitch() {
        let plain = XCUIApplication()
        plain.launch()
        XCTAssertTrue(plain.tabBars.buttons["Latest"].firstMatch.waitForExistence(timeout: 30) || plain.buttons["Latest"].firstMatch.exists)
        let latest = plain.tabBars.buttons["Latest"].exists ? plain.tabBars.buttons["Latest"].firstMatch : plain.buttons["Latest"].firstMatch
        latest.tap()
        let row = plain.buttons.matching(NSPredicate(format: "label CONTAINS %@", "How Attention Works")).firstMatch
        guard row.waitForExistence(timeout: 10) else { return XCTFail("no 6b row") }
        row.tap()
        sleep(9)
        shot("23-reader-live")
    }

    func testReaderSlow() {
        launch(["-uiTestingNetSlow"])
        // The mock's pair uses this essay: the mock keeps the newest three by itself, so they never look slow.
        guard openFromLatest("How Attention Works") else { return XCTFail("no law essay in Latest") }
        sleep(5)
        shot("08-reader-slow")
        let t = app.staticTexts["reader-trace"].firstMatch
        note("08-reader-slow-trace", t.exists ? t.label : "no trace label")
    }

    func testReaderFailed() {
        launch(["-uiTestingNetFail"])
        guard openFromLatest("How Attention Works") else { return XCTFail("no law essay in Latest") }
        // The line comes when WebKit gives up (in sitting 6 runs, after the 5-second shot): wait for it, then take it.
        let start = Date()
        let shown = app.staticTexts["This did not load."].waitForExistence(timeout: 20)
        sleep(1)
        shot("08-reader-failed")
        let t = app.staticTexts["reader-trace"].firstMatch
        note("08-reader-failed-trace", "line after \(Int(Date().timeIntervalSince(start))) s\n" + (t.exists ? t.label : "no trace label"))
        XCTAssertTrue(shown)
    }
}
