import XCTest

/// Temporary: an independent tester tries to break Settings of fable/settings-1226-h22. Never merged.
class BreakCase: FingerCase {
    static let sizes = [100, 110, 120, 135]
    static let label = "Keep the gallery\u{2019}s pictures offline"
    lazy var folder = ["AM_SITE_TEST_ID": UUID().uuidString]
    var dev: String { isPad ? "ipad" : UIScreen.main.bounds.height > 800 ? "pro" : "se" }

    override func setUp() { super.setUp(); continueAfterFailure = true }

    func shot(_ name: String) {
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); a.name = "brk-\(dev)-\(name)"; a.lifetime = .keepAlways; add(a)
    }
    func keep(_ image: UIImage, _ name: String) {
        let a = XCTAttachment(image: image, quality: .original); a.name = "brk-\(dev)-\(name)"; a.lifetime = .keepAlways; add(a)
    }
    func co(_ p: CGPoint) -> XCUICoordinate { app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: p.x, dy: p.y)) }
    var chosen: String { sizeSlider.name }
    /// The name, the handle and the preview's lines agree on one stop.
    func agree(_ percent: Int?, _ when: String, line: UInt = #line) {
        let s = sizeSlider
        usleep(500_000)
        let found = Self.sizes.first { SizeSlider.names[$0] == s.name }
        guard let found else { return XCTFail("\(when): the slider has no name of a size, '\(s.name)'", line: line) }
        let h = handle(of: s) ?? -1, x = s.stop(found).x, pitch = linePitch(of: s) ?? -1
        say("\(when): '\(s.name)', handle \(Int(h)) for stop \(Int(x)), preview lines \(pitch)")
        if let percent { XCTAssertEqual(found, percent, "\(when): the chosen size", line: line) }
        XCTAssertEqual(h, x, accuracy: 2, "\(when): the handle rests on the chosen stop", line: line)
        XCTAssertEqual(pitch, 0.24 * CGFloat(found), accuracy: 1.2, "\(when): the preview has the chosen size", line: line)
    }
    var row: XCUIElement { any("keep-gallery") }
    var state: String { row.value as? String ?? "none" }
    var trace: String { any("keep-trace").label }

    /// The app's folder for this test, seen from the test's own folder on the simulator's disk.
    func disk() -> (files: Int, large: Int, megabytes: Double) {
        let me = URL(fileURLWithPath: NSHomeDirectory()).deletingLastPathComponent(), fm = FileManager.default
        for box in (try? fm.contentsOfDirectory(at: me, includingPropertiesForKeys: nil)) ?? [] {
            let dir = box.appendingPathComponent("tmp/site-test-\(folder["AM_SITE_TEST_ID"] ?? "")/Library/Application Support/ArtificialMinds/store")
            guard fm.fileExists(atPath: dir.path), let all = fm.enumerator(at: dir, includingPropertiesForKeys: [.fileSizeKey, .isRegularFileKey]) else { continue }
            var n = 0, large = 0, bytes = 0
            for case let f as URL in all {
                guard let v = try? f.resourceValues(forKeys: [.fileSizeKey, .isRegularFileKey]), v.isRegularFile == true else { continue }
                n += 1; bytes += v.fileSize ?? 0; if v.fileSize == 450_000 { large += 1 }
            }
            return (n, large, Double(bytes) / 1_000_000)
        }
        return (-1, -1, -1)
    }
    var server: [String] { ["-uiTestingSiteAt", ProcessInfo.processInfo.environment["AM_KEEP_PORT"] ?? "0"] }
    @discardableResult func bringRow() -> CGRect { let l = openSettings(); bring(row, "the switch", in: l); return l }
    func disk(_ what: String, within s: Double, _ line: UInt = #line, _ ok: @escaping (Int) -> Bool) {
        var d = disk(); let began = Date()
        while !ok(d.large), Date().timeIntervalSince(began) < s { usleep(500_000); d = disk() }
        say("\(what): \(d.large) large pictures of \(d.files) files, \(d.megabytes) MB on disk after \(Int(Date().timeIntervalSince(began))) s")
        XCTAssertTrue(ok(d.large), "\(what): \(d.large) large pictures on disk", line: line)
    }
}

final class BreakSlider: BreakCase {
    func testTapsAndTheAs() {
        launch(); openSettings(); shot("slider-open")
        for p in [135, 100, 120, 110, 135, 110, 100] { sizeSlider.choose(p); agree(p, "tap on \(p)"); if p != 100 { shot("tap-\(p)") } }
        for want in [110, 120, 135, 135, 135, 135] { sizeSlider.step(larger: true); agree(want, "large A") }
        for want in [120, 110, 100, 100, 100, 100] { sizeSlider.step(larger: false); agree(want, "small A") }
        // Fast: two taps, as somebody does who wants two steps.
        let f = sizeSlider.element.frame
        co(CGPoint(x: f.maxX - 8, y: f.maxY - 28)).doubleTap(); agree(120, "two quick taps on the large A")
        co(CGPoint(x: f.minX + 4, y: f.maxY - 28)).doubleTap(); agree(100, "two quick taps on the small A")
        // The whole row of 56 is for the finger, up to its edges.
        for dy in [-26.0, 26.0] { for p in [135, 100] { let s = sizeSlider.stop(p); tap(at: CGPoint(x: s.x, y: s.y + dy)); agree(p, "tap \(dy) beside the line at \(p)") } }
        // Between two stops the nearer one counts.
        for (a, b, part, want) in [(100, 110, 0.4, 100), (100, 110, 0.6, 110), (120, 135, 0.4, 120), (120, 135, 0.6, 135)] {
            let x = sizeSlider.stop(a).x + (sizeSlider.stop(b).x - sizeSlider.stop(a).x) * part
            tap(at: CGPoint(x: x, y: sizeSlider.stop(a).y)); agree(want, "tap \(part) of the way from \(a) to \(b)")
        }
        // The words over the line are no control.
        let now = chosen; tap(at: CGPoint(x: f.minX + 30, y: f.minY + 16)); XCTAssertEqual(chosen, now, "a tap on the words Text size")
    }

