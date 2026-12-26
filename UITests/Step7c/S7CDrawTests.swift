import XCTest
import UIKit

/// Step 7c, S7-firstrun-03d: a page WebKit loaded and did not draw for 20 to 35 s. One test is one fresh install (the
/// workflow erases the simulator before it): the app is launched with `-uiTestingTrace -uiTestingDrawTrace` (and
/// TEST_RUNNER_S7_ARGS), then
/// the openings in TEST_RUNNER_S7_SEQ are made in turn (privacy, about, finch, feel), each after the app has stood
/// TEST_RUNNER_S7_IDLE seconds on Home, so the reader's spare web view has stood idle as long as a reader's would.
/// Each opening is watched TEST_RUNNER_S7_WATCH seconds without a touch and without a query of the app: one screenshot
/// a second, and the share of the page's area that differs from the paper. Lines: "S7C|OPEN|...", "S7C|INK|...".
/// The app's trace (Library/Caches/am-trace.txt) holds the rest; the workflow copies it out.
/// Runs only with TEST_RUNNER_S7_OUT set (never in ci.yml's run of every UI test).
final class S7CDrawTests: S7SBase {

    override func setUpWithError() throws {
        try XCTSkipUnless(!(ProcessInfo.processInfo.environment["S7_OUT"] ?? "").isEmpty,
                          "step 7c draw: run with TEST_RUNNER_S7_OUT=<folder>")
    }

    var device: String { UIDevice.current.userInterfaceIdiom == .pad ? "ipad" : "iphone" }
    var extraArgs: [String] { (env["S7_ARGS"] ?? "").split(separator: " ").map(String.init) }
    var sequence: [String] { (env["S7_SEQ"] ?? "privacy,about,finch").split(separator: ",").map(String.init) }
    var idle: Double { Double(env["S7_IDLE"] ?? "") ?? 20 }
    var watchFor: Double { Double(env["S7_WATCH"] ?? "") ?? 30 }
    var install: String { env["S7_REP"] ?? "rep" }

    func out(_ kind: String, _ text: String) {
        print("S7C|\(kind)|\(device)|\(install)|\(text)")
    }

    func launchApp() {
        app.terminate()
        app = XCUIApplication()
        app.launchArguments = ["-uiTestingTrace", "-uiTestingDrawTrace"] + extraArgs
        let t0 = Date()
        app.launch()
        let anyBand = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'band-' AND NOT (identifier BEGINSWITH 'band-title')"))
        var homeAt = -1.0
        while Date().timeIntervalSince(t0) < 90 {
            if anyBand.allElementsBoundByIndex.contains(where: { $0.isHittable }) || app.buttons["Menu"].firstMatch.exists {
                homeAt = Date().timeIntervalSince(t0); break
            }
            usleep(500_000)
        }
        out("LAUNCH", "args=\(app.launchArguments.joined(separator: " ")) home at \(String(format: "%.1f", homeAt)) s")
    }

    /// Back to Home from wherever the app is: sheets closed, readers popped, the Home tab.
    func toHome() {
        for _ in 0..<4 {
            let done = app.buttons["Done"].firstMatch, search = app.buttons["Close search"].firstMatch
            if done.exists && done.isHittable { done.tap(); sleep(1); continue }
            if search.exists && search.isHittable { search.tap(); sleep(1); continue }
            if let c = topClose() { c.tap(); sleep(2); continue }
            let back = app.readerLogo
            if back.exists && back.isHittable { app.readerSwipeBack(); sleep(2); continue }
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

    /// Drags the screen until the element's middle sits clear of the bars (the step 7 tester's helper).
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

    /// The share of the page's area whose pixels differ from the paper (the screen's right edge at the same height) by
    /// more than 10 levels a channel on average, 0 to 1. The area: the middle of the screen under the bar, right of the
    /// iPad's Contents column.
    func inkShare(_ s: XCUIScreenshot, _ what: String) -> Double {
        guard let cg = s.image.cgImage else { return -1 }
        let w = cg.width, h = cg.height
        guard let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                                  space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
              let data = ctx.data else { return -1 }
        ctx.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))
        let p = data.bindMemory(to: UInt8.self, capacity: w * h * 4)
        // The iPad's essays have the Contents column at the left; the Settings pages (About, Privacy) have none.
        let essay = what == "finch" || what == "feel"
        let x0 = Int(Double(w) * (device == "ipad" && essay ? 0.40 : 0.06)), x1 = Int(Double(w) * 0.94)
        let y0 = Int(Double(h) * 0.25), y1 = Int(Double(h) * 0.90)
        func px(_ x: Int, _ y: Int) -> (Int, Int, Int) {
            let i = (y * w + x) * 4
            return (Int(p[i]), Int(p[i + 1]), Int(p[i + 2]))
        }
        var ink = 0, all = 0
        for y in stride(from: y0, to: y1, by: 6) {
            let paper = px(max(2, Int(Double(w) * 0.98)), y)
            for x in stride(from: x0, to: x1, by: 6) {
                let c = px(x, y)
                if abs(c.0 - paper.0) + abs(c.1 - paper.1) + abs(c.2 - paper.2) > 30 { ink += 1 }
                all += 1
            }
        }
        return all > 0 ? Double(ink) / Double(all) : -1
    }

