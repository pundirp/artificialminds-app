import XCTest

/// duet/app20: what happens on a page inside the app: fingers on things of the web view, several of them in one breath, the two lines, the
/// pictures of The Stitched Movie, what VoiceOver finds. From duet/walk17's walker of the website, held to the app's own web view.
/// DuetWalkTests hands it the steps that say "page": true.
final class DuetPage {
    var safari: XCUIApplication
    private let board = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    var duoOpen = false
    /// The step looks at the whole app, its own bars and sheets too, and not at the page alone.
    var whole = false
    private var ground: XCUIElement { whole ? safari : webview() }
    private let say: (String) -> Void, shot: (String) -> Void
    private var spots: [String: CGPoint] = [:], marks: [String: [Item]] = [:]
    init(_ app: XCUIApplication, say: @escaping (String) -> Void, shot: @escaping (String) -> Void) { safari = app; self.say = say; self.shot = shot }
    private func nap(_ t: Double) { if t > 0 { Thread.sleep(forTimeInterval: t) } }
    private func num(_ s: [String: Any], _ k: String, _ d: Double) -> Double { (s[k] as? NSNumber)?.doubleValue ?? d }
    private func yes(_ s: [String: Any], _ k: String) -> Bool { (s[k] as? Bool) ?? false }
    private func box(_ f: CGRect) -> String { "[\(Int(f.minX)),\(Int(f.minY)) \(Int(f.width))x\(Int(f.height))]" }

    // MARK: what is on the page
    struct Item { var kind: XCUIElement.ElementType, label: String, value: String, id: String, frame: CGRect, on: Bool, chosen: Bool, inside: Bool, zone: String = "" }
    private let names: [XCUIElement.ElementType: String] = [.button: "button", .link: "link", .staticText: "text", .image: "image", .slider: "slider", .textView: "field", .textField: "field", .other: "other", .webView: "web", .searchField: "search", .toggle: "toggle", .switch: "switch", .cell: "cell", .table: "table", .menuItem: "menuitem"]
    private func gather(_ e: XCUIElementSnapshot, _ out: inout [Item], _ inside: Bool = false, skipWeb: Bool = false, zone: String = "") {
        let zone = ["Site", "The five experiments", "Contents"].contains(e.label) && e.elementType != .staticText && e.elementType != .button && e.elementType != .link ? e.label : zone
        if skipWeb && e.elementType == .webView { return }
        let v = (e.value as? String) ?? (e.value as? NSNumber)?.stringValue ?? ""
        if !e.label.isEmpty || !v.isEmpty || !e.identifier.isEmpty || [.button, .link, .slider, .textView, .textField].contains(e.elementType) {
            out.append(Item(kind: e.elementType, label: e.label.replacingOccurrences(of: "\n", with: " / ").replacingOccurrences(of: "\u{00A0}", with: " "), value: v, id: e.identifier, frame: e.frame, on: e.isEnabled, chosen: e.isSelected, inside: inside, zone: zone))
        }
        let holds = inside || [.button, .link].contains(e.elementType)
        for c in e.children { gather(c, &out, holds, skipWeb: skipWeb, zone: zone) }
    }
    private func webview() -> XCUIElement {
        let q = safari.webViews
        for i in 0..<min(q.count, 4) where q.element(boundBy: i).isHittable { return q.element(boundBy: i) }
        return q.firstMatch
    }
    private func page() -> [Item] {
        var out: [Item] = []
        for _ in 0..<3 { if let s = try? ground.snapshot() { gather(s, &out); if !out.isEmpty { return out } }; nap(0.4) }
        return out
    }
    /// The open menu alone: its own branch of the tree, so that a long essay behind it costs no time.
    private func sheet(_ z: String) -> [Item] {
        for _ in 0..<2 {
            let q = webview().descendants(matching: .other).matching(NSPredicate(format: "label == %@", z)).firstMatch
            if q.exists, let s = try? q.snapshot() { var out: [Item] = []; gather(s, &out, zone: z); if !out.isEmpty { return out } }; nap(0.3)
        }
        return []
    }
    private var kept: CGRect?
    private func clearNow() -> CGRect { if let k = kept { return k }; let c = clearPart(); kept = c; return c }
    private func chrome() -> [Item] { var out: [Item] = []; if let s = try? safari.snapshot() { gather(s, &out, skipWeb: true) }; return out }
    private static var lastWindow = CGRect.zero, asLast = false
    private var window: CGRect { if Self.asLast && Self.lastWindow.width > 100 { return Self.lastWindow }; let w = duoOpen ? webview().frame : safari.frame; if w.width > 100 { Self.lastWindow = w }; return w }
    /// The part of the window that no bar of Safari lies on, and no keyboard.
    private var barTop: CGFloat = 0, barFoot: CGFloat = 0, barsAt = Date.distantPast
    private func clearPart(_ fresh: Bool = true) -> CGRect {
        let w = window; var top = w.minY, foot = w.maxY
        if whole { let k = safari.keyboards.firstMatch; if k.exists, k.frame.height > 60 { foot = min(foot, k.frame.minY) } else { foot -= 24 }; return CGRect(x: w.minX, y: top + 70, width: w.width, height: max(0, foot - top - 70)) }
        for i in chrome() where [.button, .textField, .searchField, .key].contains(i.kind) && i.frame.width > 8 && i.frame.height > 8 && i.frame.height < 130 && i.frame.intersects(w) && i.frame.midX < w.minX + w.width * 0.8 {
            if i.frame.midY < w.minY + w.height * 0.3 { top = max(top, i.frame.maxY) } else if i.frame.midY > w.minY + w.height * 0.55 { foot = min(foot, i.frame.minY) }
        }
        let k = safari.keyboards.firstMatch; if k.exists, k.frame.height > 60 { foot = min(foot, k.frame.minY) }
        if foot < w.maxY - 1 { foot -= 10 }   // the glass takes a finger a little above what it paints
        return CGRect(x: w.minX, y: top, width: w.width, height: max(0, foot - top))
    }
    private func line(_ i: Item) -> String {
        "\(i.zone.isEmpty ? "" : "{\(i.zone.prefix(4))}")\(i.inside ? "^" : "")\(names[i.kind] ?? "k\(i.kind.rawValue)") '\(i.label.prefix(170))'\(i.value.isEmpty || i.value == i.label ? "" : " v='\(i.value.prefix(120))'")\(i.id.isEmpty ? "" : " id=\(i.id.prefix(50))")\(i.on ? "" : " OFF")\(i.chosen ? " CHOSEN" : "") \(box(i.frame))"
    }
    private func match(_ s: [String: Any], _ all: [Item]) -> [Item] {
        let kind = s["type"] as? String
        let r = all.filter { i in
            if let k = kind, names[i.kind] != k { return false }
            if let z = s["zone"] as? String, i.zone != z { return false }
            if i.frame.width < 1 || i.frame.height < 0 { return false }
            if let v = s["label"] as? String { return i.label.caseInsensitiveCompare(v) == .orderedSame }
            if let v = s["has"] as? String { return i.label.localizedCaseInsensitiveContains(v) || i.value.localizedCaseInsensitiveContains(v) }
            return kind != nil
        }
        let order: [XCUIElement.ElementType] = [.button, .link, .slider, .textView, .textField]
        return kind != nil ? r : r.enumerated().sorted { a, b in let x = order.firstIndex(of: a.element.kind) ?? 9, y = order.firstIndex(of: b.element.kind) ?? 9; return x == y ? a.offset < b.offset : x < y }.map(\.element)
    }
    private func spec(_ s: [String: Any]) -> String { ["label", "has", "type", "nth"].compactMap { k in s[k].map { "\(k)=\($0)" } }.joined(separator: " ") }
    private func find(_ s: [String: Any]) -> Item? {
        let end = Date().addingTimeInterval(num(s, "wait", 5)), nth = Int(num(s, "nth", 0))
        repeat { let r = match(s, (s["zone"] as? String).map(sheet) ?? page()); if r.count > nth { return r[nth] }; nap(0.25) } while Date() < end
        return nil
    }

