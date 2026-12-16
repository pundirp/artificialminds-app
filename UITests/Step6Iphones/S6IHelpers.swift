import XCTest
import UIKit

/// Step 6 tester iphones: helpers on top of the copied blind/a base (S6IBase2).
class S6IBase3: S6IBase2 {

    let lawTitle = "Artificial Minds and the Law"
    let feelTitle = "Can Artificial Minds Feel"

    func band(_ n: Int) -> XCUIElement { app.descendants(matching: .any)["band-\(n)"].firstMatch }

    func closeIntro() {
        let c = app.buttons["intro-close"].firstMatch
        if c.exists && c.isHittable { c.tap(); sleep(1) }
    }

    // MARK: The visit counter's trace (count-trace)

    func countText() -> String {
        let el = app.staticTexts["count-trace"].firstMatch
        return el.exists ? el.label : "(no count-trace label on this screen)"
    }

    func countLines() -> [String] {
        let el = app.staticTexts["count-trace"].firstMatch
        guard el.exists else { return [] }
        return el.label.split(separator: "\n").dropFirst().map(String.init)
    }

    var countLog: [String] = []

    /// Records the count trace after a step, and a screenshot of the step.
    func countStep(_ step: String) {
        let t = countText()
        let head = t.split(separator: "\n").first.map(String.init) ?? t
        countLog.append("[\(step)] \(head) | lines \(countLines().count)")
        note("count-\(step)", "screen bar '\(barTitle)'\n" + t)
        shot("count-\(step)")
    }

    // MARK: Reader

    /// Seconds until the reader's trace says the cover lifted (or the page is shown), polled every 0.5 s.
    func secondsToShown(_ timeout: Double = 40) -> Double {
        let t0 = Date()
        while Date().timeIntervalSince(t0) < timeout {
            let t = app.staticTexts["reader-trace"].firstMatch
            if t.exists && (t.label.contains("cover lifted") || t.label.contains("state: shown")) { return Date().timeIntervalSince(t0) }
            usleep(500_000)
        }
        return -1
    }

    func searchField() -> XCUIElement { app.textFields["search-field"].firstMatch }

    /// Opens Search (if needed), clears the field and types the query. Returns false when there is no field.
    @discardableResult
    func typeSearch(_ q: String) -> Bool {
        let f = searchField()
        if !f.exists { openSheet("Search") }
        guard f.waitForExistence(timeout: 6) else { note("no-search-field", ""); return false }
        let c = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'clear'")).firstMatch
        if c.exists && c.isHittable { c.tap(); usleep(600_000) }
        f.tap(); usleep(500_000)
        let tip = app.buttons["Continue"].firstMatch
        if tip.exists && tip.isHittable { tip.tap(); usleep(500_000) }
        f.typeText(q)
        sleep(2)
        return true
    }

    func searchRows() -> [XCUIElement] {
        app.buttons.matching(identifier: "search-row").allElementsBoundByIndex
    }

    /// Taps a link (or button) found by its label in the topmost page, after scrolling it into view.
    @discardableResult
    func tapInPage(_ text: String, types: Set<XCUIElement.ElementType> = [.link], tries: Int = 12, name: String) -> Bool {
        guard let f = bringLink(text, types: types, tries: tries) else { note(name + "-not-found", text); shot(name + "-not-found"); return false }
        let before = screenPNG()
        shot(name + "-before")
        tapAt(f)
        judgeTap(name, label: text, before: before, backToTitle: barTitle)
        return true
    }

    /// The end of a page: Contents' last row when there is one, then flicks to the end.
    func toPageEnd() {
        if openContents() {
            let rows = contentsRows()
            if let l = rows.last, tapContentsRow(l) { sleep(3) } else { pullDown(fromY: 0.35) }
        }
        toEnd(70)
    }

