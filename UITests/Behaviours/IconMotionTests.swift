import XCTest

/// Astra's icon motions. Each icon moves once, on the tap that already does its job. The tap waits for nothing, and with
/// Reduce Motion no icon moves. Every walk is made twice, without the motions and with them, and what the taps do must come
/// as soon. The app tells which icons moved and how many pictures of each it drew (`app-trace-icons`).
final class IconMotionTests: FingerCase {
    /// Taps and gives the seconds from the finger's lift until `done`. What the tool needs before it taps is left out: on a busy
    /// Mac that is up to three seconds, with the motions or without.
    private func seconds(to e: XCUIElement, _ what: String, file: StaticString = #filePath, line: UInt = #line, _ done: () -> Bool) -> Double {
        appears(e, what, file: file, line: line)
        atRest(e)
        tap(e, what, file: file, line: line)
        let began = Date()
        until("\(what) does its work", within: Self.patience, file: file, line: line, done)
        return Date().timeIntervalSince(began)
    }

    /// The icons that moved, in their order, with the pictures drawn of each. To be read on the tabs, with nothing over them.
    private func moved() -> [(icon: String, pictures: Int)] {
        sleep(2)
        let told = any("app-trace-icons")
        guard told.exists else { return [] }
        return told.label.components(separatedBy: ", ").compactMap {
            let w = $0.split(separator: " ")
            return w.count == 3 ? (String(w[0]), Int(w[1]) ?? 0) : nil
        }
    }

    /// Makes the walk still and then moving: it starts the app with the switches it is given. `icons`: what moves in it, once
    /// for each tap. `least`: the pictures that each must have drawn.
    private func twice(_ icons: [String], least: Int = 3, file: StaticString = #filePath, line: UInt = #line, _ walk: ([String]) -> [Double]) {
        var times: [[Double]] = []
        for still in [true, false] {
            ToolWaits.off()                      // the tool waits for a motion to end before its next step, a reader does not
            times.append(walk(still ? ["-uiTestingReduceMotion"] : []))
            let seen = moved()
            say("\(still ? "still" : "moving"): \(times.last!.map { String(format: "%.2f", $0) }) s, \(seen.map { "\($0.icon) \($0.pictures)" })")
            XCTAssertEqual(seen.map(\.icon), still ? [] : icons, still ? "with Reduce Motion no icon moves" : "each tap moves its icon once", file: file, line: line)
            for s in seen { XCTAssertGreaterThanOrEqual(s.pictures, least, "\(s.icon) is seen to move", file: file, line: line) }
        }
        guard times.count == 2, times[0].count == times[1].count else { return XCTFail("the two walks differ", file: file, line: line) }
        for (k, (still, moving)) in zip(times[0], times[1]).enumerated() {
            XCTAssertLessThan(moving, still + 0.8, "tap \(k + 1) waits for no motion", file: file, line: line)
        }
    }

