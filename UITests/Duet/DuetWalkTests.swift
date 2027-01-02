import XCTest

/// duet/app25: a hands-on walk of the unchanged app, driven by step files (Coordination/duet/DUET-BRIEF-24.md).
///
/// One long test. It waits for DUET_DIR/in/<n>.json (a list of steps), performs each step with real taps, swipes and
/// typing, saves a picture after each to DUET_DIR/out/<n>/, and writes DUET_DIR/out/<n>/DONE. It ends when
/// DUET_DIR/in/end exists or the time is up. Run only by .github/workflows/duet-walk.yml: with no DUET_DIR it skips.
/// It never fails on a step that finds nothing: the log says so and the walk goes on.
///
/// Every launch carries -uiTestingSiteAt, so the app asks a copy of the site on this machine's loopback address and
/// never the live site.
final class DuetWalkTests: XCTestCase {
    private var app: XCUIApplication!
    /// By its name and not as the test's own target, because Xcode puts the target's own build back at each launch, and an
    /// older build that was installed to be updated would be gone.
    private func own() -> XCUIApplication {
        let a = XCUIApplication(bundleIdentifier: "org.artificial-minds.app")
        if !root.isEmpty, probed, FileManager.default.fileExists(atPath: root + "/../probe.dylib") { a.launchEnvironment = ["DYLD_INSERT_LIBRARIES": root + "/../probe.dylib", "DUET_PROBE": root + "/probe.txt"] }
        return a
    }
    private var probed = true
    private lazy var icon = DuetIcon(say: { [unowned self] in say($0) }, shot: { [unowned self] in shot($0) }, close: { [unowned self] in full($0, $1) })
    private lazy var opener: DuetOpen = DuetOpen(folder: { [unowned self] in dir }, say: { [unowned self] in say($0) }, shot: { [unowned self] in shot($0) }, host: { [unowned self] in host($0) }, film: { [unowned self] in host("film \((dir as NSString).lastPathComponent) \($0)") }, start: { [unowned self] more in
        if app.state != .notRunning { app.terminate() }; app = own(); app.launchArguments = ["-uiTestingSiteAt", port] + more; swapped = true; app.launch(); self.opener.app = app })
    private lazy var films = DuetFilm(say: { [unowned self] in say($0) }, shot: { [unowned self] in shot($0) }, host: { [unowned self] in host($0) }, film: { [unowned self] in host("film \((dir as NSString).lastPathComponent) \($0)") })
    private lazy var home = DuetHome(root: root, say: { [unowned self] in say($0) }, shot: { [unowned self] in shot($0) }, host: { [unowned self] in host($0) })
    private var swapped = false   // whether the app was started once in this test
    private let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    private var onBoard = false                    // this step looks at the Home Screen, not at the app
    private let spotlight = XCUIApplication(bundleIdentifier: "com.apple.Spotlight")
    /// Safari on the copy of the website on this machine, for a look at a page beside the app's. Its answers forbid the page every other host.
    private let safari = XCUIApplication(bundleIdentifier: "com.apple.mobilesafari")
    private let settings = XCUIApplication(bundleIdentifier: "com.apple.Preferences")   // for the way iPad windows behave, and to stand beside the app
    private var other: XCUIApplication?
    private var stage: XCUIApplication { onBoard ? (other ?? springboard) : app }
    private var root = "", dir = "", port = "49173"
    private var issues: [String] = [], lines: [String] = []
    private var count = 0, duoOpen = false

    override func record(_ issue: XCTIssue) { issues.append(String(issue.compactDescription.prefix(300))) }

    func testWalk() throws {
        continueAfterFailure = true
        executionTimeAllowance = 4000
        let env = ProcessInfo.processInfo.environment
        guard let d = env["DUET_DIR"], !d.isEmpty else { throw XCTSkip("duet: run by duet-walk.yml only") }
        root = d
        port = env["DUET_SITE_PORT"] ?? "49173"
        let end = Date().addingTimeInterval(60 * (Double(env["DUET_MINUTES"] ?? "") ?? 50))
        app = own(); app.launchArguments = ["-uiTestingSiteAt", port]
        if let quick = NSClassFromString("AMDuetQuick") as? NSObject.Type { _ = quick.perform(NSSelectorFromString("start")) }
        XCUIDevice.shared.orientation = .portrait
        let fm = FileManager.default
        try? "ready".write(toFile: root + "/READY", atomically: true, encoding: .utf8)
        var n = Int(env["DUET_FROM"] ?? "") ?? 1
        while Date() < end {
            if fm.fileExists(atPath: root + "/in/end") { break }
            let file = root + "/in/\(n).json"
            guard fm.fileExists(atPath: file), let data = fm.contents(atPath: file),
                  let steps = (try? JSONSerialization.jsonObject(with: data)) as? [[String: Any]] else {
                Thread.sleep(forTimeInterval: 0.5); continue
            }
            dir = root + "/out/\(n)"
            try? fm.createDirectory(atPath: dir, withIntermediateDirectories: true)
            lines = []; count = 0
            for s in steps {
                if Date() >= end { say("time is up"); break }
                run(s)
            }
            flush(); writer.sync {}
            try? "done".write(toFile: dir + "/DONE", atomically: true, encoding: .utf8)
            n += 1
        }
    }

    // MARK: Steps

    private func say(_ t: String) { lines.append(t); flush() }
    private func flush() { try? (lines.joined(separator: "\n") + "\n").write(toFile: dir + "/log.txt", atomically: true, encoding: .utf8) }
    private func num(_ s: [String: Any], _ k: String, _ d: Double) -> Double { (s[k] as? NSNumber)?.doubleValue ?? d }

    private var skipping = ""
    private lazy var page = DuetPage(app, say: { [unowned self] in say($0) }, shot: { [unowned self] in shot($0) })
    private func run(_ s: [String: Any]) {
        let group = s["group"] as? String ?? ""
        if !group.isEmpty && group == skipping { say("--- skipped [\(s["name"] as? String ?? "")]: \(group) could not be opened"); return }
        let verb = s["do"] as? String ?? "shot"
        let name = s["name"] as? String ?? verb
        issues = []
        let place = s["in"] as? String ?? ""
        onBoard = ["springboard", "spotlight", "site", "settings"].contains(place)
        other = place == "spotlight" ? spotlight : place == "site" ? safari : place == "settings" ? settings : nil
        if ["whome", "wpage", "wadd", "wlist", "wremove", "wlook", "wwatch", "wlock", "wwall", "wclock"].contains(verb) { onBoard = true }
        defer { onBoard = false }
        let t0 = Date()
        if (s["page"] as? Bool) ?? false {   // a step on a page inside the app
            page.safari = app; page.duoOpen = duoOpen; page.whole = (s["app"] as? Bool) ?? false
            var text = page.perform(verb, s, name)
            let ms = Int(Date().timeIntervalSince(t0) * 1000)
            if let f = filmStart { text += String(format: " | film %.2f to %.2f s", t0.timeIntervalSince(f), Date().timeIntervalSince(f)) }
            let burst = Int(num(s, "burst", 0))
            if burst > 0 { for i in 1...burst { shot(name + String(format: "-b%02d", i)); usleep(UInt32(num(s, "gap", 0.12) * 1_000_000)) } }
            Thread.sleep(forTimeInterval: num(s, "settle", 0.6))
            if (s["shot"] as? Bool) ?? false { shot(name) }
            if (s["list"] as? Bool) ?? false { page.list(name) }
            if app.state != .runningForeground { text += " | APP NOT IN FRONT (state \(app.state.rawValue))" }
            if !issues.isEmpty { text += " | XCTest: " + issues.joined(separator: " / ") }
            say(String(format: "%03d", count) + " \(verb) [\(name)] \(ms) ms: \(text)"); return
        }
        if verb == "probe22" { probed = (s["on"] as? Bool) ?? true; say("the probe is \(probed ? "on" : "off") from the next start on"); return }
        if verb.hasPrefix("o-") {   // the opening, brief 23: starts by the icon on the Home Screen, filmed
            opener.app = app; opener.duoOpen = duoOpen; onBoard = true
            let text = opener.perform(verb, s, name)
            say(String(format: "%03d", count) + " \(verb) [\(name)] \(Int(Date().timeIntervalSince(t0) * 1000)) ms: \(text)"); return
        }
        if verb.hasPrefix("f-") {   // films of Home's cards, the app's and the site's
            films.app = app; onBoard = true
            let text = films.perform(verb, s, name)
            say(String(format: "%03d", count) + " \(verb) [\(name)] \(Int(Date().timeIntervalSince(t0) * 1000)) ms: \(text)" + (issues.isEmpty ? "" : " | XCTest: " + issues.joined(separator: " / "))); return
        }
        if verb.hasPrefix("i-") {   // the icon, brief 23: the Home Screen, not the app
            onBoard = true; let text = icon.perform(verb, s, name); say(String(format: "%03d", count) + " \(verb) [\(name)]: \(text)"); return
        }
        if verb.hasPrefix("h-") {   // Home's list, brief 23
            home.app = app; home.duoOpen = duoOpen; home.dir = dir; home.start = { [unowned self] more in
                if app.state != .notRunning { app.terminate() }
                app = own(); app.launchArguments = ["-uiTestingSiteAt", port] + more; swapped = true; app.launch(); home.app = app }
            home.picture = { [unowned self] in picture() }; home.keep = { [unowned self] in shot($1, $0) }
            let text = verb == "h-rows" ? home.rows(s, name) : verb == "h-flicks" ? home.flicks(s, name) : verb == "h-safari" ? home.safariRows(s, name) : home.perform(verb, s, name)
            say(String(format: "%03d", count) + " \(verb) [\(name)] \(Int(Date().timeIntervalSince(t0) * 1000)) ms: \(text)" + (issues.isEmpty ? "" : " | XCTest: " + issues.joined(separator: " / "))); return
        }
        // Never a tap while the system's share sheet is up: its "Open in Safari" would visit the live site.
        var text = ""
        if verb == "unshare" || (!onBoard && !["shot", "wait", "host", "net", "film", "cut", "duo", "launch", "home", "terminate", "leave", "touch", "rotate", "slider", "openurl", "key", "openapp", "unlock", "hover", "resize", "arrange", "wheel", "wclock", "wuntil", "whome", "wpage", "wadd", "wlist", "wtap", "wremove", "wlook", "wwatch", "wtoday", "wsheet", "wlock", "wwall"].contains(verb) && shareUp()) {
            app.terminate(); app.launch(); _ = app.buttons.firstMatch.waitForExistence(timeout: 15)
            text = shareUp() ? "SHARE SHEET STILL UP" : "(the share sheet was closed by quitting the app) "
            if shareUp() || verb == "unshare" { say("\(verb) [\(name)]: \(text)"); return }
        }
        text += perform(verb, s, name)
        let ms = Int(Date().timeIntervalSince(t0) * 1000)
        if let f = filmStart { text += String(format: " | film %.2f to %.2f s", t0.timeIntervalSince(f), Date().timeIntervalSince(f)) }
        if (s["need"] as? Bool) ?? false, text.contains("NOT FOUND") || text.contains("NEVER") { skipping = group }
        // Frames straight after the act, to see what jumps.
        let burst = Int(num(s, "burst", 0))
        if burst > 0 { for i in 1...burst { shot(name + String(format: "-b%02d", i)); usleep(UInt32(num(s, "gap", 0.12) * 1_000_000)) } }
        if verb != "walk" {
            Thread.sleep(forTimeInterval: num(s, "settle", 1.0))
            if (s["shot"] as? Bool) ?? true { shot(name) }
        }
        dumpAll = (s["all"] as? Bool) ?? false
        if (s["dump"] as? Bool) ?? false { dump(name) }
        if (s["full"] as? Bool) ?? false { full(name) }
        if !onBoard && app.state != .runningForeground && verb != "home" && verb != "terminate" && verb != "host" {
            text += " | APP NOT IN FRONT (state \(app.state.rawValue))"
        }
        if !issues.isEmpty { text += " | XCTest: " + issues.joined(separator: " / ") }
        say(String(format: "%03d", count) + " \(verb) [\(name)] \(ms) ms: \(text)")
    }

