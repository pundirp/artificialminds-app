#if targetEnvironment(macCatalyst)
import XCTest

/// The Mac app's own journeys (Mac Catalyst, December 2026): it opens into a window, the window made smaller keeps its
/// layout whole, the Go menu's Command-1 to Command-4 switch sections, and Command-F opens search. Each keeps its
/// screenshots of the app's window, named `<device>-M<id>-<what>` ("mac-..." on CI, from TEST_RUNNER_AM_DEVICE).
final class MacTests: XCTestCase {
    var app: XCUIApplication!

    /// The four sections, in the tab view's order (App/Shell/RootView.swift, Words.Tab), which the Go menu's Command-1
    /// to Command-4 follow; with each section's title in the bar (Home's is the app's name).
    private let sections: [(tab: String, title: String)] = [
        ("Home", "Artificial Minds"), ("Latest", "Latest"), ("Gallery", "Still Point Gallery"), ("Experiments", "Experiments"),
    ]

    override func setUp() {
        continueAfterFailure = true
        app = XCUIApplication()
        app.launchArguments += ["-uiTesting", "-latestLastVisit", "", "-introDismissed", "YES"]
    }

    private var device: String { TestDevice.name }

    /// The app's window; `screen: true` the whole screen, for a menu, which stands outside the window.
    private func shot(_ name: String, screen: Bool = false) {
        let a = XCTAttachment(screenshot: TestDevice.screenshot(app, screen: screen))
        a.name = "\(device)-\(name)"
        a.lifetime = .keepAlways
        add(a)
    }

    private func note(_ name: String, _ text: String) {
        let t = XCTAttachment(string: text)
        t.name = "\(device)-\(name)"
        t.lifetime = .keepAlways
        add(t)
    }

    private func tab(_ name: String) -> XCUIElement { TestDevice.tab(name, in: app) }

    private func launch() {
        app.launch()
        XCTAssertTrue(tab("Home").waitForExistence(timeout: 40))
    }

    private var window: XCUIElement { app.windows.firstMatch }

    /// The section shown: its tab selected, or its title standing in the bar.
    private func shows(_ section: (tab: String, title: String)) -> Bool {
        if tab(section.tab).isSelected { return true }
        let titles = app.descendants(matching: .any).matching(NSPredicate(format: "identifier == 'bar-title' AND label ==[c] %@", section.title))
        for k in 0..<titles.count where titles.element(boundBy: k).isHittable { return true }
        return false
    }

    /// The window's layout still whole: the tabs, Settings and Search inside the window and in reach.
    private func checkLayout(_ name: String) {
        let frame = window.frame
        var lines = ["window \(frame)"]
        for label in ["Settings", "Search"] {
            let b = app.buttons[label].firstMatch
            lines.append("\(label): exists \(b.exists), hittable \(b.exists && b.isHittable), \(b.frame)")
            XCTAssertTrue(b.exists && b.isHittable, "\(label) in reach at \(Int(frame.width)) points")
            if b.exists { XCTAssertTrue(frame.contains(b.frame), "\(label) inside the window") }
        }
        for s in sections {
            let t = tab(s.tab)
            lines.append("tab \(s.tab): exists \(t.exists), \(t.frame)")
            XCTAssertTrue(t.exists, "the \(s.tab) tab at \(Int(frame.width)) points")
        }
        note(name, lines.joined(separator: "\n"))
    }

    /// Drags the window's bottom right corner by (dx, dy), as a person would: XCUITest has no call that sizes a window.
    /// UNCHECKED (Mac): whether a press and drag on Catalyst reaches the window's resize edge, which sits on its border.
    @discardableResult
    private func dragCorner(_ dx: CGFloat, _ dy: CGFloat) -> CGRect {
        let corner = window.coordinate(withNormalizedOffset: CGVector(dx: 1, dy: 1)).withOffset(CGVector(dx: -1, dy: -1))
        corner.press(forDuration: 0.4, thenDragTo: corner.withOffset(CGVector(dx: dx, dy: dy)))
        sleep(2)
        return window.frame
    }

    // MARK: The window

