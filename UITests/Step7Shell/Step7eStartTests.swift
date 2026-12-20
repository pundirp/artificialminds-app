import XCTest
import UIKit

/// Step 7e, the start fixer (branch fix/step7e-start): proofs for S7-firstrun-03e, a page load WebKit never starts.
/// The app watches every load until WebKit starts it: asked again on the same web view after 4 s, then given another web
/// view 4 s after that, and the reader's 30 s limit ("This did not load." with Try again) behind both. The bad cases are
/// forced with `-uiTestingForce`: SWALLOW1 (the first load is never asked for), SWALLOW2 (both loads of the first web
/// view), NOLOAD (every load of the first opening: Step7bCoverTests.testA3_ForcedNoLoad). The tester's sequence for 03e
/// runs as it found it. Every measure is printed as one `S7ESTART|` line. Runs only with TEST_RUNNER_S7_OUT set.
final class Step7eStartTests: S7SBase {

    static let owner = ["-uiTestingTrace", "-introDismissed", "YES", "-uiTestingForgetPlace"]

    override func setUpWithError() throws {
        try XCTSkipUnless(!(ProcessInfo.processInfo.environment["S7_OUT"] ?? "").isEmpty,
                          "step 7e proofs: run with TEST_RUNNER_S7_OUT=<folder>")
    }

    var device: String { UIDevice.current.userInterfaceIdiom == .pad ? "ipad" : "iphone" }

    func log(_ text: String) {
        print("S7ESTART|\(device)|\(testTag)|\(text)")
        say(text)
    }

    func launch(_ extra: [String]) {
        app.terminate()
        app = XCUIApplication()
        app.launchArguments = Self.owner + extra
        app.launch()
        XCTAssertTrue(tab("Home").waitForExistence(timeout: 90), "the tabs are up")
        sleep(3)
    }

    func traceTail() -> String {
        let e = app.staticTexts["reader-trace-tail"].firstMatch
        return e.exists ? e.label : ""
    }

    /// The start watch's own lines (the tail loses them to the page's file lines once a page has loaded).
    func startTrace() -> String {
        let e = app.staticTexts["reader-trace-start"].firstMatch
        return e.exists ? e.label : ""
    }

    /// The trace's time of its newest such line, in seconds after the reader opened ("[1234 ms] cover lifted"), or -1.
    func traceTime(_ tail: String, _ what: String) -> Double {
        for line in tail.split(separator: "\n").reversed() where line.contains(what) {
            if let a = line.range(of: "["), let b = line.range(of: " ms]"), a.upperBound < b.lowerBound {
                return (Double(line[a.upperBound..<b.lowerBound]) ?? -1000) / 1000
            }
        }
        return -1
    }

    func fmt(_ v: Double) -> String { String(format: "%.2f", v) }

    /// Opens a row of Settings and returns the moment of the tap, or nil.
    func openFromSettings(_ row: String, _ label: String) -> Date? {
        app.buttons["Menu"].firstMatch.tap()
        let settings = app.buttons["Settings"].firstMatch
        guard settings.waitForExistence(timeout: 8) else { log("\(label): no Settings button"); shot("\(label)-no-settings"); return nil }
        settings.tap(); sleep(2)
        let b = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", row)).firstMatch
        guard b.waitForExistence(timeout: 4) else { log("\(label): no row \(row)"); return nil }
        if !b.isHittable { swipeUpScreen(); sleep(1) }
        let t0 = Date()
        tapIt(b, row)
        return t0
    }

    /// Waits until the cover has lifted (trace) or "This did not load." with Try again is up, at most `limit` seconds
    /// after `t0`, looking every 2 s (each look is a snapshot of the app).
    func outcome(_ t0: Date, limit: Double) -> (String, Double) {
        while Date().timeIntervalSince(t0) < limit {
            sleep(2)
            if traceTail().contains("cover lifted") { return ("lifted", Date().timeIntervalSince(t0)) }
            if app.buttons["Try again"].firstMatch.exists { return ("did not load", Date().timeIntervalSince(t0)) }
        }
        if traceTail().contains("cover lifted") { return ("lifted", Date().timeIntervalSince(t0)) }
        return ("NEITHER", Date().timeIntervalSince(t0))
    }

