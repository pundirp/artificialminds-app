import XCTest
import UIKit

/// Step 6 reviewer: moving about the app the way a reviewer does, with explicit waits (a Release build has no test
/// switch to calm the app down).
class S6RNav: S6RBase {

    /// Closes Home's introduction if it shows (the first launch).
    func closeIntro() {
        let c = app.buttons["intro-close"].firstMatch
        if c.exists && c.isHittable { c.tap(); pause(1); say("intro closed") }
    }

    func tab(_ name: String) -> Bool {
        let inBar = app.tabBars.buttons[name].firstMatch
        if inBar.exists { inBar.tap(); pause(1.5); say("tab \(name)"); return true }
        let b = app.buttons.matching(NSPredicate(format: "label == %@", name)).firstMatch
        if b.waitForExistence(timeout: 5) { b.tap(); pause(1.5); say("tab \(name) (button)"); return true }
        // iPad landscape: the tabs sit in a sidebar as cells or texts (run 3).
        let any = app.descendants(matching: .any).matching(NSPredicate(format: "label == %@ AND (elementType == %d OR elementType == %d)", name, XCUIElement.ElementType.cell.rawValue, XCUIElement.ElementType.staticText.rawValue)).firstMatch
        if any.exists && any.isHittable { any.tap(); pause(1.5); say("tab \(name) (sidebar)"); return true }
        say("tab \(name): NOT FOUND"); return false
    }

    var webView: XCUIElement { app.webViews.firstMatch }

    /// Waits until a reader shows a page: its Back button and a web view with text. Seconds, or -1.
    @discardableResult
    func waitReader(_ name: String, timeout: Double = 40) -> Double {
        let t0 = Date()
        while Date().timeIntervalSince(t0) < timeout {
            if button("Back").exists && webView.exists && webView.staticTexts.count > 3 {
                let s = Date().timeIntervalSince(t0)
                say("\(name): reader with text after \(String(format: "%.1f", s)) s")
                return s
            }
            pause(0.5)
        }
        say("\(name): NO READER TEXT after \(timeout) s (back \(button("Back").exists), web \(webView.exists))")
        return -1
    }

    func readerBack(_ name: String = "reader") {
        let b = button("Back")
        if !b.isHittable { swipeDown(1) }
        if b.exists { if b.isHittable { b.tap() } else { b.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap() }; pause(1.5); say("\(name): Back") }
        else { say("\(name): no Back button") }
    }

    /// Leaves what a search row or a link opened: the reader by Back, an experiment by Close.
    func leave(_ name: String) {
        if button("Back").exists { readerBack(name); return }
        let c = button("Close")
        if c.exists && c.isHittable && !app.buttons["intro-close"].firstMatch.exists { c.tap(); pause(1.5); say("\(name): Close") }
        else { say("\(name): nothing to leave") }
    }

    /// Waits for a reader or an experiment after a tap; says which. Seconds, or -1.
    @discardableResult
    func waitPage(_ name: String, timeout: Double = 25) -> Double {
        let t0 = Date()
        while Date().timeIntervalSince(t0) < timeout {
            if webView.exists && webView.staticTexts.count > 3 && (button("Back").exists || button("Close").exists) {
                let s = Date().timeIntervalSince(t0)
                say("\(name): \(button("Back").exists ? "reader" : "experiment") with text after \(String(format: "%.1f", s)) s")
                return s
            }
            pause(0.5)
        }
        say("\(name): NO PAGE after \(timeout) s")
        return -1
    }

    /// The frame of an element by identifier from one snapshot (no stale element), or nil.
    func frameOf(id: String) -> CGRect? {
        let ns = nodes()
        if let f = ns.first(where: { $0.id == id })?.frame { return f }
        // iPad Home columns: "band-3" is the column labelled "3. ..." (run 3).
        if id.hasPrefix("band-"), let n = Int(id.dropFirst(5)) { return ns.first(where: { $0.label.hasPrefix("\(n). ") })?.frame }
        return nil
    }

