import XCTest

/// The app beside the website (the owner, 23 December 2026: "We need to mimic the website and not invent new things"):
/// the share panel from every share button, its card in Contents, Continue reading at an article's end and on Home, and
/// Settings without the row he took out. Each by finger, offline, from the pages in the app's bundle. Lines that begin
/// "MS|" carry the numbers.
@MainActor
final class MatchSiteTests: XCTestCase {
    private var app: XCUIApplication!
    private var isPad: Bool { UIDevice.current.userInterfaceIdiom == .pad }
    private var W: CGRect { app.windows.firstMatch.frame }
    private let site = "https://artificial-minds.org/"
    private let feel = "can-artificial-minds-feel/can-artificial-minds-feel.html"
    private let likely = "did-ai-write-this/a-likely-story.html"
    private let mirror = "can-artificial-minds-feel/c01-mirror-search.html"
    private let rows = ["Copy link", "Email", "WhatsApp", "LinkedIn", "X", "Bluesky", "More options"]

    override func setUp() async throws {
        continueAfterFailure = true
        XCUIDevice.shared.orientation = .portrait
    }

    private func say(_ s: String) { print("MS|\(isPad ? "ipad" : "phone")|\(s)") }
    private func shot(_ label: String) {
        let a = XCTAttachment(screenshot: app.screenshot())
        a.name = "h8-\(isPad ? "ipad" : "se")-\(label)"
        a.lifetime = .keepAlways
        add(a)
    }
    private func any(_ id: String) -> XCUIElement { app.descendants(matching: .any).matching(identifier: id).firstMatch }
    private func tab(_ name: String) -> XCUIElement {
        let inBar = app.tabBars.buttons[name]
        return inBar.exists ? inBar.firstMatch : app.buttons[name].firstMatch
    }
    private var more: XCUIElement { app.buttons["More options"].firstMatch }

    private static let probe = """
    (function () {
      if (document.readyState !== 'complete') return '';
      function n(s) { return Array.prototype.filter.call(document.querySelectorAll(s), function (e) { return e.getClientRects().length > 0; }).length; }
      var cr = document.querySelector('nav.cr'), h = document.querySelector('h1');
      var pics = cr ? Array.prototype.filter.call(cr.querySelectorAll('img'), function (i) { return i.getClientRects().length && i.complete && !i.naturalWidth; }).length : -1;
      var looks = ['nav.cr .cr-when', '.cr-load', '.sp-endbtn'].map(function (q) {
        var e = document.querySelector(q), c = e && getComputedStyle(e);
        return c ? [c.fontFamily, c.fontSize, c.fontWeight, c.fontVariantCaps, c.letterSpacing, c.color].join('|') : q;
      });
      return JSON.stringify({ oneStyle: looks[0] === looks[1] && looks[1] === looks[2] ? 1 : 0, path: location.pathname, y: Math.round(scrollY), cards: n('nav.cr li'), more: n('.cr-load'), broken: pics, band: n('.am-band'), sitepanel: n('#share-panel'), old: n('#am-ending') });
    })()
    """

    private func open(_ path: String?, _ extra: [String] = []) {
        app = XCUIApplication()
        app.launchEnvironment["AM_PROBE"] = Self.probe
        app.launchArguments = ["-uiTesting", "-uiTestingOffline", "-uiTestingFreshFolder", "-uiTestingForgetPlace", "-latestLastVisit", "",
                               "-introDismissed", "YES", "-textStep", "1"] + extra + (path.map { ["-uiTestingLateAddress", site + $0] } ?? [])
        app.launch()
        guard path != nil else { XCTAssertTrue(any("band-1").waitForExistence(timeout: 60), "Home is up"); sleep(2); return }
        waitShown()
        if app.scrollViews["contents-list"].firstMatch.exists { app.buttons["Contents"].firstMatch.tap(); sleep(2) }
    }