    func backToHome(_ label: String) {
        readerBack(label, 3)
        let done = app.buttons["Done"].firstMatch
        if done.waitForExistence(timeout: 4) && done.isHittable { done.tap(); sleep(1) }
    }

    /// The step 7e lines of the trace's tail, joined.
    func startLines(_ tail: String) -> String {
        tail.split(separator: "\n").filter {
            $0.contains("load not started") || $0.contains("load started") || $0.contains("forced:") || $0.contains("spare")
                || $0.contains("cover lifted") || $0.contains("gave up") || $0.contains("web view warm") || $0.contains("web view new")
        }.suffix(12).joined(separator: " / ")
    }

    // MARK: Forced cases

    /// (a) The first load is never asked for: asking again 4 s later starts it, and the page is shown drawn in the same
    /// web view. Limits, by the app's clock: asked again, no second web view, cover lifted within 15 s of the open.
    func testS1_FirstLoadSwallowed() {
        executionTimeAllowance = 300
        launch(["-uiTestingForce", "SWALLOW1"])
        guard let t0 = openFromSettings("Privacy policy", "s1-privacy") else { XCTFail("no Privacy policy"); return }
        let (what, s) = outcome(t0, limit: 40)
        sleep(1)
        let tail = startTrace()
        let again = traceTime(tail, "asked again"), lifted = traceTime(tail, "cover lifted"), started = traceTime(tail, "load started")
        log("s1-privacy: \(what) at \(fmt(s)) s after the tap; app clock from the open: asked again \(fmt(again)) s, load started \(fmt(started)) s, cover lifted \(fmt(lifted)) s; second web view \(tail.contains("a second web view") ? "YES" : "no"); lines: \(startLines(tail))")
        shot("s1-privacy-end")
        XCTAssertEqual(what, "lifted", "the page is shown")
        XCTAssertGreaterThan(again, 0, "the load was asked for again")
        XCTAssertFalse(tail.contains("a second web view"), "the same web view")
        XCTAssertTrue(lifted > again && lifted < 15, "cover lifted within 15 s of the open: \(lifted)")
        log("RESULT S1 \(what), open to cover lifted \(fmt(lifted)) s")
        backToHome("s1-privacy-back")
        // The next opening is ordinary.
        guard let t1 = openFromSettings("About", "s1-about") else { return }
        let (w1, s1) = outcome(t1, limit: 30)
        log("s1-about after: \(w1) at \(fmt(s1)) s; cover lifted \(fmt(traceTime(traceTail(), "cover lifted"))) s after the open")
        XCTAssertEqual(w1, "lifted")
        backToHome("s1-about-back")
    }

    /// (b) Both loads of the first web view are never asked for: 8 s after the open the page goes to another web view,
    /// which shows it drawn. Limits: a second web view, cover lifted within 20 s of the open, no "This did not load.".
    func testS2_FirstViewSwallowed() {
        executionTimeAllowance = 300
        launch(["-uiTestingForce", "SWALLOW2"])
        guard let t0 = openFromSettings("About", "s2-about") else { XCTFail("no About"); return }
        let (what, s) = outcome(t0, limit: 45)
        sleep(1)
        let tail = startTrace()
        let again = traceTime(tail, "asked again"), second = traceTime(tail, "a second web view"), lifted = traceTime(tail, "cover lifted")
        log("s2-about: \(what) at \(fmt(s)) s after the tap; app clock from the open: asked again \(fmt(again)) s, second web view \(fmt(second)) s, cover lifted \(fmt(lifted)) s; lines: \(startLines(tail))")
        shot("s2-about-end")
        XCTAssertEqual(what, "lifted", "the page is shown")
        XCTAssertGreaterThan(second, again, "asked again, then a second web view")
        XCTAssertGreaterThan(again, 0)
        XCTAssertTrue(lifted > second && lifted < 20, "cover lifted within 20 s of the open: \(lifted)")
        log("RESULT S2 \(what), open to cover lifted \(fmt(lifted)) s")
        backToHome("s2-about-back")
        guard let t1 = openFromSettings("Privacy policy", "s2-privacy") else { return }
        let (w1, s1) = outcome(t1, limit: 30)
        log("s2-privacy after: \(w1) at \(fmt(s1)) s; cover lifted \(fmt(traceTime(traceTail(), "cover lifted"))) s after the open")
        XCTAssertEqual(w1, "lifted")
        backToHome("s2-privacy-back")
    }

