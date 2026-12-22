import XCTest
import UIKit

/// Step 7, the shell fixer (branch fix/step7-shell): proofs for the tester firstrun's rows S7-firstrun-01, -02, -04, -05
/// and -06, as the owner meets them: animations on, no `-uiTesting` (only `-uiTestingTrace`, which adds hidden trace
/// labels and writes the trace with the clock to the app's Library/Caches/am-trace.txt). Each transition is marked
/// (S7SBase.mark), so the workflow cuts the simulator's screen video into frames around it and counts blank frames.
/// Each row runs as shipped now, then with `-uiTestingOld <row>`, the code before the fix, for comparison.
/// Every measure is also printed as one `S7SHELL|` line.
final class Step7ShellFixTests: S7SBase {

    static let owner = ["-uiTestingTrace", "-introDismissed", "YES"]

    /// Filmed proofs, 30 to 40 minutes a device: they run only where a folder for the pictures is given
    /// (TEST_RUNNER_S7_OUT, as the step 7 shell workflow did), never in ci.yml's run of every UI test.
    override func setUpWithError() throws {
        try XCTSkipUnless(!(ProcessInfo.processInfo.environment["S7_OUT"] ?? "").isEmpty,
                          "filmed proofs: run with TEST_RUNNER_S7_OUT=<folder>")
    }

    var device: String { UIDevice.current.userInterfaceIdiom == .pad ? "ipad" : "iphone" }

    func log(_ text: String) {
        print("S7SHELL|\(device)|\(testTag)|\(text)")
        say(text)
    }

    func launch(_ extra: [String] = [], forget: Bool = true) {
        app.terminate()
        app = XCUIApplication()
        app.launchArguments = Self.owner + (forget ? ["-uiTestingForgetPlace"] : []) + extra
        app.launch()
        XCTAssertTrue(tab("Home").waitForExistence(timeout: 90), "the tabs are up")
        sleep(3)
    }

