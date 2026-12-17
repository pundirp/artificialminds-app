import XCTest
import UIKit

/// Step 7b tester firstrun: the recount on main 13dae9e of rows S7-firstrun-02 (the first essay of a fresh install) and
/// S7-firstrun-03 (Settings > Privacy policy and About stay white). Animations on, the network on, only `-uiTestingTrace`
/// (hidden trace labels, and the trace with the clock in Library/Caches/am-trace.txt, which the workflow copies out).
/// TEST_RUNNER_S7_ARGS adds launch arguments (for example "-uiTestingOld PAINT" for the code before the fix);
/// TEST_RUNNER_S7_K is the number of rounds (one Privacy policy and one About each) per phase.
/// Every page opening prints one line "S7B|PAGE|..." and every first essay one line "S7B|ESSAY|...".
/// Runs only with TEST_RUNNER_S7_OUT set (never in ci.yml's run of every UI test).
final class S7BRecountTests: S7FBase {

    override func setUpWithError() throws {
        try XCTSkipUnless(!(ProcessInfo.processInfo.environment["S7_OUT"] ?? "").isEmpty,
                          "step 7b recount: run with TEST_RUNNER_S7_OUT=<folder>")
    }

    var device: String { UIDevice.current.userInterfaceIdiom == .pad ? "ipad" : "iphone" }
    var extraArgs: [String] { (env["S7_ARGS"] ?? "").split(separator: " ").map(String.init) }
    var rounds: Int { Int(env["S7_K"] ?? "") ?? (device == "ipad" ? 1 : 2) }
    var variant: String { extraArgs.isEmpty ? "new" : "old" }

    func out(_ kind: String, _ text: String) {
        print("S7B|\(kind)|\(device)|\(variant)|\(text)")
        say(kind + " " + text)
    }

    // MARK: Launch and Home

    func launchApp(_ more: [String] = [], _ label: String) {
        app.terminate()
        app = XCUIApplication()
        app.launchArguments = ["-uiTestingTrace"] + extraArgs + more
        let t0 = Date()
        mark(label, 30, cap: 10)
        app.launch()
        let anyBand = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'band-' AND NOT (identifier BEGINSWITH 'band-title')"))
        let pill = app.buttons.matching(NSPredicate(format: "label == 'Read' OR label == 'Open the gallery'")).firstMatch
        var homeAt = -1.0
        while Date().timeIntervalSince(t0) < 90 {
            if anyBand.allElementsBoundByIndex.contains(where: { $0.isHittable }) || (pill.exists && pill.isHittable) || app.buttons["Back"].firstMatch.exists {
                homeAt = Date().timeIntervalSince(t0); break
            }
            usleep(500_000)
        }
        out("LAUNCH", "\(label) args=\(app.launchArguments.joined(separator: " ")) home-or-reader at \(String(format: "%.1f", homeAt)) s")
        sleep(3)
        shot(label)
        toHome()
    }

    /// Back to Home from wherever the app is: sheets closed, readers popped, the Home tab.
    func toHome() {
        for _ in 0..<4 {
            let done = app.buttons["Done"].firstMatch
            if done.exists && done.isHittable { done.tap(); sleep(1); continue }
            if let c = topClose() { c.tap(); sleep(2); continue }
            let back = app.buttons["Back"].firstMatch
            if back.exists && back.isHittable { back.tap(); sleep(2); continue }
            break
        }
        let h = tab("Home")
        if h.exists && h.isHittable { h.tap(); sleep(1) }
    }

