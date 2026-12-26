import XCTest

/// Settings' one switch: "Keep the gallery's pictures offline". The site is inside the app (InsideSiteClient), so the pictures
/// really arrive and nobody is asked for them. What the row does not say, the app's trace does.
final class KeepGalleryTests: FingerCase {
    private static let label = "Keep the gallery\u{2019}s pictures offline"
    private var row: XCUIElement { any("keep-gallery") }
    /// Each test has a folder of its own, which a new start finds again. A launch ends the app that runs, as a quit does.
    private lazy var folder = ["AM_SITE_TEST_ID": UUID().uuidString]

    private func bringTheRow() -> CGRect {
        let list = openSettings()
        bring(row, "the switch", in: list)
        return list
    }

    private func turn(_ to: String, file: StaticString = #filePath, line: UInt = #line) {
        tap(row, "the switch", file: file, line: line)
        isAt(to, "after a tap", file: file, line: line)
    }

    private func isAt(_ state: String, _ when: String, file: StaticString = #filePath, line: UInt = #line) {
        until("the switch is \(state) \(when), it says '\(row.value ?? "")'", within: 5, file: file, line: line) { (row.value as? String)?.hasPrefix(state + ", ") == true }
    }

    private var trace: String { any("keep-trace").label }

    private func allArrive(within seconds: Double, _ how: String, file: StaticString = #filePath, line: UInt = #line) {
        until("\(how): all pictures of the gallery arrive by themselves, the app says '\(trace)'", within: seconds, file: file, line: line) { trace.hasPrefix("whole") }
        say("\(how): \(trace)")
    }

    /// With no connection Home says so, and offers to keep something as long as anything is left to keep.
    private func offersToKeep(file: StaticString = #filePath, line: UInt = #line) -> Bool {
        appears(any("offline-line"), "the line that there is no connection", file: file, line: line)
        sleep(2)                             // what is kept is read first
        return any("offline-keep").exists
    }

    /// On, the pictures come, and after a new start they are still kept: with no connection nothing is left to offer. Off, they
    /// go, also for good.
    func testTheSwitchKeepsTheGalleryAndLetsItGo() {
        launch(.keeping, [Self.siteInside], environment: folder)
        _ = bringTheRow()
        isAt("Off", "at first")
        turn("On")
        allArrive(within: 40, "switched on")
        launch(.keeping, environment: folder)
        XCTAssertFalse(offersToKeep(), "with all pictures kept, nothing is offered after a new start")
        _ = bringTheRow()
        isAt("On", "after a new start")
        turn("Off")
        launch(.keeping, environment: folder)
        XCTAssertTrue(offersToKeep(), "switched off, the pictures are gone after a new start")
        _ = bringTheRow()
        isAt("Off", "after another start")
    }

    /// A download that is broken off by a quit, or that leaves some pictures out, carries on without the reader.
    func testABrokenOffDownloadCarriesOnByItself() {
        launch(.keeping, [Self.siteInside, "-uiTestingForce", "PICTURESLATE"], environment: folder)
        _ = bringTheRow()
        turn("On")
        sleep(3)
        XCTAssertTrue(trace.hasPrefix("part"), "the quit comes in the middle, else this test proves nothing; the app says '\(trace)'")
        launch(.keeping, [Self.siteInside, "-uiTestingForce", "PICTURESMISS"], environment: folder)
        _ = bringTheRow()
        isAt("On", "after a quit in the middle")
        allArrive(within: 60, "after a quit, with pictures that failed at first")
        XCTAssertFalse(trace.contains(" 0 breaks"), "some pictures failed at first, else this test proves nothing; the app says '\(trace)'")
        isAt("On", "at the end")
    }

    /// The connection goes in the middle of the download and comes back: so do the pictures.
    func testALostConnectionDoesNotEndTheDownload() {
        launch(.keeping, [Self.siteInside, "-uiTestingForce", "PICTURESLATE", "-uiTestingCutAt", "14", "-uiTestingCutFor", "12"], environment: folder)
        _ = bringTheRow()
        turn("On")
        sleep(12)
        XCTAssertTrue(trace.hasPrefix("part"), "the connection goes in the middle, else this test proves nothing; the app says '\(trace)'")
        isAt("On", "with the connection gone")
        allArrive(within: 90, "after the connection came back")
    }

    /// With no connection the switch works all the same. It is remembered, and the pictures come once there is one.
    func testTheSwitchWorksWithNoConnection() {
        launch(.keeping, environment: folder)
        _ = bringTheRow()
        turn("On")
        launch(.keeping, [Self.siteInside], environment: folder)
        _ = bringTheRow()
        isAt("On", "after a new start")
        allArrive(within: 40, "with a connection again")
        XCTAssertTrue(trace.hasPrefix("whole"), "the pictures are there")
    }

    /// The row has its label, the size and the switch, and nothing else, whatever happens behind it.
    func testTheRowSaysOnlyItsNameAndTheSize() {
        launch(.keeping, [Self.siteInside, "-uiTestingForce", "PICTURESLATE"], environment: folder)
        let list = bringTheRow()
        looks("Off", "at first", in: list)
        turn("On")
        looks("On", "while the pictures come", in: list)
        allArrive(within: 60, "switched on")
        looks("On", "when all are there", in: list)
        launch(.keeping, environment: folder)
        looks("On", "with no connection", in: bringTheRow())
        turn("Off")
        looks("Off", "switched off with no connection", in: list)
        XCTAssertFalse(any("device-full").exists, "nothing is said of the device")
    }

