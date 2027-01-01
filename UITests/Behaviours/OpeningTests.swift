import XCTest

/// The app's opening, "Trampoline" (App/Support/Opening.swift). Under test the app opens without it, so every start here asks for
/// it. The app tells how often it began, how it ended, where it last drew the name and whether its view still stands in the window.
final class OpeningTests: FingerCase {
    private static let asked = ["-uiTestingForce", "OPENING"], slowly = ["-uiTestingForce", "OPENING,SLOWOPENING"]

    private struct Told { var began = -1, ended = "", at = 0, of = 0, stands = true, address = false, name = CGRect.null }

    /// To be read on the tabs, with nothing over them.
    private func told(file: StaticString = #filePath, line: UInt = #line) -> Told {
        let label = any("app-trace-opening")
        appears(label, "what the app tells of its opening", file: file, line: line)
        let parts = label.label.components(separatedBy: "; ").map { $0.components(separatedBy: " ") }
        guard parts.count == 6, parts[1].count > 1, let n = Int(parts[0][1]) else { XCTFail("the app tells '\(label.label)'", file: file, line: line); return Told() }
        let f = parts[3].dropFirst().compactMap { Double($0) }
        say(label.label)
        let ends = parts[1].compactMap { Int($0) }
        return Told(began: n, ended: parts[1].dropFirst().joined(separator: " "), at: ends.first ?? 0, of: ends.last ?? 0, stands: parts[2].last == "yes", address: parts[5].last == "yes",
                    name: f.count == 4 ? CGRect(x: f[0], y: f[1], width: f[2], height: f[3]) : .null)
    }

    private func neverBegan(_ when: String, file: StaticString = #filePath, line: UInt = #line) {
        let t = told(file: file, line: line)
        XCTAssertEqual(t.began, 0, "no opening \(when)", file: file, line: line)
        XCTAssertFalse(t.stands, "nothing of an opening stands over Home \(when)", file: file, line: line)
    }

    /// Seconds from the finger's lift until Latest is chosen.
    private func latest(_ what: String) -> Double {
        tap(tab("Latest"), "the Latest tab \(what)")
        let began = Date()
        until("Latest is chosen \(what)") { tab("Latest").isSelected }
        return Date().timeIntervalSince(began)
    }

    func testItPlaysOnceOnAColdLaunchToHomeAndNotOtherwise() {
        // A cold launch to Home: once, to its end, with the name where the bar has it and nothing left over Home.
        launch(.keeping, Self.asked)
        let trace = any("app-trace-opening")
        var lastTrace = "no record"
        until("the opening is over, last observation: \(lastTrace)", within: 12) {
            lastTrace = trace.exists ? trace.label : "no record"
            return lastTrace.contains("ended done") && lastTrace.contains("stands no")
        }
        let first = told(), bar = inFront(app.buttons.matching(identifier: "bar-title")), f = atRest(bar)
        XCTAssertEqual(first.began, 1, "it plays once")
        XCTAssertFalse(first.address, "the app was started by hand")
        XCTAssertEqual(first.name.minX, f.minX, accuracy: 1, "the name ends on the bar's own, from the left")
        XCTAssertEqual(first.name.width, f.width, accuracy: 1, "as wide")
        XCTAssertEqual(first.name.midY, f.midY, accuracy: 1, "at its height")
        let room = f.insetBy(dx: -4, dy: 0), after = settledLook(room)
        XCTAssertGreaterThan(after.ink, 0.02, "the bar has its name")
        goTo("Latest")
        XCTAssertLessThan(settledLook(room).differs(from: after), Self.sameLook, "one name, as on a tab that no opening ever covered")
        goTo("Home")

        // Back from another app: this one was not quit, so there is nothing to open.
        leaveAndReturn()
        sleep(1)
        let warm = told()
        XCTAssertEqual(warm.began, 1, "a warm return does not play it again")
        XCTAssertFalse(warm.stands, "nor leaves anything over Home")

        // After a quit in an essay the essay comes back, with no opening before it.
        openEssay(.law)
        quitAndComeBack(Self.asked)
        pageShown(.law, within: Self.patienceAtStart)
        leaveTheReader()
        neverBegan("when an essay comes back")

        launch(.fresh, Self.asked, at: Self.site + "did-ai-write-this/a-likely-story.html")
        pageShown(.likelyStory, within: Self.patienceAtStart)
        leaveTheReader()
        neverBegan("when a link starts the app")
        XCTAssertTrue(told().address, "the app knew of the link before its first picture, and not only once the link was handed to it")

        launch(.fresh, Self.asked + ["-uiTestingReduceMotion"])
        neverBegan("with Reduce Motion")

        // A reader who leaves while the app still loads finds Home on the way back, and no opening.
        launch(.comingBack, ["-uiTestingForce", "OPENING,SLOWSTART"])
        until("the opening is under way") { any("app-trace-opening").label.hasPrefix("began 1") }
        leaveAndReturn()
        sleep(1)
        let left = told()
        XCTAssertTrue(left.ended.hasPrefix("away"), "leaving while the app loads ends it, and not '\(left.ended)'")
        XCTAssertEqual(left.began, 1, "it does not begin again on the way back")
        XCTAssertFalse(left.stands, "nothing of it stands over Home then")
    }

