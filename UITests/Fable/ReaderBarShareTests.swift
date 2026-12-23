import XCTest

/// The owner's choices D-A, E-A and the way to the top (build of 23 December 2026), as a finger does them: the reader's
/// bar slides away on a scroll down and comes back on a small scroll up; Share opens the website's panel, at
/// the top and at the article's end; a tap on the clock goes to the top. Lines starting "RB|" carry what was measured.
final class ReaderBarShareTests: XCTestCase {
    private var app: XCUIApplication!
    private var isPad: Bool { UIDevice.current.userInterfaceIdiom == .pad }
    private let essay = "https://artificial-minds.org/did-ai-write-this/a-likely-story.html"
    private let rows = ["Copy link", "Email", "WhatsApp", "LinkedIn", "X", "Bluesky", "More options"]

    override func setUp() {
        continueAfterFailure = true
        XCUIDevice.shared.orientation = .portrait
    }

    private func say(_ s: String) { print("RB|\(isPad ? "ipad" : "phone") \(s)") }

    private func shot(_ name: String) {
        let a = XCTAttachment(screenshot: app.screenshot())
        a.name = "bar-\(isPad ? "ipad" : "phone")-\(name)"
        a.lifetime = .keepAlways
        add(a)
    }

    private static let probe = """
    JSON.stringify({ y: Math.round(scrollY), h: document.documentElement.scrollHeight,
      pad: getComputedStyle(document.body, '::before').height })
    """

