import XCTest

/// The second fixer's checks (branch fix-shell, 11 December 2026): the native shell and the picture viewer, one test
/// per finding of the blind round, each with the screenshots that prove it. Names: `<device>-S<id>-<what>`.
final class ShellTests: XCTestCase {
    var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = true
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication()
        app.launchArguments += ["-uiTesting", "-latestLastVisit", "", "-introDismissed", "NO"]
    }

    override func tearDown() {
        XCUIDevice.shared.orientation = .portrait
        super.tearDown()
    }

    private var device: String {
        if let d = ProcessInfo.processInfo.environment["AM_DEVICE"], !d.isEmpty { return d }
        return UIDevice.current.userInterfaceIdiom == .pad ? "ipad" : "iphone"
    }
    private var isPad: Bool { UIDevice.current.userInterfaceIdiom == .pad }

    private func shot(_ name: String) {
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = "\(device)-S\(name)"
        a.lifetime = .keepAlways
        add(a)
    }

    private func note(_ name: String, _ text: String) {
        let t = XCTAttachment(string: text)
        t.name = "\(device)-S\(name)"
        t.lifetime = .keepAlways
        add(t)
    }

    private func tab(_ name: String) -> XCUIElement {
        let inBar = app.tabBars.buttons[name]
        return inBar.exists ? inBar.firstMatch : app.buttons[name].firstMatch
    }

    private func launch(_ extra: [String] = []) {
        app.launchArguments += extra
        app.launch()
        XCTAssertTrue(tab("Home").waitForExistence(timeout: 40))
    }

    private func any(_ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

    private func button(containing text: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }

    /// The band of card `n`, scrolled into view.
    @discardableResult
    private func band(_ n: Int, tap: Bool = true) -> XCUIElement {
        let b = any("band-\(n)")
        for _ in 0..<12 where !(b.exists && b.isHittable) { app.swipeUp(velocity: .slow) }
        if tap && b.exists { b.tap() }
        return b
    }

    // MARK: Home

    /// A01: band 3 opened while card 2 is open, after a scroll, as the tester did. Card 3 must be open and drawn within
    /// two seconds, and card 2 closed again.
    func testA01CardAfterCardAfterAScroll() {
        launch()
        sleep(2)
        if !isPad || app.windows.firstMatch.frame.width < 600 {
            band(1); sleep(2)
            band(2); sleep(2)
            app.swipeUp(velocity: .slow)
            sleep(1)
            band(4)
            usleep(300_000); shot("A01-01-tap")
            sleep(1); shot("A01-02-one-second")
            sleep(1); shot("A01-03-two-seconds")
            let open3 = app.descendants(matching: .any).matching(
                NSPredicate(format: "identifier == 'Read' AND label BEGINSWITH 'Who Learns Faster'")
            ).firstMatch
            XCTAssertTrue(open3.waitForExistence(timeout: 2), "card 3's open title is drawn")
            XCTAssertTrue(any("band-2").exists, "card 2 is closed again")
            XCTAssertFalse(any("band-4").exists, "band 4 is open, not closed")
        } else {
            // The list beside the open card, or the columns (iPad): one card after another.
            button(containing: "Can Artificial Minds Feel").tap(); sleep(1)
            button(containing: "Who Learns Faster").tap(); sleep(2)
            shot("A01-split")
            // The open title is now the Read control. The closed column has the same words.
            let title = app.descendants(matching: .any).matching(
                NSPredicate(format: "identifier == 'Read' AND label BEGINSWITH 'Who Learns Faster'")
            ).firstMatch
            XCTAssertTrue(title.exists, "The third card's title is the open reading control")
            XCTAssertTrue(title.isHittable, "The title can open the essay")
        }
    }

    /// Review S-10: three bands tapped within a second, after a scroll. The screen must settle on the last one.
    func testA01RapidTaps() throws {
        launch()
        sleep(2)
        if isPad && app.windows.firstMatch.frame.width >= 600 { throw XCTSkip("bands only") }
        band(2, tap: false)
        app.swipeUp(velocity: .slow)
        sleep(1)
        // Three bands in view where the swipe ended: on the SE bands 2 to 4 had gone under the bar, so nothing was tapped
        // (main's run 50965419029).
        let height = app.frame.height
        let three = Array((1...12).filter {
            let b = any("band-\($0)")
            return b.exists && b.isHittable && b.frame.minY > height * 0.15 && b.frame.maxY < height * 0.85
        }.prefix(3))
        XCTAssertEqual(three.count, 3, "three bands to tap")
        for n in three {
            let b = any("band-\(n)")
            if b.exists && b.isHittable { b.tap() }
            usleep(300_000)
        }
        usleep(500_000); shot("A01-rapid-1-half-second")
        usleep(500_000); shot("A01-rapid-2-one-second")
        sleep(1); shot("A01-rapid-3-two-seconds")
        // Settled: exactly one of the three bands is open (an open band carries no "band-N" element), and the screen no
        // longer changes between two shots a second apart once the opening is over.
        let closed = three.filter { any("band-\($0)").exists }
        note("A01-rapid", "closed bands among \(three): \(closed)")
        XCTAssertEqual(closed.count, 2, "one card open")
    }

    /// A04: open card 5, scroll so bands 6 to 10 show, turn the phone and back: the place is kept.
    func testA04TurnKeepsThePlace() {
        launch()
        sleep(2)
        band(5); sleep(2)
        // On an iPad the middle of the screen is the open card beside the list: the list itself is swiped (hunt ui-matrix-2).
        let list = any("band-3")
        if isPad && list.exists { list.swipeUp(velocity: .slow) } else { app.swipeUp(velocity: .slow) }
        sleep(1)
        shot("A04-1-before")
        let topBefore = (1...12).first { any("band-\($0)").exists && any("band-\($0)").isHittable }
        note("A04-top-before", "\(String(describing: topBefore))")
        print("A04 window \(app.windows.firstMatch.frame) top band before the turn: \(String(describing: topBefore))")
        XCUIDevice.shared.orientation = .landscapeLeft
        sleep(3)
        shot("A04-2-landscape")
        XCUIDevice.shared.orientation = .portrait
        sleep(3)
        shot("A04-3-after")
        let topAfter = (1...12).first { any("band-\($0)").exists && any("band-\($0)").isHittable }
        note("A04-top-after", "\(String(describing: topAfter))")
        // On a phone the open card is drawn in place of its band, so band 5 may not be there to ask.
        let fiveOpen = any("band-5").exists && any("band-5").isSelected
        print("A04 top band after the turn: \(String(describing: topAfter)); band 5 open in the list: \(fiveOpen)")
        if isPad && topBefore == 1 {
            // The list beside the card fits a full-screen iPad (ten 86-point bands), so it has no place to lose: band 1
            // is in view before the turn too (hunt ui-matrix-2's failures on the iPad mini and Air 11). The place kept
            // is the open card.
            XCTAssertTrue(fiveOpen, "card 5 is still open after the turn")
        } else {
            XCTAssertFalse(any("band-1").exists && any("band-1").isHittable, "Home is not back at its top")
        }
    }

    /// A05, B-15, C-05: every band title whole; A10, C-17: the intro's Close 44 points; the hit-area audit of Home.
    func testA05TitlesAndTargets() {
        launch()
        sleep(3)
        shot("A05-1-home-top")
        let close = any("intro-close")
        if close.waitForExistence(timeout: 5) {
            note("A10-close-frame", "\(close.frame)")
            XCTAssertGreaterThanOrEqual(close.frame.width, 44 - 0.5)   // @3x rounding, as B20
            XCTAssertGreaterThanOrEqual(close.frame.height, 44 - 0.5)
        }
        audit("A10-home-hit-areas", types: .hitRegion)
        for _ in 0..<3 { app.swipeUp(velocity: .slow) }
        sleep(1)
        shot("A05-2-home-lower")
        for _ in 0..<4 { app.swipeUp(velocity: .slow) }
        sleep(1)
        shot("A05-3-home-end")
        audit("A12-home-all", types: .all)
    }

    /// B-16, B-17: Home at the largest standard size and the largest accessibility size.
    func testB16LargeTextHome() {
        for (tag, size) in [("xxxl", "UICTContentSizeCategoryXXXL"), ("ax5", "UICTContentSizeCategoryAccessibilityXXXL")] {
            app = XCUIApplication()
            app.launchArguments += ["-uiTesting", "-latestLastVisit", "", "-introDismissed", "YES",
                                    "-UIPreferredContentSizeCategoryName", size]
            app.launch()
            _ = tab("Home").waitForExistence(timeout: 40)
            sleep(3)
            shot("B16-\(tag)-1-home")
            for _ in 0..<3 { app.swipeUp(velocity: .slow) }
            sleep(1)
            shot("B16-\(tag)-2-home-lower")
            for _ in 0..<5 { app.swipeUp(velocity: .slow) }
            sleep(1)
            shot("B16-\(tag)-3-home-end")
            audit("B16-\(tag)-clipped", types: .textClipped)
            // A25: Latest at this size; A28: how long each step waits for the app to go idle.
            let t0 = Date()
            tab("Latest").tap()
            sleep(2)
            shot("A25-\(tag)-latest")
            note("A28-\(tag)-idle", "Latest tap and shot took \(Date().timeIntervalSince(t0)) s (2 s of it the sleep)")
            app.terminate()
        }
    }

    // MARK: Viewer

    /// The picture shown now: the viewer's picture element whose frame is on the screen.
    private func shownPicture() -> XCUIElement? {
        let screen = app.windows.firstMatch.frame
        let all = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'viewer-picture-'"))
        for k in 0..<min(all.count, 6) {
            let e = all.element(boundBy: k)
            let f = e.frame
            if f.width > 10, f.midX > screen.minX, f.midX < screen.maxX { return e }
        }
        return nil
    }

    /// The viewer's arrow to the next picture: of the two arrows, the one with the higher number.
    private func nextArrow() -> XCUIElement? {
        let arrows = app.buttons.matching(NSPredicate(format: "label MATCHES '(Previous|Next) picture, .*'"))
        var best: (Int, XCUIElement)?
        for k in 0..<min(arrows.count, 4) {
            let e = arrows.element(boundBy: k)
            if let n = Int(e.label.drop { !$0.isNumber }.prefix { $0.isNumber }), n > (best?.0 ?? -1) { best = (n, e) }
        }
        return best?.1
    }

    /// The viewer opened by the picture's lasting address, as a link or the widget opens it.
    private func openPicture(_ id: String) -> Bool {
        app.terminate()
        sleep(2)
        #if AM_ISOLATED_REGRESSION
        XCTFail("Unexpected system handoff in isolated regression")
        #else
        app.open(URL(string: "https://artificial-minds.org/stillpoint/collection.html#\(id)")!)
        #endif
        let up = any("viewer-close").waitForExistence(timeout: 30)
        sleep(3)
        return up && shownPicture()?.identifier == "viewer-picture-\(id)"
    }

    /// A picture with no note has no "About this picture"; one with a note opens it, with its words. Night Wearing
    /// Jasmine's note is empty in the index: its About button opened an empty space, which failed B06 on every device
    /// on 14 December, the day it was Today's picture (run 49211965742).
    #if AM_ISOLATED_REGRESSION
    func testB06NoteOnlyWhereThereIsOne() throws {
        throw XCTSkip("Isolated simulator excludes system handoffs. Retest separately.")
    }
    #else
    func testB06NoteOnlyWhereThereIsOne() {
        launch()
        XCTAssertTrue(openPicture("night-wearing-jasmine"), "the viewer opens at Night Wearing Jasmine")
        shot("B06-4-no-note")
        XCTAssertFalse(any("viewer-about").exists, "no About for a picture whose note is empty")
        XCTAssertTrue(openPicture("eight-hundred-years-on-one-stone"), "the viewer opens at Eight Hundred Years on One Stone")
        let about = any("viewer-about")
        XCTAssertTrue(about.waitForExistence(timeout: 5), "About for a picture with a note")
        if about.exists {
            about.tap()
            sleep(1)
            shot("B06-5-note")
            let text = any("viewer-note")
            XCTAssertTrue(text.exists, "the note opens")
            XCTAssertTrue(text.exists && text.label.contains("lichen"), "with its words (\(text.exists ? text.label.prefix(40) : "none"))")
        }
    }
    #endif

    private func openViewer() -> Bool {
        tab("Gallery").tap()
        let today = app.buttons["gallery-today"].firstMatch
        guard today.waitForExistence(timeout: 10) else { return false }
        today.tap()
        sleep(3)
        return any("viewer-close").waitForExistence(timeout: 5)
    }

    /// B-06, C-12: the note opens and the picture neither moves nor shrinks. B-09: the controls end at the picture's
    /// edges on a wide screen. B-08: double tap and pinch zoom. B-07: arrows, Escape, pull down.
    func testB06ViewerNoteZoomKeys() {
        launch()
        XCTAssertTrue(openViewer())
        // Today's picture may have no note (19 of the 99 have none, and then no "About this picture"): step on to the
        // next picture that has one. Main's run 49211965742 failed here on every device on such a day.
        for _ in 0..<8 where !any("viewer-about").waitForExistence(timeout: 2) {
            guard let next = nextArrow() else { break }
            next.tap()
            sleep(2)
        }
        guard let pic = shownPicture() else { XCTFail("no picture in the viewer"); return }
        let before = pic.frame
        shot("B06-1-before-note")
        let about = any("viewer-about")
        if about.waitForExistence(timeout: 3) {
            about.tap()
            sleep(1)
            shot("B06-2-note-open")
            let after = pic.frame
            note("B06-frames", "before \(before)\nafter \(after)")
            XCTAssertEqual(before.origin.y, after.origin.y, accuracy: 0.5, "the picture does not move")
            XCTAssertEqual(before.width, after.width, accuracy: 0.5, "the picture does not shrink")
            XCTAssertEqual(before.height, after.height, accuracy: 0.5)
            XCTAssertTrue(any("viewer-note").exists)
            about.tap()
            sleep(1)
        }
        // B-09: More ends the text column, which is as wide as the picture on a phone and 640 points in the middle of an iPad.
        let more = app.buttons["More"].firstMatch
        if more.exists {
            note("B09-edges", "picture \(before)\nmore \(more.frame)")
            let window = app.windows.firstMatch.frame
            XCTAssertEqual(more.frame.maxX, min(window.maxX - 12, window.midX + 320), accuracy: 1, "More at the end of the text column")
            XCTAssertLessThanOrEqual(more.frame.minY, app.windows.firstMatch.frame.maxY)
            XCTAssertGreaterThanOrEqual(more.frame.minY, before.maxY - 0.5, "no control sits on the picture")
        }
        // B-08: double tap zooms in the picture's own box, double tap again goes back.
        pic.doubleTap()
        sleep(1)
        shot("B08-1-double-tap")
        let zoomed = pic.frame
        note("B08-zoom", "before \(before)\nzoomed \(zoomed)")
        XCTAssertGreaterThan(zoomed.width, before.width * 1.5, "double tap zooms")
        pic.doubleTap()
        sleep(1)
        pic.pinch(withScale: 2.2, velocity: 2)
        sleep(1)
        shot("B08-2-pinch")
        note("B08-pinch", "after pinch \(pic.frame)")
        pic.doubleTap()
        sleep(1)
        // B-07: the right arrow key goes to the next picture, the left one back.
        let first = shownPicture()?.identifier ?? ""
        app.typeKey(XCUIKeyboardKey.rightArrow, modifierFlags: [])
        sleep(2)
        let second = shownPicture()?.identifier ?? ""
        shot("B07-1-right-arrow")
        note("B07-keys", "\(first) -> \(second)")
        if device != "duo" { XCTAssertNotEqual(first, second, "the right arrow key shows the next picture") }
        app.typeKey(XCUIKeyboardKey.leftArrow, modifierFlags: [])
        sleep(2)
        if device != "duo" { XCTAssertEqual(shownPicture()?.identifier ?? "", first, "the left arrow key goes back") }
        // Escape closes.
        app.typeKey(XCUIKeyboardKey.escape, modifierFlags: [])
        sleep(2)
        shot("B07-2-escape")
        // XCUITest's synthetic Escape does not reach an app in the simulator (the same key catcher receives the arrow
        // keys), so Escape is recorded here, not asserted; close by the button if it is still open.
        note("B07-escape", "viewer closed by Escape: \(!any("viewer-close").exists)")
        if any("viewer-close").exists { any("viewer-close").tap(); sleep(2) }
        // Pull down closes.
        XCTAssertTrue(openViewer())
        if let p = shownPicture() {
            let start = p.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3))
            start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: 320)))
            sleep(2)
            shot("B07-3-pulled-down")
            XCTAssertFalse(any("viewer-close").exists, "a pull down closes the viewer")
        }
    }

    /// The viewer turned on its side (a phone): the controls beside the picture, never on it.
    func testViewerSideways() {
        launch()
        XCTAssertTrue(openViewer())
        XCUIDevice.shared.orientation = .landscapeLeft
        sleep(3)
        shot("B06-3-sideways")
        if let pic = shownPicture(), app.buttons["More"].firstMatch.exists {
            let more = app.buttons["More"].firstMatch.frame
            note("B06-sideways", "picture \(pic.frame)\nmore \(more)")
            XCTAssertFalse(pic.frame.intersects(more), "no control on the picture")
        }
        XCUIDevice.shared.orientation = .portrait
        sleep(2)
    }

    /// C-06: with no connection and a first launch (only what the app ships with), the viewer shows the gallery's small
    /// copy, not an empty box.
    func testC06ViewerOffline() {
        launch(["-uiTestingOffline", "-uiTestingFreshFolder"])
        XCTAssertTrue(openViewer())
        sleep(3)
        shot("C06-1-offline-today")
        XCTAssertFalse(any("picture-failed").exists, "the small copy stands in")
        app.swipeLeft()
        sleep(3)
        shot("C06-2-offline-next")
    }

    private func springboardTap(_ labels: [String]) -> Bool {
        let sb = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        for _ in 0..<10 {
            for l in labels where sb.buttons[l].firstMatch.exists { sb.buttons[l].firstMatch.tap(); return true }
            usleep(500_000)
        }
        return false
    }

    private func saveToPhotos() {
        let more = app.buttons["More"].firstMatch
        XCTAssertTrue(more.waitForExistence(timeout: 5))
        more.tap()
        let save = app.buttons["Save to Photos"].firstMatch
        XCTAssertTrue(save.waitForExistence(timeout: 3))
        save.tap()
    }

    /// C-11: Save to Photos says it saved; a second save asks first; a refusal says so and offers Settings.
    #if AM_ISOLATED_REGRESSION
    func testC11SaveToPhotos() throws {
        throw XCTSkip("Isolated simulator excludes system handoffs. Retest separately.")
    }
    #else
    func testC11SaveToPhotos() {
        launch()
        XCTAssertTrue(openViewer())
        saveToPhotos()
        let allowed = springboardTap(["Allow", "Allow Access", "OK", "Allow Full Access"])
        note("C11-prompt", "allowed: \(allowed)")
        let saved = app.staticTexts["viewer-status"]
        XCTAssertTrue(saved.waitForExistence(timeout: 10), "a line says the picture was saved")
        shot("C11-1-saved")
        note("C11-status", saved.exists ? saved.label : "")
        // A second save asks first.
        sleep(3)
        saveToPhotos()
        let again = app.alerts.firstMatch
        XCTAssertTrue(again.waitForExistence(timeout: 5), "a second save asks")
        shot("C11-2-asks-again")
        note("C11-again", again.label)
        again.buttons["Cancel"].tap()
        // Refused: the reset relaunches the app with no permission; Save again, then Don't Allow.
        app.resetAuthorizationStatus(for: .photos)
        launch()
        XCTAssertTrue(openViewer())
        saveToPhotos()
        let ask = app.alerts.firstMatch
        if ask.waitForExistence(timeout: 4), ask.buttons["Save again"].exists { ask.buttons["Save again"].tap() }
        let refused = springboardTap(["Don’t Allow", "Don't Allow"])
        note("C11-refused-prompt", "refused: \(refused)")
        let denied = app.alerts.firstMatch
        XCTAssertTrue(denied.waitForExistence(timeout: 8), "a refusal says the picture was not saved")
        shot("C11-3-refused")
        note("C11-refused", denied.label)
        if denied.buttons["Cancel"].exists { denied.buttons["Cancel"].tap() }
    }
    #endif

    // MARK: Gallery, Latest, Experiments

    /// A08: no picture alone in the last row; A09: tapping the Gallery tab again goes to the top; A11: Today's picture
    /// is one element.
    func testA08GalleryEndTopAndToday() {
        launch()
        tab("Gallery").tap()
        let today = app.buttons["gallery-today"].firstMatch
        XCTAssertTrue(today.waitForExistence(timeout: 10))
        XCTAssertEqual(today.buttons.count, 0, "Today's picture holds no second button")
        note("A11-today", today.debugDescription)
        for _ in 0..<40 { app.swipeUp(velocity: .fast) }
        sleep(2)
        shot("A08-1-gallery-end")
        tab("Gallery").tap()
        sleep(2)
        shot("A09-1-after-retap")
        XCTAssertTrue(today.isHittable, "back at Today's picture")
    }

    /// B-12: Latest and Experiments on a wide screen; C-07: a set-back piece, tapped with no connection, says why.
    func testB12ListsAndC07() {
        launch()
        tab("Latest").tap(); sleep(4)
        shot("B12-1-latest")
        tab("Experiments").tap(); sleep(4)
        shot("B12-2-experiments")
        if isPad {
            XCUIDevice.shared.orientation = .landscapeLeft
            sleep(3)
            tab("Latest").tap(); sleep(2)
            shot("B12-3-latest-landscape")
            XCUIDevice.shared.orientation = .portrait
            sleep(2)
        }
        app.terminate()
        app = XCUIApplication()
        app.launchArguments += ["-uiTesting", "-latestLastVisit", "", "-introDismissed", "YES", "-uiTestingOffline", "-uiTestingFreshFolder"]
        app.launch()
        _ = tab("Home").waitForExistence(timeout: 40)
        tab("Latest").tap(); sleep(3)
        shot("C07-1-latest-offline")
        let row = button(containing: "A Likely Story")
        for _ in 0..<8 where !(row.exists && row.isHittable) { app.swipeUp(velocity: .slow) }
        row.tap()
        // Every essay is in the app (Pages/), so with nothing kept and no connection it still opens: no row is set
        // back and no "This needs a connection." (hunt app-review-1; C-07's alert is for a piece the app lacks).
        let alert = app.alerts.firstMatch
        XCTAssertFalse(alert.waitForExistence(timeout: 3), "a bundled essay is not set back offline")
        shot("C07-2-tapped")
        note("C07-alert", alert.exists ? alert.label : "")
        if alert.buttons.firstMatch.exists { alert.buttons.firstMatch.tap() }
        let shown = app.staticTexts.matching(NSPredicate(format: "identifier == 'reader-trace' AND label CONTAINS 'state: shown'")).firstMatch
        XCTAssertTrue(shown.waitForExistence(timeout: 30), "the bundled essay opens with nothing kept and no connection")
    }

    // MARK: Settings, Search, keys

    /// B-20, C-17: Keep 44 points; C-15: no "Keeping" line when nothing was asked; C-18: the sizes; B-19: Escape.
    func testB20SettingsAndKeys() {
        launch()
        sleep(20)   // the app's own keeping of the newest pieces runs meanwhile (C-15)
        // (Command-comma is the system's: on the iPad it opened the system's Settings app. The app does not take it.)
        app.buttons["Menu"].firstMatch.tap()
        app.buttons["Settings"].firstMatch.tap()
        let done = app.buttons["Close"].firstMatch
        XCTAssertTrue(done.waitForExistence(timeout: 5))
        sleep(1)
        shot("B20-1-settings")
        // Keep, or Remove where an earlier test kept a set (the simulator keeps its data between tests).
        let keeps = app.buttons.matching(NSPredicate(format: "label == 'Keep' OR label == 'Remove'"))
        // One row to keep since sitting 16: every essay and experiment is in the app (its row says so, with no button).
        XCTAssertEqual(keeps.count, 1, "one Keep row, the gallery's")
        for k in 0..<keeps.count {
            let f = keeps.element(boundBy: k).frame
            note("B20-keep-\(k)", "\(f)")
            // Half a point of slack: on a @3x iPhone a 44-point frame reads back as 43.99999999999997 (ui-matrix hunt).
            XCTAssertGreaterThanOrEqual(f.height, 44 - 0.5)
            XCTAssertGreaterThanOrEqual(f.width, 44 - 0.5)
        }
        if app.buttons.matching(NSPredicate(format: "label == 'Remove'")).count == 0 {
            XCTAssertFalse(any("keep-progress").exists, "no keeping line when nothing was asked to be kept")
        }
        note("C18-sizes", app.staticTexts.allElementsBoundByIndex.map(\.label).filter { $0.contains("MB") }.joined(separator: "\n"))
        audit("B20-settings-hit-areas", types: .hitRegion)
        app.typeKey(XCUIKeyboardKey.escape, modifierFlags: [])
        sleep(2)
        note("B19-settings-escape", "Settings closed by Escape: \(!app.buttons["Close"].firstMatch.exists)")
        if app.buttons["Close"].firstMatch.exists { app.buttons["Close"].firstMatch.tap(); sleep(2) }
        // Command-F opens search; Return searches and puts the keyboard away; Escape closes.
        app.typeKey("f", modifierFlags: .command)
        let field = app.textFields["search-field"]
        let byKey = field.waitForExistence(timeout: 4)
        note("B19-command-f", "search opened by Command-F: \(byKey)")
        if !byKey { app.buttons["Search"].firstMatch.tap() }
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        sleep(1)
        shot("B26-1-search-empty")
        field.tap()
        field.typeText("toddler")
        sleep(2)
        shot("C16-1-count-and-clear")
        field.typeText("\n")
        sleep(2)
        shot("B24-1-after-return")
        XCTAssertEqual(app.keyboards.count, 0, "Return puts the keyboard away")
        if !isPad {
            XCUIDevice.shared.orientation = .landscapeLeft
            sleep(2)
            shot("B24-2-landscape")
            XCUIDevice.shared.orientation = .portrait
            sleep(2)
        }
        app.typeKey(XCUIKeyboardKey.escape, modifierFlags: [])
        sleep(2)
        note("B19-search-escape", "search closed by Escape: \(!field.exists)")
    }

    /// B-10, B-11: the iPad's sidebar, its icons and its selection while a list scrolls.
    func testB10Sidebar() throws {
        guard isPad else { throw XCTSkip("iPad only") }
        launch()
        XCUIDevice.shared.orientation = .landscapeLeft
        sleep(3)
        let toggle = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'sidebar'")).firstMatch
        if toggle.exists { toggle.tap(); sleep(2) }
        shot("B11-1-sidebar")
        tab("Experiments").tap(); sleep(2)
        app.swipeUp(velocity: .slow); sleep(1)
        shot("B10-1-sidebar-after-scroll")
        XCUIDevice.shared.orientation = .portrait
        sleep(2)
    }

    /// C-21: quit and open again: the same tab, and the gallery at the row that was at the top.
    func testC21ComesBackWhereLeft() {
        // From nothing kept: an earlier test of the suite may have quit with a screen open (fix/ci-417334c).
        launch(["-uiTestingRestore", "-uiTestingForgetPlace"])
        tab("Gallery").tap()
        sleep(3)
        for _ in 0..<6 { app.swipeUp(velocity: .slow) }
        sleep(2)
        shot("C21-1-before-quit")
        app.terminate()
        sleep(2)
        app = XCUIApplication()
        app.launchArguments += ["-uiTesting", "-latestLastVisit", "", "-introDismissed", "YES", "-uiTestingRestore"]
        app.launch()
        XCTAssertTrue(tab("Gallery").waitForExistence(timeout: 40))
        sleep(4)
        shot("C21-2-after-relaunch")
        XCTAssertTrue(tab("Gallery").isSelected, "the gallery tab again")
        let today = app.buttons["gallery-today"].firstMatch
        XCTAssertFalse(today.exists && today.isHittable, "not back at the top")
        // Leave Home selected for the next launch that asks for the return.
        tab("Home").tap()
        sleep(1)
        // Review S-09: Home at its top, pulled and let go, comes back at its top with the introduction.
        for _ in 0..<4 { app.swipeDown(velocity: .fast) }
        sleep(2)
        app.terminate()
        sleep(2)
        app = XCUIApplication()
        app.launchArguments += ["-uiTesting", "-latestLastVisit", "", "-introDismissed", "NO", "-uiTestingRestore"]
        app.launch()
        XCTAssertTrue(tab("Home").waitForExistence(timeout: 40))
        sleep(3)
        shot("C21-3-home-top-after-relaunch")
        // The bands (phones, the Duo) show the introduction's Close at the top; the iPad's columns have no Close.
        if app.windows.firstMatch.frame.width < 600 {
            XCTAssertTrue(any("intro-close").exists && any("intro-close").isHittable, "Home comes back at its top")
        }
    }

    /// A20, A22: Keep: the row says Keeping while it keeps, and the sizes keep their units.
    func testA20KeepStatesAgree() {
        launch()
        app.buttons["Menu"].firstMatch.tap()
        app.buttons["Settings"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Close"].firstMatch.waitForExistence(timeout: 5))
        // An earlier test may have kept both sets: remove them first, so this one starts from nothing kept.
        sleep(2)
        for _ in 0..<2 {
            let r = app.buttons.matching(NSPredicate(format: "label == 'Remove'")).firstMatch
            if r.exists { r.tap(); sleep(2) }
        }
        let keep = app.buttons.matching(NSPredicate(format: "label == 'Keep'")).firstMatch
        XCTAssertTrue(keep.waitForExistence(timeout: 5))
        keep.tap()
        sleep(3)
        shot("A20-1-keeping")
        let progress = any("keep-progress")
        note("A20-states", "progress: \(progress.exists ? progress.label : "none")\nsize: \(any("kept-size").label)")
        XCTAssertTrue(progress.exists || app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Kept on this device'")).firstMatch.exists)
        for _ in 0..<12 where any("keep-progress").exists { sleep(5) }
        shot("A20-2-kept")
        note("A20-after", "size: \(any("kept-size").label)")
        let remove = app.buttons.matching(NSPredicate(format: "label == 'Remove'")).firstMatch
        if remove.exists { remove.tap(); sleep(2) }
    }

    // MARK: Audit

    private func audit(_ name: String, types: XCUIAccessibilityAuditType) {
        var lines: [String] = []
        do {
            try app.performAccessibilityAudit(for: types) { issue in
                var l = "[\(issue.auditType.rawValue)] \(issue.compactDescription)"
                if let e = issue.element { l += " | '\(e.label)' id='\(e.identifier)' \(e.frame)" }
                lines.append(l)
                return true
            }
        } catch {
            lines.append("audit threw: \(error)")
        }
        note(name, "\(lines.count) issues\n" + lines.joined(separator: "\n"))
    }
}
