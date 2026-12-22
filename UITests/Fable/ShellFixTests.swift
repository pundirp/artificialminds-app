import XCTest

/// The shell's faults of 22 December 2026 (the owner's findings 4, 6, 9, 15 and 20, and Duet's B8 to B12, B16, B18,
/// B32 and B34), each done the way a finger does it and then checked by what the reader sees. Offline throughout: the
/// pages come from the app's bundle. The Keep test needs a test server on 127.0.0.1 (TEST_RUNNER_AM_KEEP_PORT) and is
/// skipped without one, so it can never ask the live site. Lines starting "SHELL" carry what was measured.
final class ShellFixTests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = true
        XCUIDevice.shared.orientation = .portrait
    }

    // MARK: Helpers

    private var isPad: Bool { UIDevice.current.userInterfaceIdiom == .pad }
    private func say(_ text: String) { print("SHELL \(name): \(text)") }

    private func shot(_ label: String) {
        let a = XCTAttachment(screenshot: app.screenshot())
        a.name = "shell-\(isPad ? "ipad" : "iphone")-\(label)"
        a.lifetime = .keepAlways
        add(a)
    }

    private func launch(_ extra: [String] = [], intro: Bool = false, category: String? = nil) {
        app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-uiTestingOffline", "-uiTestingFreshFolder", "-uiTestingForgetPlace",
                               "-latestLastVisit", "", "-introDismissed", intro ? "NO" : "YES"] + extra
        if let category { app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategory" + category] }
        app.launch()
        XCTAssertTrue(tab("Home").waitForExistence(timeout: 60), "Home is up")
    }

    private func tab(_ name: String) -> XCUIElement {
        let inBar = app.tabBars.buttons[name]
        return inBar.exists ? inBar.firstMatch : app.buttons[name].firstMatch
    }
    private func any(_ id: String) -> XCUIElement { app.descendants(matching: .any).matching(identifier: id).firstMatch }

    private func waitShown() {
        let shown = app.staticTexts.matching(NSPredicate(format: "identifier == 'reader-trace' AND label CONTAINS 'cover lifted'")).firstMatch
        XCTAssertTrue(shown.waitForExistence(timeout: 45), "the page is shown")
    }

    private func openFromLatest(_ title: String) {
        tab("Latest").tap()
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", title)).firstMatch
        _ = row.waitForExistence(timeout: 10)
        for _ in 0..<12 where !(row.exists && row.isHittable) { app.swipeUp(velocity: .slow) }
        row.tap()
        waitShown()
    }

    /// Reads as a finger does: a slow drag about every four seconds, for this long.
    private func read(_ seconds: Double) {
        let end = Date().addingTimeInterval(seconds)
        while Date() < end {
            let a = app.coordinate(withNormalizedOffset: CGVector(dx: 0.6, dy: 0.75))
            a.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.6, dy: 0.35)),
                    withVelocity: .slow, thenHoldForDuration: 0.2)
            sleep(3)
        }
    }

    /// A short drag of the list, by a share of the screen's height.
    private func nudge(_ share: CGFloat) {
        let a = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: share < 0 ? 0.7 : 0.4))
        a.press(forDuration: 0.05, thenDragTo: a.withOffset(CGVector(dx: 0, dy: app.frame.height * share)),
                withVelocity: .slow, thenHoldForDuration: 0.2)
    }

    private func back() {
        let b = app.buttons["Back"].firstMatch
        XCTAssertTrue(b.waitForExistence(timeout: 10))
        b.tap()
        XCTAssertTrue(b.waitForNonExistence(timeout: 10), "the reader has gone")
    }

    private var strip: XCUIElement { app.buttons["continue-reading"].firstMatch }

    private func openSettings() {
        app.buttons["Menu"].firstMatch.tap()
        let s = app.buttons["Settings"].firstMatch
        XCTAssertTrue(s.waitForExistence(timeout: 10))
        s.tap()
        XCTAssertTrue(any("settings-title").waitForExistence(timeout: 10), "Settings is up")
        sleep(1)
    }

    /// The pixels of an element or the screen, 0 to 255 a channel.
    private struct Pixels {
        let w: Int, h: Int, data: [UInt8]
        init(_ image: UIImage) {
            let c = image.cgImage!
            w = c.width; h = c.height
            var d = [UInt8](repeating: 0, count: w * h * 4)
            let ctx = CGContext(data: &d, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                                space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
            ctx.draw(c, in: CGRect(x: 0, y: 0, width: w, height: h))
            data = d
        }
        func rgb(_ x: Int, _ y: Int) -> (Int, Int, Int) {
            let i = (min(h - 1, max(0, y)) * w + min(w - 1, max(0, x))) * 4
            return (Int(data[i]), Int(data[i + 1]), Int(data[i + 2]))
        }
        func isWhite(_ x: Int, _ y: Int) -> Bool { let p = rgb(x, y); return min(p.0, p.1, p.2) >= 253 }
        func isDark(_ x: Int, _ y: Int) -> Bool { let p = rgb(x, y); return max(p.0, p.1, p.2) < 110 }
    }

    // MARK: 1. Continue reading (owner's 6, B10)

    func testContinueReadingKeepsTheEssayReallyRead() {
        launch()
        openFromLatest("Who Learns Faster")
        read(28)
        back()
        tab("Home").tap()
        XCTAssertTrue(strip.waitForExistence(timeout: 8))
        XCTAssertTrue(strip.label.contains("Who Learns Faster"), strip.label)

        // A glance at another essay from a search result.
        app.buttons["Search"].firstMatch.tap()
        let field = app.textFields["search-field"].firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText("watermark\n")
        let result = app.buttons.matching(identifier: "search-row").firstMatch
        XCTAssertTrue(result.waitForExistence(timeout: 10))
        result.tap()
        waitShown()
        let t0 = Date()
        sleep(2)
        shot("continue-1-glance")
        back()
        say("the glance lasted \(Int(Date().timeIntervalSince(t0))) s after the page showed")
        app.buttons["Done"].firstMatch.tap()
        tab("Home").tap()
        XCTAssertTrue(strip.waitForExistence(timeout: 8))
        say("after the glance: \(strip.label)")
        shot("continue-2-after-glance")
        XCTAssertTrue(strip.label.contains("Who Learns Faster"), "a glance does not take the strip: \(strip.label)")

        // Read another essay for as long: now the strip is that one.
        openFromLatest("Folding a Protein")
        read(28)
        back()
        tab("Home").tap()
        XCTAssertTrue(strip.waitForExistence(timeout: 8))
        say("after reading another: \(strip.label)")
        XCTAssertTrue(strip.label.contains("Folding a Protein"), strip.label)
        strip.tap()
        waitShown()
        XCTAssertTrue(app.webViews.firstMatch.exists, "the strip opens the essay")
    }

    private func readToTheEnd(_ title: String) {
        openFromLatest(title)
        read(20)
        let more = app.webViews.staticTexts["Read next"].firstMatch
        // The appendix and the sources stand open under the text: on the SE, 45 swipes ended in the sources.
        for _ in 0..<90 where !(more.exists && more.isHittable) { app.swipeUp(velocity: .fast) }
        XCTAssertTrue(more.exists && more.isHittable, "the end is reached")
        for _ in 0..<4 { app.swipeUp(velocity: .fast) }
        sleep(2)
        shot("continue-3-end")
        back()
        tab("Home").tap()
        sleep(2)
    }

    /// The owner's decision of 22 December: Home always shows the strip. After an essay is finished it offers the older
    /// unfinished one.
    func testAFinishedEssayGivesWayToTheOlderOne() {
        launch()
        openFromLatest("Who Learns Faster")
        read(24)
        back()
        readToTheEnd("Same Camera")
        shot("continue-4-older")
        say("finished, with an older one part read: \(strip.exists ? strip.label : "none")")
        XCTAssertTrue(strip.exists && strip.label == "Continue reading, Who Learns Faster, a Toddler or a Chatbot?")
    }

    /// An essay with an open appendix is finished where its own text ends, long before the end of the page.
    func testAnEssayIsFinishedWhereItsTextEnds() {
        launch()
        openFromLatest("How Attention Works")
        read(20)
        let appendix = app.webViews.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] 'What we simplified'")).firstMatch
        for _ in 0..<70 where !(appendix.exists && appendix.frame.minY < app.frame.height * 0.95) { nudge(-0.5) }
        XCTAssertTrue(appendix.exists, "the appendix is reached")
        say("the first line after the text is at \(Int(appendix.frame.minY)) of \(Int(app.frame.height))")
        sleep(2)
        shot("continue-7-end-of-text")
        XCTAssertFalse(app.webViews.staticTexts["Read next"].firstMatch.isHittable, "the page goes on far below")
        back()
        tab("Home").tap()
        sleep(2)
        shot("continue-8-after-text")
        say("the text finished, the appendix not read: \(strip.exists ? strip.label : "none")")
        XCTAssertTrue(strip.exists && strip.label.hasPrefix("Read next, "), "finished: the next essay is offered")
        XCTAssertFalse(strip.label.contains("How Attention Works"))
    }

    /// With nothing part read it offers the next essay not opened: on a first launch the first one, after the last essay
    /// of the order the first again.
    func testWithNothingUnfinishedTheNextEssayIsOffered() {
        launch()
        XCTAssertTrue(strip.waitForExistence(timeout: 8), "a first launch has the strip")
        shot("continue-5-first-launch")
        XCTAssertTrue(strip.label.hasPrefix("Read next, Can Artificial Minds Feel?"), strip.label)
        readToTheEnd("Same Camera")
        shot("continue-6-next")
        say("finished, with nothing else read: \(strip.exists ? strip.label : "none")")
        XCTAssertTrue(strip.exists && strip.label.hasPrefix("Read next, Can Artificial Minds Feel?"))
        strip.tap()
        waitShown()
        XCTAssertTrue(app.webViews.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] 'Can artificial minds feel'")).firstMatch
            .waitForExistence(timeout: 10), "the strip opens the essay it names")
    }

    /// A quit while About is open comes back to About.
    func testAboutComesBackAfterAQuit() {
        app = XCUIApplication()
        let base = ["-uiTesting", "-uiTestingOffline", "-uiTestingRestore", "-latestLastVisit", "", "-introDismissed", "YES"]
        app.launchArguments = base + ["-uiTestingForgetPlace"]
        app.launch()
        XCTAssertTrue(tab("Home").waitForExistence(timeout: 60))
        openSettings()
        let about = app.buttons["About Artificial Minds"].firstMatch
        for _ in 0..<12 where !(about.exists && about.isHittable) { nudge(-0.2) }
        about.tap()
        waitShown()
        let words = app.webViews.firstMatch
        XCTAssertTrue(words.waitForExistence(timeout: 10))
        sleep(1)
        app.terminate()
        app.launchArguments = base
        app.launch()
        waitShown()
        shot("about-after-quit")
        XCTAssertTrue(app.buttons["Back"].firstMatch.exists && app.webViews.firstMatch.exists, "About is open again")
        back()
        XCTAssertTrue(tab("Home").waitForExistence(timeout: 10))
    }

    // MARK: 2. Home (B8, B9, B34, owner's 9)

    func testHomeIsClear() {
        launch(intro: true)
        XCTAssertTrue(any("band-1").waitForExistence(timeout: 10))
        sleep(3)
        shot("home-1-first-visit")
        let heading = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Getting to know'")).firstMatch
        XCTAssertTrue(heading.exists && heading.isHittable, "the introduction shows on the first visit")
        if isPad {
            // Every piece has its title beside its picture, and a card is open with its way in.
            for n in 1...12 {
                let b = any("band-\(n)")
                XCTAssertTrue(b.exists && b.frame.width >= 300 && !b.label.isEmpty, "row \(n) has a title and room for it")
            }
            let read = app.buttons["open-card-read"].firstMatch
            XCTAssertTrue(read.exists && read.isHittable, "the open card says how to open it")
            let list = any("band-12").frame.maxY - any("band-1").frame.minY
            say("list \(Int(list)) of \(Int(app.windows.firstMatch.frame.height)) points; Read ends at \(Int(read.frame.maxY))")
        }
        let row = any("band-4")
        for _ in 0..<6 where !(row.exists && row.isHittable) { app.swipeUp(velocity: .slow) }
        row.tap()
        sleep(3)
        let read = app.buttons.matching(NSPredicate(format: "identifier == 'open-card-read' AND label CONTAINS 'Who Learns Faster'")).firstMatch
        XCTAssertTrue(read.waitForExistence(timeout: 5))
        // Clear of the tab bar, which lies over the foot of an iPhone's Home.
        for _ in 0..<8 where !read.isHittable || read.frame.maxY > app.frame.height * 0.85 { nudge(-0.15) }
        shot("home-2-open-card")
        say("Read is \(read.frame.width) by \(read.frame.height)")
        XCTAssertGreaterThanOrEqual(read.frame.height, 43.5)
        XCTAssertLessThan(read.frame.width, 100, "a quiet word, not a big button")
        if isPad { XCTAssertTrue(heading.isHittable, "an iPad held upright keeps the introduction") }
        read.tap()
        waitShown()
        XCTAssertTrue(app.webViews.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] 'Who learns faster'")).firstMatch
            .waitForExistence(timeout: 10), "Read opens that essay")
        back()
        XCTAssertTrue(read.waitForExistence(timeout: 5), "Back returns to the open card")
    }

    /// A one-line title is centred beside its picture: the ink of the words is as far from the row's top as its foot.
    func testOneLineTitleIsCentred() {
        launch()
        let row = app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier BEGINSWITH 'band-' AND label == 'A Likely Story'")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        // Clear of the tab bar, which lies over the last rows.
        // And clear of the offline line at the top: a whole swipe on the Duo left the row half under it.
        for _ in 0..<12 where !row.isHittable || row.frame.maxY > app.frame.height * 0.8 { nudge(-0.15) }
        XCTAssertGreaterThan(row.frame.minY, app.frame.height * 0.25, "the whole row is in sight")
        sleep(2)
        let p = Pixels(row.screenshot().image)
        let rows = (0..<p.h).filter { y in (p.w / 50..<p.w * 2 / 5).contains { p.isDark($0, y) } }
        guard let top = rows.first, let foot = rows.last else { return XCTFail("no words found") }
        let middle = Double(top + foot) / 2 / Double(p.h)
        say("the title's ink runs from \(top) to \(foot) of \(p.h): middle \(middle)")
        XCTAssertEqual(middle, 0.5, accuracy: 0.08)
        shot("home-3-one-line")
    }

    // MARK: 3. Keep for offline (B11, B12)

    func testNothingLeftToKeep() throws {
        guard let port = ProcessInfo.processInfo.environment["AM_KEEP_PORT"], UInt16(port) != nil else {
            throw XCTSkip("no test server (TEST_RUNNER_AM_KEEP_PORT): this test never asks the live site")
        }
        app = XCUIApplication()
        app.launchEnvironment["AM_SITE_TEST_ID"] = UUID().uuidString
        let base = ["-uiTesting", "-uiTestingSiteAt", port, "-latestLastVisit", "", "-introDismissed", "YES"]
        // Offline with the gallery not kept: the line offers to keep.
        app.launchArguments = base + ["-uiTestingOffline"]
        app.launch()
        XCTAssertTrue(app.buttons["Keep for offline"].firstMatch.waitForExistence(timeout: 40), "something is left to keep")
        app.terminate()

        app.launchArguments = base
        app.launch()
        XCTAssertTrue(tab("Home").waitForExistence(timeout: 40))
        openSettings()
        sleep(4)
        func number(_ s: String) -> Int { Int(s.components(separatedBy: CharacterSet.decimalDigits.inverted).filter { !$0.isEmpty }.last ?? "") ?? -1 }
        let total = app.staticTexts["kept-size"].firstMatch, essays = app.staticTexts["keep-carried"].firstMatch
        for _ in 0..<5 where !total.isHittable { app.swipeUp(velocity: .slow) }
        say("before: \(essays.label) | \(total.label)")
        shot("keep-1-before")
        XCTAssertEqual(number(essays.label), number(total.label), "before: the kept row is the total")
        app.buttons["Keep"].firstMatch.tap()
        let remove = app.buttons["Remove"].firstMatch
        XCTAssertTrue(remove.waitForExistence(timeout: 20))
        let progress = app.staticTexts["keep-progress"].firstMatch
        _ = progress.waitForExistence(timeout: 5)
        _ = progress.waitForNonExistence(timeout: 180)
        sleep(4)
        let kept = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Kept on this device'"))
        XCTAssertEqual(kept.count, 2, "both rows are kept")
        let rows = kept.allElementsBoundByIndex.map(\.label)
        say("after: \(rows) | \(total.label)")
        shot("keep-2-after")
        XCTAssertEqual(rows.map(number).reduce(0, +), number(total.label), "after: the rows add up")
        XCTAssertGreaterThan(rows.map(number).min() ?? 0, 30, "each row has its true weight")
        app.buttons["Done"].firstMatch.tap()
        app.terminate()

        app.launchArguments = base + ["-uiTestingOffline"]
        app.launch()
        let line = app.staticTexts["No connection. What is kept still opens."].firstMatch
        XCTAssertTrue(line.waitForExistence(timeout: 40))
        sleep(4)
        for name in ["Home", "Latest", "Gallery", "Experiments"] {
            tab(name).tap()
            sleep(2)
            XCTAssertTrue(line.exists, "\(name) still says there is no connection")
            XCTAssertFalse(app.buttons["Keep for offline"].firstMatch.exists, "\(name) offers nothing: everything is kept")
            shot("keep-3-\(name)")
        }
        tab("Home").tap()
    }

    // MARK: 4. Settings (owner's 4, B16, B32)

    /// Four sizes at every system text size. Each does what it says to the page and to the sample.
    private func sizes(_ category: String) {
        launch(["-textStep", "1"], category: category)
        openSettings()
        shot("size-\(category)-1")
        let sample = app.staticTexts["size-sample"].firstMatch
        var heights: [CGFloat] = []
        for size in ["size-100", "size-110", "size-120", "size-135"] {
            let b = app.buttons[size].firstMatch
            for _ in 0..<12 where !(b.exists && b.isHittable) { nudge(-0.2) }
            if !(b.exists && b.isHittable) { shot("size-\(category)-missing"); return XCTFail("\(category) offers \(size)") }
            b.tap()
            XCTAssertTrue(b.wait(for: \.isSelected, toEqual: true, timeout: 5), "\(category): \(size) is chosen")
            heights.append(sample.frame.height)
        }
        say("\(category): sample heights \(heights.map { Int($0) })")
        XCTAssertGreaterThan(heights.last ?? 0, (heights.first ?? 0) * 1.3, "\(category): the sample grows")
        XCTAssertEqual(heights, heights.sorted(), "\(category): no size is smaller than the one before it")
        let medium = app.buttons["size-110"].firstMatch
        for _ in 0..<12 where !(medium.exists && medium.isHittable) { nudge(0.2) }
        medium.tap()
        shot("size-\(category)-2")
        app.buttons["Done"].firstMatch.tap()
        _ = any("settings-title").waitForNonExistence(timeout: 5)
        openFromLatest("Folding a Protein")
        let trace = app.staticTexts.matching(NSPredicate(format: "identifier == 'reader-trace' AND label CONTAINS 'text factor 1.10'")).firstMatch
        XCTAssertTrue(trace.waitForExistence(timeout: 5), "\(category): the page is set at 110 percent")
        shot("size-\(category)-3-page")
    }
    func testSizesAtTheSmallestSystemText() { sizes("XS") }
    func testSizesAtTheUsualSystemText() { sizes("L") }
    func testSizesAtTheLargestStandardText() { sizes("XXXL") }
    func testSizesAtTheLargestText() { sizes("AccessibilityXXXL") }

    /// The list scrolls under the title and none of it shows through.
    func testNothingShowsThroughTheSettingsTitle() {
        launch(["-textStep", "1.35"])
        openSettings()
        let title = any("settings-title"), sample = app.staticTexts["size-sample"].firstMatch
        let done = app.buttons["Done"].firstMatch
        let left = sample.frame.minX
        let a = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: sample.frame.midX, dy: sample.frame.maxY - 10))
        a.press(forDuration: 0.1, thenDragTo: a.withOffset(CGVector(dx: 0, dy: -110)), withVelocity: .slow, thenHoldForDuration: 0.5)
        sleep(1)
        shot("settings-scrolled")
        say("title \(title.frame), sample \(sample.frame)")
        XCTAssertLessThan(sample.frame.minY, done.frame.maxY, "the sample has gone under the title")
        // The bar from the sample's left edge to the title: paper alone.
        let screen = Pixels(XCUIScreen.main.screenshot().image)
        let s = Double(screen.w) / Double(app.frame.width)
        let x0 = Int(left * s), x1 = Int((title.frame.minX - 4) * s)
        let y0 = Int((done.frame.minY + 2) * s), y1 = Int((done.frame.maxY - 2) * s)
        guard x1 > x0, y1 > y0 else { return XCTFail("no bar to look at") }
        var stained = 0
        for y in stride(from: y0, to: y1, by: 2) { for x in stride(from: x0, to: x1, by: 2) where !screen.isWhite(x, y) { stained += 1 } }
        say("not white behind the title: \(stained)")
        XCTAssertEqual(stained, 0, "nothing shows through behind the title")
    }

    func testSettingsHasRoomAtTheLargestText() {
        launch(category: "AccessibilityXXXL")
        openSettings()
        shot("settings-largest")
        let list = app.scrollViews.containing(.staticText, identifier: "size-sample").firstMatch.frame
        let window = app.frame
        say("Settings' list \(list) in \(window)")
        XCTAssertGreaterThan(list.height, window.height * (isPad ? 0.6 : 0.7))
        // The folded Duo's own sheet stands 8 points in from each side of the window.
        let duo = ProcessInfo.processInfo.environment["AM_DEVICE"] == "duo"
        XCTAssertGreaterThan(list.width, isPad ? 650 : window.width - (duo ? 18 : 2))
    }

    // MARK: 5 and 6. The bar, Latest's pictures, the Menu's pictures (owner's 15 and 20, B18)

    func testBarAndLatestAndMenuPictures() {
        launch()
        let name = app.staticTexts["bar-title"].firstMatch
        let search = app.buttons["Search"].firstMatch, menu = app.buttons["Menu"].firstMatch
        say("bar: name \(name.frame), Search \(search.frame), Menu \(menu.frame)")
        XCTAssertLessThan(name.frame.height, 34)
        for b in [search, menu] {
            XCTAssertGreaterThanOrEqual(b.frame.height, 43.5)
            XCTAssertLessThan(b.frame.height, 50)
            // The drawing stays within 21 points inside its 44-point button.
            let p = Pixels(b.screenshot().image)
            let xs = (0..<p.w).filter { x in (0..<p.h).contains { p.isDark(x, $0) } }
            let ink = Double((xs.last ?? 0) - (xs.first ?? 0)) / Double(p.w) * Double(b.frame.width)
            say("\(b.label): ink \(ink) points wide")
            XCTAssertLessThan(ink, 21)
        }
        tab("Latest").tap()
        sleep(3)
        shot("latest-1")
        app.swipeUp(velocity: .slow); sleep(2)
        shot("latest-2")

        menu.tap()
        XCTAssertTrue(app.buttons["tile-1"].firstMatch.waitForExistence(timeout: 10))
        sleep(3)
        shot("menu")
        // The box is 92 points high, 10 in from the tile's edges. A white sheet between two pink bars would show here
        // as white points; every drawing now takes the box's tint.
        for id in ["1", "2a", "2b", "3", "4", "5"] {
            let tile = app.buttons["tile-" + id].firstMatch
            for _ in 0..<4 where !(tile.exists && tile.isHittable) { app.swipeUp(velocity: .slow) }
            guard tile.exists else { XCTFail("no tile \(id)"); continue }
            let p = Pixels(tile.screenshot().image)
            let s = Double(p.w) / Double(tile.frame.width)
            var white = 0, all = 0
            for y in stride(from: 13.0, to: 99.0, by: 1.0) {
                for x in stride(from: 20.0, to: Double(tile.frame.width) - 20, by: 1.0) {
                    all += 1
                    if p.isWhite(Int(x * s), Int(y * s)) { white += 1 }
                }
            }
            say("tile \(id): \(white) white points of \(all)")
            XCTAssertLessThan(Double(white) / Double(max(1, all)), 0.01, "tile \(id) has no white sheet in its box")
        }
    }

    // MARK: Duet's items 13, 14 and 15

    /// Item 13: at the largest text both names in the Menu stand on one line.
    func testMenuNamesStayWholeAtTheLargestText() {
        launch(category: "AccessibilityXXXL")
        app.buttons["Menu"].firstMatch.tap()
        let map = app.buttons["Full site map"].firstMatch, settings = app.buttons["Settings"].firstMatch
        XCTAssertTrue(settings.waitForExistence(timeout: 10))
        sleep(1)
        shot("menu-largest")
        say("map \(map.frame), settings \(settings.frame)")
        for b in [map, settings] {
            XCTAssertTrue(b.isHittable)
            XCTAssertLessThan(b.frame.height, 90, "\(b.label) is one line")
            XCTAssertGreaterThanOrEqual(b.frame.minX, 0)
            XCTAssertLessThanOrEqual(b.frame.maxX, app.frame.width + 0.5)
        }
        XCTAssertFalse(map.frame.insetBy(dx: 1, dy: 1).intersects(settings.frame))
        settings.tap()
        XCTAssertTrue(any("settings-title").waitForExistence(timeout: 10))
    }

    /// Item 13, on an iPad: all four tabs stay in the bar at every text size, and the screens keep the reader's size.
    func testEveryTabStaysInTheBar() throws {
        guard isPad else { throw XCTSkip("the floating bar is the iPad's") }
        var heights: [CGFloat] = []
        for category in ["L", "XXXL", "AccessibilityXXXL"] {
            launch(category: category)
            sleep(2)
            shot("tabs-\(category)")
            for name in ["Home", "Latest", "Gallery", "Experiments"] {
                let b = tab(name)
                XCTAssertTrue(b.exists && b.isHittable, "\(category): \(name) is in the bar")
                say("\(category) \(name) \(b.exists ? "\(b.frame)" : "none")")
            }
            tab("Experiments").tap()
            XCTAssertTrue(tab("Experiments").wait(for: \.isSelected, toEqual: true, timeout: 5))
            tab("Latest").tap()
            let title = app.staticTexts["The AI-Future Canon"].firstMatch
            for _ in 0..<12 where !(title.exists && title.isHittable) { nudge(-0.25) }
            heights.append(title.exists ? title.frame.height : 0)
            shot("tabs-\(category)-latest")
        }
        say("a title in Latest is \(heights.map { Int($0) }) points high")
        XCTAssertGreaterThan(heights[2], heights[0] * 1.8, "the largest text still reaches the screens")
        XCTAssertGreaterThan(heights[1], heights[0] * 1.1)
    }

    /// Item 14: Done stays while Settings scrolls, and closes it.
    func testDoneStaysInSight() {
        launch()
        openSettings()
        let done = app.buttons["Done"].firstMatch
        let at = done.frame
        for _ in 0..<4 { nudge(-0.35) }
        shot("done-scrolled")
        say("Done was at \(at), is at \(done.exists ? "\(done.frame)" : "nowhere")")
        XCTAssertTrue(done.exists && done.isHittable, "Done is in sight at the foot of Settings")
        XCTAssertEqual(done.frame.minY, at.minY, accuracy: 1)
        done.tap()
        XCTAssertTrue(any("settings-title").waitForNonExistence(timeout: 5))
    }

    /// Item 15: on a wide screen the cards of Latest fill the width, a month with one piece too.
    func testLatestFillsAWideScreen() throws {
        launch()
        if isPad == false { XCUIDevice.shared.orientation = .landscapeLeft; sleep(2) }
        let width = app.frame.width
        guard width >= 700 else { throw XCTSkip("a narrow screen has rows") }
        tab("Latest").tap()
        sleep(2)
        shot("latest-wide-1")
        for title in ["Artificial Minds and the Law", "The AI-Future Canon"] {   // each alone in its month
            let card = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", title)).firstMatch
            for _ in 0..<12 where !(card.exists && card.isHittable) { nudge(-0.25) }
            say("\(title): \(card.frame) of \(width)")
            XCTAssertGreaterThan(card.frame.width, min(width, 1100) * 0.8, "\(title) fills its line")
        }
        shot("latest-wide-2")
        XCUIDevice.shared.orientation = .portrait
    }
}
