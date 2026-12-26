import XCTest

/// Settings' one switch: "Keep the gallery's pictures offline". The pictures come from a made-up site on this machine, each a file of its
/// own (Tests/full/servers.py). What the row does not say, the app's trace does: whether all have come, how often a download left some
/// out, and the bytes that the app keeps on the device.
final class KeepGalleryTests: FingerCase {
    private static let label = "Keep the gallery\u{2019}s pictures offline", size = "44\u{00A0}MB"
    private var row: XCUIElement { any("keep-gallery") }
    /// Each test has a folder of its own, which a new start finds again. A launch ends the app that runs, as a quit does.
    private lazy var folder = ["AM_SITE_TEST_ID": UUID().uuidString]
    private func site() throws -> [String] { ["-uiTestingSiteAt", try madeUpSite("AM_KEEP_PORT")] }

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

    private var keepTrace: String { any("keep-trace").label }
    private func number(_ of: String) -> Int { keepTrace.components(separatedBy: ", ").first { $0.hasSuffix(" " + of) }.flatMap { Int($0.prefix { $0.isNumber }) } ?? -1 }

    private func allArrive(within seconds: Double, _ how: String, file: StaticString = #filePath, line: UInt = #line) {
        until("\(how): all pictures of the gallery arrive by themselves, the app says '\(keepTrace)'", within: seconds, file: file, line: line) { keepTrace.hasPrefix("whole") }
        say("\(how): \(keepTrace)")
    }

    /// The bytes in the app's store, once the app has done its own downloads and they stand still.
    private func bytesAtRest() -> Int {
        var last = -2, same = 0
        until("the store stands still", within: 30) {
            let now = number("bytes")
            same = now == last && now > 0 ? same + 1 : 0
            last = now
            return same > 24
        }
        return last
    }

    /// On, the switch takes the gallery's pictures onto the device, and with no connection no tab offers to keep anything more, also after a
    /// new start. Off, it frees every byte that it took, for good.
    func testTheSwitchTakesThePicturesAndFreesThem() throws {
        let site = try site()
        launch(.keeping, site + ["-uiTestingOffline"], environment: folder)
        appears(app.buttons["offline-keep"].firstMatch, "Keep for offline on Home, while nothing is kept")

        launch(.keeping, site, environment: folder)
        _ = bringTheRow()
        isAt("Off", "at first")
        let before = bytesAtRest()
        turn("On")
        allArrive(within: 60, "switched on")
        let kept = bytesAtRest()
        XCTAssertGreaterThan(kept, before + 1_000_000, "the pictures are on the device")

        launch(.keeping, site + ["-uiTestingOffline"], environment: folder)
        for name in Self.tabs {
            goTo(name)
            appears(inFront(app.staticTexts.matching(identifier: "offline-line")), "the line that there is no connection, on \(name)")
            XCTAssertFalse(app.buttons["offline-keep"].exists, "\(name) offers nothing: all is kept")
        }

        launch(.keeping, site, environment: folder)
        _ = bringTheRow()
        isAt("On", "after a new start")
        turn("Off")
        until("Off frees what On took: \(before) bytes at first, \(kept) with the pictures, \(number("bytes")) now", within: 20) { abs(number("bytes") - before) < 200_000 }
        say("bytes: \(before) at first, \(kept) with the pictures, \(number("bytes")) after Off")
        launch(.keeping, site + ["-uiTestingOffline"], environment: folder)
        _ = bringTheRow()
        isAt("Off", "after another start")
    }

    /// The download needs no help from the reader. Switched on with no connection it waits for one, a quit in the middle and pictures that
    /// fail do not end it, and neither does a connection that goes and comes back.
    func testTheDownloadCarriesOnByItself() throws {
        let site = try site()
        launch(.keeping, site + ["-uiTestingOffline"], environment: folder)
        _ = bringTheRow()
        turn("On")

        launch(.keeping, site + ["-uiTestingForce", "PICTURESLATE"], environment: folder)
        _ = bringTheRow()
        isAt("On", "after a new start with a connection")
        XCTAssertTrue(keepTrace.hasPrefix("part"), "the quit comes in the middle, else this test proves nothing; the app says '\(keepTrace)'")

        launch(.keeping, site + ["-uiTestingForce", "PICTURESMISS"], environment: folder)
        _ = bringTheRow()
        isAt("On", "after a quit in the middle")
        allArrive(within: 60, "after a quit, with pictures that failed at first")
        XCTAssertGreaterThan(number("breaks"), 0, "some pictures failed at first, else this test proves nothing; the app says '\(keepTrace)'")

        folder = ["AM_SITE_TEST_ID": UUID().uuidString]
        launch(.keeping, site + ["-uiTestingForce", "PICTURESLATE", "-uiTestingCutAt", "14", "-uiTestingCutFor", "8"], environment: folder)
        _ = bringTheRow()
        turn("On")
        until("the connection goes in the middle of the download", within: 20) { number("breaks") > 0 }
        XCTAssertTrue(keepTrace.hasPrefix("part"), "the connection goes in the middle, else this test proves nothing; the app says '\(keepTrace)'")
        isAt("On", "with the connection gone")
        allArrive(within: 70, "after the connection came back")
    }

