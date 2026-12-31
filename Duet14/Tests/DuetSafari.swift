import XCTest

/// duet/walk17: walks of the live site in the simulator's Safari (Coordination/duet/DUET-BRIEF-14.md to 17).
/// It waits for DUET_DIR/in/<n>.json (a list of steps), acts with real fingers, saves pictures and a log to DUET_DIR/out/<n>/.
/// The page is the public copy of the site on this machine; "live" opens a page of the live site.
final class DuetSafari: XCTestCase {
    private var safari = XCUIApplication(bundleIdentifier: "com.apple.mobilesafari")
    private let board = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    private var root = "", dir = "", port = "0", lines: [String] = [], issues: [String] = [], count = 0, duoOpen = false
    private var spots: [String: CGPoint] = [:], marks: [String: [Item]] = [:], filmStart: Date?
    private var key: String { ProcessInfo.processInfo.environment["DUET_KEY"] ?? "" }
    override func record(_ issue: XCTIssue) { issues.append(String(issue.compactDescription.prefix(200))) }

    func testWalk() throws {
        continueAfterFailure = true
        let env = ProcessInfo.processInfo.environment
        guard let d = env["DUET_DIR"], !d.isEmpty else { throw XCTSkip("duet: run by its workflow only") }
        root = d; port = env["DUET_SITE_PORT"] ?? "0"
        let end = Date().addingTimeInterval(60 * (Double(env["DUET_MINUTES"] ?? "") ?? 20))
        if let quick = NSClassFromString("AMDuetQuick") as? NSObject.Type { _ = quick.perform(NSSelectorFromString("start")) }
        XCUIDevice.shared.orientation = .portrait
        let fm = FileManager.default
        try? "ready".write(toFile: root + "/READY", atomically: true, encoding: .utf8)
        var n = Int(env["DUET_FROM"] ?? "") ?? 1
        while Date() < end {
            if fm.fileExists(atPath: root + "/in/end") { break }
            guard let data = fm.contents(atPath: root + "/in/\(n).json"), let steps = (try? JSONSerialization.jsonObject(with: data)) as? [[String: Any]] else { nap(0.5); continue }
            dir = root + "/out/\(n)"; try? fm.createDirectory(atPath: dir, withIntermediateDirectories: true)
            lines = []; count = 0
            for s in steps { if Date() >= end { say("TIME IS UP at \(s["name"] ?? "")"); break }; run(s) }
            flush(); writer.sync {}
            try? "done".write(toFile: dir + "/DONE", atomically: true, encoding: .utf8)
            n += 1
        }
    }

    // MARK: small things
    private func nap(_ t: Double) { if t > 0 { Thread.sleep(forTimeInterval: t) } }
    private func say(_ t: String) { lines.append(t); flush() }
    private func flush() { try? (lines.joined(separator: "\n") + "\n").write(toFile: dir + "/log.txt", atomically: true, encoding: .utf8) }
    private func num(_ s: [String: Any], _ k: String, _ d: Double) -> Double { (s[k] as? NSNumber)?.doubleValue ?? d }
    private func yes(_ s: [String: Any], _ k: String) -> Bool { (s[k] as? Bool) ?? false }
    private func box(_ f: CGRect) -> String { "[\(Int(f.minX)),\(Int(f.minY)) \(Int(f.width))x\(Int(f.height))]" }
    private func host(_ ask: String) -> String {
        let a = root + "/host.ask", d = root + "/host.done", fm = FileManager.default
        try? fm.removeItem(atPath: d)
        try? ask.write(toFile: a + ".tmp", atomically: true, encoding: .utf8); try? fm.moveItem(atPath: a + ".tmp", toPath: a)
        for _ in 0..<300 { if let t = try? String(contentsOfFile: d, encoding: .utf8) { try? fm.removeItem(atPath: d); return t }; nap(0.1) }
        return "no answer"
    }