    func testDragsOfEverySort() {
        launch(); openSettings()
        let title = any("settings-title"), stood = atRest(title), sat = atRest(sizeSlider.element)
        let a = sizeSlider.stop(100), step = (sizeSlider.stop(135).x - a.x) / 3
        // from stop (0 to 3), to stop, points down, speed, hold, wanted size (nil: any one stop, all in agreement)
        let ways: [(Double, Double, CGFloat, CGFloat, Double, Int?)] = [
            (0, 1.4, 0, 60, 0.5, 110), (1, 1.6, 0, 60, 0.5, 120), (2, 2.45, 0, 80, 0.4, 120), (2, 0.55, 0, 3000, 0, nil), (nearest(), 3, 0, 3000, 0, nil),
            (3, -0.6, 0, 500, 0.3, 100), (0, 3.6, 0, 500, 0.3, 135), (3, 1, 40, 400, 0.3, 110), (1, 2, 60, 250, 0.3, 120), (2, 0, -50, 400, 0.3, 100), (0, 2.5, 0, 1500, 0, nil)]
        for (i, w) in ways.enumerated() {
            let from = i == 0 ? 0 : nearest()       // from where the handle stands now
            let p = CGPoint(x: a.x + step * from, y: a.y), q = CGPoint(x: min(window.maxX - 2, max(window.minX + 2, a.x + step * w.1)), y: a.y + w.2)
            let what = "drag \(i) from \(from) to \(w.1), \(w.2) down, speed \(w.3)"
            co(p).press(forDuration: 0.05, thenDragTo: co(q), withVelocity: XCUIGestureVelocity(w.3), thenHoldForDuration: w.4)
            guard title.exists else { shot("drag-\(i)-closed"); return XCTFail("\(what): Settings has closed") }
            agree(w.5, what)
            if i < 4 { shot("drag-\(i)") }
            XCTAssertEqual(atRest(title).minY, stood.minY, accuracy: 1, "\(what): the sheet stays")
            XCTAssertEqual(atRest(sizeSlider.element).minY, sat.minY, accuracy: 1.5, "\(what): the list stays")
        }
        // The finger comes down on the handle and goes down: the list or the sheet may have it, the size does not change.
        sizeSlider.choose(110); agree(110, "before the pulls down")
        for dy in [14.0, 40.0, 90.0] {
            let p = sizeSlider.stop(110)
            co(p).press(forDuration: 0.05, thenDragTo: co(CGPoint(x: p.x + 4, y: p.y + dy)), withVelocity: 300, thenHoldForDuration: 0.4)
            guard title.exists else { shot("down-\(Int(dy))-closed"); XCTFail("a pull of \(dy) down on the handle closed Settings"); return }
            agree(110, "a pull of \(dy) down on the handle")
        }
    }
    private func nearest() -> Double { Double(Self.sizes.firstIndex { SizeSlider.names[$0] == chosen } ?? 0) }

    /// While the finger holds the handle between two stops, the name and the preview are the nearer stop's.
    func testUnderTheFinger() {
        launch(); openSettings()
        let s = sizeSlider, a = s.stop(100), step = (s.stop(135).x - a.x) / 3
        let film = watching(after: 0.1) { co(a).press(forDuration: 0.1, thenDragTo: co(CGPoint(x: a.x + step * 2.4, y: a.y)), withVelocity: 60, thenHoldForDuration: 2) }
        var last = CGFloat(-99), kept = 0
        for (i, f) in film.enumerated() {
            let x = handle(of: s, in: f) ?? -1
            if x - last > step * 0.25 || i == film.count - 1 { keep(f, "held-\(kept)-at-\(Int((x - a.x) / step * 100))"); kept += 1; last = x }
        }
        say("\(film.count) pictures, handle at \(film.map { Int(((handle(of: s, in: $0) ?? -1) - a.x) / step * 100) })")
        agree(120, "let go at 2.4")
        keep(XCUIScreen.main.screenshot().image, "held-end")
    }

    func testDragsWithTheSheetScrolled() {
        launch(); let list = openSettings(), top = atRest(sizeSlider.element).minY
        // The tool's short drags glide on, so: far down and back until the slider's line stands under the header's foot.
        for dy in [-45.0, -30, 40, -30, 25, -35] where !(20...70).contains(top - atRest(sizeSlider.element).minY) { drag(dy, in: list, x: list.maxX - 6, speed: 150, hold: 0.8) }
        let now = atRest(sizeSlider.element); say("scrolled by \(top - now.minY)"); shot("scrolled")
        guard top - now.minY > 5, now.maxY - 56 > list.minY + 4 else { return say("the slider stands under the header, the drag is not tried") }
        sizeSlider.drag(from: 100, to: 135, off: -20); XCTAssertEqual(chosen, "Extra large 135%", "a drag in a scrolled sheet")
        XCTAssertEqual(atRest(sizeSlider.element).minY, now.minY, accuracy: 1.5, "the list stays")
        sizeSlider.drag(from: 135, to: 110, off: 10); XCTAssertEqual(chosen, "Medium 110%"); shot("scrolled-dragged")
    }

