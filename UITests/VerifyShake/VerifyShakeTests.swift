import XCTest

/// The verifier's own finger tests (branch fable/verify-shake-1222-v1, never merged). They run unchanged on main and on the
/// fix. The film of the simulator's screen measures the moves (.github/vs/film.swift): while a page is measured the
/// test asks the app nothing. "VS-WINDOW name from to" gives the film reader the moments to look at.
final class VerifyShakeTests: XCTestCase {
    private var app: XCUIApplication!
    private let site = "https://artificial-minds.org/"

    override func setUp() { continueAfterFailure = true; XCUIDevice.shared.orientation = .portrait }

    private func launch(_ path: String? = nil, _ extra: [String] = []) {
        app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-uiTestingTrace", "-uiTestingOffline", "-uiTestingFreshFolder", "-uiTestingForgetPlace",
                               "-latestLastVisit", "", "-introDismissed", "YES", "-textStep", "1"] + extra
        if let path { app.launchArguments += ["-uiTestingLateAddress", site + path] }
        app.launch()
    }
    private func now() -> Double { Date().timeIntervalSince1970 }
    private func window(_ name: String, _ seconds: UInt32) {
        let t = now(); sleep(seconds)
        print(String(format: "VS-WINDOW %@ %.3f %.3f", name, t, now()))
    }

    /// Percent of dark marks in the upper and the lower half of the page's part of the screen.
    @discardableResult private func ink(_ name: String, keep: Bool = true) -> (Double, Double) {
        let shot = XCUIScreen.main.screenshot()
        guard let cg = shot.image.cgImage else { XCTFail("no picture"); return (0, 0) }
        let w = cg.width, h = cg.height
        var px = [UInt8](repeating: 255, count: w * h)
        px.withUnsafeMutableBytes { p in
            let c = CGContext(data: p.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w, space: CGColorSpaceCreateDeviceGray(), bitmapInfo: 0)
            c?.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))
        }
        func part(_ a: Double, _ b: Double) -> Double {
            var n = 0, d = 0
            for y in stride(from: Int(Double(h) * a), to: Int(Double(h) * b), by: 3) { for x in stride(from: w / 20, to: w * 95 / 100, by: 3) { n += 1; if px[y * w + x] < 150 { d += 1 } } }
            return 100 * Double(d) / Double(max(n, 1))
        }
        let r = (part(0.2, 0.53), part(0.53, 0.86))
        print(String(format: "VS|%@|picture dark marks upper %.1f%% lower %.1f%%", name, r.0, r.1))
        if keep { let a = XCTAttachment(screenshot: shot); a.name = "vs-" + name; a.lifetime = .keepAlways; add(a) }
        return r
    }
    private func hasText(_ name: String) { let r = ink(name); XCTAssertTrue(r.0 > 0.3 && r.1 > 0.3, "\(name): both halves of the page hold something \(r)") }

    private func waitForPage(_ words: String) {
        let e = app.webViews.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", words)).firstMatch
        XCTAssertTrue(e.waitForExistence(timeout: 60), "the page is open")
    }

    func testAboutFromTheMenu() {
        for i in 1...3 {
            launch()
            let menu = app.buttons["Menu"].firstMatch
            XCTAssertTrue(menu.waitForExistence(timeout: 60)); sleep(3)
            menu.tap()
            let row = app.buttons["About Artificial Minds"].firstMatch
            XCTAssertTrue(row.waitForExistence(timeout: 10))
            for _ in 0..<10 where !row.isHittable { app.swipeUp() }
            row.tap()
            window("menu-\(i)", 8)
            hasText("about-menu-\(i)")
            app.terminate()
        }
    }

    /// Contents taps, one after another: drawn at once and later, and no move once landed.
    func testContentsJumps() {
        launch("feeding-an-ai-agent-the-facts/your-order-is-on-the-truck.html")
        waitForPage("truck"); sleep(5)
        for (i, pick) in [4, 8, 2, 6].enumerated() {
            if !app.scrollViews["contents-list"].exists { app.buttons["Contents"].firstMatch.tap() }
            let list = app.scrollViews["contents-list"].firstMatch
            XCTAssertTrue(list.waitForExistence(timeout: 8))
            let rows = list.buttons
            guard rows.count > pick else { XCTFail("only \(rows.count) rows"); return }
            let row = rows.element(boundBy: pick), label = row.label
            for _ in 0..<8 where !row.isHittable { list.swipeUp(velocity: .slow) }
            for _ in 0..<8 where !row.isHittable { list.swipeDown(velocity: .slow) }
            row.tap()
            let t = now()
            ink("jump-\(i)-at-once", keep: false)
            print(String(format: "VS|jump-%d|row %d '%@', first picture by %.2f s", i, pick, label, now() - t))
            window("jump-\(i)", 5)
            hasText("jump-\(i)-later")
        }
    }

    /// The page's part of the screen now, in greys, and the share of it (percent) that differs from an earlier picture.
    private func grey() -> [UInt8] {
        guard let cg = XCUIScreen.main.screenshot().image.cgImage else { return [] }
        let w = cg.width, h = cg.height
        var px = [UInt8](repeating: 255, count: w * h)
        px.withUnsafeMutableBytes { p in
            let c = CGContext(data: p.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w, space: CGColorSpaceCreateDeviceGray(), bitmapInfo: 0)
            c?.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))
        }
        return Array(px[(w * (h * 20 / 100))..<(w * (h * 88 / 100))])
    }
    private func differs(_ a: [UInt8], _ b: [UInt8]) -> Double {
        guard a.count == b.count, !a.isEmpty else { return 100 }
        var n = 0
        for i in 0..<a.count where abs(Int(a[i]) - Int(b[i])) > 40 { n += 1 }
        return 100 * Double(n) / Double(a.count)
    }

    /// The first words now standing in the middle of the page and their top.
    private func mark() -> (String, CGFloat)? {
        let h = app.frame.height
        for e in app.webViews.staticTexts.allElementsBoundByIndex.prefix(400) where e.exists {
            let f = e.frame
            if f.minY > h * 0.3 && f.minY < h * 0.75 && e.label.count > 12 { return (e.label, f.minY) }
        }
        return nil
    }

    func testBackgroundAndRotation() {
        launch("artificial-minds-and-the-law/artificial-minds-and-the-law.html")
        waitForPage("Law"); sleep(5)
        for _ in 0..<4 { app.swipeUp() }
        sleep(2)
        hasText("law-scrolled")
        let before = grey()
        for (i, away) in [3, 20].enumerated() {
            XCUIDevice.shared.press(.home); sleep(UInt32(away))
            app.activate()
            window("background-\(i)", 5)
            hasText("background-\(i)")
        }
        let back = differs(before, grey())
        print(String(format: "VS|background|page differs from before by %.2f%% of its points", back))
        XCTAssertLessThan(back, 0.5, "the page stands where it stood")
        for (i, turn) in [UIDeviceOrientation.landscapeLeft, .portrait, .landscapeRight, .portrait].enumerated() {
            XCUIDevice.shared.orientation = turn
            sleep(3)
            hasText("turn-\(i)")
        }
        print(String(format: "VS|turns|after four turns the page differs by %.2f%% of its points", differs(before, grey())))
    }

    /// Turned while it opens: the page's first checks fall in the turn.
    func testTurnWhileOpening() {
        launch("about/about.html")
        waitForPage("About")
        XCUIDevice.shared.orientation = .landscapeLeft
        sleep(4); hasText("turn-opening-side")
        XCUIDevice.shared.orientation = .portrait
        sleep(3); hasText("turn-opening-back")
    }

    /// A kept place: read on, Back, opened again from Latest: on the same words, drawn, no move after the cover.
    func testKeptPlace() {
        launch("did-ai-write-this/a-likely-story.html")
        waitForPage("Likely"); sleep(5)
        for _ in 0..<4 { app.swipeUp() }
        sleep(3)
        let before = mark()
        app.buttons["Back"].firstMatch.tap()
        let bar = app.tabBars.buttons["Latest"].firstMatch
        (bar.waitForExistence(timeout: 15) ? bar : app.buttons["Latest"].firstMatch).tap()
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS 'A Likely Story'")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        for _ in 0..<12 where !row.isHittable { app.swipeUp(velocity: .slow) }
        row.tap()
        window("kept", 8)
        hasText("kept-place")
        guard let before else { XCTFail("no words to mark"); return }
        let e = app.webViews.staticTexts.matching(NSPredicate(format: "label == %@", before.0)).firstMatch
        print("VS|kept|marked words from \(before.1) to \(e.exists ? e.frame.minY : -1)")
        XCTAssertEqual(e.frame.minY, before.1, accuracy: 3, "the kept place")
    }
}
