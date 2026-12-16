import XCTest
import UIKit

/// Step 6 stability (Part F): the monkey. Fast random taps and swipes on the app's own screens for five minutes, with
/// a fixed seed, three seeds. System questions are answered No (the interruption monitor, and Springboard's alerts
/// checked every ten actions).
///
/// Never on a page that could open the live site (brief 4.7), two ways at once:
/// 1. The monkey never touches a web page. After every action it looks for a web view (the reader, an experiment, the
///    privacy policy, About); when one is there it only uses the app's own bar (Back, Close, Contents and its rows) and
///    leaves. Share sheets are closed unused, and the Share and "Send a message" buttons are never chosen.
/// 2. The workflow cuts the Mac's way to artificial-minds.org for the monkey's whole pass (block.sh: the name resolves
///    to 0.0.0.0 and the site's addresses are dropped by the packet filter), so Safari could not load the site even
///    if a tap reached it. The app sees the site as down for those five minutes.
final class S6SMonkeyTests: S6SBase {

    /// SplitMix64: the same seed gives the same choices.
    struct Rng { var s: UInt64
        mutating func next() -> UInt64 { s &+= 0x9E3779B97F4A7C15; var z = s; z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9; z = (z ^ (z >> 27)) &* 0x94D049BB133111EB; return z ^ (z >> 31) }
        mutating func unit() -> CGFloat { CGFloat(next() % 10_000) / 10_000 }
        mutating func int(_ n: Int) -> Int { Int(next() % UInt64(max(1, n))) }
    }

    let never: Set<String> = ["Share", "Send a message", "Open Settings", "Settings app"]
    let words = ["toddler", "mind", "law", "xyzzyq", "42", "attention", "picture", "\u{5149}", "feel", "a", "the truck", "lora"]

    private func nativeButtons() -> [(String, CGRect)] {
        guard let root = try? app.snapshot() else { return [] }
        let size = app.windows.firstMatch.frame.size
        var out: [(String, CGRect)] = []
        func walk(_ s: XCUIElementSnapshot) {
            if (s.elementType == .button || s.elementType == .cell || s.elementType == .link) && s.isEnabled,
               s.frame.width > 4, s.frame.minX >= 0, s.frame.minY >= 0, s.frame.maxX <= size.width, s.frame.maxY <= size.height,
               !never.contains(s.label), !s.label.localizedCaseInsensitiveContains("share") { out.append((s.label, s.frame)) }
            for c in s.children { walk(c) }
        }
        walk(root)
        return out
    }