    /// The opening told to stop at a moment before the lift: its clock stands there. A dot that still moves can change less than 0.2
    /// percent of what is looked at, so a picture that seems at rest does not say that the opening has stopped.
    private func waitForTheStop(at moment: Int, file: StaticString = #filePath, line: UInt = #line) -> (clock: XCUIElement, goal: String) {
        let clock = any("app-trace-arrival"), goal = "arrival \(3120 + moment)"
        var observed = "no frame"
        until("freeze at \(goal), saw \(observed)", within: 12, file: file, line: line) {
            observed = clock.exists ? clock.label : "no frame"
            return observed == goal
        }
        return (clock, goal)
    }

    /// The opening is stopped at five of its moments. Where the top of an i stands at rest there is paper while its dot presses it down: on
    /// the first i 43 milliseconds after its dot lands at 2445, on the last after 2475 and on the middle one after 2565. Before and at the
    /// end all three stand whole. The d beside them never moves: it says that the name is there. The numbers are places in the drawing of
    /// the name, 2203 by 276.
    func testEachLetterGivesUnderItsDot() {
        for (moment, gives) in [(-730, nil), (-632, 0), (-602, 2), (-512, 1), (-17, nil)] as [(Int, Int?)] {
            launch(.fresh, Self.asked + ["-uiTestingOpeningAt", "\(moment)"])
            let (clock, goal) = waitForTheStop(at: moment)
            let name = told().name, k = name.width / 2203
            XCTAssertGreaterThan(name.width, 100, "the app tells where its name stands")
            func ink(_ middle: Double) -> Double {
                share(of: CGRect(x: name.minX + (middle - 14) * k, y: name.minY + 114 * k, width: 28 * k, height: 16 * k)) { max($0, $1, $2) < 110 }
            }
            until("the letters show at \(moment)", within: 15) { ink(2025) > 0.8 }
            settledLook(name)
            let i = [547, 981, 1664].map { ink($0) }
            XCTAssertEqual(clock.label, goal, "the requested frame is held")
            say("the i's at \(moment): \(i)")
            for n in 0..<3 where gives == nil || gives == n {
                if gives == n { XCTAssertLessThan(i[n], 0.3, "at \(moment) i number \(n + 1) gives way under its dot") } else {
                    XCTAssertGreaterThan(i[n], 0.8, "at \(moment) i number \(n + 1) stands whole")
                }
            }
        }
        if isPad { onItsSideItCoversTheTabsToo() }
    }