    private func waitShown() {
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "identifier ENDSWITH '-trace' AND label CONTAINS 'cover lifted'"))
            .firstMatch.waitForExistence(timeout: 60), "the page is up")
        sleep(2)
    }

    private func page() -> [String: Any] {
        var last = ""
        for _ in 0..<10 {
            usleep(700_000)
            let tail = app.staticTexts["reader-trace-tail"].firstMatch
            let line = (tail.exists ? tail.label : "").components(separatedBy: "\n").last { $0.contains("PROBE {") } ?? ""
            if !line.isEmpty && line == last { break }
            last = line
        }
        guard let at = last.range(of: "PROBE ") else { return [:] }
        return (try? JSONSerialization.jsonObject(with: Data(last[at.upperBound...].utf8))) as? [String: Any] ?? [:]
    }

    // MARK: 1. The share panel

    /// Seven rows in the website's order, the card over them, and nothing of the panel cut by the screen.
    private func checkPanel(_ what: String, title: String, name: String) {
        guard more.waitForExistence(timeout: 6) else { shot("panel-\(what)"); return XCTFail("\(what): no panel") }
        sleep(1)
        shot("panel-\(what)")
        let all = rows.map { app.buttons[$0].firstMatch }
        for (n, r) in zip(rows, all) { XCTAssertTrue(r.exists && r.isHittable && W.contains(r.frame), "\(what): \(n)") }
        let tops = all.map { $0.exists ? $0.frame.midY : -1 }
        XCTAssertEqual(tops, tops.sorted(), "\(what): the website's order")
        XCTAssertEqual(Set(tops).count, 7)
        XCTAssertTrue(app.staticTexts[title].firstMatch.exists, "\(what): \(title)")
        let card = any("share-card"), panel = any("share-panel")
        guard card.exists else { return XCTFail("\(what): no card") }
        XCTAssertEqual(card.label, name)
        XCTAssertEqual(card.value as? String ?? "", name.hasPrefix("Can Artificial Minds") ? "2" : "", "\(what): the article's number, and no web address")
        XCTAssertLessThan(card.frame.maxY, all[0].frame.minY + 1, "\(what): the card stands over the rows")
        say("\(what): panel \(panel.frame) card \(card.frame) rows \(tops.map { Int($0) }) window \(W)")
        if isPad {
            XCTAssertEqual(panel.frame.width, 456, accuracy: 2, "\(what): the website's width")
        } else {
            XCTAssertEqual(panel.frame.width, W.width, accuracy: 1)
            XCTAssertEqual(panel.frame.maxY, W.maxY, accuracy: 1, "\(what): at the bottom edge")
        }
    }

    private func close(_ what: String, by way: () -> Void) {
        way()
        XCTAssertTrue(more.waitForNonExistence(timeout: 5), "\(what) closes the panel")
        sleep(1)
        XCTAssertTrue(app.readerLogo.exists && app.webViews.count > 0, "\(what) leaves the page")
    }

    private func system(_ what: String) {
        more.tap()
        let sheet = app.descendants(matching: .any).matching(NSPredicate(format: "identifier == 'ActivityListView' OR label == 'Add to Reading List' OR label == 'Reminders'")).firstMatch
        XCTAssertTrue(sheet.waitForExistence(timeout: 40), "\(what): More options is the system's sheet")
        sleep(1)
        shot("system-\(what)")
    }

    func test1PanelFromTheBar() {
        open(feel)
        let share = app.buttons["Share"].firstMatch
        share.tap()
        checkPanel("bar", title: "Share this article", name: "Can Artificial Minds Feel? Search Me.")
        app.buttons["Copy link"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Link copied"].firstMatch.waitForExistence(timeout: 2), "it says so")
        shot("panel-copied")
        close("Close") { app.buttons["share-close"].firstMatch.tap() }
        share.tap()
        XCTAssertTrue(more.waitForExistence(timeout: 5))
        sleep(1)
        close("a tap outside") { app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: 20, dy: isPad ? 700 : 80)).tap() }
        if !isPad {
            share.tap()
            XCTAssertTrue(more.waitForExistence(timeout: 5))
            sleep(1)
            close("a pull down") {
                let a = any("share-heading").coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
                a.press(forDuration: 0.05, thenDragTo: a.withOffset(CGVector(dx: 0, dy: 260)))
            }
        }
        // What was copied, pasted by a finger into the Menu's search field.
        app.buttons["Menu"].firstMatch.tap()
        let field = app.textFields["Search"].firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 8))
        field.tap()
        sleep(1)
        field.press(forDuration: 1.2)
        let paste = app.descendants(matching: .any).matching(NSPredicate(format: "label == 'Paste'")).firstMatch
        if paste.waitForExistence(timeout: 4) { paste.tap() }
        sleep(1)
        XCTAssertEqual(field.value as? String, site + feel, "the article's address was on the pasteboard")
        app.buttons.matching(NSPredicate(format: "label == 'Close'")).allElementsBoundByIndex.first { $0.isHittable }?.tap()
        XCTAssertTrue(field.waitForNonExistence(timeout: 8))
        sleep(1)
        share.tap()
        XCTAssertTrue(more.waitForExistence(timeout: 5))
        system("bar")
    }

    func test1PanelFromAnExperiment() {
        open(mirror)
        app.buttons["Share"].firstMatch.tap()
        checkPanel("experiment", title: "Share this page", name: "The Mirror Search")
        close("Close") { app.buttons["share-close"].firstMatch.tap() }
        app.buttons["Share"].firstMatch.tap()
        XCTAssertTrue(more.waitForExistence(timeout: 5))
        system("experiment")
    }

    func test1PanelFromTheTabs() {
        open(nil)
        for name in ["Home", "Latest"] {
            tab(name).tap()
            sleep(1)
            app.buttons["Share"].firstMatch.tap()
            checkPanel("tab-\(name)", title: "Share this page", name: "Artificial Minds")
            app.buttons["share-close"].firstMatch.tap()
            XCTAssertTrue(more.waitForNonExistence(timeout: 5))
        }
    }

    /// At the largest text the panel is taller than the screen: it scrolls, and its last row and Close are reached.
    func test1PanelAtTheLargestText() {
        open(feel, ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        app.buttons["Share"].firstMatch.tap()
        XCTAssertTrue(any("share-close").waitForExistence(timeout: 6))
        sleep(1)
        shot("panel-largest-text")
        XCTAssertTrue(any("share-close").isHittable)
        for _ in 0..<6 where !(more.exists && more.isHittable && more.frame.maxY <= W.maxY) {
            let a = app.coordinate(withNormalizedOffset: CGVector(dx: isPad ? 0.75 : 0.5, dy: 0.7))
            a.press(forDuration: 0.05, thenDragTo: a.withOffset(CGVector(dx: 0, dy: -250)))
            sleep(1)
        }
        shot("panel-largest-text-foot")
        XCTAssertTrue(more.isHittable && more.frame.maxY <= W.maxY, "the last row is reached")
    }

    // MARK: 2. Contents

    func test2ContentsHasThePanelsCard() {
        open(feel)
        app.buttons["Share"].firstMatch.tap()
        XCTAssertTrue(more.waitForExistence(timeout: 6))
        sleep(1)
        let panel = any("share-card"), size = panel.frame.size, name = panel.label
        app.buttons["share-close"].firstMatch.tap()
        XCTAssertTrue(more.waitForNonExistence(timeout: 5))
        app.buttons["Contents"].firstMatch.tap()
        let card = app.buttons["contents-card"].firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 8))
        sleep(1)
        shot("contents")
        XCTAssertEqual(card.label, name)
        XCTAssertEqual(card.value as? String, "2", "the article's number")
        let label = app.staticTexts["Chapters"].firstMatch
        say("card in the panel \(size), in Contents \(card.frame), first label \(label.frame)")
        XCTAssertEqual(card.frame.height, size.height, accuracy: 1, "the same card")
        XCTAssertEqual(label.frame.minY - card.frame.maxY, 24, accuracy: 2, "24 points over a heading")
        XCTAssertGreaterThan(app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'contents-' AND identifier != 'contents-card'")).count, 5, "the rows")
    }

    // MARK: 3. The end of an article

    private func toContinueReading() -> XCUIElement {
        let head = app.webViews.staticTexts["Continue reading"].firstMatch
        for _ in 0..<60 where !(head.exists && head.isHittable && head.frame.midY < W.height) { app.webViews.firstMatch.swipeUp(velocity: 5000) }
        sleep(2)
        return head
    }

    /// Brings `e` between the bar and the screen's foot with slow drags.
    private func bring(_ e: XCUIElement) {
        for _ in 0..<14 {
            guard e.exists else { return }
            let f = e.frame
            if f.minY > 130 && f.maxY < W.height - 40 { return }
            let up = f.maxY >= W.height - 40
            let a = app.webViews.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: up ? 0.7 : 0.4))
            a.press(forDuration: 0.05, thenDragTo: a.withOffset(CGVector(dx: 0, dy: up ? -180 : 180)), withVelocity: .slow, thenHoldForDuration: 0.25)
            usleep(300_000)
        }
    }

    private func ending(_ path: String, _ tag: String, first: String, leads: String) {
        open(path)
        let head = toContinueReading()
        guard head.exists else { shot("end-\(tag)"); return XCTFail("\(tag): no Continue reading") }
        let card = app.webViews.links.matching(NSPredicate(format: "label BEGINSWITH %@", first)).allElementsBoundByIndex.last ?? app.webViews.links.firstMatch
        bring(head)
        shot("end-\(tag)")
        var p = page()
        say("\(tag) \(p)")
        XCTAssertEqual(p["cards"] as? Int, 4, "\(tag): four cards")
        XCTAssertEqual(p["oneStyle"] as? Int, 1, "\(tag): the dates, Load more and Share this article are set alike")
        for k in ["band", "sitepanel", "old", "broken"] { XCTAssertEqual(p[k] as? Int, 0, "\(tag): \(k)") }
        XCTAssertFalse(app.webViews.staticTexts["Read next"].exists, "\(tag): no row of the app's own")
        let load = app.webViews.buttons["Load more"].firstMatch
        bring(load)
        shot("end-\(tag)-foot")
        let lowest = app.webViews.links.allElementsBoundByIndex.map(\.frame).filter { $0.height > 60 && $0.maxY <= load.frame.midY }.map(\.maxY).max() ?? 0
        say("\(tag) Load more \(load.frame), last card ends at \(lowest)")
        XCTAssertGreaterThanOrEqual(load.frame.height, 44, "\(tag): a finger's size")
        XCTAssertFalse(app.buttons["reader-back"].exists, "\(tag): opened over Home, no arrow")
        load.tap()
        sleep(2)
        p = page()
        XCTAssertEqual(p["cards"] as? Int, 11, "\(tag): every other article")
        XCTAssertEqual(p["broken"] as? Int, 0)
        XCTAssertFalse(load.exists && load.isHittable, "\(tag): Load more has gone")
        shot("end-\(tag)-more")
        bring(card)
        card.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        sleep(5)
        let next = page()
        say("\(tag) card leads to \(next["path"] ?? "nothing")")
        XCTAssertEqual(next["path"] as? String, "/" + leads, "\(tag): the card opens its article in the app")
        XCTAssertEqual(next["band"] as? Int, 0)
        shot("end-\(tag)-opened")
        // The card's article stands over this one: an arrow leads back to it, and there the next step back is Home.
        let arrow = app.buttons["reader-back"].firstMatch
        XCTAssertTrue(arrow.exists && arrow.isHittable, "\(tag): the arrow over the second article")
        arrow.tap()
        sleep(3)
        XCTAssertTrue(app.readerLogo.exists, "\(tag): the first article again")
        XCTAssertFalse(arrow.exists, "\(tag): with no arrow, as the next step back is Home")
        app.webViews.firstMatch.swipeDown(velocity: .slow)      // the page answers anew once it has moved
        XCTAssertEqual(page()["path"] as? String, "/" + path)
        shot("end-\(tag)-back")
    }

    func test3ContinueReadingInTwoArticles() {
        ending(feel, "feel", first: "Artificial Minds and the Law", leads: "artificial-minds-and-the-law/artificial-minds-and-the-law.html")
        app.terminate()
        ending("lora-fine-tuning/same-camera-new-lens.html", "lens", first: "A Talking Machine", leads: "artificial-mind-of-your-own/a-talking-machine-of-your-own.html")
    }

    func test3PanelFromTheEnd() {
        open(feel)
        _ = toContinueReading()
        let end = app.pageShare
        for _ in 0..<8 where !(end.exists && end.isHittable) { app.webViews.firstMatch.swipeUp() }
        sleep(1)
        shot("end-share-line")
        guard end.exists, end.isHittable else { return XCTFail("no Share this article at the end") }
        end.tap()
        checkPanel("end", title: "Share this article", name: "Can Artificial Minds Feel? Search Me.")
        close("Close") { app.buttons["share-close"].firstMatch.tap() }
        end.tap()
        XCTAssertTrue(more.waitForExistence(timeout: 5))
        system("end")
    }

    // MARK: 4 and 5. Home and Settings

    func test4HomeSaysContinueReading() {
        open(nil)
        let strip = app.buttons["continue-reading"].firstMatch
        XCTAssertTrue(strip.waitForExistence(timeout: 8))
        shot("home-next")
        XCTAssertTrue(strip.label.hasPrefix("Continue reading, "), "offering the next: \(strip.label)")
        // One part read: the same words.
        tab("Latest").tap()
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Who Learns Faster'")).firstMatch
        for _ in 0..<12 where !(row.exists && row.isHittable) { app.swipeUp(velocity: .slow) }
        row.tap()
        waitShown()
        for _ in 0..<9 { app.swipeUp(velocity: .slow); sleep(2) }
        app.readerSwipeBack()
        tab("Home").tap()
        sleep(2)
        shot("home-resume")
        XCTAssertEqual(strip.label, "Continue reading, Who Learns Faster, a Toddler or a Chatbot?")
        XCTAssertFalse(app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] 'read next'")).firstMatch.exists)
    }

    func test5SettingsHasNoEssaysRow() {
        open(nil)
        app.buttons["Menu"].firstMatch.tap()
        app.buttons["Settings"].firstMatch.tap()
        let gallery = app.staticTexts["The gallery\u{2019}s pictures"].firstMatch
        for _ in 0..<6 where !(gallery.exists && gallery.isHittable) { app.swipeUp(velocity: .slow) }
        sleep(1)
        shot("settings")
        XCTAssertTrue(gallery.isHittable, "the gallery's row stays")
        XCTAssertTrue(app.buttons["Keep"].firstMatch.exists, "with its button")
        XCTAssertTrue(any("kept-size").exists)
        XCTAssertFalse(app.staticTexts["All essays and experiments"].exists)
        XCTAssertEqual(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Kept on this device'")).count, 0)
    }
}