    // MARK: fingers
    private func point(_ p: CGPoint) -> XCUICoordinate {
        if duoOpen { let w = webview(); return w.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: p.x - w.frame.minX, dy: p.y - w.frame.minY)) }
        let w = safari.frame; return safari.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: p.x - w.minX, dy: p.y - w.minY))
    }
    private func part(_ x: Double, _ y: Double) -> CGPoint { let w = window; return CGPoint(x: w.minX + w.width * x, y: w.minY + w.height * y) }
    private var side: NSNumber { switch XCUIDevice.shared.orientation { case .landscapeLeft: return 3; case .landscapeRight: return 4; default: return 1 } }
    /// Raw fingers: each a list of [second, x, y].
    private func fingers(_ all: [[[Double]]]) -> String {
        guard let hand = NSClassFromString("AMDuetFinger") as? NSObject.Type else { return "no finger" }
        let r = hand.perform(NSSelectorFromString("fingers:side:"), with: all as NSArray, with: side)
        return (r?.takeUnretainedValue() as? String) ?? "nothing"
    }
    private func path(_ from: CGPoint, _ to: CGPoint, start: Double, rest: Double = 0.06, secs: Double, hold: Double = 0.1, via: [CGPoint] = []) -> [[Double]] {
        var out: [[Double]] = [[start, from.x, from.y]], t = start + rest, last = from
        if rest > 0.02 { out.append([t, from.x, from.y]) }
        let stops = via + [to], each = secs / Double(stops.count)
        for q in stops { let n = max(3, Int(each / 0.016)); for i in 1...n { let k = Double(i) / Double(n); out.append([t + each * k, last.x + (q.x - last.x) * k, last.y + (q.y - last.y) * k]) }; t += each; last = q }
        if hold > 0 { out.append([t + hold, to.x, to.y]) }
        return out
    }
    private func scrollDrag(_ dy: CGFloat, _ x: Double = 0.97) {   // a slow finger at the right edge of the page, with a rest at its end, so nothing coasts
        let c = clearPart(), most = c.height * 0.7, d = max(-most, min(most, dy)), w = window
        let wide = w.width > 700   // an iPad's window has its handle in that corner
        let from = CGPoint(x: w.minX + w.width * (wide ? 0.88 : x), y: d < 0 ? c.maxY - (wide ? 90 : 20) : c.minY + 20)
        point(from).press(forDuration: 0.02, thenDragTo: point(CGPoint(x: from.x, y: from.y + d)), withVelocity: XCUIGestureVelocity(rawValue: 700), thenHoldForDuration: 0.25); nap(1.0)
    }
    /// Where the thing is, brought into the clear part of the window by a scroll when a reader would have to scroll.
    private func bring(_ s: [String: Any], _ i: Item) -> (Item, String) {
        var it = i, words = ""
        for k in 0..<8 {
            let c = s["zone"] == nil ? clearPart() : clearNow(), y = it.frame.midY
            if y > c.minY + 4 && y < c.maxY - 4 { return (it, words) }
            if k == 0 { words = " | NEEDED A SCROLL: \(box(it.frame)), clear part \(box(c))" }
            scrollDrag(c.midY - y); guard let again = find(s) else { break }; it = again
        }
        return (it, words)
    }

    func list(_ name: String, all: Bool = false) {
        let w = window, c = clearPart(), p = page()
        say("    LIST [\(name)] window \(box(w)) clear \(box(c)) web \(whole ? "-" : box(webview().frame)) things \(p.count)")
        var n = 0
        for i in p where all || (i.frame.intersects(w) && i.frame.width > 0) {
            if i.kind == .staticText && i.inside { continue }
            n += 1; if n > 140 { break }
            let hid = i.frame.maxY > c.maxY + 1 || i.frame.minY < c.minY - 1
            say("      " + line(i) + (hid ? " UNDER A BAR OR OUT" : ""))
        }
    }

    private let pics: [String: (w: Double, h: Double, low: Double?, mid: Double, sq: [Double], box: [Double])] = [
        "eggs": (1200, 800, 757, 0, [372, 0, 800], [823, 535, 959, 639]), "word": (1200, 1220, 1062, 0, [100, 200, 1000], [474, 804, 764, 916]), "door": (1200, 1200, nil, 530, [430, 130, 760], [973, 498, 1063, 676])]
    /// Where the change of a picture stands on the screen (the page's own rule for the part that a frame shows).
    private func change(_ k: String, _ f: CGRect, narrow: Bool) -> CGPoint {
        let P = pics[k]!, ratio = Double(f.width / f.height); var w = 0.0, h = 0.0, x = 0.0, y = 0.0
        if !narrow { w = P.w; h = w / ratio; x = 0; y = P.low.map { $0 - h } ?? P.mid - h / 2; if h > P.h { h = P.h; w = h * ratio; x = (P.w - w) / 2 } }
        else { let q = P.sq[2]; w = ratio >= 1 ? q : q * ratio; h = w / ratio; x = P.sq[0] + (q - w) / 2; y = P.sq[1] + (q - h) / 2
            x = min(max(x, P.box[2] + 40 - w), P.box[0] - 40); y = min(max(y, P.box[3] + 40 - h), P.box[1] - 40) }
        x = max(0, min(P.w - w, x)); y = max(0, min(P.h - h, y))
        return CGPoint(x: Double(f.minX) + ((P.box[0] + P.box[2]) / 2 - x) / w * Double(f.width), y: Double(f.minY) + ((P.box[1] + P.box[3]) / 2 - y) / h * Double(f.height))
    }
    private func picture14() -> Item? { page().first { $0.label.contains("Move the circle") } }

    private func ladder(_ p: [Item]) -> (CGFloat, CGFloat)? {   // the y of the top of the list, and the height of one place
        guard let a = p.first(where: { $0.label == "Adult" }), let z = p.last(where: { $0.label == "Stone" }) else { return nil }
        let h = (z.frame.midY - a.frame.midY) / 9; return (a.frame.midY - h / 2, h)
    }
    private func lineItem(_ red: Bool, _ p: [Item]) -> Item? { p.first { $0.kind == .slider && $0.label.hasPrefix(red ? "Artificial minds" : "Feeling ends") } ?? p.first { $0.label.hasPrefix(red ? "Artificial minds. The up" : "Feeling ends here. The up") } }
    private func linesNow(_ p: [Item]) -> String {
        [false, true].map { r in guard let i = lineItem(r, p) else { return "\(r ? "red" : "black") NOT FOUND" }; return "\(r ? "red" : "black") \(placeOf(i.value) ?? -1) '\(i.value)'" }.joined(separator: ", ")
    }
    private let list10 = ["adult", "baby", "dog", "crow", "fish", "bee", "worm", "bacterium", "thermostat", "stone"]
    private func placeOf(_ v: String) -> Int? {
        if v.contains("above the adult") { return 0 }; if v.contains("below the stone") { return 10 }
        guard let m = v.range(of: "and the ") else { return nil }; return list10.firstIndex(of: String(v[m.upperBound...]))
    }
    private func hold(_ red: Bool, _ p: [Item]) -> CGPoint? {
        guard let i = lineItem(red, p), let l = ladder(p), let k = placeOf(i.value) else { return nil }
        return CGPoint(x: red ? i.frame.maxX - 16 : i.frame.minX + 16, y: l.0 + l.1 * CGFloat(k))
    }

    func perform(_ verb: String, _ s: [String: Any], _ name: String) -> String {
        switch verb {
        case "shot": return ""
        case "wait": nap(num(s, "seconds", 1)); return "waited"
        case "list": list(name, all: yes(s, "all")); return "listed"
        case "chrome":
            for i in chrome().prefix(120) { say("      BAR " + line(i)) }
            return "bars listed, clear part \(box(clearPart()))"
        case "expect":
            let end = Date().addingTimeInterval(num(s, "wait", 5)), want = s["texts"] as? [String] ?? [s["has"] as? String ?? ""]
            var left = want
            repeat { let p = page(); left = want.filter { t in !p.contains { $0.label.localizedCaseInsensitiveContains(t) || $0.value.localizedCaseInsensitiveContains(t) } }; if left.isEmpty { return "YES \(want)" }; nap(0.3) } while Date() < end
            return "MISSING \(left)"
        case "absent":
            let t = s["has"] as? String ?? ""; let p = page().filter { $0.label.localizedCaseInsensitiveContains(t) }
            return p.isEmpty ? "YES, '\(t)' is not there" : "STILL THERE " + line(p[0])
        case "read":    // every thing that holds one of these words, with its place
            let p = page(); for t in s["texts"] as? [String] ?? [] { let m = p.filter { $0.label.localizedCaseInsensitiveContains(t) || $0.value.localizedCaseInsensitiveContains(t) }.prefix(4); say("      '\(t)': " + (m.isEmpty ? "NOTHING" : m.map(line).joined(separator: " ; "))) }
            return "read, clear part \(box(clearPart()))"
        case "tap", "hold", "twice", "quick":
            guard let i0 = find(s) else { return "NOT FOUND \(spec(s))" }
            let (i, note) = verb == "quick" ? (i0, " in clear part \(box(clearPart()))") : bring(s, i0), c = CGPoint(x: i.frame.midX + num(s, "ox", 0), y: i.frame.midY + num(s, "oy", 0))
            if verb == "hold" { point(c).press(forDuration: num(s, "seconds", 1.2)) }
            else if verb == "twice" { let g = num(s, "gapp", 0.12); let t0 = Date(), r = fingers([[[0, c.x, c.y], [0.05, c.x, c.y]]]); nap(0.05 + g - Date().timeIntervalSince(t0)); let at = Date().timeIntervalSince(t0); _ = fingers([[[0, c.x, c.y], [0.05, c.x, c.y]]]); nap(0.3); return "two quick taps (\(r), \(String(format: "%.2f", at)) s apart) on \(line(i))\(note)" }
            else { point(c).tap() }
            return "\(verb) \(line(i))\(note)"
        case "tapxy": let p = part(num(s, "x", 0.5), num(s, "y", 0.5)); point(p).tap(); return "tapped at \(Int(p.x)),\(Int(p.y))"
        case "seq":     // several things one after another in one breath: raw taps at given seconds, on places read before the first (or kept by "spot")
            var all: [[[Double]]] = [], last = 0.0; let p = page()
            for q in s["taps"] as? [[String: Any]] ?? [] {
                var at = CGPoint.zero
                if let k = q["spot"] as? String { guard let c = spots[k] else { return "NO SPOT \(k)" }; at = c } else { let r = match(q, p), n = Int(num(q, "nth", 0)); guard r.count > n else { return "NOT FOUND \(spec(q))" }; at = CGPoint(x: r[n].frame.midX, y: r[n].frame.midY) }
                at.x += num(q, "ox", 0); at.y += num(q, "oy", 0); let t = num(q, "at", 0)
                if q["dy"] != nil { all.append(path(at, CGPoint(x: at.x, y: at.y + num(q, "dy", 0)), start: t, rest: 0, secs: num(q, "secs", 0.2), hold: 0)); last = max(last, t + num(q, "secs", 0.2)) } else { all.append([[t, at.x, at.y], [t + num(q, "for", 0.05), at.x, at.y]]); last = max(last, t + 0.1) }
            }
            if (s["apart"] as? Bool) ?? true {   // each finger an event of its own, sent at its second
                let t0 = Date(); var r = ""
                for f in all.sorted(by: { $0[0][0] < $1[0][0] }) { nap(f[0][0] - Date().timeIntervalSince(t0)); let z = f[0][0]; r += String(format: "%.2f ", Date().timeIntervalSince(t0)) + fingers([f.map { [$0[0] - z, $0[1], $0[2]] }]) + " " }
                nap(0.3); return "\(all.count) events: \(r)"
            }
            let sent = Date(), r = fingers(all)
            if let th = s["then"] as? String {   // something that is no finger, at a second counted from the first finger
                nap(num(s, "thenAt", 0.6) - Date().timeIntervalSince(sent)); let a = Date().timeIntervalSince(sent)
                if th == "home" { XCUIDevice.shared.press(.home) } else if th == "app" { XCUIApplication(bundleIdentifier: "com.apple.Preferences").activate() } else { XCUIDevice.shared.orientation = ["left": .landscapeLeft, "right": .landscapeRight][th] ?? .portrait }
                return "\(all.count) fingers (\(r)), then \(th) from \(String(format: "%.2f to %.2f", a, Date().timeIntervalSince(sent))) s"
            }
            nap(last + 0.2); return "\(all.count) fingers in \(last) s: \(r)"
        case "spot":    // keeps the place of a thing on the page, or of a button of Safari's bar, for "seq"
            let k = s["as"] as? String ?? name
            if let w = s["bar"] as? String { guard let i = chrome().first(where: { $0.id == w && $0.frame.width > 4 }) else { return "NOT FOUND in the bars" }; spots[k] = CGPoint(x: i.frame.midX, y: i.frame.midY); return "\(k) at \(box(i.frame))" }
            guard let i = find(s) else { return "NOT FOUND \(spec(s))" }; spots[k] = CGPoint(x: i.frame.midX, y: i.frame.midY); return "\(k): \(line(i))"
        case "menu":    // the open menu, or the five cards of a page: every row of cards, the line, Load more, and what lies under a bar
            let z = s["zone"] as? String ?? "Site", all = sheet(z), w = window, c = clearNow()
            if all.isEmpty { return "NO '\(z)' on the page" }
            var seen = Set<String>(), rows: [(CGFloat, [Item])] = []
            for i in all where i.frame.width > 1 && i.frame.height > 1 && (i.kind == .link || i.label.contains("You are here") || (i.inside == false && i.kind == .other && i.on && i.frame.height > 60 && i.frame.width < 260 && !i.label.isEmpty)) {
                let k = "\(Int(i.frame.minX)) \(Int(i.frame.minY))"; if seen.contains(k) { continue }; seen.insert(k)
                if let n = rows.firstIndex(where: { abs($0.0 - i.frame.minY) < 6 }) { rows[n].1.append(i) } else { rows.append((i.frame.minY, [i])) }
            }
            for r in rows { say("      ROW y \(Int(r.0)) high \(Int(r.1.map(\.frame.height).max() ?? 0)), \(r.1.count): " + r.1.map { "'\($0.label.prefix(34))' x \(Int($0.frame.minX))-\(Int($0.frame.maxX))\($0.frame.maxX > w.maxX + 1 || $0.frame.minX < w.minX - 1 ? " OUT" : "")" }.joined(separator: ", ")) }
            for i in all where i.kind == .button { say("      BUTTON " + line(i)) }
            let last = rows.last?.1.map(\.frame.maxY).max() ?? 0
            return "\(z): \(rows.count) rows [\(rows.map { String($0.1.count) }.joined(separator: ","))], the last card ends at \(Int(last)), clear part \(box(c)), window \(box(w))\(last > c.maxY + 1 ? " LAST CARD UNDER A BAR OR OUT" : "")"
        case "count":   // where the reader stands: the number, the ticks in the list, the question, the buttons that show
            let p = page(), w = window, on = p.filter { $0.frame.intersects(w) && $0.frame.width > 1 }
            let n = on.filter { i in i.kind == .staticText && ["Step ", "Card ", "Picture ", "Part "].contains { i.label.hasPrefix($0) } && i.label.contains(" of ") }.map { "'\($0.label)' \(box($0.frame))" }
            let ticks = p.filter { $0.label.contains("done, change this answer") }.count, big = on.filter { $0.kind == .staticText && $0.frame.height > 18 && $0.label.count > 8 }.prefix(5).map { "'\($0.label.prefix(44))'" }
            let b = on.filter { $0.kind == .button && !$0.label.contains("done, change") }.map { $0.label.prefix(24) + ($0.chosen ? "*" : "") }
            return "NUMBER \(n.joined(separator: " ")) TICKS \(ticks) WORDS \(big.joined(separator: " ")) BUTTONS \(b.joined(separator: ", ").prefix(260))"
        case "drag":
            Self.asLast = yes(s, "aslast"); defer { Self.asLast = false }
            let a = part(num(s, "x1", 0.5), num(s, "y1", 0.7)), b = part(num(s, "x2", 0.5), num(s, "y2", 0.3))
            if duoOpen || yes(s, "plain") { point(a).press(forDuration: num(s, "rest", 0.03), thenDragTo: point(b), withVelocity: XCUIGestureVelocity(rawValue: num(s, "speed", 900)), thenHoldForDuration: num(s, "hold", 0)); return "dragged" }
            let r = fingers([path(a, b, start: 0, rest: num(s, "rest", 0), secs: num(s, "secs", 0.3), hold: num(s, "hold", 0))]); nap(num(s, "secs", 0.3) + num(s, "hold", 0) + num(s, "rest", 0) + 0.2)
            return "dragged \(Int(a.x)),\(Int(a.y)) to \(Int(b.x)),\(Int(b.y)): \(r)"
        case "dragfrom":  // a finger that comes down on a thing and moves by so many points
            guard let i0 = find(s) else { return "NOT FOUND \(spec(s))" }
            let (i, note) = bring(s, i0), a = CGPoint(x: i.frame.midX + num(s, "ox", 0), y: i.frame.midY + num(s, "oy", 0)), b = CGPoint(x: a.x + num(s, "dx", 0), y: a.y + num(s, "dy", 0))
            let r = fingers([path(a, b, start: 0, rest: num(s, "rest", 0.02), secs: num(s, "secs", 0.3), hold: num(s, "hold", 0))]); nap(num(s, "secs", 0.3) + num(s, "hold", 0) + 0.3)
            return "from \(line(i)) by \(Int(b.x - a.x)),\(Int(b.y - a.y)): \(r)\(note)"
        case "pair":    // two fingers at once: [x1, y1, x2, y2] of the window each
            func q(_ k: String) -> [[Double]] { let v = (s[k] as? [NSNumber] ?? []).map(\.doubleValue); return path(part(v[0], v[1]), part(v[2], v[3]), start: k == "a" ? 0 : 0.05, secs: 0.8) }
            let a = q("a"), b = q("b"), r = fingers([a, b]); nap(1.4); return "left \(a.first!.dropFirst()) to \(a.last!.dropFirst()), right \(b.first!.dropFirst()) to \(b.last!.dropFirst()): \(r)"
        case "pinch":
            webview().pinch(withScale: CGFloat(num(s, "scale", 1.6)), velocity: num(s, "scale", 1.6) > 1 ? 1.5 : -1.5); return "pinched"
        case "edge":    // the swipe from the edge of the screen
            let y = num(s, "y", 0.5), right = yes(s, "right")
            var a = part(right ? 0.998 : 0.002, y), b = part(right ? 0.1 : 0.9, y)
            if let m = s["mode"] as? String {   // raw: a finger with its own path; slow: XCTest's finger, slower and from the very edge
                a.x = window.minX + num(s, "x", 1); b.x = window.minX + window.width * num(s, "to", 0.85)
                if m == "raw" { let r = fingers([path(a, b, start: 0, rest: num(s, "rest", 0), secs: num(s, "secs", 0.3), hold: 0)]); nap(num(s, "secs", 0.3) + 0.3); return "raw finger from \(Int(a.x)) to \(Int(b.x)): \(r)" }
                point(a).press(forDuration: num(s, "rest", 0.1), thenDragTo: point(b), withVelocity: XCUIGestureVelocity(rawValue: num(s, "speed", 350)), thenHoldForDuration: 0.05); return "slow finger from \(Int(a.x)) to \(Int(b.x))"
            }
            point(a).press(forDuration: 0.03, thenDragTo: point(b), withVelocity: XCUIGestureVelocity(rawValue: num(s, "speed", 900)), thenHoldForDuration: 0); return "swiped from the \(right ? "right" : "left") edge at \(y)"
        case "bar":     // a button of Safari's own bars
            let words = s["any"] as? [String] ?? [s["label"] as? String ?? ""], end = Date().addingTimeInterval(num(s, "wait", 4))
            repeat {
                let c = chrome()
                for w in words { if let i = c.first(where: { ($0.label.caseInsensitiveCompare(w) == .orderedSame || $0.id == w) && $0.frame.width > 4 && [.button, .textField, .cell, .menuItem, .other, .link, .staticText, .toggle].contains($0.kind) && $0.frame.intersects(safari.frame) }) {
                    if s["seconds"] != nil { point(CGPoint(x: i.frame.midX, y: i.frame.midY)).press(forDuration: num(s, "seconds", 1)) } else { point(CGPoint(x: i.frame.midX, y: i.frame.midY)).tap() }
                    return "Safari's own: \(line(i))" } }
                nap(0.4)
            } while Date() < end
            return "NOT FOUND in the bars: \(words)"
        case "type": safari.typeText(s["text"] as? String ?? ""); return "typed \((s["text"] as? String ?? "").count) letters, keyboard \(safari.keyboards.count > 0 ? "up " + box(safari.keyboards.firstMatch.frame) : "NOT up")"
        case "clear": safari.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: Int(num(s, "n", 30)))); return "cleared"
        case "keyboard": let k = safari.keyboards.firstMatch; return k.exists ? "up \(box(k.frame)), clear part \(box(clearPart()))" : "NOT up"
        case "mark": marks[s["as"] as? String ?? "m"] = page().filter { !$0.inside }; return "marked"
        case "moved":   // what stands elsewhere than at the mark
            let was = marks[s["as"] as? String ?? "m"] ?? [], now = page().filter { !$0.inside }; var out: [String] = []
            for a in was where !a.label.isEmpty { guard let b = now.first(where: { $0.label == a.label && $0.kind == a.kind }) else { out.append("GONE '\(a.label.prefix(40))'"); continue }
                let dx = b.frame.minX - a.frame.minX, dy = b.frame.minY - a.frame.minY; if abs(dx) > 1 || abs(dy) > 1 || abs(b.frame.height - a.frame.height) > 1 { out.append("'\(a.label.prefix(30))' by \(Int(dx)),\(Int(dy)) high \(Int(a.frame.height))>\(Int(b.frame.height))") } }
            return out.isEmpty ? "nothing moved" : "MOVED " + out.prefix(14).joined(separator: " ; ")
        case "speak":   // the things at which VoiceOver stops, in its order
            guard let sp = NSClassFromString("AMDuetSpeak") as? NSObject.Type else { return "none" }
            let ready = (sp.perform(NSSelectorFromString("start"))?.takeUnretainedValue() as? String) ?? "none"
            guard let snap = try? ground.snapshot() else { return "no page" }
            var n = 0
            func go(_ e: XCUIElementSnapshot) {
                if n >= Int(num(s, "max", 111)) { return }
                let r = (sp.perform(NSSelectorFromString("look:"), with: e)?.takeUnretainedValue() as? String) ?? "?"
                if r.hasPrefix("E") { n += 1; let v = (e.value as? String) ?? ""; say("      VO \(n) \(names[e.elementType] ?? "\(e.elementType.rawValue)") '\(e.label.replacingOccurrences(of: "\n", with: " / ").prefix(200))'\(v.isEmpty || v == e.label ? "" : " v='\(v.prefix(100))'") traits \(r.dropFirst())\(e.isEnabled ? "" : " OFF") \(box(e.frame))") }
                e.children.forEach(go)
            }
            go(snap); return "\(ready), \(n) stops"
        case "vo":      // what VoiceOver's double tap does: the thing's own action, no finger on the glass
            guard let sp = NSClassFromString("AMDuetSpeak") as? NSObject.Type else { return "none" }
            _ = sp.perform(NSSelectorFromString("start")); let want = s["label"] as? String ?? "", end = Date().addingTimeInterval(num(s, "wait", 4))
            repeat {
                var hit: XCUIElementSnapshot?
                func seek(_ e: XCUIElementSnapshot, _ whole: Bool) { if hit != nil { return }; if e.elementType != .staticText && e.frame.height < num(s, "tall", 120) && e.label.replacingOccurrences(of: "\u{00A0}", with: " ").hasPrefix(want) && (!whole || e.label.count == want.count) && !e.label.isEmpty { hit = e; return }; e.children.forEach { seek($0, whole) } }
                if let snap = try? ground.snapshot() { seek(snap, true); if hit == nil { seek(snap, false) } }
                if let h = hit { return "VoiceOver's press on '\(h.label.prefix(60))' \(box(h.frame)): " + ((sp.perform(NSSelectorFromString("press:"), with: h)?.takeUnretainedValue() as? String) ?? "?") }
                nap(0.3)
            } while Date() < end
            return "NOT FOUND \(want)"
        case "passage": // a finger on the words of the card that shows
            guard let i = page().filter({ $0.kind == .staticText && $0.label.count > 50 && !$0.label.contains("asked to look") && $0.frame.width > 100 && $0.frame.height > 40 }).first else { return "NOT FOUND the passage" }
            point(CGPoint(x: i.frame.midX, y: i.frame.midY)).tap(); return "a tap on the card's words: \(line(i))"
        case "audit":
            var n = 0
            do { try safari.performAccessibilityAudit(for: .all) { i in n += 1; let e = i.element; self.say("      AUDIT \(i.compactDescription) | '\((e?.label ?? "").prefix(80))' \(self.box(e?.frame ?? .zero))"); return true } } catch { return "stopped \(String(describing: error).prefix(100))" }
            return "\(n) remarks"

        case "card":    // a guess on the card that shows: "right", "wrong", "h" or "m"
            let people = ["I know there must be something", "When I stop describing", "When I go in most closely", "For once, words really failed"], p = page()
            let human = p.contains { i in people.contains { i.label.hasPrefix($0) } }, w = s["want"] as? String ?? "right"
            let h = w == "h" || (w == "right" && human) || (w == "wrong" && !human)
            guard let i = match(["label": h ? "Human" : "Machine"], p).first else { return "NOT FOUND the buttons" }
            let words = p.first { $0.kind == .staticText && $0.label.count > 50 }?.label.prefix(34) ?? "?"
            point(CGPoint(x: i.frame.midX, y: i.frame.midY)).tap(); return "'\(words)' is \(human ? "human" : "machine"), guessed \(h ? "human" : "machine"): \(h == human ? "RIGHT" : "WRONG")"
        case "change":  // a tap on the thing that comes and goes; ox, oy in points
            guard let k = s["pic"] as? String, let i = picture14() else { return "NOT FOUND the picture" }
            let w = window, short = w.height <= 520 && w.width >= 560, c = change(k, i.frame, narrow: w.width <= 760 && !short), p = CGPoint(x: c.x + num(s, "ox", 0), y: c.y + num(s, "oy", 0))
            if s["seconds"] != nil { point(p).press(forDuration: num(s, "seconds", 1.5)) } else { point(p).tap() }
            return "\(k): picture \(box(i.frame)), finger at \(Int(p.x)),\(Int(p.y))"

        // Where the Light Begins
        case "lines": return linesNow(page())
        case "line":    // one line to a place 0 to 10. secs: how fast. dx: how far the finger wanders aside. out: past the end by so many points
            let red = (s["which"] as? String) == "red"; var p = page()
            guard var a = hold(red, p), var l = ladder(p) else { return "NOT FOUND the line" }
            let c = clearPart(); var note = ""
            let toY = l.0 + l.1 * num(s, "to", 5); a.x += num(s, "ox", 0)
            if a.y > c.maxY - 6 || toY > c.maxY - 6 || a.y < c.minY + 6 { note = " | NEEDED A SCROLL, clear \(box(c)), line at \(Int(a.y)), goal \(Int(toY))"; scrollDrag(c.midY - (l.0 + l.1 * 5), 0.5); p = page(); a = hold(red, p) ?? a; l = ladder(p) ?? l }
            if yes(s, "byname") { a.x += red ? -45 : 45; a.y += red ? -26 : 26 }
            let y = l.0 + l.1 * num(s, "to", 5) + num(s, "out", 0) + (yes(s, "byname") ? (red ? -26 : 26) : 0), b = CGPoint(x: a.x + num(s, "dx", 0), y: y)
            let via = (s["via"] as? [[NSNumber]] ?? []).map { CGPoint(x: a.x + $0[0].doubleValue, y: l.0 + l.1 * $0[1].doubleValue) }
            let secs = num(s, "secs", 0.5), h = num(s, "hold", 0.12), rest = num(s, "rest", 0.05); var r = ""
            if duoOpen || yes(s, "plain") { point(a).press(forDuration: rest, thenDragTo: point(b), withVelocity: XCUIGestureVelocity(rawValue: max(60, Double(abs(b.y - a.y)) / secs)), thenHoldForDuration: h) } else { r = fingers([path(a, b, start: 0, rest: rest, secs: secs, hold: h, via: via)]) }
            let n = Int(num(s, "watch", 0)); if n > 0 { for k in 0..<n { shot(name + String(format: "-w%02d", k)) } } else if !duoOpen { nap(rest + secs + h) }
            nap(num(s, "after", 0.5))
            return "\(red ? "red" : "black") to place \(num(s, "to", 5)) (\(r)): \(linesNow(page()))\(note)"
        case "both":    // two fingers, a line each, at once
            let p = page(); guard let a = hold(false, p), let b = hold(true, p), let l = ladder(p) else { return "NOT FOUND" }
            let secs = num(s, "secs", 0.8)
            let r = fingers([path(a, CGPoint(x: a.x, y: l.0 + l.1 * num(s, "black", 7)), start: 0, secs: secs), path(b, CGPoint(x: b.x, y: l.0 + l.1 * num(s, "red", 3)), start: 0.05, secs: secs)])
            nap(secs * 0.6); shot(name + "-mid"); nap(secs + 0.9); return "both (\(r)): \(linesNow(page()))"
        case "turnheld":   // a finger holds a line while the device turns
            let p = page(); guard let a = hold(false, p), let l = ladder(p) else { return "NOT FOUND" }
            let r = fingers([path(a, CGPoint(x: a.x, y: l.0 + l.1 * 5), start: 0, secs: 0.5, hold: 2.5)]); nap(1); XCUIDevice.shared.orientation = .landscapeLeft; nap(1); shot(name + "-mid"); nap(2.5)
            return "held while turned (\(r)): \(linesNow(page()))"
        default: return "UNKNOWN VERB"
        }
    }
}
