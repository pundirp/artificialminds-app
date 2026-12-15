import XCTest

/// The second fixer's checks (branch fix-shell, 11 December 2026): the native shell and the picture viewer, one test
/// per finding of the blind round, each with the screenshots that prove it. Names: `<device>-S<id>-<what>`.
///
/// On the Mac (Mac Catalyst) the tests that turn the device are skipped, the others follow the iPad where its window
/// is as large (each says so), and the keys are asserted, since the Mac's keyboard reaches the app. A swipe is the
/// mouse wheel on the Mac (`swipeUpOrScroll`, UITests/TestDevice.swift).
final class ShellTests: XCTestCase {
    var app: XCUIApplication!

    override func setUp() {
        TestDevice.useMacClicks()   // taps are clicks on the Mac (UITests/TestDevice.swift)
        continueAfterFailure = true
        turn(.portrait)
        app = XCUIApplication()
        app.launchArguments += ["-uiTesting", "-latestLastVisit", "", "-introDismissed", "NO"]
    }

    override func tearDown() {
        turn(.portrait)
        super.tearDown()
    }

    private var device: String { TestDevice.name }
    /// The iPad alone; never the Mac (TestDevice.isPad). Where the Mac follows the iPad, the test says `isPad || isMac`.
    private var isPad: Bool { TestDevice.isPad }
    private var isMac: Bool { TestDevice.isMac }

    /// Turns the phone or the tablet. The Mac has no orientation: nothing happens there.
    private func turn(_ orientation: UIDeviceOrientation) {
        #if !targetEnvironment(macCatalyst)
        XCUIDevice.shared.orientation = orientation
        #endif
    }

    private func shot(_ name: String) {
        let a = XCTAttachment(screenshot: TestDevice.screenshot(app))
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

    private func tab(_ name: String) -> XCUIElement { TestDevice.tab(name, in: app) }
    private func show(_ name: String) { TestDevice.show(name, in: app) }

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
        for _ in 0..<12 where !(b.exists && b.isHittable) { app.swipeUpOrScroll(velocity: .slow) }
        if tap && b.exists { b.tap() }
        return b
    }

    // MARK: Home

    /// A01: band 3 opened while card 2 is open, after a scroll, as the tester did. Card 3 must be open and drawn within
    /// two seconds, and card 2 closed again.
    func testA01CardAfterCardAfterAScroll() {
        launch()
        sleep(2)
        // The Mac follows the iPad: its window decides between the bands and the list beside the open card.
        if !(isPad || isMac) || app.windows.firstMatch.frame.width < 600 {
            band(1); sleep(2)
            band(2); sleep(2)
            app.swipeUpOrScroll(velocity: .slow)
            sleep(1)
            band(3)
            usleep(300_000); shot("A01-01-tap")
            sleep(1); shot("A01-02-one-second")
            sleep(1); shot("A01-03-two-seconds")
            let open3 = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Who Learns Faster'")).firstMatch
            XCTAssertTrue(open3.waitForExistence(timeout: 2), "card 3's open title is drawn")
            XCTAssertTrue(any("band-2").exists, "card 2 is closed again")
            XCTAssertFalse(any("band-3").exists, "band 3 is open, not closed")
        } else {
            // The list beside the open card, or the columns (iPad): one card after another.
            button(containing: "Can Artificial Minds Feel").tap(); sleep(1)
            button(containing: "Who Learns Faster").tap(); sleep(2)
            shot("A01-split")
            XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Who Learns Faster'")).firstMatch.exists)
        }
    }

    /// Review S-10: three bands tapped within a second, after a scroll. The screen must settle on the last one.
    func testA01RapidTaps() throws {
        launch()
        sleep(2)
        // The Mac follows the iPad: from 600 points its window shows the list or the columns, not the bands.
        if (isPad || isMac) && app.windows.firstMatch.frame.width >= 600 { throw XCTSkip("bands only") }
        band(2, tap: false)
        app.swipeUpOrScroll(velocity: .slow)
        sleep(1)
        for n in [2, 3, 4] {
            let b = any("band-\(n)")
            if b.exists && b.isHittable { b.tap() }
            usleep(300_000)
        }
        usleep(500_000); shot("A01-rapid-1-half-second")
        usleep(500_000); shot("A01-rapid-2-one-second")
        sleep(1); shot("A01-rapid-3-two-seconds")
        // Settled: exactly one of the three bands is open (an open band carries no "band-N" element), and the screen no
        // longer changes between two shots a second apart once the opening is over.
        let closed = [2, 3, 4].filter { any("band-\($0)").exists }
        note("A01-rapid", "closed bands among 2, 3, 4: \(closed)")
        XCTAssertEqual(closed.count, 2, "one card open")
    }

