import XCTest

/// duet/app25, briefs 23 and 24: the app's opening as a reader meets it. The app is ended, its icon on the Home Screen is tapped, and the simulator's
/// own film runs from before the tap until Home stands. In the middle of it a finger, a turn or the Home button, when a step asks for one.
/// A start by the icon gets its switches from .github/duet/start.m, so it asks this machine's copy of the site.
final class DuetOpen {
    private let board = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    var app: XCUIApplication!, duoOpen = false
    private let folder: () -> String, say: (String) -> Void, shot: (String) -> Void, host: (String) -> String, film: (String) -> String, start: ([String]) -> Void
    init(folder: @escaping () -> String, say: @escaping (String) -> Void, shot: @escaping (String) -> Void, host: @escaping (String) -> String, film: @escaping (String) -> String, start: @escaping ([String]) -> Void) {
        self.folder = folder; self.say = say; self.shot = shot; self.host = host; self.film = film; self.start = start
    }
    private func nap(_ t: Double) { if t > 0 { RunLoop.current.run(until: Date().addingTimeInterval(t)) } }   // the loop runs on, so that XCTest hears that the app started or left
    private func num(_ s: [String: Any], _ k: String, _ d: Double) -> Double { (s[k] as? NSNumber)?.doubleValue ?? d }
    private var clock: Double { CACurrentMediaTime() }
    private var ours: XCUIApplication { XCUIApplication(bundleIdentifier: "org.artificial-minds.app") }
    private func at(_ x: Double, _ y: Double) -> XCUICoordinate { board.coordinate(withNormalizedOffset: CGVector(dx: x, dy: y)) }
    private var byTool = false
    private var words = "plain", words2 = "plain"   // the switches of a start by the tool, and by the icon

    private func homeScreen() { XCUIDevice.shared.press(.home); nap(0.9); if ours.state == .runningForeground { board.activate(); nap(1.2) } }
    private func there() -> XCUIElement? {
        // The App Library has the same icon a second time, off the screen.
        let all = board.icons.matching(NSPredicate(format: "label == 'Artificial Minds'")).allElementsBoundByIndex, w = board.frame; var said: [String] = []
        for i in all.prefix(6) where i.exists {
            let f = i.frame, hit = i.isHittable; said.append("\(Int(f.minX)),\(Int(f.minY))\(hit ? "" : " not hittable")")
            if hit, f.minX >= 0, f.minY >= 0, f.maxX <= max(w.width, duoOpen ? w.height : 0) + 1 { return i }
        }
        looked.append(said.isEmpty ? "none" : said.joined(separator: " and ")); return nil
    }
    private var looked: [String] = []
    private func icon() -> XCUIElement? {
        looked = []
        if let i = there() { return i }
        homeScreen(); if let i = there() { return i }
        homeScreen()
        if ProcessInfo.processInfo.environment["DUET_KEY"] == "duo" { for _ in 0..<5 { if let i = there() { return i }; at(0.15, 0.7).press(forDuration: 0.05, thenDragTo: at(0.85, 0.7)); nap(1.3) } }   // it stays on the page it was on
        for _ in 0..<5 { if let i = there() { return i }; at(0.9, 0.7).press(forDuration: 0.05, thenDragTo: at(0.1, 0.7)); nap(1.5) }
        return nil
    }
    private func end() { if ours.state != .notRunning { ours.terminate(); nap(0.5) } }
    /// What stands on the screen of the app, in a few words.
    private func state() -> String {
        let a = ours; guard a.state == .runningForeground else { return "NOT IN FRONT \(a.state.rawValue)" }
        let bar = a.buttons["bar-title"].firstMatch, home = bar.exists
        var t = home ? "Home's bar [\(Int(bar.frame.minX)),\(Int(bar.frame.minY)) \(Int(bar.frame.width))x\(Int(bar.frame.height))]\(bar.isHittable ? "" : " NOT HITTABLE")" : "NO BAR"
        if a.buttons["open-card-read"].firstMatch.exists { t += ", a card open" }
        if a.buttons["reader-home"].firstMatch.exists { t += ", an article" }
        return t
    }

