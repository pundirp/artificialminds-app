import XCTest

// The iPhone and iPad hunts' checks (turning the device, touch gestures, the simulator's sizes). The Mac runs its own
// journeys (JourneyTests, ShellTests, MacTests and the rest), so these are not built for Mac Catalyst.
#if !targetEnvironment(macCatalyst)

/// The lists fixer's checks (branch fix/hunt-app-lists, 14 December 2026), from the ui-matrix hunt's findings:
/// Latest leaves out no month on iOS 27.0 (ui-matrix-1), and Search at the largest text size keeps its results above
/// the keyboard (ui-matrix-5). Each prints lines starting "LISTS[" for the log.
final class AppListsTests: XCTestCase {
    var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = true
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication()
        app.launchArguments += ["-uiTesting", "-latestLastVisit", "", "-introDismissed", "YES"]
    }

    private func say(_ text: String) {
        let line = "LISTS \(name): \(text)"
        print(line)
        XCTContext.runActivity(named: line) { _ in }
    }

    private func tab(_ name: String) -> XCUIElement {
        let inBar = app.tabBars.buttons[name]
        if inBar.exists { return inBar.firstMatch }
        let b = app.buttons[name].firstMatch
        if b.exists { return b }
        return app.cells[name].firstMatch          // the sidebar's rows from 1000 points wide
    }

    private func launch(_ extra: [String] = []) {
        app.launchArguments += extra
        app.launch()
        let up = app.buttons["Home"].firstMatch.waitForExistence(timeout: 40) || app.cells["Home"].firstMatch.exists
        XCTAssertTrue(up, "the Home tab appears after launch")
    }

    private struct Item { let type: XCUIElement.ElementType; let label: String; let frame: CGRect; let inScroll: Bool }

    private func items() -> [Item] {
        guard let snap = try? app.snapshot() else { return [] }
        var out: [Item] = []
        func walk(_ s: XCUIElementSnapshot, scroll: Bool) {
            out.append(Item(type: s.elementType, label: s.label, frame: s.frame, inScroll: scroll))
            let sc = scroll || s.elementType == .scrollView || s.elementType == .collectionView
            for c in s.children { walk(c, scroll: sc) }
        }
        walk(snap, scroll: false)
        return out
    }

    /// ui-matrix-1: Latest read in short drags that stop dead, so no row can be skipped. Every month heading has a row
    /// under it, and every dated piece of the bundled Starter is listed (offline, nothing kept: the Starter's list).
    /// On iOS 27.0 the SE left out "August 2026" and The AI-Future Canon, and the iPad mini the row under "July 2026".
    func testLatestEveryMonthHasItsRows() {
        launch(["-uiTestingOffline", "-uiTestingFreshFolder"])
        tab("Latest").tap()
        sleep(3)
        let months = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October",
                      "November", "December"]
        let win = app.windows.firstMatch.frame
        var order: [String] = []
        var quiet = 0, step = 0
        while step < 60 && quiet < 4 {
            let shown = items().filter { i in
                let low = i.label.lowercased()
                return i.inScroll && !i.label.isEmpty && i.frame.height > 1 && i.frame.intersects(win) &&
                    (i.type == .button || (i.type == .staticText && months.contains { low.hasPrefix($0.lowercased() + " ") }))
            }.sorted { ($0.frame.minY, $0.frame.minX) < ($1.frame.minY, $1.frame.minX) }
            var added = false
            for i in shown {
                let tag = (i.type == .button ? "row " : "heading ") + String(i.label.prefix(60))
                if !order.contains(tag) { order.append(tag); added = true; say("step \(step): \(tag) at y \(Int(i.frame.minY))") }
            }
            quiet = added ? 0 : quiet + 1
            let from = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.72))
            let to = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.50))
            from.press(forDuration: 0.05, thenDragTo: to, withVelocity: .slow, thenHoldForDuration: 0.4)
            step += 1
        }
        let headings = order.filter { $0.hasPrefix("heading ") }
        say("\(order.count - headings.count) rows, \(headings.count) headings after \(step) drags")
        for (k, h) in order.enumerated() where h.hasPrefix("heading ") {
            let next = k + 1 < order.count ? order[k + 1] : "end"
            XCTAssertTrue(next.hasPrefix("row "), "\(h) has a row under it (next: \(next))")
        }
        for month in ["December 2026", "November 2026", "October 2026", "September 2026", "August 2026", "July 2026",
                      "June 2026", "May 2026"] {
            XCTAssertTrue(headings.contains { $0.lowercased().contains(month.lowercased()) }, "Latest has the heading \(month)")
        }
        for title in ["Artificial Minds and the Law", "Same Camera, New Lens", "Folding a Protein", "Your Order Is on the Truck",
                      "How Attention Works", "Who Learns Faster", "A Likely Story", "Can Artificial Minds Feel",
                      "The AI-Future Canon", "Who Killed Aldous Finch", "A Talking Machine of Your Own", "Still Point Gallery"] {
            XCTAssertTrue(order.contains { $0.hasPrefix("row ") && $0.contains(title) }, "Latest lists \(title)")
        }
    }

    /// ui-matrix-5: at the largest text size with the keyboard up, the field, its count and its note stop growing at
    /// the first accessibility size, so the first result begins well above the keyboard (at AX5 on the SE the first
    /// result's line began at y 809 in a 667-point window, the field and its count taking the screen above the keys).
    func testSearchAtAX5KeepsResultsAboveTheKeys() {
        app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        launch(["-uiTestingOffline", "-uiTestingFreshFolder"])   // the Starter's search: "thermostat" finds one piece
        app.buttons["Search"].firstMatch.tap()
        let field = app.textFields["search-field"]
        guard field.waitForExistence(timeout: 10) else { return XCTFail("Search: no field") }
        if !(app.keyboards.firstMatch.exists) { field.tap() }
        field.typeText("thermostat")
        let group = app.buttons.matching(identifier: "search-group").firstMatch
        // 30 s: on a fresh folder the Starter's search index is read first; the Duo's first test of a run took longer
        // than 10 s (narrow run 49390093125), every later search there showed at once.
        XCTAssertTrue(group.waitForExistence(timeout: 30), "Search: a result shows")
        sleep(1)
        let keys = app.keyboards.firstMatch
        let win = app.windows.firstMatch.frame
        // A simulator with a hardware keyboard shows none: the phone's own keys are then taken as 216 points high.
        let top = keys.exists ? keys.frame.minY : win.maxY - 216
        if !keys.exists { say("no on-screen keyboard; its top taken as \(top)") }
        let row = app.buttons.matching(identifier: "search-row").firstMatch
        say("window \(win) field \(field.frame) keyboard \(keys.frame) first result \(group.frame) " +
            "first line \(row.exists ? "\(row.frame)" : "none")")
        XCTAssertLessThan(group.frame.minY, top, "the first result begins above the keyboard")
        // On a short window: the capped field and count take about 145 points from the field's top to the first result
        // at AX5 (98 to 242 on the SE, 90 to 234 on the Duo; uncapped, the 137-point field and the 60-point count line alone
        // made about 200), and the results keep at least 40% of the height above the keys. That is 208 of 451 points on the
        // SE; the Duo's keyboard is 245 points high, not 216, which leaves 184 of 418 with the same field (run
        // 49368820228), so a fixed 200 points measured the keyboard, not the field.
        if win.height <= 700 {
            XCTAssertLessThanOrEqual(group.frame.minY - field.frame.minY, 170, "the field and its count stop growing")
            XCTAssertGreaterThanOrEqual(top - group.frame.minY, 0.4 * (top - win.minY), "room for the results above the keyboard")
        }
        XCTAssertLessThanOrEqual(field.frame.height, 80, "the field stops growing at the first accessibility size")
    }
}
#endif