    /// The window turns while the finger holds the handle (a hook of the tester's), and by the device before a drag.
    func testATurnInTheMiddleOfADrag() {
        launch(.fresh, [], environment: ["AM_BREAK_TURN": "1"]); openSettings()
        let s = sizeSlider
        co(s.stop(100)).press(forDuration: 0.1, thenDragTo: co(CGPoint(x: (s.stop(110).x + s.stop(120).x) / 2 + 12, y: s.stop(100).y)), withVelocity: 200, thenHoldForDuration: 4)
        sleep(2); knownWindow = nil
        say("after the drag the window is \(window.size), \(chosen)")
        keep(app.screenshot().image, "turned-in-drag"); keep(XCUIScreen.main.screenshot().image, "turned-in-drag-screen")
        if window.width > window.height { say("it turned in the middle") } else { say("THE HOOK DID NOT TURN IT") }
        let before = chosen
        XCTAssertFalse(before.isEmpty, "the slider is there")
        sizeSlider.choose(135); usleep(700_000); XCTAssertEqual(chosen, "Extra large 135%", "a tap after the turn"); keep(app.screenshot().image, "turned-tap-135")
        XCUIDevice.shared.orientation = .portrait
    }
    func testOnItsSide() {
        launch(); openSettings(); sizeSlider.choose(110)
        turn(.landscapeLeft)
        say("on its side: slider \(sizeSlider.element.frame) in \(window), list \(settingsList)"); keep(app.screenshot().image, "side")
        XCTAssertEqual(chosen, "Medium 110%", "the size after a turn")
        let list = settingsList; bring(sizeSlider.element, "the slider", in: list)
        sizeSlider.drag(from: 110, to: 135, off: -20); XCTAssertEqual(chosen, "Extra large 135%", "a drag on its side"); keep(app.screenshot().image, "side-135")
        XCTAssertGreaterThan(sizeSlider.preview.width, 200)
        turn(.portrait); agree(135, "upright again"); shot("upright-again")
    }

    /// The reader's page really has the size the slider says.
    func testTheArticleHasTheSize() {
        launch(); openEssay(.law)
        func paragraphs() -> [String: CGRect] {
            Dictionary(pageItems().filter { $0.type == .staticText && $0.label.count > 120 }.map { ($0.label, $0.frame) }, uniquingKeysWith: { a, _ in a })
        }
        let w100 = lineWidths(), p100 = paragraphs(); shot("article-100")
        for p in [135, 110, 120, 100] {
            let before = chosen
            openSettings(); _ = before
            let from = Self.sizes.first { SizeSlider.names[$0] == chosen } ?? 100
            sizeSlider.drag(from: from, to: p, off: p > from ? -15 : 15); XCTAssertEqual(chosen, SizeSlider.names[p]); closeSettings(); settledLook(pagePart)
            let g = growth(w100, lineWidths()), now = paragraphs()
            let tall = p100.compactMap { k, f in now[k].map { $0.height / f.height } }.sorted()
            say("article at \(p): short lines grew by \(g), \(tall.count) paragraphs by \(tall.map { (Double($0) * 100).rounded() / 100 })"); shot("article-\(p)")
            XCTAssertEqual(g, Double(p) / 100, accuracy: 0.05, "the article at \(p)")
        }
    }

    func testRestartKeepsTheSize() {
        launch(.keeping); openEssay(.toddler); chooseTextSize(100); let w = lineWidths()
        openSettings(); sizeSlider.drag(from: 100, to: 135, off: -20); XCTAssertEqual(chosen, "Extra large 135%")
        app.terminate()                      // at once, with Settings open
        launch(.keeping); openSettings(); agree(135, "after a kill and a new start"); shot("restart-135"); closeSettings()
        openEssay(.toddler); let g = growth(w, lineWidths()); say("after a new start the article is \(g) times 100"); XCTAssertEqual(g, 1.35, accuracy: 0.05)
        shot("restart-article"); chooseTextSize(100)
    }

    /// Steps that an older build may have stored.
    func testOddStoredSteps() {
        for (kept, want) in [("1.35", 135), ("1.2", 120), ("1.25", 120), ("1.3", 135), ("0.3", 100), ("1.7", 135), ("9", 135), ("nan", 100), ("-1", 100), ("abc", 100), ("0", 100)] {
            launch(.keeping, ["-textStep", kept]); openSettings(); agree(want, "stored \(kept)")
        }
        sizeSlider.step(larger: true); agree(110, "one up from a stored 0")
    }
}

