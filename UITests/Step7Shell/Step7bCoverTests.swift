import XCTest
import UIKit

/// Step 7b, the cover fixer (branch fix/step7b-cover): proofs for S7-firstrun-03 and -03b (the reader's cover must always
/// end, on the page or on "This did not load." with Try again) and -08 (Privacy policy and About from Settings: the wait
/// shows the reader's spinner, never plain paper). The bad cases are forced on demand with `-uiTestingForce`:
/// NOPAINT (the page never says it is drawn), NOSTART (a web view made to load a page again never starts its load) and
/// NOLOAD (no load of the first page of the launch is asked for, since step 7e also the one asked again and the second
/// web view's). `-uiTestingOld RELOAD` and `SPIN` give the code before.
/// Every measure is printed as one `S7BCOVER|` line.
final class Step7bCoverTests: S7SBase {

    static let owner = ["-uiTestingTrace", "-introDismissed", "YES", "-uiTestingForgetPlace"]

    /// Filmed proofs: they run only where a folder for the pictures is given (TEST_RUNNER_S7_OUT), never in ci.yml.
    override func setUpWithError() throws {
        try XCTSkipUnless(!(ProcessInfo.processInfo.environment["S7_OUT"] ?? "").isEmpty,
                          "filmed proofs: run with TEST_RUNNER_S7_OUT=<folder>")
    }

    var device: String { UIDevice.current.userInterfaceIdiom == .pad ? "ipad" : "iphone" }

