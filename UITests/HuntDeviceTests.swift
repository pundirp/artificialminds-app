import XCTest
import UIKit

/// Device and setting checks from the ui-matrix hunt (branch tests/hunt-ui-matrix, 14 December 2026), kept as a
/// permanent class: what breaks from one device or setting to another (the smallest iPhone at AX5, the iPad mini and
/// 11-inch iPads, landscape, the oldest iOS runtime, right-to-left, a German region with 24-hour time).
///
/// Settings come from the test runner's environment (TEST_RUNNER_HUNT_* in a workflow):
///   HUNT_CELL         the cell's name, printed on every line. Set by a device-matrix run; the long scans
///                     (test02, test07, test10) and the tours that JourneyTests, OfflineTests and RetestCTests
///                     already make on ci.yml's devices (test01, test03, test05, test09: 4 to 6 minutes a device in
///                     run 49368820228) run only then, so ci.yml's three devices stay inside their time. test04 and
///                     test08 (the viewer's controls and Share by place, ui-matrix-3 and -4) run everywhere.
///   HUNT_ORIENTATION  "landscape" to run turned (left as it is at the end, so the next classes run turned too)
///   HUNT_ARGS         extra launch arguments, space separated
/// Every finding is printed as a line starting "HUNT[" so a workflow can grep it from the log.
/// A check that fails for a finding still being fixed elsewhere is skipped with the finding's id (`known`), only on the
/// devices where it was seen, so that it can be turned back on by deleting that one line.
final class HuntDeviceTests: XCTestCase {
    var app: XCUIApplication!

    private var env: [String: String] { ProcessInfo.processInfo.environment }
    private var cell: String { env["HUNT_CELL"].flatMap { $0.isEmpty ? nil : $0 } ?? "local" }
    private var landscape: Bool { env["HUNT_ORIENTATION"] == "landscape" }
    private var extraArgs: [String] { (env["HUNT_ARGS"] ?? "").split(separator: " ").map(String.init) }
    private var homeOrientation: UIDeviceOrientation { landscape ? .landscapeLeft : .portrait }

    override func setUp() {
        continueAfterFailure = true
        XCUIDevice.shared.orientation = homeOrientation
        app = XCUIApplication()
        app.launchArguments += ["-uiTesting", "-latestLastVisit", "", "-introDismissed", "YES"] + extraArgs
        say("device \(env["SIMULATOR_DEVICE_NAME"] ?? "?") runtime \(env["SIMULATOR_RUNTIME_VERSION"] ?? "?") args \(extraArgs)")
    }

    override func tearDown() {
        XCUIDevice.shared.orientation = homeOrientation
        super.tearDown()
    }

    // MARK: Helpers

    private func say(_ text: String) {
        let line = "HUNT[\(cell)] \(name): \(text)"
        print(line)
        XCTContext.runActivity(named: line) { _ in }
    }

    private func fail(_ text: String, file: StaticString = #filePath, line: UInt = #line) {
        say("FAIL " + text)
        XCTFail(text, file: file, line: line)
    }

    private func check(_ ok: Bool, _ text: String, file: StaticString = #filePath, line: UInt = #line) {
        if !ok { fail(text, file: file, line: line) }
    }

    /// The long scans and tours run in a device-matrix run only (HUNT_CELL set).
    private func matrixOnly() throws {
        if env["HUNT_CELL"]?.isEmpty ?? true { throw XCTSkip("a long scan: runs in a device-matrix run only (HUNT_CELL)") }
    }

    /// The simulator's iOS version ("27.0"): the test runner runs on the same simulator as the app.
    private var runtime: String { UIDevice.current.systemVersion }
    private var oldestRuntime: Bool { runtime.hasPrefix("27.0") }
    private var isPad: Bool { UIDevice.current.userInterfaceIdiom == .pad }

    /// Skips a check that fails, where `when` holds, for a finding another fix is still working on. Delete the line
    /// once that fix is merged.
    private func known(_ finding: String, when: Bool, _ what: String) throws {
        if when { throw XCTSkip("\(finding): \(what) (cell \(cell), iOS \(runtime))") }
    }

    private var dumped = false