    /// Drags the screen until the element's middle sits clear of the bars (the tester's helper, S7FJourneyTests).
    @discardableResult
    func bringIntoView(_ e: XCUIElement, _ name: String, tries: Int = 14) -> Bool {
        guard e.waitForExistence(timeout: 6) else { log("bringIntoView missing \(name)"); return false }
        let s = screenSize()
        let top = s.height * 0.16, bottom = s.height * 0.80
        for _ in 0..<tries {
            guard e.exists else { return false }
            let f = e.frame
            if f.height > 0, f.midY >= top, f.midY <= bottom, f.minX >= 0, f.maxX <= s.width + 1 { return true }
            let far = abs(f.midY - (f.midY < top ? top : bottom)) > s.height * 2.5
            if f.midY > bottom {
                let a = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.78))
                a.press(forDuration: 0.02, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: far ? 0.05 : 0.38)),
                        withVelocity: far ? .fast : .default, thenHoldForDuration: far ? 0 : 0.1)
            } else {
                let a = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.35))
                a.press(forDuration: 0.02, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: far ? 0.98 : 0.72)),
                        withVelocity: far ? .fast : .default, thenHoldForDuration: far ? 0 : 0.1)
            }
            usleep(700_000)
        }
        let f = e.frame
        return f.height > 0 && f.midY >= top && f.midY <= bottom
    }

    /// The words of the page in the reader or experiment (its web view), top to bottom, that are on the screen.
    func pageWords() -> [String] {
        let s = screenSize()
        guard let root = try? app.webViews.firstMatch.snapshot() else { return [] }
        var out: [(CGFloat, String)] = []
        func walk(_ n: XCUIElementSnapshot) {
            if n.elementType == .staticText, n.label.count > 24, n.frame.maxY > 60, n.frame.minY < s.height, n.frame.height > 4 {   // also a paragraph taller than the screen
                out.append((n.frame.minY, String(n.label.prefix(50))))
            }
            for c in n.children { walk(c) }
        }
        walk(root)
        return out.sorted { $0.0 < $1.0 }.map(\.1)
    }

    func trace(_ id: String) -> String {
        let e = app.staticTexts[id].firstMatch
        return e.exists ? e.label : ""
    }

    // MARK: S7-firstrun-03: Privacy policy and About from Settings, many times, from a fresh install on

    /// The share of the screen's middle (under the bar, over the home indicator) that is not near-white, 0 to 1.
    func inkShare() -> Double {
        guard let cg = XCUIScreen.main.screenshot().image.cgImage else { return -1 }
        let w = cg.width, h = cg.height
        guard let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                                  space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
              let data = ctx.data else { return -1 }
        ctx.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))
        let p = data.bindMemory(to: UInt8.self, capacity: w * h * 4)
        var ink = 0, all = 0
        for y in stride(from: h * 30 / 100, to: h * 90 / 100, by: 6) {
            for x in stride(from: w * 5 / 100, to: w * 95 / 100, by: 6) {
                let i = (y * w + x) * 4
                if Int(p[i]) + Int(p[i + 1]) + Int(p[i + 2]) < 3 * 215 { ink += 1 }
                all += 1
            }
        }
        return all > 0 ? Double(ink) / Double(all) : -1
    }

    func test0_S703PrivacyAboutRepeated() { privacyAbout(old: false) }
    func test0b_S703PrivacyAboutRepeatedOld() { privacyAbout(old: true) }

    func privacyAbout(old: Bool) {
        executionTimeAllowance = 1500
        launch(old ? ["-uiTestingOld", "PAINT,S701"] : [])
        let rounds = old ? 5 : UIDevice.current.userInterfaceIdiom == .pad ? 8 : 20
        var blank: [String] = []
        var times: [String] = []
        for n in 1...rounds {
            for (row, k) in [("Privacy policy", "privacy"), ("About", "about")] {
                app.buttons["Menu"].firstMatch.tap()
                let settings = app.buttons["Settings"].firstMatch
                guard settings.waitForExistence(timeout: 8) else { log("round \(n): no Settings button"); shot("s703-no-settings-\(n)"); return }
                settings.tap(); sleep(2)
                let b = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", row)).firstMatch
                guard b.waitForExistence(timeout: 4) else { log("round \(n): no row \(row)"); continue }
                if !b.isHittable { swipeUpScreen(); sleep(1) }
                let label = "s703-\(old ? "old" : "new")-\(k)-\(n)"
                if n <= 2 || n == rounds { mark(label, 8, cap: 8) }
                let t0 = Date()
                tapIt(b, row)
                // Until the page has text on screen (the screen's middle has ink), at most 20 s, sampled every 0.5 s.
                var drawnAt = -1.0
                var lifted = -1.0
                while Date().timeIntervalSince(t0) < 20 {
                    usleep(500_000)
                    // Under 30 percent of the screen: the cover's own picture (Privacy's) ends above it. The trace label is
                    // read once at the end: reading it every half second held the app's main thread (step 6).
                    if inkShare() > 0.004 { drawnAt = Date().timeIntervalSince(t0); break }
                }
                let tail = trace("reader-trace-tail")
                if let r = tail.range(of: "cover lifted") { let pre = tail[..<r.lowerBound]; if let m = pre.range(of: "[", options: .backwards), let e = pre[m.upperBound...].range(of: " ms]") { lifted = (Double(pre[m.upperBound..<e.lowerBound]) ?? -1000) / 1000 } }
                let line = "\(old ? "old" : "new") \(k) \(n): cover lifted \(String(format: "%.1f", lifted)) s, drawn \(drawnAt < 0 ? "NEVER in 20 s" : String(format: "%.1f s", drawnAt))"
                times.append(line)
                log(line)
                if drawnAt < 0 {
                    blank.append("\(k) \(n)")
                    shot("s703-BLANK-\(k)-\(n)")
                    log("trace of the blank page: " + trace("reader-trace").replacingOccurrences(of: "\n", with: " / "))
                    log("trace tail: " + trace("reader-trace-tail").replacingOccurrences(of: "\n", with: " / "))
                }
                readerBack("s703-\(old ? "old" : "new")-\(k)-back-\(n)", 3)
                let done = app.buttons["Done"].firstMatch
                if done.waitForExistence(timeout: 4) && done.isHittable { done.tap(); sleep(1) }
            }
        }
        log("RESULT \(times.count) opens, blank: \(blank.isEmpty ? "none" : blank.joined(separator: ", "))")
        if !old { XCTAssertTrue(blank.isEmpty, "a page from Settings stayed white: \(blank)") }
    }

    // MARK: S7-firstrun-04 and -05: the place over two quits and an offline launch; a reopened essay's cover

    func test1_S704PlaceOverQuits() { placeOverQuits(old: false) }
    func test2_S704PlaceOverQuitsOld() { placeOverQuits(old: true) }

    func openFeelFromExperiments(_ label: String) {
        tab("Experiments").tap(); sleep(2)
        let essay = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'From the essay'")).firstMatch
        guard essay.waitForExistence(timeout: 8) else { log("\(label): no essay card"); return }
        mark(label, 9, cap: 16)
        essay.tap()
        watch(label, 8.7)
        shot(label)
    }

    func placeOverQuits(old: Bool) {
        executionTimeAllowance = 600
        let tag = old ? "old" : "new"
        let oldArgs = old ? ["-uiTestingOld", "S704,S705,S701,PAINT"] : []
        launch(oldArgs)
        openFeelFromExperiments("s704-\(tag)-open")
        // Read down as a reader does.
        for _ in 0..<3 { swipeUpScreen(); usleep(1_800_000) }
        sleep(2)
        let before = pageWords()
        log("\(tag) before: " + before.prefix(4).joined(separator: " | "))
        // Back to the list and in again (row 05: the cover, then the kept place).
        readerBack("s704-\(tag)-back", 4)
        let essay = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'From the essay'")).firstMatch
        if essay.waitForExistence(timeout: 5) {
            mark("s705-\(tag)-reopen", 9, cap: 16); essay.tap(); watch("s705-\(tag)-reopen", 8.7)
        }
        let reopened = pageWords()
        log("\(tag) reopened: " + reopened.prefix(4).joined(separator: " | ") + " | same \(!Set(before).isDisjoint(with: reopened))")
        log("\(tag) reopen trace: " + trace("reader-trace-tail").split(separator: "\n").filter { $0.contains("restore") || $0.contains("cover lifted") || $0.contains("page shown") }.joined(separator: " / "))
        var results: [String] = []
        for (i, how) in ["quit 1", "quit 2", "quit 3 offline"].enumerated() {
            XCUIDevice.shared.press(.home)
            sleep(3)
            app.terminate()
            sleep(2)
            app = XCUIApplication()
            app.launchArguments = Self.owner + oldArgs + (i == 2 ? ["-uiTestingOffline"] : [])
            let label = "s704-\(tag)-launch-\(i + 1)"
            mark(label, 30, cap: 16)
            app.launch()
            watch(label, 29.7)
            shot(label)
            let now = pageWords()
            let same = !Set(before).isDisjoint(with: now)
            results.append("\(how): \(same ? "kept" : "LOST")")
            log("\(tag) after \(how): " + now.prefix(4).joined(separator: " | ") + " | same as before \(same)")
            log("\(tag) after \(how) trace: " + trace("reader-trace").split(separator: "\n").filter { $0.contains("restore") || $0.contains("state:") }.joined(separator: " / "))
        }
        log("\(tag) RESULT " + results.joined(separator: ", "))
        if !old {
            XCTAssertFalse(before.isEmpty, "the test read the words on the screen")
            XCTAssertFalse(results.contains { $0.contains("LOST") }, "the place is kept over two quits and an offline launch: \(results)")
        }
    }

    // MARK: S7-firstrun-01: Back from a search result

    func test3_S701SearchBack() { searchBack(old: false) }
    func test4_S701SearchBackOld() { searchBack(old: true) }

    func searchBack(old: Bool) {
        executionTimeAllowance = 400
        let tag = old ? "old" : "new"
        launch(old ? ["-uiTestingOld", "S701"] : [])
        for q in ["toddler", "Smallville experiment"] {
            let f = app.textFields["search-field"].firstMatch
            if !f.exists { tapIt(app.buttons["Search"].firstMatch, "Search"); sleep(2) }
            guard f.waitForExistence(timeout: 6) else { log("no search field"); return }
            // As the owner: the field has the keys, the word typed, the first result tapped with the keyboard up.
            let clear = app.buttons["Clear"].firstMatch
            if clear.exists && clear.isHittable { clear.tap(); usleep(500_000) }
            f.tap(); usleep(600_000)
            f.typeText(q)
            sleep(3)
            let rows = app.buttons.matching(identifier: "search-row").allElementsBoundByIndex
            guard let r = rows.first else { log("no rows for \(q)"); continue }
            let k = clean(q)
            mark("s701-\(tag)-\(k)-open", 9, cap: 6)
            if r.isHittable { r.tap() } else { tapAt(r.frame) }
            watch("s701-\(tag)-\(k)-open", 8.7)
            readerBack("s701-\(tag)-\(k)-back", 5)
            shot("s701-\(tag)-\(k)-after-back")
            let rowsAfter = app.buttons.matching(identifier: "search-row").count
            let keyboard = app.keyboards.firstMatch.exists
            log("\(tag) \(q): after Back rows \(rowsAfter), keyboard \(keyboard ? "up" : "down"), field '\((f.value as? String) ?? "")'")
            if !old {
                XCTAssertGreaterThan(rowsAfter, 0, "the results are there after Back")
                XCTAssertFalse(keyboard, "no keyboard over the results after Back")
            }
        }
        let done = app.buttons["Done"].firstMatch
        if done.exists && done.isHittable { done.tap(); sleep(1) }
    }

    // MARK: S7-firstrun-02: an experiment opened from the tab and from its essay

    func test5_S702Experiment() { experiment(old: false) }
    func test6_S702ExperimentOld() { experiment(old: true) }

    func experiment(old: Bool) {
        executionTimeAllowance = 500
        let tag = old ? "old" : "new"
        launch(old ? ["-uiTestingOld", "S702"] : [])
        // From the Experiments tab.
        tab("Experiments").tap(); sleep(3)
        let e = app.buttons.matching(NSPredicate(format: "label BEGINSWITH '1. '")).firstMatch
        if e.waitForExistence(timeout: 6) {
            let tabBefore = tab("Experiments").frame
            mark("s702-\(tag)-tab-open", 8, cap: 16)
            e.tap()
            usleep(900_000)
            shot("s702-\(tag)-tab-at-1s")
            let close = app.buttons["Close"].firstMatch
            log("\(tag) tab open at about 1 s: Close at \(close.exists ? "\(close.frame)" : "none"), tab bar item \(tab("Experiments").exists ? "\(tab("Experiments").frame)" : "gone") (was \(tabBefore))")
            watch("s702-\(tag)-tab-open", 6.5)
            log("\(tag) tab open settled: Close at \(close.exists ? "\(close.frame)" : "none")")
            log("\(tag) tab open trace: " + trace("experiment-trace-tail").split(separator: "\n").suffix(14).joined(separator: " / "))
            readerBack("s702-\(tag)-tab-close", 4)
        }
        // From the essay: the essay's link to the first experiment.
        openFeelFromExperiments("s702-\(tag)-essay")
        let link = app.links.matching(NSPredicate(format: "label CONTAINS[c] 'Mirror Search'")).firstMatch
        if bringIntoView(link, "experiment-link", tries: 30) {
            mark("s702-\(tag)-essay-link-open", 8, cap: 16)
            tapAt(link.frame)
            watch("s702-\(tag)-essay-link-open", 7.7)
            shot("s702-\(tag)-essay-link-opened")
            log("\(tag) essay link trace: " + trace("experiment-trace-tail").split(separator: "\n").suffix(14).joined(separator: " / "))
            readerBack("s702-\(tag)-essay-link-close", 4)
        } else { log("\(tag): the link was not found") }
        readerBack("s702-\(tag)-essay-back", 4)
    }

    // MARK: S7-firstrun-06: Privacy policy and About from Settings

    func test7_S706Settings() {
        executionTimeAllowance = 300
        launch()
        for (row, k) in [("Privacy policy", "privacy"), ("About", "about")] {
            app.buttons["Menu"].firstMatch.tap()
            tapIt(app.buttons["Settings"].firstMatch, "Settings"); sleep(2)
            let b = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", row)).firstMatch
            guard b.waitForExistence(timeout: 4) else { log("no row \(row)"); continue }
            if !b.isHittable { swipeUpScreen(); sleep(1) }
            mark("s706-\(k)-open", 8, cap: 10)
            tapIt(b, row)
            watch("s706-\(k)-open", 7.7)
            readerBack("s706-\(k)-back", 4)
            let done = app.buttons["Done"].firstMatch
            if done.waitForExistence(timeout: 3) && done.isHittable { done.tap(); sleep(1) }
        }
    }
}