    func log(_ text: String) {
        print("S7BCOVER|\(device)|\(testTag)|\(text)")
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

    /// The trace's time of its newest such line, in seconds after the reader opened ("[1234 ms] cover lifted"), or -1.
    func traceTime(_ tail: String, _ what: String) -> Double {
        for line in tail.split(separator: "\n").reversed() where line.contains(what) {
            if let a = line.range(of: "["), let b = line.range(of: " ms]"), a.upperBound < b.lowerBound {
                return (Double(line[a.upperBound..<b.lowerBound]) ?? -1000) / 1000
            }
        }
        return -1
    }

    /// Dark pixels in a band of the screen (fractions of its height), every 3rd pixel: the spinner or a line of text.
    func inkPixels(_ from: Double, _ to: Double) -> Int {
        guard let cg = XCUIScreen.main.screenshot().image.cgImage else { return -1 }
        let w = cg.width, h = cg.height
        guard let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                                  space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
              let data = ctx.data else { return -1 }
        ctx.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))
        let p = data.bindMemory(to: UInt8.self, capacity: w * h * 4)
        var n = 0
        // A bitmap context's memory starts with the picture's top row.
        for y in stride(from: Int(Double(h) * from), to: Int(Double(h) * to), by: 3) {
            for x in stride(from: w * 4 / 100, to: w * 96 / 100, by: 3) {
                let i = (y * w + x) * 4
                if Int(p[i]) + Int(p[i + 1]) + Int(p[i + 2]) < 3 * 190 { n += 1 }
            }
        }
        return n
    }

    /// Opens a row of Settings and returns the moment of the tap, or nil.
    func openFromSettings(_ row: String, _ label: String, film: Double = 0) -> Date? {
        app.buttons["Menu"].firstMatch.tap()
        let settings = app.buttons["Settings"].firstMatch
        guard settings.waitForExistence(timeout: 8) else { log("\(label): no Settings button"); shot("\(label)-no-settings"); return nil }
        settings.tap(); sleep(2)
        let b = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", row)).firstMatch
        guard b.waitForExistence(timeout: 4) else { log("\(label): no row \(row)"); return nil }
        if !b.isHittable { swipeUpScreen(); sleep(1) }
        if film > 0 { mark(label, film, cap: 12) }
        let t0 = Date()
        tapIt(b, row)
        return t0
    }

    /// Waits until the cover has lifted (trace) or "This did not load." with Try again is up, at most `limit` seconds after
    /// `t0`. It looks only every 4 s: each look is a snapshot of the app, and under XCUITest those held the app's main
    /// thread up to 84 s in run 1, which is what the look then measured. Returns ("lifted" | "did not load" | "NEITHER",
    /// seconds after t0 when seen). The verdict uses the app's own clock (`appSeconds`).
    func outcome(_ t0: Date, limit: Double) -> (String, Double) {
        while Date().timeIntervalSince(t0) < limit {
            sleep(4)
            if traceTail().contains("cover lifted") { return ("lifted", Date().timeIntervalSince(t0)) }
            if app.buttons["Try again"].firstMatch.exists { return ("did not load", Date().timeIntervalSince(t0)) }
        }
        if traceTail().contains("cover lifted") { return ("lifted", Date().timeIntervalSince(t0)) }
        return ("NEITHER", Date().timeIntervalSince(t0))
    }

    func backToHome(_ label: String) {
        readerBack(label, 3)
        let done = app.buttons["Close search"].firstMatch
        if done.waitForExistence(timeout: 4) && done.isHittable { done.tap(); sleep(1) }
    }

    func openFeel(_ label: String) -> Date? {
        tab("Experiments").tap(); sleep(2)
        let essay = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'From the essay'")).firstMatch
        guard essay.waitForExistence(timeout: 8) else { log("\(label): no essay card"); return nil }
        mark(label, 9, cap: 12)
        let t0 = Date()
        essay.tap()
        return t0
    }

    // MARK: S7-firstrun-03 and -03b

    /// The page never says it is drawn, and a web view made to load again would never load. Step 7b lifted the cover 4 s
    /// after the load; since step 7c the cover never lifts onto an undrawn page, so the wait ends on "This did not load."
    /// with Try again, by ReaderStateMachine's rule (step 7d): at least 30 s after the load and 45 s after the page's last
    /// file. No second load. Limits, by the app's clock: the line between 30 s after the load and 60 s after the open,
    /// no "cover lifted" (the page never drew), and Try again can be pressed.
    func testA1_ForcedNoPaintNoStart() {
        executionTimeAllowance = 1200
        launch(["-uiTestingForce", "NOPAINT,NOSTART"])
        var bad: [String] = []
        func judge(_ label: String, _ t0: Date) {
            let (what, s) = outcome(t0, limit: 80)
            let tail = traceTail()
            let shown = traceTime(tail, "page shown"), lifted = traceTime(tail, "cover lifted")
            let gave = traceTime(tail, "gave up waiting: the page loaded and did not draw")
            let again = app.buttons["Try again"].firstMatch
            let pressable = again.exists && again.isHittable
            log("\(label): \(what) at \(String(format: "%.1f", s)) s after the tap (trace: page shown \(String(format: "%.2f", shown)) s, gave up \(String(format: "%.2f", gave)) s, cover lifted \(String(format: "%.2f", lifted)) s after the open), Try again pressable \(pressable ? "yes" : "NO"), new web view \(tail.contains("a new web view") ? "YES" : "no")")
            if what != "did not load" || lifted >= 0 || shown < 0 || gave < shown + 30 - 0.6 || gave > 60
                || !pressable || tail.contains("a new web view") { bad.append(label); shot("\(label)-BAD") }
        }
        for n in 1...2 {
            for (row, k) in [("Privacy policy", "privacy"), ("About", "about")] {
                let label = "a1-\(k)-\(n)"
                guard let t0 = openFromSettings(row, label, film: n == 1 ? 12 : 0) else { bad.append("\(label) not opened"); continue }
                judge(label, t0)
                if n == 1 { shot("\(label)-end") }
                backToHome("\(label)-back")
            }
        }
        if let t0 = openFeel("a1-essay-open") {
            judge("a1-essay", t0)
            shot("a1-essay-end")
            readerBack("a1-essay-back", 3)
        }
        log("RESULT A1 \(bad.isEmpty ? "every page ended on Try again, none lifted undrawn" : "BAD: " + bad.joined(separator: ", "))")
        XCTAssertTrue(bad.isEmpty, "every forced opening ends on Try again within 60 s, never on an undrawn page: \(bad)")
    }

    /// The same, with the step 7 defence (`-uiTestingOld RELOAD`): the page is loaded again in a new web view, which never
    /// loads (the tester's i-b03-2). Before: at most 50 s watched, no assertion.
    func testA2_ForcedNoPaintNoStartOld() {
        executionTimeAllowance = 400
        launch(["-uiTestingForce", "NOPAINT,NOSTART", "-uiTestingOld", "RELOAD"])
        guard let t0 = openFromSettings("Privacy policy", "a2-old-privacy", film: 12) else { return }
        sleep(10)
        shot("a2-old-privacy-at-12s")
        let (what, s) = outcome(t0, limit: 60)
        let tail = traceTail()
        log("a2-old-privacy: \(what) at \(String(format: "%.1f", s)) s after the tap; app clock: page shown \(String(format: "%.2f", traceTime(tail, "page shown"))) s, cover lifted \(String(format: "%.2f", traceTime(tail, "cover lifted"))) s, gave up \(String(format: "%.2f", traceTime(tail, "gave up waiting"))) s after the open; new web view \(tail.contains("a new web view") ? "yes" : "no"); forced no start \(tail.contains("NOSTART") ? "yes" : "no")")
        shot("a2-old-privacy-end")
        backToHome("a2-old-privacy-back")
    }

    /// The first page of the launch is never asked for: "This did not load." with Try again comes by the reader's own
    /// limit (30 s with nothing come, ReaderStateMachine); Try again then shows the page. Limits: 45 s, then 20 s.
    func testA3_ForcedNoLoad() {
        executionTimeAllowance = 400
        launch(["-uiTestingForce", "NOLOAD"])
        guard let t0 = openFromSettings("Privacy policy", "a3-privacy", film: 6) else { XCTFail("no Privacy policy"); return }
        let (what, s) = outcome(t0, limit: 60)
        let tail = traceTail()
        // Step 7e: before the limit the load was asked for again and moved to a second web view, which never started either.
        let askedAgain = traceTime(tail, "asked again"), second = traceTime(tail, "a second web view")
        log("a3-privacy: \(what) at \(String(format: "%.1f", s)) s after the tap; app clock: asked again \(String(format: "%.2f", askedAgain)) s, second web view \(String(format: "%.2f", second)) s, gave up \(String(format: "%.2f", traceTime(tail, "gave up waiting"))) s after the open")
        shot("a3-privacy-did-not-load")
        XCTAssertEqual(what, "did not load", "a load that never starts ends on Try again")
        XCTAssertTrue(askedAgain > 0 && second > askedAgain, "asked again, then a second web view, before the limit")
        let again = app.buttons["Try again"].firstMatch
        if again.exists {
            mark("a3-privacy-try-again", 8, cap: 10)
            let t1 = Date()
            again.tap()
            let (w2, s2) = outcome(t1, limit: 30)
            log("a3-privacy after Try again: \(w2) at \(String(format: "%.1f", s2)) s")
            shot("a3-privacy-after-try-again")
            XCTAssertEqual(w2, "lifted", "Try again shows the page")
        }
        log("RESULT A3 \(what), then Try again")
        backToHome("a3-privacy-back")
    }

    // MARK: S7-firstrun-08

    /// Privacy policy and About from Settings, three times each, filmed: the frame cutter counts "bare" frames (paper and
    /// nothing else). The test also looks at the top half of the screen as often as it can for 3 s after the tap.
    func testB1_SettingsSpinner() { settingsSpinner(old: false) }
    func testB2_SettingsSpinnerOld() { settingsSpinner(old: true) }

    func settingsSpinner(old: Bool) {
        executionTimeAllowance = 600
        let tag = old ? "old" : "new"
        launch(old ? ["-uiTestingOld", "SPIN"] : [])
        var bareShots = 0, allShots = 0
        for n in 1...3 {
            for (row, k) in [("Privacy policy", "privacy"), ("About", "about")] {
                let label = "b-\(tag)-\(k)-\(n)-open"
                guard let t0 = openFromSettings(row, label, film: 7) else { continue }
                var samples: [String] = []
                while Date().timeIntervalSince(t0) < 3 {
                    let at = Date().timeIntervalSince(t0)
                    let ink = inkPixels(0.08, 0.60)
                    samples.append(String(format: "%.1f:%d", at, ink))
                    allShots += 1
                    if ink == 0 { bareShots += 1 }
                }
                sleep(4)
                let tail = traceTail()
                log("\(label): ink in the top half after the tap \(samples.joined(separator: " ")); cover lifted \(String(format: "%.2f", traceTime(tail, "cover lifted"))) s after the open; spinner trace \(tail.contains("cover with the spinner") ? "yes" : "no")")
                backToHome("b-\(tag)-\(k)-\(n)-back")
            }
        }
        log("RESULT B \(tag): \(bareShots) of \(allShots) shots in the first 3 s had no ink in the top half")
    }
}
