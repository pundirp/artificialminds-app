import XCTest

/// Offline for real (sitting 4): keep everything with a connection, then launch with every request failing
/// (`-uiTestingOffline`, the app's loader refuses the network) and open Home, Latest, an essay with its pictures,
/// the gallery and search from the store alone. Then a first launch with nothing kept and nothing bundled.
/// XCTest runs these in name order, so the keeping comes first.
final class OfflineTests: XCTestCase {
    var app: XCUIApplication!

    override func setUp() {
        TestDevice.useMacClicks()   // taps are clicks on the Mac (UITests/TestDevice.swift)
        continueAfterFailure = true
        app = XCUIApplication()
        app.launchArguments += ["-uiTesting"]
    }

    private var device: String { TestDevice.name }

    private func shot(_ name: String) {
        let a = XCTAttachment(screenshot: TestDevice.screenshot(app))
        a.name = "\(device)-\(name)"
        a.lifetime = .keepAlways
        add(a)
    }

    private func tab(_ name: String) -> XCUIElement { TestDevice.tab(name, in: app) }
    private func show(_ name: String) { TestDevice.show(name, in: app) }

    func test1KeepEverything() {
        executionTimeAllowance = 420   // keeping everything can take minutes
        app.launch()
        XCTAssertTrue(tab("Home").waitForExistence(timeout: 30))
        TestDevice.openSettings(in: app)
        let keep = app.buttons["Keep"]
        XCTAssertTrue(keep.firstMatch.waitForExistence(timeout: 10))
        // Both rows: all essays and experiments, and the gallery's pictures.
        #if targetEnvironment(macCatalyst)
        // On the Mac a button in the settings sheet may not count as hittable (run 49375033539 kept nothing), so
        // each row's Keep is pressed while one shows, twice at most.
        for _ in 0..<2 where keep.firstMatch.exists { keep.firstMatch.tap(); sleep(2) }
        let progress = app.descendants(matching: .any)["keep-progress"]
        #else
        while keep.firstMatch.exists && keep.firstMatch.isHittable { keep.firstMatch.tap(); sleep(1) }
        let progress = app.staticTexts["keep-progress"]
        #endif
        // Wait until keeping ends: the progress line has gone for 10 seconds (at most 6 minutes).
        var quiet = 0
        #if targetEnvironment(macCatalyst)
        // On the Mac the progress line was not found and the test ended 10 seconds into keeping (run 49393092839:
        // the essay then needed a connection). Remove shows as soon as keeping starts (run 49414608656), so the end
        // is both rows reading "Kept on this device" and no "Keeping" line.
        let keptRows = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Kept on this device'"))
        let keepingRows = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Keeping'"))
        for second in 0..<380 {
            if keptRows.count >= 2 && keepingRows.count == 0 { break }
            if second % 30 == 0 {
                print("AM-KEEP \(second) s: kept rows \(keptRows.count), keeping \(keepingRows.firstMatch.exists ? keepingRows.firstMatch.label : "none")")
            }
            sleep(1)
        }
        print("AM-KEEP ended: kept rows \(keptRows.count), keeping rows \(keepingRows.count)")
        #else
        for _ in 0..<360 {
            quiet = progress.exists ? 0 : quiet + 1
            if quiet >= 10 { break }
            sleep(1)
        }
        #endif
        _ = quiet
        shot("09-settings-kept")
        let size = app.descendants(matching: .any)["kept-size"]
        let note = XCTAttachment(string: size.exists ? size.label : "no size line")
        note.name = "\(device)-09-kept-size"; note.lifetime = .keepAlways; add(note)
    }

    func test2EverythingOpensWithNoConnection() {
        app.launchArguments += ["-uiTestingOffline"]
        app.launch()
        XCTAssertTrue(tab("Home").waitForExistence(timeout: 30))
        sleep(4)
        shot("10-offline-home")
        show("Latest"); sleep(3)
        shot("10-offline-latest")
        show("Gallery"); sleep(5)
        shot("10-offline-gallery")
        show("Latest")
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Artificial Minds and the Law")).firstMatch
        if row.waitForExistence(timeout: 10) {
            row.tap()
            let shown = app.staticTexts.matching(NSPredicate(format: "identifier == 'reader-trace' AND label CONTAINS 'state: shown'")).firstMatch
            let opened = shown.waitForExistence(timeout: 30)
            if !opened { app.dumpOnMac("the kept essay did not open offline") }
            XCTAssertTrue(opened, "the kept essay opens with no connection")
            sleep(3)
            shot("10-offline-reader")
            let trace = app.staticTexts["reader-trace"].firstMatch
            let t = XCTAttachment(string: trace.exists ? trace.label : "no trace")
            t.name = "\(device)-10-offline-reader-trace"; t.lifetime = .keepAlways; add(t)
            app.buttons["Back"].firstMatch.tap(); sleep(1)
        }
        TestDevice.openSearch(in: app)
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
        show("Gallery"); sleep(5)
        shot("18-fresh-offline-gallery")
        show("Latest")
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
            show("Latest"); sleep(2)
            let row = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", title)).firstMatch
            for _ in 0..<8 where !(row.exists && row.isHittable) { app.swipeUpOrScroll(velocity: .slow) }
            guard row.exists else { XCTFail("no Latest row for \(title)"); results.append("\(title): no row"); continue }
            row.tap()
            // On the Mac the alert stands as a sheet on the window (TestDevice.alert).
            let alert = TestDevice.isMac ? TestDevice.alert(in: app) : app.alerts["This needs a connection."]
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
