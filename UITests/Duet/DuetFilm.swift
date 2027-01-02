import XCTest

/// duet/app26: Home's cards beside the website's. One film for each card: at rest, under a finger, opening, open for a minute, the change to
/// another card, closing. The same hand on the app and on the site's copy in this simulator's Safari. Times in the log are seconds of the film.
final class DuetFilm {
    private let board = XCUIApplication(bundleIdentifier: "com.apple.springboard"), safari = XCUIApplication(bundleIdentifier: "com.apple.mobilesafari")
    var app: XCUIApplication!
    private let say: (String) -> Void, shot: (String) -> Void, host: (String) -> String, film: (String) -> String
    private var t0 = Date()
    init(say: @escaping (String) -> Void, shot: @escaping (String) -> Void, host: @escaping (String) -> String, film: @escaping (String) -> String) { self.say = say; self.shot = shot; self.host = host; self.film = film }
    private func nap(_ t: Double) { if t > 0 { RunLoop.current.run(until: Date().addingTimeInterval(t)) } }
    private func num(_ s: [String: Any], _ k: String, _ d: Double) -> Double { (s[k] as? NSNumber)?.doubleValue ?? d }
    private var now: String { String(format: "%.2f", Date().timeIntervalSince(t0)) }
    static let titles = ["Still Point Gallery", "Can Artificial Minds Feel", "Artificial Minds and the Law", "Who Learns Faster", "A Likely Story", "A Talking Machine of Your Own", "Who Killed Aldous Finch",
                         "How Attention Works", "The AI-Future Canon", "Your Order Is on the Truck", "Folding a Protein", "Same Camera, New Lens"]
    private var W: CGRect { board.frame }
    /// A point of the whole screen, on the app in front.
    private func pt(_ web: Bool, _ p: CGPoint) -> XCUICoordinate { let a: XCUIApplication = web ? safari : app, f = a.frame; return a.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: p.x - f.minX, dy: p.y - f.minY)) }
    private func band(_ web: Bool, _ n: Int) -> CGRect? {
        if web {
            let q = safari.webViews.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", DuetFilm.titles[n - 1])).firstMatch
            return q.exists ? q.frame : nil
        }
        let q = app.descendants(matching: .any).matching(identifier: "band-\(n)").firstMatch
        return q.exists ? q.frame : nil
    }
    private func drag(_ web: Bool, _ x: Double, _ y: Double, _ dy: Double) {
        pt(web, CGPoint(x: x, y: y)).press(forDuration: 0.03, thenDragTo: pt(web, CGPoint(x: x, y: y + dy)), withVelocity: XCUIGestureVelocity(rawValue: 500), thenHoldForDuration: 0.25); nap(0.9)
    }
    /// Brings band n to where a finger can reach it, away from the bars.
    private func reach(_ web: Bool, _ n: Int, _ lo: Double = 0.2, _ hi: Double = 0.66) -> CGRect? {
        for _ in 0..<14 {
            guard let f = band(web, n) else { nap(0.5); continue }
            let h = Double(W.height), y = Double(f.midY)
            if y > h * lo && y < h * hi && f.height > 8 { return f }
            let d = max(-h * 0.4, min(h * 0.4, h * (lo + hi) / 2 - y)), was = y
            drag(web, Double(f.midX), d < 0 ? h * 0.72 : h * 0.3, d)
            if let g = band(web, n), abs(Double(g.midY) - was) < 2 { return y > h * 0.09 && y < h * 0.97 ? g : nil }   // the list is at its end
        }
        return nil
    }
    private func openNow(_ web: Bool) -> Int? {   // the website alone says which one is open
        for n in 1...12 { let q = safari.webViews.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", DuetFilm.titles[n - 1])).firstMatch; if q.exists, q.frame.height < 58, q.frame.height > 50 { return n } }
        return nil
    }
    private func close(_ web: Bool, _ n: Int, columns: Bool) -> String {
        if !web { let l = app.buttons["bar-title"].firstMatch; guard l.exists else { return "NO LOGO" }; let f = l.frame; let a = now; pt(false, CGPoint(x: f.midX, y: f.midY)).press(forDuration: 0.06); return "logo \(a) to \(now)" }
        if columns { let a = now; pt(true, CGPoint(x: Double(W.width) * 0.12, y: Double(W.height) * 0.72)).press(forDuration: 0.06); return "beside the cards \(a) to \(now)" }
        guard let f = band(true, n) else { return "NO BAND" }
        if f.midY < 110 { drag(true, Double(f.midX), Double(W.height) * 0.3, 190) }
        guard let g = band(true, n) else { return "NO BAND" }
        let a = now; pt(true, CGPoint(x: g.midX, y: g.minY + 26)).press(forDuration: 0.06); return "its strip \(a) to \(now)"
    }
    private func browse(_ wait: Double) -> String {
        safari.terminate(); nap(0.6); let went = host("browse index.html"); _ = safari.webViews.firstMatch.waitForExistence(timeout: 20); nap(wait)
        for b in ["Continue", "Not Now", "Close"] { let e = safari.buttons[b].firstMatch; if e.exists, e.isHittable, e.frame.minY > W.height * 0.3 { e.tap(); nap(1) } }
        return went
    }
    func perform(_ verb: String, _ s: [String: Any], _ name: String) -> String {
        let web = (s["web"] as? Bool) ?? false, columns = (s["columns"] as? Bool) ?? false
        switch verb {
        case "f-browse": return browse(num(s, "wait", 5))
        case "f-probe":   // what this simulator tells a page: a pointer, motion, width
            safari.terminate(); nap(0.5); _ = host("browse duet-probe.html"); _ = safari.webViews.firstMatch.waitForExistence(timeout: 20); nap(3)
            func words() -> String { safari.webViews.staticTexts.allElementsBoundByIndex.prefix(12).map(\.label).joined(separator: " | ") }
            let a = words(); pt(true, CGPoint(x: W.midX, y: W.midY)).hover(); nap(1); let b = words(); pt(true, CGPoint(x: W.midX + 60, y: W.midY + 40)).hover(); nap(1)
            return "first: \(a) ;; with the pointer: \(b) ;; \(words())"
        case "f-arrive":  // the page comes up in Safari, filmed from before
            var out: [String] = []
            for i in 1...Int(num(s, "n", 3)) {
                safari.terminate(); nap(0.6); let got = film(name + "-\(i)"); t0 = Date(); nap(0.4); let a = now; _ = host("browse index.html"); nap(num(s, "secs", 5)); _ = host("cut"); out.append("\(a)\(got.hasPrefix("ok") ? "" : " NO FILM")")
            }
            return "asked for the page at " + out.joined(separator: ", ")
        case "f-first":   // Home's first picture with no opening over it: the app ended on Latest, started again, then a tap on Home
            var out: [String] = []
            for i in 1...Int(num(s, "n", 3)) {
                app.buttons["Latest"].firstMatch.tap(); nap(2); app.terminate(); nap(0.5); app.launch(); nap(3)
                let got = film(name + "-\(i)"); t0 = Date(); nap(0.6); let a = now; app.buttons["Home"].firstMatch.tap(); nap(num(s, "secs", 3)); _ = host("cut"); out.append("\(a)\(got.hasPrefix("ok") ? "" : " NO FILM")")
            }
            return "tapped Home at " + out.joined(separator: ", ")
        case "f-card":
            let n = Int(num(s, "n", 1)), next = Int(num(s, "next", 0)), secs = num(s, "secs", 62), lo = num(s, "lo", 0.2), hi = num(s, "hi", 0.66)
            if web && !columns { for _ in 0..<2 { if let o = openNow(true) { _ = close(true, o, columns: false); nap(1.5) } } }
            guard var f = reach(web, n, lo, hi) else { return "NOT FOUND band \(n)" }; nap(0.8)
            let got = film(name); t0 = Date(); if !got.hasPrefix("ok") { say("      NO FILM \(got)") }
            nap(num(s, "rest", 2))
            f = band(web, n) ?? f
            var log = "band [\(Int(f.minX)),\(Int(f.minY)) \(Int(f.width))x\(Int(f.height))]; finger \(now)"
            let x = web && !columns ? Double(f.minX) + Double(f.width) * 0.3 : Double(f.midX)
            pt(web, CGPoint(x: x, y: f.midY)).press(forDuration: num(s, "hold", 0.45)); log += " to \(now)"
            nap(secs); log += "; open until \(now)"
            var last = n
            if next > 0 {
                // the next card, where it stands now; a scroll to it if it is out of sight
                if let g = band(web, next), g.midY > W.height * 0.1, g.midY < W.height * (web ? 0.88 : W.width > 700 ? 0.97 : 0.88) { f = g } else if let g = reach(web, next, 0.25, 0.8) { f = g; log += " (scrolled)" } else { log += "; NEXT NOT FOUND" }
                log += "; next card \(next) finger \(now)"
                pt(web, CGPoint(x: web && !columns ? Double(f.minX) + Double(f.width) * 0.3 : Double(f.midX), y: f.midY)).press(forDuration: 0.06); log += " to \(now)"; last = next
                if web && !columns { nap(0.9); if let g = band(true, next), g.height > 58 { log += "; a second tap \(now)"; pt(true, CGPoint(x: Double(g.minX) + Double(g.width) * 0.3, y: g.midY)).press(forDuration: 0.06); log += " to \(now)" } }
                nap(num(s, "after", 3))
            }
            log += "; closed by " + close(web, last, columns: columns); nap(2)
            log += "; end \(now)"; let c = host("cut"); if !c.hasPrefix("ok") { log += " CUT \(c)" }
            return log
        case "f-press":   // a finger on the open card that slides off again, so nothing opens
            let y = num(s, "y", 0.4), x = num(s, "x", 0.5)
            if let o = s["open"] as? NSNumber, let f = reach(web, o.intValue, 0.15, 0.85) { nap(0.8); pt(web, CGPoint(x: Double(f.minX) + Double(f.width) * 0.3, y: f.midY)).press(forDuration: 0.06); nap(2.5) }
            let got = film(name); t0 = Date(); nap(1)
            let p = pt(web, CGPoint(x: Double(W.width) * x, y: Double(W.height) * y)); var log = "finger \(now)"
            p.press(forDuration: 1.0, thenDragTo: p.withOffset(CGVector(dx: 0, dy: -160)), withVelocity: XCUIGestureVelocity(rawValue: 700), thenHoldForDuration: 0.1); log += " to \(now)"; nap(1.2); _ = host("cut")
            return log + (got.hasPrefix("ok") ? "" : " NO FILM")
        case "f-hover":   // the pointer comes onto each band in turn, rests there, and goes
            let got = film(name); t0 = Date(); nap(0.8); var log: [String] = []
            for n in (s["cards"] as? [NSNumber] ?? []).map(\.intValue) {
                guard let f = band(web, n), f.midY > 60, f.midY < W.height - 30 else { log.append("\(n) out of sight"); continue }
                log.append("\(n) at \(now)"); pt(web, CGPoint(x: f.midX, y: f.midY)).hover(); nap(num(s, "secs", 1.6))
            }
            if s["x"] != nil { log.append("point at \(now)"); pt(web, CGPoint(x: Double(W.width) * num(s, "x", 0.7), y: Double(W.height) * num(s, "y", 0.5))).hover(); nap(1.6) }
            log.append("away \(now)"); pt(web, CGPoint(x: Double(W.width) * 0.97, y: Double(W.height) * 0.97)).hover(); nap(1); _ = host("cut")
            return "pointer on " + log.joined(separator: ", ") + (got.hasPrefix("ok") ? "" : " NO FILM")
        default: return "?"
        }
    }
}
