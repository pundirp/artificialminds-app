import XCTest

/// Every screen of the app as UI tests, at the simulators CI chooses (an iPhone, an iPad and the iPhone Duo) and on the
/// Mac (Mac Catalyst, where taps are clicks and the shots are of the app's window), with a
/// screenshot of each kept as an attachment named `<device>-<screen>`, the names the mock's screenshots carry, so CI's
/// pictures pair with the mock's (tools/pairs.py). CI exports the attachments from the .xcresult bundles as PNG files.
///
/// On the Mac a swipe is the mouse wheel (`swipeUpOrScroll`, UITests/TestDevice.swift), and the window stands in for
/// a web view the accessibility tree does not show (`webPage`).
final class JourneyTests: XCTestCase {
    var app: XCUIApplication!

    override func setUp() {
        TestDevice.useMacClicks()   // taps are clicks on the Mac (UITests/TestDevice.swift)
        continueAfterFailure = true
        app = XCUIApplication()
        // A first visit every time: Latest shows "New" on the newest piece, Home shows its introduction.
        app.launchArguments += ["-uiTesting", "-latestLastVisit", "", "-introDismissed", "NO"]
    }

    /// "iphone", "ipad", "duo" or "mac": CI says which (TEST_RUNNER_AM_DEVICE); otherwise the idiom (TestDevice).
    private var device: String { TestDevice.name }

    /// `screen: true` takes the whole screen on the Mac too, for another app (Safari); elsewhere it changes nothing.
    private func shot(_ name: String, screen: Bool = false) {
        let a = XCTAttachment(screenshot: TestDevice.screenshot(app, screen: screen))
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

    /// A tab's button (TestDevice.tab: the iPad's doubled tabs, the Mac's sidebar).
    private func tab(_ name: String) -> XCUIElement { TestDevice.tab(name, in: app) }
    private func show(_ name: String) { TestDevice.show(name, in: app) }

    /// Puts a sheet away: Close where it has one; else a pull down, or Escape on the Mac, which has no pull down.
    private func dismissSheet() {
        let close = app.buttons["Close"].firstMatch
        if close.exists { close.tap(); return }
        #if targetEnvironment(macCatalyst)
        app.typeKey(XCUIKeyboardKey.escape, modifierFlags: [])
        #else
        app.swipeDownOrScroll()
        #endif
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
        show("Latest")
        let row = button(containing: title)
        // On a short screen (the Duo closed) a row further down is not made until it is scrolled to.
        if !row.waitForExistence(timeout: 6) || !row.isHittable {
            for _ in 0..<10 where !(row.exists && row.isHittable) { app.swipeUpOrScroll(velocity: .slow) }
        }
        guard row.exists else { app.dumpOnMac("no Latest row \(title)"); return false }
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
            app.swipeUpOrScroll(velocity: .slow)
            sleep(2)
            shot("01-home-open-also")
            app.swipeDownOrScroll(velocity: .slow)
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
            show(name)
            sleep(4)
            shot("02-\(name.lowercased())")
        }
        show("Gallery")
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
                    dismissSheet()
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
        // Wait until the page is shown (the hidden trace starts "state: shown"): the first load of an essay comes from
        // the network, and on CI it took longer than a fixed wait once (sitting 3, run 2).
        let shown = app.staticTexts.matching(NSPredicate(format: "identifier == 'reader-trace' AND label CONTAINS 'state: shown'")).firstMatch
        _ = shown.waitForExistence(timeout: 45)
        sleep(3)
        shot("03-reader")
        // What the web view did, from the app's hidden trace (AppModel.readerTrace).
        let trace = app.staticTexts["reader-trace"].firstMatch
        note("03-reader-trace", trace.exists ? trace.label : "no trace label")
        // Scroll the essay: the bars hide as in the mock, and the place is saved.
        app.webPage.swipeUpOrScroll(velocity: .slow)
        app.webPage.swipeUpOrScroll(velocity: .slow)
        sleep(2)
        shot("03-reader-scrolled")
        app.webPage.swipeDownOrScroll(velocity: .slow)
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
        for _ in 0..<40 { app.swipeUpOrScroll(velocity: .fast) }
        sleep(2)
        shot("03-reader-foot")
    }

