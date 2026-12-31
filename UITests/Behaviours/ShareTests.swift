import XCTest

final class ShareTests: FingerCase {
    /// "Share this article" at an essay's end opens the choices, and Copy link there says at its end that the link is copied,
    /// for a few seconds. The system's own sheet stays shut. What was copied is the essay's address: pasted into
    /// the app's search field, it reads so.
    func testShareAtAnEssaysEndCopiesTheLinkAndSaysSo() {
        launch()
        openEssay(.finch)
        goToChapter("the-story-was-a-transformer-acted-out-in-a-country-house")
        let share = app.pageShare
        bring(share, "Share this article at the essay's end")
        tap(share, "Share this article")
        let copy = app.buttons["Copy link"].firstMatch
        appears(copy, "the choices of Share, with Copy link", within: 5)
        XCTAssertTrue(app.buttons["More options"].firstMatch.exists, "the choices end with More options")
        XCTAssertTrue(any("share-card").label.hasPrefix(Essay.finch.title), "their card names this essay: \(any("share-card").label)")
        atRest(copy)
        XCTAssertLessThan(redInTheIcon(), 0.002, "the chain of Copy link is black at rest")
        tap(copy, "Copy link")
        let said = app.staticTexts["Link copied"].firstMatch
        until("the chain lies on a red clipboard, at the left of the row", within: 2) { redInTheIcon() > 0.02 }
        XCTAssertTrue(said.waitForExistence(timeout: 2), "the row says 'Link copied' after a tap")
        XCTAssertTrue(said.waitForNonExistence(timeout: 8), "and goes back to 'Copy link' alone")
        XCTAssertLessThan(redInTheIcon(), 0.002, "with its black chain")
        launch()                             // what was copied stays with the phone
        tap(inFront(buttons("Search")), "the Search button")
        let field = app.textFields["search-field"].firstMatch
        appears(field, "the search field")
        XCTAssertEqual(paste(into: field, "the search field"), Essay.finch.address, "the copied link is the essay's address")
    }

    /// The share of red in Copy link's icon. The icon stands in the first 28 points of its row.
    private func redInTheIcon() -> Double {
        share(of: app.buttons["Copy link"].firstMatch.frame.divided(atDistance: 28, from: .minXEdge).slice) { r, g, b in r - g > 70 && r - b > 70 }
    }

    /// Copy link in the panel from the bar: its icon moves once for each tap, as on the website, and with Reduce Motion the clipboard is there
    /// and gone with no motion between.
    private func copyLinkMoves() {
        for still in [false, true] {
            launch(.fresh, still ? ["-uiTestingReduceMotion"] : [])
            tap(inFront(buttons("Share")), "Share in the bar")
            let copy = app.buttons["Copy link"].firstMatch
            appears(copy, "Copy link")
            atRest(copy)
            for time in ["once", "a second time"] {
                tap(copy, "Copy link, \(time)")
                until("the red clipboard comes \(time)", within: 2) { redInTheIcon() > 0.02 }
                until("and goes \(time)", within: 4) { redInTheIcon() < 0.002 }
            }
            tap(any("share-close"), "Close in the panel")
            goes(any("share-heading"), "the panel")
            sleep(1)
            let told = any("app-trace-icons").exists ? any("app-trace-icons").label : ""
            say("the icons that moved: \(told)")
            let moved = told.components(separatedBy: ", ").filter { $0.hasPrefix("am-copy-link ") }.compactMap { Int($0.split(separator: " ")[1]) }
            XCTAssertEqual(moved.count, still ? 0 : 2, "one motion for each tap, and none with Reduce Motion")
            for pictures in moved { XCTAssertGreaterThan(pictures, 10, "it is seen to move") }
        }
    }

    private static let choices = ["Copy link", "Email", "WhatsApp", "LinkedIn", "X", "Bluesky", "More options"]

    private func openThePanel(_ title: String, _ name: String, line: UInt = #line) {
        tap(inFront(buttons("Share")), "Share in the bar", line: line)
        appears(any("share-heading"), "the panel to share \(name)", line: line)
        atRest(any("share-heading"))
        XCTAssertEqual(any("share-heading").label, title, "\(name): the panel's title", line: line)
        let card = any("share-card"), panel = any("share-panel").frame, rows = Self.choices.map { app.buttons[$0].firstMatch }
        XCTAssertEqual(card.label, name, "the card names what is shared", line: line)
        for (r, what) in zip(rows, Self.choices) { XCTAssertTrue(isInReach(r) && window.contains(r.frame), "\(name): \(what) is in reach", line: line) }
        let tops = [card.frame.midY] + rows.map(\.frame.midY)
        XCTAssertEqual(tops, tops.sorted(), "\(name): the card, then the seven rows in the website's order", line: line)
        if isPad { XCTAssertEqual(panel.width, 456, accuracy: 2, "the panel has the website's width", line: line) }
        else { XCTAssertEqual(panel.maxY, window.maxY, accuracy: 1, "the panel stands at the screen's foot", line: line) }
    }