    /// A tab's control as the existing tests find it (a button), and, when there is none, whatever element carries the
    /// tab's name, with a dump of what is there (iPad Air 11 in landscape, run 49213199956: no "Home" button at all).
    private func tab(_ name: String) -> XCUIElement {
        let inBar = app.tabBars.buttons[name]
        if inBar.exists { return inBar.firstMatch }
        let b = app.buttons[name].firstMatch
        if b.exists { return b }
        // At 1000 pt and wider the tabs are the sidebar's rows (cells), not buttons (run 49229317730).
        let cell = app.cells[name].firstMatch
        if cell.exists { return cell }
        let anyNamed = app.descendants(matching: .any).matching(NSPredicate(format: "label == %@ OR identifier == %@", name, name))
        if !dumped {
            dumped = true
            let names = ["Home", "Latest", "Gallery", "Experiments", "Sidebar", "sidebar", "Tab", "Settings", "Search"]
            let tree = app.debugDescription.split(separator: "\n").filter { l in names.contains { l.contains($0) } }
            say("no \(name) button; window \(window); lines naming tabs (\(tree.count)):")
            for l in tree.prefix(40) { say("  tree: " + l.trimmingCharacters(in: .whitespaces).prefix(220)) }
            let (_, all) = items()
            let top = all.filter { $0.frame.minY < 140 && $0.frame.height > 1 && $0.type != .other && !$0.id.contains("trace") }
            for i in top.prefix(30) { say("  top-region: \(describe(i)) scroll=\(i.inScroll)") }
        }
        let n = anyNamed.count
        for k in 0..<min(n, 6) {
            let e = anyNamed.element(boundBy: k)
            say("element named \(name): type \(e.elementType.rawValue) frame \(e.frame) hittable \(e.isHittable)")
        }
        return b
    }