    private func perform(_ verb: String, _ s: [String: Any], _ name: String) -> String {
        if verb != "drag" { look = true }
        switch verb {
        case "launch":
            let more = s["args"] as? [String] ?? []
            if app.state != .notRunning { app.terminate() }
            app = own()
            app.launchArguments = ["-uiTestingSiteAt", port] + more   // kept for every later launch by "unshare" too
            swapped = true
            app.launch()
            _ = app.buttons.firstMatch.waitForExistence(timeout: 15)
            return "launched with \(more)"
        case "tap", "press", "double":
            guard let (e, what) = find(s) else { return "NOT FOUND \(spec(s))" }
            // On the open Duo a point measured from the app lands on the cover screen, so the thing itself is tapped.
            if duoOpen {
                if verb == "press" { e.press(forDuration: num(s, "seconds", 1.2)) } else if verb == "double" { e.doubleTap() } else { e.tap() }
                return "\(verb) \(what)"
            }
            if (s["element"] as? Bool) ?? onBoard {
                if verb == "press" { e.press(forDuration: num(s, "seconds", 1.2)) } else if verb == "double" { e.doubleTap() } else { e.tap() }
                return "\(verb) \(what)"
            }
            let f = e.frame, small = onBoard ? nil : pane, w = small ?? app.frame
            let p: XCUICoordinate
            let c = CGPoint(x: f.midX + num(s, "ox", 0), y: f.midY + num(s, "oy", 0))
            if w.contains(c) && ((s["hit"] as? Bool) != true || e.isHittable) {
                p = small == nil ? app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: c.x - w.minX, dy: c.y - w.minY)) : point(c)
            } else if (s["scroll"] as? Bool) ?? true {
                e.tap()
                return "tapped after a scroll by the test: \(what)"
            } else { return "OFF SCREEN \(what)" }
            if verb == "press" { p.press(forDuration: num(s, "seconds", 1.2)) } else if verb == "double" { p.doubleTap() } else { p.tap() }
            return "\(verb) \(what)"
        case "pressxy":
            at(num(s, "x", 0.5), num(s, "y", 0.5)).press(forDuration: num(s, "seconds", 1.5))
            return "held \(num(s, "x", 0.5)), \(num(s, "y", 0.5))"
        case "slide":    // a finger that comes down on a row and moves sideways or a little, then lifts
            guard let (e, what) = find(s) else { return "NOT FOUND \(spec(s))" }
            let f = e.frame, w = stage.frame, c = CGPoint(x: f.midX, y: f.midY)
            guard w.contains(c) else { return "OFF SCREEN \(what)" }
            let a = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: c.x - w.minX, dy: c.y - w.minY))
            a.press(forDuration: num(s, "rest", 0.05), thenDragTo: a.withOffset(CGVector(dx: num(s, "dx", 40), dy: num(s, "dy", 0))),
                    withVelocity: XCUIGestureVelocity(rawValue: CGFloat(num(s, "speed", 200))), thenHoldForDuration: num(s, "hold", 0))
            return "slid over \(what)"
        case "tapxy":
            if (s["double"] as? Bool) ?? false { at(num(s, "x", 0.5), num(s, "y", 0.5)).doubleTap() } else { at(num(s, "x", 0.5), num(s, "y", 0.5)).tap() }
            return "tapped \(num(s, "x", 0.5)), \(num(s, "y", 0.5))"
        case "pinch":
            let pic = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'viewer-picture-'")).firstMatch
            (pic.exists ? pic : app).pinch(withScale: CGFloat(num(s, "scale", 2)), velocity: CGFloat(num(s, "scale", 2) > 1 ? 2 : -2))
            return "pinched"
        case "drag":
            if s["rest"] != nil {   // a finger that rests first and then scrolls
                at(num(s, "x1", 0.5), num(s, "y1", 0.75)).press(forDuration: num(s, "rest", 0.6), thenDragTo: at(num(s, "x2", 0.5), num(s, "y2", 0.25)),
                    withVelocity: XCUIGestureVelocity(rawValue: CGFloat(num(s, "speed", 500))), thenHoldForDuration: 0)
                return "rested and dragged"
            }
            drag(num(s, "x1", 0.5), num(s, "y1", 0.75), num(s, "x2", 0.5), num(s, "y2", 0.25), num(s, "seconds", 0.4), num(s, "hold", 0.15))
            return "dragged"
        case "dragel":  // takes hold of a thing on the page and moves it by a part of the screen
            guard let (e, what) = find(s) else { return "NOT FOUND \(spec(s))" }
            let f = e.frame, w = area, c = CGPoint(x: f.midX + num(s, "ox", 0), y: f.midY + num(s, "oy", 0))
            guard w.contains(c) else { return "OFF SCREEN \(what)" }
            let p = duoOpen ? e.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)) : !onBoard && pane != nil ? point(c)
                : app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: c.x - w.minX, dy: c.y - w.minY))
            p.press(forDuration: 0.15, thenDragTo: p.withOffset(CGVector(dx: num(s, "dx", 0) * w.width, dy: num(s, "dy", 0) * w.height)),
                    withVelocity: XCUIGestureVelocity(rawValue: 220), thenHoldForDuration: 0.3)
            return "moved \(what)"
        case "back":   // the swipe from the left edge
            drag(0.002, num(s, "y", 0.5), 0.85, num(s, "y", 0.5), 0.25, 0)
            return "swiped from the left edge"
        case "fling":
            let n = Int(num(s, "times", 1)), up = (s["dir"] as? String ?? "up") == "up"
            for _ in 0..<max(n, 1) { if up { stage.swipeUp(velocity: .fast) } else { stage.swipeDown(velocity: .fast) } }
            return "flung \(n)"
        case "walk": return walk(s, name)
        case "until":   // small swipes until the thing is in sight
            // On an iPad the menu is a card in the middle, about 646 points high: a row has to stand inside it.
            let card = ["tile-", "menu-"].contains { (s["id"] as? String ?? "").hasPrefix($0) } && area.width > 700
            let foot = card ? min(0.86, ((Double(area.height) + 646) / 2 - 50) / Double(area.height)) : 0.86
            for i in 0..<Int(num(s, "max", 25)) {
                if let (e, what) = find(s, wait: 0.2) {
                    let f = e.frame, w = area
                    if f.midY > w.minY + w.height * 0.12 && f.midY < w.minY + w.height * CGFloat(foot) && f.height > 0 { return "in sight after \(i) swipes: \(what)" }
                }
                let up = (s["dir"] as? String ?? "up") == "up"
                drag(0.5, num(s, "from", up ? 0.75 : 0.3), 0.5, num(s, "to", up ? 0.35 : 0.7), 0.3, 0.1)
            }
            return "NEVER IN SIGHT \(spec(s))"
        case "type":
            let t = s["text"] as? String ?? ""
            let kb = stage.keyboards.count > 0
            if onBoard && t.contains("\n") { return "REFUSED: Return in Spotlight can open Safari" }
            stage.typeText(t)
            return "typed '\(t)', keyboard \(kb ? "shown" : "NOT shown") before"
        case "clear":
            stage.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: Int(num(s, "n", 30))))
            return "cleared"
        case "rotate":
            let o: [String: UIDeviceOrientation] = ["portrait": .portrait, "left": .landscapeLeft, "right": .landscapeRight]
            XCUIDevice.shared.orientation = o[s["to"] as? String ?? "portrait"] ?? .portrait
            return "turned to \(s["to"] as? String ?? "portrait")"
        case "root":    // back to the tabs, by the buttons a reader has
            for i in 0..<8 {
                var tapped = false
                for word in ["Back", "Close", "Done", "Cancel"] {
                    let b = app.buttons.matching(NSPredicate(format: "label == %@ AND identifier != 'intro-close'", word))
                    guard b.firstMatch.exists else { continue }
                    for k in 0..<min(b.count, 4) where b.element(boundBy: k).isHittable { b.element(boundBy: k).tap(); tapped = true; break }
                    if tapped { break }
                }
                if !tapped, app.buttons["Done"].exists, !app.buttons["Done"].isHittable {   // scrolled away: back up to it, as a reader would
                    for _ in 0..<4 where !app.buttons["Done"].isHittable { drag(0.5, 0.3, 0.5, 0.85, 0.15, 0) ; Thread.sleep(forTimeInterval: 0.6) }
                    if app.buttons["Done"].isHittable { continue }
                }
                // No arrow in the bar any more: the logo goes Home from any depth.
                let home = app.buttons["reader-home"]
                if !tapped, home.exists {   // the bar is away while a reader scrolls down: a small scroll up brings it back
                    if home.frame.minY < 0 || !home.isHittable { drag(0.5, 0.4, 0.5, 0.6, 0.3, 0.05); Thread.sleep(forTimeInterval: 0.7) }
                    if home.isHittable { home.tap(); tapped = true } else if i < 6 { continue }
                }
                if !tapped { return "at the tabs after \(i) taps" }
                Thread.sleep(forTimeInterval: 1.0)
            }
            return "NOT at the tabs"
        case "home": XCUIDevice.shared.press(.home); return "home"
        case "front": app.activate(); return "back in front, state \(app.state.rawValue)"
        case "unlock":
            XCUIDevice.shared.press(.home); nap(1)
            springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.995)).press(forDuration: 0.05, thenDragTo: springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3))); nap(1.2)
            return "unlocked, state \(app.state.rawValue)"
        case "terminate": app.terminate(); return "quit"
        case "wait": Thread.sleep(forTimeInterval: num(s, "seconds", 1)); return "waited"
        case "net":     // the site copy at once, or as slowly as a phone's network
            return "site copy \(s["to"] as? String ?? ""): " + host("net \(s["to"] as? String ?? "fast")")
        case "film":
            let got = host("film \((dir as NSString).lastPathComponent) \(name)")
            filmStart = Date()
            return "film \(name): " + got
        case "cut":
            let got = host("cut"); filmStart = nil
            return "film ended: " + got
        case "host":    // simctl on this simulator, done by the job: textsize, appearance
            let ask = "\(s["what"] as? String ?? "") \(s["to"] as? String ?? "")"
            return "host \(ask): " + host(ask)
        case "swap":    // another build of the app put over the one that is there, as an update; then the walk goes on with it
            if app.state != .notRunning { app.terminate() }
            var t = ""
            if !swapped { app.launch(); app.terminate(); swapped = true }   // the first launch of a test puts the test's own build in place, later ones leave what is there
            if (s["fresh"] as? Bool) ?? false { t = "removed: " + host("uninstall app") + ", " }
            return t + "installed \(s["to"] as? String ?? ""): " + host("install \(s["to"] as? String ?? "")")
        case "audit":   // the system's own accessibility audit of this screen
            var n = 0
            let mine = app.staticTexts.matching(NSPredicate(format: "label ==[c] 'About me'")).firstMatch.exists   // no words of the About page are kept
            do {
                try app.performAccessibilityAudit(for: .all) { issue in
                    n += 1
                    let e = issue.element, f = e?.frame ?? .zero
                    self.say("    AUDIT [\(name)] type \(issue.auditType.rawValue): \(issue.compactDescription) | '\((mine ? "(not kept)" : e?.label ?? "").replacingOccurrences(of: "\n", with: " / ").prefix(90))' id=\(e?.identifier ?? "") kind \(e?.elementType.rawValue ?? 0) [\(Int(f.minX)),\(Int(f.minY)) \(Int(f.width))x\(Int(f.height))]")
                    return true
                }
            } catch { return "audit stopped: \(String(describing: error).prefix(160)), \(n) before that" }
            return "audit: \(n) remarks"
        case "chase":   // a tap on a thing right after a scroll ends, with no pause for the screen to rest; then what became of it
            let label = s["label"] as? String ?? "Load more"
            let q = app.webViews.buttons.matching(NSPredicate(format: "label ==[c] %@", label)).firstMatch
            guard q.waitForExistence(timeout: 3) else { return "NOT FOUND \(label)" }
            if (s["go"] as? Bool) ?? false {   // fast swipes to the thing, then one that stops with it in the middle
                for _ in 0..<110 {
                    let y = Double(q.frame.midY), h = Double(app.frame.height)
                    if y > h * 2.2 { stage.swipeUp(velocity: .fast); continue }
                    if y > h - 90 || y < 130 {
                        let d = max(-0.5, min(0.5, y / h - 0.5)), from = d > 0 ? 0.8 : 0.28
                        drag(0.5, from, 0.5, from - d, 0.3, 0.02); continue
                    }
                    break
                }
            }
            let before = q.frame
            if s["y1"] != nil { drag(0.5, num(s, "y1", 0.6), 0.5, num(s, "y2", 0.45), num(s, "seconds", 0.25), num(s, "hold", 0)) }
            let t1 = Date()
            if num(s, "pause", 0) > 0 { usleep(UInt32(num(s, "pause", 0) * 1_000_000)) }
            let f = q.frame, a = Date().timeIntervalSince(t1)
            let w = app.frame
            guard w.contains(CGPoint(x: f.midX, y: f.midY)), f.midY > w.minY + 60, f.midY < w.maxY - 24 else { return "OFF SCREEN \(label) at \(f)" }
            let p = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: f.midX - w.minX, dy: f.midY - w.minY))
            let count = Int(num(s, "taps", 1))
            if count == 2 { p.doubleTap() } else { p.tap() }
            let b = Date().timeIntervalSince(t1)
            usleep(150_000)
            let after = q.exists ? q.frame : .zero
            Thread.sleep(forTimeInterval: 1.2)
            let there = q.exists && q.isHittable, last = q.exists ? q.frame : .zero
            return String(format: "%@ y %.0f before, %.0f read %.2f s after the finger, tapped by %.2f s, %.0f just after, %.0f at rest", there ? "DEAD TAP" : "opened", before.midY, f.midY, a, b, after.midY, last.midY)
        case "flicktap":   // at the page's end: a swipe down the page and a tap on the button where it comes to rest, a known time after the finger lifted
            let q = app.webViews.buttons.matching(NSPredicate(format: "label ==[c] %@", s["label"] as? String ?? "Load more")).firstMatch
            guard q.waitForExistence(timeout: 3) else { return "NOT FOUND" }
            for _ in 0..<110 {
                if Double(q.frame.midY) > Double(app.frame.height) * 1.6 { stage.swipeUp(velocity: .fast) } else { break }
            }
            for _ in 0..<3 { stage.swipeUp(velocity: .fast) }
            Thread.sleep(forTimeInterval: 1.6)
            let rest = q.frame, w = app.frame
            guard rest.midY > 80, rest.midY < w.maxY - 30 else { return "OFF SCREEN at the page's end: \(rest)" }
            drag(0.5, 0.42, 0.5, 0.42 + num(s, "off", 0.2), 0.5, 0.1); Thread.sleep(forTimeInterval: 0.9)
            let away = q.frame
            guard let hand = NSClassFromString("AMDuetFinger") as? NSObject.Type else { return "no finger" }
            let wide = Double(w.width), high = Double(w.height)
            var finger: [String: Double] = [:]
            finger["x"] = wide * 0.9
            finger["from"] = high * num(s, "from", 0.72)
            finger["to"] = high * num(s, "to", 0.38)
            finger["swipe"] = num(s, "swipe", 0.1)
            finger["gap"] = num(s, "gap", 0.1)
            finger["tapX"] = Double(rest.midX)
            finger["tapY"] = Double(rest.midY)
            finger["hold"] = num(s, "hold", 0.06)
            let t0 = Date()
            let answer = hand.perform(NSSelectorFromString("swipeThenTap:"), with: finger as NSDictionary)
            let done: String = (answer?.takeUnretainedValue() as? String) ?? "nothing"
            let took = Date().timeIntervalSince(t0)
            Thread.sleep(forTimeInterval: 1.6 + num(s, "gap", 0.1))
            let there = q.exists && q.isHittable
            if !there, q.exists, Double(q.frame.midY) > high * 3 { return String(format: "ANOTHER PAGE gap %.2f, rest y %.0f, away %.0f, event %@ in %.2f s", num(s, "gap", 0.1), rest.midY, away.midY, done, took) }
            return String(format: "%@ gap %.2f, rest y %.0f, away %.0f, now %.0f, event %@ in %.2f s", there ? "DEAD TAP" : "opened", num(s, "gap", 0.1), rest.midY, away.midY, q.exists ? q.frame.midY : 0, done, took)
        case "fingers": // fingers on things, each with the second it comes down and the second it lifts, while the device turns or a picture is taken
            guard let hand = NSClassFromString("AMDuetFinger") as? NSObject.Type else { return "no finger" }
            var all: [[[Double]]] = [], said: [String] = [], last = 0.0
            for q in s["fingers"] as? [[String: Any]] ?? [] {
                guard let (e, what) = find(q) else { return "NOT FOUND \(spec(q))" }
                let f = e.frame, w = pane == nil ? app.frame : .zero, x = Double(f.midX - w.minX) + num(q, "ox", 0), y = Double(f.midY - w.minY) + num(q, "oy", 0)
                let down = num(q, "down", 0), up = num(q, "up", 0.06), dx = num(q, "dx", 0), dy = num(q, "dy", 0), slow = num(q, "slide", 0.3)
                var path = [[down, x, y]]
                if dx != 0 || dy != 0 { path.append([max(down + 0.01, up - slow), x, y]); for i in 1...10 { let k = Double(i) / 10; path.append([up - slow + slow * k, x + dx * k, y + dy * k]) } } else { path.append([up, x, y]) }
                all.append(path); said.append(what); last = max(last, up)
            }
            let t0 = Date(), answer = hand.perform(NSSelectorFromString("fingers:"), with: all as NSArray)
            func until(_ t: Double) { let left = t - Date().timeIntervalSince(t0); if left > 0 { RunLoop.current.run(until: Date().addingTimeInterval(left)) } }
            if s["mid"] != nil { until(num(s, "mid", 1)); shot(name + "-mid") }
            if let to = s["turn"] as? String { until(num(s, "at", 1)); XCUIDevice.shared.orientation = to == "left" ? .landscapeLeft : .portrait; if s["mid"] != nil { until(num(s, "at", 1) + 0.9); shot(name + "-mid2") } }
            until(last + 0.3)
            return "\((answer?.takeUnretainedValue() as? String) ?? "nothing"), \(all.count) fingers on \(said.joined(separator: " and "))"
        case "probe":      // where XCTest says the thing is, again and again after a swipe past the page's end
            let q = app.webViews.buttons.matching(NSPredicate(format: "label ==[c] %@", s["label"] as? String ?? "Load more")).firstMatch
            drag(0.5, num(s, "y1", 0.62), 0.5, num(s, "y2", 0.4), num(s, "seconds", 0.12), 0)
            let t0 = Date(); var out: [String] = []
            for _ in 0..<14 { let y = q.frame.midY; out.append(String(format: "%.2f:%.0f", Date().timeIntervalSince(t0), y)) }
            return "probe " + out.joined(separator: " ")
        case "duo":
            guard let pose = NSClassFromString("AMDuetPose") as? NSObject.Type else { return "no pose helper" }
            _ = pose.perform(NSSelectorFromString("pose:"), with: NSNumber(value: num(s, "degrees", 180)))
            duoOpen = num(s, "degrees", 180) > 90
            return "hinge asked for \(num(s, "degrees", 180)) degrees; window now \(app.frame.width) x \(app.frame.height), \(XCUIScreen.screens.count) screens"
        case "exists":
            guard let (e, what) = find(s) else { return "NOT FOUND \(spec(s))" }
            return "there: \(what) at \(e.frame)"
        case "touch":   // a tap with nothing asked of the app first, so that it can fall while the app still opens
            at(num(s, "x", 0.5), num(s, "y", 0.5)).tap()
            return "touched \(num(s, "x", 0.5)), \(num(s, "y", 0.5))"
        case "openurl": // an address handed to the app itself, never to the system: the app is started for it with the switches it has
            guard let t = s["url"] as? String, t.hasPrefix("https://artificial-minds.org/"), !t.contains("about"), let url = URL(string: t) else { return "REFUSED" }
            app.launchArguments = ["-uiTestingSiteAt", port] + (s["args"] as? [String] ?? [])
            app.open(url)
            return "opened with an address, state \(app.state.rawValue)"
        case "slider":  // Settings' text size: a finger on a stop, on one of the two letters, or a drag from the chosen stop to another
            guard let (e, what) = find(s) else { return "NOT FOUND \(spec(s))" }
            let small = pane, f = e.frame, w = app.frame, u = num(s, "unit", 1), how = s["how"] as? String ?? "tap"
            let from = Double(f.minX) + 12 * u + 26, to = Double(f.maxX) - 20 * u - 26, y = Double(f.maxY) - 28
            func stop(_ n: Double) -> XCUICoordinate {
                small != nil ? point(CGPoint(x: from + (to - from) * n / 3, y: y)) : app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: from + (to - from) * n / 3 - Double(w.minX), dy: y - Double(w.minY)))
            }
            let was = e.value as? String ?? ""
            if how == "small" { app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: Double(f.minX) + 6 - Double(w.minX), dy: y - Double(w.minY))).tap() }
            else if how == "large" { app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: Double(f.maxX) - 8 - Double(w.minX), dy: y - Double(w.minY))).tap() }
            else if how == "drag" { stop(num(s, "from", 0)).press(forDuration: 0.05, thenDragTo: stop(num(s, "stop", 0)), withVelocity: XCUIGestureVelocity(rawValue: 260), thenHoldForDuration: num(s, "hold", 0.1)) }
            else { stop(num(s, "stop", 0)).tap() }
            Thread.sleep(forTimeInterval: 0.5)
            return "\(how): '\(was)' became '\(e.value as? String ?? "")' \(what)"
        case "value":
            guard let (e, what) = find(s) else { return "NOT FOUND \(spec(s))" }
            return "value '\(e.value as? String ?? "")' of \(what)"
        case "leave":   // the app is started by the system's own tool and left again after so many seconds; whether the same process is there after it
            let force = s["force"] as? String ?? "plain", delays = (s["delays"] as? [NSNumber] ?? []).map(\.doubleValue)
            var out: [String] = [], bad = 0
            for d in delays {
                let began = Date(); _ = host("startnow \(force)")
                Thread.sleep(forTimeInterval: max(0, d - Date().timeIntervalSince(began)))
                if s["turn"] != nil { XCUIDevice.shared.orientation = .landscapeLeft }
                XCUIDevice.shared.press(.home); let left = Date().timeIntervalSince(began)
                Thread.sleep(forTimeInterval: num(s, "away", 1.2))
                let one = host("pid"), back = host("resume"); Thread.sleep(forTimeInterval: num(s, "stay", 1.2)); let two = host("pid")
                let same = one == two && one.hasPrefix("ok ") && back == one
                if !same { bad += 1; if bad < 4 { shot(name + "-odd-\(bad)") } }
                out.append(String(format: "%.2f:%@", left, same ? "same" : "OTHER(\(one)/\(back)/\(two))"))
                if s["turn"] != nil { XCUIDevice.shared.orientation = .portrait }
            }
            return "left and came back \(delays.count) times, \(bad) not the same process: " + out.joined(separator: " ")
        case "key":     // keys of a hardware keyboard: HID numbers, the last pressed while the others are held
            guard let k = NSClassFromString("AMDuetKeys") as? NSObject.Type else { return "no keyboard helper" }
            let codes = (s["codes"] as? [NSNumber]) ?? []
            for _ in 0..<max(1, Int(num(s, "times", 1))) { _ = k.perform(NSSelectorFromString("press:"), with: codes as NSArray); usleep(UInt32(num(s, "gap", 0.15) * 1_000_000)) }
            let f = app.descendants(matching: .any).matching(NSPredicate(format: "hasKeyboardFocus == true")).firstMatch
            return "pressed \(codes), keyboard \(app.keyboards.count > 0 ? "shown" : "not shown"), focus " + ((s["ask"] as? Bool) ?? false ? (f.exists ? "'\(f.label.prefix(60))' \(f.identifier) \(f.frame)" : "nothing") : "not asked")
        case "openapp":
            guard let a = other else { return "no such app" }
            a.activate(); return "state \(a.state.rawValue), frame \(a.frame)"
        case "reach":   // fast swipes until a thing of a long page stands in the middle of the screen
            guard let (e, what) = find(s, wait: num(s, "wait", 4)) else { return "NOT FOUND \(spec(s))" }
            let from0 = Date()
            for n in 0..<140 where Date().timeIntervalSince(from0) < num(s, "secs", 70) {
                let y = Double(e.frame.midY - area.minY), h = Double(area.height)
                if y > h * 2.4 { (webOrStage).swipeUp(velocity: .fast); continue }
                if y < -h * 1.4 { (webOrStage).swipeDown(velocity: .fast); continue }
                if y > h * 0.72 || y < h * 0.2 {
                    let d = max(-0.5, min(0.5, y / h - 0.45)), from = d > 0 ? 0.78 : 0.25
                    drag(0.5, from, 0.5, from - d, 0.35, 0.15); Thread.sleep(forTimeInterval: 0.3); continue
                }
                return "in the middle after \(n) moves: \(what)"
            }
            return "NEVER IN SIGHT \(spec(s))"
        case "resize":  // a finger on the corner of the app's window, to a size in points; the system may keep it larger
            let f = app.windows.firstMatch.frame
            let to = CGPoint(x: Double(f.minX) + num(s, "w", 500), y: Double(f.minY) + num(s, "h", 800))
            point(CGPoint(x: f.maxX - 12, y: f.maxY - 12)).press(forDuration: 0.1, thenDragTo: point(to), withVelocity: XCUIGestureVelocity(rawValue: CGFloat(num(s, "speed", 700))), thenHoldForDuration: 0.4)
            Thread.sleep(forTimeInterval: 1)
            return "window was \(f), now \(app.windows.firstMatch.frame)"
        case "arrange": // the window's own green button, held: Left, Right, Fill and so on
            let f = app.windows.firstMatch.frame
            point(CGPoint(x: f.minX + 25, y: f.minY + 14)).tap(); Thread.sleep(forTimeInterval: 1.2)
            point(CGPoint(x: f.minX + 103, y: f.minY + 28)).press(forDuration: 1.5); Thread.sleep(forTimeInterval: 1.2)
            let want = s["to"] as? String ?? "Left", b = springboard.buttons.matching(NSPredicate(format: "label ==[c] %@", want)).firstMatch
            guard b.waitForExistence(timeout: 2) else {
                let there = springboard.buttons.allElementsBoundByIndex.prefix(60).map(\.label).filter { !$0.isEmpty }
                return "NOT FOUND \(want) among \(there)"
            }
            b.tap(); Thread.sleep(forTimeInterval: 1.5)
            return "\(want): window was \(f), now \(app.windows.firstMatch.frame)"
        case "frames":
            return "app \(app.frame), first window \(app.windows.firstMatch.frame), state \(app.state.rawValue), board \(springboard.frame)"
        case "hover":   // the pointer of a trackpad, resting on a thing; "click" presses there
            guard XCUIDevice.shared.supportsPointerInteraction else { return "no pointer on this device" }
            if s["x"] != nil { let p = at(num(s, "x", 0.5), num(s, "y", 0.5)); p.hover(); if (s["click"] as? Bool) ?? false { p.click() }; return "pointer at \(num(s, "x", 0.5)), \(num(s, "y", 0.5))" }
            guard let (e, what) = find(s) else { return "NOT FOUND \(spec(s))" }
            let g = e.frame, q = point(CGPoint(x: g.midX + num(s, "ox", 0), y: g.midY + num(s, "oy", 0)))
            q.hover(); if (s["click"] as? Bool) ?? false { usleep(500_000); q.click() }
            return "pointer on \(what)"
        case "wheel":   // a trackpad's two fingers
            guard XCUIDevice.shared.supportsPointerInteraction else { return "no pointer on this device" }
            at(num(s, "x", 0.5), num(s, "y", 0.5)).scroll(byDeltaX: CGFloat(num(s, "dx", 0)), deltaY: CGFloat(num(s, "dy", -300)))
            return "scrolled by the trackpad"
        case "keyboard":
            let f = app.descendants(matching: .any).matching(NSPredicate(format: "hasKeyboardFocus == true")).firstMatch
            return "keyboard \(app.keyboards.count > 0 ? "shown" : "not shown"), focus \(f.exists ? f.label + " " + f.identifier : "nothing")"
        default: return widget(verb, s, name) ?? "picture only"
        }
    }

    private var filmStart: Date?
    private func host(_ ask: String) -> String {
        let done = root + "/host.done"
        try? FileManager.default.removeItem(atPath: done)
        try? ask.write(toFile: root + "/host.ask", atomically: true, encoding: .utf8)
        for _ in 0..<350 { if FileManager.default.fileExists(atPath: done) { break }; Thread.sleep(forTimeInterval: 0.1) }
        return (try? String(contentsOfFile: done, encoding: .utf8)) ?? "no answer"
    }

    /// One screen after another to the end, a picture of each. A finger that lifts at this speed lets the page run on by about
    /// half a second of it, so a drag of 0.42 of the screen in 0.9 s moves the page by about two thirds of a screen.
    private func walk(_ s: [String: Any], _ name: String) -> String {
        let most = Int(num(s, "max", 80)), top = num(s, "to", 0.30), bottom = num(s, "from", 0.72)
        var last: [UInt8] = [], same = 0, n = 0
        let begin = picture()
        shot(name + "-000", begin); last = print8(begin)
        while n < most {
            n += 1
            drag(num(s, "x", 0.5), bottom, num(s, "x", 0.5), top, num(s, "seconds", 0.9), num(s, "hold", 0))
            Thread.sleep(forTimeInterval: num(s, "settle", 0.45))
            let img = picture()
            let now = print8(img)
            if near(now, last) {
                same += 1
                if duoOpen && n <= 4 { anchor += 1; if n < 4 { same = 0 }; continue }   // nothing moved: hold the page by another thing
                if same >= 2 { return "\(duoOpen ? "(held by way \(anchor)) " : "")end after \(n - 2) screens" }
                continue
            }
            same = 0; last = now
            shot(name + String(format: "-%03d", n), img)
        }
        return "\(duoOpen ? "(held by way \(anchor)) " : "")stopped at \(most) screens, the end not reached"
    }

    /// The part of the world the app fills. On the open Duo the app's own frame comes with its sides swapped.
    private var area: CGRect {
        let f = stage.frame
        if !onBoard, let w = pane { return w }
        guard duoOpen, !onBoard else { return f }
        let turned = XCUIDevice.shared.orientation.isLandscape, long = max(f.width, f.height), short = min(f.width, f.height)
        return CGRect(x: 0, y: 0, width: turned ? short : long, height: turned ? long : short)
    }
    private var anchor = 0
    /// On an iPad the app can stand in a window smaller than the screen. The app's own frame then begins at 0, 0, and the window's says where it is.
    private var webOrStage: XCUIElement { let w = app.webViews.firstMatch; return w.exists ? w : stage }
    private var pane: CGRect? {
        guard UIDevice.current.userInterfaceIdiom == .pad else { return nil }
        let w = app.windows.firstMatch
        guard w.exists else { return nil }
        let f = w.frame, b = springboard.frame
        return f.width > 0 && (abs(f.width - b.width) > 2 || abs(f.height - b.height) > 2) ? f : nil
    }
    /// A point of the whole screen.
    private func point(_ p: CGPoint) -> XCUICoordinate { springboard.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: p.x, dy: p.y)) }
    private func at(_ x: Double, _ y: Double) -> XCUICoordinate {
        if !onBoard, let w = pane { return point(CGPoint(x: Double(w.minX) + Double(w.width) * x, y: Double(w.minY) + Double(w.height) * y)) }
        guard duoOpen, !onBoard else { return stage.coordinate(withNormalizedOffset: CGVector(dx: x, dy: y)) }
        let ways: [XCUIElement] = [app.windows.firstMatch, app.webViews.firstMatch, app.scrollViews.firstMatch, app.buttons.firstMatch]
        let there = ways.filter { $0.exists }
        guard !there.isEmpty else { return app.coordinate(withNormalizedOffset: CGVector(dx: x, dy: y)) }
        let e = there[anchor % there.count], a = area, f = e.frame
        return e.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: Double(a.width) * x - Double(f.minX), dy: Double(a.height) * y - Double(f.minY)))
    }

    private func drag(_ x1: Double, _ y1: Double, _ x2: Double, _ y2: Double, _ seconds: Double, _ hold: Double) {
        let f = area
        let dx: Double = (x2 - x1) * Double(f.width), dy: Double = (y2 - y1) * Double(f.height)
        let d: Double = (dx * dx + dy * dy).squareRoot()
        at(x1, y1).press(forDuration: 0.02, thenDragTo: at(x2, y2), withVelocity: XCUIGestureVelocity(rawValue: CGFloat(max(60, d / max(seconds, 0.05)))),
                         thenHoldForDuration: hold)
    }

    private func shareUp() -> Bool {
        app.descendants(matching: .any).matching(NSPredicate(format: "identifier IN {'ActivityListView', 'shareCell', 'actionGroupCell'}")).firstMatch.exists
    }

    // MARK: Finding

    private func spec(_ s: [String: Any]) -> String {
        ["label", "has", "id", "type", "nth"].compactMap { k in s[k].map { "\(k)=\($0)" } }.joined(separator: " ")
    }

    private func find(_ s: [String: Any], wait: Double? = nil) -> (XCUIElement, String)? {
        let kinds: [String: XCUIElement.ElementType] = ["button": .button, "text": .staticText, "field": .textField, "link": .link, "image": .image,
                                                        "view": .textView, "cell": .cell, "search": .searchField, "switch": .switch, "slider": .slider]
        let kind = kinds[s["type"] as? String ?? ""] ?? .any
        var parts: [NSPredicate] = []
        if let v = s["label"] as? String { parts.append(NSPredicate(format: "label ==[c] %@", v)) }
        if let v = s["has"] as? String { parts.append(NSPredicate(format: "label CONTAINS[c] %@", v)) }
        if let v = s["id"] as? String { parts.append(NSPredicate(format: "identifier == %@", v)) }
        if let v = s["idhas"] as? String { parts.append(NSPredicate(format: "identifier BEGINSWITH %@", v)) }
        let page = (s["web"] as? Bool) ?? false   // a thing of the page itself, not of the app's own bars and sheets
        var q = (page && !onBoard ? app.webViews.firstMatch : stage).descendants(matching: kind)
        if !parts.isEmpty { q = q.matching(NSCompoundPredicate(andPredicateWithSubpredicates: parts)) }
        let nth = Int(num(s, "nth", 0))
        let first = q.element(boundBy: nth)
        guard first.waitForExistence(timeout: wait ?? num(s, "wait", 6)) else { return nil }
        // Several can match: the first one a finger can reach, unless a number was asked for.
        var e = first
        if nth == 0 && !((s["first"] as? Bool) ?? false) {
            for i in 0..<min(q.count, 8) where q.element(boundBy: i).isHittable { e = q.element(boundBy: i); break }
        }
        let f: CGRect = e.frame
        // These open the live site, or hand its address to a service that would visit it. "exists" may look at them.
        let outside = ["send a message", "whatsapp", "linkedin", "x", "bluesky", "email"]
        if s["do"] as? String != "exists", outside.contains(e.label.lowercased()) || (other === safari && e.elementType == .link) { return nil }
        // Spotlight lists the web's answers beside the app's: only a cell of the app's own is tapped there.
        if s["in"] as? String == "spotlight", s["do"] as? String == "tap",
           e.elementType != .cell || e.identifier.contains("Suggestion") || ["\u{203A}", ".org", ".com"].contains(where: { e.label.contains($0) }) { return nil }
        if e.label.localizedCaseInsensitiveContains("safari") || e.label.localizedCaseInsensitiveContains("website") || ["shareCell", "actionGroupCell"].contains(e.identifier) { return nil }
        return (e, "'\(e.label.prefix(80))' id=\(e.identifier) [\(Int(f.minX)),\(Int(f.minY)) \(Int(f.width))x\(Int(f.height))]")
    }


    // MARK: The widget on the Home Screen (brief 13)

    private var pad: Bool { UIDevice.current.userInterfaceIdiom == .pad }
    private func nap(_ t: Double) { Thread.sleep(forTimeInterval: t) }
    private func bp(_ x: Double, _ y: Double) -> XCUICoordinate { springboard.coordinate(withNormalizedOffset: CGVector(dx: x, dy: y)) }
    private func goHome(twice: Bool = false) {
        XCUIDevice.shared.press(.home); nap(1.3)
        if own().state == .runningForeground { springboard.activate(); nap(1.5) }   // the Duo has no answer to the button
        if twice { XCUIDevice.shared.press(.home); nap(1.0) }
        guard twice, ProcessInfo.processInfo.environment["DUET_KEY"] == "duo" else { return }
        // On the Duo it stays on the page it was on: back, page by page, to the first.
        for _ in 0..<7 {
            let dots = springboard.pageIndicators.firstMatch
            if dots.exists, let v = dots.value as? String, v.lowercased().hasPrefix("page 1 ") { return }
            turnPage(false)
        }
        say("    FIRST PAGE not found"); turnPage()
    }
    private var pressed = Date()
    private func turnPage(_ on: Bool = true) {
        bp(on ? 0.9 : 0.1, 0.7).press(forDuration: 0.05, thenDragTo: bp(on ? 0.1 : 0.9, 0.7)); nap(1.6)
    }
    private func ours() -> [XCUIElement] {
        let b = springboard.frame
        return springboard.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", "Today's picture")).allElementsBoundByIndex
            .filter { $0.exists && $0.frame.width > 60 && $0.frame.minX >= -1 && $0.frame.maxX <= b.width + 1 && $0.isHittable }
    }
    private func size(_ f: CGRect) -> Int { f.width / max(f.height, 1) > 1.6 ? (f.width > 500 ? 3 : 1) : (f.width < 200 ? 0 : 2) }
    private func boardTap(_ words: String, wait: Double = 8) -> Bool {
        let e = springboard.descendants(matching: .any).matching(NSPredicate(format: "label ENDSWITH[c] %@", words))
        guard e.firstMatch.waitForExistence(timeout: wait) else { return false }
        let all = e.allElementsBoundByIndex
        (all.first { $0.isHittable && $0.elementType == .button } ?? all.first { $0.isHittable } ?? e.firstMatch).tap(); nap(1.4)
        return true
    }
    private func edit(_ entry: String) -> String? {
        for _ in 0..<4 {
            bp(0.5, pad ? 0.72 : 0.66).press(forDuration: 1.7); nap(1.4)
            if springboard.buttons["Edit"].firstMatch.waitForExistence(timeout: 2.5) { break }
            goHome(); turnPage()
        }
        for _ in 0..<3 {
            guard boardTap("Edit", wait: 4) else { return "no Edit" }
            if springboard.descendants(matching: .any).matching(NSPredicate(format: "label ENDSWITH[c] %@", entry)).firstMatch.waitForExistence(timeout: 3), boardTap(entry, wait: 2) { return nil }
        }
        return "no \(entry)"
    }
    /// The words that stand on the screen of the Home Screen now.
    private func wordsHere(_ most: Int = 40) -> String {
        guard let snap = try? springboard.snapshot() else { return "nothing" }
        var out: [String] = []
        func go(_ e: XCUIElementSnapshot) {
            if out.count < most, !e.label.isEmpty, [.staticText, .button, .searchField, .image, .cell].contains(e.elementType), e.frame.intersects(snap.frame) {
                let t = "\(e.elementType.rawValue) '\(e.label.replacingOccurrences(of: "\n", with: " / ").prefix(110))' [\(Int(e.frame.minX)),\(Int(e.frame.minY)) \(Int(e.frame.width))x\(Int(e.frame.height))]"
                if !out.contains(t) { out.append(t) }
            }
            e.children.forEach(go)
        }
        go(snap); return out.joined(separator: " ; ")
    }
    /// The whole screen in its own pixels, or one part of it, kept as it is.
    private func full(_ name: String, _ part: CGRect? = nil, _ given: UIImage? = nil) {
        count += 1
        let img = given ?? picture(), number = count, dir = self.dir, board = springboard.frame
        writer.async {
            let k = img.size.width / max(board.width, 1), r = part.map { CGRect(x: $0.minX * k, y: $0.minY * k, width: $0.width * k, height: $0.height * k) } ?? CGRect(origin: .zero, size: img.size)
            let f = UIGraphicsImageRendererFormat(); f.scale = img.scale; f.opaque = true
            let small = UIGraphicsImageRenderer(size: r.size, format: f).image { _ in img.draw(at: CGPoint(x: -r.minX, y: -r.minY)) }
            let safe = name.replacingOccurrences(of: "[^A-Za-z0-9._-]", with: "-", options: .regularExpression)
            try? small.jpegData(compressionQuality: 0.85)?.write(to: URL(fileURLWithPath: dir + "/" + String(format: "%03d-", number) + safe + "-slit.jpg"))
        }
    }
    private func clockNow() -> String {
        let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return "\(Int(Date().timeIntervalSince1970)) = \(f.string(from: Date())) in \(TimeZone.current.identifier)"
    }
    private func midnight() -> Double { Double((try? String(contentsOfFile: root + "/midnight", encoding: .utf8))?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "") ?? 0 }

    private func widget(_ verb: String, _ s: [String: Any], _ name: String) -> String? {
        switch verb {
        case "wclock": return clockNow() + String(format: ", midnight in %.0f s", midnight() - Date().timeIntervalSince1970) + (s["base"] == nil ? "" : String(format: ", short day %.2f", (Date().timeIntervalSince1970 - num(s, "base", 0)) / num(s, "day", 75)))
        case "wuntil":   // so many seconds after the midnight of this simulator, or at a moment of its own
            var at = midnight() + num(s, "after", 0)
            if s["base"] != nil {   // days that are shorter: the k-th beginning of one from now on
                let b = num(s, "base", 0), d = num(s, "day", 75)
                at = b + (floor((Date().timeIntervalSince1970 - b) / d) + num(s, "k", 1)) * d + num(s, "after", 0)
            }
            let left = at - Date().timeIntervalSince1970
            if left > 0 { nap(min(left, num(s, "most", 1200))) }
            return String(format: "waited %.0f s, ", max(0, left)) + clockNow()
        case "whome": goHome(twice: true); return "Home Screen"
        case "wpage": turnPage((s["back"] as? Bool) != true); return "another page"
        case "wadd":
            let n = Int(num(s, "size", 0)), t0 = Date()
            goHome()
            if let bad = edit("Add Widget") { shot(name + "-stuck"); return "NOT ADDED: \(bad). \(wordsHere())" }
            let field = springboard.searchFields.firstMatch
            guard field.waitForExistence(timeout: 12) else { shot(name + "-stuck"); return "NOT ADDED: no search field. \(wordsHere())" }
            field.tap(); nap(0.8); field.typeText(s["words"] as? String ?? "Artificial"); nap(2)
            if (s["see"] as? Bool) ?? false { shot(name + "-found"); say("    FOUND " + wordsHere(60)) }
            // The first letters can come before the list knows a new app: then the word is typed once more, as a person would.
            if springboard.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'No Results'")).firstMatch.exists {
                shot(name + "-nothing"); say("    NOTHING FOUND at first"); nap(2)
                field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 12)); nap(1); field.typeText("Artificial"); nap(2.5)
            }
            let q = springboard.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", "Artificial Minds"))
            guard q.firstMatch.waitForExistence(timeout: 8) else { shot(name + "-stuck"); return "NOT ADDED: not in the list. \(wordsHere())" }
            let rows = q.allElementsBoundByIndex.filter { $0.isHittable }
            (rows.first { $0.elementType == .cell || $0.elementType == .button } ?? rows.first ?? q.firstMatch).tap()
            if s["watch"] != nil {   // how long the list takes to show its picture
                let t1 = Date(); var at: [String] = []
                for k in 0..<Int(num(s, "watch", 8)) { shot(name + String(format: "-t%02d", k)); at.append(String(format: "%.1f", Date().timeIntervalSince(t1))); nap(1.0) }
                say("    WATCH pictures at " + at.joined(separator: ", ") + " s")
            } else { nap(3) }
            for k in 0..<max(n, 0) {
                if (s["see"] as? Bool) ?? false { nap(1.5); shot(name + "-list\(k)") }
                bp(pad ? 0.7 : 0.75, 0.55).press(forDuration: 0.01, thenDragTo: bp(pad ? 0.5 : 0.15, 0.55), withVelocity: .fast, thenHoldForDuration: 0); nap(1.6)
            }
            nap(num(s, "rest", 1.5)); shot(name + "-list")
            if (s["see"] as? Bool) ?? false { full(name + "-list"); say("    LIST " + wordsHere(60)) }
            if (s["only"] as? Bool) ?? false { goHome(twice: true); return "looked at the list, nothing added" }
            guard boardTap("Add Widget") else { shot(name + "-stuck"); return "NOT ADDED: no button. \(wordsHere())" }
            let at = clockNow()
            nap(0.6); goHome(); nap(num(s, "stay", 2.5))
            let here = ours().map { "\(Int($0.frame.width))x\(Int($0.frame.height)) \($0.label)" }
            return String(format: "added size %d in %.0f s at ", n, Date().timeIntervalSince(t0)) + at + "; here now: \(here)"
        case "wlist":    // every widget of ours, page by page, with its words and a picture of its own
            goHome(twice: true)
            var out: [String] = []
            for page in 0..<Int(num(s, "pages", 3)) {
                if page > 0 { turnPage() }
                let img = picture(), all = ours()
                shot(name + "-p\(page)", img)
                for (k, w) in all.enumerated() {
                    let f = w.frame
                    out.append("p\(page) \(Int(f.width))x\(Int(f.height)) at \(Int(f.minX)),\(Int(f.minY)) '\(w.label)'")
                    if (s["crop"] as? Bool) ?? true { full(name + "-p\(page)w\(k)", f.insetBy(dx: -8, dy: -8), img) }
                }
            }
            goHome(twice: true)
            return clockNow() + " WIDGETS " + (out.isEmpty ? "none" : out.joined(separator: " | "))
        case "wtap":     // a tap on the widget of one size, then what the app shows
            goHome(twice: true); nap(1.2)
            for page in 0..<6 {
                if page == 3 { goHome(twice: true); nap(1.5) } else if page > 0 { turnPage() }
                guard let w = ours().first(where: { size($0.frame) == Int(num(s, "size", 0)) }) else { continue }
                let label = w.label, t0 = Date()
                w.coordinate(withNormalizedOffset: CGVector(dx: num(s, "x", 0.5), dy: num(s, "y", 0.5))).tap()
                app = own()
                let title = app.descendants(matching: .any).matching(identifier: "viewer-title").firstMatch
                let came = title.waitForExistence(timeout: 20), ms = Int(Date().timeIntervalSince(t0) * 1000)
                let right = came && label.hasSuffix(": " + title.label.trimmingCharacters(in: CharacterSet(charactersIn: "\u{201C}\u{201D}")))
                return "\(right ? "RIGHT" : "WRONG") widget \(label), the app shows \(came ? title.label : "no viewer"), \(ms) ms"
            }
            return "NOT FOUND a widget of size \(Int(num(s, "size", 0)))"
        case "wremove":
            goHome(twice: true); nap(1.2)
            for page in 0..<6 {
                if page == 3 { goHome(twice: true); nap(1.5) } else if page > 0 { turnPage() }
                guard let w = ours().first(where: { size($0.frame) == Int(num(s, "size", 0)) }) else { continue }
                w.press(forDuration: 1.4); nap(1)
                if (s["see"] as? Bool) ?? false { shot(name + "-menu") }
                guard boardTap("Remove Widget", wait: 4) else { let t = wordsHere(); goHome(); return "NOT REMOVED: no row. \(t)" }
                _ = boardTap("Remove", wait: 4); nap(1.5)
                return "removed, left on this page: \(ours().count)"
            }
            return "NOT FOUND a widget of size \(Int(num(s, "size", 0)))"
        case "wlook":    // the Home Screen's own Customize panel
            goHome()
            if let bad = edit("Customize") { shot(name + "-stuck"); return "NO PANEL: \(bad) \(wordsHere())" }
            if (s["see"] as? Bool) ?? false { shot(name + "-panel"); say("    PANEL " + wordsHere(60)) }
            var got: [String] = []
            for want in s["to"] as? [String] ?? [] { got.append("\(want) \(boardTap(want, wait: 4) ? "pressed" : "NOT THERE")"); if got.count == 1 { pressed = Date().addingTimeInterval(-1.4) } }
            if (s["quick"] as? Bool) ?? false { XCUIDevice.shared.press(.home); nap(0.8); XCUIDevice.shared.press(.home); nap(0.6); return got.joined(separator: ", ") }
            nap(0.8); shot(name + "-panel-after"); goHome(twice: true); nap(2)
            return got.joined(separator: ", ")
        case "wwatch":   // the page as it stands, again and again, with the seconds since the last press in the Customize panel
            var saw: [String] = []
            for k in 0..<Int(num(s, "times", 10)) {
                let at = Date().timeIntervalSince(pressed); shot(name + String(format: "-%02d", k))
                let here = ours().map { "\(size($0.frame))" }.sorted().joined()
                saw.append(String(format: "%.1f s: ", at) + (here.isEmpty ? "none" : here)); nap(num(s, "gap", 1.2))
            }
            return saw.joined(separator: " | ")
        case "wtoday":   // the Gallery's own picture of the day
            app = own()
            if app.state != .runningForeground { app.activate() }
            _ = app.buttons.firstMatch.waitForExistence(timeout: 15)
            if (s["go"] as? Bool) ?? true {
                let tab = app.tabBars.buttons["Gallery"].exists ? app.tabBars.buttons["Gallery"].firstMatch : app.buttons["Gallery"].firstMatch
                if tab.waitForExistence(timeout: 8) { tab.tap(); nap(1) }
            }
            let e = app.buttons["gallery-today"].firstMatch
            return clockNow() + " GALLERY " + (e.waitForExistence(timeout: 12) ? e.label : "nothing")
        case "wsheet":   // page after page of posters, in the build that shows nothing else
            var n = 0
            let said = app.descendants(matching: .any).matching(identifier: "duet-sheet").firstMatch
            guard said.waitForExistence(timeout: 20) else { return "NO SHEET" }
            while n < Int(num(s, "max", 60)) {
                nap(num(s, "rest", 0.7)); let t = said.label
                count += 1; let img = XCUIScreen.main.screenshot().image, number = count, dir = self.dir, tag = name, page = n
                writer.async { try? img.jpegData(compressionQuality: 0.82)?.write(to: URL(fileURLWithPath: dir + "/" + String(format: "%03d-", number) + tag + String(format: "-%03d-slit.jpg", page))) }
                say("    SHEET \(n) \(t)"); n += 1
                if t.hasSuffix("END") { break }
                app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
            }
            return "\(n) sheets"
        case "wwall":    // the newest picture in Photos becomes the wallpaper, by the rows that a person uses
            let photos = XCUIApplication(bundleIdentifier: "com.apple.mobileslideshow")
            photos.launch(); nap(3)
            func press(_ words: [String], _ a: XCUIApplication, _ t: Double = 5) -> Bool {
                for word in words {
                    let q = a.descendants(matching: .any).matching(NSPredicate(format: "label ==[c] %@", word))
                    if q.firstMatch.waitForExistence(timeout: t) { (q.allElementsBoundByIndex.first { $0.isHittable } ?? q.firstMatch).tap(); nap(1.6); return true }
                }
                return false
            }
            func words(_ a: XCUIApplication) -> String {
                var out: [String] = []
                for e in a.buttons.allElementsBoundByIndex.prefix(40) { let t = e.label; if !t.isEmpty { out.append(String(t.prefix(40))) } }
                for e in a.staticTexts.allElementsBoundByIndex.prefix(30) { let t = e.label; if !t.isEmpty { out.append(String(t.prefix(40))) } }
                return out.joined(separator: " ; ")
            }
            var did: [String] = []
            for _ in 0..<4 where press(["Continue", "Not Now", "Get Started", "Dismiss"], photos, 1.5) { did.append("welcome") }
            if photos.buttons["Back"].firstMatch.exists { photos.buttons["Back"].firstMatch.tap(); nap(1.5); did.append("back") }
            shot(name + "-photos")
            let pics = photos.images.matching(NSPredicate(format: "label BEGINSWITH 'Photo'")), n = pics.count
            guard n > 0 else { return "NO PICTURE in Photos: \(words(photos))" }
            pics.element(boundBy: n - 1).tap(); nap(2); shot(name + "-one")
            guard press(["Share"], photos) else { return "NO SHARE: \(words(photos))" }
            nap(1.5); var found = false
            for _ in 0..<4 { if press(["Use as Wallpaper"], photos, 1.5) { found = true; break }; photos.swipeUp(); nap(1) }
            guard found else { shot(name + "-share"); return "NO ROW Use as Wallpaper: \(words(photos))" }
            nap(2.5); shot(name + "-poster")
            let poster = XCUIApplication(bundleIdentifier: "com.apple.PosterBoard")
            for a in [photos, springboard, poster] { if press(["OK"], a, 1.5) { did.append("ok"); nap(2); break } }   // an iPad speaks of widgets first
            for a in [photos, springboard, poster] { if press(["Add", "Set", "Done"], a, 2) { did.append("add"); break } }
            nap(1.5); shot(name + "-pair")
            for a in [photos, springboard, poster] { if press(["Set as Wallpaper Pair", "Set Wallpaper Pair", "Set Both", "Set as Both"], a, 2) { did.append("pair"); break } }
            nap(2); goHome(twice: true); photos.terminate(); goHome(); shot(name + "-home")
            return "wallpaper: \(did)"
        case "wlock":    // the lock button, for StandBy on a side
            let lock = NSSelectorFromString("pressLockButton")
            guard XCUIDevice.shared.responds(to: lock) else { return "no lock button" }
            XCUIDevice.shared.perform(lock); return "locked or woken"
        default: return nil
        }
    }

    // MARK: Pictures

    private func picture() -> UIImage {
        if onBoard {   // the Home Screen: on the open Duo the screen that is lit is the large one
            let all = XCUIScreen.screens
            guard duoOpen, all.count > 1 else { return XCUIScreen.main.screenshot().image }
            return all.map { $0.screenshot().image }.max { $0.size.width * $0.size.height * $0.scale < $1.size.width * $1.size.height * $1.scale } ?? XCUIScreen.main.screenshot().image
        }
        // On the open Duo the main screen is still the cover: the app's own window is the one to look at.
        // Turned, the app's own picture comes out cut, so there the screen that is lit is taken whole.
        if ProcessInfo.processInfo.environment["DUET_KEY"] == "duo" {
            let turned = XCUIDevice.shared.orientation.isLandscape
            if turned && !duoOpen { return XCUIScreen.main.screenshot().image }
            if turned, duoOpen {   // the screen that is lit, whole
                var best: UIImage?
                var most: CGFloat = 0
                for one in XCUIScreen.screens {
                    let img: UIImage = one.screenshot().image
                    let wide: CGFloat = img.size.width * img.scale
                    let high: CGFloat = img.size.height * img.scale
                    let many: CGFloat = wide * high
                    if many > most { most = many; best = img }
                }
                return best ?? app.screenshot().image
            }
            return app.windows.firstMatch.exists ? app.screenshot().image : XCUIScreen.main.screenshot().image
        }
        return XCUIScreen.main.screenshot().image
    }

    private func shot(_ name: String, _ given: UIImage? = nil) {
        count += 1
        if look && !onBoard { personal = app.staticTexts.matching(NSPredicate(format: "label ==[c] 'About me'")).firstMatch.exists; look = false }
        if personal { return }   // the About page holds a person's name: no picture of it is kept
        let img = given ?? picture(), number = count, dir = self.dir
        writer.async { [self] in write(img, name, number, dir) }
    }
    private var look = true, personal = false, dumpAll = false
    private var speaker: NSObject.Type?
    private let writer = DispatchQueue(label: "duet.pictures", qos: .userInitiated)
    private func write(_ img: UIImage, _ name: String, _ count: Int, _ dir: String) {
        let long = max(img.size.width, img.size.height) * img.scale
        let want: CGFloat = 2200   // large enough to read each word of an iPad's screen
        let k = min(1, want / long)
        let size = CGSize(width: img.size.width * img.scale * k, height: img.size.height * img.scale * k)
        let f = UIGraphicsImageRendererFormat(); f.scale = 1; f.opaque = true
        let small = UIGraphicsImageRenderer(size: size, format: f).image { _ in img.draw(in: CGRect(origin: .zero, size: size)) }
        let safe = name.replacingOccurrences(of: "[^A-Za-z0-9._-]", with: "-", options: .regularExpression)
        try? small.jpegData(compressionQuality: 0.8)?.write(to: URL(fileURLWithPath: dir + "/" + String(format: "%03d-", count) + safe + ".jpg"))
    }

    /// A small grey print of the screen without the status bar, to know when a page has stopped moving.
    private func print8(_ img: UIImage) -> [UInt8] {
        let w = 48, h = 96
        guard let cg = img.cgImage, let c = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w,
                                                      space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue) else { return [] }
        c.interpolationQuality = .medium
        c.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))
        guard let base = c.data else { return [] }
        let px = Array(UnsafeRawBufferPointer(start: base, count: w * h))
        // Without the status bar, and without the right edge, where the scroll bar fades.
        return (8..<h).flatMap { px[($0 * w)..<($0 * w + 45)] }
    }
    private func near(_ a: [UInt8], _ b: [UInt8]) -> Bool {
        guard a.count == b.count, !a.isEmpty else { return false }
        var far = 0
        for i in a.indices where abs(Int(a[i]) - Int(b[i])) > 6 { far += 1 }
        return far < a.count / 400
    }

    // MARK: The screen as text

    private func dump(_ name: String) {
        if personal || app.staticTexts.matching(NSPredicate(format: "label ==[c] 'About me'")).firstMatch.exists { return }   // nor any text of the About page
        guard let snap = try? stage.snapshot() else { say("no dump for \(name)"); return }
        var out: [String] = ["window \(Int(snap.frame.width))x\(Int(snap.frame.height))"]
        let whole = dumpAll, most = dumpAll ? 2600 : 700
        let speak: Set<XCUIElement.ElementType> = [.button, .link, .image, .textField, .textView, .searchField, .slider, .switch, .cell, .tab, .segmentedControl, .menuItem]
        if speaker == nil {
            speaker = NSClassFromString("AMDuetSpeak") as? NSObject.Type
            say("    SPEAK \((speaker?.perform(NSSelectorFromString("start"))?.takeUnretainedValue() as? String) ?? "none")")
        }
        var asked = 0
        /// "E" where VoiceOver stops, "-" where it does not, "?" with no answer.
        func stop(_ e: XCUIElementSnapshot) -> String {
            guard dumpAll, asked < 1300 else { return "?" }
            asked += 1
            return (speaker?.perform(NSSelectorFromString("look:"), with: e)?.takeUnretainedValue() as? String) ?? "?"
        }
        func walk(_ e: XCUIElementSnapshot, _ depth: Int, _ inside: Bool = false) {
            if out.count > most { return }
            let v = (e.value as? String) ?? e.placeholderValue.map { "(" + $0 + ")" } ?? ""
            let nameless = e.label.isEmpty && v.isEmpty && speak.contains(e.elementType)
            if !e.label.isEmpty || !e.identifier.isEmpty || !v.isEmpty || nameless {
                let f = e.frame
                if whole || f.intersects(snap.frame) {
                    out.append(String(repeating: " ", count: min(depth, 20)) + "\(inside ? "^ " : dumpAll ? stop(e) + " " : "")\(nameless ? "NO NAME " : "")\(e.elementType.rawValue) '\(e.label.replacingOccurrences(of: "\n", with: " / ").prefix(140))' id=\(e.identifier) v='\(v.prefix(60))'\(e.isSelected ? " selected" : "")\(e.isEnabled ? "" : " disabled") [\(Int(f.minX)),\(Int(f.minY)) \(Int(f.width))x\(Int(f.height))]")
                }
            }
            let holds = inside || ([.button, .link, .cell, .textField, .searchField, .switch, .slider].contains(e.elementType) && !e.label.isEmpty)
            for c in e.children { walk(c, depth + 1, holds) }
        }
        walk(snap, 0)
        let safe = name.replacingOccurrences(of: "[^A-Za-z0-9._-]", with: "-", options: .regularExpression)
        try? out.joined(separator: "\n").write(toFile: dir + "/" + String(format: "%03d-", count) + safe + ".txt", atomically: true, encoding: .utf8)
    }
}