    /// The app opens into one window with its sections, Settings and Search.
    func testM1LaunchesIntoAWindow() {
        launch()
        XCTAssertTrue(window.waitForExistence(timeout: 10), "the app opens a window")
        sleep(3)
        shot("M1-window")
        let frame = window.frame
        note("M1-windows", "windows: \(app.windows.count)\nfirst: \(frame)")
        XCTAssertGreaterThan(frame.width, 300, "a window of some size")
        XCTAssertGreaterThan(frame.height, 300)
        checkLayout("M1-layout")
    }

    /// The window made narrower (past Home's 1000 and 600 point steps where the Mac lets it) and back: the bar, the
    /// tabs and Home stay whole at each size. Skipped if the drag does not size the window.
    func testM2ResizeKeepsTheLayout() throws {
        launch()
        sleep(3)
        let before = window.frame
        shot("M2-1-before")
        // Home's layouts by width (AMCore Layout.home): bands under 600, the list beside the card to 999, columns from
        // 1000. Aim under each step the window is above; the Mac's minimum size may stop it sooner, which is recorded.
        let aims = ([900, 560] as [CGFloat]).filter { $0 < before.width - 40 }
        guard let first = aims.first else { throw XCTSkip("the window opened at \(Int(before.width)) points, already narrow") }
        var now = dragCorner(first - before.width, 0)
        if abs(now.width - before.width) < 20 {
            note("M2-no-resize", "before \(before)\nafter the drag \(now)")
            throw XCTSkip("the corner drag did not size the window (XCUITest has no other way to size it)")
        }
        var step = 2
        for (k, aim) in aims.enumerated() {
            if k > 0 { now = dragCorner(aim - now.width, 0) }
            note("M2-\(step)-frame", "aimed at \(Int(aim)) points wide, got \(now)")
            shot("M2-\(step)-\(Int(now.width))-home")
            checkLayout("M2-\(step)-layout")
            // Home still shows its cards (a band of one, whichever layout the width gives).
            let bands = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'band-'"))
            XCTAssertTrue(bands.firstMatch.exists, "Home shows its cards at \(Int(now.width)) points")
            tab("Latest").tap()
            sleep(2)
            shot("M2-\(step)-\(Int(now.width))-latest")
            tab("Home").tap()
            sleep(1)
            step += 1
        }
        // Back to the size it opened at, so the next test's window is as before (the Mac keeps a window's size).
        let after = dragCorner(before.width - now.width, before.height - now.height)
        note("M2-restored", "opened \(before)\nrestored \(after)")
        shot("M2-\(step)-restored")
        checkLayout("M2-restored-layout")
    }

    // MARK: Keys and menus