    private func any(_ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

    private func button(containing text: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }

    private func launch(_ extra: [String] = []) {
        app.launchArguments += extra
        app.launch()
        let home = app.buttons["Home"].firstMatch, homeRow = app.cells["Home"].firstMatch
        var up = false
        for _ in 0..<45 where !up { up = home.exists || homeRow.exists; if !up { sleep(1) } }
        check(up, "the Home tab appears after launch")
    }

    private var window: CGRect { app.windows.firstMatch.frame }

    /// Swipes up until the element is hittable, at most `swipes` times.
    @discardableResult
    private func reach(_ e: XCUIElement, swipes: Int = 10) -> Bool {
        _ = e.waitForExistence(timeout: 8)
        var i = 0
        while !(e.exists && e.isHittable) && i < swipes {
            app.swipeUp(velocity: .slow)
            i += 1
        }
        return e.exists && e.isHittable
    }

    /// Mean and spread (standard deviation) of the luminance of a picture, 0 to 255, at 96 x 96.
    private func stats(_ image: UIImage) -> (mean: Double, sd: Double) {
        let n = 96
        var px = [UInt8](repeating: 0, count: n * n * 4)
        let ok: Bool = px.withUnsafeMutableBytes { buf -> Bool in
            guard let cg = image.cgImage,
                  let ctx = CGContext(data: buf.baseAddress, width: n, height: n, bitsPerComponent: 8, bytesPerRow: n * 4,
                                      space: CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
            ctx.draw(cg, in: CGRect(x: 0, y: 0, width: n, height: n))
            return true
        }
        guard ok else { return (-1, -1) }
        var sum = 0.0, sq = 0.0
        for i in 0..<(n * n) {
            let l = 0.299 * Double(px[4 * i]) + 0.587 * Double(px[4 * i + 1]) + 0.114 * Double(px[4 * i + 2])
            sum += l
            sq += l * l
        }
        let m = sum / Double(n * n)
        return (m, max(0, sq / Double(n * n) - m * m).squareRoot())
    }

    private func shot(_ name: String) {
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = "hunt-\(cell)-\(name)"
        a.lifetime = .keepAlways
        add(a)
    }

    private func screenStats(_ label: String) -> (mean: Double, sd: Double) {
        let s = stats(XCUIScreen.main.screenshot().image)
        say(String(format: "screen %@ luminance mean %.1f sd %.1f", label, s.mean, s.sd))
        return s
    }

    private struct Item {
        let type: XCUIElement.ElementType
        let label: String
        let id: String
        let frame: CGRect
        let inScroll: Bool
        let inWeb: Bool
    }

    private func items() -> (root: CGRect, list: [Item]) {
        guard let snap = try? app.snapshot() else { return (.zero, []) }
        var out: [Item] = []
        func walk(_ s: XCUIElementSnapshot, scroll: Bool, web: Bool) {
            let t = s.elementType
            out.append(Item(type: t, label: s.label, id: s.identifier, frame: s.frame, inScroll: scroll, inWeb: web))
            let sc = scroll || t == .scrollView || t == .collectionView || t == .table
            let w = web || t == .webView
            for c in s.children { walk(c, scroll: sc, web: w) }
        }
        walk(snap, scroll: false, web: false)
        return (snap.frame, out)
    }

    private func describe(_ i: Item) -> String {
        let f = i.frame
        return "\(i.type.rawValue) '\(i.label.prefix(50))' id='\(i.id)' [\(Int(f.minX)),\(Int(f.minY)) \(Int(f.width))x\(Int(f.height))]"
    }

    /// Elements off the window's edges, and controls on top of each other, on the screen shown now.
    /// Fails for anything outside a scroll view (the bars, the sheet chrome) and for anything wider than the window;
    /// what straddles an edge inside a scroll view is only reported.
    private func geometry(_ screen: String) {
        let (root, all) = items()
        let w = window.width > 0 ? window : root
        say("geometry \(screen): window \(Int(w.width))x\(Int(w.height)), \(all.count) elements")
        let kinds: Set<XCUIElement.ElementType> = [.button, .staticText, .image, .textField, .searchField, .switch, .link, .slider]
        let shown = all.filter { kinds.contains($0.type) && !$0.inWeb && $0.frame.width > 1 && $0.frame.height > 1
            && !$0.id.contains("trace") }
        var bad = 0, soft = 0
        for i in shown {
            let f = i.frame
            let onScreen = f.maxX > w.minX && f.minX < w.maxX && f.maxY > w.minY && f.minY < w.maxY
            guard onScreen else { continue }
            let outX = f.minX < w.minX - 2 || f.maxX > w.maxX + 2
            let outY = f.minY < w.minY - 2 || f.maxY > w.maxY + 2
            let wider = f.width > w.width + 2
            if (wider || ((outX || outY) && !i.inScroll)) && i.type != .image {
                bad += 1
                if bad <= 12 { fail("\(screen): off the window: \(describe(i))") }
            } else if outX || wider {
                soft += 1
                if soft <= 8 { say("\(screen): straddles a side edge (\(i.inScroll ? "in a scroll view" : "an image, outside scroll views")): \(describe(i))") }
            }
        }
        // Controls and words outside scroll views (the bars) must not lie over each other.
        let chrome = shown.filter { !$0.inScroll && ($0.type == .button || $0.type == .staticText || $0.type == .textField
            || $0.type == .searchField) }
        var overlaps = 0
        for a in 0..<chrome.count {
            for b in (a + 1)..<max(a + 1, chrome.count) {
                let fa = chrome[a].frame.insetBy(dx: 1, dy: 1), fb = chrome[b].frame.insetBy(dx: 1, dy: 1)
                // A combined element and its own child (the viewer's "28 of 99") differ by a point: not an overlap.
                guard fa.intersects(fb), !fa.insetBy(dx: -3, dy: -3).contains(fb), !fb.insetBy(dx: -3, dy: -3).contains(fa) else { continue }
                let x = fa.intersection(fb)
                let smaller = min(fa.width * fa.height, fb.width * fb.height)
                guard smaller > 0, x.width * x.height > 0.3 * smaller else { continue }
                overlaps += 1
                if overlaps <= 8 { fail("\(screen): overlap: \(describe(chrome[a])) AND \(describe(chrome[b]))") }
            }
        }
        say("geometry \(screen): \(bad) off the window, \(soft) straddling in scroll views, \(overlaps) overlaps")
    }

    private func audit(_ screen: String) {
        var lines: [String] = []
        do {
            try app.performAccessibilityAudit(for: [.textClipped]) { issue in
                var l = issue.compactDescription
                if let e = issue.element { l += " | '\(e.label.prefix(50))' id='\(e.identifier)'" }
                lines.append(l)
                return true
            }
        } catch { lines.append("audit threw: \(error)") }
        say("text-clipped audit \(screen): \(lines.count) issues" + (lines.isEmpty ? "" : "; " + lines.prefix(6).joined(separator: "; ")))
    }

    // MARK: Tests

    /// Every tab reachable, its main control hittable, the bar's Settings and Search hittable, nothing off the window
    /// or on top of something else (most telling at AX5 on the smallest iPhone and on a phone on its side).
    func test01EveryTabAndItsMainControl() throws {
        try matrixOnly()
        launch()
        sleep(2)
        let mains: [(String, () -> XCUIElement)] = [
            ("Home", { self.button(containing: "Can Artificial Minds Feel") }),
            ("Latest", { self.button(containing: "Artificial Minds and the Law") }),
            ("Gallery", { self.app.buttons["gallery-today"].firstMatch }),
            ("Experiments", { self.button(containing: "Human or Machine") }),
        ]
        for (name, main) in mains {
            let t = tab(name)
            check(t.waitForExistence(timeout: 10), "\(name) tab exists")
            check(t.exists && t.isHittable, "\(name) tab is hittable (frame \(t.exists ? "\(t.frame)" : "none"))")
            if t.exists { t.tap() }
            sleep(2)
            shot("01-\(name.lowercased())")
            for (bar, e) in [("Menu", app.buttons["Menu"].firstMatch), ("Search", app.buttons["Search"].firstMatch)] {
                check(e.exists && e.isHittable, "\(name): the bar's \(bar) button is hittable (exists \(e.exists))")
            }
            geometry(name)
            audit(name)
            let s = screenStats(name)
            check(s.mean > 120, "\(name): the screen is light (the app is light only); mean luminance \(Int(s.mean))")
            let m = main()
            let ok = reach(m, swipes: 12)
            check(ok, "\(name): its main control is reached and hittable (exists \(m.exists))")
            if ok { say("\(name) main control at \(m.frame)") }
        }
    }

    /// Settings, Search and an experiment: each opens, its own controls are reachable, and it closes again.
    func test02SheetsAndCovers() throws {
        try matrixOnly()
        launch()
        sleep(2)
        // Settings.
        app.buttons["Menu"].firstMatch.tap()
        app.buttons["Settings"].firstMatch.tap()
        let done = app.buttons["Done"].firstMatch
        check(done.waitForExistence(timeout: 8) && done.isHittable, "Settings: Done is hittable")
        shot("02-settings")
        let keep = app.buttons.matching(NSPredicate(format: "label IN {'Keep', 'Remove', 'Stop'}")).firstMatch
        check(reach(keep, swipes: 6), "Settings: a Keep row's button is reached")
        let privacy = button(containing: "Privacy policy")
        check(reach(privacy, swipes: 8), "Settings: Privacy policy is reached")
        _ = screenStats("settings")
        if !done.isHittable { for _ in 0..<8 where !done.isHittable { app.swipeDown(velocity: .slow) } }
        if done.exists && done.isHittable { done.tap() } else { fail("Settings: Done no longer hittable after scrolling") }
        sleep(2)
        check(!app.buttons["Done"].firstMatch.exists, "Settings closes with Done")

        // Search.
        app.buttons["Search"].firstMatch.tap()
        let field = app.textFields["search-field"]
        check(field.waitForExistence(timeout: 8) && field.isHittable, "Search: the field is hittable")
        if field.exists {
            field.tap()
            field.typeText("thermostat")
            let count = app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] 'result'")).firstMatch
            check(count.waitForExistence(timeout: 10), "Search: a result count shows")
            say("search count line: '\(count.exists ? count.label : "none")'")
            let row = app.buttons.matching(identifier: "search-row").firstMatch
            check(row.waitForExistence(timeout: 5), "Search: a result row shows")
            if row.exists { say("search row frame \(row.frame), window \(window), field \(field.frame)") }
            shot("02-search")
            // Return puts the keyboard away (B-24); the first result must then be on the screen or one swipe away.
            field.typeText("\n")
            sleep(1)
            var swipes = 0
            while !(row.exists && row.isHittable) && swipes < 6 { app.swipeUp(velocity: .slow); swipes += 1 }
            say("search: first result hittable \(row.exists && row.isHittable) after \(swipes) swipes, frame \(row.exists ? "\(row.frame)" : "-")")
            check(row.exists && row.isHittable, "Search: the first result can be reached with the keyboard away")
        }
        let sDone = app.buttons["Close search"].firstMatch
        check(sDone.exists && sDone.isHittable, "Search: Done is hittable with the keyboard up")
        if sDone.exists && sDone.isHittable { sDone.tap() } else { app.swipeDown(velocity: .fast) }
        sleep(2)

        // An experiment.
        tab("Experiments").tap()
        let row = button(containing: "Human or Machine")
        if reach(row, swipes: 10) {
            row.tap()
            let close = app.buttons["Close"].firstMatch
            check(close.waitForExistence(timeout: 15) && close.isHittable, "Experiment: Close is hittable")
            let t0 = Date()
            let shownE = app.staticTexts.matching(NSPredicate(format: "identifier == 'experiment-trace' AND label CONTAINS 'state: shown'")).firstMatch
            let okE = shownE.waitForExistence(timeout: 25)
            say("experiment: 'state: shown' \(okE) after \(Int(Date().timeIntervalSince(t0))) s")
            sleep(2)
            shot("02-experiment")
            let web = app.webViews.firstMatch
            if web.exists {
                let s = stats(web.screenshot().image)
                say(String(format: "experiment page luminance mean %.1f sd %.1f, frame %@", s.mean, s.sd, "\(web.frame)"))
                check(s.sd > 1.5, "Experiment: the page is not blank (sd \(s.sd))")
            } else { fail("Experiment: no web view") }
            geometry("experiment")
            if close.exists && close.isHittable { close.tap() }
            check(tab("Experiments").waitForExistence(timeout: 8), "Experiment: Close returns to the tabs")
        } else { fail("Experiments: no Human or Machine row") }
    }

    private func readerShown() -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "identifier == 'reader-trace' AND label CONTAINS 'state: shown'")).firstMatch
    }

    /// Waits for the reader's page. The hidden trace's label is cut by the accessibility layer once the trace is long
    /// (iPad mini, run 49213199956: the label ended mid-line and "state: shown" was never seen though the page was
    /// drawn), so "page shown" and "cover lifted" count too, and the label's length is printed.
    private func waitReader(_ label: String, timeout: TimeInterval = 45) -> Bool {
        let start = Date()
        let trace = app.staticTexts["reader-trace"].firstMatch
        let words = ["state: shown", "page shown", "cover lifted"]
        while Date().timeIntervalSince(start) < timeout {
            if trace.exists {
                let l = trace.label
                if let w = words.first(where: { l.contains($0) }) {
                    say("reader \(label): '\(w)' after \(Int(Date().timeIntervalSince(start))) s (trace label \(l.count) characters)")
                    return true
                }
            }
            sleep(1)
        }
        let l = trace.exists ? trace.label : ""
        say("reader \(label): none of \(words) in \(Int(timeout)) s; trace label \(l.count) characters; tail: "
            + String(l.suffix(300)).replacingOccurrences(of: "\n", with: " | "))
        return false
    }

    /// The reader's own controls inside the window (the page itself is not walked: its 1,900 elements timed the
    /// snapshot out on iOS 27.0, run 49213199956).
    private func readerChrome(_ label: String) {
        let w = window
        for name in ["Home", "Contents", "Share", "More"] {
            let b = app.buttons[name].firstMatch
            guard b.exists else { say("reader \(label): no \(name) button"); continue }
            let f = b.frame
            say("reader \(label): \(name) at \(f) hittable \(b.isHittable)")
            if b.isHittable { check(w.insetBy(dx: -1, dy: -1).contains(f), "reader \(label): \(name) inside the window (\(f) in \(w))") }
        }
    }

    private func readerPage(_ label: String) {
        let web = app.webViews.firstMatch
        guard web.exists else { return fail("reader \(label): no web view") }
        let f = web.frame, w = window
        say("reader \(label): web view \(f), window \(w)")
        check(f.minX >= w.minX - 1 && f.maxX <= w.maxX + 1, "reader \(label): the page stays inside the window sideways")
        check(f.width >= min(w.width, 400) * 0.5, "reader \(label): the page is not squeezed (width \(Int(f.width)))")
        let s = stats(web.screenshot().image)
        say(String(format: "reader %@: page luminance mean %.1f sd %.1f", label, s.mean, s.sd))
        check(s.sd > 1.5, "reader \(label): the page is not blank (sd \(String(format: "%.2f", s.sd)))")
        check(s.mean > 120, "reader \(label): the page is light (mean \(Int(s.mean)))")
    }

    private func backVisible() -> XCUIElement {
        let back = app.readerLogo
        if !(back.exists && back.isHittable) {
            app.webViews.firstMatch.swipeDown(velocity: .slow)
            sleep(1)
        }
        return back
    }

    /// The reader opens, scrolls and returns, and keeps its page through a turn and back (iPad landscape, phones).
    func test03ReaderOpensScrollsTurnsAndReturns() throws {
        try matrixOnly()
        launch()
        tab("Latest").tap()
        let row = button(containing: "Artificial Minds and the Law")
        guard reach(row, swipes: 10) else { return fail("Latest: no law essay row") }
        row.tap()
        check(waitReader("opened"), "reader: the page is shown within 45 s")
        sleep(3)
        shot("03-reader")
        readerPage("opened")
        readerChrome("opened")
        if UIDevice.current.userInterfaceIdiom == .pad {
            say("reader: Contents column shown: \(app.buttons["The arguments"].firstMatch.exists) (window width \(Int(window.width)))")
        }
        app.webViews.firstMatch.swipeUp(velocity: .slow)
        app.webViews.firstMatch.swipeUp(velocity: .slow)
        sleep(2)
        shot("03-reader-scrolled")
        readerPage("scrolled")

        // A turn and back.
        let other: UIDeviceOrientation = landscape ? .portrait : .landscapeLeft
        XCUIDevice.shared.orientation = other
        sleep(4)
        shot("03-reader-turned")
        readerPage("turned")
        readerChrome("turned")
        let backTurned = backVisible()
        check(backTurned.exists && backTurned.isHittable, "reader turned: Back is reachable")
        XCUIDevice.shared.orientation = homeOrientation
        sleep(4)
        shot("03-reader-turned-back")
        readerPage("turned back")
        let trace = app.staticTexts["reader-trace"].firstMatch
        if trace.exists { say("reader trace tail: " + String(trace.label.suffix(400)).replacingOccurrences(of: "\n", with: " | ")) }

        let back = backVisible()
        check(back.exists && back.isHittable, "reader: Back is reachable after scrolling and turning")
        if back.exists && back.isHittable { app.readerSwipeBack() }
        sleep(2)
        check(!app.staticTexts["reader-trace"].firstMatch.exists, "reader: Back leaves the reader")
        check(tab("Latest").exists && tab("Latest").isHittable, "reader: back on the tabs, Latest hittable")
        geometry("Latest after reader")
    }

    /// The gallery's picture viewer opens with its controls inside the window and closes.
    #if AM_ISOLATED_REGRESSION
    func test04Viewer() throws {
        throw XCTSkip("Isolated simulator excludes system handoffs. Retest separately.")
    }
    #else
    func test04Viewer() {
        launch()
        tab("Gallery").tap()
        let today = app.buttons["gallery-today"].firstMatch
        guard reach(today, swipes: 2) else { return fail("Gallery: Today's picture not hittable") }
        let s = stats(today.screenshot().image)
        say(String(format: "gallery today luminance mean %.1f sd %.1f", s.mean, s.sd))
        check(s.sd > 1.5, "Gallery: Today's picture is drawn (sd \(s.sd))")
        today.tap()
        let close = any("viewer-close")
        check(close.waitForExistence(timeout: 8) && close.isHittable, "viewer: Close is hittable")
        sleep(3)
        shot("04-viewer")
        geometry("viewer")
        let more = app.buttons["More"].firstMatch
        say("viewer: More exists \(more.exists) hittable \(more.exists && more.isHittable) frame \(more.exists ? "\(more.frame)" : "-")")
        if close.exists && close.isHittable { close.tap() }
        check(today.waitForExistence(timeout: 8), "viewer: Close returns to the gallery")
        // More, then Share (JourneyTests.testTabsAndViewer: Share "not hittable" on iOS 27.0 only, run 49213199956).
        today.tap()
        guard more.waitForExistence(timeout: 8), more.isHittable else { return fail("viewer: More not hittable") }
        more.tap()
        let share = app.buttons["Share"].firstMatch
        _ = share.waitForExistence(timeout: 5)
        for wait in [0, 1, 2, 4] where !(share.exists && share.isHittable) {
            sleep(UInt32(wait))
            say("viewer menu after +\(wait) s: Share exists \(share.exists) hittable \(share.exists && share.isHittable) frame \(share.exists ? "\(share.frame)" : "-")")
        }
        let (_, all) = items()
        for i in all where i.label == "Share" || i.label == "Save to Photos" || i.type == .menuItem {
            say("viewer menu element: \(describe(i))")
        }
        check(share.exists && share.isHittable, "viewer: the More menu's Share is hittable")
        if share.exists && share.isHittable {
            share.tap()
            let sheet = app.otherElements["ActivityListView"].firstMatch
            check(sheet.waitForExistence(timeout: 8), "viewer: the share sheet opens")
            shot("04-viewer-share")
        }
    }
    #endif

    /// A cold launch with no connection and nothing kept: the bundled Starter shows Home, Latest, the gallery's
    /// picture, the newest essay and search.
    func test05ColdLaunchOfflineFromTheStarter() throws {
        try matrixOnly()
        launch(["-uiTestingOffline", "-uiTestingFreshFolder"])
        sleep(3)
        check(app.staticTexts["No connection. What is kept still opens."].waitForExistence(timeout: 10), "offline line shows")
        shot("05-offline-home")
        check(reach(button(containing: "Can Artificial Minds Feel"), swipes: 4), "offline Home: card 2 is there")
        let home = screenStats("offline home")
        check(home.sd > 1.5, "offline Home is drawn")
        tab("Gallery").tap()
        let today = app.buttons["gallery-today"].firstMatch
        if reach(today, swipes: 2) {
            sleep(2)
            let s = stats(today.screenshot().image)
            say(String(format: "offline gallery today luminance mean %.1f sd %.1f", s.mean, s.sd))
            check(s.sd > 1.5, "offline Gallery: Today's picture is drawn from the Starter (sd \(s.sd))")
            check(!any("picture-failed").exists, "offline Gallery: no failed picture")
        } else { fail("offline Gallery: Today's picture not hittable") }
        tab("Latest").tap()
        let row = button(containing: "Artificial Minds and the Law")
        if reach(row, swipes: 10) {
            row.tap()
            check(waitReader("offline", timeout: 30), "offline: the bundled essay is shown")
            sleep(3)
            readerPage("offline")
            let back = backVisible()
            if back.exists && back.isHittable { app.readerSwipeBack() }
            sleep(2)
        } else { fail("offline Latest: no law essay row") }
        app.buttons["Search"].firstMatch.tap()
        let field = app.textFields["search-field"]
        if field.waitForExistence(timeout: 8) {
            field.tap()
            field.typeText("thermostat")
            let count = app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] 'result'")).firstMatch
            check(count.waitForExistence(timeout: 10), "offline Search: a result count shows")
            say("offline search count line: '\(count.exists ? count.label : "none")'")
            check(app.buttons.matching(identifier: "search-row").firstMatch.waitForExistence(timeout: 5),
                  "offline Search: the bundled index finds 'thermostat'")
        } else { fail("offline Search: no field") }
    }

    /// Latest's rows and month headings in order, read in short drags that stop dead (no fling), so no row can be
    /// skipped between two looks; every month heading must have its row under it.
    private func latestScan(_ label: String) -> [String] {
        tab("Latest").tap()
        sleep(3)
        var order: [String] = []
        var quiet = 0
        var step = 0
        let months = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October",
                      "November", "December"]
        let win = window
        while step < 60 && quiet < 4 {
            let (_, all) = items()
            let shown = all.filter { i in
                let low = i.label.lowercased()
                return i.inScroll && !i.label.isEmpty && i.frame.height > 1 && i.frame.intersects(win) &&
                    ((i.type == .button) || (i.type == .staticText && months.contains { low.hasPrefix($0.lowercased() + " ") }))
            }.sorted { $0.frame.minY < $1.frame.minY }
            var added = false
            for i in shown {
                let kind: String = i.type == .button ? "row " : "heading "
                let tag: String = kind + String(i.label.prefix(60))
                if !order.contains(tag) { order.append(tag); added = true; say("\(label) step \(step): \(tag) at y \(Int(i.frame.minY))") }
            }
            quiet = added ? 0 : quiet + 1
            let from = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.72))
            let to = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.50))
            from.press(forDuration: 0.05, thenDragTo: to, withVelocity: .slow, thenHoldForDuration: 0.4)
            step += 1
        }
        say("\(label): \(order.filter { $0.hasPrefix("row ") }.count) rows, \(order.filter { $0.hasPrefix("heading ") }.count) headings after \(step) drags")
        for (k, h) in order.enumerated() where h.hasPrefix("heading ") {
            let next = k + 1 < order.count ? order[k + 1] : "end"
            check(next.hasPrefix("row "), "\(label): \(h) has a row under it (next: \(next))")
        }
        for title in ["The AI-Future Canon", "Who Killed Aldous Finch", "A Talking Machine of Your Own", "Still Point Gallery",
                      "Artificial Minds and the Law"] {
            check(order.contains { $0.contains(title) }, "\(label) lists \(title)")
        }
        return order
    }

    /// Latest read in short drags; every month heading must have its row under it. Then the same piece through Search.
    /// (iOS 27.0: no August heading and no Canon row on the SE in run 49235900671, while 27.2 lists both.)
    func test07LatestByShortDrags() throws {
        try matrixOnly()
        launch()
        _ = latestScan("Latest by short drags")
        app.buttons["Search"].firstMatch.tap()
        let field = app.textFields["search-field"]
        if field.waitForExistence(timeout: 8) {
            field.tap()
            field.typeText("Canon")
            let rows = app.buttons.matching(identifier: "search-row")
            _ = rows.firstMatch.waitForExistence(timeout: 8)
            var labels: [String] = []
            for k in 0..<min(rows.count, 8) { labels.append(String(rows.element(boundBy: k).label.prefix(70))) }
            say("search 'Canon': \(rows.count) rows: \(labels)")
            let count = app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] 'result'")).firstMatch
            say("search 'Canon' count line: '\(count.exists ? count.label : "none")'")
            let (_, all) = items()
            for i in all where i.label.localizedCaseInsensitiveContains("canon") { say("  search 'Canon' element: \(describe(i))") }
            check(all.contains { $0.label.contains("AI-Future Canon") }, "Search shows The AI-Future Canon")
        } else { fail("Search: no field") }
    }

    /// The viewer's More menu: when Share reports not hittable (iOS 27.0), press where it is drawn and see whether the
    /// share sheet opens, to tell a menu that cannot be used from an accessibility report that is wrong.
    #if AM_ISOLATED_REGRESSION
    func test08ViewerShareByPlace() throws {
        throw XCTSkip("Isolated simulator excludes system handoffs. Retest separately.")
    }
    #else
    func test08ViewerShareByPlace() {
        launch()
        tab("Gallery").tap()
        let today = app.buttons["gallery-today"].firstMatch
        guard reach(today, swipes: 2) else { return fail("Gallery: Today's picture not hittable") }
        today.tap()
        let more = app.buttons["More"].firstMatch
        guard more.waitForExistence(timeout: 8) else { return fail("viewer: no More") }
        sleep(2)
        let before = Set(items().list.map { "\($0.type.rawValue) \($0.label)" })
        more.tap()
        let share = app.buttons["Share"].firstMatch
        guard share.waitForExistence(timeout: 5) else {
            say("viewer: More hittable \(more.isHittable) frame \(more.frame), window \(window)")
            for i in items().list where !before.contains("\(i.type.rawValue) \(i.label)") { say("  new after More: \(describe(i))") }
            return fail("viewer: no Share in the menu")
        }
        sleep(2)
        let hittable = share.isHittable
        let f = share.frame
        say("viewer menu: Share hittable \(hittable) frame \(f), window \(window)")
        let (_, all) = items()
        for i in all where i.frame.intersects(f) && i.frame.height > 1 && i.type != .application && i.type != .window {
            say("  under Share's place: \(describe(i))")
        }
        let w = window
        let point = app.coordinate(withNormalizedOffset: CGVector(dx: 0, dy: 0))
            .withOffset(CGVector(dx: f.midX - w.minX, dy: f.midY - w.minY))
        point.tap()
        let sheet = app.otherElements["ActivityListView"].firstMatch
        let opened = sheet.waitForExistence(timeout: 8)
        say("viewer: pressing Share's place opens the share sheet: \(opened)")
        shot("08-viewer-share-by-place")
        check(opened, "viewer: pressing the More menu's Share opens the share sheet (hittable said \(hittable))")
    }
    #endif

    /// The on-screen keyboard on screens that take hardware keys through KeyCatcher (a hidden first responder): the
    /// viewer, the reader, Settings. On iOS 27.0 a keyboard stood over the viewer's More menu (run 49235900671).
    func test09NoKeyboardWithoutAField() throws {
        try matrixOnly()
        launch()
        sleep(2)
        func keyboard(_ screen: String) {
            let k = app.keyboards.firstMatch
            let up = k.waitForExistence(timeout: 2)
            say("keyboard on \(screen): \(up) \(up ? "frame \(k.frame)" : "") window \(window)")
            check(!up, "no on-screen keyboard on \(screen)")
        }
        keyboard("Home")
        tab("Gallery").tap()
        let today = app.buttons["gallery-today"].firstMatch
        if reach(today, swipes: 2) {
            today.tap()
            sleep(3)
            keyboard("the viewer")
            let close = any("viewer-close")
            if close.exists && close.isHittable { close.tap() } else { app.swipeDown(velocity: .fast) }
            sleep(2)
            keyboard("Gallery after the viewer")
        } else { fail("Gallery: Today's picture not hittable") }
        app.buttons["Menu"].firstMatch.tap()
        app.buttons["Settings"].firstMatch.tap()
        sleep(3)
        keyboard("Settings")
        let done = app.buttons["Done"].firstMatch
        if done.exists && done.isHittable { done.tap() }
        sleep(2)
        tab("Latest").tap()
        let row = button(containing: "Artificial Minds and the Law")
        if reach(row, swipes: 6) {
            row.tap()
            _ = waitReader("keyboard", timeout: 30)
            sleep(2)
            keyboard("the reader")
        } else { fail("Latest: no law essay row") }
    }

    /// Latest from the bundled Starter alone (no connection, a fresh folder), against Latest with the connection: tells
    /// a list that loses a section when the newer index arrives from one that never has it.
    func test10LatestOfflineAndOnline() throws {
        try matrixOnly()
        launch(["-uiTestingOffline", "-uiTestingFreshFolder"])
        _ = latestScan("Latest offline")
        app.terminate()
        app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-latestLastVisit", "", "-introDismissed", "YES"] + extraArgs
        launch(["-uiTestingFreshFolder"])
        _ = latestScan("Latest online, fresh folder")
        sleep(20)
        _ = latestScan("Latest online after 20 s")
    }
}
