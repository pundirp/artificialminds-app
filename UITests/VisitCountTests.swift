import XCTest

/// The site's visit counter in the reader (the owner's decision of 14 December 2026, 21:42).
///
/// No test here sends a visit to the live counter. The default simulator build keeps the counter fully stopped. With
/// `-flag.countVisits YES` a simulator build runs a dry run (BuildFlags' countVisitsDryRun is on in test builds): the
/// page's own count.js, served from the app's copy, builds each count in full; a hook in the page hands the count's
/// address to the app and drops it, and the rule list still blocks the counter's host. The app's hidden label
/// "count-trace" lists every count, read back from its address ("p=<path> | r=<source> | ..."). Each check prints a
/// line starting "VISITCOUNT".
final class VisitCountTests: XCTestCase {
    var app: XCUIApplication!

    override func setUp() {
        // Every step is observed and reported in one run, so a failure in one step still shows the others.
        continueAfterFailure = true
        app = XCUIApplication()
        app.launchArguments += ["-uiTesting", "-latestLastVisit", "", "-introDismissed", "YES"]
    }

    private func say(_ text: String) {
        let line = "VISITCOUNT \(name): \(text)"
        print(line)
        XCTContext.runActivity(named: String(line.prefix(900))) { _ in }
    }

    private var expectedDevice: String? {
        let d = ProcessInfo.processInfo.environment["AM_DEVICE"] ?? ""
        if d == "duo" { return "iPhone Duo" }
        if d.hasPrefix("ipad") { return "iPad" }
        if d.hasPrefix("iphone") { return "iPhone" }
        return nil
    }

    private func tab(_ name: String) -> XCUIElement {
        let inBar = app.tabBars.buttons[name]
        return inBar.exists ? inBar.firstMatch : app.buttons[name].firstMatch
    }

    private func launch(_ extra: [String] = []) {
        app.launchArguments += extra
        app.launch()
        XCTAssertTrue(tab("Home").waitForExistence(timeout: 30), "Home appears")
    }

    /// The count trace's first line: "counts: <n> | count.js served: <m>".
    private func header() -> String {
        let el = app.staticTexts["count-trace"].firstMatch
        return el.exists ? (el.label.split(separator: "\n").first.map(String.init) ?? "") : "no count trace"
    }

    /// The count trace's lines after its first.
    private func counts() -> [String] {
        let el = app.staticTexts["count-trace"].firstMatch
        guard el.exists else { return [] }
        return el.label.split(separator: "\n").dropFirst().map(String.init)
    }

    /// Waits until the trace holds `n` counts (or the time is up), then returns them.
    @discardableResult
    private func waitForCounts(_ n: Int, timeout: TimeInterval = 30) -> [String] {
        let start = Date()
        var c = counts()
        while c.count < n && Date().timeIntervalSince(start) < timeout { sleep(1); c = counts() }
        return c
    }

    private func path(_ line: String) -> String {
        guard let a = line.range(of: "p="), let b = line.range(of: " | ", range: a.upperBound..<line.endIndex) else { return "" }
        return String(line[a.upperBound..<b.lowerBound])
    }

    private func source(_ line: String) -> String {
        guard let a = line.range(of: " | r="), let b = line.range(of: " | ", range: a.upperBound..<line.endIndex) else { return "" }
        return String(line[a.upperBound..<b.lowerBound])
    }

    private func checkSource(_ line: String, file: StaticString = #filePath, lineNo: UInt = #line) {
        let r = source(line)
        XCTAssertTrue(r.hasPrefix("Artificial Minds ") && r.contains(" App ") && r.hasSuffix(", simulator"),
                      "the source is the app's label: \(line)", file: file, line: lineNo)
        if let d = expectedDevice {
            XCTAssertTrue(r.hasPrefix("Artificial Minds \(d) App "), "the label names \(d): \(r)", file: file, line: lineNo)
        }
    }

    private func openFromLatest(_ title: String) -> Bool {
        tab("Latest").tap()
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", title)).firstMatch
        if !row.waitForExistence(timeout: 8) || !row.isHittable {
            for _ in 0..<10 where !(row.exists && row.isHittable) { app.swipeUp(velocity: .slow) }
        }
        guard row.exists else { return false }
        row.tap()
        return true
    }

