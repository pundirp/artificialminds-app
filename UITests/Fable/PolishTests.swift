import XCTest

/// The faults an independent check found in build 17, as a finger meets them: the swipe back from the page's margin, the
/// reading place under a picture, the caption on a short phone, and what a pressed or opening picture looks like (the
/// last two are read from films, Testing/viewer-film). Lines starting "PO|" carry what was measured.
@MainActor
final class PolishTests: XCTestCase {
    private var app: XCUIApplication!
    private var isPad: Bool { UIDevice.current.userInterfaceIdiom == .pad }
    private let site = "https://artificial-minds.org/"
    private let attention = "A-Salon-of-Witnesses/how-attention-works-in-a-transformer.html"
    private let law = "artificial-minds-and-the-law/artificial-minds-and-the-law.html"
    private let light = "can-artificial-minds-feel/c08-where-light-begins.html"

    override func setUp() async throws {
        continueAfterFailure = true
        XCUIDevice.shared.orientation = .portrait
    }

    // MARK: Helpers

    private var window: CGRect { app.windows.firstMatch.frame }
    private func say(_ s: String) { print("PO|\(isPad ? "ipad" : "phone") \(s)") }
    private func any(_ id: String) -> XCUIElement { app.descendants(matching: .any).matching(identifier: id).firstMatch }
    private func shot(_ name: String) {
        let a = XCTAttachment(screenshot: app.screenshot())
        a.name = "polish-\(isPad ? "ipad" : "phone")-\(name)"
        a.lifetime = .keepAlways
        add(a)
    }

    private static let probe = """
    JSON.stringify({ y: Math.round(scrollY), left: [].slice.call(document.querySelectorAll('div.scroll')).map(function (e) { return Math.round(e.scrollLeft); }),
      first: (function (e) { if (!e) return [0, 0]; var r = e.getBoundingClientRect(); return [Math.round(r.top), Math.round(r.height)]; })(document.querySelector('div.scroll')),
      river: (function (e) { if (!e) return [0, 0]; var r = e.getBoundingClientRect(); return [Math.round(r.top), Math.round(r.height)]; })(document.querySelector('img[alt*="river that flows"]')) })
    """