    private func open(_ address: String? = nil, keepColumn: Bool = false) {
        app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-uiTestingOffline", "-uiTestingFreshFolder", "-uiTestingForgetPlace",
                               "-latestLastVisit", "", "-introDismissed", "YES", "-textStep", "1", "-uiTestingLateAddress", address ?? essay]
        app.launchEnvironment["AM_PROBE"] = Self.probe
        app.launch()
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "identifier BEGINSWITH 'reader-trace' AND label CONTAINS 'cover lifted'"))
            .firstMatch.waitForExistence(timeout: 60), "the page is shown")
        XCTAssertTrue(app.readerLogo.wait(for: \.isHittable, toEqual: true, timeout: 20))
        sleep(4)
        // The iPad's column stands open at first, and with it the bar stays.
        if !keepColumn, app.scrollViews["contents-list"].firstMatch.exists { app.buttons["Contents"].firstMatch.tap(); sleep(2) }
    }

    /// The page's own numbers, once they have stopped changing.
    private func page() -> (y: Int, h: Int, pad: String) {
        var last = ""
        for _ in 0..<12 {
            usleep(700_000)
            let tail = app.staticTexts["reader-trace-tail"].firstMatch
            let line = (tail.exists ? tail.label : "").components(separatedBy: "\n").last { $0.contains("PROBE {") } ?? ""
            if !line.isEmpty && line == last { break }
            last = line
        }
        guard let at = last.range(of: "PROBE "),
              let d = (try? JSONSerialization.jsonObject(with: Data(last[at.upperBound...].utf8))) as? [String: Any] else { return (-1, -1, "") }
        return ((d["y"] as? NSNumber)?.intValue ?? -1, (d["h"] as? NSNumber)?.intValue ?? -1, d["pad"] as? String ?? "")
    }

    /// The finger moves by `dy` points and rests, so the page has no speed when it lifts.
    private func finger(_ dy: CGFloat) {
        let a = app.webViews.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: dy < 0 ? 0.75 : 0.35))
        a.press(forDuration: 0.05, thenDragTo: a.withOffset(CGVector(dx: 0, dy: dy)), withVelocity: .slow, thenHoldForDuration: 0.3)
        usleep(600_000)
    }

    private var barShown: Bool {
        let l = app.readerLogo
        return l.exists && l.isHittable && l.frame.minY >= 0 && app.buttons["Share"].firstMatch.isHittable
    }

    /// No part of the bar can be found, or its frame has left its place at the top.
    private var barGone: Bool {
        ["reader-home", "Share", "Menu", "Contents"].allSatisfy { name in
            let b = app.buttons[name].firstMatch
            return !b.exists || !b.isHittable
        }
    }

    /// Dark points in the bar's room, by eye of the pixels: the logo's strip.
    private func ink(_ r: CGRect) -> Int {
        let image = app.screenshot().image
        let k = image.size.width * image.scale / app.frame.width
        guard let c = image.cgImage?.cropping(to: CGRect(x: r.minX * k, y: r.minY * k, width: r.width * k, height: r.height * k).integral) else { return -1 }
        var d = [UInt8](repeating: 0, count: c.width * c.height * 4)
        let ctx = CGContext(data: &d, width: c.width, height: c.height, bitsPerComponent: 8, bytesPerRow: c.width * 4,
                            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        ctx.draw(c, in: CGRect(x: 0, y: 0, width: c.width, height: c.height))
        return stride(from: 0, to: d.count, by: 4).filter { max(d[$0], d[$0 + 1], d[$0 + 2]) < 110 }.count
    }

    /// To the article's end, by Contents' last row and flings.
    private func toEnd() -> XCUIElement {
        let end = app.webViews.buttons["Share this article"].firstMatch
        for _ in 0..<45 where !(end.exists && end.isHittable && end.frame.maxY < app.frame.maxY - 20) { app.webViews.firstMatch.swipeUp(velocity: 5000) }
        sleep(2)
        return end
    }

    private func panelRows() -> [XCUIElement] { rows.map { app.buttons[$0].firstMatch } }

    private func checkPanel(_ place: String) {
        XCTAssertTrue(app.buttons["More options"].firstMatch.waitForExistence(timeout: 5), "\(place): the panel opens")
        sleep(1)
        shot("panel-" + place)
        let all = panelRows()
        for (n, r) in zip(rows, all) { XCTAssertTrue(r.exists && r.isHittable, "\(place): \(n)") }
        let tops = all.map { $0.exists ? $0.frame.midY : -1 }
        say("\(place) panel rows at \(tops.map { Int($0) })")
        XCTAssertEqual(tops, tops.sorted(), "\(place): the site's order, top to bottom")
        XCTAssertEqual(Set(tops).count, 7, "\(place): seven rows")
        XCTAssertFalse(sheetShown, "\(place): not the system's sheet")
        XCTAssertTrue(app.staticTexts["Share this article"].firstMatch.exists, "\(place): the site's title")
        let card = app.descendants(matching: .any).matching(identifier: "share-card").firstMatch
        XCTAssertEqual(card.label, "A Likely Story", "\(place): the card")
        XCTAssertTrue(card.frame.maxY <= all[0].frame.minY + 1, "\(place): the card stands over the rows")
    }

    private var sheetShown: Bool {
        app.otherElements["ActivityListView"].firstMatch.exists || app.collectionViews["ActivityListView"].firstMatch.exists
    }

    // MARK: D. The bar

    func testBarGoesAndComesBack() {
        open()
        let logo = app.readerLogo.frame
        XCTAssertTrue(barShown, "shown at the top")
        finger(-300)
        XCTAssertTrue(barGone, "gone after a scroll down")
        say("logo \(logo), after a scroll down exists \(app.readerLogo.exists) \(app.readerLogo.exists ? app.readerLogo.frame : .zero)")
        shot("away")
        let away = page()
        XCTAssertEqual(ink(CGRect(x: 0, y: logo.minY - 1, width: app.frame.width, height: 1)), 0, "no line of the page under the clock")
        // A touch in the bar's room is the page's now.
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: app.frame.width - 24, dy: logo.midY)).tap()
        sleep(1)
        XCTAssertFalse(app.buttons["Full site map"].exists, "the hidden Menu button takes no tap")
        XCTAssertTrue(barGone, "a tap on the page does nothing to the bar")
        finger(30)
        XCTAssertTrue(barShown, "back on a small scroll up")
        XCTAssertEqual(app.readerLogo.frame, logo, "where it was")
        let back = page()
        say("page away \(away) back \(back)")
        XCTAssertEqual(away.h, back.h, "the page is as long with the bar as without")
        XCTAssertEqual(away.pad, back.pad, "and starts at the same place")
        XCTAssertTrue((1...30).contains(away.y - back.y), "the page moved with the finger alone")
        shot("back")
        finger(-300); finger(-300)
        XCTAssertTrue(barGone, "gone again")
        for _ in 0..<5 { app.webViews.firstMatch.swipeDown(velocity: 5000) }
        sleep(2)
        let top = page()
        XCTAssertLessThanOrEqual(top.y, 0)
        XCTAssertTrue(barShown, "shown at the top")
        _ = toEnd()
        XCTAssertTrue(barShown, "shown at the end after a scroll down")
        shot("end")
    }

    func testBarStaysForContentsAndTurns() {
        open(keepColumn: true)
        let contents = app.buttons["Contents"].firstMatch, list = app.scrollViews["contents-list"].firstMatch
        if isPad {
            XCTAssertTrue(list.exists, "the column is open")
            finger(-300)
            XCTAssertTrue(barShown, "the bar stays while the column is open")
        } else {
            contents.tap()
        }
        XCTAssertTrue(list.waitForExistence(timeout: 8))
        app.buttons["contents-watermark"].firstMatch.tap()
        sleep(3)
        XCTAssertTrue(barShown, "a jump leaves the bar")
        if list.exists { contents.tap(); sleep(2) }
        finger(-250)
        XCTAssertTrue(barGone)
        XCUIDevice.shared.orientation = .landscapeLeft
        sleep(4)
        XCTAssertTrue(app.readerLogo.isHittable, "a turn brings the bar back")
        shot("turned")
        XCUIDevice.shared.orientation = .portrait
        sleep(4)
        XCTAssertTrue(app.readerLogo.isHittable)
        shot("turned-back")
    }

    /// The Canon's book fills the page and scrolls by itself: it opens with the bar there, also when the bar was away.
    func testABookBringsTheBarBack() {
        open("https://artificial-minds.org/AI-future-canon/ai-future-canon.html")
        let card = app.webViews.descendants(matching: .any).matching(NSPredicate(format: "label == %@", "Open details for The Machine Stops")).firstMatch
        for _ in 0..<14 where !(card.exists && card.isHittable && card.frame.midY < app.frame.height * 0.8 && card.frame.midY > 120) { finger(-300) }
        XCTAssertTrue(barGone, "the bar is away over the shelf")
        shot("shelf")
        card.tap()
        sleep(2)
        shot("book")
        XCTAssertTrue(barShown, "the bar is there over the book")
    }

    // MARK: To the top

    func testClockGoesToTheTop() {
        open()
        for _ in 0..<3 { finger(-350) }
        XCTAssertTrue(barGone)
        let low = page().y
        XCTAssertGreaterThan(low, 600)
        // The clock: at the left on a phone with a notch and on the iPad, in the middle on the SE.
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: isPad ? 40 : app.frame.width / 2, dy: 8)).tap()
        sleep(3)
        let trace = app.staticTexts["reader-trace-tail"].firstMatch.label
        let y = page().y
        say("clock tap from \(low) to \(y), told \(trace.contains("clock tapped"))")
        shot("clock")
        XCTAssertTrue(trace.contains("clock tapped"), "the tap reached the page's scroll view")
        XCTAssertLessThanOrEqual(y, 0, "at the top")
        XCTAssertGreaterThanOrEqual(y, 0)
        XCTAssertTrue(barShown)
    }

    /// The iPad's Contents column has a list of its own, under the clock: the tap is still the article's.
    func testClockWithTheColumnOpen() throws {
        try XCTSkipUnless(isPad, "iPad")
        open(keepColumn: true)
        XCTAssertTrue(app.scrollViews["contents-list"].firstMatch.exists)
        // The middle of the clock's band stands over the article, its left end over the column.
        for x in [app.frame.width * 0.6, 40] {
            for _ in 0..<3 { finger(-350) }
            let low = page().y
            XCTAssertGreaterThan(low, 600)
            app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: x, dy: 8)).tap()
            sleep(3)
            let told = app.staticTexts["reader-trace-tail"].firstMatch.label.components(separatedBy: "\n").filter { $0.contains("clock") }
            let y = page().y
            say("clock tap at \(Int(x)) with the column open from \(low) to \(y), told \(told)")
            XCTAssertEqual(y, 0, "at the top after a tap at \(Int(x))")
        }
        // The column's own list still scrolls under a finger.
        let row = app.buttons["contents-watermark"].firstMatch
        XCTAssertTrue(row.isHittable)
        row.tap()
        sleep(3)
        XCTAssertGreaterThan(page().y, 600, "a row still jumps")
    }

    // MARK: E. Share

    func testSharePanelAtTheTop() {
        open()
        let share = app.buttons["Share"].firstMatch
        share.tap()
        checkPanel("top")
        copyAndPaste("top")
        share.tap()
        XCTAssertTrue(app.buttons["More options"].firstMatch.waitForExistence(timeout: 5))
        app.buttons["More options"].firstMatch.tap()
        systemSheet("top")
    }

    func testSharePanelAtTheEnd() {
        open()
        let end = toEnd()
        guard end.exists, end.isHittable else { shot("no-end"); return XCTFail("no Share this article at the end") }
        XCTAssertFalse(app.webViews.buttons["Copy link"].exists, "no Copy link row")
        end.tap()
        checkPanel("end")
        copyAndPaste("end")
        XCTAssertTrue(end.isHittable)
        end.tap()
        XCTAssertTrue(app.buttons["More options"].firstMatch.waitForExistence(timeout: 5), "it opens again")
        app.buttons["More options"].firstMatch.tap()
        systemSheet("end")
    }

    /// Copy link stays and says so; what it put on the pasteboard is pasted into the menu's search field.
    private func copyAndPaste(_ place: String) {
        app.buttons["Copy link"].firstMatch.tap()
        let said = app.staticTexts["Link copied"].firstMatch.waitForExistence(timeout: 1.9)
        shot("copied-" + place)
        XCTAssertTrue(said, "\(place): Link copied")
        XCTAssertTrue(app.buttons["Email"].firstMatch.exists, "\(place): the panel stays")
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: 12, dy: 90)).tap()
        XCTAssertTrue(app.buttons["More options"].firstMatch.waitForNonExistence(timeout: 5), "\(place): a tap outside closes the panel")
        app.buttons["Menu"].firstMatch.tap()
        let field = app.textFields["Search"].firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 8))
        field.tap()
        sleep(1)
        field.press(forDuration: 1.2)
        let paste = app.descendants(matching: .any).matching(NSPredicate(format: "label == 'Paste'")).firstMatch
        if paste.waitForExistence(timeout: 4) { paste.tap() }
        sleep(1)
        say("\(place) pasted \(field.value as? String ?? "nothing")")
        XCTAssertEqual(field.value as? String, essay, "\(place): the article's address was copied")
        app.buttons.matching(NSPredicate(format: "label == 'Close'")).allElementsBoundByIndex.first { $0.isHittable }?.tap()
        XCTAssertTrue(field.waitForNonExistence(timeout: 8))
        sleep(1)
    }

    private func systemSheet(_ place: String) {
        let start = Date()
        while !sheetShown, Date().timeIntervalSince(start) < 40 { usleep(300_000) }
        sleep(2)
        shot("system-" + place)
        XCTAssertTrue(sheetShown, "\(place): the system's sheet")
    }

    /// Each of the five outside choices leads to the address the website's own panel has. Offline tests open nothing
    /// outside the app; the address is read from the trace.
    func testEachChoiceLeadsWhereTheSiteDoes() {
        open()
        let link = "did-ai-write-this/a-likely-story.html"
        for (row, wanted) in [("Email", "mailto:?subject=A%20Likely%20Story&body=Two%20passages,%20and%20an%20AI%20model%20wrote%20one%20of%20them."),
                              ("WhatsApp", "https://wa.me/?text=A%20Likely%20Story%20https://artificial-minds.org/" + link),
                              ("LinkedIn", "https://www.linkedin.com/sharing/share-offsite/?url=https://artificial-minds.org/" + link),
                              ("X", "https://x.com/intent/tweet?text=A%20Likely%20Story&url=https://artificial-minds.org/" + link),
                              ("Bluesky", "https://bsky.app/intent/compose?text=A%20Likely%20Story%20https://artificial-minds.org/" + link)] {
            let r = app.buttons[row].firstMatch
            if !r.exists { app.buttons["Share"].firstMatch.tap() }
            XCTAssertTrue(r.waitForExistence(timeout: 5), row)
            r.tap()
            sleep(1)
            let line = app.staticTexts["reader-trace-tail"].firstMatch.label.components(separatedBy: "\n").last { $0.contains("share opens") } ?? ""
            say("\(row): \(line)")
            XCTAssertTrue(line.contains(wanted) && line.hasSuffix(link), "\(row): \(line)")
        }
    }
}
