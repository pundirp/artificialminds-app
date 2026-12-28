import XCTest

/// The app's opening, "One becomes three" (App/Support/Opening.swift). Under test the app opens without it, so every start here asks for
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
        until("the opening is over", within: 12) { any("app-trace-opening").label.contains("ended done") && any("app-trace-opening").label.contains("stands no") }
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

        eachLetterGivesUnderItsDot()

        if isPad { onItsSideItCoversTheTabsToo() }
    }

    /// The opening is stopped at five of its moments. Where the top of an i stands at rest there is paper while its dot presses it down: on
    /// the first i 43 milliseconds after its dot lands at 1273, on the last after 1298 and on the middle one after 1357. Before and at the
    /// end all three stand whole. The d beside them never moves: it says that the name is there. The numbers are places in the drawing of
    /// the name, 2203 by 276.
    private func eachLetterGivesUnderItsDot() {
        for (moment, gives) in [(1240, nil), (1316, 0), (1341, 2), (1400, 1), (1900, nil), (1273, nil), (1298, nil), (1357, nil), (1443, nil), (1618, nil), (1700, nil)] as [(Int, Int?)] {
            launch(.fresh, Self.asked + ["-uiTestingOpeningAt", "\(moment)"])
            let name = told().name, k = name.width / 2203
            XCTAssertGreaterThan(name.width, 100, "the app tells where its name stands")
            func ink(_ middle: Double) -> Double {
                share(of: CGRect(x: name.minX + (middle - 14) * k, y: name.minY + 114 * k, width: 28 * k, height: 16 * k)) { max($0, $1, $2) < 110 }
            }
            until("the letters show at \(moment)", within: 15) { ink(2025) > 0.8 }
            settledLook(name)
            if let cg = XCUIScreen.main.screenshot().image.cgImage {
                let z = CGFloat(cg.width) / window.width, r = name.insetBy(dx: -8, dy: -name.width * 0.2)
                if let cut = cg.cropping(to: CGRect(x: r.minX * z, y: r.minY * z, width: r.width * z, height: r.height * z)) {
                    let a = XCTAttachment(image: UIImage(cgImage: cut)); a.name = "opening-\(moment)"; a.lifetime = .keepAlways; add(a)
                }
            }
            if moment < 1900, gives == nil, moment != 1240 { continue }
            let i = [547, 981, 1664].map { ink($0) }
            say("the i's at \(moment): \(i)")
            for n in 0..<3 where gives == nil || gives == n {
                if gives == n { XCTAssertLessThan(i[n], 0.3, "at \(moment) i number \(n + 1) gives way under its dot") } else {
                    XCTAssertGreaterThan(i[n], 0.8, "at \(moment) i number \(n + 1) stands whole")
                }
            }
        }
        XCTFail("the pictures are kept")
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

    func testWhateverTheReaderDoesEndsItAtOnce() throws {
        ToolWaits.off()                      // else the tool waits for the slow opening to end before it taps, which a reader does not
        launch()
        let still = latest("with no opening")

        // Ten times as slow, so that a finger and a turn of the device fall in the middle of it on a busy Mac too.
        launch(.fresh, Self.slowly)
        sleep(4)                             // it plays for a while first, or one that starts again at the turn would look the same
        turn(.landscapeLeft)
        let whole = window
        let moving = latest("while the name is still coming")
        say(String(format: "Latest after %.2f s with no opening, %.2f s in the middle of one", still, moving))
        XCTAssertLessThan(moving, still + 0.8, "a tap waits for no opening")
        let cut = told()
        XCTAssertTrue(cut.ended.hasPrefix("a finger"), "the finger ends it, and not '\(cut.ended)'")
        XCTAssertGreaterThan(cut.of, 400, "it had played for a while")
        // It lags a little behind the time that went by: it skips nothing while the app is busy, as it is in a turn. One that starts again at
        // the turn has a third of that time.
        XCTAssertGreaterThan(Double(cut.at), Double(cut.of) * 0.7, "a turn does not start it again")
        XCTAssertEqual(cut.began, 1, "it began once")
        if cut.at < 2010 { XCTAssertEqual(cut.name.midY, whole.minY + whole.height * 0.47, accuracy: 3, "after the turn the name stands in the middle of the turned window") }
        if cut.at < 2010 { XCTAssertEqual(cut.name.midX, whole.midX, accuracy: 3, "and in its middle from side to side, also where an iPad has tabs beside Home") }
        XCTAssertFalse(cut.stands, "nothing of it is left")

        // An iPad has a trackpad and keys too.
        if isPad {
            turn(.portrait)
            launch(.fresh, Self.slowly)
            scrollByTrackpad(-120)
            endedBy("a scroll")
            try needsTheTestKeyboard()
            launch(.fresh, Self.slowly)
            press(.right)
            endedBy("a key")
        }
    }

    private func endedBy(_ what: String, file: StaticString = #filePath, line: UInt = #line) {
        until("\(what) ends the opening", file: file, line: line) { any("app-trace-opening").label.contains("ended \(what)") }
        XCTAssertFalse(told(file: file, line: line).stands, "nothing of it is left after \(what)", file: file, line: line)
    }
}