final class BreakSizes: BreakCase {
    private func walk(_ size: String, _ tag: String, _ environment: [String: String] = [:]) {
        launch(textSize: size, environment: environment)
        let list = openSettings()
        shot("dt-\(tag)-0-standard")
        sizeSlider.choose(135); usleep(700_000); XCTAssertEqual(chosen, "Extra large 135%", "\(tag): a tap on the last stop"); shot("dt-\(tag)-1-largest")
        let all = everything().filter { $0.type == .staticText && $0.inList && $0.frame.height > 2 }
        let words = all.first { $0.label == "Text size" }?.frame, grey = all.first { $0.label == "Extra large 135%" }?.frame
        say("\(tag): slider \(sizeSlider.element.frame), words \(words.map { "\($0)" } ?? "none"), name \(grey.map { "\($0)" } ?? "none"), list \(list)")
        if let words, let grey {
            XCTAssertTrue(words.intersection(grey).isNull || words.intersection(grey).width < 1 || words.intersection(grey).height < 1, "\(tag): Text size and its name lie over each other")
            XCTAssertLessThanOrEqual(grey.maxX, sizeSlider.element.frame.maxX + 1, "\(tag): the name ends on the margin")
        }
        XCTAssertEqual(layoutFaults().faults, [], tag)
        for (i, e) in [row, buttons("About Artificial Minds").firstMatch, buttons("Privacy policy").firstMatch, app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Send a message'")).firstMatch].enumerated() {
            let f = bring(e, "\(tag): row \(i)", in: list)
            say("\(tag): row \(i) \(f)")
            XCTAssertGreaterThanOrEqual(f.height, 44, "\(tag): row \(i) for a finger")
            XCTAssertTrue(f.minX >= list.minX && f.maxX <= list.maxX, "\(tag): row \(i) within the sheet")
            if i == 0 { let was = state; tap(row, "the switch"); until("\(tag): the switch turns", within: 4) { state != was }; shot("dt-\(tag)-2-switch"); XCTAssertEqual(layoutFaults().faults, [], tag) }
        }
        shot("dt-\(tag)-3-foot")
    }
    func testSmallSizes() { for s in ["XS", "S", "M", "L", "XL", "XXL"] { walk(s, s) } }
    func testLargeSizes() { for s in ["XXXL", "AccessibilityM", "AccessibilityL", "AccessibilityXL", "AccessibilityXXL", "AccessibilityXXXL"] { walk(s, s.replacingOccurrences(of: "Accessibility", with: "A")) } }
    func testThreeSizes() { for s in ["L", "XXXL", "AccessibilityXXXL"] { walk(s, s.replacingOccurrences(of: "Accessibility", with: "A")) } }
    /// The content is 288 wide, as between the margins of a window of 320 (a hook of the tester's).
    func testAWindowOf320() { for s in ["L", "XXXL", "AccessibilityXXXL"] { walk(s, "w320-" + s.replacingOccurrences(of: "Accessibility", with: "A"), ["AM_BREAK_WIDTH": "288"]) } }
}

final class BreakSwitch: BreakCase {
    /// What the row and its section say now.
    private func section(_ when: String, line: UInt = #line) {
        let all = everything(), from = all.first { $0.label == "On this device" }?.frame.maxY ?? 0, to = all.last { $0.label == "Artificial Minds" && $0.inList }?.frame.minY ?? 9999
        let said = all.filter { $0.inList && !$0.label.isEmpty && $0.frame.minY >= from - 1 && $0.frame.maxY <= to + 1 && $0.frame.height > 2 }.map(\.label)
        let own = [Self.label, "44\u{00A0}MB", Self.label + ", 44\u{00A0}MB"]
        XCTAssertEqual(said.filter { !own.contains($0) }, [], "\(when): the section says something else", line: line)
        XCTAssertTrue(["On, 44\u{00A0}MB", "Off, 44\u{00A0}MB"].contains(state), "\(when): '\(state)'", line: line)
    }

    /// On: watched all the way, killed in the middle, started again, whole without Settings; off: gone.
    func testOnKillComeBackOff() {
        launch(.keeping, server, environment: folder); bringRow(); section("at first")
        disk("before", within: 1) { $0 == 0 }
        tap(row, "the switch"); shot("switch-on-0")
        let began = Date(); while Date().timeIntervalSince(began) < 5 { section("\(Int(Date().timeIntervalSince(began))) s after on"); XCTAssertTrue(state.hasPrefix("On")) }
        shot("switch-on-5s"); app.terminate()
        let part = disk(); say("killed with \(part.large) of 99 pictures, \(part.megabytes) MB"); XCTAssertTrue(part.large > 0 && part.large < 99, "the kill comes in the middle")
        launch(.keeping, server, environment: folder)
        disk("after a new start, nobody opens Settings", within: 60) { $0 == 99 }
        bringRow(); section("whole"); XCTAssertTrue(state.hasPrefix("On")); say("trace: \(trace)"); shot("switch-whole")
        tap(row, "the switch"); XCTAssertTrue(state.hasPrefix("Off")); section("off")
        disk("off", within: 15) { $0 == 0 }
        launch(.keeping, server, environment: folder); sleep(6); disk("off, after a new start", within: 1) { $0 == 0 }
        bringRow(); XCTAssertTrue(state.hasPrefix("Off")); shot("switch-off-again")
    }

    func testTenQuickTurnsAndOffInTheMiddle() {
        launch(.keeping, server, environment: folder); bringRow()
        let f = atRest(row), p = CGPoint(x: f.maxX - 25, y: f.midY)
        ToolWaits.off()
        for _ in 0..<10 { co(p).press(forDuration: 0.03) }
        ToolWaits.on(); sleep(1); say("after ten quick taps: \(state)"); shot("ten-taps"); XCTAssertTrue(state.hasPrefix("Off"), "ten taps end where they began: \(state)")
        sleep(6); disk("ten taps, off at the end", within: 10) { $0 == 0 }
        row.tap(withNumberOfTaps: 7, numberOfTouches: 1); sleep(1); say("after seven of the tool's own quick taps: \(state)")
        if state.hasPrefix("Off") { tap(row, "the switch") }
        sleep(4); let mid = disk(); say("in the middle: \(mid.large)"); XCTAssertGreaterThan(mid.large, 3)
        tap(row, "the switch"); XCTAssertTrue(state.hasPrefix("Off")); section("off in the middle")
        sleep(4); disk("off in the middle of the download", within: 10) { $0 == 0 }; sleep(3); disk("and later", within: 1) { $0 == 0 }
        app.terminate(); launch(.keeping, server, environment: folder); bringRow(); XCTAssertTrue(state.hasPrefix("Off"), "after a new start: \(state)")
    }