    /// The row has its label, the size and the switch, and nothing else, whatever happens behind it. On a full device alone one more line
    /// says so, and the switch goes back to off. At the largest text the switch stands under the words.
    func testTheRowSaysOnlyItsNameAndTheSize() throws {
        let site = try site()
        launch(.keeping, site + ["-uiTestingForce", "PICTURESLATE"], textSize: "L", environment: folder)
        let list = bringTheRow()
        looks("Off", "at first", in: list)
        turn("On")
        looks("On", "while the pictures come", in: list)
        launch(.keeping, site + ["-uiTestingOffline"], textSize: "L", environment: folder)
        looks("On", "with no connection", in: bringTheRow())
        turn("Off")
        looks("Off", "switched off with no connection", in: list)
        // The knob's whole way is 20 points. A push turns it, also a short and a quick one, and a push the wrong way does not.
        for (dx, speed) in [(20, 400), (14, 400), (20, 1000), (30, 1000)] as [(CGFloat, CGFloat)] {
            push(row, on: false, by: dx, speed: speed)
            isAt("On", "after a push of \(dx) points at \(speed)")
            push(row, on: true, by: dx, speed: speed)
            isAt("Off", "after a push back of \(dx) points at \(speed)")
        }
        push(row, on: true, by: 20, speed: 400)
        usleep(500_000)
        isAt("Off", "after a push to the side where it stands")

        launch(.fresh, site + ["-uiTestingForce", "STOREFULL"], textSize: "L")
        _ = bringTheRow()
        tap(row, "the switch")
        let line = any("device-full")
        appears(line, "the line that the device is full")
        XCTAssertEqual(line.label, "Not enough space on this device.")
        isAt("Off", "on a full device")
        sleep(3)
        XCTAssertTrue(line.exists, "the line stays")
        leaveAndComeBack()                      // to make room, the reader has to
        goes(line, "the line that the device is full, back in the app")

        launch(textSize: "AccessibilityXXXL")
        let room = bringTheRow(), f = atRest(row)
        say("the row \(f) in \(room)")
        XCTAssertGreaterThan(f.height, 160, "the text is at the largest size, else this test proves nothing")
        func grey(_ part: CGRect) -> Double { share(of: part) { r, g, b in abs(r - 217) < 8 && abs(g - 217) < 8 && abs(b - 217) < 8 } }
        let foot = f.insetBy(dx: 0, dy: 12).divided(atDistance: 31, from: .maxYEdge).slice
        XCTAssertGreaterThan(grey(foot.divided(atDistance: 51, from: .minXEdge).slice), 0.35, "the switch stands at the margin under the words")
        XCTAssertLessThan(grey(f.divided(atDistance: 51, from: .maxXEdge).slice), 0.02, "no switch stands beside the words")
        turn("On")
    }

    private func looks(_ state: String, _ when: String, in list: CGRect, file: StaticString = #filePath, line: UInt = #line) {
        settledLook(list, most: 1.5)
        let f = atRest(row)
        settledLook(f.divided(atDistance: 60, from: .maxXEdge).slice, most: 2)      // the knob, too small to count in the whole list
        XCTAssertEqual(row.label, Self.label, when, file: file, line: line)
        XCTAssertEqual(row.value as? String, state + ", " + Self.size, when, file: file, line: line)
        XCTAssertEqual(f.height, 70, accuracy: 1.5, "\(when): one line for the label and one for the size", file: file, line: line)
        // Between the section's heading and the next stands the row alone. The test tool also sees the parts that VoiceOver has as one.
        let inside = app.scrollViews.containing(.any, identifier: "size-slider").firstMatch, own = ["", Self.label, Self.size, Self.label + ", " + Self.size]
        let from = inside.staticTexts["On this device"].firstMatch.frame.maxY, to = inside.staticTexts["Artificial Minds"].firstMatch.frame.minY
        let others = everything().filter { $0.inList && !own.contains($0.label) && $0.frame.minY >= from - 1 && $0.frame.maxY <= to + 1 && $0.frame.height > 2 }
        XCTAssertEqual(others.map(\.label), [], "\(when): nothing else stands in the section", file: file, line: line)
        // The switch: 51 by 31 at the right margin, ink when on and light grey when off, with a white knob at its end.
        let track = f.divided(atDistance: 51, from: .maxXEdge).slice.insetBy(dx: 0, dy: (f.height - 31) / 2)
        for n in 0..<4 {
            let p = points(track.insetBy(dx: -4, dy: -4), in: XCUIScreen.main.screenshot().image)
            for y in stride(from: 0, to: p.count, by: 3) { say("DBG \(when) \(n) " + p[y].map { $0 < 30 ? "#" : $0 < 230 ? "+" : "." }.joined()) }
            usleep(200_000)
        }
        say("DBG row \(f) now \(row.frame) track \(track)")
        let halves = track.insetBy(dx: 8, dy: 9).divided(atDistance: 10, from: state == "On" ? .minXEdge : .maxXEdge)
        XCTAssertGreaterThan(share(of: halves.slice) { r, g, b in state == "On" ? r < 30 && g < 30 && b < 30 : abs(r - 217) < 8 && abs(g - 217) < 8 && abs(b - 217) < 8 }, 0.95,
                             "\(when): the switch's track", file: file, line: line)
        XCTAssertGreaterThan(share(of: halves.remainder.divided(atDistance: 10, from: state == "On" ? .maxXEdge : .minXEdge).slice) { r, _, _ in r > 250 }, 0.95,
                             "\(when): the switch's knob", file: file, line: line)
    }
}
