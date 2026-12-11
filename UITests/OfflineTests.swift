import XCTest

/// Offline for real (sitting 4): keep everything with a connection, then launch with every request failing
/// (`-uiTestingOffline`, the app's loader refuses the network) and open Home, Latest, an essay with its pictures,
/// the gallery and search from the store alone. Then a first launch with nothing kept and nothing bundled.
/// XCTest runs these in name order, so the keeping comes first.
final class OfflineTests: XCTestCase {
    var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = true
        app = XCUIApplication()
        app.launchArguments += ["-uiTesting"]
    }

    private var device: String {
        if let d = ProcessInfo.processInfo.environment["AM_DEVICE"], !d.isEmpty { return d }
        return UIDevice.current.userInterfaceIdiom == .pad ? "ipad" : "iphone"
    }

    private func shot(_ name: String) {
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = "\(device)-\(name)"
        a.lifetime = .keepAlways
        add(a)
    }

    private func tab(_ name: String) -> XCUIElement {
        let inBar = app.tabBars.buttons[name]
        return inBar.exists ? inBar.firstMatch : app.buttons[name].firstMatch
    }

    func test1KeepEverything() {
        app.launch()
        XCTAssertTrue(tab("Home").waitForExistence(timeout: 30))
        app.buttons["Settings"].firstMatch.tap()
        let keep = app.buttons["Keep"]
        XCTAssertTrue(keep.firstMatch.waitForExistence(timeout: 10))
        // Both rows: all essays and experiments, and the gallery's pictures.
        while keep.firstMatch.exists && keep.firstMatch.isHittable { keep.firstMatch.tap(); sleep(1) }
        // Wait until keeping ends: the progress line has gone for 10 seconds (at most 6 minutes).
        let progress = app.staticTexts["keep-progress"]
        var quiet = 0
        for _ in 0..<360 {
            quiet = progress.exists ? 0 : quiet + 1
            if quiet >= 10 { break }
            sleep(1)
        }
        shot("09-settings-kept")
        let size = app.staticTexts["kept-size"]
        let note = XCTAttachment(string: size.exists ? size.label : "no size line")
        note.name = "\(device)-09-kept-size"; note.lifetime = .keepAlways; add(note)
    }

    func test2EverythingOpensWithNoConnection() {
        app.launchArguments += ["-uiTestingOffline"]
        app.launch()
        XCTAssertTrue(tab("Home").waitForExistence(timeout: 30))
        sleep(4)
        shot("10-offline-home")
        tab("Latest").tap(); sleep(3)
        shot("10-offline-latest")
        tab("Gallery").tap(); sleep(5)
        shot("10-offline-gallery")
        tab("Latest").tap()
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Artificial Minds and the Law")).firstMatch
        if row.waitForExistence(timeout: 10) {
            row.tap()
            let shown = app.staticTexts.matching(NSPredicate(format: "identifier == 'reader-trace' AND label CONTAINS 'state: shown'")).firstMatch
            XCTAssertTrue(shown.waitForExistence(timeout: 30), "the kept essay opens with no connection")
            sleep(3)
            shot("10-offline-reader")
            let trace = app.staticTexts["reader-trace"].firstMatch
            let t = XCTAttachment(string: trace.exists ? trace.label : "no trace")
            t.name = "\(device)-10-offline-reader-trace"; t.lifetime = .keepAlways; add(t)
            app.buttons["Back"].firstMatch.tap(); sleep(1)
        }
        app.buttons["Search"].firstMatch.tap()
        app.textFields["search-field"].tap()
        app.textFields["search-field"].typeText("thermostat")
        sleep(1)
        shot("10-offline-search")
        XCTAssertTrue(app.staticTexts["1 result"].waitForExistence(timeout: 5))
    }

    /// A first launch of the app as shipped, in an empty folder, with no connection: the bundled files (Home's
    /// pictures, the gallery's small copies, the newest essay) show (App Review audit, item 6).
    func test4FirstLaunchOfflineWithTheBundle() {
        app.launchArguments += ["-uiTestingOffline", "-uiTestingFreshFolder"]
        app.launch()
        XCTAssertTrue(tab("Home").waitForExistence(timeout: 30))
        sleep(5)
        shot("18-fresh-offline-home")
        tab("Gallery").tap(); sleep(5)
        shot("18-fresh-offline-gallery")
        tab("Latest").tap()
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Artificial Minds and the Law")).firstMatch
        if row.waitForExistence(timeout: 10) {
            row.tap()
            let shown = app.staticTexts.matching(NSPredicate(format: "identifier == 'reader-trace' AND label CONTAINS 'state: shown'")).firstMatch
            XCTAssertTrue(shown.waitForExistence(timeout: 30), "the bundled essay opens on a first launch with no connection")
            sleep(2)
            shot("18-fresh-offline-reader")
        }
    }

    func test3FirstLaunchWithNoConnection() {
        app.launchArguments += ["-uiTestingOffline", "-uiTestingFirstLaunch"]
        app.launch()
        XCTAssertTrue(app.staticTexts["The first visit needs a connection."].waitForExistence(timeout: 20))
        shot("10-first-launch-offline")
    }
}