    /// Share in the bar opens the same panel over an essay, on a tab and over an experiment. Close, a tap beside it and on a phone a pull down
    /// put it away and leave the page. More options is the system's own sheet.
    func testShareInTheBarOpensTheSamePanelEverywhere() {
        launch()
        let heading = any("share-heading")
        for name in ["Home", "Latest"] {
            goTo(name)
            openThePanel("Share this page", "Artificial Minds")
            tap(any("share-close"), "Close in the panel")
            goes(heading, "the panel on \(name)")
        }
        openExperiment("mirror-search")
        openThePanel("Share this page", "The Mirror Search")
        tap(app.buttons["LinkedIn"].firstMatch, "LinkedIn over an experiment")
        check("https://www.linkedin.com/sharing/share-offsite/?url=", Self.site + "can-artificial-minds-feel/c01-mirror-search.html", "LinkedIn over an experiment")
        tap(any("share-close"), "Close in the panel")
        goes(heading, "the panel over an experiment")
        goBack()
        openEssay(.searchMe)
        for way in ["Close", "a tap beside it", "a pull down"] where !(isPad && way == "a pull down") {
            openThePanel("Share this article", Essay.searchMe.title)
            switch way {
            case "Close": tap(any("share-close"), way)
            case "a pull down": pullDown(heading)
            default: tapAside()
            }
            goes(heading, "the panel, after \(way)")
            XCTAssertTrue(app.readerLogo.exists, "\(way) leaves the page open")
        }
        openThePanel("Share this article", Essay.searchMe.title)
        tap(app.buttons["More options"].firstMatch, "More options")
        appears(systemsSheet, "the system's own sheet", within: 40)
        copyLinkMoves()
    }