    /// The app is killed right after the tap.
    func testKilledAtOnce() {
        launch(.keeping, server, environment: folder); bringRow(); var f = atRest(row); ToolWaits.off()
        co(CGPoint(x: f.midX, y: f.midY)).press(forDuration: 0.03); app.terminate(); ToolWaits.on()
        launch(.keeping, server, environment: folder); bringRow(); say("on, killed at once: \(state)"); XCTAssertTrue(state.hasPrefix("On"), "on is remembered: \(state)")
        disk("on, killed at once, started again", within: 60) { $0 == 99 }
        f = atRest(row); ToolWaits.off(); co(CGPoint(x: f.midX, y: f.midY)).press(forDuration: 0.03); app.terminate(); ToolWaits.on()
        say("off, killed at once: \(disk().large) on disk")
        launch(.keeping, environment: folder); bringRow(); say("off, killed at once, started with no connection: \(state)"); XCTAssertTrue(state.hasPrefix("Off"), "off is remembered: \(state)")
        disk("off, killed at once, started with no connection", within: 15) { $0 == 0 }
    }

    /// With no connection: on, the row says nothing of it; then off with all kept and no connection.
    func testNoConnection() {
        launch(.keeping, environment: folder); bringRow(); tap(row, "the switch"); sleep(2); XCTAssertTrue(state.hasPrefix("On")); section("on with no connection"); shot("switch-offline-on")
        launch(.keeping, server, environment: folder); disk("a connection again", within: 60) { $0 == 99 }
        launch(.keeping, environment: folder); bringRow(); section("kept, no connection"); tap(row, "the switch"); section("off, no connection"); disk("off, no connection", within: 15) { $0 == 0 }
    }

    /// The app goes to the back in the middle, and comes again.
    func testAwayInTheMiddle() {
        launch(.keeping, server, environment: folder); bringRow(); tap(row, "the switch"); sleep(3)
        XCUIDevice.shared.press(.home); sleep(12); say("away for 12 s: \(disk().large)"); app.activate(); sleep(2); XCTAssertTrue(state.hasPrefix("On")); section("back again")
        disk("back again", within: 60) { $0 == 99 }
    }

    func testTheKnobAndScrolls() {
        launch(.keeping, environment: folder); let list = bringRow()
        func slide(_ dx: CGFloat, _ dy: CGFloat = 0, from: CGFloat, speed: CGFloat = 200, _ want: String, _ what: String) {
            let f = atRest(row), p = CGPoint(x: f.maxX - from, y: f.midY)
            co(p).press(forDuration: 0.05, thenDragTo: co(CGPoint(x: p.x + dx, y: p.y + dy)), withVelocity: XCUIGestureVelocity(speed), thenHoldForDuration: 0.1)
            usleep(700_000); say("\(what): \(state)"); XCTAssertTrue(state.hasPrefix(want), "\(what): \(state)")
        }
        slide(20, from: 38, "On", "the knob slid to the right"); shot("knob-on")
        slide(-20, from: 13, "Off", "the knob slid to the left")
        slide(-60, from: 38, "Off", "slid left when off")
        slide(20, from: 38, speed: 2000, "On", "a fast slide right")
        slide(12, from: 13, "On", "slid right when on")
        slide(-20, from: 13, speed: 2000, "Off", "a fast slide left")
        slide(14, from: 38, "On", "a short slide of 14")
        slide(-14, from: 13, "Off", "a short slide of 14 back")
        slide(-140, from: 100, "Off", "a slide over the words")
        // A scroll that starts on the switch turns nothing.
        for r in [0.05, 0.4] { let f = atRest(row); drag(-80, in: list, from: CGPoint(x: f.maxX - 25, y: f.midY), rest: r); XCTAssertTrue(state.hasPrefix("Off"), "a scroll on the switch: \(state)"); bring(row, "the switch", in: list) }
        co(CGPoint(x: atRest(row).midX, y: atRest(row).midY)).press(forDuration: 1.5); say("a long press: \(state)")
    }

    func testAFullDevice() {
        for size in [nil, "AccessibilityXXXL"] as [String?] {
            launch(.keeping, [Self.siteInside, "-uiTestingForce", "STOREFULL"], textSize: size, environment: folder); let list = bringRow()
            let tag = size == nil ? "" : "-large"
            tap(row, "the switch"); let l = any("device-full"); appears(l, "the line of a full device"); usleep(500_000); shot("full" + tag)
            say("full: \(state), row \(row.frame), line \(l.frame) '\(l.label)'"); XCTAssertTrue(state.hasPrefix("Off")); XCTAssertGreaterThanOrEqual(l.frame.minY, row.frame.maxY - 1)
            tap(row, "the switch again"); sleep(2); say("again: \(state), line \(l.exists)"); XCTAssertTrue(state.hasPrefix("Off")); XCTAssertTrue(l.exists)
            bring(l, "the line", in: list); XCTAssertEqual(layoutFaults().faults, [])
            closeSettings(); openSettings(); XCTAssertTrue(state.hasPrefix("Off")); say("opened again: line \(l.exists)")
        }
        launch(.keeping, environment: folder); bringRow(); say("after a new start: \(state), line \(any("device-full").exists)"); XCTAssertTrue(state.hasPrefix("Off"))
    }

    /// The notice on Home leads to the row.
    func testTheNoticeLeadsToTheRow() {
        launch(); let k = any("offline-keep"); appears(k, "the notice's way to Settings"); tap(k, "Keep for offline"); appears(any("settings-title"), "Settings"); atRest(any("settings-title")); sleep(1)
        let f = row.frame, l = settingsList; say("the notice leads to the row at \(f) in \(l)"); shot("notice")
        XCTAssertTrue(l.contains(f) && row.isHittable, "the row is in sight")
    }
}

