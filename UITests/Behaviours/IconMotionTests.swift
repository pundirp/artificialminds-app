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