    private func looks(_ state: String, _ when: String, in list: CGRect, file: StaticString = #filePath, line: UInt = #line) {
        settledLook(list, most: 1.5)
        let f = atRest(row)
        XCTAssertEqual(row.label, Self.label, when, file: file, line: line)
        XCTAssertEqual(row.value as? String, state + ", 44\u{00A0}MB", when, file: file, line: line)
        XCTAssertEqual(f.height, 70, accuracy: 1.5, "\(when): one line for the label and one for the size", file: file, line: line)
        // Between the section's heading and the next stands the row alone.
        let inside = app.scrollViews.containing(.any, identifier: "size-slider").firstMatch
        // The test tool also sees the parts that VoiceOver has as one.
        let size = "44\u{00A0}MB", own = ["", Self.label, size, Self.label + ", " + size]
        let from = inside.staticTexts["On this device"].firstMatch.frame.maxY, to = inside.staticTexts["Artificial Minds"].firstMatch.frame.minY
        let others = everything().filter { $0.inList && !own.contains($0.label) && $0.frame.minY >= from - 1 && $0.frame.maxY <= to + 1 && $0.frame.height > 2 }
        XCTAssertEqual(others.map(\.label), [], "\(when): nothing else stands in the section", file: file, line: line)
        // The switch: 51 by 31 at the right margin, ink when on and light grey when off, with a white knob at its end.
        let track = f.divided(atDistance: 51, from: .maxXEdge).slice.insetBy(dx: 0, dy: (f.height - 31) / 2)
        let halves = track.insetBy(dx: 8, dy: 9).divided(atDistance: 10, from: state == "On" ? .minXEdge : .maxXEdge)
        XCTAssertGreaterThan(share(of: halves.slice) { r, g, b in state == "On" ? r < 30 && g < 30 && b < 30 : abs(r - 217) < 8 && abs(g - 217) < 8 && abs(b - 217) < 8 }, 0.95,
                             "\(when): the switch's track", file: file, line: line)
        XCTAssertGreaterThan(share(of: halves.remainder.divided(atDistance: 10, from: state == "On" ? .maxXEdge : .minXEdge).slice) { r, _, _ in r > 250 }, 0.95,
                             "\(when): the switch's knob", file: file, line: line)
    }

    /// When the device is full the row's one other line says so, and the switch goes back to off.
    func testAFullDeviceTurnsTheSwitchBack() {
        launch(.keeping, [Self.siteInside, "-uiTestingForce", "STOREFULL"], environment: folder)
        let list = bringTheRow()
        tap(row, "the switch")
        let line = any("device-full")
        appears(line, "the line that the device is full")
        XCTAssertEqual(line.label, "Not enough space on this device.")
        isAt("Off", "on a full device")
        sleep(3)
        XCTAssertTrue(line.exists, "the line stays")
        bring(line, "the line that the device is full", in: list)
    }

    /// VoiceOver has the row as one switch, with its name, whether it is on, and the size. A double tap turns it.
    func testVoiceOverTurnsTheSwitch() {
        launch(.keeping, ["-uiTestingAdjust", "keep-gallery"], environment: folder)
        let list = bringTheRow(), seen = any("adjust-seen"), press = app.buttons["adjust-press"].firstMatch
        for state in ["On", "Off"] {
            bring(press, "the test's button press", in: list)
            tap(press, "the test's button press")
            until("VoiceOver has the switch \(state); it has '\(seen.label)'", within: 4) { seen.label == "\(Self.label), \(state), 44\u{00A0}MB, switch" }
            let stops = any("adjust-all").label.split(separator: "\n").filter { $0.contains("gallery\u{2019}s") || $0.contains("44") }
            XCTAssertEqual(stops.map(String.init), [Self.label], "VoiceOver stops at the row once")
        }
    }

    /// At the system's largest text the label has the row's whole width, and the switch stands under the size.
    func testTheSwitchAtTheLargestText() {
        launch(textSize: "AccessibilityXXXL")
        let list = bringTheRow(), f = atRest(row)
        say("the row \(f) in \(list)")
        XCTAssertGreaterThan(f.height, 160, "the text is at the largest size, else this test proves nothing")
        let foot = f.insetBy(dx: 0, dy: 12).divided(atDistance: 31, from: .maxYEdge).slice
        func grey(_ part: CGRect) -> Double { share(of: part) { r, g, b in abs(r - 217) < 8 && abs(g - 217) < 8 && abs(b - 217) < 8 } }
        XCTAssertGreaterThan(grey(foot.divided(atDistance: 51, from: .minXEdge).slice), 0.35, "the switch stands at the margin under the words")
        XCTAssertLessThan(grey(f.divided(atDistance: 51, from: .maxXEdge).slice), 0.02, "no switch stands beside the words")
        turn("On")
    }
}