    /// Looks for a link on the last screens of a page (the page is at its end); its frame, or nil.
    func linkNearEnd(_ text: String, screens: Int = 5) -> CGRect? {
        for s in 0..<screens {
            let h = screenSize().height
            if let l = onScreen([.link], under: web).first(where: { $0.label.localizedCaseInsensitiveContains(text) && $0.frame.minY > 100 && $0.frame.maxY < h - 80 }) { return l.frame }
            if s < screens - 1 { dragExact(from: 0.3, to: 0.75); sleep(1) }
        }
        return nil
    }

    /// The share sheet after a tap on Share: screenshots only (an element query on a long page takes seconds, which
    /// spoiled the timing in run 3) at 0.5, 1, 2, 3, 5 and 8 s; the sheet's place in the tree is checked once at the end.
    func shareTiming(_ name: String, button: XCUIElement) {
        guard button.exists && button.isHittable else { note(name + "-no-share", "Share not hittable"); return }
        let t0 = Date()
        button.tap()
        var taken: [String] = []
        for t in [0.5, 1, 2, 3, 5, 8] {
            let wait = t - Date().timeIntervalSince(t0)
            if wait > 0 { usleep(UInt32(wait * 1_000_000)) }
            let at = Date().timeIntervalSince(t0)
            shot(name + "-" + String(format: "%.1f", t) + "s")
            taken.append(String(format: "%.1f s asked, taken at %.2f s", t, at))
        }
        let inTree = app.otherElements["ActivityListView"].firstMatch.exists
        note(name + "-time", "shots: " + taken.joined(separator: "; ") + "\nsheet in the tree at the end: \(inTree)")
        sleep(1)
        if app.otherElements["ActivityListView"].firstMatch.exists { dismissShareSheet() }
    }

    /// A command for the Mac (the workflow's host.sh): net-off, net-on, pbpaste. Its answer, or "timeout".
    @discardableResult
    func host(_ cmd: String, wait: Double = 45) -> String {
        guard let d = env["S6_CMD"], !d.isEmpty else { note("host-no-channel", cmd); return "no channel" }
        let id = String(Int(Date().timeIntervalSince1970 * 1000))
        let root = URL(fileURLWithPath: d)
        try? cmd.write(to: root.appendingPathComponent("cmd/\(id).cmd"), atomically: true, encoding: .utf8)
        let out = root.appendingPathComponent("done/\(id).out")
        let end = Date().addingTimeInterval(wait)
        while Date() < end {
            if let s = try? String(contentsOf: out, encoding: .utf8), s.hasSuffix("END\n") {
                say("host \(cmd): " + String(s.replacingOccurrences(of: "\n", with: " / ").prefix(200)))
                return s
            }
            usleep(300_000)
        }
        say("host \(cmd): timeout")
        return "timeout"
    }

    /// What is on the screen, sampled as fast as XCUITest answers for `seconds` (R2-a-02: a flash of Home).
    func probe(_ name: String, _ seconds: Double = 2.5) {
        let t0 = Date()
        var lines: [String] = []
        var last = ""
        while Date().timeIntervalSince(t0) < seconds {
            let t = Date().timeIntervalSince(t0)
            let now = "search-field \(searchField().exists) back \(app.buttons["Back"].firstMatch.exists)"
            if now != last { lines.append(String(format: "%.2f ", t) + now); last = now }
        }
        note(name + "-probe", lines.joined(separator: "\n"))
    }

    /// The texts of the app's screen (labels of static texts and buttons on screen), for the log.
    func screenTexts(_ name: String) {
        note(name + "-texts", describe(onScreen([.staticText, .button, .link]).filter { !$0.label.isEmpty }))
    }

    func keyboardUp() -> Bool { app.keyboards.firstMatch.exists }

