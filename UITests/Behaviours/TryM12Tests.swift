import XCTest

/// Scratch, never merge: the tester's own tries of the five things found on build 64.
final class TryM12Tests: FingerCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = true
    }

    // MARK: Tools

    private func keep(_ what: String, _ image: UIImage) {
        let a = XCTAttachment(image: image, quality: .original)
        a.name = what
        a.lifetime = .keepAlways
        add(a)
    }

    private func shot(_ what: String) { keep(what, XCUIScreen.main.screenshot().image) }

    private func check(_ holds: Bool, _ what: String, line: UInt = #line) {
        say((holds ? "OK " : "FAULT ") + what)
        if !holds {
            shot("fault-line-\(line)")
            XCTFail(what, line: line)
        }
    }

    /// The rows of the open Contents: id, value, words, left edge.
    private func rowsOfContents() -> [(id: String, value: String, label: String, frame: CGRect, on: Bool)] {
        guard let snap = try? app.snapshot() else { return [] }
        var out: [(id: String, value: String, label: String, frame: CGRect, on: Bool)] = []
        func walk(_ s: XCUIElementSnapshot) {
            if s.elementType == .button, s.identifier.hasPrefix("contents-") {
                out.append((s.identifier, s.value as? String ?? "", s.label, s.frame, s.isSelected))
            }
            s.children.forEach(walk)
        }
        walk(snap)
        return out
    }

    private func tellContents(_ name: String) {
        for r in rowsOfContents() { say("CONTENTS \(name) | \(r.id.dropFirst(9)) | \(r.value) | \(r.label) | x \(Int(r.frame.minX))") }
    }

    /// Taps the letters where the keys stand, `gap` thousandths of a second apart, with no wait of the tool's own.
    private func typeFast(_ word: String, gap: UInt32 = 120) {
        let keys = app.keyboards.firstMatch
        guard isThere(keys, within: 6) else { return XCTFail("no keyboard") }
        atRest(keys)
        var places: [Character: CGPoint] = [:]
        for ch in Set(word) {
            let key = [String(ch), String(ch).uppercased()].map { keys.keys[$0] }.first { $0.exists }
            guard let key else { return XCTFail("no key for \(ch)") }
            places[ch] = CGPoint(x: key.frame.midX, y: key.frame.midY)
        }
        ToolWaits.off()
        for ch in word { tap(at: places[ch]!); usleep(gap * 1000) }
    }

    private var menuField: XCUIElement { app.textFields["menu-field"].firstMatch }
    private func holds(_ f: XCUIElement) -> String {
        let v = f.value as? String ?? ""
        return v == f.placeholderValue ? "" : v
    }

    // MARK: 1. Contents

    private func lists(_ essays: [Essay]) {
        for e in essays {
            launch(page: e.path)
            let list = openContents()
            usleep(400_000)
            tellContents(e.id)
            shot("contents-\(e.id)-top")
            let f = list.frame.intersection(window)
            drag(-0.75 * f.height, in: f)
            usleep(500_000)
            shot("contents-\(e.id)-further")
        }
    }

    func testListsA() { lists([.searchMe, .law, .toddler, .likelyStory]) }
    func testListsB() { lists([.talkingMachine, .finch, .attention, .canon]) }
    /// The three essays whose sections came with the newest commit: the list, where some of them land, and the mark.
    func testListsNew() {
        lists([.likelyStory, .attention, .camera])
        let some: [(Essay, [(String, String)])] = [(.likelyStory, [("mimic", "An AI trained to mimic another AI"), ("watermark-limits", "What a watermark cannot do")]),
                                                   (.attention, [("vectors", "Words become tokens, and tokens become numbers"), ("output", "Picking the next word")]),
                                                   (.camera, [("s2-2", "Changing adapters on one AI model"), ("s3-3", "Five words with no adapter and with each adapter")])]
        for (essay, parts) in some {
            launch(page: essay.path)
            for (id, title) in parts {
                goToChapter(id)
                usleep(700_000)
                let bar = app.readerLogo.exists ? app.readerLogo.frame.maxY : 0
                let y: CGFloat = headingTop(title) ?? -1
                say("LAND \(essay.id) \(id): its title at \(Int(y)), the bar's foot \(Int(bar))")
                check(y >= bar - 4 && y < window.height * 0.35, "\(essay.id) \(id) lands under the bar, at \(y)")
                _ = openContents()
                usleep(400_000)
                check(marked == [id], "\(essay.id) \(id) is marked after its tap, marked: \(marked)")
                if !isPad { tap(inFront(buttons("Close")), "Close in Contents"); goes(app.scrollViews["contents-list"].firstMatch, "Contents") }
            }
        }
    }

    func testListsC() { lists([.truck, .folding, .camera]) }

    private func headingTop(_ title: String) -> CGFloat? {
        pageItems().filter { $0.type == .staticText && $0.label == title && $0.frame.height > 4 }.map(\.frame.minY).max()
    }

    /// The Law's sections land under the bar, and each is marked.
    func testSectionsLand() {
        launch(page: Essay.law.path)
        let all: [(String, String)] = [("ch2", "New Zealand made a river a legal person"), ("ch6b", "Can an AI be an inventor?"), ("ch3", "State-by-state overview"),
                   ("ch10", "Mandating \u{201C}I am an AI\u{201D}"), ("ch13", "Nonsentient, for how long?"), ("ch15", "Artificial Minds and Congress"), ("ch1", "What a legal person is")]
        for (id, title) in all {
            goToChapter(id)
            usleep(700_000)
            let bar = app.readerLogo.exists ? app.readerLogo.frame.maxY : 0
            let y = headingTop(title)
            say("LAND \(id): its title at \(y.map { "\(Int($0))" } ?? "none"), the bar's foot \(Int(bar)), window \(window.size)")
            check(y.map { $0 >= bar - 4 && $0 < window.height * 0.35 } ?? false, "\(id) lands under the bar, at \(y ?? -1)")
            if id == "ch2" || id == "ch6b" { shot("land-\(id)") }
            _ = openContents()
            usleep(400_000)
            check(marked == [id], "\(id) is marked after its tap, and not \(marked)")
            if !isPad { tap(inFront(buttons("Close")), "Close in Contents"); goes(app.scrollViews["contents-list"].firstMatch, "Contents") }
        }
    }

    /// The mark follows as the reader scrolls from 1.1 to 1.2, 2 and 2.1, and on an iPad so after a turn.
    func testMarkFollows() {
        launch(page: Essay.law.path)
        goToChapter("ch1")
        let titles = [("ch1", "What a legal person is"), ("ch2", "New Zealand made a river a legal person"), ("sec2", "In the United States"), ("ch3", "State-by-state overview")]
        func sample(_ when: String) {
            var at = ""
            for (id, title) in titles {
                let y: CGFloat? = headingTop(title)
                at += y == nil ? "\(id) none, " : "\(id) \(Int(y!)), "
            }
            if !isPad { _ = openContents(); usleep(300_000) }
            say("MARK \(when): \(marked), the titles stand at \(at)")
            if !isPad { tap(inFront(buttons("Close")), "Close in Contents"); goes(app.scrollViews["contents-list"].firstMatch, "Contents") }
        }
        sample("at 1.1")
        for k in 0..<(isPad ? 12 : 7) {
            drag(isPad ? -330 : -0.7 * pagePart.height, in: pagePart, speed: 900)
            usleep(700_000)
            sample("after drag \(k + 1)")
        }
        shot("mark-after-drags")
        guard isPad else { return }
        let before = marked
        turn(.landscapeLeft)
        shot("mark-turned")
        let there = app.scrollViews["contents-list"].firstMatch.exists
        say("TURN the column \(there ? "stays" : "has gone"), marked \(marked), before \(before)")
        check(there, "the column of contents stays after a turn")
        check(marked == before, "the mark is the same after a turn: \(marked), before \(before)")
        if let r = rowsOfContents().first(where: { $0.on }) { check(window.contains(CGPoint(x: r.frame.midX, y: r.frame.midY)), "the marked row is in sight after the turn, at \(r.frame)") }
        goToChapter("ch8")
        usleep(700_000)
        say("LAND turned ch8 at \(headingTop("AI inventors outside the United States") ?? -1), marked \(marked)")
        check(marked == ["ch8"], "3.2 is marked on the iPad's side, and not \(marked)")
        shot("land-turned-ch8")
        turn(.portrait)
        say("TURN back: the column there \(app.scrollViews["contents-list"].firstMatch.exists), marked \(marked)")
        check(marked == ["ch8"], "3.2 is still marked after the turn back, and not \(marked)")
        shot("mark-turned-back")
    }

    /// The largest text: Contents of the Law, the Menu over the Gallery, its search, and the introduction.
    func testLargest() {
        launch(page: Essay.law.path, textSize: "AccessibilityXXXL")
        let list = openContents()
        usleep(500_000)
        shot("largest-contents")
        let f = list.frame.intersection(window)
        drag(-0.7 * f.height, in: f)
        usleep(500_000)
        shot("largest-contents-further")
        for r in rowsOfContents() where r.frame.maxX > window.maxX + 1 || r.frame.minX < window.minX - 1 { check(false, "a row runs off the side: \(r)") }
        launch(textSize: "AccessibilityXXXL")
        goTo("Gallery")
        openMenu()
        shot("largest-menu-gallery")
        let row = app.buttons["menu-still-point"].firstMatch
        bring(row, "About Still Point in the Menu", in: app.scrollViews.containing(.button, identifier: "menu-still-point").firstMatch.frame.intersection(window))
        shot("largest-menu-still-point")
        tap(row, "About Still Point in the Menu")
        sleep(2)
        shot("largest-story")
        goTo("Home")
        openMenu()
        tap(menuField, "the Menu's field")
        typeFast("therm")
        sleep(1)
        shot("largest-menu-search")
        say("LARGEST the field holds \(holds(menuField)), \(resultCount.exists ? resultCount.label : "no count")")
    }

    // MARK: 2. Copy link's icon

    private struct Film { var at: [Double], shots: [UIImage] }
    private func film(_ seconds: Double, _ act: () -> Void) -> (Film, Double, Double) {
        final class Box: @unchecked Sendable {
            let lock = NSLock()
            var at: [Double] = [], shots: [XCUIScreenshot] = [], over = false
        }
        let box = Box(), ended = DispatchSemaphore(value: 0), zero = CACurrentMediaTime()
        DispatchQueue.global(qos: .userInitiated).async {
            while !box.lock.withLock({ box.over }) {
                let t = CACurrentMediaTime(), s = XCUIScreen.main.screenshot(), u = CACurrentMediaTime()
                box.lock.withLock { box.at.append(((t + u) / 2 - zero) * 1000); box.shots.append(s) }
            }
            ended.signal()
        }
        usleep(250_000)
        let from = (CACurrentMediaTime() - zero) * 1000
        act()
        let to = (CACurrentMediaTime() - zero) * 1000
        usleep(UInt32(seconds * 1_000_000))
        box.lock.withLock { box.over = true }
        _ = ended.wait(timeout: .now() + 5)
        return (Film(at: box.at, shots: box.shots.map(\.image)), from, to)
    }

    /// The frames of a part of the screen side by side, 12 in a row, each with its time under it, from the last still one on.
    private func strip(_ name: String, _ f: (Film, Double, Double), _ part: CGRect) {
        func cut(_ i: UIImage) -> CGImage? {
            guard let cg = i.cgImage else { return nil }
            let k = CGFloat(cg.width) / window.width
            return cg.cropping(to: CGRect(x: part.minX * k, y: part.minY * k, width: part.width * k, height: part.height * k))
        }
        let red: [Double] = f.0.shots.map { share(of: part, in: $0) { r, g, b in r - g > 70 && r - b > 70 } }
        say("FILM \(name): \(f.0.shots.count) pictures, the act from \(Int(f.1)) to \(Int(f.2)) ms; red by time: " + zip(f.0.at, red).map { "\(Int($0)):\(Int($1 * 1000))" }.joined(separator: " "))
        let w: CGFloat = 96, h = w * part.height / part.width, n = f.0.shots.count, rows = (n + 11) / 12
        let format = UIGraphicsImageRendererFormat()
        format.scale = 2
        let image = UIGraphicsImageRenderer(size: CGSize(width: 12 * w, height: CGFloat(rows) * (h + 14)), format: format).image { c in
            UIColor.white.setFill()
            c.fill(CGRect(x: 0, y: 0, width: 12 * w, height: CGFloat(rows) * (h + 14)))
            for k in 0..<n {
                let x = CGFloat(k % 12) * w, y = CGFloat(k / 12) * (h + 14)
                if let cg = cut(f.0.shots[k]) { UIImage(cgImage: cg).draw(in: CGRect(x: x, y: y, width: w - 2, height: h)) }
                ("\(Int(f.0.at[k]))" as NSString).draw(at: CGPoint(x: x + 4, y: y + h), withAttributes: [.font: UIFont.systemFont(ofSize: 10)])
            }
        }
        keep("film-" + name, image)
    }

    private func panelFromTheBar() -> (XCUIElement, CGRect) {
        tap(inFront(buttons("Share")), "Share in the bar")
        let row = app.buttons["Copy link"].firstMatch
        appears(row, "the row of the link")
        let f = atRest(row)
        return (row, CGRect(x: f.minX - 8, y: f.minY, width: 44, height: min(60, f.height)))
    }

    /// One tap, two quick taps, a tap while the clipboard stands there, and Close in the middle: the panel from the bar.
    func testLinkFilmFromTheBar() {
        launch()
        let (row, part) = panelFromTheBar(), f = row.frame, p = CGPoint(x: f.midX, y: f.midY)
        ToolWaits.off()
        strip("one-tap", film(2.8) { tap(at: p) }, part)
        shot("link-panel-after")
        sleep(3)
        strip("two-quick", film(3.2) { tap(at: p); usleep(60_000); tap(at: p) }, part)
        sleep(3)
        strip("second-while-there", film(3.6) { tap(at: p); usleep(900_000); tap(at: p) }, part)
        sleep(3)
        let close = any("share-close").frame
        tap(at: p)
        tapWhere(close)
        goes(any("share-heading"), "the panel, closed in the middle of the motion")
        let (again, part2) = panelFromTheBar()
        let red = share(of: part2) { r, g, b in r - g > 70 && r - b > 70 }
        check(red < 0.002, "the chain is black and still when the panel comes again, red \(red)")
        check(!app.staticTexts["Link copied"].exists, "the panel that comes again does not say that the link is copied")
        shot("link-panel-again")
        strip("after-close", film(2.8) { tap(at: CGPoint(x: again.frame.midX, y: again.frame.midY)) }, part2)
    }

    /// The panel at an article's end, and Reduce Motion.
    func testLinkFilmAtTheEnd() {
        launch()
        openEssay(.finch)
        goToChapter("the-story-was-a-transformer-acted-out-in-a-country-house")
        let button = app.pageShare
        bring(button, "the button at the essay's end")
        tap(button, "the button at the essay's end")
        let row = app.buttons["Copy link"].firstMatch
        appears(row, "the row of the link")
        let f = atRest(row), part = CGRect(x: f.minX - 8, y: f.minY, width: 44, height: min(60, f.height))
        ToolWaits.off()
        strip("at-the-end", film(2.8) { tap(at: CGPoint(x: f.midX, y: f.midY)) }, part)
        shot("link-panel-at-the-end")
        ToolWaits.on()
        launch(.fresh, ["-uiTestingReduceMotion"])
        let (still, part2) = panelFromTheBar(), g = still.frame
        ToolWaits.off()
        strip("reduce-motion", film(2.8) { tap(at: CGPoint(x: g.midX, y: g.midY)) }, part2)
    }

    // MARK: 3. Back

    private static let about = "About Artificial Minds", privacy = "Privacy policy"

    private func settingsToAbout(_ name: String = TryM12Tests.about, line: UInt = #line) {
        let row = buttons(name).firstMatch
        bring(row, "\(name) in Settings", in: openSettings(line: line), line: line)
        tap(row, "\(name) in Settings", line: line)
        goes(any("settings-title"), "Settings, after \(name)", line: line)
        articleShown(name, line: line)
    }

    private func arrowToSettings(_ from: String, line: UInt = #line) {
        tap(app.buttons["reader-back"].firstMatch, "the arrow in \(from)", line: line)
        let there = isThere(any("settings-title"), within: 6)
        check(there, "the arrow in \(from) leads to Settings", line: line)
        if there { atRest(any("settings-title")) }
    }

    private func noSettings(_ when: String, line: UInt = #line) {
        usleep(1_200_000)
        check(!any("settings-title").exists, "no Settings stand there \(when)", line: line)
    }

    /// Three rounds in one go over an essay read to its middle; Close leads to its place each time.
    func testRoundsOverAnEssay() {
        launch(page: Essay.law.path)
        closeTheColumn()
        for _ in 0..<4 { drag(-0.6 * readable.height, speed: 1200) }
        showTheBar()               // the pull that brings the bar back is made before the place is noted
        sleep(1)
        settledLook(pagePart)
        guard let mark = whereTheReaderStands() else { return }
        for round in 1...3 {
            settingsToAbout(round == 2 ? Self.privacy : Self.about)
            if round == 1 { shot("round-about") }
            if round != 3 { usleep(600_000) }                    // the third time the arrow is tapped as soon as it is there
            arrowToSettings("round \(round) over an essay")
            if round == 1 { shot("round-settings-again") }
            closeSettings()
            standsWhereItStood(mark, "the essay after round \(round)")
            noSettings("over the essay after round \(round)")
        }
        // Down into Settings twice, one over the other, and out again step by step.
        settingsToAbout()
        settingsToAbout()
        arrowToSettings("About over About")
        closeSettings()
        check(isInReach(app.readerLogo) && !isPage(.law), "About is under the second Settings")
        arrowToSettings("the first About")
        closeSettings()
        standsWhereItStood(mark, "the essay after two Settings, one over the other")
    }

    /// Over each tab, whose list keeps its place, and Settings over About over a tab.
    func testRoundsOverTheTabs() {
        launch()
        for name in ["Latest", "Gallery", "Experiments", "Home"] {
            goTo(name)
            for _ in 0..<2 { drag(-0.5 * readable.height, speed: 900) }
            usleep(900_000)
            let was = look(readable)
            settingsToAbout()
            usleep(500_000)
            arrowToSettings("About over \(name)")
            closeSettings()
            settledLook(readable)
            let now = look(readable).differs(from: was)
            say("TAB \(name): the list differs by \(now)")
            check(now < 0.03, "\(name) stands where it stood, \(now) of it differs")
            check(tab(name).isSelected, "\(name) is still the tab")
        }
        settingsToAbout()
        settingsToAbout()
        arrowToSettings("About over About over Home")
        closeSettings()
        check(isInReach(app.readerLogo), "About is under those Settings")
        arrowToSettings("About over Home")
        closeSettings()
        check(!app.readerLogo.exists && tab("Home").isSelected, "Home is under the first Settings")
        noSettings("over Home at the end")
    }

    /// A page from Search; a link in About, and back twice; the arrow at once; a finger from the middle of the page; the logo.
    func testRoundsOdd() {
        launch()
        let field = searchInFull(for: "watermark")
        tap(found("search-row"), "the first result")
        articleShown("the article of the result")
        closeTheColumn()
        settledLook(pagePart)
        settingsToAbout()
        let link = app.webViews.links.matching(NSPredicate(format: "label ==[c] 'Privacy policy'")).firstMatch
        bring(link, "the link in About")
        tapLink(link, "the link in About")
        until("the page of the link is there") { !pageHas("illustrated and") && isInReach(app.readerLogo) }
        articleShown("the page of the link")
        sleep(1)
        tap(app.buttons["reader-back"].firstMatch, "the arrow in the page of the link")
        until("About is there again") { pageHas("illustrated and") }
        noSettings("over About, one step back from the link")
        arrowToSettings("About, after a link in it")
        closeSettings()
        check(isInReach(app.readerLogo), "the article of the result is under Settings")
        // At once after the page has come.
        let row = buttons(Self.about).firstMatch
        bring(row, "About in Settings", in: openSettings())
        ToolWaits.off()
        tap(row, "About in Settings")
        let arrow = app.buttons["reader-back"].firstMatch
        until("the arrow of About is there at once", within: 4) { !any("settings-title").exists && isInReach(arrow) }
        tapWhere(arrow.frame)
        let there = isThere(any("settings-title"), within: 6)
        check(there, "an arrow tapped at once leads to Settings")
        if there { atRest(any("settings-title")); closeSettings() }
        // A finger from the middle of the page goes nowhere, or it leads to Settings too.
        settingsToAbout()
        let w = window
        move(from: CGPoint(x: w.midX * 0.8, y: w.midY), to: CGPoint(x: w.maxX - 20, y: w.midY), hold: 0)
        sleep(2)
        let stays = isInReach(app.readerLogo) && !any("settings-title").exists && pageHas("illustrated and")
        let where_ = stays ? "About stays" : any("settings-title").exists ? "Settings" : "another page"
        say("MIDDLE a finger from the middle: \(where_)")
        check(stays || any("settings-title").exists, "a finger from the middle of About skips no Settings")
        if any("settings-title").exists { closeSettings(); settingsToAbout() }
        showTheBar()
        tap(app.readerLogo, "the logo in About")
        homeIsFresh("the logo in About over Settings")
        noSettings("over Home, after the logo")
        openEssay(.toddler)
        noSettings("over the next essay")
        openMenu()
        closeMenu()
        goBack()
        goes(app.readerLogo, "the essay, one step back")
        noSettings("over the tab, one step back from it")
        _ = field
    }

    /// The device is turned while About is up over an essay, and back while Settings is up.
    func testRoundsTurned() {
        launch(page: Essay.law.path)
        closeTheColumn()
        for _ in 0..<3 { drag(-0.6 * readable.height, speed: 1200) }
        showTheBar()               // the pull that brings the bar back is made before the place is noted
        sleep(1)
        settledLook(pagePart)
        guard let mark = whereTheReaderStands() else { return }
        settingsToAbout()
        turn(.landscapeLeft)
        shot("turned-about")
        showTheBar()
        arrowToSettings("About, turned")
        shot("turned-settings")
        let row = buttons(Self.about).firstMatch
        check(isThere(row, within: 3) && isInReach(row), "its row is in sight on the side, at \(row.exists ? row.frame : .null)")
        turn(.portrait)
        sleep(1)
        check(any("settings-title").exists, "Settings stay after the turn back")
        closeSettings()
        standsWhereItStood(mark, "the essay after a turn on the way")
        noSettings("after a turn on the way")
    }

    // MARK: 4. Search

    /// From Home on a new install, at the speed of a person.
    func testThermAtOnce() {
        launch()
        openMenu()
        tap(menuField, "the Menu's field")
        for (k, ch) in "therm".enumerated() {
            typeFast(String(ch), gap: 100)
            say("LETTER \(k + 1): the field holds '\(holds(menuField))'")
            shot("home-letter-\(k + 1)")
        }
        until("results for therm", within: 6) { resultCount.exists }
        say("HOME the field '\(holds(menuField))', \(resultCount.exists ? resultCount.label : "no count"), keyboard \(app.keyboards.firstMatch.exists)")
        check(holds(menuField) == "therm" && app.keyboards.firstMatch.exists, "five letters, and the keyboard is up")
        tap(inFront(buttons("Clear")), "Clear")
        check(isThere(app.buttons["tile-1"].firstMatch, within: 4), "the cards are back after Clear")
        say("CLEAR keyboard \(app.keyboards.firstMatch.exists)")
        typeFast("therm", gap: 40)
        until("results for therm, typed quickly", within: 6) { resultCount.exists && holds(menuField) == "therm" }
        shot("home-therm-quick")
        // A result far down the list, and one step back.
        tap(inFront(buttons("Clear")), "Clear")
        typeFast("memory")
        pressSearchKey()
        goes(app.keyboards.firstMatch, "the keyboard after its Search key")
        until("results for memory") { resultCount.exists }
        let list = searchList
        for _ in 0..<3 { drag(-0.6 * list.height, in: list, speed: 900) }
        usleep(800_000)
        let inner = list.insetBy(dx: 0, dy: 40)
        guard let far = everything().first(where: { (x: Seen) -> Bool in x.type == .button && x.id == "search-row" && inner.contains(x.middle) }) else { return XCTFail("no row far down") }
        shot("memory-far-down")
        let row = found("search-row", String(far.label.prefix(40)))
        say("FAR the row '\(far.label.prefix(60))' stood at \(far.frame)")
        tap(row, "a result far down")
        pageIsUp("the result far down")
        goBack()
        sleep(2)
        shot("memory-back")
        let back = app.textFields["search-field"].firstMatch
        let word = back.exists ? holds(back) : "", place = row.exists ? "at \(row.frame)" : "not made"
        say("FAR back: search \(back.exists), holds '\(word)', the row \(place), in reach \(isInReach(row))")
        check(back.exists && holds(back) == "memory", "the results are back with their word")
        check(isInReach(row), "the result that was opened is in sight again, as it was")
    }

    /// The same far result by way of Search itself: how it stands today.
    func testFarBackInSearch() {
        launch()
        searchInFull(for: "memory")
        until("results for memory") { resultCount.exists }
        let list = searchList
        for _ in 0..<3 { drag(-0.6 * list.height, in: list, speed: 900) }
        usleep(800_000)
        let inner = list.insetBy(dx: 0, dy: 40)
        guard let far = everything().first(where: { (x: Seen) -> Bool in x.type == .button && x.id == "search-row" && inner.contains(x.middle) }) else { return XCTFail("no row far down") }
        let row = found("search-row", String(far.label.prefix(40)))
        tap(row, "a result far down in Search")
        pageIsUp("the result far down")
        goBack()
        sleep(2)
        let place = row.exists ? "at \(row.frame)" : "not made"
        say("SEARCH back: the row \(place), before \(far.frame), in reach \(isInReach(row))")
        shot("search-memory-back")
    }

    /// Over an essay: letters, names for VoiceOver, no such word, Close in the middle, and the Search key; a line of Home; About by its name.
    func testThermOverAnEssay() {
        launch(page: Essay.law.path)
        closeTheColumn()
        for _ in 0..<2 { drag(-0.6 * readable.height, speed: 1200) }
        showTheBar()               // the pull that brings the bar back is made before the place is noted
        sleep(1)
        settledLook(pagePart)
        guard let mark = whereTheReaderStands() else { return }
        openMenu()
        tap(menuField, "the Menu's field")
        typeFast("therm", gap: 100)
        until("results for therm", within: 6) { resultCount.exists }
        check(holds(menuField) == "therm" && app.keyboards.firstMatch.exists, "five letters over an essay, and the keyboard is up")
        shot("essay-therm")
        for s in everything() {
            if s.inPage || s.label.isEmpty || s.id.isEmpty || s.frame.width <= 8 { continue }
            let kind: String
            switch s.type {
            case .button: kind = "button"
            case .textField: kind = "field"
            case .staticText: kind = "words"
            default: continue
            }
            let words = String(s.label.prefix(90))
            say("NAME \(kind) \(s.id): \(words)")
        }
        for word in ["qwzx", "about", "poem"] {
            tap(inFront(buttons("Clear")), "Clear")
            typeFast(word)
            sleep(1)
            var rows: [String] = []
            for s in everything() where s.type == .button && s.id.hasPrefix("search-") { rows.append(String(s.label.prefix(50))) }
            let count = resultCount.exists ? resultCount.label : "no count", said = app.staticTexts[Self.nothingFound].exists
            say("WORD \(word): \(count), said that nothing has it: \(said), rows \(rows.prefix(6))")
            shot("essay-word-\(word)")
        }
        // The line of Home opens in the sheet and has a way back to the results.
        let line = found("search-row", "poem about rain")
        if isThere(line, within: 3) {
            bring(line, "the line of Home", in: searchList)
            tap(line, "the line of Home")
            sleep(2)
            shot("essay-line-of-home")
            say("LINE the field there \(menuField.exists && isInReach(menuField)), back button \(app.navigationBars.buttons.firstMatch.exists)")
            if app.navigationBars.buttons.firstMatch.exists { tap(app.navigationBars.buttons.firstMatch, "the way back to the results"); sleep(1) }
            check(isInReach(menuField) && holds(menuField) == "poem", "the results are there again after Home's line")
        } else { check(false, "the line of Home is among the results of poem") }
        tap(inFront(buttons("Clear")), "Clear")
        typeFast("the")
        tap(inFront(buttons("Close")), "Close in the middle of a word")
        goes(menuField, "the Menu, closed in the middle of a word")
        check(!app.keyboards.firstMatch.exists, "no keyboard is left over the essay")
        standsWhereItStood(mark, "the essay after Close")
        // The Menu starts anew, and a result comes back to the essay.
        openMenu()
        check(holds(menuField).isEmpty, "the field is empty in a new Menu: '\(holds(menuField))'")
        tap(menuField, "the Menu's field")
        typeFast("therm")
        pressSearchKey()
        goes(app.keyboards.firstMatch, "the keyboard after its Search key")
        let other = found("search-row", "Thermodynamics")
        bring(other, "a sentence of another article", in: searchList)
        tap(other, "a sentence of another article")
        until("another page stands over the essay") { isInReach(app.readerLogo) && !isPage(.law) }
        sleep(1)
        shot("essay-result")
        goBack()
        standsWhereItStood(mark, "the essay after a result")
    }

    /// A picture's caption and an experiment, found in the Menu over a tab: Close leads to the results, and Close to the tab.
    func testPictureFromTheMenu() {
        launch()
        goTo("Experiments")
        openMenu()
        tap(menuField, "the Menu's field")
        typeFast("lichen")
        until("results for lichen", within: 6) { resultCount.exists }
        let row = found("search-row")
        tap(row, "a picture's caption")
        appears(any("viewer-close"), "the picture")
        sleep(1)
        shot("picture-from-the-menu")
        closeThePicture()
        sleep(1)
        check(isInReach(app.textFields["search-field"].firstMatch) && holds(app.textFields["search-field"].firstMatch) == "lichen", "the results are back after a picture")
        shot("picture-back")
        if app.textFields["search-field"].exists { closeSearch() }
        check(tab("Experiments").isSelected, "Experiments under them")
        noSettings("there")
        // The next experiment and picture bring no results with them.
        openExperiment("mirror-search")
        tap(inFront(buttons("Close")), "Close in the experiment")
        sleep(2)
        check(!app.textFields["search-field"].exists, "an experiment of the list brings no results as it goes")
        // From a result to the experiment's essay and back.
        openMenu()
        tap(menuField, "the Menu's field")
        typeFast("mirror")
        until("results for mirror", within: 6) { resultCount.exists }
        pressSearchKey()
        goes(app.keyboards.firstMatch, "the keyboard after its Search key")
        let part = found("search-section", "The Mirror Search")
        bring(part, "an experiment among the results", in: searchList)
        tap(part, "an experiment among the results")
        sleep(3)
        shot("mirror-open")
        if app.readerLogo.exists { tap(app.readerLogo, "the logo") }
        homeIsFresh("the logo in what a result opened")
        sleep(2)
        check(!app.textFields["search-field"].exists, "no results come after the logo")
    }

    // MARK: 5. About Still Point

    func testStory() {
        launch()
        goTo("Experiments")
        openMenu()
        check(!app.buttons["menu-still-point"].exists, "no About Still Point over Experiments")
        closeMenu()
        goTo("Gallery")
        settledLook(readable)
        openMenu()
        shot("menu-over-the-gallery")
        closeMenu()
        let words = app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] 'Ninety-Nine Works'")).firstMatch
        let line = app.descendants(matching: .any).matching(NSPredicate(format: "label == 'About Still Point' AND identifier != 'menu-still-point'")).firstMatch
        func open(_ when: String) {
            openMenu()
            tap(app.buttons["menu-still-point"].firstMatch, "About Still Point in the Menu, \(when)")
            goes(app.buttons["tile-1"].firstMatch, "the Menu")
            sleep(2)
            let top = readable.minY
            let at = line.exists ? line.frame : .null, w = words.exists ? words.frame : .null
            say("STORY \(when): its line at \(at), its words at \(w), the list from \(top)")
            check(isInReach(words) && at.minY >= top - 2 && at.minY < top + 70, "the introduction is open at the top, \(when)")
            shot("story-" + when.replacingOccurrences(of: " ", with: "-"))
        }
        open("closed at the start")
        open("open already and in sight")
        for _ in 0..<6 { flick() }
        sleep(1)
        open("open already and far down")
        tap(line, "the line, which closes it")
        goes(words, "the introduction, closed by its line")
        for _ in 0..<4 { flick() }
        ToolWaits.on()
        open("closed again and far down")
        goTo("Latest")
        openMenu()
        check(!app.buttons["menu-still-point"].exists, "no About Still Point over Latest after the Gallery")
        closeMenu()
        goTo("Gallery")
        turn(.landscapeLeft)
        for _ in 0..<3 { flick() }
        open("on its side and far down")
        turn(.portrait)
        shot("story-turned-back")
    }

    /// Is it the turn, or a list that still glides? And does Top of page do the same?
    func testStoryGliding() {
        launch()
        goTo("Gallery")
        settledLook(readable)
        ToolWaits.off()
        let line = app.descendants(matching: .any).matching(NSPredicate(format: "label == 'About Still Point' AND identifier != 'menu-still-point'")).firstMatch
        func go(_ id: String, _ when: String, pause: UInt32) {
            for _ in 0..<3 { flick() }
            sleep(pause)
            let began = Date()
            openMenu()
            tap(app.buttons[id].firstMatch, "\(id), \(when)")
            var seen: [String] = []
            for _ in 0..<6 {
                let y = line.exists ? Int(line.frame.minY) : -99999
                seen.append(String(format: "%.1f s: %d", Date().timeIntervalSince(began), y))
                usleep(400_000)
            }
            let y = line.exists ? line.frame.minY : -99999
            say("GLIDE \(id), \(when): its line at \(seen)")
            check(y >= 0 && y < readable.minY + 100, "\(id) leads there, \(when), at \(y)")
            sleep(2)
        }
        go("menu-still-point", "upright and at once", pause: 0)
        go("menu-still-point", "upright after a pause", pause: 5)
        go("menu-top", "upright and at once", pause: 0)
        turn(.landscapeLeft)
        go("menu-still-point", "on its side after a pause", pause: 5)
        go("menu-still-point", "on its side and at once", pause: 0)
        go("menu-top", "on its side and at once", pause: 0)
        go("menu-top", "on its side after a pause", pause: 5)
    }

    /// The newest commit: asked for while the list glides, five times upright and three on the side; then a finger scrolls at once.
    func testGlideAgain() {
        launch()
        goTo("Gallery")
        settledLook(readable)
        ToolWaits.off()
        let line = app.descendants(matching: .any).matching(NSPredicate(format: "label == 'About Still Point' AND identifier != 'menu-still-point'")).firstMatch
        func place() -> CGFloat { line.exists ? line.frame.minY : -99999 }
        func go(_ when: String) {
            for _ in 0..<3 { flick() }
            openMenu()
            tap(app.buttons["menu-still-point"].firstMatch, "About Still Point, \(when)")
            sleep(3)
            let y = place()
            say("AGAIN \(when): its line at \(Int(y))")
            check(y >= 0 && y < readable.minY + 100, "the introduction is there, \(when), at \(y)")
        }
        for k in 1...4 { go("upright, time \(k)") }
        for _ in 0..<2 { flick() }
        openMenu()
        tap(app.buttons["menu-still-point"].firstMatch, "About Still Point, before a finger scrolls")
        until("the introduction comes", within: 4) { place() > 0 }
        drag(-0.5 * readable.height, speed: 900)
        let left = place()
        sleep(3)
        say("FINGER left it at \(Int(left)), three seconds later \(Int(place()))")
        check(left < 60 && abs(place() - left) < 40, "a finger that scrolls on at once is let go: \(left), then \(place())")
        turn(.landscapeLeft)
        for k in 1...3 { go("on its side, time \(k)") }
    }

    /// Back to a far result that stood under Show more, over Latest; to an article's own row; and a new Search after it.
    func testFarBackMore() {
        launch()
        goTo("Latest")
        openMenu()
        tap(menuField, "the Menu's field")
        typeFast("memory")
        pressSearchKey()
        goes(app.keyboards.firstMatch, "the keyboard after its Search key")
        let more = found("search-more")
        bring(more, "Show more", in: searchList)
        let before = everything().filter { $0.id == "search-row" }.map(\.label)
        tap(more, "Show more")
        sleep(1)
        let new = everything().first(where: { (x: Seen) -> Bool in x.id == "search-row" && !before.contains(x.label) })
        guard let new else { return XCTFail("no row came with Show more") }
        let row = found("search-row", String(new.label.prefix(40)))
        bring(row, "a row that came with Show more", in: searchList)
        tap(row, "a row that came with Show more")
        pageIsUp("its page")
        goBack()
        sleep(2)
        shot("more-back")
        check(isInReach(row), "the row under Show more is in sight again, at \(row.exists ? row.frame : .null)")
        // The finger scrolls on from there, and nothing pulls the list back.
        let list = searchList
        drag(-0.5 * list.height, in: list, speed: 900)
        let at = row.exists ? row.frame.minY : -9999
        sleep(2)
        let then = row.exists ? row.frame.minY : -9999
        check(abs(at - then) < 3, "the list stays where the finger left it, \(at) and \(then)")
        closeSearch()
        check(tab("Latest").isSelected, "Latest under the results")
        openMenu()
        tap(menuField, "the Menu's field")
        typeFast("memory")
        pressSearchKey()
        goes(app.keyboards.firstMatch, "the keyboard after its Search key")
        let group = found("search-group", "Your Order")
        bring(group, "an article far down", in: searchList)
        tap(group, "an article far down")
        pageShown(.truck)
        goBack()
        sleep(2)
        shot("group-back")
        check(isInReach(group), "the article far down is in sight again")
    }
}
