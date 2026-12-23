import XCTest

/// The owner's choices of 22 December 2026, "Home card and menu, round 2": Read at the right end of the open card's date
/// line with the minutes after the date, the whole card one button; and the Menu as twelve plain rows. Done as a finger
/// does it, offline, from the pages in the app's bundle.
@MainActor
final class HomeCardMenuTests: XCTestCase {
    private var app: XCUIApplication!
    private var isPad: Bool { UIDevice.current.userInterfaceIdiom == .pad }
    private let ids = ["1", "2a", "2b", "3", "4", "5", "6a", "6b", "7", "8", "9", "10"]

    private func launch(category: String? = nil) {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-uiTestingOffline", "-uiTestingFreshFolder", "-uiTestingForgetPlace",
                               "-latestLastVisit", "", "-introDismissed", "YES"]
        if let category { app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategory" + category] }
        app.launch()
        XCTAssertTrue(any("band-1").waitForExistence(timeout: 60), "Home is up")
        sleep(1)
    }

    private func any(_ id: String) -> XCUIElement { app.descendants(matching: .any).matching(identifier: id).firstMatch }
    private var read: XCUIElement { app.buttons["open-card-read"].firstMatch }
    private var date: XCUIElement { any("open-card-date") }
    private func say(_ s: String) { print("HCM|\(isPad ? "ipad" : "phone")|\(s)") }
    private func shot(_ label: String, _ picture: XCUIScreenshot? = nil) {
        let a = XCTAttachment(screenshot: picture ?? app.screenshot())
        a.name = "h2-\(isPad ? "ipad" : "phone")-\(label)"
        a.lifetime = .keepAlways
        add(a)
    }

    /// A slow drag at a share of the width, for Home's list at the left or the open card at the right.
    private func drag(_ share: CGFloat, x: CGFloat = 0.2, from: CGFloat? = nil, rest: TimeInterval = 0.05) {
        let a = app.coordinate(withNormalizedOffset: CGVector(dx: x, dy: from ?? (share < 0 ? 0.75 : 0.35)))
        a.press(forDuration: rest, thenDragTo: a.withOffset(CGVector(dx: 0, dy: app.frame.height * share)),
                withVelocity: .slow, thenHoldForDuration: 0.2)
    }

    private func openCard(_ n: Int) {
        let band = any("band-\(n)")
        for _ in 0..<8 where !(band.exists && band.isHittable && band.frame.maxY < app.frame.height - 90) { drag(-0.3) }
        band.tap()
        XCTAssertTrue(read.waitForExistence(timeout: 5), "card \(n) is open")
        sleep(2)
        for _ in 0..<5 where read.frame.maxY > app.frame.height - 90 { drag(-0.15, x: 0.75) }
    }

