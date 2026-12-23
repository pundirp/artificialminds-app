import XCTest

/// The walk after a cold install, and what is filmed.
@MainActor
final class V3WalkTests: V3Base {
    private func args(_ extra: [String] = []) throws -> [String] {
        guard let p = env["AM_V3_PORT"] else { throw XCTSkip("no server") }
        return ["-uiTesting", "-uiTestingSiteAt", p] + extra
    }
    private func mark(_ n: String) { print(String(format: "V3-MARK %@ %.2f", n, Date().timeIntervalSince1970)) }

    func testColdWalk() throws {
        let t0 = Date(), left: CGFloat = isPad ? 0.2 : 0.5
        app.launchArguments = try args(); app.launch(); shot("walk-00-launch")
        check(tab("Home").waitForExistence(timeout: 30), "Home comes"); sleep(3); shot("walk-01-home"); buttons("first Home")
        for k in 2...4 { scroll(0.55, x: left); shot("walk-0\(k)-home") }
        homeLogo.tap(); sleep(2)
        if app.buttons["intro-close"].firstMatch.exists { app.buttons["intro-close"].firstMatch.tap(); sleep(1); shot("walk-05-intro-closed") }
        tab("Latest").tap(); sleep(2); shot("walk-10-latest"); scroll(0.6); shot("walk-11-latest"); scroll(0.6); shot("walk-12-latest")
        tab("Gallery").tap(); sleep(2); shot("walk-20-gallery"); scroll(0.6); shot("walk-21-gallery"); app.swipeUp(velocity: .fast); usleep(400_000); shot("walk-22-gallery-fast"); sleep(1)
        if let t = app.buttons.allElementsBoundByIndex.first(where: { $0.isHittable && $0.frame.minY > 120 && $0.frame.maxY < W.height - 90 && $0.frame.width > 60 }) {
            t.tap(); sleep(2); shot("walk-23-viewer")
            if any("viewer-about").exists { any("viewer-about").tap(); sleep(1); shot("walk-24-note") }
            app.swipeLeft(); sleep(1); shot("walk-25-next"); any("viewer-close").tap(); sleep(1); shot("walk-26-gallery")
        }
        tab("Experiments").tap(); sleep(2); shot("walk-30-experiments"); scroll(0.6); shot("walk-31-experiments")
        for (k, name) in ["The Grammar Trap", "The Stitched Movie"].enumerated() {
            let r = button(name); check(reach(r), name); r.tap(); _ = any("experiment-trace").waitForExistence(timeout: 20); sleep(4); shot("walk-32-exp\(k)-a")
            scroll(0.5); shot("walk-32-exp\(k)-b"); scroll(0.5); shot("walk-32-exp\(k)-c")
            app.buttons["Close"].firstMatch.tap(); sleep(2); check(tab("Experiments").isSelected, "back on Experiments")
        }
        openMenu(); shot("walk-40-menu"); app.buttons["menu-settings"].firstMatch.tap(); sleep(2); shot("walk-41-settings"); scroll(0.5); shot("walk-42-settings"); scroll(0.5); shot("walk-43-settings")
        app.terminate(); sleep(1)
        app.launchArguments = try args(["-introDismissed", "YES"]); app.launch(); _ = tab("Home").waitForExistence(timeout: 30); sleep(2)
        for n in 1...12 {
            openCard(n); shot(String(format: "walk-c%02d-0-card", n)); any(n == 1 ? "open-card-read" : "open-card-line").tap()
            if n == 1 { sleep(3); shot("walk-c01-1-gallery"); tab("Home").tap(); sleep(2); continue }
            guard pageUp("walk, article \(n)") else { continue }
            shot(String(format: "walk-c%02d-1", n)); scroll(0.6); shot(String(format: "walk-c%02d-2", n)); scroll(0.6); scroll(0.6); shot(String(format: "walk-c%02d-3", n))
            barBack(); logo.tap(); sleep(2)
        }
        openMenu(); let f = app.textFields.firstMatch.frame
        let about = app.buttons["menu-about"].firstMatch; check(bring(about, x: f.midX, top: f.maxY, foot: isPad ? f.maxY + 460 : W.height - 10), "About in the menu"); about.tap()
        sleep(6); shot("walk-50-about"); scroll(0.6); shot("walk-51-about"); scroll(0.6); shot("walk-52-about")
        say("the walk took \(Int(Date().timeIntervalSince(t0))) s")
    }

    /// Filmed: Home's cards opening, articles opening, a pressed picture, the five experiments opening.
    func testFilm() throws {
        app.launchArguments = try args(["-uiTestingForgetPlace", "-latestLastVisit", "", "-introDismissed", "YES", "-uiTestingFreshFolder"])
        mark("launch"); app.launch(); _ = tab("Home").waitForExistence(timeout: 40); mark("home"); sleep(3)
        for n in [2, 3, 6] { let b = any("band-\(n)"); _ = reach(b, x: isPad ? 0.2 : 0.5); mark("card\(n)"); b.tap(); sleep(3) }
        mark("article6"); any("open-card-line").tap(); sleep(5); mark("logo"); logo.tap(); sleep(3)
        for id in ["2a", "6b"] { app.buttons["Menu"].firstMatch.tap(); sleep(2); let t = app.buttons["tile-" + id].firstMatch, f = app.textFields.firstMatch.frame
            _ = bring(t, x: f.midX, top: f.maxY, foot: isPad ? f.maxY + 460 : W.height - 10); mark("article-\(id)"); t.tap(); sleep(6); logo.tap(); sleep(3) }
        tab("Gallery").tap(); sleep(2); mark("tile"); app.buttons["gallery-today"].firstMatch.tap(); sleep(3); any("viewer-close").tap(); sleep(1)
        tab("Experiments").tap(); sleep(3)
        for name in ["The Mirror Search", "Human or Machine?", "The Grammar Trap", "The Stitched Movie", "Where the Light Begins"] {
            let r = button(name); _ = reach(r); mark("exp-\(name.replacingOccurrences(of: " ", with: "-"))"); r.tap(); sleep(5); app.buttons["Close"].firstMatch.tap(); sleep(2)
        }
        app.terminate(); sleep(1); mark("cold"); app.launchArguments = try args(["-introDismissed", "YES"]); app.launch(); sleep(5); mark("end")
    }
}