    private func launch(_ path: String?, forget: Bool = true) {
        app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-uiTestingOffline", "-latestLastVisit", "", "-introDismissed", "YES", "-textStep", "1"]
            + (forget ? ["-uiTestingFreshFolder", "-uiTestingForgetPlace"] : []) + (path.map { ["-uiTestingLateAddress", site + $0] } ?? [])
        app.launchEnvironment["AM_PROBE"] = Self.probe
        app.launch()
        guard path != nil else { XCTAssertTrue(any("band-1").waitForExistence(timeout: 60)); sleep(1); return }
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "identifier ENDSWITH '-trace' AND label CONTAINS 'cover lifted'"))
            .firstMatch.waitForExistence(timeout: 60), "the page is shown")
        sleep(3)
        if app.scrollViews["contents-list"].firstMatch.exists { app.buttons["Contents"].firstMatch.tap(); sleep(2) }
    }

    /// The page's own numbers, once they have stopped changing.
    private func page() -> [String: Any] {
        var last = ""
        for _ in 0..<30 {
            usleep(700_000)
            let tail = app.staticTexts.matching(NSPredicate(format: "identifier ENDSWITH '-trace-tail'")).firstMatch
            let line = (tail.exists ? tail.label : "").components(separatedBy: "\n").last { $0.contains("PROBE {") } ?? ""
            if !line.isEmpty && line == last { break }
            last = line
        }
        guard let at = last.range(of: "PROBE ") else { return [:] }
        return ((try? JSONSerialization.jsonObject(with: Data(last[at.upperBound...].utf8))) as? [String: Any]) ?? [:]
    }
    private func y() -> Int { (page()["y"] as? NSNumber)?.intValue ?? -1 }
    private func box(_ key: String) -> (top: CGFloat, height: CGFloat) {
        let b = (page()[key] as? [NSNumber] ?? []).map { CGFloat($0.doubleValue) }
        return b.count == 2 ? (b[0], b[1]) : (0, 0)
    }

    private func at(_ x: CGFloat, _ y: CGFloat) -> XCUICoordinate {
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: x, dy: y))
    }
    private func finger(from a: CGPoint, to b: CGPoint, hold: Double = 0.25) {
        at(a.x, a.y).press(forDuration: 0.05, thenDragTo: at(b.x, b.y), withVelocity: .default, thenHoldForDuration: hold)
        usleep(900_000)
    }
    private func swipe(from x: CGFloat, y: CGFloat? = nil) {
        let y = y ?? window.height * 0.55
        at(x, y).press(forDuration: 0.05, thenDragTo: at(window.width * 0.7, y))
        sleep(2)
    }
    private var logo: XCUIElement { app.buttons["reader-home"].firstMatch }

    /// Scrolls until the top of the box the page reports under `key` stands `at` points under the screen's top.
    private func bring(_ key: String, to top: CGFloat) {
        for _ in 0..<40 {
            let gap = box(key).top - top
            if abs(gap) < 14 { return }
            let by = max(-window.height * 0.5, min(window.height * 0.5, gap))
            finger(from: CGPoint(x: window.width * 0.6, y: gap > 0 ? window.height * 0.8 : window.height * 0.3),
                   to: CGPoint(x: window.width * 0.6, y: (gap > 0 ? window.height * 0.8 : window.height * 0.3) - by - (by > 0 ? 8 : -8)))
        }
    }

    // MARK: The way back

    /// A finger that lands 5, 16, 22 or 28 points in goes back; from 44 points nothing happens.
    func testSwipeBackFromTheMargin() {
        launch(nil)
        for x in [44, 28, 22, 16, 5] as [CGFloat] {
            // An iPad shows the gallery's card until the reader chooses another.
            if isPad || !any("open-card-read").exists { any("band-2").tap(); sleep(2) }
            any("open-card-read").tap()
            XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "identifier == 'reader-trace' AND label CONTAINS 'cover lifted'"))
                .firstMatch.waitForExistence(timeout: 40))
            sleep(1)
            swipe(from: x)
            say("swipe from \(Int(x)): " + (logo.exists ? "stays" : "back"))
            XCTAssertEqual(logo.exists, x > 30, "a swipe from \(Int(x))")
            if logo.exists { logo.tap(); sleep(2) }
        }
    }

    /// The strip takes nothing from the page: a scroll up or down that begins in it scrolls, and a drag to the left or a
    /// short drag to the right leaves the article open.
    func testTheStripLeavesThePageItsTouches() {
        launch(law)
        for x in [8, 24] as [CGFloat] {
            let was = y()
            finger(from: CGPoint(x: x, y: window.height * 0.75), to: CGPoint(x: x, y: window.height * 0.35))
            let now = y()
            say("a scroll from \(Int(x)): \(was) to \(now)")
            XCTAssertGreaterThan(now - was, 150, "a scroll that begins \(Int(x)) points in")
        }
        finger(from: CGPoint(x: 24, y: window.height * 0.5), to: CGPoint(x: 70, y: window.height * 0.5))
        XCTAssertTrue(logo.exists, "a short drag")
        finger(from: CGPoint(x: 24, y: window.height * 0.4), to: CGPoint(x: 100, y: window.height * 0.7))
        XCTAssertTrue(logo.exists, "a drag that goes down more than across")
    }

    /// A wide drawing scrolled to the right comes back under a finger that lands 24 points in; at its start the same drag
    /// goes back, since the drawing has nowhere to go.
    func testWideFigureKeepsItsDrag() throws {
        launch(attention + "#stack")
        try XCTSkipIf(isPad, "the drawing fits on an iPad")
        bring("first", to: window.height * 0.35)
        let f = box("first")
        let mid = f.top + min(f.height, 180) * 0.5
        say("the drawing \(f), the finger at \(mid)")
        finger(from: CGPoint(x: window.width * 0.8, y: mid), to: CGPoint(x: window.width * 0.3, y: mid))
        let away = (page()["left"] as? [NSNumber])?.first?.intValue ?? -1
        XCTAssertGreaterThan(away, 60, "the drawing scrolls")
        shot("figure-away")
        finger(from: CGPoint(x: 24, y: mid), to: CGPoint(x: 120, y: mid))
        let back = (page()["left"] as? [NSNumber])?.first?.intValue ?? -1
        say("the drawing scrolled \(away), after the drag from 24 points \(back)")
        XCTAssertTrue(logo.exists, "the article stays")
        XCTAssertLessThan(back, away - 40, "the drag moved the drawing")
        for _ in 0..<4 where logo.exists && ((page()["left"] as? [NSNumber])?.first?.intValue ?? 0) > 0 {
            finger(from: CGPoint(x: window.width * 0.4, y: mid), to: CGPoint(x: window.width * 0.9, y: mid))
        }
        swipe(from: 24, y: mid)
        XCTAssertFalse(logo.exists, "at its start the same drag goes back")
    }

    /// The same swipe closes an experiment, and the column of "Where the Light Begins" keeps its own drags.
    func testSwipeBackFromAnExperiment() {
        launch(light)
        let column = app.webViews.staticTexts["Dog"].firstMatch
        for _ in 0..<12 where !(column.exists && column.frame.maxY < window.height * 0.6 && column.frame.minY > 100) {
            finger(from: CGPoint(x: 8, y: window.height * 0.75), to: CGPoint(x: 8, y: window.height * 0.75 - 110))
        }
        shot("experiment-column")
        // On the narrowest phones the column begins 26 points in; on wider ones it stands clear of the strip.
        if window.width < 380 {
            say("the word Dog at \(column.frame)")
            swipe(from: 29, y: column.frame.midY)
            XCTAssertTrue(logo.exists, "a drag on the column stays on the column")
        }
        for (k, x) in ([22, 5] as [CGFloat]).enumerated() {
            if k > 0 { launch(light) }
            swipe(from: x, y: window.height * 0.3)
            say("experiment, swipe from \(Int(x)): " + (logo.exists ? "stays" : "back"))
            XCTAssertFalse(logo.exists, "a swipe from \(Int(x)) closes the experiment")
        }
    }

    // MARK: The place

    /// The article comes back with the picture where it was, by the logo and Continue Reading's card, at three depths.
    func testPlaceUnderAPicture() {
        launch(law)
        for top in [70, 0, -60] as [CGFloat] {
            bring("river", to: top)
            app.readerBarBack()      // it moves the page a little, so the place is measured after
            sleep(1)
            let was = box("river"), y0 = y()
            shot("river-\(Int(top))-before")
            logo.tap()
            sleep(3)
            any("band-3").tap(); sleep(2)
            any("open-card-read").tap()
            XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "identifier == 'reader-trace' AND label CONTAINS 'cover lifted'"))
                .firstMatch.waitForExistence(timeout: 40))
            sleep(3)
            if app.scrollViews["contents-list"].firstMatch.exists { app.buttons["Contents"].firstMatch.tap(); sleep(2) }
            let now = box("river"), y1 = y()
            shot("river-\(Int(top))-after")
            say("picture at \(was.top) then \(now.top), page at \(y0) then \(y1)")
            XCTAssertEqual(now.top, was.top, accuracy: 8, "the picture is where it was")
        }
    }

    // MARK: The caption

    /// The whole caption stands over the advance row as soon as it opens, under wide, square and tall pictures; the "i"
    /// closes it and the page is as before.
    #if AM_ISOLATED_REGRESSION
    func testWholeCaptionOverTheRow() throws {
        throw XCTSkip("Isolated simulator excludes system handoffs. Retest separately.")
    }
    #else
    func testWholeCaptionOverTheRow() {
        for id in ["a-few-carry-the-load", "warm-room", "empty-all-three", "it-will-not-be-filled", "it-has-not-broken-the-surface",
                   "it-sinks-in", "what-the-mirror-sees-when-you-leave", "the-stones-go-under-at-a-hands-depth", "the-bay-was-once-a-tree"] {
            app = XCUIApplication()
            app.launchArguments = ["-uiTesting", "-uiTestingOffline", "-uiTestingForgetPlace", "-latestLastVisit", "", "-introDismissed", "YES"]
            app.open(URL(string: site + "stillpoint/collection.html#" + id)!)
            XCTAssertTrue(any("viewer-close").waitForExistence(timeout: 40)); sleep(2)
            let picture = any("viewer-picture-" + id), before = picture.frame, titleBefore = any("viewer-title").frame
            let row = app.buttons.matching(NSPredicate(format: "label MATCHES '(Previous|Next) picture, .*'")).firstMatch.frame.minY - 12
            any("viewer-about").tap(); sleep(2)
            let note = any("viewer-note").frame, title = any("viewer-title").frame
            shot("caption-" + id)
            say("\(id): picture \(before) then \(picture.frame), title \(title), note \(note), row \(row)")
            // XCUITest can go on giving the words' first frames after they have moved; the picture's is the true one then.
            let stale = title.minY == titleBefore.minY ? before.minY - picture.frame.minY : 0
            XCTAssertLessThanOrEqual(note.maxY - stale, row + 0.5, "\(id): the last line stands over the row")
            XCTAssertGreaterThanOrEqual(title.minY - stale + 0.5, picture.frame.maxY - 1, id)
            any("viewer-about").tap(); sleep(2)
            XCTAssertEqual(picture.frame.minY, before.minY, accuracy: 1, "\(id): the page goes back")
            app.terminate()
        }
    }
    #endif
}