    func testSearch() {
        launch()
        TestDevice.openSearch(in: app)
        if !app.textFields["search-field"].waitForExistence(timeout: 5) { app.dumpOnMac("no search field after Search") }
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
        TestDevice.openSettings(in: app)
        sleep(2)
        shot("07-settings")
        let message = button(containing: "Send a message")
        if message.waitForExistence(timeout: 5) {
            message.tap()
            // The owner's route (NOTES, sitting 7) opens the About page's form in Safari. In a simulator build the test
            // flag's countVisits is off, so the app does not open Safari (on the Mac too: its test build carries AM_TEST_BUILD), whose visit to the live page would be counted
            // (Pundir, 14 December 2026): the address goes to the trace instead.
            let trace = app.staticTexts.matching(NSPredicate(format: "identifier == 'settings-trace' AND label CONTAINS 'send a message: not opened'")).firstMatch
            let traced = trace.waitForExistence(timeout: 5)
            note("07-message-trace", traced ? trace.label : "no trace line")
            XCTAssertTrue(traced, "Send a message does not open Safari in a simulator build")
            if traced { XCTAssertTrue(trace.label.contains("https://artificial-minds.org/about/about.html#write-h"), trace.label) }
            let safari = XCUIApplication(bundleIdentifier: TestDevice.isMac ? "com.apple.Safari" : "com.apple.mobilesafari")
            XCTAssertNotEqual(safari.state, .runningForeground, "Safari stays closed")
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
        #if targetEnvironment(macCatalyst)
        throw XCTSkip("Duo only: the Mac has no orientation")
        #else
        launch()
        XCUIDevice.shared.orientation = .landscapeLeft
        sleep(3)
        shot("11-turned-home")
        guard openLawEssay() else { return XCTFail("no law essay in Latest") }
        let shown = app.staticTexts.matching(NSPredicate(format: "identifier == 'reader-trace' AND label CONTAINS 'state: shown'")).firstMatch
        _ = shown.waitForExistence(timeout: 45)
        sleep(2)
        app.webPage.swipeUpOrScroll(velocity: .slow)
        sleep(2)
        shot("11-turned-reader-scrolled")
        XCUIDevice.shared.orientation = .portrait
        sleep(3)
        shot("11-upright-reader-scrolled")
        #endif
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
        show("Experiments")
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
        app.swipeUpOrScroll(velocity: .slow)
        sleep(3)
        shot("21-reader-ax3")
        let t = app.staticTexts["reader-trace"].firstMatch
        note("21-reader-ax3-trace", t.exists ? t.label : "no trace label")
    }

    /// Sitting 14: how long a first open takes to show its page, measured by the test from the tap, on a fresh launch,
    /// with the test switch (Home's motions stop after 8 s) and without it (-uiTestingTrace only: every motion runs).
    /// The Mirror Search (testers A14, B-23, C-02) and essay 6b (C-19), with a screenshot 1 s after each tap.
    func testFirstPaintTimes() {
        var lines: [String] = []
        for withSwitch in [true, false] {
            let a = XCUIApplication()
            a.launchArguments = withSwitch ? ["-uiTesting", "-introDismissed", "YES"] : ["-uiTestingTrace", "-introDismissed", "YES"]
            a.launch()
            let mode = withSwitch ? "switch" : "live"
            func tabButton(_ n: String) -> XCUIElement { TestDevice.tab(n, in: a) }
            guard tabButton("Home").waitForExistence(timeout: 30) else { XCTFail("no Home"); continue }
            sleep(2)
            /// Milliseconds from the tap until the trace says `word`, polled every 50 ms; -1 if not within 20 s.
            func until(_ id: String, _ word: String) -> Int {
                let start = Date()
                let el = a.staticTexts.matching(NSPredicate(format: "identifier == %@ AND label CONTAINS %@", id, word)).firstMatch
                while Date().timeIntervalSince(start) < 20 {
                    if el.exists { return Int(Date().timeIntervalSince(start) * 1000) }
                    usleep(50_000)
                }
                return -1
            }
            // The Mirror Search. Not on the Mac: there each poll of the trace over the experiment's web page ran past
            // XCTest's query limit (run 49355437640), so the essay below is the Mac's measure.
            #if targetEnvironment(macCatalyst)
            let measureExperiment = false
            #else
            let measureExperiment = true
            #endif
            if measureExperiment { tabButton("Experiments").tap() }
            let row = a.buttons.matching(NSPredicate(format: "label CONTAINS %@", "The Mirror Search")).firstMatch
            if !measureExperiment {
                lines.append("\(mode): the Mirror Search is not measured on the Mac")
            } else if row.waitForExistence(timeout: 10) {
                row.tap()
                let tapped = Date()
                let ms = until("experiment-trace", "state: shown")
                let left = 1.0 - Date().timeIntervalSince(tapped)
                if left > 0 { usleep(UInt32(left * 1_000_000)) }
                shot("24-first-paint-mirror-\(mode)-1s")
                let t = a.staticTexts["experiment-trace"].firstMatch
                lines.append("\(mode) mirror-search: shown \(ms) ms after the tap\n" + (t.exists ? t.label : "no trace"))
                a.buttons["Close"].firstMatch.tap()
                sleep(2)
            } else { lines.append("\(mode): no Mirror Search row") }
            // Essay 6b from Latest.
            tabButton("Latest").tap()
            let r6 = a.buttons.matching(NSPredicate(format: "label CONTAINS %@", "How Attention Works")).firstMatch
            if r6.waitForExistence(timeout: 10) {
                r6.tap()
                let tapped = Date()
                let page = until("reader-trace", "page shown")
                let lifted = until("reader-trace", "cover lifted")
                let left = 1.0 - Date().timeIntervalSince(tapped)
                if left > 0 { usleep(UInt32(left * 1_000_000)) }
                shot("24-first-paint-6b-\(mode)-1s")
                let t = a.staticTexts["reader-trace"].firstMatch
                lines.append("\(mode) 6b: page shown \(page) ms, cover lifted by \(lifted) ms after the tap (polls run one after the other)\n" + (t.exists ? t.label : "no trace"))
            } else { lines.append("\(mode): no 6b row") }
            a.terminate()
        }
        note("24-first-paint-times", lines.joined(separator: "\n\n"))
    }

    /// The toddler essay's Figure 11, new markup on the site (12 December): reached from search as a reader would.
    func testToddlerFigure11() {
        launch()
        TestDevice.openSearch(in: app)
        let field = app.textFields["search-field"]
        field.tap()
        field.typeText("harness saves\n")
        let tip = app.buttons["Continue"]
        if tip.exists { tip.tap() }
        let row = app.buttons.matching(identifier: "search-row").firstMatch
        guard row.waitForExistence(timeout: 10) else { return XCTFail("no row for Figure 11") }
        row.tap()
        let shown = app.staticTexts.matching(NSPredicate(format: "identifier == 'reader-trace' AND label CONTAINS 'cover lifted'")).firstMatch
        _ = shown.waitForExistence(timeout: 30)
        sleep(3)
        shot("25-toddler-figure-11")
        app.webPage.swipeDownOrScroll(velocity: .slow)
        sleep(2)
        shot("25-toddler-figure-11-above")
        let t = app.staticTexts["reader-trace"].firstMatch
        note("25-toddler-figure-11-trace", t.exists ? t.label : "no trace label")
    }

    private func waitShown(_ timeout: TimeInterval = 30) {
        let lifted = app.staticTexts.matching(NSPredicate(format: "identifier == 'reader-trace' AND label CONTAINS 'cover lifted'")).firstMatch
        _ = lifted.waitForExistence(timeout: timeout)
    }

    /// Tester B-03: a Contents jump far down a long page draws at once, with its bar (page 8, "The final reply").
    func testContentsJumpFarDown() {
        launch()
        guard openFromLatest("Your Order Is on the Truck") else { return XCTFail("no essay 8") }
        waitShown()
        let target = app.buttons["The final reply"].firstMatch
        if !app.buttons["Contents"].firstMatch.exists { app.dumpOnMac("no Contents in the reader") }
        if !target.exists { app.buttons["Contents"].firstMatch.tap(); sleep(1) }
        guard target.waitForExistence(timeout: 5) else { return XCTFail("no chapter The final reply") }
        target.tap()
        usleep(700_000)
        shot("26-jump-final-reply-0.7s")
        sleep(2)
        shot("26-jump-final-reply-3s")
        note("26-jump-final-reply", "Back after the jump: \(app.buttons["Back"].firstMatch.exists)")
    }

    /// Testers C-23, D-F08: a book card open in the AI-Future Canon keeps the app's bar and Back.
    func testCanonCardKeepsBack() {
        launch()
        guard openFromLatest("The AI-Future Canon") else { return XCTFail("no Canon") }
        waitShown()
        let card = app.webPage.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Exhalation")).firstMatch
        let link = app.webPage.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Exhalation")).firstMatch
        var tapped = false
        for _ in 0..<30 where !tapped {
            if card.exists && card.isHittable { card.tap(); tapped = true }
            else if link.exists && link.isHittable { link.tap(); tapped = true }
            else { app.webPage.swipeUpOrScroll(velocity: .fast) }
        }
        sleep(2)
        shot("27-canon-card-open")
        let back = app.buttons["Back"].firstMatch
        note("27-canon-card", "card tapped: \(tapped); Back shown: \(back.exists && back.isHittable)")
        XCTAssertTrue(back.exists, "Back while a Canon card is open")
        if back.exists { back.tap(); sleep(2); shot("27-canon-after-back") }
    }

    /// Tester A13: More > Larger keeps the bars, so Larger can be pressed again at once.
    /// The text size is kept between launches, so the test starts from the standard step. At the largest sizes (AX5 in
    /// the ui-matrix hunt) the reader's text is already at its ceiling and Larger is off; a press on it leaves the menu
    /// open. That is not a failure: the menu is closed and the bars must still be there.
    func testLargerKeepsBars() {
        launch(["-textStep", "1"])
        guard openLawEssay() else { return XCTFail("no law essay") }
        waitShown()
        app.webPage.swipeUpOrScroll(velocity: .slow)
        app.webPage.swipeDownOrScroll(velocity: .slow)
        sleep(1)
        var presses = 0
        var atCeiling = false
        for _ in 0..<2 {
            // On the Mac the More menu is a pop-up button and its items are menu items (run 49375033539 pressed none).
            let more = TestDevice.isMac ? app.descendants(matching: .any)["More"].firstMatch : app.buttons["More"].firstMatch
            guard more.waitForExistence(timeout: 3) else { app.dumpOnMac("no More in the reader"); break }
            more.tap()
            let larger = TestDevice.isMac ? app.menuItems["Larger"].firstMatch : app.buttons["Larger"].firstMatch
            guard larger.waitForExistence(timeout: 3) else { app.dumpOnMac("no Larger in More"); break }
            if !larger.isEnabled {
                atCeiling = true
                // Close the menu: Escape on the Mac, else a tap beside it (it opens from the bar's right end).
                if TestDevice.isMac { app.typeKey(XCUIKeyboardKey.escape, modifierFlags: []) }
                else { app.coordinate(withNormalizedOffset: CGVector(dx: 0.03, dy: 0.6)).tap() }
                sleep(1)
                break
            }
            if TestDevice.isMac {
                // A click on a pop-up menu's item waited past its limit in MacTests' M3, so the menu, once seen to
                // hold Larger, closes with Escape and Command-plus (the View menu's Larger) does the press.
                app.typeKey(XCUIKeyboardKey.escape, modifierFlags: [])
                app.typeKey("+", modifierFlags: .command)
            } else {
                larger.tap()
            }
            presses += 1
            sleep(1)
        }
        shot("28-larger-twice")
        let more = TestDevice.isMac ? app.descendants(matching: .any)["More"].firstMatch : app.buttons["More"].firstMatch
        let barsKept = more.waitForExistence(timeout: 3) && (TestDevice.isMac || more.isHittable)
        note("28-larger", "Larger pressed \(presses) times; at the text ceiling: \(atCeiling); More still shown: \(barsKept)")
        XCTAssertTrue(barsKept, "the bars stay after Larger")
        if !atCeiling { XCTAssertEqual(presses, 2, "Larger twice without a scroll") }
    }

    /// Tester C-22: the place is saved as the reader reads, so a quit from the reader keeps it.
    func testPlaceKeptAfterQuitInReader() {
        launch()
        guard openFromLatest("A Likely Story") else { return XCTFail("no A Likely Story") }
        waitShown()
        for _ in 0..<4 { app.webPage.swipeUpOrScroll(velocity: .slow) }
        sleep(4)
        app.terminate()
        let again = XCUIApplication()
        again.launchArguments = ["-uiTesting", "-introDismissed", "YES"]
        again.launch()
        sleep(4)
        let cont = again.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS[c] %@", "Continue reading")).firstMatch
        let shown = cont.waitForExistence(timeout: 8)
        shot("29-continue-after-quit")
        note("29-continue-after-quit", shown ? cont.label : "no Continue reading")
    }

    /// Review R-01: WebKit's page process killed under the reader (as iOS does in the background): the page comes
    /// back in the same reader, and one Back leaves it.
    func testReaderSurvivesProcessKill() {
        launch(["-uiTestingKillWebOnce"])
        guard openLawEssay() else { return XCTFail("no law essay") }
        waitShown()
        sleep(8)
        shot("30-after-process-kill")
        let t = app.staticTexts["reader-trace"].firstMatch
        let label = t.exists ? t.label : ""
        note("30-after-process-kill", label)
        app.buttons["Back"].firstMatch.tap()
        sleep(2)
        XCTAssertFalse(app.buttons["Back"].firstMatch.exists, "one Back leaves the reader (no second copy pushed)")
        shot("30-after-process-kill-back")
    }

    /// Scrolls the page until the element's middle is in the window, clear of the bars, judged by its frame (a web
    /// link reports `isHittable` false on the iPhone SE even on the screen, and fast swipes flew past the card: main's
    /// run 49211965742 swiped 42 times in 140 s and never tapped). Short drags that stop dead, up or down as needed.
    @discardableResult
    private func scrollIntoView(_ e: XCUIElement, in web: XCUIElement, steps: Int = 50) -> Bool {
        guard e.waitForExistence(timeout: 8) else { return false }
        let w = app.windows.firstMatch.frame
        let top = w.minY + w.height * 0.22, bottom = w.maxY - w.height * 0.22
        for _ in 0..<steps {
            guard e.exists else { return false }
            let y = e.frame.midY
            if e.frame.height <= 0 { web.swipeUpOrScroll(velocity: .slow); continue }   // no frame yet: read on
            if y >= top, y <= bottom { return true }
            #if targetEnvironment(macCatalyst)
            // The Mac has no swipe or drag that scrolls: the wheel, toward the element, by about the distance to the
            // band's middle (a fixed step of 900 points jumped over the band both ways, run 49442072978).
            let gap = y - (top + bottom) / 2
            web.macWheel(-max(-900, min(900, gap * 0.8)))
            sleep(1)
            continue
            #endif
            // More than three screens away: a fling. Nearer: a drag of a third of the window that stops dead.
            if abs(y - (y < top ? top : bottom)) > w.height * 3 {
                if y > bottom { web.swipeUp(velocity: .fast) } else { web.swipeDown(velocity: .fast) }
                sleep(1)
                continue
            }
            let from = web.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: y > bottom ? 0.7 : 0.35))
            let to = web.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: y > bottom ? 0.35 : 0.7))
            from.press(forDuration: 0.05, thenDragTo: to, withVelocity: .slow, thenHoldForDuration: 0.3)
        }
        let y = e.frame.midY
        return e.frame.height > 0 && y >= top && y <= bottom
    }

    /// Review R-02: an experiment's link inside essay 2a opens it over the essay; Close returns to the essay. Then
    /// an experiment's "From the essay" line opens the essay.
    func testLinksBetweenEssayAndExperiments() {
        launch()
        guard openFromLatest("Can Artificial Minds Feel") else { return XCTFail("no essay 2a") }
        waitShown()
        let web = app.webPage
        let link = web.links.matching(NSPredicate(format: "label CONTAINS %@", "Mirror Search")).firstMatch
        let tapped = scrollIntoView(link, in: web)
        // By place: isHittable said no for this card on the SE even in view (main's run 49211965742). On the Mac a
        // click on the element itself (a coordinate tap does not reach a Mac Catalyst app).
        if tapped { if TestDevice.isMac { link.tap() } else { link.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap() } }
        let close = app.buttons["Close"].firstMatch
        let opened = close.waitForExistence(timeout: 10)
        sleep(2)
        shot("31-experiment-from-essay")
        if opened { close.tap(); sleep(2) }
        let backToEssay = app.buttons["Back"].firstMatch.exists
        shot("31-after-close")
        var line = ""
        if !backToEssay { app.dumpOnMac("no Back in the reader") }
        if backToEssay { app.buttons["Back"].firstMatch.tap(); sleep(2) }
        show("Experiments")
        let row = button(containing: "The Mirror Search")
        // On the Mac a query into an experiment's web page timed out (run 49414608656), as the first-paint test
        // found before, so the Mac checks the essay-to-experiment half only.
        if TestDevice.isMac {
            line = "not checked on the Mac"
        } else if row.waitForExistence(timeout: 10) {
            if !row.isHittable { for _ in 0..<6 where !row.isHittable { app.swipeUp(velocity: .slow) } }
            row.tap()
            let shownE = app.staticTexts.matching(NSPredicate(format: "identifier == 'experiment-trace' AND label CONTAINS 'state: shown'")).firstMatch
            _ = shownE.waitForExistence(timeout: 20)
            sleep(2)
            // The experiment's own web view: on iPad the essay's web view stays in the tree under the Latest tab and
            // comes first, so webViews.firstMatch is not the experiment (iPad mini, tests-data run 49319324606).
            let fromLabel = NSPredicate(format: "elementType == %d AND label CONTAINS %@",
                                        XCUIElement.ElementType.link.rawValue, "From the essay")
            let page = app.webViews.containing(fromLabel).firstMatch
            let from = app.links.matching(fromLabel).firstMatch
            _ = from.waitForExistence(timeout: 10)
            if scrollIntoView(from, in: page, steps: 20) {
                from.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
                let back = app.buttons["Back"].firstMatch.waitForExistence(timeout: 20)
                sleep(2)
                shot("31-essay-from-experiment")
                line = "From the essay opened the essay: \(back)"
            } else { line = "no From the essay link in view (exists \(from.exists), frame \(from.exists ? "\(from.frame)" : "-"))" }
        } else { line = "no Mirror Search row on Experiments" }
        note("31-links", "link tapped: \(tapped); experiment opened: \(opened); Back to the essay after Close: \(backToEssay); \(line)")
        print("LINKS-31 link in view \(tapped) (frame \(link.exists ? "\(link.frame)" : "-")); opened \(opened); back \(backToEssay); \(line)")
        XCTAssertTrue(tapped, "The Mirror Search's card is brought into view in the essay")
        XCTAssertTrue(opened, "The Mirror Search opens from the essay")
        XCTAssertTrue(backToEssay, "Close returns to the essay")
        // Tester A retest R2-a-01: the link was a dead tap; this test noted it and asserted nothing.
        if !TestDevice.isMac { XCTAssertTrue(line.hasSuffix("true"), "From the essay opens the essay: \(line)") }
    }

    /// Review R-08: Share, close the sheet, Share again: the sheet comes again.
    func testShareTwice() {
        launch()
        guard openLawEssay() else { return XCTFail("no law essay") }
        waitShown()
        var shown = 0
        for i in 1...2 {
            app.buttons["Share"].firstMatch.tap()
            // The activity view, or on the Mac the share menu (TestDevice.shareSheetShown).
            if TestDevice.shareSheetShown(in: app) { shown += 1 }
            sleep(1)
            shot("32-share-\(i)")
            let close = app.buttons["Close"].firstMatch
            if close.exists { close.tap() } else if TestDevice.isMac {
                app.typeKey(XCUIKeyboardKey.escape, modifierFlags: [])   // a menu or popover goes on Escape
            } else { app.swipeDownOrScroll(velocity: .fast) }
            sleep(2)
        }
        note("32-share", "share sheet shown \(shown) of 2 times")
        XCTAssertEqual(shown, 2)
    }

    /// Review R-11: a search landing on the Privacy page opens at the sentence.
    func testSearchLandsOnPrivacy() {
        launch()
        TestDevice.openSearch(in: app)
        let field = app.textFields["search-field"]
        field.tap()
        field.typeText("cookies\n")
        let tip = app.buttons["Continue"]
        if tip.exists { tip.tap() }
        let row = app.buttons.matching(identifier: "search-row").firstMatch
        guard row.waitForExistence(timeout: 10) else { return note("33-privacy-landing", "no row for cookies") }
        let said = row.label
        row.tap()
        waitShown()
        sleep(3)
        shot("33-privacy-landing")
        let t = app.staticTexts["reader-trace"].firstMatch
        note("33-privacy-landing", "row: \(said)\n" + (t.exists ? t.label : "no trace"))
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
