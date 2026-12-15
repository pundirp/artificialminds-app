import XCTest
import UIKit

/// Step 4 tester iphones: helpers on top of the copied blind/a base (S4IBase2).
class S4IBase3: S4IBase2 {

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

    /// The share sheet after a tap on Share: seconds until it is in the tree, and shots at 1 and 3 s.
    func shareTiming(_ name: String, button: XCUIElement) {
        guard button.exists && button.isHittable else { note(name + "-no-share", "Share not hittable"); return }
        let t0 = Date()
        button.tap()
        var shotAt1 = false, shotAt3 = false
        var seen = -1.0
        while Date().timeIntervalSince(t0) < 15 {
            let e = Date().timeIntervalSince(t0)
            if !shotAt1 && e >= 1 { shot(name + "-1s"); shotAt1 = true }
            if !shotAt3 && e >= 3 { shot(name + "-3s"); shotAt3 = true }
            if seen < 0 && app.otherElements["ActivityListView"].firstMatch.exists { seen = e }
            if seen >= 0 && shotAt3 { break }
            usleep(300_000)
        }
        sleep(1)
        shot(name + "-end")
        note(name + "-time", "share sheet in the tree after \(String(format: "%.1f", seen)) s (-1 = not within 15 s)")
        dismissShareSheet()
        sleep(1)
        if app.otherElements["ActivityListView"].firstMatch.exists { dismissShareSheet() }
    }

    func keyboardUp() -> Bool { app.keyboards.firstMatch.exists }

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
