import XCTest

/// The second fixer's retest round (branch fix-shell-2, 12 December 2026): the viewer, Home and lists, keys outside the
/// reader and the accessibility audits, from the testers' RETEST.txt files. Screenshots and notes `<device>-R<id>-…`.
final class ShellRetestTests: XCTestCase {
    var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = true
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication()
        app.launchArguments += ["-uiTesting", "-latestLastVisit", "", "-introDismissed", "YES"]
    }

    override func tearDown() {
        XCUIDevice.shared.orientation = .portrait
        super.tearDown()
    }

    private var device: String {
        if let d = ProcessInfo.processInfo.environment["AM_DEVICE"], !d.isEmpty { return d }
        return UIDevice.current.userInterfaceIdiom == .pad ? "ipad" : "iphone"
    }
    private var isPad: Bool { UIDevice.current.userInterfaceIdiom == .pad }

    private func shot(_ name: String) {
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = "\(device)-R\(name)"
        a.lifetime = .keepAlways
        add(a)
    }

    private func note(_ name: String, _ text: String) {
        let t = XCTAttachment(string: text)
        t.name = "\(device)-R\(name)"
        t.lifetime = .keepAlways
        add(t)
    }

    private func tab(_ name: String) -> XCUIElement {
        let inBar = app.tabBars.buttons[name]
        return inBar.exists ? inBar.firstMatch : app.buttons[name].firstMatch
    }

    private func any(_ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

    private func launch(_ extra: [String] = []) {
        app.launchArguments += extra
        app.launch()
        XCTAssertTrue(tab("Home").waitForExistence(timeout: 40))
    }

    private func trace() -> String {
        let a = app.staticTexts["app-trace"].firstMatch
        return a.exists ? a.label : ""
    }

    private func traceLines(_ containing: String) -> [String] {
        trace().split(separator: "\n").map(String.init).filter { $0.contains(containing) }
    }

    private func shownPicture() -> XCUIElement? {
        let screen = app.windows.firstMatch.frame
        let all = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'viewer-picture-'"))
        for k in 0..<min(all.count, 6) {
            let e = all.element(boundBy: k)
            if e.frame.width > 10, e.frame.midX > screen.minX, e.frame.midX < screen.maxX { return e }
        }
        return nil
    }

    /// The gallery's first picture cell, as tester B opened the viewer (not Today's picture).
    private func openViewerFromCell() -> Bool {
        tab("Gallery").tap()
        sleep(3)
        app.swipeUp(velocity: .slow)
        sleep(1)
        let cells = app.scrollViews.firstMatch.buttons.allElementsBoundByIndex
            .filter { $0.exists && $0.isHittable && $0.frame.height > 60 && $0.identifier != "gallery-today" }
        guard let first = cells.first else { return false }
        first.tap()
        sleep(3)
        return any("viewer-close").waitForExistence(timeout: 5)
    }

    private func shareSheetShown() -> Bool {
        app.otherElements["ActivityListView"].firstMatch.exists || app.collectionViews["ActivityListView"].firstMatch.exists
            || app.otherElements["PopoverDismissRegion"].firstMatch.exists
    }

    private func dismissShareSheet() {
        if app.otherElements["PopoverDismissRegion"].firstMatch.exists {
            app.otherElements["PopoverDismissRegion"].firstMatch.tap()
        } else {
            let close = app.navigationBars.buttons.matching(NSPredicate(format: "label == 'Close'")).firstMatch
            if close.exists { close.tap() } else { app.swipeDown(velocity: .fast) }
        }
        sleep(2)
    }

    private func audit(_ name: String) {
        var lines: [String] = []
        do {
            try app.performAccessibilityAudit(for: .all) { issue in
                var l = "[\(issue.auditType.rawValue)] \(issue.compactDescription)"
                if let e = issue.element { l += " | '\(e.label.prefix(80))' id='\(e.identifier)' type=\(e.elementType.rawValue) \(e.frame)" }
                lines.append(l)
                return true
            }
        } catch {
            lines.append("audit threw: \(error)")
        }
        note(name, "\(lines.count) issues\n" + lines.joined(separator: "\n"))
    }

    // MARK: Viewer

    /// R2-a-06, B-08 (B retest), B-07, R2-B-02, R2-C-01: in the viewer opened from a cell, after the note and a Copy
    /// link (the testers' steps): a double tap at a point of the picture zooms, a pinch zooms, the right arrow key shows
    /// the next picture, More raises no keyboard, Share hands the share sheet to the system at once (the app's trace),
    /// Escape closes.
    #if AM_ISOLATED_REGRESSION
    func testViewerZoomKeysShare() throws {
        throw XCTSkip("Isolated simulator excludes system handoffs. Retest separately.")
    }
    #else
    func testViewerZoomKeysShare() {
        launch()
        XCTAssertTrue(openViewerFromCell(), "the viewer opens from a gallery cell")
        guard let pic = shownPicture() else { return XCTFail("no picture in the viewer") }
        let before = pic.frame
        shot("V-1-open")
        let about = any("viewer-about")
        if about.exists && about.isHittable { about.tap(); sleep(1); about.tap(); sleep(1) }
        // Copy link, as tester A did just before the double tap.
        let more = app.buttons["More"].firstMatch
        more.tap()
        sleep(1)
        let keyboardsWithMenu = app.keyboards.count
        shot("V-2-more-menu")
        let copy = app.buttons["Copy link"].firstMatch
        if copy.waitForExistence(timeout: 3) { copy.tap() }
        sleep(1)
        // Double tap at a point of the picture (tester A's coordinate tap), not on the element's centre.
        let point = app.windows.firstMatch.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: before.midX, dy: before.minY + before.height * 0.42))
        point.doubleTap()
        sleep(1)
        shot("V-3-double-tap")
        let zoomed = pic.frame
        point.doubleTap()
        sleep(1)
        let back = pic.frame
        // XCUITest's pinch puts both fingers 14 points apart and spreads them to 14 times the scale (run 49405681793's
        // synthesized event: 14 to 35 points for 2.5). On the iPad simulators 2.5 zoomed the picture by 1.09 and ShellTests'
        // 2.2 by 1.02, while the iPhone reached 2.38 and 2.0: worked out from those four, the iPad's pinch starts only once
        // the fingers are about 30 points apart, so the zoom counts from there. A scale of 6 spreads the fingers to 85
        // points, still a small pinch for a hand; the viewer's own limit is 4.
        pic.pinch(withScale: 6, velocity: 2)
        sleep(1)
        shot("V-4-pinch")
        let pinched = pic.frame
        pic.doubleTap()
        sleep(1)
        if pinched.width <= before.width * 1.3 {
            // Diagnosis only, when the pinch did not zoom: a slower pinch, recorded, then back to the whole picture.
            pic.pinch(withScale: 6, velocity: 0.5)
            sleep(1)
            note("V-zoom-slow", "slow pinch \(pic.frame)")
            if pic.frame.width > before.width + 2 { pic.doubleTap(); sleep(1) }
        }
        note("V-zoom", "keyboards with the menu: \(keyboardsWithMenu)\nbefore \(before)\ndouble tap \(zoomed)\nsecond double tap \(back)\npinch \(pinched)")
        XCTAssertEqual(keyboardsWithMenu, 0, "More raises no keyboard")
        XCTAssertGreaterThan(zoomed.width, before.width * 1.5, "a double tap zooms")
        XCTAssertEqual(back.width, before.width, accuracy: 2, "a second double tap goes back")
        XCTAssertGreaterThan(pinched.width, before.width * 1.3, "a pinch zooms")

        // Keys: what arrives, and what it does.
        let first = shownPicture()?.identifier ?? ""
        app.typeKey(XCUIKeyboardKey.rightArrow, modifierFlags: [])
        sleep(2)
        let second = shownPicture()?.identifier ?? ""
        shot("V-5-right-arrow")
        app.typeKey(XCUIKeyboardKey.leftArrow, modifierFlags: [])
        sleep(2)
        app.typeKey("a", modifierFlags: [])
        sleep(1)

        // Share, from More, twice (a popover at More on an iPad). The first share sheet after a simulator boots waits for
        // the system's sharing service to start. On the iPad mini, booted for its own CI step, it came after 18 s (run
        // 49405681793) and 30.5 s (run 49437175557), and the second sheet in the same viewer after 1.6 s; on the iPad Pro
        // in the narrow run, 12.2 s and then 5.1 s; on the mini in run 49460840330, 9.4 s and then 6.1 s. The app's own
        // part was 21 to 93 ms every time, and both presses run the same code in the app. So the first sheet is held to
        // 60 s and the second to 20 s, both recorded, and the app's own part to the strict limit below.
        // A second Share must work as well (review R-08).
        let firstShareTime = shareFromMore(more, wait: 60, tag: "V-6a-share-first", escape: false)
        let shareTime = shareFromMore(more, wait: 20, tag: "V-6-share", escape: true)
        note("V-share", "share sheet after \(String(format: "%.1f", firstShareTime)) s, then \(String(format: "%.1f", shareTime)) s by the test's clock (-1: not within its limit)")
        XCTAssertGreaterThanOrEqual(firstShareTime, 0, "the first Share shows the share sheet")
        XCTAssertGreaterThanOrEqual(shareTime, 0, "Share shows the share sheet")

        // Escape closes the viewer.
        sleep(1)
        app.typeKey(XCUIKeyboardKey.escape, modifierFlags: [])
        sleep(2)
        let closed = !any("viewer-close").exists
        shot("V-7-escape")
        note("V-keys", "right arrow: \(first) -> \(second)\nviewer closed by Escape: \(closed)\ntrace:\n" + traceLines("key").joined(separator: "\n"))
        if device != "duo" { XCTAssertNotEqual(first, second, "the right arrow key shows the next picture") }
        if !traceLines("key arrived: code 41").isEmpty { XCTAssertTrue(closed, "Escape arrived, so it closes the viewer") }
        if any("viewer-close").exists { any("viewer-close").tap(); sleep(2) }

        // Timed by the app's trace ("share asked at", "share presenting at", "share presented at": milliseconds of the
        // wall clock, ShareAnchor.clock), read once the viewer is closed. The test's own clock above also holds XCUITest's
        // tap, which finds the button, checks for interruptions and waits for the app to settle (3.2 to 5.4 s with the
        // sheet already up at the first look, runs 48966743799, 49368820228 and 49390093125). By the trace, the app hands
        // the sheet to UIKit 32 ms after the press, and the system's share sheet then takes 2.4 to 3.1 s to come on the
        // CI's simulators (narrow run 49398345268), well under a second on a phone, and 6.1 s for a second sheet on the
        // iPad mini (run 49460840330, app part 72 ms). From "presenting" to "presented" UIKit presents and the sharing
        // service builds the sheet; the app's only code on the way is the share item's callbacks, which return at once
        // (the header's picture loads later, capped at 1 s, while the sheet is already up). So the app's own part is held
        // to the tester's "at once" (under 1 s: no wait for the picture, R2-C-07) on both presses, and the system's part
        // to 60 s for the first sheet and 20 s for the second, which a slow simulator meets and a hang does not.
        let all = shareTraceAll()
        print("V-share: test clock \(String(format: "%.2f", firstShareTime)) s and \(String(format: "%.2f", shareTime)) s, app "
              + all.map { "\($0.own) ms own, \($0.whole) ms in all" }.joined(separator: "; ") + "; "
              + traceLines("share ").suffix(6).joined(separator: " | "))
        XCTAssertEqual(all.count, 2, "the app's trace holds both presses of Share and both sheets' arrival")
        for t in all { XCTAssertLessThan(t.own, 1000, "the app hands the share sheet to the system at once") }
        if let first = all.first, all.count == 2 {
            XCTAssertLessThan(first.whole - first.own, 60000, "the system's first share sheet after the simulator boots is up within 60 s")
        }
        if let last = all.last, all.count == 2 {
            XCTAssertLessThan(last.whole - last.own, 20000, "the system's second share sheet is up within 20 s on a simulator")
        }
    }
    #endif

    /// More, then Share; waits up to `wait` seconds for the system's sheet, takes a shot, closes the sheet (by Escape
    /// first when `escape`, which is recorded). Returns the seconds by the test's clock, or -1.
    private func shareFromMore(_ more: XCUIElement, wait: Double, tag: String, escape: Bool) -> Double {
        more.tap()
        sleep(1)
        let share = app.buttons["Share"].firstMatch
        var shareTime = -1.0
        guard share.waitForExistence(timeout: 3) else { return shareTime }
        let t0 = Date()
        share.tap()
        while Date().timeIntervalSince(t0) < wait {
            if shareSheetShown() { shareTime = Date().timeIntervalSince(t0); break }
            usleep(100_000)
        }
        shot(tag)
        if shareTime >= 0 {
            var closed = false
            if escape {
                // Escape on a share sheet: recorded (the system's sheet).
                app.typeKey(XCUIKeyboardKey.escape, modifierFlags: [])
                sleep(2)
                closed = !shareSheetShown()
                note("V-share-escape", "share sheet closed by Escape: \(closed)")
            }
            if !closed { dismissShareSheet() }
        }
        return shareTime
    }

    /// Every Share in the app's trace, in order: from "share asked" to "share presenting" (the app's own part) and to
    /// "share presented" (the whole, with the system's sheet), in milliseconds.
    private func shareTraceAll() -> [(own: Int, whole: Int)] {
        func ms(_ line: String, _ word: String) -> Int? {
            guard let r = line.range(of: word + " at ") else { return nil }
            return Int(line[r.upperBound...].prefix { $0.isNumber })
        }
        var out: [(own: Int, whole: Int)] = []
        var asked: Int?, presenting: Int?
        for l in traceLines("share ") {
            if let v = ms(l, "share asked") {
                asked = v; presenting = nil
            } else if let v = ms(l, "share presenting"), asked != nil {
                presenting = v
            } else if let v = ms(l, "share presented"), let a = asked, let p = presenting, p >= a, v >= p {
                out.append((p - a, v - a))
                asked = nil; presenting = nil
            }
        }
        return out
    }

    // MARK: Keys outside the reader

    /// B-19: Escape on Settings and on search, and what the app receives of the keys XCUITest sends.
    func testEscapeOutsideReader() {
        launch()
        sleep(2)
        app.buttons["Menu"].firstMatch.tap()
        app.buttons["Settings"].firstMatch.tap()
        let done = app.buttons["Done"].firstMatch
        XCTAssertTrue(done.waitForExistence(timeout: 5))
        sleep(2)
        app.typeKey("a", modifierFlags: [])
        sleep(1)
        app.typeKey(XCUIKeyboardKey.escape, modifierFlags: [])
        sleep(2)
        let settingsClosed = !done.exists
        shot("K-1-settings-after-escape")
        if done.exists { done.tap(); sleep(2) }
        app.buttons["Search"].firstMatch.tap()
        let field = app.textFields["search-field"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        sleep(2)
        app.typeKey(XCUIKeyboardKey.escape, modifierFlags: [])
        sleep(2)
        let searchClosed = !field.exists
        shot("K-2-search-after-escape")
        if field.exists { app.buttons["Close search"].firstMatch.tap(); sleep(2) }
        note("K-escape", "Settings closed by Escape: \(settingsClosed)\nsearch closed by Escape: \(searchClosed)\ntrace:\n"
             + traceLines("key").joined(separator: "\n"))
        if traceLines("key arrived: code 41").count > 0 { XCTAssertTrue(settingsClosed, "Escape arrived, so it closes Settings") }
    }

    // MARK: Home

    /// R2-B-07, B-16, B-17: no title breaks inside a word. Every band reports, in the app's trace, the width its number
    /// and longest word need and the width it has. Default size, turned (a phone's split layout is a 600-point-wide
    /// window's), XXXL and AX3.
    func testHomeWordsFit() {
        let sizes: [(String, String?)] = [("default", nil), ("xxxl", "UICTContentSizeCategoryXXXL"),
                                          ("ax3", "UICTContentSizeCategoryAccessibilityXL")]
        for (tag, size) in sizes {
            app = XCUIApplication()
            app.launchArguments += ["-uiTesting", "-latestLastVisit", "", "-introDismissed", "YES"]
            if let size { app.launchArguments += ["-UIPreferredContentSizeCategoryName", size] }
            app.launch()
            _ = tab("Home").waitForExistence(timeout: 40)
            sleep(3)
            shot("H-\(tag)-1-home")
            var lines = traceLines("words need")
            if !isPad || tag == "default" {
                XCUIDevice.shared.orientation = .landscapeLeft
                sleep(3)
                shot("H-\(tag)-2-turned")
                lines += traceLines("words need")
                XCUIDevice.shared.orientation = .portrait
                sleep(2)
            }
            note("H-\(tag)-fit", lines.joined(separator: "\n"))
            for l in lines {
                let n = l.components(separatedBy: CharacterSet.decimalDigits.inverted).filter { !$0.isEmpty }.compactMap(Int.init)
                // "[t ms] band N words need X have Y": the last two numbers.
                if n.count >= 2 { XCTAssertGreaterThanOrEqual(n[n.count - 1] + 1, n[n.count - 2], "no word broken: \(l)") }
            }
            app.terminate()
        }
    }

    /// B-16: the system's own tab bar with the app's four names, at XXXL and AX3, beside the app's.
    func testTabBarAtLargeText() throws {
        guard isPad else { throw XCTSkip("the floating tab bar is the iPad's") }
        for (tag, size) in [("xxxl", "UICTContentSizeCategoryXXXL"), ("ax3", "UICTContentSizeCategoryAccessibilityXL")] {
            for plain in [false, true] {
                app = XCUIApplication()
                app.launchArguments += ["-uiTesting", "-latestLastVisit", "", "-introDismissed", "YES",
                                        "-UIPreferredContentSizeCategoryName", size]
                if plain { app.launchArguments += ["-uiTestingPlainTabs"] }
                app.launch()
                _ = app.buttons["Home"].firstMatch.waitForExistence(timeout: 40)
                sleep(3)
                let name = plain ? "system" : "app"
                shot("T-\(tag)-\(name)")
                let names = ["Home", "Latest", "Gallery", "Experiments"]
                let shown = names.map { n -> String in
                    let b = app.buttons[n].firstMatch
                    return "\(n): \(b.exists && b.isHittable ? "shown \(b.frame)" : "not shown")"
                }
                note("T-\(tag)-\(name)", shown.joined(separator: "\n"))
                app.terminate()
            }
        }
    }

    /// A04 (A retest, Pro Max): card 5 open, turned to landscape and back: the same bands in view.
    func testA04TurnBackKeepsBands() throws {
        guard !isPad else { throw XCTSkip("a phone's layouts") }
        launch()
        sleep(2)
        let band5 = any("band-5")
        for _ in 0..<6 where !(band5.exists && band5.isHittable) { app.swipeUp(velocity: .slow) }
        band5.tap()
        sleep(3)
        app.swipeUp(velocity: .slow)
        sleep(2)
        let visible = { (1...12).filter { n in let b = self.any("band-\(n)"); return b.exists && b.isHittable } }
        let before = visible()
        shot("A04-1-before")
        XCUIDevice.shared.orientation = .landscapeLeft
        sleep(3)
        shot("A04-2-landscape")
        XCUIDevice.shared.orientation = .portrait
        sleep(3)
        let after = visible()
        shot("A04-3-after")
        note("A04", "bands in view before: \(before)\nafter: \(after)")
        XCTAssertEqual(before, after, "the same bands in view after the turn and back")
    }

    /// A01 (A retest): card 3 opened while card 2 is open, frames at 0.3, 1.0 and 2.5 s after the tap.
    /// Bands exist in the phone's layout and in the list beside the open card (windows under 1000 points). A full-screen
    /// iPad Pro draws Home as twelve columns with no "band-N" element (run 49405681793: "band-2" not found), so there the
    /// columns of cards 2 and 3 are tapped by their titles, as ShellTests.testA01CardAfterCardAfterAScroll does.
    func testA01Timed() {
        launch()
        sleep(2)
        let band2 = any("band-2")
        let bands = band2.waitForExistence(timeout: 5)
        let card2 = bands ? band2 : app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Can Artificial Minds Feel")).firstMatch
        XCTAssertTrue(card2.exists, "card 2 is on Home (as a band or a column)")
        card2.tap()
        sleep(3)
        let band3 = bands ? any("band-4") : app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Who Learns Faster")).firstMatch
        for _ in 0..<6 where bands && !(band3.exists && band3.isHittable) { app.swipeUp(velocity: .slow) }
        note("A01-layout", bands ? "bands" : "columns, window \(app.windows.firstMatch.frame)")
        let t0 = Date()
        band3.tap()
        for (k, t) in [0.3, 1.0, 2.5].enumerated() {
            let wait = t - Date().timeIntervalSince(t0)
            if wait > 0 { usleep(UInt32(wait * 1_000_000)) }
            let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            a.name = "\(device)-RA01-\(k + 1)-\(t)s"
            a.lifetime = .keepAlways
            add(a)
        }
        note("A01-tap-took", "tap returned after \(String(format: "%.2f", Date().timeIntervalSince(t0))) s")
    }

    // MARK: Audits

    /// A12, B-27: every audit on the shell's screens, with the elements named, to sort real issues from false alarms.
    func testAudits() {
        launch()
        sleep(3)
        audit("AU-home")
        tab("Latest").tap(); sleep(2); audit("AU-latest")
        tab("Experiments").tap(); sleep(2); audit("AU-experiments")
        tab("Gallery").tap(); sleep(2); audit("AU-gallery")
        let today = app.buttons["gallery-today"].firstMatch
        if today.waitForExistence(timeout: 5) {
            today.tap(); sleep(3); audit("AU-viewer")
            if any("viewer-close").exists { any("viewer-close").tap(); sleep(2) }
        }
        app.buttons["Menu"].firstMatch.tap()
        app.buttons["Settings"].firstMatch.tap(); sleep(3); audit("AU-settings")
        shot("AU-settings")
        if app.buttons["Done"].firstMatch.exists { app.buttons["Done"].firstMatch.tap(); sleep(2) }
    }
}
