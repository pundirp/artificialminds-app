import XCTest

/// The owner on build 11, 22 December 2026: the About page moves up and down a little when it opens. Each page is opened
/// and left alone for six seconds while the app reads, on every frame, all that could move it (App/Reader/SteadyWatch).
/// After its first paint nothing of the page may move by more than half a point. Offline: the pages are the app's own.
/// Lines starting "STEADY|" carry the numbers: [least, greatest, changes, [ms, value, ...]], or one value that held.
final class SteadyPageTests: XCTestCase {
    private var app: XCUIApplication!
    private let site = "https://artificial-minds.org/"
    private let about = "about/about.html"
    private let essay = "did-ai-write-this/a-likely-story.html"
    private let experiment = "can-artificial-minds-feel/c05-grammar-trap.html"

    override func setUp() {
        continueAfterFailure = true
        XCUIDevice.shared.orientation = .portrait
    }

    private func launch(_ path: String? = nil, _ extra: [String] = [], probe: String? = nil) {
        app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-uiTestingOffline", "-uiTestingFreshFolder", "-uiTestingForgetPlace",
                               "-latestLastVisit", "", "-introDismissed", "YES", "-textStep", "1"] + extra
        if let path { app.launchArguments += ["-uiTestingLateAddress", site + path] }
        app.launchEnvironment["AM_STEADY"] = "6"
        if let probe { app.launchEnvironment["AM_PROBE"] = probe }
        app.launch()
    }

    /// The last measurement read: a second page of the same launch has one of its own.
    private var seen = ""
    /// The newest lines of the open page's trace.
    private func tail() -> String? {
        let t = app.staticTexts.matching(NSPredicate(format: "identifier ENDSWITH '-tail'")).firstMatch
        return t.exists ? t.label : nil
    }

    /// The numbers of the page now open, waited for.
    private func numbers(_ name: String) -> [String: Any]? {
        let holds = NSPredicate { [self] _, _ in
            tail()?.components(separatedBy: "\n").last { $0.contains("STEADY {") }.map { $0 != seen } ?? false
        }
        guard XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: holds, object: nil)], timeout: 70) == .completed, let label = tail(),
              let line = label.components(separatedBy: "\n").last(where: { $0.contains("STEADY {") }),
              let at = line.range(of: "STEADY "),
              let r = (try? JSONSerialization.jsonObject(with: Data(line[at.upperBound...].utf8))) as? [String: Any] else {
            XCTFail("\(name): no measurement")
            return nil
        }
        seen = line
        print("STEADY|\(name) window \(app.windows.firstMatch.frame.size) \(line[at.upperBound...])")
        return r
    }

    /// How far one value travelled after the first paint, in points.
    private func travel(_ r: [String: Any], _ key: String) -> Double? {
        guard let v = (r["after"] as? [String: Any])?[key] as? [Any], let low = v.first as? Double else { return nil }
        return v.count > 1 ? (v[1] as? Double ?? .infinity) - low : 0
    }

    private func isStill(_ name: String, after offset: Double = -1) {
        guard let r = numbers(name) else { return }
        XCTAssertGreaterThan(((r["after"] as? [String: Any])?["offset"] as? [Any])?.first as? Double ?? -2, offset, "\(name): where it stands")
        XCTAssertGreaterThan(r["frames"] as? Int ?? 0, 120, "\(name): enough frames were read")
        for key in ["offset", "drawn", "webTop", "page.scrollY", "page.head", "page.text"] {
            guard let t = travel(r, key) else {
                if key.hasPrefix("page.") && !name.hasPrefix("about") { continue }
                XCTFail("\(name): no \(key)")
                continue
            }
            XCTAssertLessThanOrEqual(t, 0.5, "\(name): \(key) moved by \(t) points with nobody touching the page")
        }
    }

    /// The part of the screen below the bar, without the status bar's clock.
    private func screen() -> UIImage? {
        guard let c = app.screenshot().image.cgImage else { return nil }
        return c.cropping(to: CGRect(x: 0, y: CGFloat(c.height) * 0.2, width: CGFloat(c.width) * 0.95, height: CGFloat(c.height) * 0.7)).map { UIImage(cgImage: $0) }
    }

    /// The globe on the screen turns: two pictures of a page that stands still differ.
    private func globeTurns(_ name: String) {
        let globe = app.webViews.images.matching(NSPredicate(format: "label BEGINSWITH 'A globe with its mountains'")).firstMatch
        for _ in 0..<4 where !globe.exists || globe.frame.maxY > app.frame.height * 0.88 { app.webViews.firstMatch.swipeUp(velocity: .slow) }
        sleep(2)
        let one = screen()?.pngData()
        usleep(1_500_000)
        XCTAssertTrue(one != nil && one != screen()?.pngData(), "\(name): the globe turns")
    }

    /// A finger still scrolls the page, and it stays where the finger left it.
    private func fingerScrolls(_ words: XCUIElement, _ name: String) {
        let before = words.frame.minY
        let a = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.7))
        a.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.45)),
                withVelocity: .slow, thenHoldForDuration: 0.2)
        sleep(1)
        let after = words.frame.minY
        sleep(2)
        print("STEADY|\(name) finger: from \(before) to \(after), then \(words.frame.minY)")
        XCTAssertLessThan(after, before - 60, "\(name): the page follows a finger")
        XCTAssertEqual(words.frame.minY, after, accuracy: 0.5, "\(name): and stays there")
    }

    func testAboutIsStillFromAColdStart() {
        launch(about)
        isStill("about cold")
        fingerScrolls(app.webViews.staticTexts["About me"].firstMatch, "about cold")
        globeTurns("about cold")
    }

    func testAboutIsStillFromTheMenu() {
        launch()
        let menu = app.buttons["Menu"].firstMatch
        XCTAssertTrue(menu.waitForExistence(timeout: 60))
        sleep(3)
        menu.tap()
        let row = app.buttons["About Artificial Minds"].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        for _ in 0..<10 where !row.isHittable { app.swipeUp() }
        row.tap()
        isStill("about menu")
    }

    func testOtherPagesAreStill() {
        launch(essay)
        isStill("essay")
        fingerScrolls(app.webViews.staticTexts["A Likely Story"].firstMatch, "essay")
        app.terminate()
        launch(experiment)
        isStill("experiment")
    }

    /// Still Point is the app's own screen, with no web page: its first words are watched from outside.
    func testStillPointIsStill() {
        launch()
        let inBar = app.tabBars.buttons["Gallery"].firstMatch
        (inBar.waitForExistence(timeout: 60) ? inBar : app.buttons["Gallery"].firstMatch).tap()
        let words = app.staticTexts["About Still Point"].exists ? app.staticTexts["About Still Point"].firstMatch
            : app.descendants(matching: .any).matching(NSPredicate(format: "label == 'About Still Point'")).firstMatch
        XCTAssertTrue(words.waitForExistence(timeout: 20))
        var tops: [CGFloat] = []
        let end = Date().addingTimeInterval(6)
        while Date() < end { tops.append(words.frame.minY) }
        print("STEADY|still point: \(tops.count) readings, \(tops.min() ?? -1) to \(tops.max() ?? -1), last \(tops.last ?? -1)")
        let settled = tops.dropFirst(tops.count / 4)
        XCTAssertLessThanOrEqual((settled.max() ?? 0) - (settled.min() ?? 0), 0.5)
    }

    /// A kept place: the essay opened again comes back to it and stays still.
    func testAKeptPlaceIsStill() {
        launch(essay)
        XCTAssertNotNil(numbers("essay first"))
        for _ in 0..<2 { fingerScrolls(app.webViews.staticTexts["A Likely Story"].firstMatch, "essay first") }
        app.buttons["Back"].firstMatch.tap()
        let inBar = app.tabBars.buttons["Latest"].firstMatch
        (inBar.waitForExistence(timeout: 15) ? inBar : app.buttons["Latest"].firstMatch).tap()
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS 'A Likely Story'")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        for _ in 0..<12 where !row.isHittable { app.swipeUp(velocity: .slow) }
        row.tap()
        isStill("essay kept place", after: 100)
    }

    /// A jump from Contents lands drawn, and the page then stands still.
    func testAJumpLandsAndStays() {
        launch("feeding-an-ai-agent-the-facts/your-order-is-on-the-truck.html")
        XCTAssertNotNil(numbers("truck"))
        let row = app.buttons["The final reply"].firstMatch
        if !row.exists { app.buttons["Contents"].firstMatch.tap() }
        XCTAssertTrue(row.waitForExistence(timeout: 8))
        let head = app.webViews.staticTexts["The final reply"].firstMatch
        for _ in 0..<8 where !row.isHittable { app.scrollViews["contents-list"].swipeUp(velocity: .slow) }
        row.tap()
        var tops: [CGFloat] = []
        let end = Date().addingTimeInterval(3)
        while Date() < end { tops.append(head.exists ? head.frame.minY : -1) }
        let last = tops.last ?? -1
        let landed = tops.drop { abs($0 - last) > 1.5 }
        print("STEADY|jump: \(tops.count) readings, last \(last), after landing \(landed.count) from \(landed.min() ?? -1) to \(landed.max() ?? -1)")
        XCTAssertGreaterThan(landed.count, 10)
        XCTAssertLessThanOrEqual((landed.max() ?? 0) - (landed.min() ?? 0), 0.5, "the page stands still after the jump")
        XCTAssertTrue(last > 0 && last < app.frame.height / 2, "the chapter is at the top")
        let a = XCTAttachment(screenshot: app.screenshot()); a.name = "steady-jump"; a.lifetime = .keepAlways; add(a)
        XCTAssertGreaterThan(screen()?.pngData()?.count ?? 0, 60_000, "words are drawn, not white paper")
    }

    /// The app before the fix, on demand: the measure sees its pushes.
    func testTheOldPushesAreSeen() {
        launch(about, ["-uiTestingOld", "NUDGE"])
        guard let r = numbers("about old") else { return }
        XCTAssertGreaterThanOrEqual(travel(r, "offset") ?? 0, 0.9)
    }

    /// A page with nothing drawn on the screen still gets the push that makes WebKit draw.
    func testABlankPageIsStillPushed() {
        launch(about, probe: "document.body.style.visibility = 'hidden'; ''")
        guard let r = numbers("about blank") else { return }
        XCTAssertGreaterThanOrEqual(travel(r, "offset") ?? 0, 0.9, "a blank page is asked to draw")
    }
}
