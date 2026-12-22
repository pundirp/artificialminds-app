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
        app.buttons["Menu"].firstMatch.tap()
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

    /// Hunt app-review-1: nothing kept (a fresh folder, so only the bundle's seed is in the store) and no connection.
    /// Latest's rows for essays the app carries in Pages/ must not be set back: each opens in the reader, with no
    /// "This needs a connection." The seed holds only the newest essay, so these three come from the bundle alone.
    func test5LatestOpensBundledEssaysWithNothingKept() {
        app.launchArguments += ["-uiTestingOffline", "-uiTestingFreshFolder", "-latestLastVisit", ""]
        app.launch()
        XCTAssertTrue(tab("Home").waitForExistence(timeout: 30))
        var results: [String] = []
        for title in ["Same Camera, New Lens", "Folding a Protein", "A Likely Story"] {
            tab("Latest").tap(); sleep(2)
            let row = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", title)).firstMatch
            for _ in 0..<8 where !(row.exists && row.isHittable) { app.swipeUp(velocity: .slow) }
            guard row.exists else { XCTFail("no Latest row for \(title)"); results.append("\(title): no row"); continue }
            row.tap()
            let alert = app.alerts["This needs a connection."]
            let setBack = alert.waitForExistence(timeout: 3)
            XCTAssertFalse(setBack, "\(title) is in the app: it is not set back offline")
            if setBack { alert.buttons.firstMatch.tap(); results.append("\(title): set back"); continue }
            let shown = app.staticTexts.matching(NSPredicate(format: "identifier == 'reader-trace' AND label CONTAINS 'state: shown'")).firstMatch
            let opened = shown.waitForExistence(timeout: 30)
            XCTAssertTrue(opened, "\(title) opens with nothing kept and no connection")
            results.append("\(title): \(opened ? "opened" : "did not open")")
            shot("19-bundled-offline-\(results.count)")
            let back = app.buttons["Back"].firstMatch
            if back.waitForExistence(timeout: 5) { back.tap() }
            sleep(2)
        }
        print("LATEST-OFFLINE " + results.joined(separator: "; "))
        let t = XCTAttachment(string: results.joined(separator: "\n"))
        t.name = "\(device)-19-latest-offline"; t.lifetime = .keepAlways; add(t)
    }

    func test3FirstLaunchWithNoConnection() {
        app.launchArguments += ["-uiTestingOffline", "-uiTestingFirstLaunch"]
        app.launch()
        XCTAssertTrue(app.staticTexts["The first visit needs a connection."].waitForExistence(timeout: 20))
        shot("10-first-launch-offline")
    }
}