    /// The spares' page processes seem never to answer (`-uiTestingForce SPARESILENT`): a spare left silent 8 s is not given
    /// to a page (a new web view is made), and on Back the closing view, whose process has run a page, takes the silent
    /// spare's place, so the next page opens in it. Limits: both pages drawn within 6 s of the open, no ladder step.
    func testS3_SilentSpares() {
        executionTimeAllowance = 300
        launch(["-uiTestingForce", "SPARESILENT"])
        sleep(8)
        guard let t0 = openFromSettings("Privacy policy", "s3-privacy") else { XCTFail("no Privacy policy"); return }
        let (w0, s0) = outcome(t0, limit: 40)
        sleep(1)
        let tail0 = startTrace()
        let lift0 = traceTime(tail0, "cover lifted")
        log("s3-privacy: \(w0) at \(fmt(s0)) s after the tap; cover lifted \(fmt(lift0)) s after the open; lines: \(tail0.split(separator: "\n").suffix(6).joined(separator: " / "))")
        XCTAssertEqual(w0, "lifted")
        XCTAssertTrue(tail0.contains("no blank page"), "the silent spare was not used")
        XCTAssertTrue(lift0 > 0 && lift0 < 6, "drawn within 6 s: \(lift0)")
        backToHome("s3-privacy-back")
        guard let t1 = openFromSettings("About", "s3-about") else { XCTFail("no About"); return }
        let (w1, s1) = outcome(t1, limit: 40)
        sleep(1)
        let tail1 = startTrace()
        let lift1 = traceTime(tail1, "cover lifted")
        let swapped = tail1.contains("the closing view takes its place")
        let ladder = tail1.split(separator: "\n").suffix(3).contains { $0.contains("load not started") }
        log("s3-about: \(w1) at \(fmt(s1)) s after the tap; cover lifted \(fmt(lift1)) s after the open; closing view kept \(swapped ? "yes" : "NO"); ladder \(ladder ? "YES" : "no"); lines: \(tail1.split(separator: "\n").suffix(6).joined(separator: " / "))")
        shot("s3-about-end")
        XCTAssertEqual(w1, "lifted")
        XCTAssertTrue(swapped, "the closing view took the silent spare's place")
        XCTAssertFalse(ladder)
        XCTAssertTrue(lift1 > 0 && lift1 < 6, "drawn within 6 s: \(lift1)")
        log("RESULT S3 \(w0) then \(w1), lifted at \(fmt(lift0)) and \(fmt(lift1)) s")
        backToHome("s3-about-back")
    }

    // MARK: The tester's sequence for 03e