    func card(_ title: String) -> XCUIElement {
        let b = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'band-' AND label CONTAINS[c] %@", title)).firstMatch
        if b.exists { return b }
        return app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS[c] %@ AND (elementType == %d OR elementType == %d)",
                                                                      title, XCUIElement.ElementType.button.rawValue, XCUIElement.ElementType.other.rawValue)).firstMatch
    }

    /// Drags the screen until the element's middle sits clear of the bars (the tester's helper).
    @discardableResult
    func bringIntoView(_ e: XCUIElement, _ name: String, tries: Int = 14) -> Bool {
        guard e.waitForExistence(timeout: 6) else { say("bringIntoView missing \(name)"); return false }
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

    func traceText(_ id: String) -> String {
        let e = app.staticTexts[id].firstMatch
        return e.exists ? e.label : ""
    }

    /// The reader's trace lines worth keeping for these rows, joined.
    func traceKeys(_ id: String = "reader-trace-tail") -> String {
        traceText(id).split(separator: "\n").filter {
            $0.contains("cover lifted") || $0.contains("painted") || $0.contains("page shown") || $0.contains("not drawn")
                || $0.contains("backstop") || $0.contains("fail") || $0.contains("did not load") || $0.contains("cover stays") || $0.contains("gave up")
        }.suffix(10).joined(separator: " / ")
    }

    /// Opens an essay's card from Home and films its opening; logs the trace.
    func openEssay(_ title: String, _ label: String, window: Double) -> Bool {
        let idled = idle()
        if idled > 0 { out("IDLE", "\(label) \(idled) s on Home before the tap") }
        let c = card(title)
        let openTitle = app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", title)).firstMatch
        if !(c.waitForExistence(timeout: 4) || openTitle.exists) { shot(label + "-card-not-found"); out("ESSAY", "\(label) card not found"); return false }
        if c.exists {
            guard bringIntoView(c, label) else { shot(label + "-card-not-in-view"); out("ESSAY", "\(label) card not in view"); return false }
            c.tap(); sleep(2)
        }
        if !app.buttons["Back"].firstMatch.exists {
            let pill = app.buttons.matching(NSPredicate(format: "label == 'Read'")).firstMatch
            guard bringIntoView(pill, label + "-pill") else { shot(label + "-no-pill"); out("ESSAY", "\(label) no Read pill"); return false }
            mark(label + "-open", window, cap: 20)
            let t0 = Date()
            pill.tap()
            var shotAt: [Double] = [2, 5, 8]
            while Date().timeIntervalSince(t0) < window - 0.3 {
                if let s = shotAt.first, Date().timeIntervalSince(t0) >= s { shot("\(label)-at-\(Int(s))s"); shotAt.removeFirst() }
                usleep(200_000)
            }
        }
        shot(label + "-opened")
        out("ESSAY", "\(label) opened; trace: " + traceKeys())
        return true
    }

    /// Three screens down, then Back to Home.
    func readAndBack(_ label: String) {
        mark(label + "-read", 7.6, cap: 3)
        for _ in 0..<3 { swipeUpScreen(); usleep(1_800_000) }
        shot(label + "-read")
        readerBack(label + "-back", 4)
        toHome()
    }

    // MARK: Settings pages (row 03)

    /// The share of the given rectangle (points) whose pixels differ from the page's paper (sampled at the left edge
    /// of the screen at the same height) by more than 10 levels, 0 to 1. With no rectangle: the screen's middle band.
    func inkShare(_ rect: CGRect? = nil) -> Double {
        guard let cg = XCUIScreen.main.screenshot().image.cgImage else { return -1 }
        let w = cg.width, h = cg.height
        guard let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                                  space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
              let data = ctx.data else { return -1 }
        ctx.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))
        let p = data.bindMemory(to: UInt8.self, capacity: w * h * 4)
        let sz = screenSize()
        let k = Double(w) / Double(max(1, sz.width))
        let r = rect ?? CGRect(x: sz.width * 0.05, y: sz.height * 0.30, width: sz.width * 0.90, height: sz.height * 0.60)
        let x0 = max(0, Int(Double(r.minX) * k)), x1 = min(w - 1, Int(Double(r.maxX) * k))
        let y0 = max(0, Int(Double(r.minY) * k)), y1 = min(h - 1, Int(Double(r.maxY) * k))
        guard x1 > x0, y1 > y0 else { return -1 }
        // The context's memory holds the picture top row first.
        func px(_ x: Int, _ y: Int) -> (Int, Int, Int) {
            let i = (y * w + x) * 4
            return (Int(p[i]), Int(p[i + 1]), Int(p[i + 2]))
        }
        var ink = 0, all = 0
        for y in stride(from: y0, to: y1, by: 5) {
            let paper = px(max(2, Int(Double(w) * 0.015)), y)
            for x in stride(from: x0, to: x1, by: 5) {
                let c = px(x, y)
                if abs(c.0 - paper.0) + abs(c.1 - paper.1) + abs(c.2 - paper.2) > 30 { ink += 1 }
                all += 1
            }
        }
        return all > 0 ? Double(ink) / Double(all) : -1
    }

    /// About's globe: brought on screen; drawn when 10 percent or more of its box differs from the paper.
    func globeCheck(_ label: String, first: Bool) {
        let g = app.images.matching(NSPredicate(format: "label BEGINSWITH 'A globe'")).firstMatch
        guard g.waitForExistence(timeout: 3) else { out("GLOBE", "\(label) no globe image in the page"); shot(label + "-no-globe"); return }
        _ = bringIntoView(g, label + "-globe", tries: 6)
        sleep(1)
        let f = g.frame
        let ink = inkShare(f.insetBy(dx: f.width * 0.1, dy: f.height * 0.1))
        let drawn = ink >= 0.10
        out("GLOBE", "\(label) frame \(Int(f.minX)),\(Int(f.minY)) \(Int(f.width))x\(Int(f.height)) ink \(String(format: "%.3f", ink)) drawn \(drawn ? "yes" : "NO")")
        if !drawn || first { shot(label + "-globe") }
    }

    /// One opening of a Settings row: shots at 2 s and 9 s, the trace once (did the cover lift), Back, Done.
    func openPage(_ row: String, _ key: String, _ phase: String, _ n: Int) {
        let idled = idle()
        let settings = app.buttons["Settings"].firstMatch
        guard settings.waitForExistence(timeout: 8) else { out("PAGE", "\(phase) \(key) \(n): no Settings button"); shot("\(phase)-no-settings"); toHome(); return }
        settings.tap(); sleep(2)
        let b = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", row)).firstMatch
        guard b.waitForExistence(timeout: 4) else { out("PAGE", "\(phase) \(key) \(n): no row"); toHome(); return }
        if !b.isHittable { swipeUpScreen(); sleep(1) }
        let label = "\(phase)-\(key)-\(n)"
        mark(label, 10, cap: 10)
        tapIt(b, row)
        // No query of the app while the page comes (XCUITest's queries hold the app's main thread for seconds):
        // the screen alone at 2 s and 9 s, then the trace once. The film and the trace give the verdict.
        usleep(2_000_000); shot("\(label)-at-2s")
        usleep(6_500_000); shot("\(label)-at-9s")
        let tr = traceKeys()
        let blank = !tr.contains("cover lifted")
        out("PAGE", "\(phase) \(key) \(n) idle \(idled) s: cover \(blank ? "NOT lifted by 9 s" : "lifted") | trace: \(tr)")
        if blank {
            usleep(10_000_000); shot("LATE-\(label)-at-19s")
            out("PAGE", "LATE \(label) at 19 s trace: " + traceText("reader-trace").replacingOccurrences(of: "\n", with: " / "))
        }
        if key == "about" && n == 1 { shot("\(label)-globe-view"); swipeUpScreen(); usleep(800_000); shot("\(label)-globe-scrolled") }
        readerBack(label + "-back", 3)
        let done = app.buttons["Done"].firstMatch
        if done.waitForExistence(timeout: 4) && done.isHittable { done.tap(); sleep(1) }
        toHome()
    }

    /// Pauses on Home before an opening when TEST_RUNNER_S7_IDLE is 1: 0, 40, 0, 75, 0, 30, 0, 90, 0, 55 s in turn
    /// (the no-draw of row 03d followed an idle pause, when WebKit's GPU process had quit).
    static var idleTurn = 0
    func idle() -> Int {
        guard env["S7_IDLE"] == "1" else { return 0 }
        let cycle = [0, 40, 0, 75, 0, 30, 0, 90, 0, 55]
        let s = cycle[S7BRecountTests.idleTurn % cycle.count]
        S7BRecountTests.idleTurn += 1
        if s > 0 { sleep(UInt32(s)) }
        return s
    }

    func phase(_ name: String) {
        guard rounds > 0 else { return }
        for n in 1...rounds {
            openPage("Privacy policy", "privacy", name, n)
            openPage("About Artificial Minds", "about", name, n)
        }
    }

    // MARK: Tests, one per fresh install

    /// Row 02, then row 03 after an essay, online; then an offline launch with row 03 first and after an essay.
    /// With TEST_RUNNER_S7_ARGS set (the code before a fix), row 02 alone.
    func test_b02_FirstEssayThenPages() {
        executionTimeAllowance = 3000
        launchApp([], "b02-launch")
        _ = openEssay("Aldous Finch", "b02-first-essay", window: 15)
        readAndBack("b02-first-essay")
        if !extraArgs.isEmpty || rounds == 0 { return }
        phase("online-after-essay")
        XCUIDevice.shared.press(.home); sleep(3)
        launchApp(["-uiTestingOffline"], "b02-offline-launch")
        phase("offline-first")
        _ = openEssay("Can Artificial Minds Feel", "b02-offline-essay", window: 10)
        readAndBack("b02-offline-essay")
        phase("offline-after-essay")
        out("DONE", "rounds per phase \(rounds)")
    }

    /// Row 03 as the first thing after a fresh install, online; then after an essay.
    func test_b03_PagesFirst() {
        executionTimeAllowance = 3000
        launchApp([], "b03-launch")
        phase("online-first")
        _ = openEssay("Can Artificial Minds Feel", "b03-essay", window: 10)
        readAndBack("b03-essay")
        phase("online-after-essay")
        out("DONE", "rounds per phase \(rounds)")
    }

    /// Slow connection (TEST_RUNNER_S7_ARGS "-uiTestingNetSlow"): the first essay and Privacy policy, each watched 70 s
    /// with no touch. The page must come, and "This did not load." must not show (trace "gave up", screen text).
    func test_b04_SlowNet() {
        executionTimeAllowance = 900
        launchApp([], "b04-launch")
        func watchSlow(_ label: String) {
            let line = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'This did not load'")).firstMatch
            var seen = false
            let t0 = Date()
            var shotsAt: [Double] = [5, 15, 30, 50, 70]
            while Date().timeIntervalSince(t0) < 70 {
                usleep(2_000_000)
                if line.exists { seen = true }
                if let s = shotsAt.first, Date().timeIntervalSince(t0) >= s { shot("\(label)-at-\(Int(s))s"); shotsAt.removeFirst() }
            }
            out("SLOW", "\(label): line seen \(seen ? "YES" : "no"); trace: " + traceKeys())
        }
        let c = card("Aldous Finch")
        if c.waitForExistence(timeout: 6), bringIntoView(c, "b04-finch") { c.tap(); sleep(2) }
        let pill = app.buttons.matching(NSPredicate(format: "label == 'Read'")).firstMatch
        if !app.buttons["Back"].firstMatch.exists, bringIntoView(pill, "b04-pill") {
            mark("b04-finch-open", 20, cap: 20); pill.tap()
        }
        watchSlow("b04-finch")
        readerBack("b04-finch-back", 3); toHome()
        let settings = app.buttons["Settings"].firstMatch
        if settings.waitForExistence(timeout: 8) {
            settings.tap(); sleep(2)
            let b = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Privacy policy'")).firstMatch
            if b.waitForExistence(timeout: 4) { mark("b04-privacy-open", 20, cap: 20); tapIt(b, "Privacy policy") }
            watchSlow("b04-privacy")
            readerBack("b04-privacy-back", 3); toHome()
        }
    }

    /// The app icon on the Home Screen (the workflow sets the appearance, light or dark, before this test; the
    /// launch-argument field names it). The icon changed in bc09841.
    func test_b05_Icon() {
        executionTimeAllowance = 300
        let look = extraArgs.first ?? "light"
        app.launchArguments = []
        app.launch()
        sleep(6)
        XCUIDevice.shared.press(.home)
        sleep(2)
        let icon = springboard.icons.matching(NSPredicate(format: "label CONTAINS[c] 'Artificial'")).firstMatch
        var pages = 0
        while !(icon.exists && icon.isHittable) && pages < 6 {
            springboard.swipeLeft(); sleep(1); pages += 1
        }
        out("ICON", "\(look): found \(icon.exists), label '\(icon.exists ? icon.label : "")', frame \(icon.exists ? "\(icon.frame)" : "-"), after \(pages) swipes")
        shot("icon-home-\(look)")
    }
}
