import XCTest

/// The owner's comments on build 11 (22 December 2026): the logo in the reader's bar goes Home from any depth with every
/// card closed, the logo on Home closes the open card, and the open card's words and date line open the article. Each
/// done as a finger does it, offline, from the pages in the app's bundle. Since 23 December an arrow stands before the
/// logo where the page behind is not Home, and goes one page back.
final class LogoHomeTests: XCTestCase {
    private var app: XCUIApplication!
    private var isPad: Bool { UIDevice.current.userInterfaceIdiom == .pad }

    override func setUp() {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-uiTestingOffline", "-uiTestingFreshFolder", "-uiTestingForgetPlace",
                               "-latestLastVisit", "", "-introDismissed", "YES"]
        app.launch()
        XCTAssertTrue(any("band-1").waitForExistence(timeout: 60), "Home is up")
        sleep(1)
    }

    // MARK: Helpers

    private func any(_ id: String) -> XCUIElement { app.descendants(matching: .any).matching(identifier: id).firstMatch }
    private func tab(_ name: String) -> XCUIElement {
        let inBar = app.tabBars.buttons[name]
        return inBar.exists ? inBar.firstMatch : app.buttons[name].firstMatch
    }
    private var homeLogo: XCUIElement { app.buttons["bar-title"].firstMatch }

    private func shot(_ label: String) {
        let a = XCTAttachment(screenshot: app.screenshot())
        a.name = "logo-\(isPad ? "ipad" : "phone")-\(label)"
        a.lifetime = .keepAlways
        add(a)
    }

    /// A slow drag of the list at the left, where Home's cards are on every device.
    private func drag(_ share: CGFloat) {
        let a = app.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: share < 0 ? 0.75 : 0.35))
        a.press(forDuration: 0.05, thenDragTo: a.withOffset(CGVector(dx: 0, dy: app.frame.height * share)),
                withVelocity: .slow, thenHoldForDuration: 0.2)
    }

    /// Opens card `n` with one tap on its band, scrolled to if need be.
    private func openCard(_ n: Int) {
        let band = any("band-\(n)")
        for _ in 0..<8 where !(band.exists && band.isHittable && band.frame.maxY < app.frame.height - 90) { drag(-0.3) }
        band.tap()
        XCTAssertTrue(any("open-card-line").waitForExistence(timeout: 5), "card \(n) is open")
        sleep(2)
        XCTAssertFalse(collapsed, "card \(n) is open")
    }

    /// On a phone a closed card is a band and an open one is not, so all twelve bands are there only when none is open.
    /// Beside the iPad's list a new Home shows the first card; a card the reader chose is another.
    private var collapsed: Bool {
        guard (1...12).allSatisfy({ any("band-\($0)").exists }) else { return false }
        if isPad { return any("band-1").isSelected && (2...12).allSatisfy { !any("band-\($0)").isSelected } && any("home-intro").exists }
        return !any("open-card-line").exists && !any("open-card-read").exists
    }

    /// Home on the screen, no card open, at its top, and nothing comes over it a little later.
    private func assertFreshHome(_ what: String) {
        XCTAssertTrue(app.readerLogo.waitForNonExistence(timeout: 8), "\(what): the reader has gone")
        XCTAssertTrue(any("band-1").wait(for: \.isHittable, toEqual: true, timeout: 5), "\(what): Home's first card is on the screen")
        sleep(2)
        shot(what)
        XCTAssertTrue(collapsed, "\(what): every card is closed")
        XCTAssertTrue(tab("Home").isSelected, "\(what): Home is the tab")
        XCTAssertTrue(homeLogo.isHittable && any("band-1").isHittable, "\(what): nothing stands over Home")
        XCTAssertEqual(app.webViews.count, 0, "\(what): no page is left")
        XCTAssertFalse(app.textFields["search-field"].exists || app.buttons["Done"].exists || app.buttons["Close search"].exists, "\(what): no sheet came back")
    }

    private func waitShown() {
        XCTAssertTrue(app.readerLogo.waitForExistence(timeout: 20), "the reader is up")
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "identifier == 'reader-trace' AND label CONTAINS 'cover lifted'"))
            .firstMatch.waitForExistence(timeout: 45), "the page is shown")
    }

    /// From the reader, the Menu's tile of another article: a second page over the first.
    private func openSecond(_ id: String) {
        app.buttons["Menu"].firstMatch.tap()
        let tile = app.buttons["tile-" + id].firstMatch
        app.bringMenuRow(tile)
        tile.tap()
        XCTAssertTrue(tile.waitForNonExistence(timeout: 10))
        XCTAssertTrue(app.readerLogo.wait(for: \.isHittable, toEqual: true, timeout: 15))
        sleep(3)
    }

    private func current(_ id: String) -> Bool {
        app.buttons["Menu"].firstMatch.tap()
        // The open article is always in the first view; another need not be.
        let first = app.buttons["tile-1"].firstMatch, tile = app.buttons["tile-" + id].firstMatch
        XCTAssertTrue(first.waitForExistence(timeout: 10))
        let yes = tile.exists && tile.isSelected
        app.buttons.matching(NSPredicate(format: "label == 'Close'")).allElementsBoundByIndex.first { $0.isHittable && $0.frame.minX > 200 }?.tap()
        XCTAssertTrue(first.waitForNonExistence(timeout: 10))
        return yes
    }

    // MARK: A. The reader

    func testLogoGoesHomeFromASecondArticle() {
        openCard(5)
        any("open-card-read").tap()
        waitShown()
        openSecond("2b")
        XCTAssertTrue(current("2b"), "the second article is on the screen")
        shot("second-article")
        app.readerLogo.tap()
        assertFreshHome("home-from-second-article")
    }

    func testLogoGoesHomeFromSearch() {
        openCard(4)
        app.buttons["Search"].firstMatch.tap()
        let field = app.textFields["search-field"].firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText("toddler\n")
        let row = app.buttons.matching(identifier: "search-row").firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 15))
        for _ in 0..<6 where !row.isHittable { app.swipeUp(velocity: .slow) }
        row.tap()
        waitShown()
        app.readerLogo.tap()
        assertFreshHome("home-from-search")
        // The next article opens and closes as before.
        openCard(4)
        any("open-card-line").tap()
        waitShown()
        app.readerLogo.tap()
        assertFreshHome("home-again")
    }

    func testLogoGoesHomeFromAnExperimentInsideAnEssay() {
        openCard(5)
        any("open-card-read").tap()
        waitShown()
        openSecond("2a")
        let size = app.readerLogo.frame.width
        app.buttons["Menu"].firstMatch.tap()
        app.openMenuSiteMap()
        let row = app.buttons["The Mirror Search"].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        for _ in 0..<12 where !row.isHittable { app.swipeUp(velocity: .slow) }
        row.tap()
        let experiment = any("experiment-trace")
        XCTAssertTrue(experiment.waitForExistence(timeout: 15), "the experiment is up")
        XCTAssertTrue(app.readerLogo.wait(for: \.isHittable, toEqual: true, timeout: 10))
        sleep(3)
        shot("experiment")
        let close = app.buttons["Close"].firstMatch
        XCTAssertEqual(app.readerLogo.frame.width, size, accuracy: 2, "the logo is as large as in the reader")
        XCTAssertTrue(close.isHittable && close.frame.minX > app.readerLogo.frame.maxX, "Close stands at the right of the logo")
        app.readerLogo.tap()
        XCTAssertTrue(experiment.waitForNonExistence(timeout: 8))
        assertFreshHome("home-from-experiment")
    }

    func testLogoGoesHomeFromLatestAndFromSettings() {
        openCard(6)
        tab("Latest").tap()
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS 'A Likely Story'")).firstMatch
        for _ in 0..<12 where !(row.exists && row.isHittable) { app.swipeUp(velocity: .slow) }
        row.tap()
        waitShown()
        app.readerLogo.tap()
        assertFreshHome("home-from-latest")

        app.buttons["Menu"].firstMatch.tap()
        app.buttons["Settings"].firstMatch.tap()
        XCTAssertTrue(any("settings-title").waitForExistence(timeout: 10))
        let about = app.buttons["About Artificial Minds"].firstMatch
        for _ in 0..<10 where !(about.exists && about.isHittable) { app.swipeUp(velocity: .slow) }
        about.tap()
        XCTAssertTrue(app.readerLogo.wait(for: \.isHittable, toEqual: true, timeout: 20))
        sleep(3)
        app.readerLogo.tap()
        assertFreshHome("home-from-settings")
    }

    func testReaderBarHoldsTheLogoAlone() throws {
        openCard(5)
        any("open-card-read").tap()
        waitShown()
        sleep(1)
        shot("reader-bar")
        let logo = app.readerLogo.frame
        XCTAssertEqual(app.readerLogo.label, "Home")
        XCTAssertFalse(app.buttons["Back"].exists, "opened from Home: no arrow")
        plain("bar-from-home")
        let bar = CGRect(x: 0, y: logo.minY - 4, width: app.frame.width, height: logo.height + 8)
        // One picture of the tree, so an element that goes meanwhile (the page still loads) cannot fail the reading.
        var parts: [XCUIElementSnapshot] = []
        func walk(_ s: XCUIElementSnapshot) {
            if !s.frame.isEmpty && bar.contains(CGPoint(x: s.frame.midX, y: s.frame.midY)) && (5..<80).contains(s.frame.height) { parts.append(s) }
            s.children.forEach(walk)
        }
        walk(try app.snapshot())
        XCTAssertFalse(parts.isEmpty)
        XCTAssertFalse(parts.contains { $0.elementType == .staticText && $0.label.localizedCaseInsensitiveContains("Artificial Minds") },
                       "no text 'Artificial Minds' in the bar")
        XCTAssertFalse(parts.contains { ($0.elementType == .button || $0.elementType == .image) && $0.frame.minX < logo.minX - 1 },
                       "nothing stands before the logo")
        // By eye of the pixels: paper from the screen's edge to the logo, ink in the logo.
        let picture = app.screenshot().image, scale = picture.size.width * picture.scale / app.frame.width
        XCTAssertEqual(ink(picture, CGRect(x: 2, y: logo.minY + 6, width: logo.minX - 4, height: logo.height - 12), scale), 0, "no arrow before the logo")
        XCTAssertGreaterThan(ink(picture, logo, scale), 200, "the logo is drawn")
        print("LH|\(isPad ? "ipad" : "phone") reader logo \(logo) window \(app.frame.width)")
        app.readerLogo.tap()
        XCTAssertTrue(app.readerLogo.waitForNonExistence(timeout: 8))
        sleep(2)
        XCTAssertEqual(homeLogo.frame.minX, logo.minX, accuracy: 1, "the logo stands where Home's does")
        XCTAssertEqual(homeLogo.frame.width, logo.width, accuracy: 1, "and is the same size")
    }

    private var arrow: XCUIElement { app.buttons["reader-back"].firstMatch }

    /// The whole screen, for the owner.
    private func plain(_ label: String) {
        let a = XCTAttachment(screenshot: app.screenshot())
        a.name = "h8-\(isPad ? "ipad" : "se")-\(label)"
        a.lifetime = .keepAlways
        add(a)
    }

    private func assertArrow(_ what: String) {
        XCTAssertTrue(arrow.wait(for: \.isHittable, toEqual: true, timeout: 5), "\(what): the arrow is there")
        XCTAssertEqual(arrow.label, "Back")
        let a = arrow.frame, l = app.readerLogo.frame
        print("LH|\(isPad ? "ipad" : "phone") \(what): arrow \(a) logo \(l)")
        XCTAssertGreaterThanOrEqual(min(a.width, a.height), 43.5, "\(what): a finger's size")
        XCTAssertTrue(a.minX <= 20 && a.maxX < l.minX, "\(what): at the left, before the logo")
        XCTAssertTrue(app.readerLogo.isHittable)
    }

    func testArrowGoesBackToTheResults() {
        openCard(4)
        app.buttons["Search"].firstMatch.tap()
        let field = app.textFields["search-field"].firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText("toddler\n")
        let row = app.buttons.matching(identifier: "search-row").firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 15))
        row.tap()
        waitShown()
        sleep(1)
        assertArrow("from a result")
        plain("bar-from-search")
        // It goes and comes with the bar. (With the iPad's column open the bar stays.)
        if app.scrollViews["contents-list"].firstMatch.exists { app.buttons["Contents"].firstMatch.tap(); sleep(2) }
        for _ in 0..<2 {
            let f = app.webViews.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.75))
            f.press(forDuration: 0.05, thenDragTo: f.withOffset(CGVector(dx: 0, dy: -300)), withVelocity: .slow, thenHoldForDuration: 0.3)
        }
        sleep(1)
        XCTAssertFalse(arrow.exists && arrow.isHittable, "the arrow leaves with the bar")
        app.readerBarBack()
        arrow.tap()
        XCTAssertTrue(app.readerLogo.waitForNonExistence(timeout: 8), "one tap leaves the article")
        XCTAssertTrue(field.wait(for: \.isHittable, toEqual: true, timeout: 5), "the results are back")
        XCTAssertEqual(field.value as? String, "toddler", "with the word")
        XCTAssertTrue(row.exists)
        plain("back-in-the-results")
    }

    func testArrowTwoArticlesDeep() {
        tab("Latest").tap()
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS 'A Likely Story'")).firstMatch
        for _ in 0..<12 where !(row.exists && row.isHittable) { app.swipeUp(velocity: .slow) }
        row.tap()
        waitShown()
        assertArrow("from Latest")
        openSecond("2b")
        assertArrow("a second article")
        arrow.tap()
        sleep(2)
        XCTAssertTrue(app.readerLogo.exists && current("4"), "the first tap: the first article")
        arrow.tap()
        XCTAssertTrue(app.readerLogo.waitForNonExistence(timeout: 8), "the second tap: out of the reader")
        XCTAssertTrue(tab("Latest").isSelected && row.isHittable, "Latest, where it was opened")
        // The logo and the edge swipe, with the arrow there.
        row.tap()
        waitShown()
        app.readerSwipeBack()
        XCTAssertTrue(app.readerLogo.waitForNonExistence(timeout: 8), "the edge swipe goes back too")
        row.tap()
        waitShown()
        openSecond("2b")
        app.readerLogo.tap()
        assertFreshHome("home-from-two-deep")
    }

    /// From Home: the first article has none, the second has one, which leads to the first.
    func testArrowInASecondArticleFromHome() {
        openCard(5)
        any("open-card-read").tap()
        waitShown()
        XCTAssertFalse(arrow.exists, "from Home the logo stands alone")
        openSecond("2b")
        assertArrow("a second article from Home")
        arrow.tap()
        sleep(2)
        XCTAssertTrue(app.readerLogo.isHittable)
        XCTAssertFalse(arrow.exists, "the first article again, with the logo alone")
    }

    /// From Home's Continue reading strip one step back is Home: the logo alone.
    func testNoArrowFromHomesStrip() {
        homeLogo.tap()
        let strip = app.buttons["continue-reading"].firstMatch
        XCTAssertTrue(strip.wait(for: \.isHittable, toEqual: true, timeout: 8))
        strip.tap()
        waitShown()
        XCTAssertTrue(app.readerLogo.isHittable)
        XCTAssertFalse(arrow.exists, "from the strip: no arrow")
        plain("bar-from-the-strip")
        // Nor from the Menu's own list over Home, whose way back is Home.
        app.readerSwipeBack()
        XCTAssertTrue(app.readerLogo.waitForNonExistence(timeout: 8))
        sleep(1)
        openSecond("2b")
        XCTAssertFalse(arrow.exists, "from the Menu over Home: no arrow")
    }

    func testArrowInAnExperiment() {
        tab("Experiments").tap()
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS 'The Mirror Search'")).firstMatch
        for _ in 0..<6 where !(row.exists && row.isHittable) { app.swipeUp(velocity: .slow) }
        row.tap()
        XCTAssertTrue(any("experiment-trace").waitForExistence(timeout: 20))
        sleep(3)
        assertArrow("an experiment")
        XCTAssertTrue(app.buttons["Close"].firstMatch.isHittable, "the cross stays")
        plain("bar-experiment")
        arrow.tap()
        XCTAssertTrue(app.readerLogo.waitForNonExistence(timeout: 8))
        XCTAssertTrue(tab("Experiments").isSelected && row.isHittable)
    }

    private func ink(_ image: UIImage, _ rect: CGRect, _ scale: CGFloat) -> Int {
        let r = CGRect(x: rect.minX * scale, y: rect.minY * scale, width: rect.width * scale, height: rect.height * scale).integral
        guard let c = image.cgImage?.cropping(to: r) else { return -1 }
        var d = [UInt8](repeating: 0, count: c.width * c.height * 4)
        let ctx = CGContext(data: &d, width: c.width, height: c.height, bitsPerComponent: 8, bytesPerRow: c.width * 4,
                            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        ctx.draw(c, in: CGRect(x: 0, y: 0, width: c.width, height: c.height))
        return stride(from: 0, to: d.count, by: 4).filter { max(d[$0], d[$0 + 1], d[$0 + 2]) < 110 }.count
    }

    /// The swipe from the left edge keeps going one page back, and from the first page to Home with its card open.
    func testEdgeSwipeStillGoesOnePageBack() {
        openCard(5)
        any("open-card-read").tap()
        waitShown()
        openSecond("2b")
        app.readerSwipeBack()
        sleep(2)
        XCTAssertTrue(app.readerLogo.exists, "the first article is under the second")
        XCTAssertFalse(current("2b"), "the second article has gone")
        app.readerSwipeBack()
        XCTAssertTrue(app.readerLogo.waitForNonExistence(timeout: 8))
        XCTAssertTrue(any("open-card-line").waitForExistence(timeout: 5))
        XCTAssertFalse(collapsed, "the swipe comes back to the open card")
    }

    // MARK: B. Home

    func testLogoClosesTheOpenCard() {
        for n in [2, 9] {
            openCard(n)
            shot("card-\(n)-open")
            homeLogo.tap()
            assertFreshHome("card-\(n)-closed")
        }
        // Scrolled with no card open: the logo goes to the top.
        drag(-0.3); drag(-0.3)
        homeLogo.tap()
        assertFreshHome("scrolled")
    }

    func testWordsAndDateOpenTheArticle() {
        for id in ["open-card-line", "open-card-date"] {
            openCard(5)
            let part = any(id)
            let side = app.coordinate(withNormalizedOffset: CGVector(dx: 0.7, dy: 0.7))
            for _ in 0..<6 where !(part.isHittable && part.frame.maxY < app.frame.height - 90) {
                side.press(forDuration: 0.05, thenDragTo: side.withOffset(CGVector(dx: 0, dy: -150)), withVelocity: .slow, thenHoldForDuration: 0.2)
            }
            XCTAssertFalse(app.readerLogo.exists, "a drag over the words opens nothing")
            part.tap()
            waitShown()
            shot(id)
            app.readerLogo.tap()
            assertFreshHome("after-" + id)
        }
    }
}