final class BreakSpoken: BreakCase {
    func testSpoken() {
        launch(.fresh, ["-uiTestingAdjust", "size-slider"]); let list = openSettings(), seen = any("adjust-seen")
        say("the tool's kind of the slider \(sizeSlider.element.elementType.rawValue), of the switch \(row.elementType.rawValue), sliders \(app.sliders.count), switches \(app.switches.count)")
        for (way, want) in [("down", "Standard 100%"), ("up", "Medium 110%"), ("up", "Large 120%"), ("up", "Extra large 135%"), ("up", "Extra large 135%"), ("press", "Extra large 135%"), ("down", "Large 120%")] {
            let b = app.buttons["adjust-" + way].firstMatch; bring(b, way, in: list); tap(b, way); sleep(1)
            say("\(way): '\(seen.label)'"); XCTAssertEqual(seen.label, "Text size, \(want), adjustable")
        }
        let all = any("adjust-all").label.split(separator: "\n").map(String.init); say("VoiceOver's stops in order: \(all)")
        let end = ["About Artificial Minds", "Privacy policy", "Send a message"].map { w in all.firstIndex { $0.hasPrefix(w) } ?? -1 }
        XCTAssertEqual(end, end.sorted(), "the order of the last section"); XCTAssertFalse(end.contains(-1))
        XCTAssertEqual(all.filter { $0.contains("Text size") }.count, 1)
    }
    func testAudit() throws {
        launch(); openSettings()
        for part in ["top", "foot"] {
            if part == "foot" { drag(-0.6 * window.height) }
            try app.performAccessibilityAudit { i in
                self.say("audit \(part): \(i.compactDescription) | \(i.element?.label.prefix(50) ?? "-") id '\(i.element?.identifier ?? "")' \(i.element?.frame ?? .null)"); return true
            }
        }
    }
}

final class BreakCards: BreakCase {
    func testCards() {
        launch(); let menu = openMenu(); loadMoreArticles(in: menu)
        for id in ["2a", "8", "6a"] { let t = app.buttons["tile-" + id].firstMatch; let f = bring(t, "card \(id)", in: menu); usleep(500_000); say("CARD menu-\(id) \(f)"); shot("card-menu-\(id)") }
        tap(inFront(buttons("Close")), "Close"); sleep(1)
        for (id, e) in [("2a", FingerCase.Essay.searchMe), ("8", .truck), ("6a", .finch)] {
            launch(); openEssay(e)
            let list = openContents(), c = list.buttons["contents-card"].firstMatch; let f = atRest(c); usleep(500_000); say("CARD contents-\(id) \(f)"); shot("card-contents-\(id)")
            if !isPad { tap(inFront(buttons("Close")), "Close") }
            showTheBar(); tap(inFront(buttons("Share")), "Share"); let s = any("share-card"); appears(s, "the card in Share"); let g = atRest(s); usleep(500_000); say("CARD share-\(id) \(g)"); shot("card-share-\(id)")
        }
        for (id, w) in [("2a", "mirror"), ("8", "truck"), ("6a", "manor")] {
            launch(); _ = search(for: w); sleep(1); pressSearchKey(); sleep(1)
            for (i, g) in app.buttons.matching(identifier: "search-group").allElementsBoundByIndex.prefix(4).enumerated() { say("CARD search-\(id) \(i) \(g.frame) '\(g.label.prefix(50))'") }
            shot("card-search-\(id)")
        }
    }
}

