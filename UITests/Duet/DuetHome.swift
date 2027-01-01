import XCTest

/// duet/app23, brief 23, job 1: Home's list under a finger. The unchanged app is started with a small library beside it (.github/duet/probe.m) that
/// writes down where each list stands at each picture of the screen, and when a finger comes down. Here the fingers are sent, and the lines are read.
final class DuetHome {
    struct S { var t = 0.0, id = 0, y = 0.0, h = 0.0, bh = 0.0, top = 0.0, bot = 0.0, w = 0.0, flags = "", on = false, cls = "", x = 0.0 }
    var app: XCUIApplication!, duoOpen = false, dir = "", start: ([String]) -> Void = { _ in }
    private let root: String, say: (String) -> Void, shot: (String) -> Void, host: (String) -> String
    private var from: UInt64 = 0, half = "", all: [S] = [], now: [Int: S] = [:], touches: [(t: Double, phase: Int, x: Double, y: Double)] = [], gaps: [(Double, Double)] = [], wide = 0.0, high = 0.0
    private var raw = false, side = 0, low = CGPoint.zero, more: [CGPoint] = [], logo = CGPoint.zero, tab = CGPoint.zero, foot = 0.0, closed = 0.0
    init(root: String, say: @escaping (String) -> Void, shot: @escaping (String) -> Void, host: @escaping (String) -> String) { self.root = root; self.say = say; self.shot = shot; self.host = host }
    private func nap(_ t: Double) { if t > 0 { Thread.sleep(forTimeInterval: t) } }
    private func num(_ s: [String: Any], _ k: String, _ d: Double) -> Double { (s[k] as? NSNumber)?.doubleValue ?? d }

    // MARK: what the probe wrote
    private func read() {
        guard let f = FileHandle(forReadingAtPath: root + "/probe.txt") else { return }
        defer { try? f.close() }
        try? f.seek(toOffset: from); guard let d = try? f.readToEnd(), !d.isEmpty else { return }
        from += UInt64(d.count)
        var rows = (half + (String(data: d, encoding: .utf8) ?? "")).components(separatedBy: "\n"); half = rows.removeLast()
        for r in rows {
            let p = r.split(separator: " "); guard p.count > 1, let t = Double(p[1]) else { continue }
            func n(_ i: Int) -> Double { i < p.count ? Double(p[i]) ?? 0 : 0 }
            switch p[0] {
            case "N": now = [:]
            case "S": guard p.count > 11 else { continue }
                let s = S(t: t, id: Int(n(2)), y: n(3), h: n(4), bh: n(5), top: n(6), bot: n(7), w: n(8), flags: String(p[9]), on: p[10] == "1", cls: String(p[11]), x: n(12)); all.append(s); now[s.id] = s
            case "E": touches.append((t, Int(n(2)), n(3), n(4)))
            case "G": gaps.append((t, n(2)))
            case "B": wide = n(2); high = n(3)
            default: break
            }
        }
    }
    /// Home's list as it stands: on a wide screen the narrow one at the left, otherwise the longest.
    private func list() -> S? {
        let c = now.values.filter { $0.on && !$0.cls.contains("WK") && !$0.cls.contains("WebView") && $0.bh > 200 && $0.w >= 280 && $0.h > 300 }
        if wide >= 600, middle > 0, let l = c.filter({ $0.x <= middle && $0.x + $0.w >= middle && $0.w < 560 }).max(by: { $0.id < $1.id }) { return l }   // the newest: one that is gone says nothing any more
        return wide >= 600 ? c.min { $0.w < $1.w } : c.max { $0.h == $1.h ? $0.id < $1.id : $0.h < $1.h }
    }
    private var clock: Double { CACurrentMediaTime() }
    /// Waits until the list has not moved for `quiet` seconds.
    @discardableResult private func still(_ quiet: Double = 0.4, most: Double = 5) -> S? {
        let end = clock + most
        while clock < end { read(); if let l = list(), clock - l.t > quiet, !l.flags.contains("t") { return l }; nap(0.03) }
        return list()
    }