    /// On its side an iPad has the system's column of tabs beside Home. The opening is white over it as well, its drop and its name keep
    /// to the middle of the window, and Home is red in the column from the moment that the white draws up from it. Ten times as slow.
    private func onItsSideItCoversTheTabsToo() {
        turn(.landscapeLeft)
        launch(.fresh, Self.slowly)
        let all = window, column = all.insetBy(dx: 0, dy: 40).divided(atDistance: 180, from: .minXEdge).slice
        for moment in 1...4 {
            let now = told(), white = share(of: column, in: XCUIScreen.main.screenshot().image) { min($0, $1, $2) > 247 }
            say("on its side, moment \(moment): \(white) of the column is white")
            XCTAssertEqual(now.ended, "not", "the opening plays at moment \(moment)")
            XCTAssertGreaterThan(white, 0.999, "at moment \(moment) the opening is white over the column of tabs too")
            XCTAssertEqual(now.name.midX, all.midX, accuracy: 1, "at moment \(moment) the drop and the name keep to the window's middle")
            sleep(2)
        }
        let film = watching(after: 1) { until("the opening is over", within: 40) { any("app-trace-opening").label.contains("ended done") } }
        // The chosen row's ground, right of its name.
        let row = atRest(tab("Home")), ground = row.insetBy(dx: row.width / 5, dy: row.height * 0.4).divided(atDistance: row.width / 5, from: .maxXEdge).slice
        XCTAssertTrue(row.width < 400 && row.midX < all.midX, "the column of tabs stands beside Home, with Home in it at \(row)")
        let grey = film.map { share(of: ground, in: $0) { r, g, _ in g < 225 && r - g < 15 } }, red = film.map { share(of: ground, in: $0) { r, g, _ in r - g > 90 } }
        say("the chosen row in \(film.count) pictures: grey in \(grey.filter { $0 > 0.05 }.count), red in \(red.filter { $0 > 0.9 }.count), first at \(red.firstIndex { $0 > 0.9 } ?? -1)")
        XCTAssertEqual(film.first.map { share(of: ground, in: $0) { min($0, $1, $2) > 247 } } ?? 0, 1, accuracy: 0.01, "the film begins with the column still white")
        XCTAssertGreaterThan(film.count, 20, "the opening is on film to its end")
        XCTAssertGreaterThan(red.last ?? 0, 0.9, "Home is red in the column at the end")
        XCTAssertEqual(grey.max() ?? 1, 0, accuracy: 0.05, "Home is never grey there first")
        turn(.portrait)
    }

    /// A small part of the screen to look at, by its middle and how far it reaches.
    private func square(_ x: CGFloat, _ y: CGFloat, _ reach: CGFloat) -> CGRect { CGRect(x: x - reach, y: y - reach, width: 2 * reach, height: 2 * reach) }

    /// The television that comes before the drop, stopped at key moments. Under test it lies where the reader's lies, and the numbers
    /// are places in its drawing of 1024 by 1024, whose initial placement matches the launch screen.
    func testItBeginsWithTheTelevisionOfTheIcon() {
        let red = { (r: Int, g: Int, b: Int) in r > 90 && r - max(g, b) > 70 }, cream = { (r: Int, g: Int, b: Int) in min(r, g) > 120 }, dark = { (r: Int, g: Int, b: Int) in max(r, g, b) < 60 }
        func stands(_ moment: Int) -> (all: CGRect, shot: UIImage) {
            launch(.fresh, Self.asked + ["-uiTestingOpeningAt", "\(moment)"])
            let (clock, goal) = waitForTheStop(at: moment)
            let all = window
            settledLook(all)
            XCTAssertEqual(clock.label, goal, "the requested frame is held")
            XCTAssertEqual(told().ended, "not", "the opening stands at \(moment)")
            return (all, XCUIScreen.main.screenshot().image)
        }
        /// The window's corners, clear of the clock and of the bar for the thumb.
        func corners(_ all: CGRect) -> [CGRect] {
            [all.minX + 12, all.maxX - 12].flatMap { x in [all.minY + 82, all.maxY - 48].map { square(x, $0, 12) } }
        }
        for (moment, up) in [(-3120, false), (-2610, true)] {
            let (all, shot) = stands(moment)
            let scale = min(all.width/390, all.height/810, 1.9)
            let k = (up ? 450 * scale : min(all.width*1.235536,all.height*1.086076)) / 1024
            let centerY = up ? all.midY - 173*scale : all.minY + all.height*0.49
            func share(_ x: Double, _ y: Double, _ holds: (Int, Int, Int) -> Bool) -> Double {
                self.share(of: square(all.midX + (x - 512) * k, centerY + (y - 512) * k, 8 * k), in: shot, holds)
            }
            say("at \(moment): the corners are red in \(corners(all).map { self.share(of: $0, in: shot, red) }), the eye \(share(255, 384, cream)) and \(share(302, 430, cream))")
            for r in corners(all) { XCTAssertGreaterThan(self.share(of: r, in: shot, red), 0.95, "at \(moment) the television's red goes to the window's corner at \(r)") }
            for (x, y) in [(401.0, 903.0), (510, 868), (619, 901)] { XCTAssertGreaterThan(share(x, y, dark), 0.95, "at \(moment) a hole is where the drawing has it") }
            XCTAssertGreaterThan(share(up ? 255 : 302, up ? 384 : 430, cream), 0.95, "at \(moment) the eyes are \(up ? "up" : "at rest")")
            XCTAssertGreaterThan(share(up ? 302 : 255, up ? 430 : 384, dark), 0.95, "at \(moment) the pupils are \(up ? "up" : "at rest")")
        }
        // At full sag the cord carries all three dots, on white.
        let (all, shot) = stands(-1690)
        let s = min(all.width/390,all.height/810,1.9)
        for dx in [-84.0,0,84] {
            let y = all.midY + (dx == 0 ? 243 : 232.5)*s
            XCTAssertGreaterThan(share(of:square(all.midX+dx*s,y,4*s),in:shot,dark),0.95,"three separate dots on the trampoline")
        }
        // On each side of the middle dot the bare cord passes through this strip at full sag.
        // Its two-point stroke covers about half a four-point strip before antialiasing.
        for dx in [-42.0, 42.0] {
            let strip = CGRect(x: all.midX + (dx-5)*s, y: all.midY + 250.6*s, width: 10*s, height: 4*s)
            XCTAssertGreaterThan(share(of: strip, in: shot) { max($0,$1,$2) < 170 }, 0.18, "the bent cord is visible between dots")
        }
        for corner in corners(all) { XCTAssertGreaterThan(share(of:corner,in:shot) { min($0,$1,$2)>247 },0.95,"white reaches every corner") }
        let last = stands(-1), room = last.all.insetBy(dx: 0, dy: 60), end = look(room, in: last.shot), drop = look(room, in: stands(0).shot)
        XCTAssertEqual(last.all, all, "the window is the same at both stops")
        let unit = 309*s/2203
        for dx in [547.0,981,1664] {
            let y = all.midY+18*s+53*unit
            XCTAssertGreaterThan(share(of:square(all.midX+(dx-1101.5)*unit,y,6*unit),in:last.shot,dark),0.95,"each letter keeps its dot at \(dx) in \(all.size)")
        }
        say("the end of the television and the drop differ in \(drop.differs(from: end)) of their points")
        XCTAssertGreaterThan(share(of: room, in: last.shot) { max($0, $1, $2) < 60 }, 0.0005, "the drop is there")
        XCTAssertGreaterThan(share(of: room, in: last.shot) { min($0, $1, $2) > 247 }, 0.97, "on white")
        XCTAssertLessThan(drop.differs(from: end), 0.0003, "the three seated dots meet the bar lift exactly")
    }