/// Second round: the faults of the first, made small, and what it left out.
final class BreakAgain: BreakCase {
    /// Which slides of the knob turn the switch. Its whole way is 20 points.
    func testWhichSlidesTurnTheKnob() {
        launch(.keeping, environment: folder); bringRow()
        var said: [String] = [], failed = 0
        for speed in [100.0, 400, 1000, 2000] { for dx in [14.0, 20, 30, 45] { for start in ["Off", "On"] {
            if !state.hasPrefix(start) { tap(row, "the switch"); usleep(500_000) }
            let f = atRest(row), way = start == "Off" ? 1.0 : -1.0, p = CGPoint(x: start == "Off" ? f.maxX - 38 : f.maxX - 13, y: f.midY)
            co(p).press(forDuration: 0.05, thenDragTo: co(CGPoint(x: p.x + way * dx, y: p.y)), withVelocity: XCUIGestureVelocity(speed), thenHoldForDuration: 0)
            usleep(600_000); let turned = !state.hasPrefix(start)
            said.append("\(Int(dx)) at \(Int(speed)) from \(start): \(turned ? "turned" : "NOTHING")"); if !turned, dx >= 20 { failed += 1 }
        } } }
        for part in stride(from: 0, to: said.count, by: 8) { say("KNOB " + said[part..<min(said.count, part + 8)].joined(separator: "; ")) }
        shot("knob-after-slides")
        XCTAssertEqual(failed, 0, "slides over the knob's whole way or more that turn nothing")
    }
    /// The same slides on a switch of the system's, in its own Settings, to compare. Nothing is asserted.
    func testTheSystemsSwitch() {
        let system = XCUIApplication(bundleIdentifier: "com.apple.Preferences"); system.launch()
        func open(_ words: String) { for _ in 0..<4 { let c = system.descendants(matching: .any).matching(NSPredicate(format: "label == %@ AND (elementType == 9 OR elementType == 75)", words)).firstMatch; if c.exists, c.isHittable { c.tap(); sleep(2); return }; system.swipeUp(velocity: .slow); sleep(1) }; say("SYSTEM no \(words)") }
        open("General"); open("Keyboard")
        guard let s = system.switches.allElementsBoundByIndex.first(where: { $0.isHittable }) else { say("SYSTEM no switch"); shot("system"); return }
        var f = s.frame; if let inner = s.switches.allElementsBoundByIndex.first { f = inner.frame }
        say("SYSTEM the switch \(f) '\(s.label)'"); shot("system")
        let wide = min(f.width, 63), from = CGRect(x: f.maxX - wide - (f.width > 100 ? 16 : 0), y: f.minY, width: wide, height: f.height)
        for (dx, speed) in [(14.0, 400.0), (20, 400), (20, 1000), (20, 2000), (30, 2000)] {
            let before = s.value as? String ?? "", on = before == "1", p = CGPoint(x: on ? from.maxX - 14 : from.minX + 14, y: from.midY)
            system.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: p.x, dy: p.y)).press(forDuration: 0.05, thenDragTo: system.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: p.x + (on ? -dx : dx), dy: p.y)), withVelocity: XCUIGestureVelocity(speed), thenHoldForDuration: 0)
            usleep(800_000); say("SYSTEM \(Int(dx)) at \(Int(speed)): \(before) to \(s.value as? String ?? "")")
        }
        system.terminate()
    }
    /// The words and the grey name over the slider: which taps on them change the size.
    func testTheWordsAreNoControl() {
        launch(); openSettings(); let f = atRest(sizeSlider.element); var bad: [String] = []
        for x in [f.minX + 30, f.midX, f.maxX - 40] { for y in stride(from: CGFloat(4), through: 40, by: 6) {
            let start = x > f.midX ? 100 : 135
            sizeSlider.choose(start); until("\(start)", within: 3) { chosen == SizeSlider.names[start] }; usleep(300_000)
            tap(at: CGPoint(x: x, y: f.minY + y)); usleep(400_000)
            if chosen != SizeSlider.names[start] { bad.append("x \(Int(x - f.minX)) y \(Int(y)): \(chosen)"); if bad.count == 1 { shot("words-tapped") } }
        } }
        say("WORDS the slider's own room begins \(f.height - 56) points down; taps over it that changed the size: \(bad)")
        XCTAssertEqual(bad.count, 0, "taps on the words change the size")
    }
    /// Taps on the preview under the slider.
    func testThePreviewIsNoControl() {
        launch(); openSettings(); let f = atRest(sizeSlider.element); var bad: [String] = []
        for y in stride(from: CGFloat(2), through: 32, by: 6) {
            sizeSlider.choose(135); until("135", within: 3) { chosen == SizeSlider.names[135] }; usleep(300_000)
            tap(at: CGPoint(x: f.minX + 40, y: f.maxY + y)); usleep(400_000); if chosen != SizeSlider.names[135] { bad.append("\(Int(y)) under: \(chosen)") }
        }
        say("UNDER taps under the slider's foot that changed the size: \(bad)"); XCTAssertEqual(bad.count, 0)
    }
    /// The iPad's window made as narrow as it goes by its corner, then Settings in it.
    func testANarrowWindow() {
        launch(); let w = window; ToolWaits.off()
        for to in [CGPoint(x: 330, y: w.maxY - 200), CGPoint(x: 200, y: w.maxY - 200)] {
            knownWindow = nil; let v = window
            co(CGPoint(x: v.width - 5, y: v.height - 5)).press(forDuration: 0.3, thenDragTo: co(to), withVelocity: 500, thenHoldForDuration: 0.5); sleep(2)
            knownWindow = nil; say("NARROW the window is \(window)"); shot("narrow-\(Int(window.width))")
        }
        ToolWaits.on()
        guard window.width < w.width - 100 else { return say("NARROW the corner did not make it narrower") }
        openSettings(); shot("narrow-settings"); let f = sizeSlider.element.frame; say("NARROW slider \(f) in \(window), list \(settingsList)")
        co(CGPoint(x: f.maxX - 10, y: f.maxY - 28)).press(forDuration: 0.07); sleep(1); say("NARROW large A: \(chosen)"); XCTAssertEqual(chosen, "Medium 110%")
        XCTAssertEqual(layoutFaults().faults, []); say("NARROW row \(row.frame)"); shot("narrow-settings-110")
    }
    /// The device turns while the finger holds the handle, told from beside the drag.
    func testTheDeviceTurnsInADrag() {
        launch(); openSettings(); let s = sizeSlider, a = s.stop(100), b = s.stop(120); ToolWaits.off()
        let timer = Timer(timeInterval: 2, repeats: false) { _ in print("FINGER the timer turns the device"); XCUIDevice.shared.orientation = .landscapeLeft }
        RunLoop.main.add(timer, forMode: .common)
        let film = watching(after: 0.5) { co(a).press(forDuration: 0.1, thenDragTo: co(CGPoint(x: b.x + 14, y: b.y)), withVelocity: 200, thenHoldForDuration: 5) }
        let sizes = film.map { "\(Int($0.size.width))x\(Int($0.size.height))" }
        sleep(2); knownWindow = nil; say("TURN the pictures \(sizes.reduce(into: [String]()) { if $0.last != $1 { $0.append($1) } }), window \(window.size), \(chosen)")
        keep(film[film.count / 2], "turn-middle"); keep(film[film.count - 1], "turn-last"); keep(app.screenshot().image, "turn-after")
        let now = chosen; XCTAssertFalse(now.isEmpty)
        sizeSlider.choose(135); usleep(700_000); XCTAssertEqual(chosen, "Extra large 135%"); turn(.portrait); agree(135, "upright again")
    }
    /// Each tap counts, however quick.
    func testQuickTapsAreCounted() {
        launch(.keeping, environment: folder); bringRow()
        for n in [2, 3, 5, 7, 9] {
            let was = state.hasPrefix("On"); row.tap(withNumberOfTaps: n, numberOfTouches: 1); sleep(1); let now = state.hasPrefix("On")
            say("TAPS \(n) of the tool's: \(was) to \(now), \((was != now) == (n % 2 == 1) ? "all counted" : "ONE LOST")")
        }
        ToolWaits.off()
        for n in [3, 9] {
            let was = state.hasPrefix("On"), f = row.frame, c = co(CGPoint(x: f.midX, y: f.midY)), began = Date()
            for _ in 0..<n { c.press(forDuration: 0.03) }
            let took = Date().timeIntervalSince(began); sleep(1); let now = state.hasPrefix("On")
            say("TAPS \(n) apart in \(took) s: \(was) to \(now)"); XCTAssertEqual(was != now, true, "\(n) taps turn it")
        }
        ToolWaits.on()
    }
    /// All bytes of the app's own folder on the disk, wherever they lie: before, with the pictures, and after Off.
    func testOffGivesTheRoomBack() {
        func whole() -> (Int, Double, Int) {
            let me = URL(fileURLWithPath: NSHomeDirectory()).deletingLastPathComponent(), fm = FileManager.default; var n = 0, bytes = 0, large = 0
            for box in (try? fm.contentsOfDirectory(at: me, includingPropertiesForKeys: nil)) ?? [] {
                guard fm.fileExists(atPath: box.appendingPathComponent("tmp/site-test-\(folder["AM_SITE_TEST_ID"] ?? "")").path), let all = fm.enumerator(at: box, includingPropertiesForKeys: [.totalFileAllocatedSizeKey, .fileSizeKey]) else { continue }
                for case let f as URL in all { if let v = try? f.resourceValues(forKeys: [.totalFileAllocatedSizeKey, .fileSizeKey]) { n += 1; bytes += v.totalFileAllocatedSize ?? 0; if (v.fileSize ?? 0) == 450_000 { large += 1 } } }
            }
            return (n, Double(bytes) / 1_000_000, large)
        }
        launch(.keeping, server, environment: folder); bringRow(); sleep(8); let a = whole(); say("BYTES before: \(a)")
        tap(row, "the switch"); disk("on", within: 60) { $0 == 99 }; sleep(3); let b = whole(); say("BYTES on: \(b)"); shot("bytes-on")
        tap(row, "the switch"); disk("off", within: 20) { $0 == 0 }; sleep(3); let c = whole(); say("BYTES off: \(c)"); shot("bytes-off")
        XCTAssertGreaterThan(b.1 - a.1, 40, "the pictures take their room"); XCTAssertEqual(c.1, a.1, accuracy: 3, "off gives it back"); XCTAssertEqual(c.2, 0)
        app.terminate(); sleep(1); let d = whole(); say("BYTES after a quit: \(d)"); XCTAssertEqual(d.2, 0)
    }
}