    /// The four tabs, the drawn name, Search and Share in the bar, Load more and Settings in the Menu, Send a message in Settings, and the point beside Read. An iPad's floating bar
    /// has no icons, so nothing of it moves there. The lens of Search looks left and right when the last result goes, and not before.
    func testATappedIconMovesOnceAndTheTapWaitsForNothing() {
        let names = ["Latest", "Gallery", "Experiments", "Home", "Latest"]
        let tabs = isPad ? [] : names.map { "am-\($0.lowercased())-current" }
        twice(tabs + ["juggle", "am-search", "lens", "am-share", "am-chevron-down", "am-settings", "am-open-external", "am-chevron-right"], least: 1) {
            launch(.fresh, $0)
            var times = names.map { name in seconds(to: tab(name), "the \(name) tab") { tab(name).isSelected } }
            times.append(seconds(to: inFront(app.buttons.matching(identifier: "bar-title")), "the name in the bar") { tab("Home").isSelected })
            sleep(1)                         // Home's name juggles, and Search would end it

            let field = app.textFields["search-field"].firstMatch, heading = any("share-heading"), row = found("search-row")
            times.append(seconds(to: inFront(buttons("Search")), "Search in the bar") { field.exists })
            typeWords("shirt", into: field, "the search field")
            appears(row, "results")
            typeWords("qqq", into: field, "the search field")
            goes(row, "the results")
            sleep(1)
            closeSearch()
            times.append(seconds(to: inFront(buttons("Share")), "Share in the bar") { heading.exists })
            atRest(heading)
            tap(any("share-close"), "Close in the share panel")
            goes(heading, "the share panel")

            let list = openMenu(), more = app.buttons["menu-more"].firstMatch, settings = app.buttons["menu-settings"].firstMatch
            bring(more, "Load more", in: list)
            times.append(seconds(to: more, "Load more") { !more.exists && app.buttons["tile-10"].exists })
            bring(settings, "Settings in the Menu", in: list)
            times.append(seconds(to: settings, "Settings in the Menu") { any("settings-title").exists })
            atRest(any("settings-title"))
            let message = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Send a message'")).firstMatch
            let told = app.staticTexts.matching(NSPredicate(format: "identifier == 'settings-trace' AND label CONTAINS 'send a message'")).firstMatch
            bring(message, "Send a message", in: settingsList)
            times.append(seconds(to: message, "Send a message") { told.exists })
            closeSettings()

            let read = openCard(.likelyStory)
            bring(read, "the open card's Read")
            times.append(seconds(to: read, "Read") { app.readerLogo.exists })
            pageShown(.likelyStory)
            leaveTheReader()
            return times
        }
        launch()
        XCTAssertTrue(moved().isEmpty, "no icon moves without a tap")
    }

    /// The logo sinks under a finger and is at rest after it, with Reduce Motion it is paler, and at rest it is the drawing alone.
    func testTheLogoIsPressedLikeAStampAndComesToRest() {
        for still in [false, true] { theLogoIsPressedLikeAStamp(still: still) }
        theLogoIsPressedLikeAStamp(still: true, motionComesBack: true)
        theLogoAtRestIsTheDrawingAlone()
    }

    /// At rest the logo is drawn as if nothing could press it, to the pixel, also at a text size that sets its drawing between two of them.
    private func theLogoAtRestIsTheDrawingAlone(line: UInt = #line) {
        var seen: [(place: CGRect, look: Look)] = []
        for switches in [[], ["-uiTestingForce", "PLAINNAME"]] {
            launch(.fresh, switches, textSize: "XL")
            let f = atRest(app.buttons["bar-title"].firstMatch).insetBy(dx: -2, dy: 0).integral
            settledLook(f)
            seen.append((f, pixels(f, in: XCUIScreen.main.screenshot().image)))
        }
        let off = seen[0].look.differs(from: seen[1].look)
        say("the logo at rest, beside the drawing alone: \(off) of its pixels are another shade")
        XCTAssertEqual(seen[0].place, seen[1].place, "both stand in one place", line: line)
        XCTAssertLessThan(off, Self.sameLook, "the logo at rest is the drawing alone", line: line)
    }