    /// Ends the app, films, taps the icon. Returns the moment of the tap.
    private func begin(_ name: String, filmed: Bool = true) -> Double? {
        end(); guard let i = icon() else { if !byTool { shot(name + "-noicon") }; homeScreen(); if byTool { nap(0.5); _ = film(name); nap(0.5); let t = clock; _ = host("startnow \(words)"); return t }; return nil }
        nap(0.5); let got = filmed ? film(name) : "ok"; nap(0.5)
        if !got.hasPrefix("ok") { say("      \(name): NO FILM \(got)") }
        let t = clock
        if byTool { _ = host("startnow \(words)") } else { i.tap() }
        return t
    }
    private func wait(_ t0: Double, _ t: Double) { nap(t - (clock - t0)) }

    // MARK: brief 24
    private struct Thing { var id: String, label: String, f: CGRect, kind: XCUIElement.ElementType, on: Bool }
    private func things() -> [Thing] {
        guard let snap = try? ours.snapshot() else { return [] }
        var o: [Thing] = []
        func go(_ e: XCUIElementSnapshot) { if !e.identifier.isEmpty || !e.label.isEmpty { o.append(Thing(id: e.identifier, label: e.label, f: e.frame, kind: e.elementType, on: e.isSelected)) }; e.children.forEach(go) }
        go(snap); return o
    }
    private var own = false   // my own finger, that keeps an exact time between two touches and reaches the open Duo
    private func finger(_ touches: [(Double, Double, Double)]) {
        let all = touches.map { [[$0.0, $0.1, $0.2], [$0.0 + 0.05, $0.1, $0.2]] }
        _ = (NSClassFromString("AMDuetFinger") as? NSObject.Type)?.perform(NSSelectorFromString("again:"), with: all as NSArray)
    }
    private func glass(_ n: Int) { _ = (NSClassFromString("AMDuetFinger") as? NSObject.Type)?.perform(NSSelectorFromString("glass:"), with: NSNumber(value: n)) }
    /// On Home at rest: does my finger choose Latest?
    private func learn(_ t: [Thing]) -> String {
        guard let l = t.first(where: { $0.label == "Latest" && $0.kind == .button && $0.f.width > 10 }) else { return "no tab to learn by" }
        var said: [String] = []
        let ids: [Int] = [-1] + XCUIScreen.screens.compactMap { ($0 as NSObject).responds(to: NSSelectorFromString("displayID")) ? (($0 as NSObject).value(forKey: "displayID") as? NSNumber)?.intValue : nil }
        for g in ids {
            glass(g); finger([(0, Double(l.f.midX), Double(l.f.midY))]); nap(1.3)
            if ours.buttons["Latest"].firstMatch.isSelected { own = true; ours.buttons["Home"].firstMatch.tap(); nap(1); return "my own finger, screen \(g)" }
            said.append("\(g) no")
        }
        glass(-1); own = false; return "XCTest's finger, mine did not choose Latest: " + said.joined(separator: ", ")
    }
    private func box(_ f: CGRect) -> String { "[\(Int(f.minX)),\(Int(f.minY)) \(Int(f.width))x\(Int(f.height))]" }
    /// What is open now, in a few words.
    private func open(_ t: [Thing]) -> String {
        guard ours.state == .runningForeground else { return "NOT IN FRONT \(ours.state.rawValue)" }
        func has(_ id: String) -> Bool { t.contains { $0.id == id } }
        var o: [String] = []
        if has("reader-home") { o.append("AN ESSAY OR PAGE") }
        if has("open-card-read") { o.append("A CARD OPEN") }
        if t.contains(where: { [.textField, .searchField].contains($0.kind) }) { o.append("SEARCH OPEN") }
        let tab = t.first { $0.on && ["Home", "Latest", "Gallery", "Experiments"].contains($0.label) }?.label ?? "none"
        if tab != "Home" { o.append("TAB \(tab)") }
        if !has("bar-title") { o.append("no Home bar") }
        return o.isEmpty ? "Home, nothing open" : o.joined(separator: ", ")
    }
    private func trace(_ t: [Thing]) -> String { t.first { $0.id == "app-trace-opening" }.map { String($0.label.prefix(70)) } ?? "" }
    private func keys(_ codes: [NSNumber], _ gap: Double) {
        _ = (NSClassFromString("AMDuetKeys") as? NSObject.Type)?.perform(NSSelectorFromString("press:gap:"), with: codes as NSArray, with: NSNumber(value: gap))
    }
    private func touch(_ s: [String: Any], _ name: String, _ secs: Double) -> String {
        let times = (s["times"] as? [NSNumber] ?? [3.6]).map(\.doubleValue), n = Int(num(s, "n", Double(times.count))), how = s["how"] as? String ?? "one", gap = num(s, "gap", 0.33)
        let codes = s["codes"] as? [NSNumber] ?? [227, 9], lift = s["lift"] as? NSNumber, filmed = (s["film"] as? Bool) ?? true
        if how == "keys" { homeScreen(); keys([225], 0.05); nap(0.3) }   // the keyboard takes a second to be there: one Shift, on the Home Screen
        // Home at rest, for the places of things
        guard begin("x", filmed: false) != nil else { return "NO ICON" }
        nap(7); var t = things(); let size = ours.frame.size, wide = Double(size.width), high = Double(size.height); var said = "window \(Int(size.width))x\(Int(size.height))"
        if how == "two" || duoOpen || (s["own"] as? Bool) ?? false { said += ", " + learn(t); t = things() }
        var p = CGPoint(x: num(s, "x", 0.5) * wide, y: num(s, "y", 0.5) * high)
        if let a = s["aim"] as? String {
            guard let e = t.first(where: { ($0.id == a || $0.label == a) && $0.f.width > 10 && $0.f.minY < size.height }) else { return said + ", \(a) IS NOT THERE" }
            p = CGPoint(x: e.f.midX, y: e.f.midY); said += ", \(a) \(box(e.f))"
        }
        let px = Double(p.x), py = Double(p.y), first = (s["first"] as? [NSNumber])?.map(\.doubleValue), qx = first.map { $0[0] * wide } ?? px, qy = first.map { $0[1] * high } ?? py   // the first of two touches can have a place of its own
        let under = t.filter { $0.f.contains(p) && [.button, .link, .cell].contains($0.kind) }.map { "\($0.id.isEmpty ? String($0.label.prefix(30)) : $0.id) \(box($0.f))" }
        said += ", finger at \(Int(p.x)),\(Int(p.y)), under it on Home: " + (under.isEmpty ? "nothing to press" : under.joined(separator: " and "))
        let rest = open(t); say("      " + said + "; " + rest); shot(name + "-rest")
        var d = times[0], counts: [String: Int] = [:]
        for k in 1...max(1, n) {
            let id = "op-\(name)-\(k < 10 ? "0" : "")\(k)"; if lift == nil { d = times[(k - 1) % times.count] }
            guard let t0 = begin(id, filmed: filmed) else { return "NO ICON after \(k - 1)" }
            wait(t0, d); let a = clock - t0
            switch how {
            case "thing", "thingtwo":   // the open Duo: XCTest finds the thing itself under the white and taps its middle
                let a = s["aim"] as? String ?? "", e = ours.buttons[a].firstMatch, m = e.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)), g = clock
                m.tap(); let one = clock - g
                if how == "thingtwo" { m.tap(); say(String(format: "      the first tap took %.2f s, both %.2f s", one, clock - g)) }
            case "two" where (s["apart"] as? Bool) ?? false:   // each touch an event of its own
                let h = NSClassFromString("AMDuetFinger") as? NSObject.Type, go = clock
                _ = h?.perform(NSSelectorFromString("fingers:side:"), with: [[[0.0, qx, qy], [0.05, qx, qy]]] as NSArray, with: NSNumber(value: 1))
                nap(gap - (clock - go)); let second = clock - go
                _ = h?.perform(NSSelectorFromString("fingers:side:"), with: [[[0.0, px, py], [0.05, px, py]]] as NSArray, with: NSNumber(value: 1)); say(String(format: "      the second was sent %.2f s after the first", second))
            case "two": if own { finger([(0, qx, qy), (gap, px, py)]) } else { at(px / wide, py / high).tap(); at(px / wide, py / high).tap() }
            case "keys": keys(codes, gap)
            default: if own { finger([(0, px, py)]) } else { at(px / wide, py / high).tap() }
            }
            let b = clock - t0; wait(t0, max(secs, b + 2.5))
            t = things(); let st = open(t), tr = trace(t); shot("\(name)-\(k)-end")
            var more = ""
            if how == "keys", (s["again"] as? Bool) ?? true {   // and once more where Home stands
                keys(codes, gap); nap(2); let u = open(things()); more = "; the same keys again: " + u; shot("\(name)-\(k)-again"); counts["again " + u, default: 0] += 1
            }
            counts[st, default: 0] += 1
            say("      \(how) \(k) at \(String(format: "%.2f s (%.2f to %.2f)", d, a, b)): \(st); \(tr)\(more)")
            if let want = lift?.doubleValue {   // the next one nearer to the moment that is asked for
                if let r = tr.range(of: #"at -?\d+"#, options: .regularExpression), let x = Double(tr[r].dropFirst(3)) { let ms = x < 0 ? 2000 + x : x; d += tr.contains("ended done") ? -0.3 : max(-0.6, min(0.6, (want - ms) / 1000)) * 0.8 } else { d -= 0.2 }
            }
            if filmed { XCUIDevice.shared.press(.home); nap(0.4); _ = host("cut") }   // the film gets its last picture only when the screen changes once more
            if words2 == "plain", st != rest { ours.activate(); nap(1.5) }
            if ours.state == .runningForeground {   // back to a plain Home, for the next start
                if ours.buttons["reader-home"].firstMatch.exists { ours.buttons["reader-home"].firstMatch.tap(); nap(1.5) }
                if ours.buttons["open-card-read"].firstMatch.exists { ours.buttons["bar-title"].firstMatch.tap(); nap(1.5) }
                if st.contains("TAB "), ours.buttons["Home"].firstMatch.exists { ours.buttons["Home"].firstMatch.tap(); nap(1) }
            }
        }
        return "\(n) times: " + counts.sorted { $0.value > $1.value }.map { "\($0.value) x \($0.key)" }.joined(separator: " | ") + "; \(host("started"))"
    }

    func perform(_ verb: String, _ s: [String: Any], _ name: String) -> String {
        let n = Int(num(s, "n", 5)), secs = num(s, "secs", 6.5)
        switch verb {
        case "o-ready":   // the switches for a start by the icon; whether they arrive; where the icon is
            words = s["tool"] as? String ?? "plain"
            let sw = host("switches " + (s["switches"] as? String ?? "plain")), inj = host("inject on")
            byTool = !inj.hasPrefix("ok"); end()
            let i = icon(); shot(name); var t = "switches \(sw), injection \(inj), displays \(host("displays")), icon \(i.map { "\($0.frame)" } ?? "ON NO PAGE, seen: \(looked.joined(separator: " | "))")"
            if !byTool, let i {
                let was = host("started"); i.tap(); nap(5); let now = host("started")
                if now == was || !now.contains("switches in") || ours.state != .runningForeground { byTool = true; t += ", THE ICON DID NOT DO IT (\(now), state \(ours.state.rawValue))" } else { t += ", the icon starts it: \(now)" }
                end()
            }
            return t + (byTool ? ", from now on by the system's own tool" : "")
        case "o-switches": words = s["tool"] as? String ?? "plain"; words2 = s["to"] as? String ?? "plain"; return host("switches " + words2)
        case "o-tool": byTool = (s["on"] as? Bool) ?? true; return "by the \(byTool ? "tool" : "icon")"
        case "o-go":      // n cold starts, with nothing done in them
            var bad = 0
            for k in 1...n {
                let id = "op-\(name)-\(k < 10 ? "0" : "")\(k)"
                guard let t = begin(id) else { return "NO ICON after \(k - 1)" }
                let back = clock - t; wait(t, secs); let st = state(); if k <= 2 || !st.hasPrefix("Home's bar") { shot("\(name)-\(k)-end") }
                XCUIDevice.shared.press(.home); nap(0.4); _ = host("cut")   // the film gets its last picture only when the screen changes once more
                 if !st.hasPrefix("Home's bar") || st.contains(",") && st.contains("open") { bad += 1 }
                say("      start \(k): the tap took \(String(format: "%.2f", back)) s, at the end \(st)")
            }
            return "\(n) starts, \(bad) not on Home; \(host("started"))"
        case "o-mid":     // a finger, a turn or a way out in the middle, each at its own second after the tap on the icon
            let times = (s["times"] as? [NSNumber] ?? [1.0, 2.0, 3.0]).map(\.doubleValue), how = s["how"] as? String ?? "tap", away = num(s, "away", 1.5)
            for (k, d) in times.enumerated() {
                let id = "op-\(name)-\(k + 1 < 10 ? "0" : "")\(k + 1)"
                guard let t = begin(id) else { return "NO ICON after \(k)" }
                wait(t, d); let a = clock - t; var note = ""
                switch how {
                case "tap": at(num(s, "x", 0.5), num(s, "y", 0.47)).tap()
                case "swipe": at(0.5, 0.7).press(forDuration: 0.01, thenDragTo: at(0.5, 0.3), withVelocity: 1800, thenHoldForDuration: 0)
                case "turn": XCUIDevice.shared.orientation = k % 2 == 0 ? .landscapeLeft : .landscapeRight
                case "turnback": XCUIDevice.shared.orientation = .landscapeLeft; nap(0.7); XCUIDevice.shared.orientation = .portrait
                case "fold": (NSClassFromString("AMDuetPose") as? NSObject.Type)?.perform(NSSelectorFromString("pose:"), with: NSNumber(value: num(s, "to", 180)))
                case "leave":
                    XCUIDevice.shared.press(.home); nap(away); if ours.state == .runningForeground { note = "STILL IN FRONT after the button, "; board.activate(); nap(1) }
                    if byTool { _ = host("resume") } else if let i = there() { i.tap() } else { _ = host("resume"); note += "back by the tool, " }
                default: break
                }
                let b = clock - t; wait(t, max(secs, b + 2.5)); _ = host("cut")
                var st = state(); shot("\(name)-\(k + 1)-end")
                if how == "turn" { XCUIDevice.shared.orientation = .portrait; nap(1.6); st += "; upright again: " + state(); shot("\(name)-\(k + 1)-up") }
                if ours.buttons["reader-home"].firstMatch.exists { ours.buttons["reader-home"].firstMatch.tap(); nap(1.5); st += "; its logo leads to \(state())" }   // else the next start comes back here, with no opening
                if (s["use"] as? Bool) ?? true {   // is Home of use: a tab answers at once
                    let l = ours.buttons["Latest"].firstMatch, h = ours.buttons["Home"].firstMatch
                    if l.exists, l.isHittable { l.tap(); nap(0.8); let on = l.isSelected; if h.exists { h.tap(); nap(0.8) }; st += on ? "; the tabs answer" : "; LATEST WAS NOT CHOSEN" } else { st += "; no tab to tap" }
                }
                say("      \(how) \(k + 1) at \(d) s (\(String(format: "%.2f to %.2f", a, b))): \(note)\(st)")
            }
            return "\(times.count) times; \(host("started"))"
        case "o-touch":   // brief 24: one finger, two quick ones, or keys, in the middle of a start; then what stands there, and what lay under the finger
            return touch(s, name, secs)
        case "o-tree":    // what VoiceOver could find while the opening plays
            guard let t = begin("op-\(name)") else { return "NO ICON" }
            var out: [String] = []
            for d in (s["times"] as? [NSNumber] ?? [1.0, 3.0, 6.5]).map(\.doubleValue) {
                wait(t, d); let a = clock - t; var k: [String] = []; shot("\(name)-at-\(Int(d * 10))")
                if let snap = try? ours.snapshot() { func go(_ e: XCUIElementSnapshot) { if !e.label.isEmpty || !e.identifier.isEmpty { k.append("\(e.elementType.rawValue) \(e.identifier) '\(e.label.prefix(40))'") }; e.children.forEach(go) }; go(snap) }
                out.append(String(format: "%.1f to %.1f s: %d things: ", a, clock - t, k.count) + k.prefix(14).joined(separator: "; "))
            }
            _ = host("cut"); for o in out { say("      " + o) }
            return "looked"
        case "o-look":    // pictures of the screen itself as fast as the test can take them, beside the film
            guard let t = begin("op-\(name)") else { return "NO ICON" }
            var when: [String] = []
            while clock - t < num(s, "secs", 3) { when.append(String(format: "%.2f", clock - t)); shot("\(name)-\(when.count < 10 ? "0" : "")\(when.count)") }
            wait(t, 6.5); _ = host("cut"); return "pictures at " + when.joined(separator: " ")
        case "o-link":    // the app is ended and started for an address
            for (k, u) in (s["urls"] as? [String] ?? []).enumerated() {
                guard let url = URL(string: u), u.hasPrefix("https://artificial-minds.org/"), !u.contains("about") else { return "REFUSED" }
                let id = "op-\(name)-0\(k + 1)"; end(); homeScreen(); nap(0.4); _ = film(id); nap(0.4); let t = clock
                let a = ours; a.launchArguments = app.launchArguments; a.open(url); let b = clock - t; wait(t, secs); _ = host("cut"); shot("\(name)-\(k + 1)-end")
                say("      link \(k + 1), came back after \(String(format: "%.2f", b)) s: \(state())")
            }
            return "done"
        case "o-films":   // which name of a screen the simulator's own film takes (the Duo has two), the app started in front of it
            for to in (s["names"] as? [String] ?? ["internal", "external", "0", "1", "3", "primary", "lcd"]) {
                end(); _ = host("display \(to)"); let got = film("op-\(name)-\(to)"); if got.hasPrefix("ok") { _ = there().map { $0.tap() }; nap(3); XCUIDevice.shared.press(.home); nap(1) }
                let c = host("cut"); say("      screen \(to): \(got), cut \(c)")
            }
            _ = host("display \(s["then"] as? String ?? "any")"); return "tried; screens of the test \(XCUIScreen.screens.count)"
        case "o-quick":   // where no film can be taken: quick pictures of the lit screen, from the tap until Home stands
            var bad = 0; let dir = folder(), q = DispatchQueue(label: "duet.quick", qos: .userInitiated, attributes: .concurrent)
            let times = (s["times"] as? [NSNumber])?.map(\.doubleValue), how = s["how"] as? String ?? "none"
            for k in 1...(times?.count ?? n) {
                guard let t = begin("op-\(name)-\(k)", filmed: false) else { return "NO ICON after \(k - 1)" }
                var c = 0, done = times == nil, last = 0.0, gap = 0.0
                while clock - t < secs {
                    if !done, let d = times?[k - 1], clock - t >= d {
                        done = true
                        switch how {
                        case "tap": at(num(s, "x", 0.5), num(s, "y", 0.47)).tap()
                        case "turn": XCUIDevice.shared.orientation = k % 2 == 0 ? .landscapeLeft : .landscapeRight
                        case "fold": (NSClassFromString("AMDuetPose") as? NSObject.Type)?.perform(NSSelectorFromString("pose:"), with: NSNumber(value: num(s, "to", 180)))
                        case "leave": homeScreen(); nap(1); there()?.tap()
                        default: break
                        }
                    }
                    let now = clock - t; if c > 0 { gap = max(gap, now - last) }; last = now; c += 1
                    let img = XCUIScreen.main.screenshot().image, f = "\(dir)/q-\(name)-\(k < 10 ? "0" : "")\(k)-\(String(format: "%05d", Int(now * 1000))).jpg"
                    q.async {
                        let z = CGSize(width: img.size.width / img.size.height * 300, height: 300), r = UIGraphicsImageRendererFormat(); r.scale = 1; r.opaque = true
                        try? UIGraphicsImageRenderer(size: z, format: r).image { _ in img.draw(in: CGRect(origin: .zero, size: z)) }.jpegData(compressionQuality: 0.55)?.write(to: URL(fileURLWithPath: f))
                    }
                }
                q.sync(flags: .barrier) {}
                let st = state(); if k <= 2 || !st.hasPrefix("Home's bar") || times != nil { shot("\(name)-\(k)-end") }
                if how == "turn" { XCUIDevice.shared.orientation = .portrait; nap(1.6) }; if how == "fold" { (NSClassFromString("AMDuetPose") as? NSObject.Type)?.perform(NSSelectorFromString("pose:"), with: NSNumber(value: num(s, "back", 0))); nap(3) }
                if ours.buttons["reader-home"].firstMatch.exists { ours.buttons["reader-home"].firstMatch.tap(); nap(1.5) }
                if !st.hasPrefix("Home's bar") || st.contains("NOT HITTABLE") { bad += 1 }
                let what: String = times == nil ? "" : " \(how) at \(times![k - 1]) s", hole = String(format: "%.2f", gap)
                say("      start \(k)\(what): \(c) pictures, the longest gap \(hole) s, at the end \(st)")
            }
            return "\(times?.count ?? n) starts, \(bad) not on Home; \(host("started"))"
        case "o-kill":    // the app ends while its page still glides: at once in front, or after the Home button
            let t = clock, how = s["how"] as? String ?? "front"; var a = 0.0
            if how == "home" { XCUIDevice.shared.press(.home); a = clock - t; nap(num(s, "rest", 0.4)) }
            let was = ours.state.rawValue, e = host("end app"), b = clock - t; nap(0.8)
            return String(format: "\(how), the button took %.2f s, ended by %.2f s, ", a, b) + "state before \(was), \(e), after \(ours.state.rawValue)"
        case "o-front":   // brings the app that runs to the front again, as it is
            ours.activate(); nap(num(s, "settle", 1.5)); return "in front: state \(ours.state.rawValue), \(state())"
        case "o-two":     // the Home button twice: the App Switcher of a phone with a button; then the card is thrown up
            let t = clock, said = (NSClassFromString("AMDuetButton") as? NSObject.Type)?.perform(NSSelectorFromString("twice"))?.takeUnretainedValue() as? String ?? "no button"
            let a = clock - t; nap(num(s, "rest", 0.7)); if (s["see"] as? Bool) ?? true { shot(name + "-cards") }
            at(0.5, 0.5).press(forDuration: 0.01, thenDragTo: at(0.5, 0.02), withVelocity: 3000, thenHoldForDuration: 0); let b = clock - t; nap(1.2)
            let st = ours.state.rawValue; shot(name + "-gone"); homeScreen()
            return String(format: "button %@ in %.2f s, card thrown by %.2f s, ", said, a, b) + "the app's state after it \(st)\(st == 1 ? "" : " STILL THERE")"
        default: return "UNKNOWN VERB"
        }
    }
}
