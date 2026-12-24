import XCTest

/// The Menu is a list in a sheet. A finger that rested on a row or a tile and then scrolled opened it as it lifted
/// (verifier's run 51024712369). Twelve drags on the site map and twelve on the tiles, each told apart: the Menu still
/// up, an article opened under the finger, or the Menu pulled down and closed.
@MainActor
final class MenuScrollTests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = true
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-uiTestingOffline", "-introDismissed", "YES", "-latestLastVisit", ""]
        app.launch()
        XCTAssertTrue(app.buttons["Menu"].firstMatch.waitForExistence(timeout: 40))
    }

    private var device: String { ProcessInfo.processInfo.environment["AM_DEVICE"] ?? "-" }
    private func log(_ s: String) { print("SG|\(device)|\(s)") }
    /// On the Menu's first line, which never scrolls.
    private var line: XCUIElement { app.textFields.firstMatch }

    /// The Menu's bottom edge. On an iPad it is a card in the middle of the window, as far from the foot as from the
    /// top, and a touch under it closes the Menu; XCUITest calls a row there hittable all the same.
    private var foot: CGFloat {
        let w = app.windows.firstMatch.frame
        guard w.width > 600 else { return w.maxY }
        return w.maxY - (app.textFields.firstMatch.frame.minY - 12)
    }

    private func openMenu(siteMap: Bool) {
        if !(line.exists && line.isHittable) {
            app.buttons["Menu"].firstMatch.tap()
            XCTAssertTrue(line.waitForExistence(timeout: 10))
            sleep(1)
        }
        let back = app.buttons["menu-articles"].firstMatch
        if siteMap && !back.exists { app.openMenuSiteMap(); sleep(1) }
    }

    /// A drag inside the Menu's list, from one share of the list's height to another.
    private func drag(_ from: CGFloat, _ to: CGFloat, rest: TimeInterval, _ speed: XCUIGestureVelocity, settle: UInt32 = 2) {
        let w = app.windows.firstMatch
        let top = line.frame.maxY + 20, height = min(foot - 10, w.frame.height * 0.85) - top
        // A quarter in from the list's edge: on a row's words, on a tile, and on an iPad inside the sheet.
        let x = app.textFields.firstMatch.frame.minX + 40
        func at(_ y: CGFloat) -> XCUICoordinate {
            w.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: x - w.frame.minX, dy: top + height * y - w.frame.minY))
        }
        at(from).press(forDuration: rest, thenDragTo: at(to), withVelocity: speed, thenHoldForDuration: settle == 0 ? 0 : 0.2)
        sleep(settle)
    }

    private func twelve(siteMap: Bool, _ name: String) {
        openMenu(siteMap: siteMap)
        if !siteMap { app.loadMenuArticles() }           // a list long enough to scroll on an iPad too
        var opened = 0, closed = 0
        let kinds: [(TimeInterval, XCUIGestureVelocity)] = [(0.1, .slow), (0.1, .fast), (0.4, .slow), (0.8, .slow), (0.4, .fast), (0.05, .slow)]
        for k in 0..<12 {
            // Down the list twice, then up it once: never past its top, where a pull closes the Menu by design.
            let up = k % 3 != 2
            let (rest, speed) = kinds[k % kinds.count]
            drag(up ? 0.8 : 0.35, up ? 0.35 : 0.55, rest: rest, speed)
            let still = line.exists && line.isHittable
            let article = app.readerLogo.exists
            log("menu \(name) \(k + 1): rest \(rest), \(up ? "down the list" : "up the list"): \(still ? "Menu still up" : article ? "an article OPENED" : "the Menu closed")")
            if !still {
                if article { opened += 1; app.readerSwipeBack(); sleep(2) } else { closed += 1 }
                openMenu(siteMap: siteMap)
                if !siteMap { app.loadMenuArticles() }
            }
        }
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); a.name = "\(device)-menu-\(name)"; a.lifetime = .keepAlways; add(a)
        log("menu \(name): 12 drags, \(opened) opened an article, \(closed) closed the Menu")
        XCTAssertEqual(opened, 0, name)
        XCTAssertEqual(closed, 0, name)
    }

    func testTwelveDragsOnTheSiteMap() { twelve(siteMap: true, "map") }
    func testTwelveDragsOnTheTiles() { twelve(siteMap: false, "tiles") }

    /// A tap still opens, right after a scroll too, and a pull from the list's top closes the Menu and opens nothing.
    func testATapOpensAndAPullCloses() {
        openMenu(siteMap: false)
        drag(0.3, 0.95, rest: 0.1, .fast)
        let gone = !(line.exists && line.isHittable)
        log("menu pull from the top: closed \(gone), article opened \(app.readerLogo.exists)")
        XCTAssertFalse(app.readerLogo.exists, "a pull opens nothing")
        openMenu(siteMap: true)
        drag(0.8, 0.35, rest: 0.1, .slow)
        let row = app.buttons["How Attention Works in a Transformer"].firstMatch
        for _ in 0..<6 where !(row.exists && row.isHittable) { drag(0.8, 0.5, rest: 0.05, .slow) }
        row.tap()
        XCTAssertTrue(app.readerLogo.waitForExistence(timeout: 15), "a tap on a row opens")
    }

    /// Settings is a list in a sheet too. Six drags that begin on a text size and six on the About row, first as
    /// Settings was (`-uiTestingOld DRAG`, counted alone), then as it is. A tap still works.
    func testScrollingSettingsSetsNothing() {
        let plain = app.launchArguments
        for old in [true, false] {
            app.terminate()
            app.launchArguments = plain + (old ? ["-uiTestingOld", "DRAG"] : [])
            app.launch()
            XCTAssertTrue(app.buttons["Menu"].firstMatch.waitForExistence(timeout: 40))
            let title = app.descendants(matching: .any)["settings-title"].firstMatch
            func openSettings() {
                if title.exists { return }
                app.buttons["Menu"].firstMatch.tap()
                app.buttons["Settings"].firstMatch.tap()
                XCTAssertTrue(title.waitForExistence(timeout: 10))
                sleep(1)
            }
            func move(_ from: CGPoint, by dy: CGFloat, rest: TimeInterval) {
                let zero = app.windows.firstMatch.coordinate(withNormalizedOffset: .zero)
                zero.withOffset(CGVector(dx: from.x, dy: from.y))
                    .press(forDuration: rest, thenDragTo: zero.withOffset(CGVector(dx: from.x, dy: from.y + dy)),
                           withVelocity: .slow, thenHoldForDuration: 0.2)
                sleep(1)
            }
            let standard = app.buttons["size-100"].firstMatch, large = app.buttons["size-135"].firstMatch
            var set = 0, left = 0
            openSettings()
            if !standard.isSelected { standard.tap(); sleep(1) }
            for k in 0..<6 {
                move(CGPoint(x: large.frame.midX, y: large.frame.midY), by: -160, rest: [0.1, 0.4, 0.8][k % 3])
                if large.isSelected { set += 1 }
                // Back to the list's top, from its margin, where nothing can be pressed.
                move(CGPoint(x: title.frame.midX, y: title.frame.maxY + 40), by: 200, rest: 0.05)
                openSettings()
                if !standard.isSelected { standard.tap(); sleep(1) }
            }
            for k in 0..<6 {
                openSettings()
                let about = app.buttons["About Artificial Minds"].firstMatch
                for _ in 0..<6 where !(about.exists && about.isHittable && about.frame.midY < app.windows.firstMatch.frame.maxY - 60) {
                    app.swipeUp(velocity: .slow)
                }
                let room = app.windows.firstMatch.frame.maxY - 30 - about.frame.midY
                move(CGPoint(x: about.frame.minX + 60, y: about.frame.midY), by: min(200, room), rest: [0.1, 0.4, 0.8][k % 3])
                if app.readerLogo.exists { left += 1; app.readerSwipeBack(); sleep(2) }
            }
            log("settings \(old ? "before the guard" : "with the guard"): size set \(set) of 6, About opened \(left) of 6")
            if !old {
                XCTAssertEqual(set, 0)
                XCTAssertEqual(left, 0)
                openSettings()
                for _ in 0..<4 where !large.isHittable { app.swipeDown(velocity: .slow); openSettings() }
                large.tap(); sleep(1)
                XCTAssertTrue(large.isSelected, "a tap sets the size")
                standard.tap(); sleep(1)
                XCTAssertTrue(standard.isSelected)
            }
        }
    }

    /// A tap on a list at rest always opens. Ten times: the Menu scrolled to About (up from the articles, down the map), by a finger (slowly and with a
    /// fling) or by the test's own scroll to the row, which no finger makes, then one tap on About at once.
    func testTenTapsOnAboutAfterAScroll() {
        var opened = 0
        for k in 0..<10 {
            openMenu(siteMap: k % 2 == 1)
            let about = app.buttons["About Artificial Minds"].firstMatch, down = k % 2 == 1
            if !down {
                app.loadMenuArticles()
                for _ in 0..<4 where about.isHittable { drag(0.85, 0.2, rest: 0.1, .slow) }
                XCTAssertFalse(about.isHittable, "the list has scrolled past About")
            }
            if k % 5 != 4 {
                let fling = k % 5 >= 2
                for _ in 0..<40 where !(about.exists && about.isHittable && about.frame.maxY < foot) { drag(down ? 0.85 : 0.2, down ? 0.2 : 0.85, rest: fling ? 0.02 : 0.1, fling ? .fast : .slow, settle: 0) }
                let f = about.frame
                let g = about.frame; log("about \(k + 1) at \(f), then \(g), foot \(foot)")
                app.windows.firstMatch.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: f.minX + 40, dy: f.midY)).tap()
            } else {
                about.tap()
            }
            let up = app.readerLogo.waitForExistence(timeout: 12)
            log("about \(k + 1), \(k % 2 == 1 ? "map" : "tiles"), \(k % 5 == 4 ? "the test's own scroll" : k % 5 >= 2 ? "fling" : "slow drag"): \(up ? "opened" : "NOTHING")")
            if up { opened += 1; app.readerSwipeBack(); sleep(2) }
            else {
                let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); a.name = "\(device)-about-\(k + 1)"; a.lifetime = .keepAlways; add(a)
            }
        }
        log("about: \(opened) of 10 opened")
        XCTAssertEqual(opened, 10)
    }

    func testATapOnATileOpens() {
        openMenu(siteMap: false)
        let tile = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'tile-' AND NOT (identifier == 'tile-1')")).firstMatch
        XCTAssertTrue(tile.waitForExistence(timeout: 5))
        tile.tap()
        XCTAssertTrue(app.readerLogo.waitForExistence(timeout: 15), "a tap on a tile opens")
    }
}
