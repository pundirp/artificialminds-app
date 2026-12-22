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

    /// The numbers of the page now open, waited for.
    private func numbers(_ name: String) -> [String: Any]? {
        let trace = app.staticTexts.matching(NSPredicate(format: "identifier ENDSWITH '-tail' AND label CONTAINS 'STEADY {'")).firstMatch
        guard trace.waitForExistence(timeout: 70),
              let line = trace.label.components(separatedBy: "\n").last(where: { $0.contains("STEADY {") }),
              let at = line.range(of: "STEADY "),
              let r = (try? JSONSerialization.jsonObject(with: Data(line[at.upperBound...].utf8))) as? [String: Any] else {
            XCTFail("\(name): no measurement")
            return nil
        }
        print("STEADY|\(name) window \(app.windows.firstMatch.frame.size) \(line[at.upperBound...])")
        return r
    }

    /// How far one value travelled after the first paint, in points.
    private func travel(_ r: [String: Any], _ key: String) -> Double? {
        guard let v = (r["after"] as? [String: Any])?[key] as? [Any], let low = v.first as? Double else { return nil }
        return v.count > 1 ? (v[1] as? Double ?? .infinity) - low : 0
    }

    private func isStill(_ name: String) {
        guard let r = numbers(name) else { return }
        XCTAssertGreaterThan(r["frames"] as? Int ?? 0, 120, "\(name): enough frames were read")
        for key in ["offset", "drawn", "webTop", "page.scrollY", "page.head", "page.text"] {
            guard let t = travel(r, key) else {
                if key.hasPrefix("page.") && !name.hasPrefix("about") { continue }
                XCTFail("\(name): no \(key)")
                continue
            }
            XCTAssertLessThanOrEqual(t, 0.5, "\(name): \(key) moved by \(t) points with nobody touching the page")
        }
        if name.hasPrefix("about") { XCTAssertGreaterThan(r["globe"] as? Int ?? 0, 30, "\(name): the globe turns") }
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

    /// The same app without the app's own one-point pushes: what is left moves by itself.
    func testAboutWithoutThePushes() {
        launch(about, ["-uiTestingForce", "NONUDGE"])
        isStill("about nopush")
    }
}