    func tapPoint(_ p: CGPoint) {
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: p.x, dy: p.y)).tap()
    }

    /// Closes a share sheet by a tap outside it (a downward swipe also closed the viewer under it in run 2).
    func dismissShare() {
        let sheet = app.otherElements["ActivityListView"].firstMatch
        if sheet.exists {
            let top = app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.08))
            top.tap(); pause(2)
            if sheet.exists { let c = app.buttons.matching(NSPredicate(format: "label == 'Close' OR label == 'Cancel'")).firstMatch; if c.exists { c.tap(); pause(1.5) } }
            say("share sheet closed: \(!sheet.exists)")
        }
    }

    func openSettings() -> Bool {
        guard tapIfThere(button("Settings"), "Settings button") else { return false }
        return app.buttons["Done"].firstMatch.waitForExistence(timeout: 8)
    }

    func closeSettings() {
        let d = app.buttons["Done"].firstMatch
        if d.exists { d.tap(); pause(1.2); say("Settings: Done") }
    }

    var searchField: XCUIElement { app.textFields["search-field"].firstMatch }

    func search(_ q: String) -> Int {
        if !searchField.exists { _ = tapIfThere(button("Search"), "Search button") }
        guard searchField.waitForExistence(timeout: 8) else { say("search: no field"); return -1 }
        searchField.tap(); pause(0.5)
        let clear = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'clear'")).firstMatch
        if clear.exists && clear.isHittable { clear.tap(); pause(0.4); searchField.tap() }
        searchField.typeText(q)
        pause(2.5)
        let n = app.buttons.matching(identifier: "search-row").count
        say("search '\(q)': \(n) rows")
        return n
    }

    func closeSearch() {
        for l in ["Close", "Cancel", "Done"] {
            let b = app.buttons[l].firstMatch
            if b.exists && b.isHittable { b.tap(); pause(1); say("search closed by \(l)"); return }
        }
        swipeDown(1)
    }

    /// Opens a row of Latest whose title holds `title`.
    func openFromLatest(_ title: String) -> Bool {
        guard tab("Latest") else { return false }
        swipeDown(4)
        let p = NSPredicate(format: "label CONTAINS[c] %@", title)
        for _ in 0..<8 {
            let b = app.buttons.matching(p).firstMatch
            if b.exists && b.isHittable { b.tap(); say("Latest: opened '\(title)'"); return true }
            let t = app.staticTexts.matching(p).firstMatch
            if t.exists && t.isHittable { t.tap(); say("Latest: opened '\(title)' (text)"); return true }
            swipeUp(1)
        }
        say("Latest: '\(title)' NOT FOUND")
        return false
    }

    /// A link of the page by its label, brought on screen by swipes. Nil when not found.
    func pageLink(_ label: String, swipes: Int = 10) -> XCUIElement? {
        let p = NSPredicate(format: "label == %@", label)
        for i in 0...swipes {
            let l = webView.links.matching(p).firstMatch
            if l.exists {
                let f = l.frame, w = app.windows.firstMatch.frame
                if f.minY > w.minY + 110 && f.maxY < w.maxY - 110 { return l }
                if f.minY > w.maxY - 110 { swipeUp(1) } else { swipeDown(1) }
            } else if i < swipes { swipeUp(1) }
        }
        return nil
    }

    /// The mean difference (0 to 255) between two pictures of one element, drawn at 48 by 48.
    func difference(_ a: XCUIScreenshot, _ b: XCUIScreenshot) -> Double {
        func px(_ s: XCUIScreenshot) -> [UInt8] {
            guard let cg = s.image.cgImage else { return [] }
            let w = 48, h = 48
            var data = [UInt8](repeating: 0, count: w * h * 4)
            let ctx = CGContext(data: &data, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                                space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
            ctx?.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))
            return data
        }
        let x = px(a), y = px(b)
        guard x.count == y.count, !x.isEmpty else { return -1 }
        var sum = 0
        for i in 0..<x.count where i % 4 != 3 { sum += abs(Int(x[i]) - Int(y[i])) }
        return Double(sum) / Double(x.count / 4 * 3)
    }

    /// Whether a band's drawing moves: pictures of the element 0.8 s apart, three times.
    func motion(of e: XCUIElement, _ name: String) -> Double {
        guard e.exists else { say("\(name) motion: no element"); return -1 }
        var diffs: [Double] = []
        var last = e.screenshot()
        for _ in 0..<3 {
            pause(0.8)
            let now = e.screenshot()
            diffs.append(difference(last, now)); last = now
        }
        let m = diffs.max() ?? -1
        say("\(name) motion: differences \(diffs.map { String(format: "%.2f", $0) }) (0 = still)")
        return m
    }

    func rotate(_ o: UIDeviceOrientation, _ label: String) {
        XCUIDevice.shared.orientation = o
        pause(2)
        shot(label)
    }

    /// Whether Safari came to the front within `timeout` seconds.
    func safariInFront(_ timeout: Double = 10) -> Bool {
        let ok = safari.wait(for: .runningForeground, timeout: timeout)
        say("Safari in front: \(ok); app state \(app.state.rawValue)")
        return ok
    }

    /// Launches (no argument) and brings the app to Home's top, whatever the last test left open (the app returns to
    /// the last screen on purpose, and a Release build has no switch to forget it).
    @discardableResult
    func launchClean(_ label: String = "launch") -> Double {
        app.launchArguments = []
        let t0 = Date()
        app.launch()
        pause(2)
        for _ in 0..<3 {
            if app.buttons["viewer-close"].firstMatch.exists { app.buttons["viewer-close"].firstMatch.tap(); pause(1.2); continue }
            if app.buttons["Done"].firstMatch.exists { app.buttons["Done"].firstMatch.tap(); pause(1.2); continue }
            if button("Back").exists { readerBack("relaunch"); continue }
            let close = button("Close")
            if close.exists && close.isHittable && !app.buttons["intro-close"].firstMatch.exists { close.tap(); pause(1.2); continue }
            break
        }
        _ = tab("Home")
        let ok = band(2).waitForExistence(timeout: 60)
        let s = Date().timeIntervalSince(t0)
        say("\(label): Home \(ok) after \(String(format: "%.1f", s)) s")
        return s
    }
}