    private var systemsSheet: XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "identifier == 'ActivityListView' OR label IN {'Add to Reading List', 'Reminders'}")).firstMatch
    }

    /// Email, WhatsApp, LinkedIn, X and Bluesky each lead to the address that the website's own panel has. A test opens nothing outside the app: it
    /// reads the address in the app's trace.
    func testEachChoiceLeadsWhereTheWebsitesDoes() {
        launch(page: Essay.likelyStory.path)
        let link = Essay.likelyStory.address, title = "A%20Likely%20Story"
        for (row, wanted) in [("Email", "mailto:?subject=\(title)&body="), ("WhatsApp", "https://wa.me/?text=\(title)%20" + link),
                              ("LinkedIn", "https://www.linkedin.com/sharing/share-offsite/?url=" + link),
                              ("X", "https://x.com/intent/tweet?text=\(title)&url=" + link), ("Bluesky", "https://bsky.app/intent/compose?text=\(title)%20" + link)] {
            let r = app.buttons[row].firstMatch
            if !r.exists { tap(app.buttons["Share"].firstMatch, "Share in the bar") }
            tap(r, "\(row) in the panel")
            check(wanted, link, row)
        }
    }

    /// The address that a choice opens, by the app's trace: it begins with the service's own and ends with the page's.
    private func check(_ wanted: String, _ link: String, _ what: String, line: UInt = #line) {
        var said = ""
        until("\(what) leads to \(wanted) and \(link), and not to '\(said)'", line: line) {
            said = trace.components(separatedBy: "\n").last { $0.contains("share opens") } ?? ""
            return said.contains(wanted) && said.hasSuffix(link)
        }
    }

    /// A picture is shared from its viewer: Share in its menu opens the system's sheet, and again once that is put away. Its header has the picture's
    /// name and where the picture hangs, and no maker. The words of the second line stand in a field for an address, so what is copied there is looked
    /// at: it is the picture's own link.
    func testAPictureIsSharedFromItsViewer() {
        launch(.fresh, [Self.namedPictures])
        guard let (tile, _, _) = openAPicture() else { return }
        let name = pictureName
        for time in ["once", "a second time"] {
            tap(inFront(buttons("More")), "More in the viewer, \(time)")
            tap(inFront(buttons("Share")), "Share in the viewer's menu, \(time)")
            appears(systemsSheet, "the system's own sheet, \(time)", within: 40)
            until("the header names the picture and the gallery, and not '\(header)'") { header == name + " | Still Point Gallery, artificial-minds.org" }
            if time == "a second time" { break }
            if isPad { tapAside() } else { pullDown(systemsSheet, by: window.height * 0.7) }
            goes(systemsSheet, "the system's own sheet, put away \(time)")
        }
        tap(app.descendants(matching: .any).matching(NSPredicate(format: "label == 'Copy'")).firstMatch, "Copy in the system's sheet")
        goes(systemsSheet, "the system's own sheet, after Copy")
        closeThePicture()
        tap(inFront(buttons("Search")), "the Search button")
        let copied = paste(into: app.textFields["search-field"].firstMatch, "the search field")
        XCTAssertEqual(copied, Self.site + "stillpoint/collection.html#" + tile.id.dropFirst("gallery-loaded-".count), "the exact link of the picture is copied")
    }

    /// The two lines of the header of the system's sheet, as VoiceOver has them.
    private var header: String {
        ["LP.CaptionBar.TopCaption", "LP.CaptionBar.BottomCaption"].map { any($0).exists ? any($0).label : "?" }.joined(separator: " | ")
    }

    private func spot(_ p: CGPoint) -> XCUICoordinate { app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: p.x, dy: p.y)) }
    private func shot(_ name: String, _ which: XCUIApplication? = nil) {
        let out = ProcessInfo.processInfo.environment["M46_OUT"] ?? "/tmp"
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: out + "/" + name + ".png"))
        try? (which ?? app).debugDescription.write(toFile: out + "/" + name + ".txt", atomically: true, encoding: .utf8)
    }
    private func sheet(_ more: [String] = []) {
        launch(.fresh, [Self.namedPictures] + more)
        guard let _ = openAPicture() else { return }
        tap(inFront(buttons("More")), "More in the viewer")
        tap(inFront(buttons("Share")), "Share in the viewer's menu")
        appears(systemsSheet, "the system's own sheet", within: 40)
        Thread.sleep(forTimeInterval: 2)
    }
    private func choice(_ label: String) -> XCUIElement { app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", label)).firstMatch }
    func testLook0() {
        sheet(); shot("0-sheet")
        if !isPad { let s = systemsSheet.frame; spot(CGPoint(x: window.midX, y: s.minY + 20)).press(forDuration: 0.1, thenDragTo: spot(CGPoint(x: window.midX, y: 90))) }
        Thread.sleep(forTimeInterval: 1); shot("0-sheet-up")
        let r = choice("Reminders"); if r.exists { let y = r.frame.midY; for _ in 0..<2 { spot(CGPoint(x: r.frame.maxX + 60, y: y)).press(forDuration: 0.05, thenDragTo: spot(CGPoint(x: r.frame.minX + 5, y: y))) } }
        Thread.sleep(forTimeInterval: 1); shot("0-sheet-apps")
        let more = app.descendants(matching: .any).matching(NSPredicate(format: "label == 'More'")).allElementsBoundByIndex.last
        if let more, more.isHittable { more.tap(); Thread.sleep(forTimeInterval: 2); shot("0-sheet-more") }
    }
    func testLook1Reminders() {
        sheet(); choice("Reminders").tap(); Thread.sleep(forTimeInterval: 5); shot("1-reminder")
        for l in ["Add", "Done"] { let b = app.buttons[l].firstMatch; if b.exists && b.isHittable { b.tap(); break } }
        Thread.sleep(forTimeInterval: 2); shot("1-after")
        let r = XCUIApplication(bundleIdentifier: "com.apple.reminders"); r.launch(); Thread.sleep(forTimeInterval: 5); shot("1-reminders", r)
        for l in ["Continue", "Not Now"] { let b = r.buttons[l].firstMatch; if b.exists { b.tap(); Thread.sleep(forTimeInterval: 2) } }
        let all = r.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'All'")).firstMatch; if all.exists { all.tap() }
        Thread.sleep(forTimeInterval: 3); shot("1-reminders-all", r)
    }
    func testLook2ReadingList() { sheet(); choice("Add to Reading List").tap(); Thread.sleep(forTimeInterval: 4); shot("2-after") }
    func testLook3Safari() {
        sheet(); choice("Open in Safari").tap()
        let s = XCUIApplication(bundleIdentifier: "com.apple.mobilesafari"); Thread.sleep(forTimeInterval: 8); shot("3-safari", s)
        for l in ["Continue", "Not Now"] { let b = s.buttons[l].firstMatch; if b.exists { b.tap(); Thread.sleep(forTimeInterval: 1) } }
        let bar = s.descendants(matching: .any).matching(NSPredicate(format: "identifier IN {'TabBarItemTitle', 'URL'} OR label == 'Address'")).firstMatch
        if bar.exists { bar.tap(); Thread.sleep(forTimeInterval: 2) }
        shot("3-safari-bar", s)
    }
    func testLook4Messages() {
        sheet()
        let m = choice("Messages"); if m.exists { m.tap(); Thread.sleep(forTimeInterval: 10); shot("4-messages"); shot("4-messages-app", XCUIApplication(bundleIdentifier: "com.apple.MobileSMS")) } else { shot("4-none") }
    }
    func testLook5NoSite() { sheet(["-lookLink", "https://artificial-minds.invalid/stillpoint/collection.html"]); shot("5-no-site") }
    func testLook6Others() {
        launch(page: Essay.likelyStory.path); tap(app.buttons["Share"].firstMatch, "Share in the bar"); tap(app.buttons["More options"].firstMatch, "More options")
        appears(systemsSheet, "the sheet", within: 40); Thread.sleep(forTimeInterval: 2); shot("6-essay")
        launch(.fresh); openExperiment("mirror-search"); tap(app.buttons["Share"].firstMatch, "Share in the bar"); tap(app.buttons["More options"].firstMatch, "More options")
        appears(systemsSheet, "the sheet", within: 40); Thread.sleep(forTimeInterval: 2); shot("6-experiment")
    }
}