    /// A finger rests on the logo of Latest for two seconds and a half and then slides off. While it rests the whole name stands lower: where its
    /// tallest letters begin there is paper. With Reduce Motion it keeps its place and is paler. Then it is at rest as before, and nobody went Home.
    /// `motionComesBack`: Reduce Motion is switched off while the finger rests on it.
    private func theLogoIsPressedLikeAStamp(still: Bool, motionComesBack: Bool = false, line: UInt = #line) {
        let when = still ? motionComesBack ? "with Reduce Motion, which goes off meanwhile" : "with Reduce Motion" : "under a finger"
        launch(.fresh, (still ? ["-uiTestingReduceMotion"] : []) + (motionComesBack ? ["-uiTestingForce", "STILLENDS"] : []))
        goTo("Latest")
        let f = atRest(inFront(app.buttons.matching(identifier: "bar-title"))), h = f.width * 276 / 2203, top = f.midY - h / 2
        let name = CGRect(x: f.minX, y: top, width: f.width, height: h), tops = CGRect(x: f.minX, y: top, width: f.width, height: h / 10)
        func dark(_ part: CGRect, _ shot: UIImage) -> Double { share(of: part, in: shot) { max($0, $1, $2) < 100 } }
        func drawn(_ part: CGRect, _ shot: UIImage) -> Double { share(of: part, in: shot) { max($0, $1, $2) < 170 } }
        let rest = settledLook(name.insetBy(dx: -2, dy: -4)), first = XCUIScreen.main.screenshot().image
        XCTAssertGreaterThan(drawn(tops, first), 0.007, "the tallest letters begin at the name's top", line: line)
        let film = watching { drag(readable.height * 0.4, from: CGPoint(x: f.midX, y: f.midY), rest: 2.5) }
        let seen = film.map { [drawn(tops, $0), dark(name, $0), drawn(name, $0)] }
        say("the logo \(when): \(seen.map { $0.map { String(format: "%.3f", $0) }.joined(separator: " ") })")
        XCTAssertGreaterThan(film.count, 3, "the press is on film", line: line)
        if still {
            XCTAssertTrue(seen.contains { $0[1] == 0 && $0[2] > 0.1 }, "\(when) the name is paler while a finger is on it", line: line)
            XCTAssertTrue(seen.allSatisfy { $0[0] > 0.007 }, "\(when) it keeps its place", line: line)
        } else {
            XCTAssertTrue(seen.contains { $0[0] == 0 && $0[1] > dark(name, first) }, "\(when) the name sinks and has more ink", line: line)
        }
        XCTAssertLessThan(settledLook(name.insetBy(dx: -2, dy: -4)).differs(from: rest), Self.sameLook, "\(when), and off it again, the name is at rest as before", line: line)
        XCTAssertTrue(tab("Latest").isSelected, "a finger that slides off the logo goes nowhere", line: line)
    }

    /// Contents in the reader's bar and in the Menu, the arrow back, the two arrows under a picture, and the save that starts.
    func testTheIconsOverAPageMoveAndActAtOnce() {
        twice((isPad ? [] : ["am-latest-current"]) + ["am-contents", "am-contents", "am-chevron-left"] + (isPad ? [] : ["am-gallery-current"]) + ["am-next", "am-back", "am-download"], least: 1) {
            launch(.fresh, $0 + [Self.namedPictures])
            var times: [Double] = []
            openEssay(.law)
            let list = app.scrollViews["contents-list"].firstMatch, bar = app.buttons["Contents"].firstMatch
            func close() { if !isPad { tap(inFront(buttons("Close")), "Close in Contents"); goes(list, "Contents, after Close") } }
            // On an iPad the column stands open: the bar closes it, the Menu opens it.
            times.append(seconds(to: bar, "Contents in the bar") { list.exists != isPad })
            close()
            openMenu()
            times.append(seconds(to: app.buttons["menu-contents"].firstMatch, "Contents in the Menu") { list.exists })
            close()
            let back = app.buttons["reader-back"].firstMatch
            times.append(seconds(to: back, "the arrow back") { !back.exists || !back.isHittable })
            goes(app.readerLogo, "the article, after the arrow back")

            guard let _ = openAPicture() else { return times }
            let n = placeInCollection()
            times.append(seconds(to: arrow("Next"), "the arrow to the next picture") { placeInCollection() == n + 1 })
            sleep(1)
            times.append(seconds(to: arrow("Previous"), "the arrow to the picture before") { placeInCollection() == n })
            tap(inFront(buttons("More")), "More")
            sleep(1)                         // the menu grows out of its button, and takes no tap until it is whole
            tap(app.buttons["Save to Photos"].firstMatch, "Save to Photos")
            allowIfTheSystemAsks(within: 3)
            closeThePicture()
            return times
        }
    }
}