    /// Brings enough of an element onto the screen (clear of the bars, the search field and the keyboard) and taps the
    /// middle of what shows: a row taller than the screen at AX5 is never "hittable" as a whole. True when tapped.
    @discardableResult
    func revealTap(_ e: XCUIElement, _ name: String) -> Bool {
        guard e.waitForExistence(timeout: 6) else { note(name + "-missing", ""); return false }
        let sf = searchField()
        if keyboardUp() && sf.exists { sf.typeText("\n"); sleep(1) }
        let s = screenSize()
        for i in 0..<14 {
            let f = e.frame
            var bottom = s.height - 90
            let kb = app.keyboards.firstMatch
            if kb.exists { bottom = min(bottom, kb.frame.minY - 4) }
            let topBound: CGFloat = sf.exists ? max(110, sf.frame.maxY + 50) : 110
            let top = max(f.minY, topBound), low = min(f.maxY, bottom)
            if low - top >= 44 {
                let x = max(12, min(s.width - 12, f.midX))
                say("\(name) revealTap at y \(Int((top + low) / 2)) after \(i) drags, frame \(f)")
                app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: x, dy: (top + low) / 2)).tap()
                return true
            }
            if f.minY > bottom - 44 { dragExact(from: 0.75, to: 0.4) } else { dragExact(from: 0.35, to: 0.7) }
            usleep(700_000)
        }
        note(name + "-not-revealed", "\(e.frame)")
        return false
    }

    /// Taps an element: itself when hittable, else the middle of its part on the screen above the keyboard.
    func safeTap(_ e: XCUIElement, _ name: String = "") {
        guard e.exists else { note("safeTap-missing-\(name)", ""); return }
        if e.isHittable { e.tap(); return }
        let s = screenSize()
        var bottom = s.height - 20
        let kb = app.keyboards.firstMatch
        if kb.exists { bottom = min(bottom, kb.frame.minY - 4) }
        let f = e.frame
        let top = max(f.minY, 60), low = min(f.maxY, bottom)
        if low > top + 8 {
            let x = max(10, min(s.width - 10, f.midX))
            app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: x, dy: (top + low) / 2)).tap()
        } else { note("safeTap-offscreen-\(name)", "\(f)") }
    }

    /// Links in the pages by label (an element query, as VisitCountTests: faster than a snapshot of a long page).
    func pageLink(_ text: String, type: XCUIElement.ElementType = .link) -> XCUIElement {
        let p = NSPredicate(format: "elementType == %d AND label CONTAINS %@", type.rawValue, text)
        return app.descendants(matching: type).matching(p).firstMatch
    }

    /// After a tap that opens a reader: every change of each reader's state (the first line of each reader-trace label),
    /// with the seconds since `t0`, until a reader that was under its cover or slow is shown. The seconds, or -1.
    func readerStates(_ name: String, from t0: Date, timeout: Double = 45) -> Double {
        var last: [Int: String] = [:]
        var log: [String] = []
        var wasWaiting = false
        var shownAt = -1.0
        while Date().timeIntervalSince(t0) < timeout {
            let all = app.staticTexts.matching(identifier: "reader-trace").allElementsBoundByIndex
            let t = Date().timeIntervalSince(t0)
            for (i, e) in all.enumerated() {
                let first = e.label.components(separatedBy: "\n").first ?? ""
                if last[i] != first {
                    last[i] = first
                    log.append(String(format: "%.1f", t) + " reader \(i) of \(all.count): \(first)")
                    if first.contains("cover") || first.contains("slow") { wasWaiting = true }
                    if wasWaiting && first.contains("shown") && shownAt < 0 { shownAt = t }
                }
            }
            if shownAt >= 0 { break }
            usleep(300_000)
        }
        let tail = app.staticTexts.matching(identifier: "reader-trace").allElementsBoundByIndex.last?.label ?? ""
        let lines = tail.components(separatedBy: "\n").filter { $0.contains("open ") || $0.contains("cover lifted") || $0.contains("served") || $0.contains("fail") }
        note(name + "-states", log.joined(separator: "\n") + "\nshown at \(shownAt) s\ntrace lines: " + lines.suffix(12).joined(separator: "\n"))
        return shownAt
    }

    /// The last link in the page whose label contains `text` (the end of a piece), brought into view; its frame.
    func lastPageLink(_ text: String, name: String) -> CGRect? {
        // To the end first (Contents' last row, then flicks): one element query near the end costs far less than
        // many queries while dragging through a page 30000 pt long.
        let t0 = Date()
        toPageEnd()
        say("\(name) at the page end after \(Int(Date().timeIntervalSince(t0))) s")
        let p = NSPredicate(format: "elementType == %d AND label CONTAINS[c] %@", XCUIElement.ElementType.link.rawValue, text)
        let q = app.links.matching(p)
        _ = q.firstMatch.waitForExistence(timeout: 8)
        let all = q.allElementsBoundByIndex
        note(name + "-matches", "\(all.count) links contain '\(text)': " + all.map { "'\($0.label)' y \(Int($0.frame.minY))" }.joined(separator: "; "))
        guard let e = all.last else { return nil }
        guard scrollIntoView(e, steps: 14) else { note(name + "-not-in-view", "\(e.frame)"); return nil }
        say("\(name) link in view after \(Int(Date().timeIntervalSince(t0))) s")
        return e.frame
    }

    /// NEW-fig9: brings the toddler essay's Figure 9 drawing into view (from wherever the reader is), then records
    /// its frame, the screen, a sideways drag on it (no pan expected) and the trace. The drawing's labels are read
    /// by the workflow's OCR from the shots.
    func fig9Look(_ name: String) {
        let img = app.images.matching(NSPredicate(format: "label CONTAINS[c] 'two loops'")).firstMatch
        guard img.waitForExistence(timeout: 8) else { note(name + "-no-image", ""); return }
        let t0 = Date()
        let w = app.windows.firstMatch.frame
        var ok = false
        for _ in 0..<30 {
            let f = img.frame
            if f.minY >= w.minY + 60 && f.maxY <= w.maxY - 40 { ok = true; break }
            let off = f.minY - (w.minY + 90)
            if abs(off) > w.height * 2.5 { if off > 0 { flickUp(6000) } else { flickDown(6000) }; sleep(1); continue }
            if off > 0 { dragExact(from: 0.75, to: 0.4) } else { dragExact(from: 0.4, to: 0.75) }
            usleep(600_000)
        }
        let f = img.frame
        say("\(name) figure in view \(ok) after \(Int(Date().timeIntervalSince(t0))) s, frame \(f)")
        sleep(1)
        shot(name + "-figure")
        let take = app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] 'slow loop builds'")).firstMatch
        let cap = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH[c] 'Figure 9'")).firstMatch
        var t = "screen \(screenSize()) window \(w)\nimage \(f) whole on screen \(ok)\nimage width / screen width \(String(format: "%.3f", f.width / max(1, w.width)))"
        t += "\nimage label: '\(img.label.prefix(400))'"
        t += "\ntitle: " + (take.exists ? "'\(take.label)' \(take.frame)" : "-")
        t += "\ncaption: " + (cap.exists ? "'\(cap.label.prefix(300))' \(cap.frame)" : "-")
        // A sideways drag on the drawing: the page should not pan.
        let y = min(max(f.midY, w.minY + 120), w.maxY - 120)
        let before = screenPNG()
        let a = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: w.width * 0.85, dy: y))
        a.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: w.width * 0.15, dy: y)))
        sleep(1)
        shot(name + "-figure-after-sideways-drag")
        t += "\nafter a sideways drag: image \(img.frame), screen change \(diff(before, screenPNG()))"
        note(name + "-figure", t)
        // Its lower half too, if it is taller than the screen's free part.
        if f.height > w.height * 0.6 { dragExact(from: 0.7, to: 0.4); sleep(1); shot(name + "-figure-lower") }
    }

    /// A screenshot taken by the Mac (simctl), now and later, into the pass's folder: evidence that does not depend
    /// on the test process (used where a test may hang).
    func hostShots(_ name: String, at seconds: [Int]) {
        _ = host("snaps \(name) " + seconds.map(String.init).joined(separator: ","), wait: 8)
    }

    /// As VisitCountTests: short drags until the element's middle is clear of the bars. True when it is.
    @discardableResult
    func scrollIntoView(_ e: XCUIElement, steps: Int = 40) -> Bool {
        guard e.waitForExistence(timeout: 8) else { return false }
        let w = app.windows.firstMatch.frame
        let top = w.minY + w.height * 0.22, bottom = w.maxY - w.height * 0.22
        for _ in 0..<steps {
            guard e.exists else { return false }
            let y = e.frame.midY
            if e.frame.height <= 0 { dragExact(from: 0.8, to: 0.3); continue }
            if y >= top, y <= bottom { return true }
            if abs(y - (y < top ? top : bottom)) > w.height * 3 {
                if y > bottom { flickUp(6000) } else { flickDown(6000) }
                sleep(1)
                continue
            }
            if y > bottom { dragExact(from: 0.7, to: 0.35) } else { dragExact(from: 0.35, to: 0.7) }
        }
        let y = e.frame.midY
        return e.frame.height > 0 && y >= top && y <= bottom
    }

    /// Finds a page element by label, brings it into view and taps its middle. Its frame before the tap, or nil.
    @discardableResult
    func tapPage(_ text: String, type: XCUIElement.ElementType = .link, name: String) -> CGRect? {
        var e = pageLink(text, type: type)
        if !e.waitForExistence(timeout: 6) && type != .other { let o = pageLink(text, type: .other); if o.exists { e = o } }
        say("tapPage \(name) exists \(e.exists)")
        guard scrollIntoView(e) else { note(name + "-not-found", text); shot(name + "-not-found"); return nil }
        let f = e.frame
        note(name + "-found", "'\(e.label)' \(f)")
        tapAt(f)
        return f
    }

    /// The search sheet's count and Clear: labels and frames (A29, C-16, R2-C-05).
    func searchHeader(_ name: String) {
        let items = onScreen([.staticText, .button]).filter { $0.label.localizedCaseInsensitiveContains("result") || $0.label.localizedCaseInsensitiveContains("clear") }
        var s = describe(items)
        let f = searchField()
        if f.exists { s += "\nfield \(f.frame) value '\(String(describing: f.value))'" }
        s += "\nkeyboard \(keyboardUp())"
        note(name + "-search-header", s)
    }

    func openToday() -> Bool {
        tab("Gallery").tap(); sleep(2)
        for _ in 0..<4 { flickDown() }
        sleep(1)
        let t = app.buttons["gallery-today"].firstMatch
        guard t.waitForExistence(timeout: 6) else { return false }
        t.tap(); sleep(3)
        return true
    }

    func openExperiment(_ title: String) -> Bool {
        tab("Experiments").tap(); sleep(2)
        for _ in 0..<3 { flickDown() }
        sleep(1)
        let b = button(containing: title)
        for _ in 0..<8 where !(b.exists && b.isHittable) { dragExact(from: 0.8, to: 0.45) }
        guard b.exists else { return false }
        b.tap()
        return true
    }

    /// Finds a static text in the topmost page whose label is exactly this; its frame.
    func pageText(_ label: String) -> CGRect? {
        snaps([.staticText], under: web).first(where: { $0.label == label && $0.frame.width > 1 })?.frame
    }

    /// Escape on a hardware keyboard (the simulator passes the host's key events).
    func pressEscape(_ name: String) {
        app.typeKey(XCUIKeyboardKey.escape, modifierFlags: [])
        shotsOver(name, [0.5, 2])
        state(name)
    }

    func size(_ tag: String) -> String {
        switch tag {
        case "xxxl": return "UICTContentSizeCategoryXXXL"
        case "ax3": return "UICTContentSizeCategoryAccessibilityXL"
        case "ax5": return "UICTContentSizeCategoryAccessibilityXXXL"
        default: return "UICTContentSizeCategoryL"
        }
    }
}