/// With Bold Text and Reduce Motion on in the simulator.
final class BreakAids: BreakCase {
    func testBoldAndStill() {
        for size in [nil, "XXXL", "AccessibilityXXXL"] as [String?] {
            launch(textSize: size); let list = openSettings(), tag = size ?? "L"; shot("bold-\(tag)-0"); sizeSlider.choose(135); usleep(600_000); XCTAssertEqual(chosen, "Extra large 135%"); shot("bold-\(tag)-1")
            say("bold is \(UIAccessibility.isBoldTextEnabled), still is \(UIAccessibility.isReduceMotionEnabled)"); XCTAssertEqual(layoutFaults().faults, [])
            if size == nil {
                let s = sizeSlider, places = watching(after: 0.5) { s.choose(100) }.compactMap { handle(of: s, in: $0) }
                say("handle with Reduce Motion: \(places.map { Int($0) }) from \(s.stop(135).x) to \(s.stop(100).x)")
                XCTAssertEqual(places.filter { abs($0 - s.stop(100).x) > 3 && abs($0 - s.stop(135).x) > 3 }, []); s.drag(from: 100, to: 120, off: -10); XCTAssertEqual(chosen, "Large 120%")
            }
            let was = state; bring(row, "the switch", in: list); tap(row, "the switch"); until("turns", within: 4) { state != was }; shot("bold-\(tag)-2")
        }
    }
}

/// After an install over the build of main, on which a reader had chosen 135 percent and kept the gallery.
final class BreakUpdate: BreakCase {
    func testAfterTheUpdate() {
        launch(.keeping); openSettings(); shot("update-settings"); agree(135, "after the update")
        bring(row, "the switch", in: settingsList); sleep(1); say("after the update: \(state), \(trace)"); shot("update-switch"); XCTAssertTrue(state.hasPrefix("On"), "the kept gallery is On: \(state)")
        until("all is still there", within: 8) { trace.hasPrefix("whole") }
        closeSettings(); let m = openMenu(); bring(app.buttons["tile-2a"].firstMatch, "card 2a", in: m); usleep(500_000); shot("update-menu-cards")
        app.terminate(); launch(.keeping); openEssay(.toddler); shot("update-article")
        bringBack()
    }
    private func bringBack() { chooseTextSize(100); app.terminate(); launch(.keeping); bringRow(); tap(row, "the switch"); sleep(3); say("off: \(state), \(trace)"); XCTAssertTrue(trace.hasPrefix("part")) }
}