    private func tapAt(_ p: CGPoint) {
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: p.x, dy: p.y)).tap()
    }

    private var onWeb: Bool { app.webViews.firstMatch.exists }

    /// On a web page: maybe the native Contents and one of its rows, then leave by the bar.
    private func leaveWeb(_ r: inout Rng, _ step: Int) -> String {
        var did = "web:"
        if r.int(3) == 0, app.buttons["Contents"].firstMatch.exists, app.buttons["Contents"].firstMatch.isHittable {
            app.buttons["Contents"].firstMatch.tap(); usleep(900_000)
            let header = app.staticTexts["Contents"].firstMatch
            let minY = header.exists ? header.frame.maxY : 200
            let rows = nativeButtons().filter { $0.1.minY > minY && $0.1.width > 150 && !["Close", "Back", "Done"].contains($0.0) }
            if !rows.isEmpty { let row = rows[r.int(rows.count)]; tapAt(CGPoint(x: row.1.midX, y: row.1.midY)); did += " contents-row" } else { did += " contents" }
            usleep(800_000)
        }
        for _ in 0..<3 where onWeb {
            if let b = ["Back", "Close", "Done"].lazy.map({ self.app.buttons[$0].firstMatch }).first(where: { $0.exists && $0.isHittable }) {
                did += " " + b.label; b.tap(); usleep(900_000)
            } else {
                // The bars hidden after a scroll: a small pull down on the page shows them (a drag, no tap in the page).
                pt(0.5, 0.45).press(forDuration: 0.02, thenDragTo: pt(0.5, 0.6), withVelocity: XCUIGestureVelocity(rawValue: 600), thenHoldForDuration: 0)
                usleep(700_000); did += " pull"
            }
        }
        if onWeb { did += " stuck-relaunch"; say("monkey step=\(step) could not leave a web page; relaunch"); app.terminate(); _ = launchApp(["-uiTesting"]); _ = secondsToHome(60) }
        return did
    }

    private func dismissSystem() {
        let sb = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        if sb.alerts.firstMatch.exists {
            let a = sb.alerts.firstMatch
            say("monkey system-alert '\(a.label)'")
            for b in ["Don\u{2019}t Allow", "Don't Allow", "Not Now", "Cancel", "OK"] where a.buttons[b].exists { a.buttons[b].tap(); usleep(500_000); return }
        }
        if app.otherElements["ActivityListView"].firstMatch.exists {
            for n in ["Close", "Cancel"] { let b = app.buttons[n].firstMatch; if b.exists && b.isHittable { b.tap(); usleep(600_000); return } }
            app.swipeDown(velocity: .fast)
        }
    }

    private func monkey(seed: UInt64, minutes: Double = 5) {
        var r = Rng(s: seed)
        _ = launchApp(["-uiTesting", "-uiTestingForgetPlace"])
        _ = secondsToHome(60)
        let t0 = Date()
        var step = 0, crashes = 0, left = 0, webVisits = 0, slow = 0
        var lastShot = Date.distantPast
        memory("monkey-\(seed)-start")
        while Date().timeIntervalSince(t0) < minutes * 60 {
            step += 1
            let a0 = Date()
            var what = ""
            if onWeb {
                webVisits += 1
                what = leaveWeb(&r, step)
            } else {
                let size = app.windows.firstMatch.frame.size
                let roll = r.int(100)
                switch roll {
                case 0..<28:
                    let p = CGPoint(x: size.width * (0.04 + 0.92 * r.unit()), y: size.height * (0.1 + 0.8 * r.unit()))
                    tapAt(p); what = "tap \(Int(p.x)),\(Int(p.y))"
                case 28..<50:
                    let bs = nativeButtons()
                    if bs.isEmpty { what = "no-buttons" } else { let b = bs[r.int(bs.count)]; tapAt(CGPoint(x: b.1.midX, y: b.1.midY)); what = "button '\(b.0.prefix(40))'" }
                case 50..<70:
                    let dirs = ["up", "down", "left", "right"]
                    let d = dirs[r.int(4)]
                    let v = XCUIGestureVelocity(rawValue: 800 + 4000 * r.unit())
                    let x = 0.2 + 0.6 * r.unit(), y = 0.25 + 0.5 * r.unit()
                    let (dx, dy): (CGFloat, CGFloat) = d == "up" ? (0, -0.35) : d == "down" ? (0, 0.35) : d == "left" ? (-0.5, 0) : (0.5, 0)
                    pt(x, y).press(forDuration: 0.02, thenDragTo: pt(min(0.98, max(0.02, x + dx)), min(0.95, max(0.08, y + dy))), withVelocity: v, thenHoldForDuration: 0)
                    what = "swipe \(d)"
                case 70..<80:
                    let names = ["Home", "Latest", "Gallery", "Experiments", "Settings", "Search"]
                    let n = names[r.int(names.count)]
                    let b = tab(n)
                    if b.exists && b.isHittable { b.tap(); what = "go \(n)" } else {
                        for d in ["Done", "viewer-close", "Close"] { let x = app.buttons[d].firstMatch; if x.exists && x.isHittable { x.tap(); break } }
                        what = "go \(n) (closed a sheet first)"
                    }
                case 80..<85:
                    let f = app.textFields["search-field"].firstMatch
                    if f.exists && f.isHittable { f.tap(); usleep(300_000); f.typeText(words[r.int(words.count)]); what = "type" } else { what = "no-field" }
                case 85..<90:
                    let o: [UIDeviceOrientation] = [.portrait, .landscapeLeft, .landscapeRight, .portrait]
                    XCUIDevice.shared.orientation = o[r.int(4)]; what = "turn"
                case 90..<94:
                    let p = CGPoint(x: size.width * (0.2 + 0.6 * r.unit()), y: size.height * (0.25 + 0.5 * r.unit()))
                    app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: p.x, dy: p.y)).doubleTap(); what = "double-tap"
                case 94..<97:
                    // A back swipe from the left edge.
                    pt(0.005, 0.5).press(forDuration: 0.02, thenDragTo: pt(0.8, 0.5), withVelocity: XCUIGestureVelocity(rawValue: 1500), thenHoldForDuration: 0)
                    what = "edge-back"
                default:
                    XCUIDevice.shared.press(.home); usleep(700_000); app.activate(); what = "home-and-back"
                }
            }
            usleep(250_000)
            let took = Date().timeIntervalSince(a0)
            if took > 4 { slow += 1; say("monkey slow step=\(step) \(String(format: "%.1f", took)) s: \(what)") }
            if step % 25 == 0 { say("monkey seed=\(seed) step=\(step) t=\(Int(Date().timeIntervalSince(t0))) last: \(what)") }
            let st = app.state
            if st != .runningForeground {
                if st == .notRunning { crashes += 1; say("CRASH monkey seed=\(seed) step=\(step) after: \(what)"); shot("monkey-\(seed)-crash-\(step)"); host("crashes") }
                else { left += 1; say("LEFT monkey seed=\(seed) step=\(step) state=\(st.rawValue) safari=\(XCUIApplication(bundleIdentifier: "com.apple.mobilesafari").state.rawValue) after: \(what)"); shot("monkey-\(seed)-left-\(step)") }
                app.activate(); usleep(1_500_000)
                if app.state != .runningForeground { _ = launchApp(["-uiTesting"]); _ = secondsToHome(60) }
            }
            if step % 3 == 0 { dismissSystem() }
            if Date().timeIntervalSince(lastShot) > 30 { shot("monkey-\(seed)-step-\(step)"); lastShot = Date() }
            if step % 150 == 0 { memory("monkey-\(seed)-step-\(step)") }
        }
        XCUIDevice.shared.orientation = .portrait
        memory("monkey-\(seed)-end")
        shot("monkey-\(seed)-end")
        say("SUMMARY monkey seed=\(seed) steps=\(step) crashes=\(crashes) left_app=\(left) web_pages_left=\(webVisits) slow_steps=\(slow)")
        app.terminate()
    }

    func testMonkeySeed1() { monkey(seed: 1) }
    func testMonkeySeed2() { monkey(seed: 20261216) }
    func testMonkeySeed3() { monkey(seed: 777) }
}