    /// A small JPEG of the screen into the output folder.
    func smallShot(_ s: XCUIScreenshot, _ label: String) {
        guard let d = outDir else { return }
        let img = s.image
        let scale: CGFloat = 0.33
        let size = CGSize(width: img.size.width * scale, height: img.size.height * scale)
        let r = UIGraphicsImageRenderer(size: size)
        let small = r.image { _ in img.draw(in: CGRect(origin: .zero, size: size)) }
        S7SBase.counter += 1
        let file = String(format: "%04d", S7SBase.counter) + "__" + clean(install + "-" + label) + ".jpg"
        try? small.jpegData(compressionQuality: 0.6)?.write(to: d.appendingPathComponent(file))
    }

    /// Watches the screen after a tap: a screenshot a second, no query of the app.
    func watchOpening(_ n: Int, _ what: String, tapped t0: Date) {
        out("OPEN", "\(n)|\(what)|tap \(String(format: "%.3f", t0.timeIntervalSince1970))")
        var line: [String] = []
        var k = 0
        while Date().timeIntervalSince(t0) < watchFor {
            let target = t0.addingTimeInterval(Double(k + 1))
            let wait = target.timeIntervalSinceNow
            if wait > 0 { usleep(UInt32(wait * 1_000_000)) }
            let s = XCUIScreen.main.screenshot()
            let t = Date().timeIntervalSince(t0)
            let ink = inkShare(s, what)
            line.append(String(format: "%.1f:%.3f", t, ink))
            if k == 4 || k == 9 || k == 19 { smallShot(s, "\(n)-\(what)-at-\(k + 1)s") }
            k += 1
        }
        out("INK", "\(n)|\(what)|" + line.joined(separator: " "))
    }

    func openSettingsRow(_ row: String, _ n: Int, _ what: String) -> Bool {
        app.buttons["Menu"].firstMatch.tap()
        let settings = app.buttons["Settings"].firstMatch
        guard settings.waitForExistence(timeout: 8) else { out("MISS", "\(n)|\(what)|no Settings button"); toHome(); return false }
        settings.tap(); sleep(2)
        let b = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", row)).firstMatch
        guard b.waitForExistence(timeout: 4) else { out("MISS", "\(n)|\(what)|no row"); toHome(); return false }
        if !b.isHittable { swipeUpScreen(); sleep(1) }
        let t0 = Date()
        if b.isHittable { b.tap() } else { tapAt(b.frame) }
        watchOpening(n, what, tapped: t0)
        return true
    }

    func openEssay(_ title: String, _ n: Int, _ what: String) -> Bool {
        let c = card(title)
        let open = app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", title)).firstMatch
        if c.waitForExistence(timeout: 6) {
            guard bringIntoView(c, what) else { out("MISS", "\(n)|\(what)|card not in view"); return false }
            c.tap(); sleep(2)
        } else if !open.exists {
            // Home keeps the card that was open before the reader: then its Read pill is there already.
            out("MISS", "\(n)|\(what)|card not found"); return false
        }
        if app.readerLogo.exists { out("MISS", "\(n)|\(what)|the card opened the reader itself"); return true }
        let pill = app.buttons.matching(NSPredicate(format: "label == 'Read'")).firstMatch
        guard bringIntoView(pill, what + "-pill") else { out("MISS", "\(n)|\(what)|no Read pill"); return false }
        let t0 = Date()
        pill.tap()
        watchOpening(n, what, tapped: t0)
        return true
    }

    func test_c_draw() {
        executionTimeAllowance = Double(env["S7_ALLOW"] ?? "") ?? 1700
        launchApp()
        for (i, what) in sequence.enumerated() {
            let n = i + 1
            sleep(UInt32(idle))
            switch what {
            case "privacy": _ = openSettingsRow("Privacy policy", n, what)
            case "about": _ = openSettingsRow("About Artificial Minds", n, what)
            case "finch": _ = openEssay("Aldous Finch", n, what)
            case "feel": _ = openEssay("Can Artificial Minds Feel", n, what)
            default: out("MISS", "\(n)|\(what)|unknown")
            }
            readerBack("\(n)-\(what)-back", 3)
            toHome()
        }
        out("DONE", "\(sequence.count) openings")
    }
}