    // MARK: what is on the page
    struct Item { var kind: XCUIElement.ElementType, label: String, value: String, id: String, frame: CGRect, on: Bool, chosen: Bool, inside: Bool, zone: String = "" }
    private let names: [XCUIElement.ElementType: String] = [.button: "button", .link: "link", .staticText: "text", .image: "image", .slider: "slider", .textView: "field", .textField: "field", .other: "other", .webView: "web", .searchField: "search", .toggle: "toggle", .cell: "cell", .table: "table", .menuItem: "menuitem"]
    private func gather(_ e: XCUIElementSnapshot, _ out: inout [Item], _ inside: Bool = false, skipWeb: Bool = false, zone: String = "") {
        let own = e.label.components(separatedBy: ", ").first ?? ""   // Safari adds ", navigation" or ", region" to a landmark's name
        let zone = ["Site", "The five experiments", "Contents"].contains(own) && e.elementType != .staticText && e.elementType != .button && e.elementType != .link ? own : zone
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
        for _ in 0..<3 { if let s = try? webview().snapshot() { gather(s, &out); if !out.isEmpty { return out } }; nap(0.4) }
        return out
    }
    /// The open menu alone: its own branch of the tree, so that a long essay behind it costs no time.
    private func sheet(_ z: String) -> [Item] {
        for _ in 0..<2 {
            let q = webview().descendants(matching: .other).matching(NSPredicate(format: "label == %@ OR label BEGINSWITH %@", z, z + ", ")).firstMatch
            if q.exists, let s = try? q.snapshot() { var out: [Item] = []; gather(s, &out, zone: z); if !out.isEmpty { return out } }; nap(0.3)
        }
        return []
    }
    private var kept: CGRect?
    private func clearNow() -> CGRect { if let k = kept { return k }; let c = clearPart(); kept = c; return c }
    private func chrome() -> [Item] { var out: [Item] = []; if let s = try? safari.snapshot() { gather(s, &out, skipWeb: true) }; return out }
    private var window: CGRect { duoOpen ? webview().frame : safari.frame }
    /// The part of the window that no bar of Safari lies on, and no keyboard.
    private var barTop: CGFloat = 0, barFoot: CGFloat = 0, barsAt = Date.distantPast
    private func clearPart(_ fresh: Bool = true) -> CGRect {
        let w = window; var top = w.minY, foot = w.maxY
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
        let from = CGPoint(x: w.minX + w.width * (wide ? 0.88 : w.width / w.height > 0.62 ? min(x, 0.72) : x), y: d < 0 ? c.maxY - (wide ? 90 : 20) : c.minY + 20)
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

    // MARK: brief 21, the cards by the page's own word (spy.js on the copy)
    private func cardsNow() -> (inner: Double, band: Double, y: Double, scale: Double, cards: [(top: Double, high: Double, state: String)])? {
        for _ in 0..<12 {
            let a = host("where").split(separator: " ").map(String.init)
            if a.count >= 7, a[0] == "ok", let wide = Double(a[1]), let inner = Double(a[2]), let band = Double(a[3]), let y = Double(a[4]) {
                let list: [(top: Double, high: Double, state: String)] = a[6].split(separator: ";").compactMap { t in let v = t.split(separator: ",").map(String.init); guard v.count == 3, let x = Double(v[0]), let h = Double(v[1]) else { return nil }; return (top: x, high: h, state: v[2]) }
                if !list.isEmpty { return (inner: inner, band: band, y: y, scale: Double(window.width) / max(1, wide), cards: list) }
            }
            nap(0.3)
        }
        return nil
    }
    private func pull(_ dy: Double, secs: Double, hold: Double, wait: Bool = true) {   // points; below 0 the page goes up
        let w = window, h = Double(w.height), most = h * 0.6, d = max(-most, min(most, dy))
        let a = CGPoint(x: w.midX, y: w.minY + CGFloat(h * (d < 0 ? 0.78 : 0.3))), b = CGPoint(x: a.x, y: a.y + CGFloat(d))
        if hold > 0 || duoOpen || XCUIDevice.shared.orientation.isLandscape { point(a).press(forDuration: 0.03, thenDragTo: point(b), withVelocity: XCUIGestureVelocity(rawValue: max(80, abs(d) / max(0.05, secs))), thenHoldForDuration: hold); return }
        _ = fingers([path(a, b, start: 0, rest: 0, secs: secs, hold: hold)]); if wait { nap(secs + hold + 0.15) }
    }

    /// What the picture of the screen shows at the Menu button's place: the three lines, the red cross, or neither.
    private func burgerNow() -> (String, String) {
        let i = XCUIScreen.main.screenshot().image; guard let c = i.cgImage else { return ("?", "") }
        let w = window, k = Double(c.width) / Double(i.size.width), top = Double(w.minY) + (w.height < 700 ? 20 : 62)
        let r = CGRect(x: (Double(w.maxX) - 45) * k, y: (top + 3) * k, width: 40 * k, height: 40 * k)
        guard let q = c.cropping(to: r) else { return ("?", "") }
        let W = q.width, H = q.height; var px = [UInt8](repeating: 0, count: W * H * 4)
        guard let g = CGContext(data: &px, width: W, height: H, bitsPerComponent: 8, bytesPerRow: W * 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return ("?", "") }
        g.draw(q, in: CGRect(x: 0, y: 0, width: W, height: H)); var red = 0, dark = 0, pale = 0
        for j in stride(from: 0, to: px.count, by: 4) { let a = Int(px[j]), b = Int(px[j + 1]), d = Int(px[j + 2]); if a > 150 && b < 110 && d < 110 { red += 1 } else if a + b + d < 480 { dark += 1 } else if a + b + d > 690 { pale += 1 } }
        let A = Double(W * H) / 1000, R = Int(Double(red) / A), D = Int(Double(dark) / A), P = Int(Double(pale) / A)   // in thousandths of the place
        return (P < 800 ? "no band" : R >= 12 ? "open" : D >= 20 && D < 110 ? "closed" : "no band", "(\(R) \(D) \(P))")
    }
    private func press(_ tool: String, _ p: CGPoint, _ s: [String: Any]) -> String {
        switch tool {
        case "press": point(p).press(forDuration: num(s, "secs", 0.07)); return ""
        case "raw": let d = num(s, "secs", 0.07); let r = fingers([[[0, p.x, p.y], [d, p.x, p.y]]]); nap(d + 0.05); return r == "asked" ? "" : r
        case "thumb":   // as a thumb: it comes down, rolls by two points, and goes
            let r = fingers([[[0, p.x, p.y], [0.04, p.x + 0.7, p.y + 0.6], [0.08, p.x + 1.4, p.y + 1.3], [0.11, p.x + 1.6, p.y + 1.6]]]); nap(0.2); return r == "asked" ? "" : r
        case "element": let b = webview().buttons.matching(NSPredicate(format: "label == 'Menu' OR label == 'Close menu'")).firstMatch; let f = b.frame; b.tap(); return "its frame in the list \(box(f))"
        case "mouse": return host("click \(p.x) \(p.y) \(Int(num(s, "secs", 0.07) * 1000)) \(window.width) \(window.height)")
        default: point(p).tap(); return ""
        }
    }

    // MARK: steps
    private func run(_ s: [String: Any]) {
        let verb = s["do"] as? String ?? "shot", name = s["name"] as? String ?? verb
        issues = []; let t0 = Date()
        var text = perform(verb, s, name)
        let ms = Int(Date().timeIntervalSince(t0) * 1000)
        if let f = filmStart { text += String(format: " | film %.2f to %.2f s", t0.timeIntervalSince(f), Date().timeIntervalSince(f)) }
        let burst = Int(num(s, "burst", 0))
        if burst > 0 { for i in 1...burst { shot(name + String(format: "-b%02d", i)); nap(num(s, "gap", 0.1)) } }
        nap(num(s, "settle", 0.6))
        if yes(s, "shot") { shot(name) }
        if yes(s, "list") { list(name) }
        if !issues.isEmpty { text += " | XCTest: " + issues.joined(separator: " / ") }
        say(String(format: "%03d", count) + " \(verb) [\(name)] \(ms) ms: \(text)")
    }
    private func list(_ name: String, all: Bool = false) {
        let w = window, c = clearPart(), p = page()
        say("    LIST [\(name)] window \(box(w)) clear \(box(c)) web \(box(webview().frame)) things \(p.count)")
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

    private var titles: [String] = []
    /// The line under the large picture: its frame and the picture's number, and in words whether the name and the picture on show are that number's own.
    private func markerNow(_ p: [Item]) -> ((CGRect, Int)?, String) {
        guard let i = p.first(where: { $0.label.hasPrefix("Where you are in the collection") }), let n = i.value.components(separatedBy: CharacterSet.decimalDigits.inverted).first(where: { !$0.isEmpty }).flatMap({ Int($0) }) else { return (nil, "no marker on the page") }
        let want = n <= titles.count ? titles[n - 1] : "?", w = window
        let names = p.filter { $0.frame.intersects(w) && $0.frame.width > 20 && $0.kind == .staticText && !$0.label.hasPrefix("Picture ") && $0.label.count > 3 && want.replacingOccurrences(of: " ", with: "").contains(String($0.label.filter { !"“” ".contains($0) }.prefix(9))) }, pic = p.first { ($0.id == "Zoom the picture" || $0.label.hasPrefix("Zoom") || $0.label.contains(want)) && $0.frame.height > 80 }
        return ((i.frame, n), "\(i.value), line \(box(i.frame)), \(names.isEmpty ? "NOT ITS NAME, which is '\(want)'" : "its name '\(names[0].label.prefix(40))'"), picture '\(pic?.label.prefix(60) ?? "?")'")
    }

    private func perform(_ verb: String, _ s: [String: Any], _ name: String) -> String {
        switch verb {
        case "burger":   // the Menu button, at its known place at the right of the site's band: no search through the page
            let b = webview().buttons.matching(NSPredicate(format: "label == 'Menu' OR label == 'Close menu'")).firstMatch; guard b.waitForExistence(timeout: 6) else { return "NOT FOUND Menu" }
            let i = Item(kind: .button, label: b.label, value: "", id: "", frame: b.frame, on: true, chosen: false, inside: false)
            kept = nil; let c = clearNow(); if i.frame.midY < c.minY { return "THE BAND IS AWAY \(line(i)), clear \(box(c))" }
            point(CGPoint(x: i.frame.midX, y: i.frame.midY)).tap(); return "tap \(line(i)), clear part \(box(c))"
        case "open", "live":
            kept = nil
            let t = s["path"] as? String ?? ""
            let r = host((verb == "open" ? "browse " : "live ") + t)
            _ = safari.wait(for: .runningForeground, timeout: 15)
            if let h = s["has"] as? String { return "\(t): \(r), " + (find(["has": h, "wait": 20]) == nil ? "NOT SHOWN '\(h)'" : "there: '\(h)'") }
            return "\(t): \(r)"
        case "inapp":   // the same page in a web view set as the app's own
            safari = XCUIApplication(); safari.launchEnvironment["DUET_PAGE"] = "http://127.0.0.1:\(port)/" + (s["path"] as? String ?? ""); safari.launch()
            return find(["has": s["has"] as? String ?? "", "wait": 20]) == nil ? "NOT SHOWN" : "shown in the small app's web view"
        case "insafari": safari.terminate(); safari = XCUIApplication(bundleIdentifier: "com.apple.mobilesafari"); safari.activate(); return "back to Safari"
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
            else if verb == "twice" { let g = num(s, "gapp", 0.12); let r = fingers([[[0, c.x, c.y], [0.05, c.x, c.y]], [[0.05 + g, c.x, c.y], [0.1 + g, c.x, c.y]]]); nap(0.3 + g); return "two quick taps (\(r)) on \(line(i))\(note)" }
            else { point(c).tap() }
            return "\(verb) \(line(i))\(note)"
        case "holdwords":   // a finger rests on a long piece of plain text
            let c = clearPart(); guard let i = page().first(where: { $0.kind == .staticText && !$0.inside && $0.label.count > 90 && $0.frame.height > 50 && $0.frame.midY > c.minY + 40 && $0.frame.midY < c.maxY - 40 }) else { return "NOT FOUND a long text" }
            point(CGPoint(x: i.frame.minX + i.frame.width * 0.4, y: i.frame.midY)).press(forDuration: num(s, "seconds", 1.1)); return "held \(line(i))"
        case "tapxy": let p = part(num(s, "x", 0.5), num(s, "y", 0.5)); point(p).tap(); return "tapped at \(Int(p.x)),\(Int(p.y))"
        case "seq":     // several things one after another in one breath: raw taps at given seconds, on places read before the first (or kept by "spot")
            var all: [[[Double]]] = [], last = 0.0; let p = page()
            for q in s["taps"] as? [[String: Any]] ?? [] {
                var at = CGPoint.zero
                if let k = q["spot"] as? String { guard let c = spots[k] else { return "NO SPOT \(k)" }; at = c } else { let r = match(q, p), n = Int(num(q, "nth", 0)); guard r.count > n else { return "NOT FOUND \(spec(q))" }; at = CGPoint(x: r[n].frame.midX, y: r[n].frame.midY) }
                at.x += num(q, "ox", 0); at.y += num(q, "oy", 0); let t = num(q, "at", 0)
                if q["dy"] != nil { all.append(path(at, CGPoint(x: at.x, y: at.y + num(q, "dy", 0)), start: t, rest: 0, secs: num(q, "secs", 0.2), hold: 0)); last = max(last, t + num(q, "secs", 0.2)) } else { all.append([[t, at.x, at.y], [t + num(q, "for", 0.05), at.x, at.y]]); last = max(last, t + 0.1) }
            }
            if yes(s, "apart") {   // each finger an event of its own, sent at its second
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
            guard let i0 = find(s) else { return "NOT FOUND \(spec(s))" }; var i = i0, note = ""; if yes(s, "bring") { (_, note) = bring(s, i0); nap(0.9); i = find(s) ?? i0 }; spots[k] = CGPoint(x: i.frame.midX, y: i.frame.midY); return "\(k): \(line(i))\(note)"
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
        case "rotate":
            kept = nil; let o: [String: UIDeviceOrientation] = ["portrait": .portrait, "left": .landscapeLeft, "right": .landscapeRight]
            XCUIDevice.shared.orientation = o[s["to"] as? String ?? "portrait"] ?? .portrait; return "turned to \(s["to"] ?? "")"
        case "duo":
            kept = nil; guard let pose = NSClassFromString("AMDuetPose") as? NSObject.Type else { return "no pose helper" }
            _ = pose.perform(NSSelectorFromString("pose:"), with: NSNumber(value: num(s, "degrees", 180))); duoOpen = num(s, "degrees", 180) > 90
            return "hinge \(num(s, "degrees", 180)), window \(box(window)), \(XCUIScreen.screens.count) screens"
        case "words": return ((NSClassFromString("AMDuetFinger") as? NSObject.Type)?.perform(NSSelectorFromString("words"))?.takeUnretainedValue() as? String) ?? "none"
        case "home": XCUIDevice.shared.press(.home); return "Home Screen"
        case "front": safari.activate(); return "Safari in front, state \(safari.state.rawValue)"
        case "app": let a = XCUIApplication(bundleIdentifier: s["id"] as? String ?? "com.apple.Preferences"); a.activate(); return "another app, state \(a.state.rawValue)"
        case "quit": safari.terminate(); return "Safari closed"
        case "lock":
            let l = NSSelectorFromString("pressLockButton"); guard XCUIDevice.shared.responds(to: l) else { return "no lock button" }
            XCUIDevice.shared.perform(l); return "lock button"
        case "unlock":
            XCUIDevice.shared.press(.home); nap(1); let w = board.frame
            board.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.995)).press(forDuration: 0.05, thenDragTo: board.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3))); nap(1.2); _ = w
            return "unlocked, Safari state \(safari.state.rawValue)"
        case "film": let r = host("film \((dir as NSString).lastPathComponent) \(name)"); filmStart = Date(); return r
        case "cut": let r = host("cut"); filmStart = nil; return r
        case "host": return host(s["ask"] as? String ?? "")
        case "mark": marks[s["as"] as? String ?? "m"] = page().filter { !$0.inside }; return "marked"
        case "moved":   // what stands elsewhere than at the mark
            let was = marks[s["as"] as? String ?? "m"] ?? [], now = page().filter { !$0.inside }; var out: [String] = []
            for a in was where !a.label.isEmpty { guard let b = now.first(where: { $0.label == a.label && $0.kind == a.kind }) else { out.append("GONE '\(a.label.prefix(40))'"); continue }
                let dx = b.frame.minX - a.frame.minX, dy = b.frame.minY - a.frame.minY; if abs(dx) > 1 || abs(dy) > 1 || abs(b.frame.height - a.frame.height) > 1 { out.append("'\(a.label.prefix(30))' by \(Int(dx)),\(Int(dy)) high \(Int(a.frame.height))>\(Int(b.frame.height))") } }
            return out.isEmpty ? "nothing moved" : "MOVED " + out.prefix(14).joined(separator: " ; ")
        case "speak":   // the things at which VoiceOver stops, in its order
            guard let sp = NSClassFromString("AMDuetSpeak") as? NSObject.Type else { return "none" }
            let ready = (sp.perform(NSSelectorFromString("start"))?.takeUnretainedValue() as? String) ?? "none"
            guard let snap = try? webview().snapshot() else { return "no page" }
            var n = 0
            func go(_ e: XCUIElementSnapshot) {
                if n > 110 { return }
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
                func seek(_ e: XCUIElementSnapshot, _ whole: Bool) { if hit != nil { return }; if e.elementType != .staticText && e.frame.height < 120 && e.label.replacingOccurrences(of: "\u{00A0}", with: " ").hasPrefix(want) && (!whole || e.label.count == want.count) && !e.label.isEmpty { hit = e; return }; e.children.forEach { seek($0, whole) } }
                if let snap = try? webview().snapshot() { seek(snap, true); if hit == nil { seek(snap, false) } }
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
        // Brief 21: the nine cards of Aldous Finch
        case "where": return host("where")
        case "spy": return host("spy \(name)")
        case "middle":  // what stands in the middle of the window, and how far the page's first words are above it
            let w = window, p = page().filter { $0.frame.width > 1 && $0.frame.height > 1 && $0.frame.height < w.height * 1.2 && !$0.label.isEmpty && [.staticText, .image, .link, .button].contains($0.kind) && $0.zone != "Site" }
            var words = ""
            for k in [0.35, 0.5, 0.65] {
                let y = w.minY + w.height * k
                func off(_ i: Item) -> CGFloat { i.frame.minY <= y && i.frame.maxY >= y ? 0 : min(abs(i.frame.minY - y), abs(i.frame.maxY - y)) }
                if let i = p.min(by: { (off($0), $0.frame.height) < (off($1), $1.frame.height) }) { words += " | \(k): '\(i.label.prefix(56))' at \(Int(i.frame.minY))" }
            }
            return "MIDDLE page top at \(Int(p.first?.frame.minY ?? 0)), its end at \(Int(p.map(\.frame.maxY).max() ?? 0))\(words)"
        case "goto":    // by flicks to a part of the whole page, as a reader who knows where to
            let goal = num(s, "part", 0.66), high = Double(window.height); var n = 0, each = high * 2.5
            func stand() -> (at: Double, long: Double) {
                let f = page().map(\.frame).filter { $0.width > 1 && $0.height > 1 }, top = Double(f.map(\.minY).min() ?? 0), end = Double(f.map(\.maxY).max() ?? 0)
                return (at: Double(window.midY) - top, long: max(1, end - top))
            }
            var z = stand()
            for _ in 0..<16 {
                let left = goal * z.long - z.at
                if abs(left) < high * 1.2 { break }
                let some = max(1, min(7, Int(abs(left) / each * 0.7)))
                for _ in 0..<some { pull(left > 0 ? -high * 0.55 : high * 0.55, secs: 0.09, hold: 0); nap(0.35); n += 1 }
                nap(1.8); let y = stand(); each = max(150, abs(y.at - z.at) / Double(some)); z = y
            }
            return "at \(String(format: "%.2f", z.at / z.long)) of \(Int(z.long)) points after \(n) flicks"
        case "pull": pull(num(s, "dy", -300), secs: num(s, "secs", 0.5), hold: num(s, "hold", 0.25)); return "pulled \(Int(num(s, "dy", -300)))"
        case "park":    // card n (0 to 8) with a part of it in sight at the foot or at the top of the window; "act": brings it on quickly and does something so many seconds after the finger was sent
            let k = Int(num(s, "card", 0)), foot = (s["edge"] as? String ?? "foot") == "foot", part = num(s, "part", 0.5); var lost = 10.0
            for _ in 0..<26 {
                guard let c = cardsNow(), c.cards.count > k else { return "NO CARDS: \(host("where"))" }
                let me = c.cards[k], goal = foot ? c.inner - part * me.high : -(1 - part) * me.high, left = goal - me.top   // below 0: the page goes up
                let short = part * me.high + 46, most = c.inner * (foot ? 0.5 : 0.45)
                if abs(left) > short + 24 && abs(left) > 60 {   // on the way: the last stop has the card still out of sight
                    let step = min(most, max(30, abs(left) - short)) * (left < 0 ? -1 : 1)
                    if abs(left) > c.inner * 4 { pull(left < 0 ? -c.inner * 0.55 * c.scale : c.inner * 0.55 * c.scale, secs: 0.12, hold: 0); nap(abs(left) > c.inner * 7 ? 0.5 : 1.5); nap(0.5); continue }
                    pull((step + (step < 0 ? -lost : lost)) * c.scale, secs: 0.4, hold: 0.2); nap(0.45)
                    if let z = cardsNow(), z.cards.count > k { let went = z.cards[k].top - me.top; let was = abs(step) + lost - abs(went); if was > -5 && was < 45 { lost = was } }
                    continue
                }
                let dy = (left + (left < 0 ? -lost : lost)) * c.scale
                if let act = s["act"] as? String {
                    let more = (left < 0 ? -1.0 : 1.0) * (0.75 - part) * me.high * c.scale, t0 = Date()
                    pull(dy + more, secs: 0.22, hold: 0, wait: false); nap(num(s, "after", 0.35) - Date().timeIntervalSince(t0)); let a = Date().timeIntervalSince(t0)
                    switch act { case "home": XCUIDevice.shared.press(.home); case "app": XCUIApplication(bundleIdentifier: "com.apple.Preferences").activate(); default: XCUIDevice.shared.orientation = ["left": .landscapeLeft, "right": .landscapeRight][act] ?? .portrait }
                    return "card \(k) brought on, \(act) from \(String(format: "%.2f to %.2f", a, Date().timeIntervalSince(t0))) s"
                }
                pull(dy, secs: num(s, "secs", 0.45), hold: 0.3)
                let bursts = Int(num(s, "watch", 0)); if bursts > 0 { for j in 0..<bursts { shot(name + String(format: "-w%02d", j)) } } else { nap(0.5) }
                guard let z = cardsNow(), z.cards.count > k else { return "parked, no word" }
                let q = z.cards[k], seen = max(0, min(z.inner, q.top + q.high) - max(0, q.top)) / q.high
                return "card \(k) \(me.state) high \(Int(q.high)), wanted \(part) at the \(foot ? "foot" : "top"): in sight \(String(format: "%.2f", seen)), top \(Int(q.top)) of \(Int(z.inner)), band \(Int(z.band)), lost \(Int(lost))"
            }
            return "NOT PARKED \(host("where"))"
        case "readon":  // reads on at a steady pace until the last card is above the window: step in windows, a pause after each
            var n = 0
            while n < Int(num(s, "most", 60)) {
                guard let c = cardsNow(), let l = c.cards.last else { return "NO CARDS" }
                if l.top + l.high < 40 { break }
                n += 1; pull(-num(s, "step", 0.55) * c.inner * c.scale, secs: num(s, "secs", 0.45), hold: num(s, "hold", 0.12)); nap(num(s, "pause", 1.2))
                if let z = cardsNow(), z.cards.contains(where: { $0.top < z.inner && $0.top + $0.high > 0 }), yes(s, "pics") { shot(name + String(format: "-%02d", n)) }
            }
            return "\(n) pulls, now \(host("where"))"
        case "url": let c = chrome(); return "address '\(c.first { $0.id == "TabBarItemTitle" }?.value ?? "?")' back \(c.first { $0.id == "BackButton" }?.on ?? false)"

        // Brief 22: the Menu button, tried many times without a look through the page's list. The picture of the screen says what came of it.
        case "tries":
            let n = Int(num(s, "times", 10)), tool = s["tool"] as? String ?? "coord", prep = s["prep"] as? String ?? "pull", w = window
            let p = CGPoint(x: w.minX + num(s, "x", 340.5), y: w.minY + num(s, "y", 42.3)), rest = num(s, "rest", 0.9), after = num(s, "after", 1.0)
            var good = 0, all = 0, shut = 0, shuts = 0
            for i in 0..<n {
                if burgerNow().0 == "open" { _ = press(tool, p, s); nap(1); if burgerNow().0 == "open" { _ = press("coord", CGPoint(x: p.x + 5, y: p.y + 3), s); nap(1) } }
                if prep != "none" {
                    let up = prep == "down" ? 0.0 : num(s, "dy", 100)
                    point(part(0.5, 0.72)).press(forDuration: 0.03, thenDragTo: point(part(0.5, 0.45)), withVelocity: 700, thenHoldForDuration: 0.15); nap(1)
                    if up > 0 { let a = part(0.5, 0.35); point(a).press(forDuration: 0.03, thenDragTo: point(CGPoint(x: a.x, y: a.y + CGFloat(up))), withVelocity: XCUIGestureVelocity(rawValue: num(s, "speed", 400)), thenHoldForDuration: num(s, "hold", 0.2)) }
                    nap(rest)
                }
                if yes(s, "look") { _ = page() }
                let a = burgerNow(), t = Date().timeIntervalSince1970, how = press(tool, p, s); nap(after); let b = burgerNow()
                all += 1; let ok = a.0 == "closed" && b.0 == "open"; if ok { good += 1 }
                var more = ""
                if ok {
                    shuts += 1; _ = press(tool, p, s); nap(after); let c = burgerNow(); if c.0 == "closed" || c.0 == "no band" { shut += 1 }; more = ", again: \(c.0) \(c.1)"
                } else {
                    shot(name + "-miss\(i)"); _ = press(tool, p, s); nap(after); let c = burgerNow(); more = ", again at the same place: \(c.0) \(c.1)"
                    if c.0 == "open" { _ = press(tool, p, s); nap(after) } else { shot(name + "-miss\(i)-again") }
                }
                if i == 0 && ok { shot(name + "-ok0") }
                say("      try \(i) \(String(format: "%.3f", t)) \(tool) at \(Int(p.x)),\(Int(p.y)): before \(a.0) \(a.1), after \(b.0) \(b.1)\(more)\(how.isEmpty ? "" : " | \(how)")")
            }
            return "OPENED \(good) of \(all), closed again \(shut) of \(shuts), \(tool) at \(Int(p.x)),\(Int(p.y)), prep \(prep) \(num(s, "dy", 100)), rest \(rest)\(yes(s, "look") ? ", with a look" : "")"
        case "axmenu":  // where the test tool's own list has the Menu button
            let q = webview().buttons.matching(NSPredicate(format: "label == 'Menu' OR label == 'Close menu'")); var o: [String] = []
            for i in 0..<min(4, q.count) { let b = q.element(boundBy: i); o.append("'\(b.label)' \(box(b.frame)) \(b.isHittable ? "hittable" : "NOT hittable")") }
            return "in the list: \(o.joined(separator: " ; ")); the picture says \(burgerNow())"

        // The Stitched Movie
        case "change":  // a tap on the thing that comes and goes; ox, oy in points
            guard let k = s["pic"] as? String, let i = picture14() else { return "NOT FOUND the picture" }
            let w = window, short = w.height <= 520 && w.width >= 560, c = change(k, i.frame, narrow: w.width <= 760 && !short), p = CGPoint(x: c.x + num(s, "ox", 0), y: c.y + num(s, "oy", 0))
            if s["seconds"] != nil { point(p).press(forDuration: num(s, "seconds", 1.5)) } else { point(p).tap() }
            return "\(k): picture \(box(i.frame)), finger at \(Int(p.x)),\(Int(p.y))"

        // Still Point, one picture large: the round marker under it
        case "titles": titles = s["all"] as? [String] ?? []; return "\(titles.count) titles"
        case "marker": return markerNow(page()).1
        case "grip":    // a finger takes the marker and carries it. to: a picture; past: so many points past the right (or, below 0, the left) end; dx, dy; ox, oy: where on the marker; turn: the device turns with the finger down
            let p = page(); guard let (f, n) = markerNow(p).0 else { return "NOT FOUND the marker" }
            let run = f.width - 34, y0 = f.minY + 16.5, x0 = f.minX + 17 + run * CGFloat(n - 1) / 98, a = CGPoint(x: x0 + num(s, "ox", 0), y: y0 + num(s, "oy", 0))
            var b = CGPoint(x: a.x + num(s, "dx", 0), y: a.y + num(s, "dy", 0))
            if s["to"] != nil { b.x = f.minX + 17 + run * CGFloat(num(s, "to", 1) - 1) / 98 }
            if s["past"] != nil { let q = num(s, "past", 0); b.x = q > 0 ? min(f.maxX + q, window.maxX - 3) : max(f.minX + q, window.minX + 3) }
            let ox = a.x - x0, reach: CGFloat = (n == 1 && ox < 0) || (n == 99 && ox > 0) ? 28 : 22, off = abs(ox) <= reach ? -ox : 0
            let secs = num(s, "secs", 0.5), h = num(s, "hold", 0.12), via = (s["via"] as? [[NSNumber]] ?? []).map { CGPoint(x: a.x + $0[0].doubleValue, y: a.y + $0[1].doubleValue) }; var r = ""
            if let to = s["turn"] as? String {
                r = fingers([path(a, b, start: 0, secs: 0.5, hold: 3)]); nap(1.0); shot(name + "-before-the-turn"); XCUIDevice.shared.orientation = ["left": .landscapeLeft, "right": .landscapeRight][to] ?? .portrait; nap(1.4); shot(name + "-turned"); nap(2.2); shot(name + "-let-go")
                return "from \(n), turned to \(to) with the finger down (\(r)): \(markerNow(page()).1)"
            }
            if duoOpen || yes(s, "plain") || XCUIDevice.shared.orientation.isLandscape { point(a).press(forDuration: 0.06, thenDragTo: point(b), withVelocity: XCUIGestureVelocity(rawValue: max(80, Double(hypot(b.x - a.x, b.y - a.y)) / secs)), thenHoldForDuration: h) }
            else { r = fingers([path(a, b, start: 0, secs: secs, hold: h, via: via)]); if yes(s, "mid") { nap(0.06 + secs + min(h, 0.4)); shot(name + "-held"); nap(max(0, h - 0.4) + 0.3) } else { nap(0.1 + secs + h) } }
            nap(num(s, "after", 0.9))
            let place = min(run + 17, max(17, b.x + off - f.minX)), want = Int(((place - 17) / run * 98).rounded()) + 1, z = markerNow(page())
            return "from \(n) at \(Int(a.x)),\(Int(a.y)) to \(Int(b.x)),\(Int(b.y)) \(r), finger let go at \(want): \(z.1) \(z.0 == nil ? "WRONG, THE VIEW IS GONE" : z.0!.1 == want ? "right" : "WRONG by \(z.0!.1 - want)")\(z.1.contains("NOT ITS NAME") ? " WRONG NAME" : "")"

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

    // MARK: pictures
    private let writer = DispatchQueue(label: "duet.pictures", qos: .userInitiated)
    private func shot(_ name: String) {
        count += 1; let number = count, dir = self.dir, all = XCUIScreen.screens
        let img = duoOpen && all.count > 1 ? all.map { $0.screenshot().image }.max { $0.size.width * $0.size.height * $0.scale < $1.size.width * $1.size.height * $1.scale }! : XCUIScreen.main.screenshot().image
        writer.async {
            let long = max(img.size.width, img.size.height) * img.scale, k = min(1, 1600 / long), size = CGSize(width: img.size.width * img.scale * k, height: img.size.height * img.scale * k)
            let f = UIGraphicsImageRendererFormat(); f.scale = 1; f.opaque = true
            let small = UIGraphicsImageRenderer(size: size, format: f).image { _ in img.draw(in: CGRect(origin: .zero, size: size)) }
            let safe = name.replacingOccurrences(of: "[^A-Za-z0-9._-]", with: "-", options: .regularExpression)
            try? small.jpegData(compressionQuality: 0.8)?.write(to: URL(fileURLWithPath: dir + "/" + String(format: "%03d-", number) + safe + ".jpg"))
        }
    }
}
