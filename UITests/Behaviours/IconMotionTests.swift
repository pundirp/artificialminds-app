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

    /// The four tabs. An iPad's floating bar has no icons, so nothing moves there.
    func testATappedTabMovesItsIconAndOpensAtOnce() {
        let names = ["Latest", "Gallery", "Experiments", "Home"]
        twice(isPad ? [] : names.map { "am-\($0.lowercased())-current" }) {
            launch(.fresh, $0)
            return names.map { name in seconds(to: tab(name), "the \(name) tab") { tab(name).isSelected } }
        }
        launch()
        XCTAssertTrue(moved().isEmpty, "no icon moves without a tap")
    }

    /// Load more and Settings in the Menu, and the two rows of Settings that lead out of it.
    func testTheMenuAndSettingsMoveTheirIconsAndOpenAtOnce() {
        twice(["am-chevron-down", "am-settings", "am-open-external", "am-chevron-right", "logo"]) {
            launch(.fresh, $0)
            var times: [Double] = []
            var list = openMenu()
            let more = app.buttons["menu-more"].firstMatch, row = app.buttons["menu-settings"].firstMatch
            bring(more, "Load more", in: list)
            times.append(seconds(to: more, "Load more") { !more.exists && app.buttons["tile-10"].exists })
            bring(row, "Settings in the Menu", in: list)
            times.append(seconds(to: row, "Settings in the Menu") { any("settings-title").exists })
            atRest(any("settings-title"))
            list = settingsList
            let message = buttons("Send a message, Opens in Safari").firstMatch.exists ? buttons("Send a message, Opens in Safari").firstMatch : buttons("Send a message").firstMatch
            bring(message, "Send a message", in: list)
            let told = app.staticTexts.matching(NSPredicate(format: "identifier == 'settings-trace' AND label CONTAINS 'send a message'")).firstMatch
            times.append(seconds(to: message, "Send a message") { told.exists })
            let about = buttons("About Artificial Minds").firstMatch
            bring(about, "About in Settings", in: list)
            times.append(seconds(to: about, "About in Settings") { app.readerLogo.exists })
            articleShown("About")
            tap(app.readerLogo, "the logo")
            goes(app.readerLogo, "About, after a tap on the logo")
            return times
        }
    }

    /// Contents in the reader's bar and in the Menu, and the arrow back. The Menu marks the open article by a folded corner.
    func testTheReadersIconsMoveAndActAtOnce() {
        twice((isPad ? [] : ["am-latest-current"]) + ["am-contents", "am-contents", "am-chevron-left"] + (isPad ? [] : ["am-home-current"])) {
            launch(.fresh, $0)
            var times: [Double] = []
            openEssay(.law)
            let list = app.scrollViews["contents-list"].firstMatch, bar = app.buttons["Contents"].firstMatch
            if isPad {                               // the column stands open there: the bar closes it, the Menu opens it
                times.append(seconds(to: bar, "Contents in the bar") { !list.exists })
            } else {
                times.append(seconds(to: bar, "Contents in the bar") { list.exists })
                tap(inFront(buttons("Close")), "Close in Contents")
                goes(list, "Contents, after Close")
            }
            openMenu()
            let mine = atRest(app.buttons["tile-" + Essay.law.id].firstMatch), other = atRest(app.buttons["tile-1"].firstMatch)
            sleep(1)
            // The card's margins are the website's: 0.3 of its letter at the side and 0.4 over the picture on a phone, 0.4 on an iPad.
            func corner(_ f: CGRect) -> Double { look(CGRect(x: f.maxX - (isPad ? 7 : 5) - 15, y: f.minY + 7, width: 14, height: 14)).ink }
            say("ink in the corner: \(corner(mine)) on the open article's card, \(corner(other)) on another's")
            XCTAssertGreaterThan(corner(mine), 0.3, "the open article's card has its corner folded over")
            XCTAssertLessThan(corner(other), 0.1, "another card has not")
            times.append(seconds(to: app.buttons["menu-contents"].firstMatch, "Contents in the Menu") { list.exists })
            if !isPad {
                tap(inFront(buttons("Close")), "Close in Contents")
                goes(list, "Contents, after Close")
            }
            let back = app.buttons["reader-back"].firstMatch
            times.append(seconds(to: back, "the arrow back") { !back.exists || !back.isHittable })
            goes(app.readerLogo, "the article, after the arrow back")
            if !isPad { goTo("Home") }
            return times
        }
    }

    /// Read on Home's open card. The essay comes over Home at once, so its point has time for a few pictures and no more: 2 or 3
    /// in the runs of 24 December 2026.
    func testReadOnHomeMovesItsPointAndOpensAtOnce() {
        twice(["am-chevron-right"], least: 1) {
            launch(.fresh, $0)
            let essay = Essay.likelyStory
            let card = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'band-' AND label == %@", essay.title)).firstMatch
            bring(card, "the card of \(essay.title)")
            tap(card, "the card of \(essay.title)")
            let read = app.buttons.matching(NSPredicate(format: "identifier == 'open-card-read' AND label CONTAINS %@", essay.title)).firstMatch
            appears(read, "the open card's Read")
            bring(read, "the open card's Read")
            let time = seconds(to: read, "Read") { app.readerLogo.exists }
            pageShown(essay)
            leaveTheReader()
            return [time]
        }
    }

    /// The picture viewer's two arrows.
    func testTheViewersArrowsMoveAndTurnThePageAtOnce() {
        twice((isPad ? [] : ["am-gallery-current"]) + ["am-next", "am-back"]) {
            launch(.fresh, $0 + [Self.namedPictures])
            goTo("Gallery")
            guard let first = bringFirst("gallery-loaded-", "a picture of the collection") else { return [] }
            settledLook(readable, most: 2)
            tap(app.buttons[first.id].firstMatch, "the picture \(first.label)")
            let count = app.descendants(matching: .any).matching(NSPredicate(format: "label MATCHES %@", "^[0-9]+,? +of [0-9]+$")).firstMatch
            func place() -> Int { count.exists ? Int(count.label.prefix { $0.isNumber }) ?? 0 : 0 }
            appears(count, "the picture's number")
            let n = place(), there = seconds(to: app.buttons["Picture \(n + 1)"].firstMatch, "the arrow to the next picture") { place() == n + 1 }
            sleep(1)
            let again = seconds(to: app.buttons["Picture \(n)"].firstMatch, "the arrow to the picture before") { place() == n }
            tap(any("viewer-close"), "Close")
            goes(any("viewer-close"), "the picture, after Close")
            return [there, again]
        }
    }

    /// The bar over the tabs: the drawn name, Search and Share.
    func testTheBarsNameSearchAndShareMoveAndActAtOnce() {
        twice((isPad ? [] : ["am-latest-current"]) + ["logo", "am-search", "am-share"]) {
            launch(.fresh, $0)
            goTo("Latest")
            let home = seconds(to: inFront(app.buttons.matching(identifier: "bar-title")), "the name in the bar") { tab("Home").isSelected }
            let field = app.textFields["search-field"].firstMatch, heading = any("share-heading")
            let search = seconds(to: inFront(buttons("Search")), "Search in the bar") { field.exists }
            atRest(field)
            tap(inFront(buttons("Done")), "Done in Search")
            goes(field, "Search, after Done")
            let share = seconds(to: inFront(buttons("Share")), "Share in the bar") { heading.exists }
            atRest(heading)
            tap(inFront(buttons("Close")), "Close in Share")
            goes(heading, "Share, after Close")
            return [home, search, share]
        }
    }

    /// A small picture falls into a tray where the viewer's three dots are, as a save starts. With no connection nothing is
    /// saved, and the app says so.
    func testASaveThatStartsDropsAPicture() {
        twice((isPad ? [] : ["am-gallery-current"]) + ["am-download"]) {
            launch(.fresh, $0 + [Self.namedPictures])
            goTo("Gallery")
            guard let first = bringFirst("gallery-loaded-", "a picture of the collection") else { return [] }
            settledLook(readable, most: 2)
            tap(app.buttons[first.id].firstMatch, "the picture \(first.label)")
            appears(any("viewer-title"), "the picture's name")
            let more = inFront(buttons("More"))
            say("More at \(atRest(more)), \(everything().filter { $0.label == "More" }.map { "\($0.type.rawValue) \($0.frame)" })")
            tap(more, "More")
            tap(app.buttons["Save to Photos"].firstMatch, "Save to Photos")
            sleep(1)
            // The system may ask first, or the app says that it may not save: either goes away before the viewer does.
            let no = app.alerts.buttons["Cancel"].firstMatch
            if no.exists { tap(no, "Cancel") }
            tap(any("viewer-close"), "Close")
            goes(any("viewer-close"), "the picture, after Close")
            return []
        }
    }

    /// The lens in the search field looks left and right when the last result goes, and not before.
    func testTheLensLooksWhenTheLastResultGoes() {
        twice(["am-search", "lens"]) {
            launch(.fresh, $0)
            let field = search(for: "shirt")
            appears(app.buttons.matching(identifier: "search-row").firstMatch, "results")
            sleep(1)
            for key in "qqq" { tap(app.keyboards.keys[String(key)].firstMatch, "the letter \(key)") }
            goes(app.buttons.matching(identifier: "search-row").firstMatch, "the results")
            sleep(1)
            XCTAssertEqual(field.value as? String, "shirtqqq")
            tap(inFront(buttons("Done")), "Done in Search")
            goes(field, "Search, after Done")
            return []
        }
    }
}