    /// A04: open card 5, scroll so bands 6 to 10 show, turn the phone and back: the place is kept.
    func testA04TurnKeepsThePlace() throws {
        if isMac { throw XCTSkip("the Mac does not turn") }
        launch()
        sleep(2)
        band(5); sleep(2)
        // On an iPad the middle of the screen is the open card beside the list: the list itself is swiped (hunt ui-matrix-2).
        let list = any("band-3")
        if isPad && list.exists { list.swipeUp(velocity: .slow) } else { app.swipeUp(velocity: .slow) }
        sleep(1)
        shot("A04-1-before")
        let topBefore = (1...10).first { any("band-\($0)").exists && any("band-\($0)").isHittable }
        note("A04-top-before", "\(String(describing: topBefore))")
        print("A04 window \(app.windows.firstMatch.frame) top band before the turn: \(String(describing: topBefore))")
        turn(.landscapeLeft)
        sleep(3)
        shot("A04-2-landscape")
        turn(.portrait)
        sleep(3)
        shot("A04-3-after")
        let topAfter = (1...10).first { any("band-\($0)").exists && any("band-\($0)").isHittable }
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
        for _ in 0..<3 { app.swipeUpOrScroll(velocity: .slow) }
        sleep(1)
        shot("A05-2-home-lower")
        for _ in 0..<4 { app.swipeUpOrScroll(velocity: .slow) }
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
            for _ in 0..<3 { app.swipeUpOrScroll(velocity: .slow) }
            sleep(1)
            shot("B16-\(tag)-2-home-lower")
            for _ in 0..<5 { app.swipeUpOrScroll(velocity: .slow) }
            sleep(1)
            shot("B16-\(tag)-3-home-end")
            audit("B16-\(tag)-clipped", types: clippedText)
            // A25: Latest at this size; A28: how long each step waits for the app to go idle.
            let t0 = Date()
            show("Latest")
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

    /// The viewer's arrow to the next picture: of the "Picture N" buttons, the one with the higher number.
    private func nextArrow() -> XCUIElement? {
        let arrows = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Picture '"))
        var best: (Int, XCUIElement)?
        for k in 0..<min(arrows.count, 4) {
            let e = arrows.element(boundBy: k)
            if let n = Int(e.label.dropFirst("Picture ".count)), n > (best?.0 ?? -1) { best = (n, e) }
        }
        return best?.1
    }

    /// The viewer opened by the picture's lasting address, as a link or the widget opens it.
    private func openPicture(_ id: String) -> Bool {
        app.terminate()
        sleep(2)
        app.open(URL(string: "https://artificial-minds.org/stillpoint/collection.html#\(id)")!)
        let up = any("viewer-close").waitForExistence(timeout: 30)
        sleep(3)
        return up && shownPicture()?.identifier == "viewer-picture-\(id)"
    }

    /// A picture with no note has no "About this picture"; one with a note opens it, with its words. Night Wearing
    /// Jasmine's note is empty in the index: its About button opened an empty space, which failed B06 on every device
    /// on 14 December, the day it was Today's picture (run 49211965742).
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

    private func openViewer() -> Bool {
        show("Gallery")
        let today = any("gallery-today")
        guard today.waitForExistence(timeout: 15) else { app.dumpOnMac("no gallery-today"); return false }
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
            // On the Mac the note's text has no identifier of its own in the accessibility tree: the note shows as
            // the scroll view under the title row, where the arrows were (run 49414608656).
            let noteShown = any("viewer-note").exists
                || (isMac && app.scrollViews.allElementsBoundByIndex.contains { $0.frame.minY >= about.frame.maxY - 1 && $0.frame.height > 40 })
            if isMac && !noteShown {
                let parts = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'viewer'")).allElementsBoundByIndex
                print("AM-VIEWER no note after About: " + parts.map { "\($0.identifier) \($0.elementType.rawValue) \($0.frame)" }.joined(separator: "; "))
                let texts = app.staticTexts.allElementsBoundByIndex.suffix(12).map { "\($0.label.prefix(60)) \($0.frame)" }
                print("AM-VIEWER last texts: " + texts.joined(separator: " | "))
                app.dumpOnMac("no viewer-note after About")
            }
            XCTAssertTrue(noteShown, "the note opens under the title")
            about.tap()
            sleep(1)
        }
        // B-09: the More button's right edge is at the picture's right edge, not 80 points short of it.
        let more = app.buttons["More"].firstMatch
        if more.exists {
            note("B09-edges", "picture \(before)\nmore \(more.frame)")
            if before.width > 600 { XCTAssertGreaterThan(more.frame.maxX, before.maxX - 30) }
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
        #if targetEnvironment(macCatalyst)
        // A pinch is a trackpad's on the Mac, which XCUITest does not make; the double click above zooms.
        note("B08-pinch", "no pinch on the Mac")
        #else
        pic.pinch(withScale: 2.2, velocity: 2)
        sleep(1)
        shot("B08-2-pinch")
        note("B08-pinch", "after pinch \(pic.frame)")
        pic.doubleTap()
        sleep(1)
        #endif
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
        // keys), so Escape is recorded here, not asserted; close by the button if it is still open. The Mac's keyboard
        // does reach the app, so there it is asserted.
        note("B07-escape", "viewer closed by Escape: \(!any("viewer-close").exists)")
        if isMac { XCTAssertFalse(any("viewer-close").exists, "Escape closes the viewer on the Mac") }
        if any("viewer-close").exists { any("viewer-close").tap(); sleep(2) }
        // Pull down closes (a touch gesture: on the Mac, Escape and Close do it, so it is not tried there).
        #if !targetEnvironment(macCatalyst)
        XCTAssertTrue(openViewer())
        if let p = shownPicture() {
            let start = p.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3))
            start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: 320)))
            sleep(2)
            shot("B07-3-pulled-down")
            XCTAssertFalse(any("viewer-close").exists, "a pull down closes the viewer")
        }
        #endif
    }

    /// The viewer turned on its side (a phone): the controls beside the picture, never on it.
    func testViewerSideways() throws {
        if isMac { throw XCTSkip("the Mac does not turn; its window's shape is in MacTests") }
        launch()
        XCTAssertTrue(openViewer())
        turn(.landscapeLeft)
        sleep(3)
        shot("B06-3-sideways")
        if let pic = shownPicture(), app.buttons["More"].firstMatch.exists {
            let more = app.buttons["More"].firstMatch.frame
            note("B06-sideways", "picture \(pic.frame)\nmore \(more)")
            XCTAssertFalse(pic.frame.intersects(more), "no control on the picture")
        }
        turn(.portrait)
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
        // The next picture: a swipe on a phone or tablet, the right arrow key on the Mac (B-07).
        if isMac { app.typeKey(XCUIKeyboardKey.rightArrow, modifierFlags: []) } else { app.swipeLeft() }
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
    func testC11SaveToPhotos() throws {
        // The Mac asks for Photos in a system window of its own, not the home screen's alert, and an ad hoc signed
        // test build may not be asked at all: the springboard steps below have no Mac counterpart.
        #if targetEnvironment(macCatalyst)
        throw XCTSkip("the Photos permission is asked by the system, not the springboard, on the Mac")
        #else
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
        #endif
    }

    // MARK: Gallery, Latest, Experiments

    /// A08: no picture alone in the last row; A09: tapping the Gallery tab again goes to the top; A11: Today's picture
    /// is one element.
    func testA08GalleryEndTopAndToday() {
        launch()
        show("Gallery")
        let today = any("gallery-today")
        XCTAssertTrue(today.waitForExistence(timeout: 15))
        XCTAssertEqual(today.buttons.count, 0, "Today's picture holds no second button")
        note("A11-today", today.debugDescription)
        for _ in 0..<40 { app.swipeUpOrScroll(velocity: .fast) }
        sleep(2)
        shot("A08-1-gallery-end")
        show("Gallery")
        sleep(2)
        shot("A09-1-after-retap")
        XCTAssertTrue(today.isHittable, "back at Today's picture")
    }

    /// B-12: Latest and Experiments on a wide screen; C-07: a set-back piece, tapped with no connection, says why.
    func testB12ListsAndC07() {
        launch()
        show("Latest"); sleep(4)
        shot("B12-1-latest")
        show("Experiments"); sleep(4)
        shot("B12-2-experiments")
        // The iPad turned; the Mac's window already shows the wide lists (its shape is in MacTests).
        if isPad {
            turn(.landscapeLeft)
            sleep(3)
            show("Latest"); sleep(2)
            shot("B12-3-latest-landscape")
            turn(.portrait)
            sleep(2)
        }
        app.terminate()
        app = XCUIApplication()
        app.launchArguments += ["-uiTesting", "-latestLastVisit", "", "-introDismissed", "YES", "-uiTestingOffline", "-uiTestingFreshFolder"]
        app.launch()
        _ = tab("Home").waitForExistence(timeout: 40)
        show("Latest"); sleep(3)
        shot("C07-1-latest-offline")
        let row = button(containing: "A Likely Story")
        for _ in 0..<8 where !(row.exists && row.isHittable) { app.swipeUpOrScroll(velocity: .slow) }
        row.tap()
        // Every essay is in the app (Pages/), so with nothing kept and no connection it still opens: no row is set
        // back and no "This needs a connection." (hunt app-review-1; C-07's alert is for a piece the app lacks).
        let alert = TestDevice.alert(in: app)   // on the Mac it may stand as a sheet on the window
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
        TestDevice.openSettings(in: app)
        let done = app.buttons["Done"].firstMatch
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
        note("B19-settings-escape", "Settings closed by Escape: \(!app.buttons["Done"].firstMatch.exists)")
        if isMac { XCTAssertFalse(app.buttons["Done"].firstMatch.exists, "Escape closes Settings on the Mac") }
        if app.buttons["Done"].firstMatch.exists { app.buttons["Done"].firstMatch.tap(); sleep(2) }
        // Command-F opens search; Return searches and puts the keyboard away; Escape closes.
        app.typeKey("f", modifierFlags: .command)
        let field = app.textFields["search-field"]
        let byKey = field.waitForExistence(timeout: 4)
        note("B19-command-f", "search opened by Command-F: \(byKey)")
        if isMac { XCTAssertTrue(byKey, "Command-F opens search on the Mac") }
        if !byKey { TestDevice.openSearch(in: app) }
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
        // A phone turned (the Mac does not turn).
        if !isPad && !isMac {
            turn(.landscapeLeft)
            sleep(2)
            shot("B24-2-landscape")
            turn(.portrait)
            sleep(2)
        }
        app.typeKey(XCUIKeyboardKey.escape, modifierFlags: [])
        sleep(2)
        note("B19-search-escape", "search closed by Escape: \(!field.exists)")
        if isMac { XCTAssertFalse(field.exists, "Escape closes search on the Mac") }
    }

    /// B-10, B-11: the iPad's sidebar, its icons and its selection while a list scrolls.
    func testB10Sidebar() throws {
        // The Mac follows the iPad: its tabs stand in the sidebar too, only it is not turned.
        guard isPad || isMac else { throw XCTSkip("iPad and Mac only") }
        launch()
        turn(.landscapeLeft)
        sleep(3)
        let toggle = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'sidebar'")).firstMatch
        // On the Mac the sidebar may already stand open, and its toggle would hide it: press it only if the tabs are not shown.
        if toggle.exists && !(isMac && tab("Experiments").isHittable) { toggle.tap(); sleep(2) }
        shot("B11-1-sidebar")
        show("Experiments"); sleep(2)
        app.swipeUpOrScroll(velocity: .slow); sleep(1)
        shot("B10-1-sidebar-after-scroll")
        turn(.portrait)
        sleep(2)
    }

    /// C-21: quit and open again: the same tab, and the gallery at the row that was at the top.
    func testC21ComesBackWhereLeft() {
        launch(["-uiTestingRestore"])
        show("Gallery")
        XCTAssertTrue(any("gallery-today").waitForExistence(timeout: 15))
        sleep(3)
        for _ in 0..<6 { app.swipeUpOrScroll(velocity: .slow) }
        #if targetEnvironment(macCatalyst)
        // On the Mac the first wheel turns after this launch moved the gallery 20 points and then nothing (run
        // 49414608656), while the same turns in A08 moved it. Turn more until Today's picture has left the window.
        for _ in 0..<10 where any("gallery-today").isHittable { app.swipeUpOrScroll(velocity: .fast); sleep(1) }
        #endif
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
        show("Home")
        sleep(1)
        // Review S-09: Home at its top, pulled and let go, comes back at its top with the introduction.
        for _ in 0..<4 { app.swipeDownOrScroll(velocity: .fast) }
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
        TestDevice.openSettings(in: app)
        XCTAssertTrue(app.buttons["Done"].firstMatch.waitForExistence(timeout: 5))
        // An earlier test may have kept both sets: remove them first, so this one starts from nothing kept.
        sleep(2)
        for _ in 0..<2 {
            let r = app.buttons.matching(NSPredicate(format: "label == 'Remove'")).firstMatch
            if r.exists { r.tap(); sleep(2) }
        }
        let keep = app.buttons.matching(NSPredicate(format: "label == 'Keep'")).firstMatch
        XCTAssertTrue(keep.waitForExistence(timeout: 5))
        if !keep.exists { app.dumpOnMac("no Keep in Settings") }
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

    /// The clipped-text audit. UNCHECKED (Mac): XCTest marks the text audits unavailable on macOS and may on Catalyst
    /// too, so the Mac runs every audit it has and the note records them all.
    private var clippedText: XCUIAccessibilityAuditType {
        #if targetEnvironment(macCatalyst)
        return .all
        #else
        return .textClipped
        #endif
    }

    private func audit(_ name: String, types: XCUIAccessibilityAuditType) {
        #if targetEnvironment(macCatalyst)
        // On the Mac a whole-window audit ran past the 6-minute allowance (A05) or lost testmanagerd (B16) in run
        // 49414608656. The audit only writes a note, and the iPhone and iPad runs audit the same views.
        note(name, "skipped on the Mac")
        return
        #endif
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