    // MARK: fingers
    /// Way 0: points of the window as they are. 1 and 2: the window lies on its side, and the event speaks of the device held upright.
    private func hand(_ paths: [[[Double]]], _ s: Int? = nil) {
        guard let h = NSClassFromString("AMDuetFinger") as? NSObject.Type else { return }
        let way = s ?? side, sent = paths.map { $0.map { q in way == 0 ? q : way == 1 ? [q[0], high - q[2], q[1]] : [q[0], q[2], wide - q[1]] } }
        _ = h.perform(NSSelectorFromString("fingers:side:"), with: sent as NSArray, with: NSNumber(value: 1))
    }
    /// One finger that comes down again and again, at exact seconds.
    private func again(_ touches: [[[Double]]]) {
        guard let h = NSClassFromString("AMDuetFinger") as? NSObject.Type else { return }
        let sent = touches.map { $0.map { q in side == 0 ? q : side == 1 ? [q[0], high - q[2], q[1]] : [q[0], q[2], wide - q[1]] } }
        _ = h.perform(NSSelectorFromString("again:"), with: sent as NSArray)
    }
    private func glass(_ n: Int) { (NSClassFromString("AMDuetFinger") as? NSObject.Type)?.perform(NSSelectorFromString("glass:"), with: NSNumber(value: n)) }
    private func at(_ p: CGPoint) -> XCUICoordinate {
        if duoOpen { let e = app.scrollViews.firstMatch, f = e.frame; return e.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: p.x - f.minX, dy: p.y - f.minY)) }
        let f = app.frame; return app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: p.x - f.minX, dy: p.y - f.minY))
    }
    private func tap(_ p: CGPoint) { if raw { hand([[[0, p.x, p.y], [0.05, p.x, p.y]]]) } else { at(p).tap() } }
    /// Two taps, the second `d` seconds after the first lifted; then, when asked, a third finger that rests on the list.
    private func taps(_ a: CGPoint, _ b: CGPoint, _ d: Double, third: (CGPoint, Double, Double)? = nil) {
        if raw {
            // At once: both fingers in one event, where XCTest leaves out the time between them, so the second comes 2 ms after the first lifted.
            // Later: an event each. A second event that is sent within about 0.2 s of the first is dropped by XCTest, so nothing between is asked for.
            let t = clock
            if d < 0.25 { hand([[[0, a.x, a.y], [0.05, a.x, a.y]], [[0.15, b.x, b.y], [0.2, b.x, b.y]]]); nap(0.1) }
            else { hand([[[0, a.x, a.y], [0.05, a.x, a.y]]]); nap(0.05 + d - (clock - t)); hand([[[0, b.x, b.y], [0.05, b.x, b.y]]]); nap(0.1 + d - (clock - t)) }
            if let c = third { let z = clock; nap(max(0.25, c.1) - (clock - z)); hand([[[0, c.0.x, c.0.y], [c.2, c.0.x, c.0.y]]]); nap(c.2) }
        } else { let t = clock; at(a).tap(); nap(d - (clock - t) + 0.15); at(b).tap(); if let c = third { at(c.0).press(forDuration: c.2) } }
    }
    private func slide(_ x: Double, _ y1: Double, _ y2: Double, _ secs: Double, hold: Double = 0) {
        if raw {
            let n = max(4, Int(secs / 0.016)); var p: [[Double]] = [[0, x, y1]]
            for i in 1...n { let k = Double(i) / Double(n); p.append([secs * k, x, y1 + (y2 - y1) * k]) }
            if hold > 0 { p.append([secs + hold, x, y2]) }
            hand([p]); nap(secs + hold + 0.03)
        } else { at(CGPoint(x: x, y: y1)).press(forDuration: 0.02, thenDragTo: at(CGPoint(x: x, y: y2)), withVelocity: XCUIGestureVelocity(rawValue: abs(y2 - y1) / secs), thenHoldForDuration: hold) }
    }
    private var middle = 0.0
    private var column: Double { middle > 0 ? middle : wide >= 600 ? 16 + (list()?.w ?? 300) * 0.4 : wide * 0.5 }
    /// Which way a finger of my own has to be sent, so that it comes down where it should.
    private func learn() -> String {
        let p = CGPoint(x: column + 20, y: high * 0.55); var said: [String] = []; raw = true
        let glasses: [Int] = [-1] + (duoOpen ? XCUIScreen.screens.compactMap { ($0 as NSObject).responds(to: NSSelectorFromString("displayID")) ? (($0 as NSObject).value(forKey: "displayID") as? NSNumber)?.intValue : nil } : [])
        for g in glasses { glass(g)
            for s in [0, 1, 2] {
                read(); let n = touches.count
                hand([[[0, p.x, p.y], [0.08, p.x, p.y + 14], [0.16, p.x, p.y + 30]]], s); nap(0.55); read()
                guard touches.count > n else { said.append("\(g)/\(s): none"); continue }
                let q = touches[n]; said.append("\(g)/\(s): \(Int(q.x)),\(Int(q.y))")
                if abs(q.x - p.x) < 6, abs(q.y - p.y) < 6 { side = s; return "own finger, way \(g)/\(s)" }
            } }
        glass(-1); raw = false
        return "XCTest's finger, since mine for \(Int(p.x)),\(Int(p.y)) came down at " + said.joined(separator: " ")
    }

    // MARK: places
    private struct Thing { var id: String, label: String, f: CGRect, kind: XCUIElement.ElementType, chosen: Bool }
    private func things() -> [Thing] {
        guard let snap = try? app.snapshot() else { return [] }
        var o: [Thing] = []
        func go(_ e: XCUIElementSnapshot) { if !e.identifier.isEmpty || ([.button, .cell].contains(e.elementType) && !e.label.isEmpty) { o.append(Thing(id: e.identifier, label: e.label, f: e.frame, kind: e.elementType, chosen: e.isSelected)) }; e.children.forEach(go) }
        go(snap); return o
    }
    private func box(_ f: CGRect) -> String { "[\(Int(f.minX)),\(Int(f.minY)) \(Int(f.width))x\(Int(f.height))]" }
    private func places(_ t: [Thing]) -> String {
        if let l = t.first(where: { $0.id == "bar-title" }) { logo = CGPoint(x: l.f.midX, y: l.f.midY) }
        if let b = t.first(where: { $0.id == "band-1" }) { middle = Double(b.f.midX) }
        if let h = t.first(where: { $0.label == "Home" && [.button, .cell].contains($0.kind) && $0.id != "bar-title" && $0.id != "reader-home" && $0.f.width > 10 }) { tab = CGPoint(x: h.f.midX, y: h.f.midY) }
        return "logo \(Int(logo.x)),\(Int(logo.y)) Home tab \(Int(tab.x)),\(Int(tab.y))"
    }
    private func toFoot() -> S? {
        for _ in 0..<6 {
            guard let l = still(0.12) else { break }
            if l.y >= l.h + l.bot - l.bh - 1.5 { return l }
            slide(column, high * 0.78, high * 0.24, 0.12)
        }
        return still(0.2)
    }
    /// Every card closed and the list at its top, by the logo.
    private func toTop() { for _ in 0..<3 { guard let l = still(0.2) else { return }; if abs(l.y + l.top) < 1, l.h < closed + 60 { return }; tap(logo); nap(0.9) }; still(0.3) }

    // MARK: one movement
    /// What the list did from the end of the last tap on.
    private func judge(since t: Double, id: Int?) -> (ok: Bool, text: String) {
        let mine = all.filter { $0.id == id && $0.t > t - 0.02 }
        guard let l = list() else { return (false, "NO LIST") }
        var was = all.last { $0.id == id && $0.t <= t - 0.02 }?.y ?? mine.first?.y ?? 0, first = 0.0, last = 0.0, back = 0.0, falls = false, stops = 0, peak = was, most = 0.0, at = 0.0
        let begin = was
        for s in mine { let d = s.y - was; if abs(d) < 0.3 { was = s.y; continue }
            if first == 0 { first = s.t } else if s.t - at > 0.1 { stops += 1 }
            if d < 0 { falls = true; most = max(most, -d) } else if falls, d > 1 { back += d }
            peak = max(peak, s.y); at = s.t; last = s.t; was = s.y }
        let ok = abs(l.y + l.top) < 1.01, g = gaps.filter { $0.0 > t && $0.0 < last + 0.1 }.map { Int($0.1) }.max() ?? 0
        return (ok, String(format: "from %.0f to %.0f%@%@%@, begins %.2f, lasts %.2f, largest step %.0f, held %d ms", begin + l.top, l.y + l.top, peak > begin + 2 ? String(format: " (over %.0f)", peak + l.top) : "", back > 0 ? String(format: " BACK UP BY %.0f", back) : "", stops > 0 ? " STOPS \(stops)" : "", first == 0 ? -1 : first - t, last - first, most, g))
    }
    private func dump(_ name: String, _ t: Double) {
        let rows = all.filter { $0.t > t - 0.3 }.map { String(format: "%.3f %d y %.1f long %.0f %@", $0.t - t, $0.id, $0.y, $0.h, $0.flags) } + touches.filter { $0.t > t - 3 }.map { String(format: "%.3f finger %d %.0f,%.0f", $0.t - t, $0.phase, $0.x, $0.y) }
        try? rows.joined(separator: "\n").write(toFile: dir + "/moves-" + name + ".txt", atomically: true, encoding: .utf8)
    }
    private func lastTouch() -> Double { touches.last { $0.phase == 3 }?.t ?? clock }

    func perform(_ verb: String, _ s: [String: Any], _ name: String) -> String {
        let n = Int(num(s, "n", 10)), delays = (s["delays"] as? [NSNumber] ?? [0.1, 0.5, 2.0]).map(\.doubleValue), way = s["way"] as? String ?? "logo"
        switch verb {
        case "h-kinds": return ((NSClassFromString("AMDuetFinger") as? NSObject.Type)?.perform(NSSelectorFromString("kinds"))?.takeUnretainedValue() as? String) ?? "none"
        case "h-glass": return "displays " + XCUIScreen.screens.map { ($0 as NSObject).responds(to: NSSelectorFromString("displayID")) ? "\(($0 as NSObject).value(forKey: "displayID") ?? "?")" : "?" }.joined(separator: " ") + ", " + (((NSClassFromString("AMDuetFinger") as? NSObject.Type)?.perform(NSSelectorFromString("signs"))?.takeUnretainedValue() as? String) ?? "")
        case "h-in":    // starts the app, learns the finger, and notes where the logo, the tab and the low cards are
            if (s["start"] as? Bool) ?? true { start(s["args"] as? [String] ?? []); _ = app.buttons["bar-title"].firstMatch.waitForExistence(timeout: 20); nap(1.5) }
            read(); raw = false; closed = 0
            guard list() != nil else { shot(name + "-none"); return "NO LIST among \(now.values.map { "\($0.cls) \(Int($0.w))x\(Int($0.bh)) long \(Int($0.h)) \($0.on)" })" }
            middle = 0; _ = places(things()); let how = learn(); nap(0.8); let top = still(0.5)!; closed = top.h
            let a = things(), words = places(a); shot(name + "-top")
            let cards = a.filter { $0.id.hasPrefix("band-") }.map { "\($0.id)\(box($0.f))" }
            guard let end = toFoot() else { return "NO FOOT" }
            nap(0.4); foot = end.y; let b = things(), words2 = places(b); shot(name + "-foot")
            var seen: [String: CGRect] = [:]; for t in b where t.id.hasPrefix("band-") && t.f.minY > 70 && t.f.maxY < high - (wide >= 700 ? 24 : 84) && t.f.height > 20 { seen[t.id] = t.f }
            let order = seen.sorted { $0.value.minY < $1.value.minY }
            if let z = order.last { low = CGPoint(x: z.value.minX + z.value.width * 0.7, y: z.value.midY) }
            more = order.map { CGPoint(x: $0.value.minX + $0.value.width * 0.7, y: $0.value.midY) }
            tap(logo); let up = still(0.6)
            return "\(how); window \(Int(wide))x\(Int(high)); list \(top.id) \(Int(top.w))x\(Int(top.bh)) long \(Int(top.h)), insets \(top.top) \(top.bot), foot \(Int(foot + top.top)); at the top \(words) \(cards.joined(separator: " ")); at the foot \(words2) \(order.map { $0.key + box($0.value) }.joined(separator: " ")); low card \(low); the logo brought it to \(Int((up?.y ?? 0) + (up?.top ?? 0)))"
        case "h-loop":  // down to the foot, a low card, then the logo or the Home tab
            var bad = 0, opened = 0, odd = 0; let t0 = clock
            for i in 0..<n {
                if clock - t0 > num(s, "secs", 400) { say("      time is up after \(i)"); return "\(i) times, NOT AT ITS TOP \(bad), odd \(odd), the card had opened \(opened)" }
                toTop(); guard let f = toFoot() else { return "NO LIST" }
                let d = delays[i % delays.count], id = f.id, newest = now.keys.max() ?? 0, card = (s["any"] as? Bool ?? false) && !more.isEmpty ? more[i % more.count] : low
                taps(card, way == "tab" ? tab : logo, d); nap(1.0); still(0.75); read()
                let t = lastTouch(), j = judge(since: t, id: id), fresh = now.keys.filter { $0 > newest }.count, grew = wide >= 600 ? fresh > (way == "tab" ? 0 : 1) : all.contains { $0.id == id && $0.t > t - d - 0.3 && $0.h > f.h + 5 }
                opened += grew ? 1 : 0; if !j.ok { bad += 1 }; let o = j.text.contains("BACK") || j.text.contains("STOPS"); if o { odd += 1 }
                let g2 = touches.last { $0.phase == 0 }.map { b in touches.last { $0.phase == 3 && $0.t <= b.t }.map { b.t - $0.t } ?? 0 } ?? 0
                say("      \(way) \(i + 1), \(d) s\(String(format: " (%.2f)", g2)): \(j.ok ? "top" : "NOT AT ITS TOP"), \(j.text)\(grew ? "" : ", card not seen to open")\(abs(f.y - foot) > 2 ? ", began at \(Int(f.y + f.top))" : "")")
                if !j.ok || o || i < delays.count { dump("\(name)-\(i + 1)", t); if !j.ok { shot("\(name)-\(i + 1)-lost") } }
            }
            return "\(n) times, NOT AT ITS TOP \(bad), odd \(odd), the card had opened \(opened)"
        case "h-article":   // the low card, its Read, the page, then the page's logo
            var bad = 0, done = 0
            for i in 0..<n {
                toTop(); guard let f = toFoot() else { return "NO LIST" }
                let card = more.isEmpty ? low : more[i % more.count]
                tap(card); nap(1.3); still(0.3)
                let r = app.buttons["open-card-read"].firstMatch
                guard r.waitForExistence(timeout: 3) else { say("      \(i + 1): no Read"); continue }
                let q = CGPoint(x: r.frame.midX, y: r.frame.midY); tap(q)
                let h = app.buttons["reader-home"].firstMatch
                guard h.waitForExistence(timeout: 8) else { say("      \(i + 1): no page"); shot("\(name)-\(i + 1)-nopage"); continue }
                nap(delays[i % delays.count]); let g = h.frame; read(); let was = list()
                tap(CGPoint(x: g.midX, y: g.midY)); nap(1.2)
                if h.exists { nap(0.8) }
                still(0.75); read(); done += 1
                let t = lastTouch(), l = list(), ok = l.map { abs($0.y + $0.top) < 1.01 } ?? false
                if !ok { bad += 1; shot("\(name)-\(i + 1)-lost") }
                let there = h.exists, moves = judge(since: t, id: l?.id)
                say("      page \(i + 1), \(delays[i % delays.count]) s: \(ok ? "top" : "NOT AT ITS TOP"), was \(was.map { "\($0.on ? "on" : "off") \(Int($0.y + $0.top))" } ?? "no list") foot \(Int(f.y)), \(moves.text)\(there ? ", THE PAGE IS STILL THERE" : "")")
                if there { tap(CGPoint(x: h.frame.midX, y: h.frame.midY)); nap(1.5) }
                if !ok || i < 2 { dump("\(name)-\(i + 1)", t) }
            }
            return "\(done) pages left by the logo, NOT AT ITS TOP \(bad)"
        case "h-finger":    // a finger that rests on the list while it goes to its top, or a second scroll there
            var out: [String] = []
            for i in 0..<n {
                toTop(); guard let f = toFoot() else { return "NO LIST" }
                let g = 0.27 + 0.08 * Double(i % 4), c = CGPoint(x: column, y: high * 0.5)
                if (s["drag"] as? Bool) ?? false, raw {
                    let y = high * 0.6, up = (0...12).map { [Double($0) * 0.016, column, y - Double($0) * 10] }
                    taps(low, logo, 0.5); nap(g); hand([up]); nap(0.6)
                } else { taps(low, way == "tab" ? tab : logo, 0.5, third: (c, g, 0.8)) }
                still(0.8); read()
                let down = touches.last { $0.phase == 0 }?.t ?? 0, lift = touches.last { $0.phase == 3 || $0.phase == 4 }?.t ?? 0, mine = all.filter { $0.id == f.id }
                let yd = mine.last { $0.t <= down }?.y ?? 0, held = mine.filter { $0.t > down + 0.03 && $0.t < lift }, after = mine.filter { $0.t >= lift }, l = list()
                out.append(String(format: "%.2f s: stood at %.0f, moved under the finger %.0f, after it %.0f, rests at %.0f, long %.0f", g, yd + f.top, held.map { abs($0.y - yd) }.max() ?? 0, after.map { abs($0.y - (held.last?.y ?? yd)) }.max() ?? 0, (l?.y ?? 0) + f.top, (l?.h ?? 0) - closed))
                if i < 2 { shot("\(name)-\(i + 1)") }; dump("\(name)-\(i + 1)", down)
            }
            for o in out { say("      finger " + o) }
            return "\(n) times"
        case "h-turn", "h-fold", "h-size", "h-key", "h-wheel":
            for i in 0..<n {
                toTop(); guard let f = toFoot() else { return "NO LIST" }
                let g = s["g"] == nil ? 0.1 + 0.15 * Double(i % 4) : num(s, "g", 0.3), d = num(s, "d", 0.5); var note = ""
                if verb == "h-fold" {   // the hinge takes a second before it moves
                    let to = num(s, "to", 180); DispatchQueue.global().async { (NSClassFromString("AMDuetPose") as? NSObject.Type)?.perform(NSSelectorFromString("pose:"), with: NSNumber(value: to)) }
                    nap(max(0, 1.0 - d - 0.1 - g)); taps(low, way == "tab" ? tab : logo, d); nap(5)
                    duoOpen = to > 90; middle = 0; nap(0.5); _ = places(things())
                } else if verb == "h-size" {
                    let to = i % 2 == 0 ? "extra-extra-extra-large" : "large"; let q = DispatchQueue(label: "size"); q.async { note = self.host("textsize \(to)") }
                    nap(max(0, 0.45 - g)); taps(low, logo, d); q.sync {}; note = "text \(to) \(note), "
                } else {
                    taps(low, way == "tab" ? tab : logo, d); nap(g)
                    if verb == "h-turn" { XCUIDevice.shared.orientation = i % 2 == 0 ? .landscapeLeft : .landscapeRight }
                    if verb == "h-key" { (NSClassFromString("AMDuetKeys") as? NSObject.Type)?.perform(NSSelectorFromString("press:"), with: (s["codes"] as? [NSNumber] ?? [81]) as NSArray) }
                    if verb == "h-wheel" { at(CGPoint(x: column, y: high * 0.5)).scroll(byDeltaX: 0, deltaY: CGFloat(num(s, "dy", -120))) }
                }
                nap(1.5); if verb == "h-turn" { middle = 0; read(); _ = places(things()) }; still(0.8); read(); let t = lastTouch(), j = judge(since: t, id: list()?.id)
                shot("\(name)-\(i + 1)-then"); dump("\(name)-\(i + 1)", t)
                say("      \(verb) \(i + 1), \(String(format: "%.2f", g)) s into it: \(note)window \(Int(wide))x\(Int(high)), the list went on for \(String(format: "%.2f", (all.last { $0.id == f.id && abs($0.y - f.y) > 1 }?.t ?? t) - t)) s and had \(Int((all.last { $0.id == f.id }?.y ?? 0) + f.top)) to go, list \(f.id) then \(list()?.id ?? 0): \(j.ok ? "top" : "NOT AT ITS TOP"), \(j.text), long \(Int((list()?.h ?? 0)))")
                if verb == "h-turn" { XCUIDevice.shared.orientation = .portrait; middle = 0; nap(1.8); _ = places(things()); still(0.6); read(); let l = list(); shot("\(name)-\(i + 1)-back"); say("        turned back: \(l.map { "\(Int($0.y + $0.top)) of \(Int($0.h))" } ?? "no list")") }
                if verb == "h-size" { closed = 0; nap(0.5); tap(logo); nap(1); let l = still(0.6); closed = l?.h ?? 0; if let e = toFoot() { foot = e.y; nap(0.3); let b = things(); _ = places(b); let v = b.filter { $0.id.hasPrefix("band-") && $0.f.minY > 70 && $0.f.maxY < high - 84 }.sorted { $0.f.minY < $1.f.minY }; if let z = v.last { low = CGPoint(x: z.f.minX + z.f.width * 0.7, y: z.f.midY) } } }
                if verb == "h-fold" { break }
            }
            return "done"
        case "h-open":  // a low card open and nothing moving, then a turn or a fold and the way back: is the card still there, and where (brief 23)
            func card() -> (text: String, f: CGRect?) {
                let t = things().filter { $0.id.hasPrefix("open-card") }; guard !t.isEmpty else { return ("NO OPEN CARD", nil) }
                let r = t.reduce(CGRect.null) { $0.union($1.f) }, head = t.first { $0.label.count > 3 }?.label.prefix(36) ?? ""
                return ("'\(head)' \(box(r))\(r.maxY < 60 || r.minY > high - 60 || r.maxX < 10 || r.minX > wide - 10 ? " OUT OF SIGHT" : "")", r)
            }
            var bad = 0; let fold = (s["fold"] as? Bool) ?? false
            func move(_ k: Int) {
                if fold { let to: Double = duoOpen ? 0 : 180; (NSClassFromString("AMDuetPose") as? NSObject.Type)?.perform(NSSelectorFromString("pose:"), with: NSNumber(value: to)); nap(2.5); duoOpen = to > 90 }
                else { XCUIDevice.shared.orientation = k == 0 ? .portrait : k % 2 == 1 ? .landscapeLeft : .landscapeRight; nap(1.8) }
                middle = 0; read(); _ = places(things()); still(0.5)
            }
            for i in 1...n {
                toTop(); guard toFoot() != nil else { return "NO LIST" }
                let c = more.isEmpty ? low : more[(more.count - 1 - (i % 2)) % more.count]; tap(c); nap(1.2); still(0.5); read()
                let a = card(), y = list().map { Int($0.y + $0.top) } ?? -1; if i <= 2 { shot("\(name)-\(i)-a") }
                move(i); let b = card(), yb = list().map { Int($0.y + $0.top) } ?? -1, size = "\(Int(wide))x\(Int(high))"; shot("\(name)-\(i)-b")
                move(0); let d = card(), yd = list().map { Int($0.y + $0.top) } ?? -1; shot("\(name)-\(i)-c")
                let lost = [a, b, d].contains { $0.f == nil || $0.text.contains("OUT OF SIGHT") }; if lost { bad += 1 }
                say("      open \(i): \(lost ? "LOST " : "")before \(a.text) list at \(y); \(fold ? "folded" : "turned") \(size): \(b.text) list at \(yb); back: \(d.text) list at \(yd)\(abs(yd - y) > 2 ? " MOVED BY \(yd - y)" : "")")
                raw = raw && !fold
            }
            return "\(n) times, the card lost \(bad)"
        case "h-quit":  // the logo or the tab, then the end of the app, then a new start
            for i in 0..<n {
                toTop(); guard toFoot() != nil else { return "NO LIST" }
                let g = [0.35, 0.5, 0.7, 1.0][i % 4]; taps(low, way == "tab" ? tab : logo, 0.6); nap(g)
                let how = s["how"] as? String ?? "home"; if how == "home" { XCUIDevice.shared.press(.home); nap(1.7) }
                read(); let l0 = list(); start([]); _ = app.buttons["bar-title"].firstMatch.waitForExistence(timeout: 20); nap(1.2); still(0.6); read()
                let l = list(), open = app.buttons["open-card-read"].firstMatch.exists; shot("\(name)-\(i + 1)")
                say("      quit \(i + 1), \(g) s after the tap, \(how): stood at \(l0.map { "\(Int($0.y + $0.top))" } ?? "?"), new start at \(l.map { "\(Int($0.y + $0.top)) of \(Int($0.h))" } ?? "no list"), a card is \(open ? "OPEN" : "closed")")
            }
            return "done"
        case "h-hand":  // by finger down, the status bar, past the top, a card
            for i in 0..<n {
                toTop(); guard let f = toFoot() else { return "NO LIST" }
                tap(CGPoint(x: wide * num(s, "sx", 0.5), y: num(s, "sy", 8))); nap(0.9); still(0.6); read(); var t = max(lastTouch(), clock - 3.2); let a = judge(since: t, id: f.id); dump("\(name)-\(i + 1)-status", t)
                if !a.ok { shot("\(name)-\(i + 1)-status") }
                slide(column, high * 0.35, high * 0.75, 0.35, hold: 0.25); nap(0.2); still(0.5); read(); t = lastTouch(); let m = all.filter { $0.id == f.id && $0.t > t - 1 }.map { $0.y + $0.top }.min() ?? 0, r = list(); dump("\(name)-\(i + 1)-pull", t)
                slide(column, high * 0.75, high * (i % 2 == 0 ? 0.45 : 0.25), 0.35, hold: 0.2); still(0.4)
                let c = things().filter { $0.id.hasPrefix("band-") && !$0.id.hasPrefix("band-title") && $0.f.minY > 70 && $0.f.maxY < high - (duoOpen || wide > 450 ? 30 : 84) }.sorted { $0.f.minY < $1.f.minY }; guard !c.isEmpty else { say("      no card in sight"); continue }
                let k = c[(i * 2 + 1) % c.count]; tap(CGPoint(x: k.f.minX + k.f.width * 0.7, y: k.f.midY)); nap(1.0); still(0.6); read(); t = lastTouch(); let j = judge(since: t, id: f.id); dump("\(name)-\(i + 1)-card", t)
                let e = things().filter { $0.id.hasPrefix("open-card") }.map { "\($0.id.dropFirst(10))\(box($0.f))" }; shot("\(name)-\(i + 1)-card")
                say("      hand \(i + 1): status bar \(a.ok ? "top" : "NOT AT ITS TOP"), \(a.text); pulled \(Int(-m)) past its top, back at \(r.map { "\(Int($0.y + $0.top))" } ?? "?"); card \(k.id) at \(Int(k.f.minY)) opened: \(j.text); now \(e.joined(separator: " "))")
            }
            return "done"
        case "h-first":  // one tap on a card right after a start, or right after a turn there and back
            var dead = 0; let turn = (s["turn"] as? Bool) ?? false; var known = CGPoint.zero
            func sight() -> CGPoint? { nap(1); still(0.5); let k = things().filter { $0.id.hasPrefix("band-") && !$0.id.hasPrefix("band-title") && $0.f.minY > 75 && $0.f.maxY < high - 90 }.sorted { $0.f.minY < $1.f.minY }; return k.isEmpty ? nil : CGPoint(x: k[k.count / 2].f.minX + k[k.count / 2].f.width * 0.7, y: k[k.count / 2].f.midY) }
            func away() { guard list() != nil else { return }; toTop(); slide(column, high * 0.75, high * 0.3, 0.3, hold: 0.25); nap(0.5); slide(column, high * 0.75, high * 0.35, 0.3, hold: 0.25); still(0.5) }
            away(); if turn { XCUIDevice.shared.orientation = .landscapeLeft; nap(1.8); XCUIDevice.shared.orientation = .portrait } else { XCUIDevice.shared.press(.home); nap(2); start([]); nap(2) }
            guard let kn = sight() else { shot(name + "-none"); return "no card in sight" }; known = kn
            for i in 0..<n {
                let g = delays[i % delays.count]; var p = CGPoint.zero
                if turn {
                    away(); p = known
                    XCUIDevice.shared.orientation = i % 2 == 0 ? .landscapeLeft : .landscapeRight; nap(1.6); XCUIDevice.shared.orientation = .portrait; nap(g)
                } else { away(); XCUIDevice.shared.press(.home); nap(2); p = known; let f0 = now.keys.max() ?? 0; start([]); let e = clock + 8; while clock < e { read(); if list() != nil, now.keys.max() ?? 0 != f0 || clock > e - 7.5 { break }; nap(0.01) }; nap(g) }
                read(); let h0 = list()?.h ?? 0; tap(p); nap(1.4); still(0.4); read()
                let t = touches.last { $0.phase == 3 }?.t ?? 0, l = list(), open = app.buttons["open-card-read"].firstMatch.exists, came = clock - t < 4
                if !open { dead += 1; shot("\(name)-\(i + 1)-dead"); dump("\(name)-\(i + 1)", t) }
                say("      first \(i + 1), \(g) s: \(open ? "opened" : "DID NOT OPEN"), finger \(came ? "came down" : "NEVER CAME"), long \(Int(h0)) then \(Int(l?.h ?? 0)), touches \(touches.suffix(2).map { "\($0.phase) \(Int($0.x)),\(Int($0.y))" })")
                tap(logo); nap(1.2)
            }
            return "\(n) taps, \(dead) opened nothing"
        case "h-watch":  // how the list goes down to a card and back up, its places alone, for the look beside another build
            var out: [String] = []
            for i in 0..<n { toTop(); guard let f = toFoot() else { return "NO LIST" }; tap(low); nap(1.4); still(0.5); read(); let a = lastTouch(); dump("\(name)-\(i + 1)-card", a); let j = judge(since: a, id: f.id)
                tap(way == "tab" ? tab : logo); nap(1.2); still(0.5); read(); let b = lastTouch(); dump("\(name)-\(i + 1)-up", b); let q = judge(since: b, id: list()?.id); out.append("card \(j.text) | up \(q.text)") }
            for o in out { say("      watch " + o) }; return "\(n) times"
        case "h-keep":  // the probe's own lines go out with the round, sealed
            try? FileManager.default.removeItem(atPath: dir + "/probe-\(name).txt"); try? FileManager.default.copyItem(atPath: root + "/probe.txt", toPath: dir + "/probe-\(name).txt"); return "kept"
        default: return "UNKNOWN VERB"
        }
    }

    // MARK: job 2, the rows of an appendix: where the page says they are, and where iOS does
    private var brief = false, grade = 0.0
    private var pageX = 0.0, pageY = 0.0, pageHead = ""
    private func ask(_ js: String) -> String {
        let done = root + "/js.done"; try? FileManager.default.removeItem(atPath: done)
        try? js.write(toFile: root + "/js.ask", atomically: true, encoding: .utf8)
        let end = clock + 4; while clock < end { if let r = try? String(contentsOfFile: done, encoding: .utf8) { let p = r.split(separator: "\n", maxSplits: 1); let q = p[0].split(separator: " ").compactMap { Double($0) }; if q.count > 1 { pageX = q[0]; pageY = q[1]; pageHead = q.dropFirst(3).map { String($0) }.joined(separator: " ") }; return p.count > 1 ? String(p[1]) : r }; nap(0.02) }
        return "no answer"
    }
    private static let watch = """
    (function(){ if (window.am22) return 'seen'; var A = window.am22 = { log: [] }, H = new Map();
      var name = function (e) { return e.tagName + ' ' + e.textContent.replace(/\\s+/g, ' ').trim().slice(0, 24); };
      var R = new ResizeObserver(function (es) { es.forEach(function (x) { var h = Math.round(x.target.getBoundingClientRect().height * 10) / 10, w = H.get(x.target); if (w !== undefined && Math.abs(w - h) > 0.4) A.log.push(Math.round(performance.now()) + ' ' + name(x.target) + ' ' + w + '>' + h); H.set(x.target, h); }); });
      document.querySelectorAll('h1,h2,h3,h4,p,figure,figcaption,li,table,pre,blockquote,.apx2-row,header,section').forEach(function (e) { R.observe(e); });
      if (document.fonts) ['loading', 'loadingdone'].forEach(function (k) { document.fonts.addEventListener(k, function (e) { A.log.push(Math.round(performance.now()) + ' fonts ' + k + ' ' + e.fontfaces.map(function (f) { return f.family.replace(/"/g, '') + ' ' + f.weight + ' ' + f.style; }).join(', ')); }); });
      A.log.push(Math.round(performance.now()) + ' watched, fonts ' + (document.fonts ? document.fonts.status : '?') + ', page ' + document.readyState);
      return 'watching'; })()
    """
    private func bare(_ t: String) -> String { String(t.filter { !$0.isWhitespace && $0 != "\u{00A0}" }) }
    private static let whereAll = """
    (function(){ var out = []; document.querySelectorAll('h1,h2,h3,p,figcaption,li,.apx2-rowbtn').forEach(function (e) { if (!e.getClientRects().length) return; var t = e.textContent.replace(/\\s+/g, ' ').trim(); if (t.length < 8) return;
        var r = document.createRange(); r.selectNodeContents(e); var b = r.getClientRects()[0] || e.getBoundingClientRect(), B = e.getBoundingClientRect(); out.push([e.tagName + (e.className.indexOf && e.className.indexOf('apx2-rowbtn') >= 0 ? '*' : ''), t.slice(0, 40), Math.round(b.top * 10) / 10, Math.round(B.top * 10) / 10, Math.round(B.height * 10) / 10, Math.round(B.width * 100) / 100]); });
      return JSON.stringify({ vv: [window.visualViewport ? visualViewport.scale : 0, innerWidth, document.documentElement.scrollWidth, document.documentElement.clientWidth].join(' '), y: scrollY, tall: document.documentElement.scrollHeight, log: (window.am22 || {}).log || [], open: Array.from(document.querySelectorAll('.apx2-rowbtn')).map(function (b) { return b.getAttribute('aria-expanded'); }).join(','), list: out }); })()
    """
    /// Everything that iOS tells of the page's words, against the page itself: where the two part, and what the rows say.
    private func compare(_ say2: String) -> (last: Double, rows: [(String, CGRect, Double)]) {
        let a = ask(Self.whereAll); guard let d = (try? JSONSerialization.jsonObject(with: Data(a.utf8))) as? [String: Any], let list = d["list"] as? [[Any]] else { say("      \(say2): the page gave no list: \(a.prefix(120))"); return (0, []) }
        var seen: [(String, CGRect, XCUIElement.ElementType)] = []
        if let snap = try? app.webViews.firstMatch.snapshot() { func go(_ e: XCUIElementSnapshot) { if !e.label.isEmpty { seen.append((bare(e.label), e.frame, e.elementType)) }; e.children.forEach(go) }; go(snap) }
        let y2 = (((try? JSONSerialization.jsonObject(with: Data(ask(Self.whereAll).utf8))) as? [String: Any])?["y"] as? NSNumber)?.doubleValue ?? 0, y1 = (d["y"] as? NSNumber)?.doubleValue ?? 0
        if abs(y1 - y2) > 0.5 { say("      \(say2): the page moved by \(y2 - y1) as it was read") }
        var last = 0.0, base = 0.0, told: [String] = [], n = 0, rows: [(String, CGRect, Double)] = []
        for r in list { guard let words = r[1] as? String, let top = (r[2] as? NSNumber)?.doubleValue, let box = (r[3] as? NSNumber)?.doubleValue, let high = (r[4] as? NSNumber)?.doubleValue, let tag = r[0] as? String else { continue }
            let row = tag.hasSuffix("*"), want = (row ? box : top) + pageY, key = String(bare(words).prefix(22))
            guard let m = seen.filter({ $0.0.hasPrefix(key) && $0.1.height > 0 && (row ? $0.2 == .button : $0.2 != .button) }).min(by: { abs($0.1.minY - want - base - last) < abs($1.1.minY - want - base - last) }) else { continue }
            n += 1; if n == 1 { base = Double(m.1.minY) - want; last = 0 }
            let off = Double(m.1.minY) - want - base; if row { rows.append((words, m.1, off)) }
            if abs(off - last) > 5 { if told.count < 12 { told.append("from \(tag) '\(words.prefix(26))' on by \(String(format: "%.1f", off)) (was \(String(format: "%.1f", last)))") }; last = off } }
        // words that stand once on the page and once in iOS's list: how far iOS is off, by the place on the page
        let head = pageHead; var pts: [(Double, Double)] = [], wide2: [Double] = [], high2: [Double] = []
        for r in list { guard let words = r[1] as? String, let top = (r[2] as? NSNumber)?.doubleValue, let tag = r[0] as? String, !tag.hasSuffix("*"), tag != "LI" else { continue }
            let key = String(bare(words).prefix(26)), same = list.filter { bare(($0[1] as? String) ?? "").hasPrefix(key) }; guard key.count > 14, same.count == 1 else { continue }
            let m = seen.filter { $0.0.hasPrefix(key) && $0.1.height > 0 }; guard let f = m.first?.1, m.allSatisfy({ abs($0.1.minY - f.minY) < 3 }) else { continue }
            pts.append((y1 + top, Double(f.minY) - pageY - top))
            if r.count > 5, let w = (r[5] as? NSNumber)?.doubleValue, let h = (r[4] as? NSNumber)?.doubleValue, w > 100, h > 60 { wide2.append(Double(f.width) / w); high2.append(Double(f.height) / h) } }
        if pts.count > 4 {
            let k = Double(pts.count); var sx = 0.0, sy = 0.0; for p in pts { sx += p.0; sy += p.1 }
            let mx = sx / k, my = sy / k; var v = 0.0, c = 0.0; for p in pts { v += (p.0 - mx) * (p.0 - mx); c += (p.0 - mx) * (p.1 - my) }
            grade = c / max(v, 1)
            let slope = String(format: "%.6f", c / max(v, 1)), step = max(1, pts.count / 14)
            var some: [String] = []; var n2 = 0; while n2 < pts.count { some.append(String(format: "%.0f:%.1f", pts[n2].0, pts[n2].1)); n2 += step }
            some.append(String(format: "%.0f:%.1f", pts[pts.count - 1].0, pts[pts.count - 1].1))
            let ws = wide2.sorted(), hs = high2.sorted(), w0 = ws.isEmpty ? 0 : ws[ws.count / 2], h0 = hs.isEmpty ? 0 : hs[hs.count / 2]
            let boxes = String(format: "boxes %.5f wide %.5f high", w0, h0), vv = d["vv"] as? String ?? ""
            if !brief { say("        by the place: \(pts.count) words, slope \(slope), \(boxes); \(some.joined(separator: " "))") }
            if !brief { say("        web view (zoom, least, page zoom, content, offset) \(head); page (scale, inner, scroll, client) \(vv)") }
        }
        let log = d["log"] as? [String] ?? []
        if !brief { say("      \(say2): \(n) of \(list.count) compared (all by \(String(format: "%.1f", base))), page at \(Int(y1)) of \(d["tall"] ?? 0), rows off by \(rows.map { String(format: "%.1f", $0.2) }.joined(separator: " ")), open \(d["open"] ?? "")\(told.isEmpty ? "" : "; " + told.joined(separator: "; "))"); if !log.isEmpty { say("        the page: " + log.suffix(14).joined(separator: " | ")) } }
        return (rows.first?.2 ?? last, rows)
    }
    /// A finger by XCTest's own hand: from one height to another, at a speed in points a second, then held.
    private func pull(_ x: Double, _ a: Double, _ b: Double, _ speed: Double, _ hold: Double) {
        at(CGPoint(x: x, y: high * a)).press(forDuration: 0.02, thenDragTo: at(CGPoint(x: x, y: high * b)), withVelocity: XCUIGestureVelocity(rawValue: speed), thenHoldForDuration: hold)
    }
    private func open(_ title: String) -> Bool {   // over Home, as a reader finds an article
        var did: [String] = []; let back = app.buttons["reader-home"].firstMatch, r = app.buttons["open-card-read"].firstMatch
        toTop(); for _ in 0..<16 {
            let e = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'band-' AND label BEGINSWITH %@", title)).firstMatch, f = e.exists ? e.frame : .zero
            if r.exists { let g = r.frame; did.append("read at \(Int(g.midY))")
                if g.midY > 70, g.midY < high - 95 { tap(CGPoint(x: g.midX, y: g.midY)) } else if g.midY >= high - 95 { pull(column, 0.6, 0.35, 500, 0.25); nap(0.6); continue } else { r.tap() }
                if back.waitForExistence(timeout: 6) { return true }; continue
            }
            if f.height > 20, f.midY > 90, f.midY < high - 100 { did.append("card at \(Int(f.midY))"); tap(CGPoint(x: f.minX + f.width * 0.5, y: f.midY)); nap(1.3); still(0.4); _ = r.waitForExistence(timeout: 2); continue }
            did.append("on"); pull(column, 0.7, 0.45, 500, 0.25); nap(0.5); still(0.3)
        }
        say("      the way: \(did.suffix(8).joined(separator: ", "))"); return false
    }
    private func press(_ words: String) -> String {
        guard let sp = NSClassFromString("AMDuetSpeak") as? NSObject.Type, let snap = try? app.webViews.firstMatch.snapshot() else { return "none" }
        _ = sp.perform(NSSelectorFromString("start")); var hit: XCUIElementSnapshot?
        func go(_ e: XCUIElementSnapshot) { if hit == nil, e.elementType == .button, bare(e.label).hasPrefix(String(bare(words).prefix(20))) { hit = e }; e.children.forEach(go) }
        go(snap); guard let h = hit else { return "not found" }
        return String(((sp.perform(NSSelectorFromString("press:"), with: h)?.takeUnretainedValue() as? String) ?? "?").prefix(30))
    }
    private var opened: String { ask("(function(){ var o = Array.from(document.querySelectorAll('.apx2-rowbtn')).filter(function (b) { return b.getAttribute('aria-expanded') === 'true'; }); return o.length ? o.map(function (b) { return b.textContent.replace(/\\s+/g, ' ').trim().slice(0, 34); }).join(' + ') : 'nothing'; })()") }
    func rows(_ s: [String: Any], _ name: String) -> String {
        let title = s["title"] as? String ?? "Same Camera", n = Int(num(s, "n", 12)); var off = 0, wrongVO = 0, wrongTap = 0
        for i in 0..<n {
            start(s["args"] as? [String] ?? ["-uiTestingFreshFolder", "-uiTestingForgetPlace"]); _ = app.buttons["bar-title"].firstMatch.waitForExistence(timeout: 20); nap(1); read(); if i == 0 || !raw { closed = 0; _ = learn(); nap(0.6); closed = still(0.4)?.h ?? 0; _ = places(things()) }
            guard open(title) else { say("      \(i + 1): the article did not open"); shot("\(name)-\(i + 1)-none"); continue }
            for _ in 0..<40 { if ask(Self.watch) == "watching" { break }; nap(0.1) }
            nap(0.4); _ = compare("\(i + 1) early"); nap(num(s, "wait", 2.5))
            var c = compare("\(i + 1) at rest"); guard !c.rows.isEmpty else { say("      \(i + 1): no rows"); continue }
            // to the rows, by the page's own scroll and a small finger after it, as a reader comes there
            _ = ask("(function(){ var b = document.querySelector('.apx2-rowbtn'); scrollTo(0, scrollY + b.getBoundingClientRect().top - innerHeight * 0.45); return 'x'; })()"); nap(0.6); _ = compare("\(i + 1) jumped"); slide(wide * 0.9, high * 0.6, high * 0.55, 0.3, hold: 0.15); nap(1.2)
            c = compare("\(i + 1) at the rows"); let bad = abs(c.last) > 5; if bad { off += 1 }
            framed("\(name)-\(i + 1)\(bad ? "-off" : "")", c.rows.map { $0.1 })
            let k = i % max(1, min(c.rows.count, 4)); guard k < c.rows.count else { continue }; let want = String(c.rows[k].0.prefix(28))
            let did = press(want); nap(1.2); let got = opened; if !got.hasPrefix(want) { wrongVO += 1 }
            _ = ask("(function(){ var o = document.querySelector('.apx2-rowbtn[aria-expanded=true]'); if (o) o.click(); return 'x'; })()"); nap(1.2)
            let c2 = compare("\(i + 1) after one was open and closed"); var mid = "-"
            if k < c2.rows.count { let f = c2.rows[k].1; if f.midY > 80, f.midY < high - 60 { tap(CGPoint(x: f.midX, y: f.midY)); nap(1.2); mid = opened; if !mid.hasPrefix(want) { wrongTap += 1 } } }
            say("      ROW \(i + 1): \(bad ? "OFF" : "right"), rows off by \(String(format: "%.1f", c.last)); the press by VoiceOver's own way on '\(want)' (\(did)) opened '\(got)'; a finger on the middle of its frame, then off by \(String(format: "%.1f", c2.last)), opened '\(mid)'")
        }
        return "\(n) starts, rows off \(off), VoiceOver's press opened another \(wrongVO), a finger on the frame's middle opened another \(wrongTap)"
    }
    /// Flicks through an article, and after each: does iOS stretch the places? Then the ways that could put it right.
    func flicks(_ s: [String: Any], _ name: String) -> String {
        let n = Int(num(s, "n", 3)), k = Int(num(s, "k", 10)); var bad = 0, all = 0, healed = 0, asked = 0, held = 0, helds = 0; brief = true; defer { brief = false }
        func off() -> Bool { grade = 0; _ = compare("read"); return abs(grade) > 0.0005 }
        for i in 0..<n {
            start(s["args"] as? [String] ?? ["-uiTestingFreshFolder", "-uiTestingForgetPlace"]); _ = app.buttons["bar-title"].firstMatch.waitForExistence(timeout: 20); nap(1); read(); if i == 0 || !raw { closed = 0; _ = learn(); nap(0.6); closed = still(0.4)?.h ?? 0; _ = places(things()) }
            guard open(s["title"] as? String ?? "Same Camera") else { say("      \(i + 1): the article did not open"); continue }
            nap(2.5); var line = "at the start \(off() ? "OFF" : "right")"
            for q in 0..<k {
                let hand = q % 4 == 3   // each fourth time the finger stays down at the end, so the page has no run of its own
                pull(wide * 0.93, 0.72, hand ? 0.35 : 0.3, hand ? 600 : 2600, hand ? 0.5 : 0); nap(3.2)
                let o = off(); if hand { helds += 1; if o { held += 1 } } else { all += 1; if o { bad += 1 } }; line += " | \(hand ? "held" : "flick") \(o ? "OFF" : "right")\(o ? String(format: " %.5f", grade) : "")"
                if o { asked += 1; nap(4); let o2 = off(); if !o2 { healed += 1 }; line += ", 4 s later \(o2 ? "OFF" : "right")" }
            }
            _ = ask("(function(){ scrollTo(0, scrollY - 300); return 'x'; })()"); nap(1.5); line += " | moved by the page itself: \(off() ? "OFF" : "right")"
            say("      FLICKS \(i + 1): \(line)")
        }
        return "flicks \(all), off after \(bad); finger held at the end \(helds), off after \(held); right again 4 s later \(healed) of \(asked)"
    }
    // The same rows in Safari, on the live page or on the copy here: the frames are drawn on the picture, and a press goes to one.
    func safariRows(_ s: [String: Any], _ name: String) -> String {
        let safari = XCUIApplication(bundleIdentifier: "com.apple.mobilesafari"), path = s["path"] as? String ?? "", first = s["first"] as? String ?? "", near = s["near"] as? String ?? "", n = Int(num(s, "n", 6)); var wrongVO = 0, wrongTap = 0, none = 0
        let screen = XCUIApplication(bundleIdentifier: "com.apple.springboard").frame; wide = Double(screen.width); high = Double(screen.height)
        func rows() -> [XCUIElementSnapshot] {
            guard let snap = try? safari.webViews.firstMatch.snapshot() else { return [] }; var all: [XCUIElementSnapshot] = [], on = false
            func go(_ e: XCUIElementSnapshot) { if e.elementType == .button, !e.label.isEmpty { let l = e.label.replacingOccurrences(of: "\u{00A0}", with: " "); if l.contains(first) { on = true }; if on, e.frame.width > wide * 0.6, e.frame.height > 30, e.frame.height < 120, all.count < 6 { all.append(e) } }; e.children.forEach(go) }
            go(snap); return all
        }
        func state() -> String { let r = rows(); guard r.count > 1 else { return "no rows" }   // the part that is open makes room under its row
            for i in 0..<(r.count - 1) where r[i + 1].frame.minY - r[i].frame.maxY > 60 { return r[i].label.replacingOccurrences(of: "\u{00A0}", with: " ") }; return "nothing between the rows" }
        for i in 0..<n {
            safari.terminate(); nap(0.5); let went = host("\(s["live"] as? Bool ?? true ? "live" : "browse") \(path)\(near.isEmpty ? "" : "#" + near)"); _ = safari.webViews.firstMatch.waitForExistence(timeout: 20); nap(num(s, "wait", 5))
            for b in ["Continue", "Not Now", "Close"] { let e = safari.buttons[b].firstMatch; if i == 0, e.exists, e.isHittable, e.frame.minY > high * 0.3 { e.tap(); nap(1) } }
            var r = rows()
            for _ in 0..<30 { guard let f = r.first?.frame else { break }; let d = f.midY - high * 0.42; if abs(d) < high * 0.14 { break }
                if abs(d) > high * 1.5 { if d > 0 { safari.swipeUp(velocity: .fast) } else { safari.swipeDown(velocity: .fast) }; nap(0.8) } else {
                    let k = max(-0.45, min(0.45, d / high)), y = k > 0 ? 0.72 : 0.3; safari.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: y)).press(forDuration: 0.02, thenDragTo: safari.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: y - k)), withVelocity: 500, thenHoldForDuration: 0.25); nap(0.7) }
                r = rows() }
            guard r.count > 1 else { none += 1; shot("\(name)-\(i + 1)-none"); say("      safari \(i + 1): no rows (\(went))"); continue }
            for up in [true, false] { let a = up ? 0.6 : 0.5, b = up ? 0.5 : 0.6; safari.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: a)).press(forDuration: 0.02, thenDragTo: safari.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: b)), withVelocity: 900, thenHoldForDuration: 0); nap(2.2) }   // two small flicks, as a reader makes them
            nap(1); r = rows(); framed("\(name)-\(i + 1)", r.map { $0.frame }); let k = i % min(3, r.count), want = r[k].label.replacingOccurrences(of: "\u{00A0}", with: " "), all = r.map { "\(Int($0.frame.minY))+\(Int($0.frame.height))" }.joined(separator: " ")
            _ = (NSClassFromString("AMDuetSpeak") as? NSObject.Type)?.perform(NSSelectorFromString("start"))
            let did = String((((NSClassFromString("AMDuetSpeak") as? NSObject.Type)?.perform(NSSelectorFromString("press:"), with: r[k])?.takeUnretainedValue() as? String) ?? "?").prefix(14)); nap(1.5); let got = state(); shot("\(name)-\(i + 1)-vo"); if got != want { wrongVO += 1 }
            var mid = "-"; let q = rows(); if let z = q.first(where: { $0.label == r[k].label }), z.frame.midY > 90, z.frame.midY < high - 90 { safari.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: z.frame.midX - safari.frame.minX, dy: z.frame.midY - safari.frame.minY)).tap(); nap(1.5); mid = state(); shot("\(name)-\(i + 1)-shut"); if mid.hasPrefix("nothing") == false { wrongTap += 1 } }
            say("      safari \(i + 1): rows at \(all); VoiceOver's own press on '\(want.prefix(30))' (\(did)) opened '\(got.prefix(30))'; a finger on the middle of its frame then: '\(mid.prefix(30))'")
        }
        return "\(n) starts, no rows \(none), VoiceOver's press opened another \(wrongVO), the finger did not close it \(wrongTap)"
    }
    /// The screen with the frames that iOS gives drawn on it.
    var picture: () -> UIImage = { UIImage() }, keep: (UIImage, String) -> Void = { _, _ in }
    private func framed(_ name: String, _ f: [CGRect]) {
        let img = picture(), k = img.size.width / max(wide, 1), g = UIGraphicsImageRendererFormat(); g.scale = img.scale
        keep(UIGraphicsImageRenderer(size: img.size, format: g).image { c in img.draw(at: .zero); UIColor.red.setStroke(); for r in f { let p = UIBezierPath(rect: CGRect(x: r.minX * k, y: r.minY * k, width: r.width * k, height: r.height * k)); p.lineWidth = 2; p.stroke() } }, name)
    }
}