extension S6IBase3 {
    /// A screen video of the simulator, recorded by the Mac (host.sh), for the frame reader.
    func recStart(_ name: String) { _ = host("rec-start \(clean(name).replacingOccurrences(of: ".", with: "-"))", wait: 20) }
    func recStop(_ name: String) { _ = host("rec-stop \(clean(name).replacingOccurrences(of: ".", with: "-"))", wait: 40) }
}

/// One element of a whole-tree snapshot.
struct S6INode {
    let id: String
    let label: String
    let type: XCUIElement.ElementType
    let frame: CGRect
}

extension S6IBase3 {
    /// The whole tree of an application in one query (with animations running, each element query costs seconds;
    /// one snapshot costs about as much as one query).
    func nodes(of a: XCUIApplication? = nil) -> (screen: CGRect, all: [S6INode]) {
        let target = a ?? app!
        guard let root = try? target.snapshot() else { return (.zero, []) }
        var out: [S6INode] = []
        var stack: [XCUIElementSnapshot] = [root]
        while let s = stack.popLast() {
            out.append(S6INode(id: s.identifier, label: s.label, type: s.elementType, frame: s.frame))
            stack.append(contentsOf: s.children)
        }
        return (root.frame, out)
    }

    func tapPoint(_ x: CGFloat, _ y: CGFloat, in a: XCUIApplication? = nil) {
        let target = a ?? app!
        target.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: x, dy: y)).tap()
    }

    /// The element with this identifier, found in one snapshot and tapped at its middle.
    @discardableResult
    func tapId(_ id: String) -> Bool {
        let t = nodes()
        guard let n = t.all.first(where: { $0.id == id }), n.frame.width > 1 else { return false }
        tapPoint(n.frame.midX, n.frame.midY)
        return true
    }

    /// The intro closed with one snapshot (fast with animations on).
    func closeIntroFast() {
        if tapId("intro-close") { sleep(1) }
        // The app may come back where an earlier pass left it (a reader, a viewer, an experiment): back to Home.
        for _ in 0..<4 {
            let t = nodes()
            if let b = t.all.first(where: { $0.type == .button && ($0.label == "Back" || $0.label == "Close" || $0.id == "viewer-close") && $0.frame.minY < 140 && $0.frame.width > 1 }) {
                tapPoint(b.frame.midX, b.frame.midY); sleep(2); continue
            }
            if let h = t.all.first(where: { $0.type == .button && $0.label == "Home" && $0.frame.minY > t.screen.height - 140 }) {
                tapPoint(h.frame.midX, h.frame.midY); sleep(1)
                tapPoint(h.frame.midX, h.frame.midY); sleep(2)   // a second tap brings Home to its top
            }
            break
        }
    }

    /// A Home band brought into the middle of the screen and its row's point returned, by snapshots only.
    func bandPoint(_ b: Int, tries: Int = 8) -> CGPoint? {
        for _ in 0..<tries {
            let t = nodes()
            let h = t.screen.height
            guard let n = t.all.first(where: { $0.id == "band-\(b)" }), n.frame.width > 1 else {
                dragExact(from: 0.72, to: 0.4); usleep(500_000); continue
            }
            let y = n.frame.height > 140 ? n.frame.minY + 32 : n.frame.midY
            if y > 150 && y < h - 130 { return CGPoint(x: n.frame.midX, y: y) }
            if y <= 150 { dragExact(from: 0.35, to: 0.65) } else { dragExact(from: 0.72, to: 0.42) }
            usleep(500_000)
        }
        return nil
    }

    /// A quit as a swipe up in the app switcher does: the app to the background, then its process ended by the Mac.
    func quitByKill() {
        XCUIDevice.shared.press(.home); sleep(3)
        note("quit", host("kill-app"))
        sleep(2)
    }
}
