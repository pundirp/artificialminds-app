import XCTest

/// The owner's choices of 22 December 2026, "Home card and menu, round 2": Read at the right end of the open card's date
/// line with the minutes after the date, the whole card one button; and the Menu as the website's
/// twelve cards (23 December 2026). Done as a finger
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
        XCTAssertTrue(app.staticTexts["Articles"].exists, "the website's heading")
        XCTAssertFalse(app.buttons["menu-top"].exists, "no Top of page on Home")
        let tiles = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'tile-'"))
        let columns = isPad ? 3 : 2, one = tiles.allElementsBoundByIndex.map(\.frame)
        XCTAssertEqual(one.count, isPad ? 3 : 4, "full rows alone")
        say("first view \(one), list to \(menuFoot)")
        XCTAssertGreaterThanOrEqual(one.filter { $0.maxY < menuFoot }.count, columns, "a whole row of cards on the first screen")
        app.loadMenuArticles()
        sleep(1)
        XCTAssertEqual(tiles.count, 12)
        shot("menu-home-all")
        let cards = ids.map { app.buttons["tile-" + $0].firstMatch }, frames = cards.map(\.frame)
        for (k, f) in frames.enumerated() {
            XCTAssertTrue(cards[k].label.hasPrefix("\(k + 1), "), cards[k].label)
            XCTAssertFalse(cards[k].isSelected, "no article is open")
            let first = frames[k - k % columns]
            XCTAssertEqual(f.minY, first.minY, accuracy: 1, "card \(k + 1): \(columns) in a row")
            XCTAssertEqual(f.height, first.height, accuracy: 1, "card \(k + 1): as tall as its row")
            XCTAssertEqual(f.width, frames[0].width, accuracy: 1)
            if k % columns > 0 { XCTAssertEqual(f.minX - frames[k - 1].maxX, isPad ? 15.75 : 12, accuracy: 1, "the website's gap") }
            else if k > 0 { XCTAssertEqual(f.minY - frames[k - columns].maxY, isPad ? 15.75 : 12, accuracy: 1, "the website's gap") }
        }
        say("cards \(frames[0]), \(frames[1]), last \(frames[11]), window \(app.frame)")
        for k in ids.indices { checkCard(k, selected: false) }
        for _ in 0..<6 where !cards[0].isHittable { app.scrollViews.containing(.button, identifier: "tile-1").firstMatch.swipeDown(velocity: .slow) }

        // Settings is the last of the rows over the articles.
        let settings = app.buttons["Settings"].firstMatch
        app.bringMenuRow(settings)
        XCTAssertGreaterThan(settings.frame.minY, app.buttons["menu-about"].firstMatch.frame.maxY - 1)
        XCTAssertLessThan(settings.frame.maxY, app.staticTexts["Articles"].firstMatch.frame.minY)
        settings.tap()
        XCTAssertTrue(any("settings-title").waitForExistence(timeout: 10), "Settings opens")
        shot("settings")
        app.buttons["Close"].firstMatch.tap()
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
        XCTAssertLessThan(map.maxY, app.buttons["tile-1"].firstMatch.frame.minY, "over the articles, as on the website")
        XCTAssertEqual(about.frame.minY, map.maxY + 0.5, accuracy: 1, "About right under the site map, a hair line between")
        XCTAssertEqual(about.frame.minX, map.minX, accuracy: 1)
        about.tap()
        waitShown()
        shot("about")
    }

    /// Where the Menu's list ends on the screen. On an iPad the sheet stands in the middle.
    private var menuFoot: CGFloat { isPad ? app.frame.maxY - (app.textFields.firstMatch.frame.minY - 12) : app.frame.maxY }

    /// Every point of the screen in color.
    private struct Colors {
        var d: [UInt8], w: Int, h: Int, k: CGFloat
        @MainActor init(_ s: XCUIScreenshot, width: CGFloat) {
            let c = s.image.cgImage!
            w = c.width; h = c.height; k = CGFloat(w) / width
            d = [UInt8](repeating: 0, count: w * h * 4)
            CGContext(data: &d, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!.draw(c, in: CGRect(x: 0, y: 0, width: w, height: h))
        }
        func at(_ x: CGFloat, _ y: CGFloat) -> [Int] {
            let i = (min(h - 1, max(0, Int(y * k))) * w + min(w - 1, max(0, Int(x * k)))) * 4
            return [Int(d[i]), Int(d[i + 1]), Int(d[i + 2])]
        }
        func all(_ box: CGRect) -> [[Int]] {
            stride(from: box.minY, to: box.maxY, by: 0.5).flatMap { y in stride(from: box.minX, to: box.maxX, by: 0.5).map { at($0, y) } }
        }
    }

    /// One card as a reader sees it: the border, the ground, the drawing, the number and the title, all black and whole.
    private func checkCard(_ k: Int, selected: Bool) {
        let card = app.buttons["tile-" + ids[k]].firstMatch, n = k + 1
        app.bringMenuRow(card)
        let f = card.frame, c = Colors(XCUIScreen.main.screenshot(), width: app.frame.width)
        let side: CGFloat = 8, top: CGFloat = 8
        let picture = CGRect(x: f.minX + side, y: f.minY + top, width: f.width - 2 * side, height: (f.width - 2 * side) / 1.5)
        let words = CGRect(x: f.minX + 2, y: picture.maxY + 2, width: f.width - 4, height: f.maxY - picture.maxY - 4)
        let ground = c.at(picture.minX + 24, picture.minY + 3), edge = c.at(f.minX + 0.4, f.midY)
        let drawn = c.all(picture).filter { $0.max()! < 110 }.count
        let dark = { (p: [Int]) in p.max()! < 110 }
        let number = CGRect(x: words.minX, y: words.minY, width: side + 8, height: 24)
        say("card \(n) \(f): edge \(edge), ground \(ground), \(drawn) dark points in the drawing")
        for (a, b) in zip(edge, [217, 208, 204]) { XCTAssertEqual(a, b, accuracy: 14, "card \(n): the website's border") }
        for (a, b) in zip(ground, [253, 245, 243]) { XCTAssertEqual(a, b, accuracy: 3, "card \(n): pink under the drawing") }
        let fold = c.at(picture.maxX - 12, picture.minY + 11)
        XCTAssertEqual(fold[0] - fold[1] > 100, selected, "card \(n): \(selected ? "its corner is folded over, in red" : "no folded corner"), \(fold)")
        XCTAssertGreaterThan(drawn, 60, "card \(n) has its drawing")
        XCTAssertTrue(c.all(number).contains(where: dark), "card \(n): its number, black")
        XCTAssertTrue(c.all(words.divided(atDistance: number.width + 4, from: .minXEdge).remainder).contains(where: dark), "card \(n): its title")
        XCTAssertFalse(c.all(words).contains { $0[0] - $0[1] > 40 }, "card \(n): nothing red")
        XCTAssertFalse(c.all(CGRect(x: words.minX, y: f.maxY - 5, width: words.width, height: 3)).contains(where: dark), "card \(n): the title ends inside its card")
        XCTAssertFalse(c.all(CGRect(x: f.maxX - 4, y: words.minY, width: 2, height: words.height)).contains(where: dark), "card \(n): and at its right edge")
    }

    /// Over article 10 its card has the last place of the first view and a folded corner. Its ground is pink and
    /// its number black, like the others.
    func testTheOpenArticlesCardHasAFoldedCornerAndIsInView() {
        launch()
        openCard(10)
        read.tap()
        waitShown()
        menu()
        let card = app.buttons["tile-8"].firstMatch
        shot("menu-article-10")
        say("card 10 \(card.frame), list to \(menuFoot)")
        checkLast(card)
        app.bringMenuRow(card)
        XCTAssertGreaterThanOrEqual(card.frame.minY, app.textFields.firstMatch.frame.maxY - 1, "the whole card")
        XCTAssertLessThanOrEqual(card.frame.maxY, menuFoot)
        checkCard(9, selected: true)
        checkCard(10, selected: false)
        // Each card opens its own article.
        for k in [10, 1, 6] {
            let other = app.buttons["tile-" + ids[k]].firstMatch
            app.bringMenuRow(other)
            other.tap()
            XCTAssertTrue(other.waitForNonExistence(timeout: 10))
            sleep(4)
            XCTAssertTrue(app.readerLogo.exists)
            menu()
            XCTAssertTrue(other.isSelected, "article \(k + 1) is open")
            if k > 3 { checkLast(other) }
            XCTAssertFalse(card.exists && card.isSelected)
        }
        shot("menu-article-7")
    }

    /// The open article's card, one that is not among the first, is the last of the first view, and the Menu stands at its top.
    private func checkLast(_ card: XCUIElement) {
        let tiles = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'tile-'")).allElementsBoundByIndex
        XCTAssertEqual(tiles.count, isPad ? 3 : 4, "full rows alone")
        XCTAssertTrue(card.isSelected, "the open article is marked")
        XCTAssertEqual(tiles.last?.identifier, card.identifier, "in the last place of the first view")
        let under = app.buttons["menu-contents"].firstMatch.frame.minY - app.textFields.firstMatch.frame.maxY
        XCTAssertTrue((0...18).contains(under), "the Menu opens at its top: its first row is \(under) under the field")
    }

    /// At every text size no word of a title is broken: the longest one fits beside its number.
    func testNoWordBreaksAtLargeText() {
        for category in ["XXXL", "AccessibilityM", "AccessibilityXXXL"] {
            launch(category: category)
            menu()
            shot("menu-\(category)")
            let one = app.buttons["tile-1"].firstMatch.frame, two = app.buttons["tile-2a"].firstMatch.frame, list = app.textFields.firstMatch.frame
            XCTAssertEqual(app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'tile-'")).count, isPad && category == "XXXL" ? 3 : 4, "\(category): the first view")
            let traits = UITraitCollection(preferredContentSizeCategory: UIContentSizeCategory(rawValue: "UICTContentSizeCategory" + category))
            let large = category.hasPrefix("Accessibility"), scale = UIFontMetrics(forTextStyle: .subheadline).scaledValue(for: 100, compatibleWith: traits) / 100
            let font = UIFont(name: "Iowan Old Style", size: 15 * scale)!
            let word = ("Transformer" as NSString).size(withAttributes: [.font: font]).width
            let room = one.width - 16 - (large ? 0 : ("12" as NSString).size(withAttributes: [.font: font]).width + 7)      // at the largest sizes the number stands in the line
            say("\(category): card \(one), next \(two), 'Transformer' \(word) in \(room)")
            XCTAssertGreaterThan(room, word, category)
            XCTAssertGreaterThan(list.width, 0)
            if category == "AccessibilityXXXL", !isPad { XCTAssertGreaterThan(two.minY, one.maxY, "one card in a row") }
            let card = app.buttons["tile-6b"].firstMatch
            app.bringMenuRow(card)
            shot("menu-\(category)-8")
            for id in ids { XCTAssertTrue(app.buttons["tile-" + id].firstMatch.exists, id) }
        }
    }

    /// Over article 12 its card has the last place of the first view.
    func testCurrentRowIsMarkedAndInView() {
        launch()
        openCard(12)
        read.tap()
        waitShown()
        menu()
        let row = app.buttons["tile-10"].firstMatch
        shot("menu-article-12")
        say("card 12 \(row.frame)")
        checkLast(row)

        // Another card opens that article, and the mark moves with it.
        let nine = app.buttons["tile-9"].firstMatch
        app.bringMenuRow(nine)
        nine.tap()
        XCTAssertTrue(nine.waitForNonExistence(timeout: 10))
        sleep(4)
        menu()
        XCTAssertTrue(nine.isSelected && !(row.exists && row.isSelected))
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
        XCTAssertEqual(top.label, "Top of page")
        XCTAssertLessThan(top.frame.maxY, app.buttons["tile-1"].firstMatch.frame.minY + 1, "above the articles")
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
        say("after Top of page \(words.frame.minY)")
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