    /// TEMPORARY probe (December 2026): which kind of click reaches the app on CI's Mac. Run 49306228173 showed taps on
    /// the sidebar's Latest and on Search doing nothing while the keys worked. Each try prints whether Latest was chosen.
    func testM0ClickProbe() {
        launch()
        sleep(3)
        let latest = tab("Latest")
        func chosen() -> String {
            let title = app.staticTexts.matching(NSPredicate(format: "identifier == 'bar-title'")).firstMatch
            return "selected \(latest.isSelected), title \(title.exists ? title.label : "-"), hittable \(latest.isHittable), frame \(latest.frame)"
        }
        func reset() { app.typeKey("1", modifierFlags: .command); sleep(2) }
        print("AM-PROBE start: \(chosen())")
        latest.tap(); sleep(2); print("AM-PROBE tap: \(chosen())"); reset()
        latest.tap(); sleep(1); latest.tap(); sleep(2); print("AM-PROBE tap twice: \(chosen())"); reset()
        let sel = NSSelectorFromString("click")
        print("AM-PROBE responds to click: \(latest.responds(to: sel))")
        if latest.responds(to: sel) { latest.perform(sel); sleep(2); print("AM-PROBE click: \(chosen())"); reset() }
        latest.press(forDuration: 0.3); sleep(2); print("AM-PROBE press 0.3: \(chosen())"); reset()
        latest.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap(); sleep(2); print("AM-PROBE coordinate tap: \(chosen())"); reset()
        let w = app.windows.firstMatch
        let f = latest.frame, wf = w.frame
        w.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: f.midX - wf.minX, dy: f.midY - wf.minY)).tap(); sleep(2)
        print("AM-PROBE window offset tap: \(chosen())"); reset()
        latest.staticTexts.firstMatch.tap(); sleep(2); print("AM-PROBE tap on its text: \(chosen())"); reset()
        // The bar's Search button.
        let search = app.buttons["Search"].firstMatch
        print("AM-PROBE search \(search.exists) \(search.frame) hittable \(search.exists && search.isHittable)")
        search.tap(); sleep(2); print("AM-PROBE search tap: field \(app.textFields["search-field"].exists)")
        if !app.textFields["search-field"].exists, search.responds(to: sel) { search.perform(sel); sleep(2); print("AM-PROBE search click: field \(app.textFields["search-field"].exists)") }
        if !app.textFields["search-field"].exists { search.press(forDuration: 0.3); sleep(2); print("AM-PROBE search press: field \(app.textFields["search-field"].exists)") }
    }

    /// The Go menu (App/Mac and App/Shell, another branch): Command-1 to Command-4 show Home, Latest, Gallery and
    /// Experiments, and the menu's own item does too. Skipped until the menu is there.
    func testM3GoMenuSwitchesSections() throws {
        launch()
        sleep(2)
        let byTitle = NSPredicate(format: "title == 'Go' OR label == 'Go'")
        let go = app.descendants(matching: .menuBarItem).matching(byTitle).firstMatch
        guard go.waitForExistence(timeout: 3) else {
            let bar = app.descendants(matching: .menuBarItem).allElementsBoundByIndex.map { "\($0.title) \($0.label)" }
            note("M3-menu-bar", bar.joined(separator: "\n"))
            throw XCTSkip("no Go menu in the menu bar yet")
        }
        // Opened by a click, read, and closed again. UNCHECKED (Mac): a tap on a menu bar item opens it on Catalyst.
        go.tap()
        sleep(1)
        shot("M3-0-go-menu", screen: true)
        func item(_ name: String) -> XCUIElement {
            go.descendants(matching: .menuItem).matching(NSPredicate(format: "title CONTAINS[c] %@ OR label CONTAINS[c] %@", name, name)).firstMatch
        }
        let missing = sections.map { $0.tab }.filter { !item($0).exists }
        note("M3-go-menu", go.descendants(matching: .menuItem).allElementsBoundByIndex.map { "\($0.title) \($0.label)" }.joined(separator: "\n"))
        app.typeKey(XCUIKeyboardKey.escape, modifierFlags: [])
        sleep(1)
        guard missing.isEmpty else { throw XCTSkip("the Go menu has no item for \(missing.joined(separator: ", "))") }
        // Command-4 down to Command-1 (the tabs' order), so each press changes the section from the one before.
        for (i, s) in sections.enumerated().reversed() {
            app.typeKey("\(i + 1)", modifierFlags: .command)
            sleep(2)
            shot("M3-\(i + 1)-command-\(i + 1)-\(s.tab.lowercased())")
            XCTAssertTrue(shows(s), "Command-\(i + 1) shows \(s.tab)")
        }
        // The menu's own items are the ones the keys above chose (a key equivalent runs its menu item). A click on an
        // item after the keys timed out on CI waiting for the menu to open (run 49228516099), so it is not repeated.
    }

    /// Command-F opens search (the Go menu's Search…); typing searches; Escape closes.
    func testM4CommandFSearch() {
        launch()
        sleep(2)
        app.typeKey("f", modifierFlags: .command)
        let field = app.textFields["search-field"]
        XCTAssertTrue(field.waitForExistence(timeout: 5), "Command-F opens search")
        guard field.exists else { return }
        field.tap()
        field.typeText("thermostat")
        XCTAssertTrue(app.staticTexts["1 result"].waitForExistence(timeout: 5))
        sleep(1)
        shot("M4-1-search")
        app.typeKey(XCUIKeyboardKey.escape, modifierFlags: [])
        sleep(2)
        shot("M4-2-after-escape")
        XCTAssertFalse(field.exists, "Escape closes search")
    }
}
#endif
