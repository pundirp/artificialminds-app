import XCTest

/// Sitting 16: tester C's retest (blind/c/RETEST.txt, on 3336efd), one test per finding fixed, each with its proof as
/// a note or a screenshot named `<device>-C16-…`.
final class RetestCTests: XCTestCase {
    var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = true
        app = XCUIApplication()
        app.launchArguments += ["-uiTesting", "-latestLastVisit", "", "-introDismissed", "YES"]
    }

    private var device: String {
        if let d = ProcessInfo.processInfo.environment["AM_DEVICE"], !d.isEmpty { return d }
        return UIDevice.current.userInterfaceIdiom == .pad ? "ipad" : "iphone"
    }
    private var isPad: Bool { UIDevice.current.userInterfaceIdiom == .pad }

    private func shot(_ name: String) {
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = "\(device)-C16-\(name)"
        a.lifetime = .keepAlways
        add(a)
    }

    private func note(_ name: String, _ text: String) {
        let t = XCTAttachment(string: text)
        t.name = "\(device)-C16-\(name)"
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
        XCTAssertTrue(tab("Home").waitForExistence(timeout: 30))
    }

    private func trace() -> String {
        let r = app.staticTexts["reader-trace"].firstMatch
        if r.exists { return r.label }
        let a = app.staticTexts["app-trace"].firstMatch
        return a.exists ? a.label : "no trace"
    }

    private func openFromLatest(_ title: String) -> Bool {
        tab("Latest").tap()
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", title)).firstMatch
        if !row.waitForExistence(timeout: 6) || !row.isHittable {
            for _ in 0..<10 where !(row.exists && row.isHittable) { app.swipeUp(velocity: .slow) }
        }
        guard row.exists else { return false }
        row.tap()
        return true
    }

    private func waitShown(_ timeout: TimeInterval = 30) -> Bool {
        app.staticTexts.matching(NSPredicate(format: "identifier == 'reader-trace' AND label CONTAINS 'cover lifted'")).firstMatch
            .waitForExistence(timeout: timeout)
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

    /// Taps where nothing is: the menu closes.
    private func tapAway() {
        app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.08, dy: 0.04)).tap()
        sleep(1)
    }

    /// R2-C-01: "More" raises no keyboard, and the viewer's picture neither moves nor shrinks.
    func testR2C01MoreRaisesNoKeyboard() {
        launch()
        tab("Gallery").tap()
        let today = app.buttons["gallery-today"].firstMatch
        XCTAssertTrue(today.waitForExistence(timeout: 10))
        today.tap()
        XCTAssertTrue(any("viewer-close").waitForExistence(timeout: 8))
        sleep(2)
        guard let pic = shownPicture() else { return XCTFail("no picture in the viewer") }
        let before = pic.frame
        app.buttons["More"].firstMatch.tap()
        sleep(2)
        shot("R2C01-1-viewer-more")
        let after = pic.frame
        let keyboards = app.keyboards.count
        note("R2C01-viewer", "keyboards: \(keyboards)\npicture before \(before)\npicture with the menu \(after)")
        XCTAssertEqual(keyboards, 0, "no keyboard with the viewer's menu")
        XCTAssertEqual(before.origin.y, after.origin.y, accuracy: 0.5, "the picture does not move")
        XCTAssertEqual(before.height, after.height, accuracy: 0.5, "the picture does not shrink")
        tapAway()
        if any("viewer-close").exists { any("viewer-close").tap(); sleep(2) }

        guard openFromLatest("Artificial Minds and the Law") else { return XCTFail("no law essay") }
        _ = waitShown()
        sleep(1)
        app.buttons["Menu"].firstMatch.tap()
        sleep(2)
        shot("R2C01-2-reader-more")
        let readerKeyboards = app.keyboards.count
        app.buttons["Close"].firstMatch.tap()
        let t = trace().split(separator: "\n").filter { $0.contains("keyboard") }.joined(separator: "\n")
        note("R2C01-reader", "keyboards: \(readerKeyboards)\n\(t.isEmpty ? "no keyboard in the trace" : t)")
        XCTAssertEqual(readerKeyboards, 0, "no keyboard with the reader's menu")
    }

    /// R2-C-07: the reader's share sheet comes at once (the picture follows inside it).
    #if AM_ISOLATED_REGRESSION
    func testR2C07ShareAtOnce() throws {
        throw XCTSkip("Isolated simulator excludes system handoffs. Retest separately.")
    }
    #else
    func testR2C07ShareAtOnce() {
        launch()
        guard openFromLatest("Artificial Minds and the Law") else { return XCTFail("no law essay") }
        _ = waitShown()
        var times: [Double] = []
        for i in 1...2 {
            let start = Date()
            app.buttons["Share"].firstMatch.tap()
            let sheet = app.otherElements["ActivityListView"].firstMatch
            var seen = false
            while Date().timeIntervalSince(start) < 15 {
                if sheet.exists || app.buttons["Close"].firstMatch.exists { seen = true; break }
                usleep(100_000)
            }
            times.append(seen ? Date().timeIntervalSince(start) : -1)
            shot("R2C07-\(i)-share")
            if app.buttons["Close"].firstMatch.exists { app.buttons["Close"].firstMatch.tap() } else { app.swipeDown(velocity: .fast) }
            sleep(2)
        }
        note("R2C07-times", times.map { String(format: "%.1f s", $0) }.joined(separator: "\n"))
        XCTAssertTrue(times.allSatisfy { $0 >= 0 }, "the sheet came each time")
    }
    #endif

    /// R2-C-10: a chapter's address, handed to the app on a cold start, opens the reader at that chapter.
    #if AM_ISOLATED_REGRESSION
    func testR2C10ChapterAddressColdStart() throws {
        throw XCTSkip("Isolated simulator excludes system handoffs. Retest separately.")
    }
    #else
    func testR2C10ChapterAddressColdStart() {
        launch()
        app.terminate()
        sleep(2)
        app.open(URL(string: "https://artificial-minds.org/artificial-mind-of-your-own/a-talking-machine-of-your-own.html#ch2")!)
        let heading = app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'How does it learn'")).firstMatch
        _ = heading.waitForExistence(timeout: 30)
        sleep(6)
        shot("R2C10-chapter-address")
        let screen = app.windows.firstMatch.frame
        let f = heading.exists ? heading.frame : .zero
        note("R2C10", "heading \(f) on a screen \(screen)\n\(trace())")
        XCTAssertTrue(heading.exists)
        XCTAssertGreaterThan(f.minY, screen.minY, "the chapter's heading is on the screen")
        XCTAssertLessThan(f.minY, screen.minY + screen.height * 0.6, "near the top, not further down")
    }
    #endif

    /// R2-C-13: the widget's address on a cold start opens the viewer on screen, not under the name screen.
    #if AM_ISOLATED_REGRESSION
    func testR2C13PictureAddressColdStart() throws {
        throw XCTSkip("Isolated simulator excludes system handoffs. Retest separately.")
    }
    #else
    func testR2C13PictureAddressColdStart() {
        launch()
        app.terminate()
        sleep(2)
        app.open(URL(string: "https://artificial-minds.org/stillpoint/collection.html#nearer-now")!)
        let close = any("viewer-close")
        let up = close.waitForExistence(timeout: 30)
        sleep(3)
        shot("R2C13-picture-cold")
        XCTAssertTrue(up && close.isHittable, "the viewer is up")
        XCTAssertNotNil(shownPicture(), "its picture is on the screen")
    }
    #endif

    /// R2-C-11: a swipe in from the left edge leaves the reader.
    func testR2C11EdgeSwipeBack() {
        launch()
        guard openFromLatest("Artificial Minds and the Law") else { return XCTFail("no law essay") }
        _ = waitShown()
        sleep(1)
        let w = app.windows.firstMatch
        w.coordinate(withNormalizedOffset: CGVector(dx: 0.005, dy: 0.5))
            .press(forDuration: 0.05, thenDragTo: w.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.5)))
        sleep(2)
        shot("R2C11-after-edge-swipe")
        XCTAssertFalse(app.staticTexts["reader-trace"].firstMatch.exists, "the reader has gone")
        XCTAssertTrue(tab("Latest").isHittable, "Latest is back")
    }

    /// R2-C-02: under the slow switch, the page that arrives after "This did not load." is shown, with no tap.
    func testR2C02LatePageShown() {
        launch(["-uiTestingNetSlow"])
        guard openFromLatest("How Attention Works") else { return XCTFail("no essay 6b") }
        let failed = app.staticTexts["This did not load."].waitForExistence(timeout: 25)
        shot("R2C02-1-failed")
        let shown = app.staticTexts.matching(NSPredicate(format: "identifier == 'reader-trace' AND label CONTAINS 'state: shown'")).firstMatch
            .waitForExistence(timeout: 110)
        sleep(1)
        shot("R2C02-2-page-arrived")
        note("R2C02", "failure shown: \(failed)\npage shown after: \(shown)\n\(trace())")
        XCTAssertTrue(shown, "the page is shown when it arrives")
        let line = app.staticTexts["This did not load."].firstMatch
        XCTAssertFalse(line.exists && line.isHittable, "the failure has gone with the page shown")
    }

    /// C-08: the site out of reach while the system says the network is there: the offline line says so.
    func testC08SiteDownLine() {
        launch(["-uiTestingSiteDown"])
        let line = app.staticTexts["No connection. What is kept still opens."].firstMatch
        let seen = line.waitForExistence(timeout: 40)
        shot("C08-site-down")
        XCTAssertTrue(seen, "the offline line shows")
        guard openFromLatest("Artificial Minds and the Law") else { return XCTFail("no law essay") }
        XCTAssertTrue(waitShown(), "a page the app carries still opens")
        shot("C08-site-down-reader")
    }

    /// R2-C-06: Latest and Experiments come back where they were left after a quit.
    func testR2C06ListsComeBack() {
        // From nothing kept: an earlier test of the suite may have quit with a screen open (fix/ci-417334c).
        launch(["-uiTestingRestore", "-uiTestingForgetPlace"])
        tab("Latest").tap()
        sleep(2)
        for _ in 0..<4 { app.swipeUp(velocity: .slow) }
        sleep(3)
        shot("R2C06-1-latest-before")
        let firstRow = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Artificial Minds and the Law'")).firstMatch
        let scrolledAway = !(firstRow.exists && firstRow.isHittable)
        app.terminate()
        sleep(2)
        app = XCUIApplication()
        app.launchArguments += ["-uiTesting", "-latestLastVisit", "", "-introDismissed", "YES", "-uiTestingRestore"]
        app.launch()
        XCTAssertTrue(tab("Latest").waitForExistence(timeout: 40))
        sleep(4)
        shot("R2C06-2-latest-after")
        XCTAssertTrue(tab("Latest").isSelected)
        if scrolledAway {
            XCTAssertFalse(firstRow.exists && firstRow.isHittable, "Latest is not back at its top")
        }
        // Experiments: a phone's list is taller than its screen; an iPad's fits, so there is nothing to come back to.
        tab("Experiments").tap()
        sleep(2)
        for _ in 0..<3 { app.swipeUp(velocity: .slow) }
        sleep(3)
        let essayCard = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'From the essay'")).firstMatch
        let awayX = !(essayCard.exists && essayCard.isHittable)
        shot("R2C06-3-experiments-before")
        app.terminate()
        sleep(2)
        app = XCUIApplication()
        app.launchArguments += ["-uiTesting", "-latestLastVisit", "", "-introDismissed", "YES", "-uiTestingRestore"]
        app.launch()
        XCTAssertTrue(tab("Experiments").waitForExistence(timeout: 40))
        sleep(4)
        shot("R2C06-4-experiments-after")
        if awayX { XCTAssertFalse(essayCard.exists && essayCard.isHittable, "Experiments is not back at its top") }
        note("R2C06", "Latest scrolled away: \(scrolledAway); Experiments scrolled away: \(awayX)")
        // Leave Home for the next test that asks for the return.
        tab("Home").tap()
        sleep(1)
    }

    /// R2-C-03: the gallery's Remove frees what its Keep took, and the rows add up to the line under them.
    func testR2C03KeepAndRemove() {
        launch()
        app.buttons["Menu"].firstMatch.tap()
        app.buttons["Settings"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Done"].firstMatch.waitForExistence(timeout: 5))
        sleep(3)
        func megabytes() -> Double {
            let l = any("kept-size").label
            let n = l.components(separatedBy: CharacterSet(charactersIn: "0123456789.").inverted).filter { !$0.isEmpty }.first
            return Double(n ?? "") ?? -1
        }
        let remove = app.buttons.matching(NSPredicate(format: "label == 'Remove'")).firstMatch
        if remove.exists { remove.tap(); sleep(8) }
        let start = megabytes()
        shot("R2C03-1-start")
        let keep = app.buttons.matching(NSPredicate(format: "label == 'Keep'")).firstMatch
        XCTAssertTrue(keep.waitForExistence(timeout: 5))
        XCTAssertEqual(app.buttons.matching(NSPredicate(format: "label == 'Keep' OR label == 'Remove'")).count, 1,
                       "one row to keep: the essays are in the app")
        keep.tap()
        for _ in 0..<36 { sleep(5); if !any("keep-progress").exists && remove.exists { break } }
        sleep(3)
        let kept = megabytes()
        shot("R2C03-2-kept")
        if remove.exists { remove.tap() }
        sleep(10)
        let after = megabytes()
        shot("R2C03-3-removed")
        let rows = app.staticTexts.allElementsBoundByIndex.map(\.label).filter { $0.contains("MB") }.joined(separator: "\n")
        note("R2C03", "start \(start) MB, kept \(kept) MB, after Remove \(after) MB\n\(rows)")
        if kept > start + 10 { XCTAssertLessThan(after, start + 3, "Remove frees what Keep took") }
    }

    /// Tester A retest R2-a-02: between the search sheet going and the reader coming, paper, not Home.
    func testR2a02SearchResultNoFlash() {
        launch()
        app.buttons["Search"].firstMatch.tap()
        let field = app.textFields["search-field"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText("toddler\n")
        let row = app.buttons.matching(identifier: "search-row").firstMatch
        guard row.waitForExistence(timeout: 10) else { return XCTFail("no result row") }
        row.tap()
        for (i, ms) in [250, 500, 750].enumerated() {
            usleep(useconds_t((i == 0 ? ms : 250) * 1000))
            shot("R2a02-\(ms)ms")
        }
        XCTAssertTrue(app.staticTexts["reader-trace"].firstMatch.waitForExistence(timeout: 10), "the reader came")
    }

    /// Tester B retest B-19: Escape, or Command-[, leaves the reader after a tap on the page has given the page the keys.
    /// XCUITest's Escape has not reached an app in the simulator since fix-shell measured it (commit 380262c: the key
    /// catcher saw the arrows, never Escape), so Command-[, the reader's other Back key, is pressed when Escape did not
    /// go back. Asserted when a key reached the reader (its "reader-trace-keys" trace); a simulator that delivers neither key
    /// skips with what it saw.
    func testB19EscapeAfterTapOnPage() throws {
        launch()
        guard openFromLatest("Artificial Minds and the Law") else { return XCTFail("no law essay") }
        _ = waitShown()
        sleep(1)
        app.webViews.firstMatch.swipeUp(velocity: .slow)
        sleep(1)
        // A tap on the page's words (not a link): WebKit's view takes the keys.
        app.webViews.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.62)).tap()
        sleep(1)
        let reader = app.staticTexts["reader-trace"].firstMatch
        let keyTrace = app.staticTexts["reader-trace-keys"].firstMatch
        func keys() -> String { keyTrace.exists ? keyTrace.label : "" }
        app.typeKey(XCUIKeyboardKey.escape, modifierFlags: [])
        var gone = reader.waitForNonExistence(timeout: 3)
        var how = "Escape"
        var seen = gone ? "" : keys()
        if !gone {
            app.typeKey("[", modifierFlags: .command)
            gone = reader.waitForNonExistence(timeout: 3)
            how = "Command-["
            if !gone { seen = keys() }
        }
        shot("B19-escape-after-tap")
        if gone {
            // The reader's keys, as the app's own trace kept them once the reader had gone.
            let k = app.staticTexts["app-trace-keys"].firstMatch
            seen = k.waitForExistence(timeout: 3) ? k.label : "no app-trace-keys"
        }
        let line = gone ? "B19 reader closed by \(how) after a tap on the page; keys: \(seen.split(separator: "\n").joined(separator: " | "))"
                        : "B19 reader still open after Escape and Command-[; keys seen: \(seen.split(separator: "\n").joined(separator: " | "))"
        print(line)
        note("B19-escape", line)
        if gone { return }
        // Which keys reached the reader: the key catcher's, the web view's or the page's own "key" message.
        let arrived = seen.contains("arrived") || seen.contains("handled") || seen.contains("key escape")
        XCTAssertFalse(arrived, "a key reached the reader after a tap on the page, but it did not go back")
        if !arrived { throw XCTSkip("neither Escape nor Command-[ from XCUITest reached the app in this simulator") }
    }

    /// Tester B retest B-02: on an iPad, closing the Contents column at "The final reply" keeps that chapter.
    func testB02ColumnCloseKeepsPlace() throws {
        guard isPad else { throw XCTSkip("iPad only") }
        launch()
        guard openFromLatest("Your Order Is on the Truck") else { return XCTFail("no essay 8") }
        _ = waitShown()
        let target = app.buttons["The final reply"].firstMatch
        guard target.waitForExistence(timeout: 5) else { return XCTFail("no chapter The final reply in the column") }
        target.tap()
        sleep(3)
        shot("B02-1-jumped")
        let heading = app.webViews.staticTexts.matching(NSPredicate(format: "label CONTAINS 'The final reply'")).firstMatch
        let before = heading.exists ? heading.frame : .zero
        let close = app.buttons.matching(NSPredicate(format: "label == 'Close'")).firstMatch
        guard close.exists else { return XCTFail("no Close on the column") }
        close.tap()
        sleep(3)
        shot("B02-2-column-closed")
        let after = heading.exists ? heading.frame : .zero
        let screen = app.windows.firstMatch.frame
        note("B02", "heading before \(before)\nafter \(after)\nscreen \(screen)")
        XCTAssertTrue(heading.exists && after.minY > screen.minY && after.minY < screen.midY, "the chapter stays at the top")
    }
}