    private func waitShown() {
        XCTAssertTrue(app.readerLogo.waitForExistence(timeout: 20), "the reader is up")
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "identifier == 'reader-trace' AND label CONTAINS 'cover lifted'"))
            .firstMatch.waitForExistence(timeout: 45), "the page is shown")
    }

    private func home() {
        app.readerLogo.tap()
        XCTAssertTrue(app.readerLogo.waitForNonExistence(timeout: 8))
        sleep(1)
    }

    private func menu() {
        app.buttons["Menu"].firstMatch.tap()
        XCTAssertTrue(app.buttons["menu-settings"].firstMatch.waitForExistence(timeout: 10), "the Menu is up")
        sleep(1)
    }

    /// The lightness of a point of a picture of the screen, 0 to 255.
    private func light(_ s: XCUIScreenshot, _ p: CGPoint) -> Int {
        let c = s.image.cgImage!, k = CGFloat(c.width) / app.frame.width
        var d = [UInt8](repeating: 0, count: 4)
        let ctx = CGContext(data: &d, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        ctx.draw(c, in: CGRect(x: -p.x * k, y: p.y * k - CGFloat(c.height) + 1, width: CGFloat(c.width), height: CGFloat(c.height)))
        return (Int(d[0]) + Int(d[1]) + Int(d[2])) / 3
    }

    // MARK: F. The open card

    /// Read stands on the date line at its right end, the minutes follow the date, and no line is under it.
    /// The numbers are those tools/reading-minutes.py counted in the bundled pages of articles 2 and 3.
    func testReadStandsAtTheEndOfTheDateLine() throws {
        struct File: Decodable { var minutes: [String: Int] }
        let starter = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Starter/reading-minutes.json")
        let counted = try JSONDecoder().decode(File.self, from: Data(contentsOf: starter)).minutes
        func minutes(_ page: String) throws -> Int { try XCTUnwrap(counted.first { $0.key.hasSuffix(page) }?.value) }
        launch()
        for (n, words) in [(2, "September 2026 · \(try minutes("can-artificial-minds-feel.html"))\u{00A0}min"),
                           (3, " · \(try minutes("artificial-minds-and-the-law.html"))\u{00A0}min")] {
            openCard(n)
            shot("card-\(n)")
            say("card \(n): '\(date.label)' \(date.frame), Read \(read.frame)")
            XCTAssertTrue(date.label.hasSuffix(words), date.label)
            XCTAssertEqual(read.frame.midY, date.frame.midY, accuracy: 6, "one line")
            XCTAssertGreaterThan(read.frame.minX, date.frame.maxX + 10, "Read is to the right of the date")
            let line = any("open-card-line").frame
            XCTAssertGreaterThanOrEqual(date.frame.minY, line.maxY, "the date line is under the words")
            // The card ends 20 points under that line on a phone: the next closed card follows at once.
            if !isPad { XCTAssertLessThan(any("band-\(n + 1)").frame.minY - read.frame.maxY, 30, "no line under Read") }
            // Black, not red: the darkest point of the word.
            let image = read.screenshot().image.cgImage!
            var d = [UInt8](repeating: 0, count: image.width * image.height * 4)
            CGContext(data: &d, width: image.width, height: image.height, bitsPerComponent: 8, bytesPerRow: image.width * 4,
                      space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
                .draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
            XCTAssertFalse(stride(from: 0, to: d.count, by: 4).contains { Int(d[$0]) - Int(d[$0 + 1]) > 60 }, "nothing red in Read")
        }
        openCard(1)
        shot("card-1")
        XCTAssertFalse(date.label.contains("min"), "the gallery has no minutes: \(date.label)")
        XCTAssertGreaterThan(read.frame.minY, date.frame.maxY, "Open the gallery has a line of its own")
        XCTAssertTrue(read.label.hasPrefix("Open the gallery"))
    }

    /// The picture, the title, the words, the date, Read and the empty space between the date and Read.
    func testATapAnywhereOnTheCardOpensIt() {
        launch()
        for part in ["picture", "title", "open-card-line", "open-card-date", "space", "open-card-read"] {
            openCard(5)
            let zero = app.coordinate(withNormalizedOffset: .zero)
            let title = app.buttons["Read"].firstMatch
            for _ in 0..<4 where part == "picture" && title.frame.minY < 230 { drag(0.12, x: 0.75) }
            switch part {
            case "picture": zero.withOffset(CGVector(dx: read.frame.minX - 40, dy: title.frame.minY - 60)).tap()
            case "title": title.tap()
            case "space": zero.withOffset(CGVector(dx: (date.frame.maxX + read.frame.minX) / 2, dy: read.frame.midY)).tap()
            default: any(part).tap()
            }
            waitShown()
            say("\(part): opened")
            home()
        }
    }

    /// The whole card is grey under a finger, the drawing too; a drag scrolls, opens nothing and leaves no grey.
    func testTheCardTurnsGreyUnderAFinger() {
        launch()
        openCard(5)
        let title = app.buttons["Read"].firstMatch.frame
        let edge = CGPoint(x: title.minX - 6, y: title.midY)             // the card's margin
        let above = CGPoint(x: title.minX + 4, y: title.minY - 12)        // the drawing's lower corner, paper
        let before = app.screenshot()
        let box = Shots()
        for wait in [0.6, 0.9, 1.2] {
            DispatchQueue.global().asyncAfter(deadline: .now() + wait) { box.add(XCUIScreen.main.screenshot()) }
        }
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: title.midX, dy: title.midY)).press(forDuration: 2)
        let during = box.all
        say("pictures while the finger was down: \(during.count)")
        XCTAssertFalse(during.isEmpty)
        for (i, s) in during.enumerated() { shot("pressed-\(i)", s) }
        say("before \(light(before, edge)) \(light(before, above)); under a finger \(during.map { [light($0, edge), light($0, above)] })")
        XCTAssertGreaterThan(light(before, edge), 250)
        XCTAssertTrue(during.contains { (225...246).contains(light($0, edge)) && light($0, above) < 247 }, "grey, the drawing too")
        waitShown()
        home()

        openCard(5)
        let y = read.frame.minY
        for rest in [0.05, 0.3, 0.8] {
            drag(0.15, x: 0.75, from: 0.5, rest: rest)
            drag(-0.15, x: 0.75, from: 0.65, rest: rest)
        }
        sleep(1)
        XCTAssertFalse(app.readerLogo.exists, "a drag on the card opens nothing")
        let t = app.buttons["Read"].firstMatch.frame
        let after = app.screenshot()
        shot("after-drags", after)
        say("Read at \(y), then \(read.frame.minY)")
        XCTAssertGreaterThan(light(after, CGPoint(x: t.minX - 6, y: t.midY)), 250, "no grey is left")
    }

    /// Large text: Read goes under the date where one line does not hold both, and nothing leaves the card.
    func testLargeText() {
        launch(category: "AccessibilityXL")
        openCard(3)
        for _ in 0..<6 where read.frame.maxY > app.frame.height - 90 { drag(-0.2, x: 0.75) }
        shot("card-3-large")
        say("large: date \(date.frame), Read \(read.frame)")
        XCTAssertFalse(read.frame.intersects(date.frame))
        XCTAssertLessThanOrEqual(read.frame.maxX, app.frame.width - 16)
        XCTAssertLessThanOrEqual(date.frame.maxX, app.frame.width - 16)
        menu()
        shot("menu-large")
        app.bringMenuRow(app.buttons["menu-about"].firstMatch)
        shot("menu-large-end")
        XCTAssertLessThanOrEqual(app.buttons["menu-about"].firstMatch.frame.maxX, app.frame.width)
    }

    // MARK: J. The Menu

    func testMenuFromHome() {
        launch()
        menu()
        shot("menu-home")
        let heading = app.staticTexts["menu-heading"].firstMatch
        XCTAssertTrue(heading.isHittable)
        XCTAssertEqual(heading.label, "Articles")
        XCTAssertFalse(app.buttons["menu-top"].exists, "no Back to top on Home")
        XCTAssertEqual(app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'tile-'")).count, 12)
        var foot = heading.frame.maxY
        for (k, id) in ids.enumerated() {
            let row = app.buttons["tile-" + id].firstMatch
            XCTAssertTrue(row.exists, id)
            XCTAssertTrue(row.label.hasPrefix("\(k + 1), "), row.label)
            XCTAssertFalse(row.isSelected, "no article is open")
            XCTAssertGreaterThanOrEqual(row.frame.minY, foot - 1, "one row under the other")
            foot = row.frame.maxY
        }
        let one = app.buttons["tile-1"].firstMatch.frame
        say("heading \(heading.frame), row 1 \(one), rows end \(foot)")
        XCTAssertEqual(one.height, 76, accuracy: 8)
        let seen = ids.filter { app.buttons["tile-" + $0].firstMatch.isHittable }.count
        say("rows on the first screen: \(seen)")
        XCTAssertGreaterThanOrEqual(seen, 6)
        // No box and no rule: the row's corner and the space under the heading are paper.
        let s = app.screenshot()
        XCTAssertGreaterThan(light(s, CGPoint(x: one.minX + 1, y: one.minY + 8)), 253)
        XCTAssertGreaterThan(light(s, CGPoint(x: one.midX, y: one.minY)), 253)

        // Settings stands beside Close, on the search field's line.
        let settings = app.buttons["Settings"].firstMatch
        XCTAssertEqual(settings.frame.midY, app.textFields.firstMatch.frame.midY, accuracy: 3)
        settings.tap()
        XCTAssertTrue(any("settings-title").waitForExistence(timeout: 10), "Settings opens")
        shot("settings")
        app.buttons["Done"].firstMatch.tap()
        XCTAssertTrue(any("settings-title").waitForNonExistence(timeout: 8))

        menu()
        app.openMenuSiteMap()
        sleep(1)
        shot("site-map")
        XCTAssertTrue(app.buttons["The Mirror Search"].firstMatch.exists, "the site map holds the experiments")
        app.buttons["menu-articles"].firstMatch.tap()
        XCTAssertTrue(app.buttons["tile-1"].firstMatch.waitForExistence(timeout: 5), "and one tap goes back to the articles")
        let about = app.buttons["About Artificial Minds"].firstMatch
        app.bringMenuRow(about)
        shot("menu-end")
        let map = app.buttons["menu-map"].firstMatch.frame
        XCTAssertGreaterThan(map.minY, app.buttons["tile-10"].firstMatch.frame.maxY - 1, "after the articles")
        XCTAssertGreaterThan(about.frame.minY, map.maxY - 1, "About is the last row")
        about.tap()
        waitShown()
        shot("about")
    }

    /// Over article 12 the Menu opens with its row on the screen, marked by a dot and a black number.
    func testCurrentRowIsMarkedAndInView() {
        launch()
        openCard(12)
        read.tap()
        waitShown()
        menu()
        let row = app.buttons["tile-10"].firstMatch
        shot("menu-article-12")
        say("row 12 \(row.frame)")
        XCTAssertTrue(row.isSelected)
        XCTAssertTrue(row.isHittable, "in view without a scroll")
        let sheetFoot = isPad ? app.frame.maxY - (app.textFields.firstMatch.frame.minY - 12) : app.frame.maxY
        XCTAssertLessThanOrEqual(row.frame.maxY, sheetFoot)
        let s = app.screenshot()
        XCTAssertLessThan(light(s, CGPoint(x: row.frame.maxX - 8.5, y: row.frame.midY)), 40, "the dot")
        let other = app.buttons["tile-9"].firstMatch.frame
        XCTAssertGreaterThan(light(s, CGPoint(x: other.maxX - 8.5, y: other.midY)), 250, "no dot on another row")

        // Another row opens that article, and the mark moves with it.
        let nine = app.buttons["tile-9"].firstMatch
        nine.tap()
        XCTAssertTrue(nine.waitForNonExistence(timeout: 10))
        sleep(4)
        menu()
        XCTAssertTrue(nine.isSelected && !row.isSelected)
        shot("menu-article-11")
    }

    func testBackToTopRow() {
        launch()
        openCard(3)
        read.tap()
        waitShown()
        for _ in 0..<3 { app.swipeUp(velocity: .fast) }
        let button = app.buttons["Menu"].firstMatch
        for _ in 0..<3 where !(button.exists && button.isHittable) { drag(0.2, x: 0.5) }
        menu()
        let top = app.buttons["menu-top"].firstMatch
        XCTAssertTrue(top.isHittable)
        XCTAssertEqual(top.label, "Back to top")
        XCTAssertLessThan(top.frame.maxY, app.staticTexts["menu-heading"].firstMatch.frame.minY + 1, "above the articles")
        XCTAssertTrue(app.buttons["tile-2b"].firstMatch.isSelected)
        shot("menu-back-to-top")
        top.tap()
        XCTAssertTrue(top.waitForNonExistence(timeout: 8), "the Menu closes")
        XCTAssertTrue(app.readerLogo.waitForExistence(timeout: 5), "the article stays")
        sleep(2)
        shot("after-back-to-top")
    }

    /// The row takes the page back to its start. It needs the reader's side of ReaderTop (branch build-reader-1223-h1).
    func testBackToTopReachesTheTop() {
        launch()
        openCard(3)
        read.tap()
        waitShown()
        sleep(2)
        let words = app.webViews.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] 'Can an AI' OR label CONTAINS[c] 'and the Law'")).firstMatch
        XCTAssertTrue(words.waitForExistence(timeout: 10))
        let start = words.frame.minY
        for _ in 0..<4 { app.swipeUp(velocity: .fast) }
        sleep(1)
        let away = words.exists ? words.frame.minY : -.infinity
        say("words at \(start), after four swipes \(away)")
        XCTAssertLessThan(away, start - 500, "the page has moved")
        // The bar slides away on the way down; a small scroll up brings it back.
        let button = app.buttons["Menu"].firstMatch
        for _ in 0..<3 where !(button.exists && button.isHittable) { drag(0.2, x: 0.5) }
        menu()
        app.buttons["menu-top"].firstMatch.tap()
        XCTAssertTrue(app.buttons["menu-top"].firstMatch.waitForNonExistence(timeout: 8))
        sleep(4)
        shot("top-again")
        say("after Back to top \(words.frame.minY)")
        XCTAssertEqual(words.frame.minY, start, accuracy: 6, "at the start of the article")
        XCTAssertTrue(app.readerLogo.isHittable, "with its bar")
    }
}

/// Pictures taken from another thread while the test's own is holding a finger down.
private final class Shots: @unchecked Sendable {
    private let lock = NSLock()
    private var kept: [XCUIScreenshot] = []
    func add(_ s: XCUIScreenshot) { lock.lock(); kept.append(s); lock.unlock() }
    var all: [XCUIScreenshot] { lock.lock(); defer { lock.unlock() }; return kept }
}