    func testWhateverTheReaderDoesEndsItAtOnce() throws {
        // Scratch: does a trackpad scroll move Home at all, with and without an opening before it?
        if isPad {
            launch()
            for side in [UIDeviceOrientation.landscapeLeft, .portrait] {
                for opening in [false, true] {
                    turn(side)
                    launch(.fresh, opening ? Self.slowly : [])
                    let b = any("band-1"), r = atRest(b)
                    if opening { scrollByTrackpad(-120, in: r.intersection(window)); sleep(2) }
                    for (dy, name, part) in [(-120.0, "band", r.intersection(window)), (-400, "band", r.intersection(window)), (-120, "readable", readable), (-400, "readable", readable), (-400, "right", CGRect(x: window.maxX - 300, y: window.midY, width: 200, height: 200))] {
                        let was = b.frame.midY
                        scrollByTrackpad(CGFloat(dy), in: part); sleep(2)
                        say("SCRATCH side \(side.rawValue) opening \(opening) scroll \(dy) in \(name) at \(part.midX),\(part.midY): \(was) to \(b.frame.midY), window \(window), \(any("app-trace-opening").label)")
                    }
                    flick(); sleep(2)
                    say("SCRATCH after a finger's flick: \(b.frame.midY)")
                }
            }
            return
        }
        ToolWaits.off()                      // else the tool waits for the slow opening to end before it taps, which a reader does not
        launch()
        let still = latest("with no opening")

        // Ten times as slow, so that a finger and a turn of the device fall in the middle of it on a busy Mac too.
        launch(.fresh, Self.slowly)
        sleep(4)                             // it plays for a while first, or one that starts again at the turn would look the same
        turn(.landscapeLeft)
        let whole = window
        tap(tab("Latest"), "Latest beneath the bouncing dots")
        let skipped = Date()
        until("the first tap removes the white cover") { any("app-trace-opening").label.contains("stands no") }
        XCTAssertLessThan(Date().timeIntervalSince(skipped), still + 0.8, "a tap waits for no opening")
        let cut = told()
        XCTAssertTrue(cut.ended.hasPrefix("a finger"), "the finger ends it, and not '\(cut.ended)'")
        XCTAssertLessThan(cut.at, 0, "the finger landed during the bounce")
        XCTAssertGreaterThanOrEqual(cut.at, -1940, "the television had cleared")
        sleep(1)
        XCTAssertFalse(tab("Latest").isSelected, "a tap on white cannot select the hidden tab")
        XCTAssertTrue(tab("Home").isSelected)
        _ = latest("with the white cover dismissed")
        XCTAssertGreaterThan(cut.of, 400, "it had played for a while")
        // It lags a little behind the time that went by: it skips nothing while the app is busy, as it is in a turn. One that starts again at
        // the turn has a third of that time.
        XCTAssertGreaterThan(Double(cut.at < 0 ? cut.at + 1940 : cut.at), Double(cut.of) * 0.7, "a turn does not start it again")
        XCTAssertEqual(cut.began, 1, "it began once")
        if cut.at < 2010 { XCTAssertEqual(cut.name.midY, whole.midY + 37.35 * min(whole.width/390, whole.height/810, 1.9), accuracy: 3, "after the turn the name stands in the middle of the turned window") }
        if cut.at < 2010 { XCTAssertEqual(cut.name.midX, whole.midX, accuracy: 3, "and in its middle from side to side, also where an iPad has tabs beside Home") }
        XCTAssertFalse(cut.stands, "nothing of it is left")

        // The same while the television stands there. It fills the window that the reader has turned.
        turn(.portrait)
        let television = Self.asked + ["-uiTestingOpeningAt", "-2750"]
        launch(.fresh, television)
        turn(.landscapeLeft)
        for x in [window.minX + 12, window.maxX - 12] {
            until("the television reaches the turned window's edge") { share(of: square(x, window.midY, 12)) { r, g, b in r > 60 && r - max(g, b) > 40 } > 0.9 }
        }
        tap(tab("Latest"), "the Latest tab under the television")
        endedBy("a finger at -2750")
        sleep(1)
        XCTAssertFalse(tab("Latest").isSelected, "a tap on the television does nothing on the Home that it hides")
        _ = latest("once the television is gone")

        // Freeze during the lift. This very first tap must still reach Latest.
        launch(.fresh, Self.asked + ["-uiTestingOpeningAt", "350"])
        until("the name has started to lift") {
            any("app-trace-arrival").label == "lifting"
        }
        let moving = latest("during the lift")
        say(String(format: "Latest after %.2f s without the opening, %.2f s during the lift", still, moving))
        XCTAssertLessThan(moving, still + 0.8, "a tap after the lift starts waits for no opening")
        endedBy("a finger")
        XCTAssertGreaterThanOrEqual(told().at, 2010)

        // An iPad has a trackpad and keys too.
        if isPad {
            turn(.portrait)
            launch(.fresh, television)
            scrollByTrackpad(-120)
            endedBy("a scroll at -2750")
            turn(.landscapeLeft)             // upright a large iPad shows all of Home, and no scroll moves it
            launch(.fresh, Self.slowly)
            let first = any("band-1")
            let before = atRest(first)
            XCTAssertTrue(window.intersects(before), "the first band is in reach")
            scrollByTrackpad(-120, in: before.intersection(window))
            endedBy("a scroll")
            sleep(1)
            XCTAssertLessThan(told().at, 0, "the scroll came before the lift")
            XCTAssertEqual(atRest(first).midY, before.midY, accuracy: 1, "scrolling white did not move Home")
            scrollByTrackpad(-120, in: before.intersection(window))
            until("the same scroll moves Home that can be seen") { first.frame.midY < before.midY - 20 }
            turn(.portrait)
            try needsTheTestKeyboard()
            launch(.fresh, Self.slowly)
            press(.right)
            endedBy("a key")
            launch(.fresh, television)
            press(.right)
            endedBy("a key at -2750")
        }
    }

    private func endedBy(_ what: String, file: StaticString = #filePath, line: UInt = #line) {
        until("\(what) ends the opening", file: file, line: line) { any("app-trace-opening").label.contains("ended \(what)") }
        XCTAssertFalse(told(file: file, line: line).stands, "nothing of it is left after \(what)", file: file, line: line)
    }
}
