import XCTest

/// The reader layer's fixes of step 4 (branch fix/step4-reader-layer), on the phones where the testers saw them:
/// F14, a search result whose line is Figure 9's caption lands at the figure (it landed at the top of chapter 3);
/// F15, a search landing keeps its line on the screen while the page settles (the toddler line was below the screen at
/// 3 and 7 s). Each check prints a line starting "READERLAYER" for the workflow's log.
final class ReaderLayerStep4Tests: XCTestCase {
    var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = true
        app = XCUIApplication()
        app.launchArguments += ["-uiTesting", "-latestLastVisit", "", "-introDismissed", "YES"]
    }

    private func say(_ text: String) {
        let line = "READERLAYER \(name): \(text)"
        print(line)
        XCTContext.runActivity(named: line) { _ in }
    }

    private func shot(_ tag: String) {
        let a = XCTAttachment(screenshot: app.screenshot())
        a.name = tag
        a.lifetime = .keepAlways
        add(a)
    }

    private func launch() {
        app.launch()
        var up = false
        for _ in 0..<40 where !up { up = app.buttons["Home"].firstMatch.exists || app.cells["Home"].firstMatch.exists; if !up { sleep(1) } }
        XCTAssertTrue(up, "Home appears")
    }

    private var window: CGRect { app.windows.firstMatch.frame }

    /// Searches, taps the first result whose label holds `row`, and waits for the reader.
    private func land(_ query: String, row: String) -> Bool {
        let search = app.buttons["Search"].firstMatch
        guard search.waitForExistence(timeout: 8) else { XCTFail("no Search button"); return false }
        search.tap()
        let field = app.textFields["search-field"]
        guard field.waitForExistence(timeout: 8) else { XCTFail("Search does not open"); return false }
        field.tap()
        let tip = app.buttons["Continue"]
        if tip.exists { tip.tap() }
        field.typeText(query)
        sleep(2)
        let rows = app.buttons.matching(identifier: "search-row")
        let pick = rows.matching(NSPredicate(format: "label CONTAINS[c] %@", row)).firstMatch
        guard pick.waitForExistence(timeout: 10) else {
            say("no row with '\(row)'; rows: " + rows.allElementsBoundByIndex.prefix(8).map(\.label).joined(separator: " | "))
            XCTFail("no search row for '\(row)'")
            return false
        }
        say("row: \(pick.label)")
        if !pick.isHittable { app.swipeUp(velocity: .slow) }
        pick.tap()
        guard app.staticTexts["reader-trace"].firstMatch.waitForExistence(timeout: 30) else {
            XCTFail("the reader did not open from the search result")
            return false
        }
        // The landing itself: the reader's trace says when it asked the page to find the line. The first essay of a
        // launch on a cold runner asked 4.3 s after the reader opened (fix/ci-417334c, run 1), so the checks count
        // from here, as their messages say.
        let landed = app.staticTexts.matching(NSPredicate(format: "identifier == 'reader-trace' AND label CONTAINS 'find '")).firstMatch
        guard landed.waitForExistence(timeout: 30) else {
            XCTFail("the reader never asked the page to find the line")
            return false
        }
        return true
    }

    /// Where the reader's bar leaves the page's words free. A bar across the top: below it (50 pt). The Duo's cover
    /// display stands the bar in a column at the side, with the status line in it (fix/ci-417334c): the words then run
    /// from under the safe area at the top (20 pt) to the column's left edge.
    private func wordsArea() -> (top: CGFloat, right: CGFloat, side: Bool) {
        let w = window
        let back = app.buttons["Back"].firstMatch
        if back.exists, back.frame.minX > w.midX, back.frame.minY > w.minY + 60 {
            return (w.minY + 20, back.frame.minX, true)
        }
        return (w.minY + 50, w.maxX, false)
    }

    /// A text of the page whose label holds `words`, and whether it lies on the screen clear of the bar.
    private func onScreen(_ words: String) -> (found: Bool, on: Bool, frame: CGRect) {
        let texts = app.webViews.firstMatch.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", words)).allElementsBoundByIndex
        let w = window
        let area = wordsArea()
        for t in texts {
            let f = t.frame
            if f.minY >= area.top && f.minY <= w.maxY - 60 && f.maxX <= area.right && f.width > 1 { return (true, true, f) }
        }
        return (!texts.isEmpty, false, texts.first?.frame ?? .zero)
    }

    /// F14 (S4-iphones-01): the Figure 9 caption's result lands at the caption, not at the top of chapter 3.
    func testFig9ResultLandsAtTheFigure() {
        launch()
        guard land("slow outer loop", row: "slow outer loop") else { return }
        for wait in [3, 4] {
            sleep(UInt32(wait))
            let r = onScreen("slow outer loop")
            say("after \(wait == 3 ? 3 : 7) s: caption found \(r.found), on screen \(r.on), at \(r.frame); window \(window); words area \(wordsArea())")
            shot("fig9-landed-\(wait == 3 ? 3 : 7)s")
            XCTAssertTrue(r.on, "Figure 9's caption is on the screen after the landing")
        }
        let trace = app.staticTexts["reader-trace"].firstMatch.label
        say("trace: " + trace.split(separator: "\n").filter { $0.contains("find") || $0.contains("state") }.joined(separator: " / "))
    }

    /// F15 (R2-a-04): the toddler line stays on the screen while the page settles (3 and 7 s after the landing).
    func testToddlerLineStaysOnScreen() {
        launch()
        guard land("toddler", row: "toddler wins") else { return }
        for wait in [3, 4] {
            sleep(UInt32(wait))
            let r = onScreen("toddler wins by a mile")
            say("after \(wait == 3 ? 3 : 7) s: line found \(r.found), on screen \(r.on), at \(r.frame); window \(window); words area \(wordsArea())")
            shot("toddler-landed-\(wait == 3 ? 3 : 7)s")
            XCTAssertTrue(r.on, "the toddler line is on the screen after the landing")
        }
    }

    /// F15 (R2-a-04): the personhood line lands on the screen, clear of its foot.
    func testPersonhoodLineOnScreen() {
        launch()
        guard land("personhood", row: "not passed") else { return }
        sleep(4)
        let r = onScreen("not passed")
        let low = r.frame.minY > window.maxY * 0.8
        say("line found \(r.found), on screen \(r.on), at \(r.frame), in the bottom fifth \(low); window \(window)")
        shot("personhood-landed")
        XCTAssertTrue(r.on, "the personhood line is on the screen after the landing")
    }
}