    func card(_ title: String) -> XCUIElement {
        let b = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'band-' AND label CONTAINS[c] %@", title)).firstMatch
        if b.exists { return b }
        return app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS[c] %@ AND (elementType == %d OR elementType == %d)",
                                                                      title, XCUIElement.ElementType.button.rawValue, XCUIElement.ElementType.other.rawValue)).firstMatch
    }

    /// Drags the screen until the element's middle sits clear of the bars (the step 7b tester's helper).
    @discardableResult
    func bringIntoView(_ e: XCUIElement, tries: Int = 14) -> Bool {
        guard e.waitForExistence(timeout: 6) else { return false }
        let s = screenSize()
        let top = s.height * 0.16, bottom = s.height * 0.80
        for _ in 0..<tries {
            guard e.exists else { return false }
            let f = e.frame
            if f.height > 0, f.midY >= top, f.midY <= bottom, f.minX >= 0, f.maxX <= s.width + 1 { return true }
            if f.midY > bottom {
                app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.78))
                    .press(forDuration: 0.02, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.38)))
            } else {
                app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.35))
                    .press(forDuration: 0.02, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.72)))
            }
            usleep(700_000)
        }
        return false
    }

    /// Finch from its Home card, read three screens down, Back.
    func finch(_ label: String) {
        let c = card("Who Killed Aldous Finch")
        if bringIntoView(c) { c.tap(); sleep(2) } else { log("\(label): Finch's card not found") }
        if !app.buttons["Back"].firstMatch.exists {
            let pill = app.buttons.matching(NSPredicate(format: "label == 'Read'")).firstMatch
            if bringIntoView(pill) { pill.tap() } else { log("\(label): no Read pill"); return }
        }
        let t0 = Date()
        let (what, s) = outcome(t0, limit: 30)
        log("\(label): Finch \(what) at \(fmt(s)) s")
        for _ in 0..<3 { swipeUpScreen(); usleep(1_500_000) }
        readerBack(label + "-back", 3)
        let h = tab("Home")
        if h.exists && h.isHittable { h.tap(); sleep(1) }
    }

    /// One Settings page, watched to its end, then Back and Done. Returns the outcome.
    @discardableResult
    func page(_ row: String, _ label: String, limit: Double = 25) -> String {
        guard let t0 = openFromSettings(row, label) else { return "not opened" }
        let (what, s) = outcome(t0, limit: limit)
        let tail = traceTail()
        log("\(label): \(what) at \(fmt(s)) s after the tap; cover lifted \(fmt(traceTime(tail, "cover lifted"))) s after the open; lines: \(startLines(tail))")
        if what != "lifted" { shot("\(label)-\(what)") }
        backToHome(label + "-back")
        return what
    }

    /// S7-firstrun-03e as the tester found it (one fresh install; the workflow removes the app before each run): Finch
    /// read and Back; Privacy policy and About from Settings twice each; quit; launch offline; Privacy policy, Back, Done;
    /// About, watched 35 s. Limits: every page ends drawn (cover lifted); About's within 35 s.
    func testE1_OfflineAboutAfterPrivacy() {
        executionTimeAllowance = 900
        launch([])
        finch("e1-finch")
        var bad: [String] = []
        for n in 1...2 {
            for (row, k) in [("Privacy policy", "privacy"), ("About", "about")] where page(row, "e1-\(k)-\(n)") != "lifted" {
                bad.append("e1-\(k)-\(n)")
            }
        }
        app.terminate()
        sleep(2)
        launch(["-uiTestingOffline"])
        if page("Privacy policy", "e1-offline-privacy") != "lifted" { bad.append("e1-offline-privacy") }
        guard let t0 = openFromSettings("About", "e1-offline-about") else { XCTFail("no About"); return }
        let (what, s) = outcome(t0, limit: 35)
        let tail = startTrace() + "\n" + traceTail()
        let lifted = traceTime(tail, "cover lifted")
        log("e1-offline-about: \(what) at \(fmt(s)) s after the tap; open to cover lifted \(fmt(lifted)) s; ladder: asked again \(tail.contains("asked again") ? "yes" : "no"), second web view \(tail.contains("a second web view") ? "yes" : "no"); lines: \(startLines(tail))")
        shot("e1-offline-about-end")
        if what != "lifted" { bad.append("e1-offline-about") }
        log("RESULT E1 \(bad.isEmpty ? "every page drawn, About offline lifted at \(fmt(lifted)) s" : "BAD: " + bad.joined(separator: ", "))")
        XCTAssertTrue(bad.isEmpty, "every page ends drawn: \(bad)")
        backToHome("e1-offline-about-back")
    }
}
