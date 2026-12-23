import XCTest

/// What Duet's second walk left open (22 December 2026), done as a finger does it, offline, from the pages in the app's
/// bundle. Lines starting "WALK2|" carry the numbers.
final class SecondWalkTests: XCTestCase {
    private var app: XCUIApplication!
    private let site = "https://artificial-minds.org/"
    private var isPad: Bool { UIDevice.current.userInterfaceIdiom == .pad }

    override func setUp() {
        continueAfterFailure = true
        XCUIDevice.shared.orientation = .portrait
    }

    override func tearDown() { XCUIDevice.shared.orientation = .portrait }

    // MARK: Helpers

    private func say(_ text: String) { print("WALK2|\(text)") }

    private func shot(_ name: String) {
        let a = XCTAttachment(screenshot: app.screenshot())
        a.name = "walk2-" + name
        a.lifetime = .keepAlways
        add(a)
    }

    private func launch(_ path: String? = nil, size: String = "1", probe: String? = nil, _ extra: [String] = []) {
        app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-uiTestingOffline", "-uiTestingFreshFolder", "-uiTestingForgetPlace",
                               "-latestLastVisit", "", "-introDismissed", "YES", "-textStep", size] + extra
        if let path { app.launchArguments += ["-uiTestingLateAddress", site + path] }
        if let probe { app.launchEnvironment["AM_PROBE"] = probe }
        app.launch()
        if path != nil { waitShown() }
    }

    private func waitShown() {
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "identifier == 'reader-trace' AND label CONTAINS 'cover lifted'"))
            .firstMatch.waitForExistence(timeout: 60), "the page is shown")
        sleep(1)
    }

    private func any(_ id: String) -> XCUIElement { app.descendants(matching: .any).matching(identifier: id).firstMatch }

    /// The newest answer of the script handed to the app.
    private func answer() -> [String: Any]? {
        let trace = app.staticTexts.matching(NSPredicate(format: "identifier ENDSWITH '-trace' AND label CONTAINS 'PROBE {'")).firstMatch
        guard trace.waitForExistence(timeout: 40),
              let line = trace.label.components(separatedBy: "\n").last(where: { $0.contains("PROBE {") }),
              let at = line.range(of: "PROBE ") else { return nil }
        return (try? JSONSerialization.jsonObject(with: Data(line[at.upperBound...].utf8))) as? [String: Any]
    }

    /// One fast flick, with no wait for the glide to end.
    private func flick(up: Bool = true, velocity: XCUIGestureVelocity = 3500) {
        let w = app.windows.firstMatch
        let a = w.coordinate(withNormalizedOffset: CGVector(dx: 0.62, dy: up ? 0.8 : 0.3))
        a.press(forDuration: 0.01, thenDragTo: w.coordinate(withNormalizedOffset: CGVector(dx: 0.62, dy: up ? 0.3 : 0.8)),
                withVelocity: velocity, thenHoldForDuration: 0)
    }

    private func drag(_ points: CGFloat) {
        let a = app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.62, dy: points < 0 ? 0.75 : 0.35))
        a.press(forDuration: 0.05, thenDragTo: a.withOffset(CGVector(dx: 0, dy: points)), withVelocity: .slow, thenHoldForDuration: 0.3)
    }

    private func openContents() {
        let list = app.scrollViews["contents-list"].firstMatch
        if !list.exists { app.buttons["Contents"].firstMatch.tap() }
        XCTAssertTrue(list.waitForExistence(timeout: 8), "Contents")
    }

    private func jump(_ id: String) {
        openContents()
        let row = app.buttons["contents-" + id].firstMatch
        let list = app.scrollViews["contents-list"].firstMatch
        for _ in 0..<8 where !(row.exists && row.isHittable) { list.swipeUp(velocity: .slow) }
        row.tap()
        sleep(1)
    }

    /// The Menu's tile, from Home.
    private func openFromMenu(_ id: String) {
        app.buttons["Menu"].firstMatch.tap()
        let tile = app.buttons["tile-" + id].firstMatch
        XCTAssertTrue(tile.waitForExistence(timeout: 10))
        app.bringMenuRow(tile)
        tile.tap()
        XCTAssertTrue(app.readerLogo.waitForExistence(timeout: 20))
        waitShown()
        sleep(2)
    }

    private func onScreen(_ e: XCUIElement) -> Bool {
        guard e.exists else { return false }
        let f = e.frame, w = app.windows.firstMatch.frame
        return f.height > 4 && f.minY >= w.minY && f.maxY <= w.maxY + 1
    }

    // MARK: 1. A glance at a source from a search, then the same article from the Menu

    func test1ArticleFromTheMenuAfterAGlanceAtItsSources() {
        launch()
        let search = app.buttons["Search"].firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 60))
        search.tap()
        let field = app.textFields["search-field"].firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap(); field.typeText("octopus")
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Lobsters, octopus'")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10), "the result in the law article's sources")
        row.tap()
        waitShown()
        let web = app.webViews.firstMatch
        let source = web.staticTexts.matching(NSPredicate(format: "label CONTAINS 'octopus and crabs'")).firstMatch
        XCTAssertTrue(source.waitForExistence(timeout: 10) && onScreen(source), "the result is on the screen")
        sleep(3)
        shot("1-result")
        app.readerLogo.tap()
        XCTAssertTrue(app.readerLogo.waitForNonExistence(timeout: 10))
        sleep(1)
        openFromMenu("2b")
        shot("1-from-menu")
        let title = web.staticTexts.matching(NSPredicate(format: "label CONTAINS 'Artificial Minds and the Law'")).firstMatch
        say("1 title \(title.exists ? title.frame : .zero) source on screen \(onScreen(source))")
        XCTAssertTrue(onScreen(title), "the article opens at its title")
        XCTAssertFalse(onScreen(source), "and not in its sources")
        // A place reached by reading is still kept.
        for _ in 0..<4 { drag(-300) }
        drag(80)   // the bar comes back with a pull down
        sleep(1)
        let y = title.exists ? title.frame.minY : -9999
        app.readerLogo.tap()
        XCTAssertTrue(app.readerLogo.waitForNonExistence(timeout: 10))
        sleep(1)
        openFromMenu("2b")
        say("1 kept: title was at \(y), now \(title.exists ? title.frame.minY : -9999)")
        XCTAssertFalse(onScreen(title), "a place read to is kept")
    }

    // MARK: 2. The timeline's drawings

    private let drawings = ["A privacy screen with typing terminals", "Manuscript slips and counting marks", "A vintage computer terminal",
                            "Rearranged strips of text", "A magnifier examining word patterns", "A speech note and a key", "A bracketed list",
                            "An unnumbered gauge with a low needle", "A lowered toggle switch", "Candidate tickets with one selected",
                            "A visible label on a page", "A gavel and its block", "A page with a watermark and an embossing press"]

    /// The share of dark points in this part of the screen.
    private func ink(_ picture: UIImage, _ f: CGRect) -> Double {
        let s = picture.scale
        guard let cg = picture.cgImage?.cropping(to: CGRect(x: f.minX * s, y: f.minY * s, width: f.width * s, height: f.height * s).integral) else { return -1 }
        let w = cg.width, h = cg.height
        var px = [UInt8](repeating: 0, count: w * h)
        guard let c = CGContext(data: &px, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w, space: CGColorSpaceCreateDeviceGray(),
                                bitmapInfo: CGImageAlphaInfo.none.rawValue) else { return -1 }
        c.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))
        return Double(px.filter { $0 < 120 }.count) / Double(max(1, w * h))
    }

    /// Every drawing now wholly on the screen, with its share of ink.
    private func look(_ into: inout [String: Double]) {
        let picture = app.windows.firstMatch.screenshot().image
        let w = app.windows.firstMatch.frame
        for (name, f) in boxes(app.webViews.firstMatch) where drawings.contains(name) && f.minY > 110 && f.maxY < w.maxY - 60 && f.height > 20 {
            into[name] = max(into[name] ?? 0, ink(picture, f))
        }
    }

    /// Every labelled element under this one and its frame, from one picture of the tree: asked one by one, the tree is read
    /// again for each.
    private func boxes(_ e: XCUIElement) -> [(String, CGRect)] {
        guard let root = try? e.snapshot() else { return [] }
        var out: [(String, CGRect)] = [], stack: [any XCUIElementSnapshot] = [root]
        while let s = stack.popLast() {
            if !s.label.isEmpty { out.append((s.label, s.frame)) }
            stack += s.children
        }
        return out
    }

    private static let states = """
    (function () { return JSON.stringify({ loaded: Array.prototype.map.call(document.querySelectorAll('.tl img.w10-ink'),
      function (i) { return i.complete && i.naturalWidth ? 1 : 0; }).join('') }); })()
    """
    /// The same page set in other ways, to find which one draws every picture (main's page only).
    private static func way(_ name: String) -> String {
        let css = name.contains("layer") ? "var s=document.createElement('style');s.textContent='.paper{will-change:auto!important}';document.head.append(s);" : ""
        let img = name.contains("eager") ? "document.querySelectorAll('.paper img').forEach(function(i){i.decoding='sync';i.loading='eager'});" : ""
        return "(function(){if(!window.__way){window.__way=1;\(css)\(img)}})();" + states
    }

    private func timeline(_ name: String, probe: String, asks: Bool) {
        // By a jump from Contents, then flicked down to and up from the end of the page.
        for road in ["jump", "flick"] {
            launch("did-ai-write-this/a-likely-story.html", probe: probe)
            if road == "jump" { jump("timeline") } else { jump("timeline"); for _ in 0..<(isPad ? 3 : 6) { flick() } }
            sleep(3)
            shot("2-\(name)-\(road)")
            var seen: [String: Double] = [:]
            look(&seen)
            for _ in 0..<(isPad ? 6 : 14) { drag(road == "jump" ? -300 : 300); usleep(700_000); look(&seen) }
            let missing = seen.filter { $0.value < 0.02 }.keys.sorted()
            say("2 \(name) \(road) seen \(seen.count) missing \(missing.count) \(missing) loaded \(answer()?["loaded"] ?? "-") ink \(seen.values.map { Int($0 * 100) })")
            if asks {
                XCTAssertGreaterThan(seen.count, 5, "\(name) \(road): drawings were looked at")
                XCTAssertEqual(missing, [], "\(name) \(road): every drawing on the timeline is drawn")
            }
            shot("2-\(name)-\(road)-end")
            app.terminate()
        }
    }

    func test2TimelineHasItsDrawings() { for n in 1...3 { timeline("visit\(n)", probe: Self.states, asks: true) } }

    func test2WaysToDrawTheTimeline() throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["AM_WAYS"] == "1", "a comparison on main, by hand")
        for w in ["asis", "layer", "eager", "layer+eager"] { timeline(w, probe: Self.way(w), asks: false) }
    }

    // MARK: 3. Contents while the page moves (iPad)

    private func marked() -> String? {
        let on = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'contents-' AND selected == true")).firstMatch
        return on.exists ? String(on.identifier.dropFirst("contents-".count)) : nil
    }

    func test3ContentsFollowsThePage() throws {
        try XCTSkipUnless(isPad, "Contents stands beside the page on an iPad")
        // On a large iPad the foot of the Attention essay leaves the last lines of appendix D under the bar, and Sources
        // starts 170 points below them: Contents marks the part at the top of the screen, which is D there.
        for (page, last) in [("A-Salon-of-Witnesses/who-killed-aldous-finch.html", ["the-story-was-a-transformer-acted-out-in-a-country-house"]),
                             ("A-Salon-of-Witnesses/how-attention-works-in-a-transformer.html", ["advanced", "sources"])] {
            launch(page)
            openContents()
            sleep(1)
            var marks: [String] = []
            for _ in 0..<26 {
                flick(velocity: 2500)
                let m = marked() ?? "none"
                if marks.last != m { marks.append(m) }
            }
            shot("3-moving")
            sleep(2)
            let rested = marked() ?? "none"
            say("3 \(page) while moving \(marks) rested \(rested)")
            XCTAssertGreaterThanOrEqual(Set(marks).subtracting(["none"]).count, 4, "\(page): the mark moves with the page: \(marks)")
            XCTAssertTrue(last.contains(rested), "\(page): \(rested)")
            XCTAssertEqual(marks.last, rested, "\(page): the mark was right before the page came to rest")
            app.terminate()
        }
    }

    /// One finger that moves for six seconds and never lets the page rest. The chapter it passes in the first second is
    /// marked while the finger still moves; it used to be marked once the page had stopped.
    func test3ContentsIsMarkedUnderAMovingFinger() throws {
        try XCTSkipUnless(isPad, "Contents stands beside the page on an iPad")
        launch("A-Salon-of-Witnesses/who-killed-aldous-finch.html")
        jump("plodd-had-every-fact-in-the-case-and-no-case-at-all")
        sleep(2)
        XCTAssertEqual(marked(), "plodd-had-every-fact-in-the-case-and-no-case-at-all")
        let from = app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.62, dy: 0.2))
        let begin = Date().timeIntervalSince1970
        from.press(forDuration: 0.05, thenDragTo: from.withOffset(CGVector(dx: 0, dy: 900)), withVelocity: 150, thenHoldForDuration: 1)
        let end = Date().timeIntervalSince1970
        let want = "contents passing a-clockmaker-is-dead"
        let trace = app.staticTexts.matching(NSPredicate(format: "identifier ENDSWITH '-trace' AND label CONTAINS %@", want)).firstMatch
        XCTAssertTrue(trace.waitForExistence(timeout: 5), "the chapter above was marked")
        let line = trace.exists ? trace.label.components(separatedBy: "\n").first { $0.contains(want) } ?? "" : ""
        let at = Double(line.split(separator: " ").last ?? "") ?? .infinity
        say("3 finger moved \(end - begin) s, marked \(end - at) s before it was lifted: \(line)")
        XCTAssertLessThan(at, end - 3, "marked while the finger was still moving")
        // The first chapter is shorter than the drag on a large iPad, so the finger can end in the part before it.
        XCTAssertTrue(["a-clockmaker-is-dead-and-his-own-clock-stopped-at-twenty-past-eight", "the-people-in-this-story"].contains(marked() ?? "none"),
                      "marked at the end: \(marked() ?? "none")")
    }

    // MARK: 6 and 10. The Canon's cards

    private static let cards = """
    (function () {
      var g = document.createRange(), broken = {}, over = 0;
      document.querySelectorAll('.shelf-card, .mini-card').forEach(function (c) {
        if (!c.getClientRects().length) return;
        var t = document.createTreeWalker(c, 4), n;
        while ((n = t.nextNode())) { var re = /[\\p{L}\\p{N}\\u2019']{2,}/gu, m;
          while ((m = re.exec(n.nodeValue))) { g.setStart(n, m.index); g.setEnd(n, m.index + m[0].length);
            var r = Array.prototype.filter.call(g.getClientRects(), function (x) { return x.width > 0; });
            if (r.length > 1 && r[r.length - 1].top - r[0].top > r[0].height / 2) broken[m[0]] = 1; } }
        var y = c.querySelector('.mini-top .year');
        if (y && y.getBoundingClientRect().right > c.getBoundingClientRect().right - 6) over++;
      });
      return JSON.stringify({ width: innerWidth, rem: parseFloat(getComputedStyle(document.documentElement).fontSize),
        cards: document.querySelectorAll('.shelf-card, .mini-card').length, over: over, broken: Object.keys(broken) });
    })()
    """

    func test6And10CanonCards() {
        for size in ["1", "1.35"] {
            launch("AI-future-canon/ai-future-canon.html", size: size, probe: Self.cards)
            for open in isPad ? [false, true] : [false] {
                let list = app.scrollViews["contents-list"].firstMatch
                if isPad, list.exists != open { app.buttons["Contents"].firstMatch.tap() }
                sleep(3)
                let r = answer()
                say("6 10 size \(size) contents \(open) \(r ?? [:])")
                XCTAssertEqual(r?["cards"] as? Int, 70, "all the cards were measured")
                XCTAssertEqual(r?["broken"] as? [String], [], "size \(size), contents \(open): no word breaks inside")
                XCTAssertEqual(r?["over"] as? Int, 0, "size \(size), contents \(open): every year is inside its card")
            }
            if isPad { jump("the-next-50") }
            sleep(1)
            shot("6-canon-\(size)")
            app.terminate()
        }
    }

    // MARK: 7. The Canon's ranking table

    func test7RankingTableStaysClosed() {
        launch()
        XCTAssertTrue(app.buttons["Menu"].firstMatch.waitForExistence(timeout: 60))
        openFromMenu("7")
        jump("advice-from-the-elders")
        for _ in 0..<10 { flick() }
        sleep(1)
        let cell = app.webViews.firstMatch.descendants(matching: .any).matching(NSPredicate(format: "label == 'Fiction top 10'")).firstMatch
        for n in 0..<5 {
            drag(n == 0 ? 90 : 45)
            sleep(1)
            app.readerLogo.tap()
            XCTAssertTrue(app.readerLogo.waitForNonExistence(timeout: 10))
            sleep(1)
            openFromMenu("7")
            let summary = app.webViews.firstMatch.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS[c] 'See the full ranking as a table'")).firstMatch
            say("7 return \(n) summary \(summary.exists ? summary.frame : .zero) a row is open \(cell.exists)")
            shot("7-return-\(n)")
            XCTAssertFalse(cell.exists, "return \(n): nobody opened the table")
            if cell.exists { break }
        }
    }

    // MARK: 11. The gallery, turned

    func test11GalleryKeepsItsPlaceWhenTurned() throws {
        try XCTSkipUnless(isPad, "iPad")
        launch()
        let tab = app.tabBars.buttons["Gallery"].exists ? app.tabBars.buttons["Gallery"].firstMatch : app.buttons["Gallery"].firstMatch
        XCTAssertTrue(app.buttons["Menu"].firstMatch.waitForExistence(timeout: 60))
        tab.tap()
        let today = app.buttons["gallery-today"].firstMatch
        XCTAssertTrue(today.waitForExistence(timeout: 10))
        // As in the walk: the quiet line opened and shut first, then down to the pictures.
        let line = app.buttons["About Still Point"].firstMatch
        if line.waitForExistence(timeout: 5) { line.tap(); sleep(2); line.tap(); sleep(2) }
        for _ in 0..<6 { flick(velocity: 1500) }
        sleep(2)
        let w = app.windows.firstMatch.frame
        func pictures() -> Set<String> {
            let w = app.windows.firstMatch.frame
            return Set(boxes(app.scrollViews.containing(.button, identifier: "gallery-today").firstMatch.exists ? app.scrollViews.containing(.button, identifier: "gallery-today").firstMatch : app).filter { $0.1.height > 60 && $0.1.height < 500 && $0.1.width > 40 && w.contains(CGPoint(x: $0.1.midX, y: $0.1.midY)) }.map(\.0))
        }
        let before = pictures()
        shot("11-portrait")
        say("11 window \(w) pictures \(before.count)")
        for side in [UIDeviceOrientation.landscapeLeft, .portrait, .landscapeRight] {
            XCUIDevice.shared.orientation = side
            sleep(4)
            let now = pictures()
            let trace = any("app-trace").exists ? any("app-trace").label.split(separator: "\n").filter { $0.contains("gallery place") }.suffix(4).joined(separator: " / ") : "-"
            say("11 turned \(side.rawValue) shared \(before.intersection(now).count) of \(now.count), today \(today.exists && today.isHittable) \(trace)")
            shot("11-turned-\(side.rawValue)")
            XCTAssertFalse(before.isDisjoint(with: now), "turned to \(side.rawValue): the pictures looked at are still there")
        }
    }

    // MARK: The website's own (4, 5, 9): pictures for the report, nothing asked

    func test0PicturesOfTheWebsitesOwn() throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["AM_WAYS"] == "1", "pictures of main, by hand")
        launch("did-ai-write-this/a-likely-story.html")
        jump("summary"); drag(500); shot("5-cat-and-mouse"); app.terminate()
        launch("A-Salon-of-Witnesses/who-killed-aldous-finch.html")
        if isPad { openContents() }
        jump("the-last-witness-to-sit-down-was-the-only-one-who-had-read-everything"); drag(-300); shot("9-placards"); app.terminate()
        launch()
        app = XCUIApplication()
        app.launchArguments += ["-uiTestingLateAddress", site + "can-artificial-minds-feel/c09-stitched-movie.html"]
        app.launch()
        let button = app.webViews.buttons["Close the gaps"].firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 60))
        for _ in 0..<14 where !(button.isHittable && button.frame.maxY < app.frame.maxY - 160) { drag(-300) }
        let line = app.webViews.staticTexts.matching(NSPredicate(format: "label CONTAINS 'Closing the gaps added nothing'")).firstMatch
        say("4 the result before the press: on screen \(onScreen(line))")
        shot("4-before-the-press")
    }
}