    /// As JourneyTests: short drags until the element's middle is clear of the bars. The appendix and the sources stand
    /// open since 22 December, so the way to an essay's end takes more than the 50 steps it once did.
    @discardableResult
    private func scrollIntoView(_ e: XCUIElement, in web: XCUIElement, steps: Int = 120) -> Bool {
        guard e.waitForExistence(timeout: 8) else { return false }
        let w = app.windows.firstMatch.frame
        let top = w.minY + w.height * 0.22, bottom = w.maxY - w.height * 0.22
        for _ in 0..<steps {
            guard e.exists else { return false }
            let y = e.frame.midY
            if e.frame.height <= 0 { web.swipeUp(velocity: .slow); continue }
            if y >= top, y <= bottom { return true }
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

    private func link(_ text: String) -> (link: XCUIElement, page: XCUIElement) {
        let p = NSPredicate(format: "elementType == %d AND label CONTAINS %@", XCUIElement.ElementType.link.rawValue, text)
        return (app.links.matching(p).firstMatch, app.webViews.containing(p).firstMatch)
    }

    private let law = "/artificial-minds-and-the-law/artificial-minds-and-the-law.html"
    private let feel = "/can-artificial-minds-feel/can-artificial-minds-feel.html"
    private let mirror = "/can-artificial-minds-feel/c01-mirror-search.html"

    /// The default simulator build: the counter is fully stopped. count.js is never served (the rule list blocks its
    /// address before the scheme handler sees it), so it never runs, and no count is built.
    func testSimulatorBuildSendsNothing() {
        launch()
        app.buttons["Menu"].firstMatch.tap()
        app.buttons["Settings"].firstMatch.tap()
        let about = app.buttons["About Artificial Minds"].firstMatch
        XCTAssertTrue(about.waitForExistence(timeout: 8), "Settings opens")
        about.tap()
        let trace = app.staticTexts["reader-trace"].firstMatch
        XCTAssertTrue(trace.waitForExistence(timeout: 30), "About opens in the reader")
        var line = ""
        for _ in 0..<30 where line.isEmpty {
            line = trace.label.split(separator: "\n").first { $0.contains("finished:") && $0.contains("about.html") }.map(String.init) ?? ""
            if line.isEmpty { sleep(1) }
        }
        sleep(4)
        say("finished line: \(line)")
        XCTAssertTrue(line.contains("no_onload: true"), line)
        XCTAssertTrue(line.contains("counter: undefined"), "count.js never ran: \(line)")
        let h = header()
        say("header: \(h)")
        XCTAssertTrue(h.hasPrefix("counts: 0 | count.js served: 0 | mode: off |"), "count.js was not served and no count was built: \(h)")
        // WebKit compiles the rule list of every mode, the real devices' ("on") among them.
        XCTAssertTrue(h.hasSuffix("rule lists: dryRun ok, off ok, on ok"), h)
    }

    /// Settings > Send a message has its own switch (BuildFlags' openMessageForm), untied from counting (Pundir,
    /// 15 December 2026). With counting turned on for a dry run, a test build still opens nothing: the row writes the
    /// address to the trace and Safari stays closed, so no visit reaches the live site. On a device the switch is on
    /// and the row opens Safari (AMCore's BuildFlagsTests.testSendAMessageRow); no test opens it, because that visit
    /// would be real.
    #if AM_ISOLATED_REGRESSION
    func testSendAMessageIsUntiedFromCounting() throws {
        throw XCTSkip("Isolated simulator excludes system handoffs. Retest separately.")
    }
    #else
    func testSendAMessageIsUntiedFromCounting() {
        launch(["-flag.countVisits", "YES"])
        app.buttons["Menu"].firstMatch.tap()
        app.buttons["Settings"].firstMatch.tap()
        let message = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Send a message")).firstMatch
        XCTAssertTrue(message.waitForExistence(timeout: 8), "Settings shows Send a message")
        message.tap()
        let trace = app.staticTexts.matching(NSPredicate(format: "identifier == 'settings-trace' AND label CONTAINS 'send a message: not opened, openMessageForm off'")).firstMatch
        let traced = trace.waitForExistence(timeout: 5)
        say("settings trace: \(traced ? trace.label : "no trace line")")
        XCTAssertTrue(traced, "with counting on in a test build, Send a message still opens nothing")
        if traced { XCTAssertTrue(trace.label.contains("https://artificial-minds.org/about/about.html#write-h"), trace.label) }
        let safari = XCUIApplication(bundleIdentifier: "com.apple.mobilesafari")
        XCTAssertNotEqual(safari.state, .runningForeground, "Safari stays closed")
    }
    #endif

    /// A dry run: one page view gives one count, with the site's path and the app's label as the source. Warm web
    /// views count nothing; a Contents jump, an experiment closed over the essay and Back count nothing more.
    func testOneViewOneCount() {
        launch(["-flag.countVisits", "YES"])
        // The warm web views are made and load their blank page in the first seconds: nothing counts.
        sleep(8)
        let before = counts()
        say("on Home after 8 s: \(before.count) counts")
        XCTAssertEqual(before.count, 0, "nothing counts before a page is shown: \(before)")

        // 1. The law essay.
        XCTAssertTrue(openFromLatest("Artificial Minds and the Law"), "the law essay is in Latest")
        var c = waitForCounts(1)
        sleep(4)
        c = counts()
        say("law essay shown: \(c)")
        XCTAssertEqual(c.count, 1, "one count for the law essay: \(c)")
        if let first = c.first {
            XCTAssertEqual(path(first), law, first)
            checkSource(first)
            XCTAssertTrue(first.contains("from /artificial-minds-and-the-law/artificial-minds-and-the-law.html"), first)
            XCTAssertTrue(first.contains("b=0"), "not marked as a bot: \(first)")
        }
        let h = header()
        say("header: \(h)")
        XCTAssertFalse(h.contains("count.js served: 0 "), "count.js came from the app's copy: \(h)")
        XCTAssertTrue(h.contains("mode: dryRun"), h)

        // 2. A link in the essay to another essay: Read next at the end. The next reader is pushed.
        let (recommendation, lawPage) = link("Can Artificial Minds Feel")
        var pushed = false
        if scrollIntoView(recommendation, in: lawPage) {
            recommendation.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
            c = waitForCounts(2)
            sleep(4)
            c = counts()
            pushed = c.count >= 2
        }
        say("after the recommendation link: \(c)")
        XCTAssertEqual(c.count, 2, "one count for the essay the link opened: \(c)")
        if c.count >= 2 { XCTAssertEqual(path(c[1]), feel, c[1]); checkSource(c[1]) }

        // 3. In that essay, an experiment's card: the experiment opens over the essay; Close returns to the essay,
        // which is not loaded again.
        if pushed {
            let (card, feelPage) = link("Mirror Search")
            if scrollIntoView(card, in: feelPage) {
                card.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
                c = waitForCounts(3)
                sleep(3)
                c = counts()
            }
            say("after the Mirror Search card: \(c)")
            XCTAssertEqual(c.count, 3, "one count for the experiment: \(c)")
            if c.count >= 3 { XCTAssertEqual(path(c[2]), mirror, c[2]); checkSource(c[2]) }
            let close = app.buttons["Close"].firstMatch
            if close.waitForExistence(timeout: 5) { close.tap() }
            sleep(5)
            c = counts()
            say("after Close, back on the essay: \(c)")
            XCTAssertEqual(c.count, 3, "Close counts nothing: \(c)")

            // 4. Back to the law essay: it was never unloaded, so it does not count again.
            app.buttons["Back"].firstMatch.tap()
            sleep(5)
            c = counts()
            say("after Back to the law essay: \(c)")
            XCTAssertEqual(c.count, 3, "Back counts nothing: \(c)")
        }

        // 5. A Contents jump in the law essay: the same page, no count.
        let contents = app.buttons["Contents"].firstMatch
        if contents.waitForExistence(timeout: 5) {
            if !app.buttons["The arguments"].firstMatch.exists { contents.tap() }
            let chapter = app.buttons["The arguments"].firstMatch
            if chapter.waitForExistence(timeout: 5) { chapter.tap() }
            sleep(5)
        }
        let afterJump = counts()
        say("after a Contents jump: \(afterJump)")
        XCTAssertEqual(afterJump.count, c.count, "a chapter jump counts nothing: \(afterJump)")

        // 6. Leaving the reader counts nothing.
        let back = app.buttons["Back"].firstMatch
        if back.exists { back.tap(); sleep(4) }
        let end = counts()
        say("at the end: \(end.count) counts\n" + end.joined(separator: "\n"))
        XCTAssertEqual(end.count, afterJump.count, "leaving counts nothing: \(end)")
        // Every count is a dry run's: built, read back and dropped.
        for line in end { XCTAssertTrue(line.hasPrefix("count dropped (dry run)"), line) }
    }
}
