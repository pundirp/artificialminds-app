import XCTest

/// Scratch, never merge: the tester's own tries of fable/list-1229-m18.
final class TryM19Tests: FingerCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = true
    }

    // MARK: Tools

    private func keep(_ what: String, _ image: UIImage) {
        let a = XCTAttachment(image: image, quality: .medium)
        a.name = what
        a.lifetime = .keepAlways
        add(a)
    }

    private func shot(_ what: String) {
        let image = XCUIScreen.main.screenshot().image, w = min(700, image.size.width * image.scale), k = w / max(1, image.size.width)
        let size = CGSize(width: w, height: image.size.height * k + 22), f = UIGraphicsImageRendererFormat()
        f.scale = 1
        keep(what, UIGraphicsImageRenderer(size: size, format: f).image { c in
            UIColor.yellow.setFill(); c.fill(CGRect(origin: .zero, size: size))
            (what as NSString).draw(at: CGPoint(x: 4, y: 3), withAttributes: [.font: UIFont.systemFont(ofSize: 13)])
            image.draw(in: CGRect(x: 0, y: 22, width: w, height: size.height - 22))
        })
    }

    private func check(_ holds: Bool, _ what: String, line: UInt = #line) {
        say((holds ? "OK " : "FAULT ") + what)
        if !holds {
            shot("FAULT \(what.prefix(70))")
            XCTFail(what, line: line)
        }
    }

    private func tell(_ signal: String) {
        CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(), CFNotificationName("am.try." + signal as CFString), nil, nil, true)
    }

    private struct Frame { let t: Double, image: UIImage, dark: Int, look: Look }

    /// Pictures of the upright screen as fast as they come, while `act` runs and for so many seconds after it, each made small at once.
    private func film(_ seconds: Double, _ act: () -> Void) -> [Frame] {
        final class Roll: @unchecked Sendable {
            let lock = NSLock()
            var all: [(Double, UIImage)] = [], over = false
        }
        let roll = Roll(), done = DispatchSemaphore(value: 0), began = Date()
        DispatchQueue.global(qos: .userInitiated).async {
            while !roll.lock.withLock({ roll.over }) {
                autoreleasepool {
                    let t = Date().timeIntervalSince(began), big = XCUIScreen.main.screenshot().image, f = UIGraphicsImageRendererFormat()
                    f.scale = 1; f.opaque = true
                    let size = CGSize(width: 220, height: (220 * big.size.height / max(1, big.size.width)).rounded())
                    let small = UIGraphicsImageRenderer(size: size, format: f).image { _ in big.draw(in: CGRect(origin: .zero, size: size)) }
                    roll.lock.withLock { roll.all.append((t, small)) }
                }
            }
            done.signal()
        }
        act()
        usleep(UInt32(seconds * 1_000_000))
        roll.lock.withLock { roll.over = true }
        _ = done.wait(timeout: .now() + 5)
        return roll.all.map { t, image in
            // The page's part of the screen: under the bar, over the foot. On an iPad right of the column.
            let s = image.size, part = CGRect(x: s.width * (isPad ? 0.34 : 0.03), y: s.height * 0.12, width: s.width * (isPad ? 0.62 : 0.9), height: s.height * 0.78)
            let px = grey(image, part), count = px.reduce(into: [Int](repeating: 0, count: 256)) { $0[Int($1)] += 1 }
            let paper = count.indices.max { count[$0] < count[$1] } ?? 255
            return Frame(t: t, image: image, dark: px.filter { abs(Int($0) - paper) > 25 }.count, look: Look(px: grey(image, CGRect(origin: .zero, size: s))))
        }
    }

    private func grey(_ image: UIImage, _ part: CGRect) -> [UInt8] {
        guard let cut = image.cgImage?.cropping(to: part.integral) else { return [] }
        var px = [UInt8](repeating: 0, count: cut.width * cut.height)
        guard let c = CGContext(data: &px, width: cut.width, height: cut.height, bitsPerComponent: 8, bytesPerRow: cut.width, space: CGColorSpaceCreateDeviceGray(),
                                bitmapInfo: CGImageAlphaInfo.none.rawValue) else { return [] }
        c.draw(cut, in: CGRect(x: 0, y: 0, width: cut.width, height: cut.height))
        return px
    }

    /// The film's pictures that differ from the one before, side by side with their times. A picture with nothing on the page is marked.
    @discardableResult
    private func develop(_ film: [Frame], _ what: String) -> Int {
        var some: [Frame] = []
        for f in film where some.last.map({ $0.look.differs(from: f.look) > 0.003 || ($0.dark < 5) != (f.dark < 5) }) ?? true { some.append(f) }
        if let last = film.last { some.append(last) }
        if some.count > 32 { let step = Double(some.count - 1) / 31; some = (0..<32).map { some[Int((Double($0) * step).rounded())] } }
        let empty = film.filter { $0.dark < 5 }
        say("FILM \(what): \(film.count) pictures in \(String(format: "%.1f", film.last?.t ?? 0)) s, \(empty.count) empty at \(empty.map { String(format: "%.2f", $0.t) }), dark points \(film.map { "\(String(format: "%.1f", $0.t)):\($0.dark)" }.joined(separator: " "))")
        guard let size = some.first?.image.size else { return 0 }
        let across = 8, rows = (some.count + across - 1) / across, cell = CGSize(width: size.width + 6, height: size.height + 18), fmt = UIGraphicsImageRendererFormat()
        fmt.scale = 1; fmt.opaque = true
        let whole = CGSize(width: cell.width * CGFloat(across), height: cell.height * CGFloat(rows) + 20)
        keep(what, UIGraphicsImageRenderer(size: whole, format: fmt).image { c in
            UIColor(red: 0.8, green: 0.85, blue: 1, alpha: 1).setFill(); c.fill(CGRect(origin: .zero, size: whole))
            (what as NSString).draw(at: CGPoint(x: 4, y: 2), withAttributes: [.font: UIFont.boldSystemFont(ofSize: 14)])
            for (i, f) in some.enumerated() {
                let at = CGPoint(x: CGFloat(i % across) * cell.width, y: 20 + CGFloat(i / across) * cell.height)
                (String(format: "%.2f s%@", f.t, f.dark < 5 ? " EMPTY" : "") as NSString).draw(at: CGPoint(x: at.x + 3, y: at.y), withAttributes: [.font: UIFont.systemFont(ofSize: 12)])
                f.image.draw(at: CGPoint(x: at.x + 3, y: at.y + 15))
            }
        })
        return empty.count
    }

    private var told: String { let t = any("reader-trace-start"); return t.exists ? t.label : "" }
    private func isUp(_ e: Essay) -> Bool { isPage(e) && look(pagePart).ink > Self.blankInk }

    // MARK: 1. The card of an experiment after turns

    private func cards(byTheEssay: Bool) {
        let id = "where-the-light-begins", row = app.buttons["experiment-" + id].firstMatch
        let ways: [(String, UIDeviceOrientation, [UIDeviceOrientation])] = [
            ("upright, turned", .portrait, [.landscapeRight]), ("upright, turned and back", .portrait, [.landscapeRight, .portrait]),
            ("on its side, turned upright", .landscapeRight, [.portrait]), ("on its side, turned upright and back", .landscapeRight, [.portrait, .landscapeRight]),
            ("on its side, not turned", .landscapeRight, [])]
        for (name, start, turns) in ways {
            if app.state == .runningForeground, window.width > window.height { turn(.portrait) }
            launch(textSize: "AccessibilityXXXL")
            if start != .portrait { turn(start) }
            goTo("Experiments")
            let stood = openExperiment(id), first = window
            for t in turns { turn(t) }
            if byTheEssay {
                let link = app.webViews.links.matching(NSPredicate(format: "label CONTAINS[c] 'From the essay'")).firstMatch
                bring(link, "From the essay"); tap(link, "From the essay"); pageShown(.searchMe); leaveTheReader()
            } else { tap(app.buttons["Close"].firstMatch, "Close") }
            goes(app.readerLogo, "the experiment")
            appears(row, "the card")
            sleep(2)
            let f = atRest(row), room = readable, way = byTheEssay ? "essay" : "Close"
            say("CARD \(name), back by \(way): it stood at y \(Int(stood.minY)) to \(Int(stood.maxY)) in \(Int(first.width))x\(Int(first.height)), now y \(Int(f.minY)) to \(Int(f.maxY)) in \(Int(window.width))x\(Int(window.height)), room \(Int(room.minY)) to \(Int(room.maxY))")
            shot("card, \(name), back by \(way), y \(Int(f.minY))")
            if turns.isEmpty || turns.last == start { check(abs(f.minY - stood.minY) < 4, "\(name), \(way): the list stands as it was left, \(Int(stood.minY)) and now \(Int(f.minY))") }
            else { check(f.minY >= room.minY - 4 && f.minY < room.maxY - 60, "\(name), \(way): the card begins under the bar, at \(Int(f.minY))") }
        }
    }
    func testCardsByClose() { cards(byTheEssay: false) }
    func testCardsByTheEssay() { cards(byTheEssay: true) }

    // MARK: 2. The clock

    /// The screen's upper part as a small picture: the list's own place, whatever is in it.
    private func face() -> Look { settledLook(readable, most: 2) }
    private func isSame(_ a: Look, _ b: Look) -> Bool { a.differs(from: b) < 0.02 }

    private func openAndClose(_ name: String) {
        if name == "Gallery" { if openAPicture() != nil { closeThePicture() }; return }
        guard let row = everything().filter({ $0.id.hasPrefix(name == "Latest" ? "latest-" : "experiment-") && readable.insetBy(dx: 0, dy: 20).contains($0.middle) }).first else { return check(false, "\(name) has no row in sight") }
        tap(app.buttons[row.id].firstMatch, "a row of \(name)")
        appears(app.readerLogo, "what it opens")
        sleep(1); goBack(); goes(app.readerLogo, "what was opened")
        sleep(1)
    }

    func testClockAndAway() {
        launch(.keeping, [Self.namedPictures])
        for name in ["Latest", "Gallery", "Experiments"] {
            goTo(name); sleep(1)
            let top = face(), other = name == "Latest" ? "Gallery" : "Latest"
            func down(_ n: Int = 2) { for _ in 0..<n { drag(-0.7 * readable.height) }; settledLook(readable) }
            down()
            if isSame(face(), top) { say("\(name) fits on this screen"); continue }
            tapTheClock(); sleep(2)
            check(isSame(face(), top), "\(name): the clock goes to the top")
            goTo(other); goTo(name); sleep(1)
            check(isSame(face(), top), "\(name): top after the clock and another tab")
            down(); openAndClose(name); tapTheClock(); sleep(2)
            check(isSame(face(), top), "\(name): the clock after something was opened")
            goTo(other); goTo(name); sleep(1)
            check(isSame(face(), top), "\(name): opened, clock, another tab and back")
            leaveAndReturn(); sleep(1)
            check(isSame(face(), top), "\(name): opened, clock, another app and back")
            down(1); flick(); tapTheClock(); sleep(1); tapTheClock(); sleep(2)
            check(isSame(face(), top), "\(name): the clock while the list glides, tapped twice")
            down(1); let place = face(); openAndClose(name)
            check(isSame(face(), place), "\(name): after the clock, a new place is kept over something opened")
            goTo(other); goTo(name); sleep(1)
            check(isSame(face(), place), "\(name): and over another tab")
            tapTheClock(); sleep(2)
        }
    }

    /// Far down, quit, and back at that place: rows above were never drawn in this start. Then the clock, and one more quit.
    func testClockAfterARestart() {
        launch(.keeping, [Self.namedPictures])
        var tops: [String: Look] = [:]
        for name in ["Latest", "Experiments", "Gallery"] {
            goTo(name); sleep(1)
            tops[name] = face()
            for _ in 0..<(name == "Gallery" ? 7 : 2) { flick() }
            sleep(2)
        }
        let deep = face()
        quitAndComeBack([Self.namedPictures])
        until("the last tab is back", within: Self.patienceAtStart) { tab("Gallery").exists && tab("Gallery").isSelected }
        sleep(3)
        say("the gallery came back where it was: \(isSame(face(), deep))")
        shot("gallery back after a quit")
        for name in ["Gallery", "Latest", "Experiments"] {
            if name != "Gallery" { goTo(name); sleep(2) }
            say("\(name) came back away from its top: \(!isSame(face(), tops[name]!))")
            tapTheClock(); sleep(3)
            check(isSame(face(), tops[name]!), "\(name): the clock goes to the top after a restart")
        }
        goTo("Gallery")
        quitAndComeBack([Self.namedPictures])
        until("the last tab is back", within: Self.patienceAtStart) { tab("Gallery").exists && tab("Gallery").isSelected }
        for name in ["Gallery", "Latest", "Experiments"] {
            if name != "Gallery" { goTo(name) }
            sleep(3)
            check(isSame(face(), tops[name]!), "\(name): at its top at the next start, after a clock in a list that came back far down")
        }
    }

    // MARK: 3. A throw past the end

    private var strip: XCUIElement { app.buttons["continue-reading"].firstMatch }
    private func offered(_ when: String) -> String {
        sleep(3); leaveTheReader(); goTo("Home"); sleep(1)
        let s = strip.exists ? strip.label : "nothing"
        say("STRIP \(when): \(s)")
        shot("Home, \(when)")
        return s
    }
    private func readTheMiddle() {
        launch()
        openEssay(.toddler)
        read(for: 22)
    }

    func testThrowWithSourcesOpen() {
        readTheMiddle()
        goToChapter("sources")
        until("the sources stand open") { pageHas("Milestones by 2 years") }
        flick(down: false); flick(down: false); flick(down: false); sleep(1)
        say("up in the essay: \(pageWordsInSight().map { $0.label }.prefix(3))")
        for _ in 0..<7 { flick() }
        sleep(1)
        say("after the throw: \(pageWordsInSight().map { $0.label }.prefix(3))")
        check(!offered("a throw into the open sources").contains(Essay.toddler.title), "a throw into the open sources counts as read")
    }

    func testThrowWithSourcesClosed() {
        readTheMiddle()
        for _ in 0..<40 { flick(); if (pageWordsInSight().map(\.label).joined(separator: " ")).contains("Continue reading") { break } }
        sleep(1)
        say("after the throw: \(pageWordsInSight().map { $0.label }.prefix(5))")
        check(!offered("a throw past the end, sources closed").contains(Essay.toddler.title), "a throw past the end with the sources closed counts as read")
    }

    /// Sources by Contents from the middle, read there with a finger, the page's process ended there too: the essay was not read to its end.
    func testALookAtTheSourcesIsNotRead() {
        readTheMiddle()
        goToChapter("sources")
        until("the sources stand open") { pageHas("Milestones by 2 years") }
        flick(); sleep(1); flick(); sleep(1)
        let was = pageWordsInSight().first?.label ?? "none", mark = whereTheReaderStands()
        develop(film(7) { tell("kill.shown") }, "the process ends in the open sources")
        until("the page is back", within: 15) { isUp(.toddler) || !pageWordsInSight().isEmpty }
        say("SOURCES before: \(was); after: \(pageWordsInSight().map { $0.label }.prefix(3))")
        if let mark { standsWhereItStood(mark, "in the open sources") }
        drag(-0.3 * readable.height); sleep(1); drag(-0.3 * readable.height)
        check(offered("a look at the sources").contains(Essay.toddler.title), "a look at the sources from the middle, with the process ended there, is not read")
    }

    // MARK: 4. The logo

    func testLogoAtRestAtFourSizes() {
        for size in ["XS", "M", "XXXL", "AccessibilityXXXL"] {
            var seen: [(CGRect, Look)] = []
            for switches in [[], ["-uiTestingForce", "PLAINNAME"]] {
                launch(.fresh, switches, textSize: size)
                let f = atRest(app.buttons["bar-title"].firstMatch).insetBy(dx: -2, dy: 0).integral
                settledLook(f)
                seen.append((f, pixels(f, in: XCUIScreen.main.screenshot().image)))
            }
            let off = seen[0].1.differs(from: seen[1].1)
            check(seen[0].0 == seen[1].0 && off < 0.002, "the logo at rest at \(size) is the drawing alone, \(off) of its pixels differ")
        }
    }

    func testLogoThroughATurnAndAPress() {
        for size in ["XS", "L", "AccessibilityXXXL"] {
            ToolWaits.off()
            launch(.fresh, ["-uiTestingJuggleAt", "300"], textSize: size)
            let logo = app.buttons["bar-title"].firstMatch, f = atRest(logo), rest = settledLook(f)
            tap(logo, "the logo"); usleep(900_000)
            check(look(f).differs(from: rest) > 0.002, "\(size): the name juggles")
            turn(.landscapeLeft)
            shot("logo at \(size) on its side after a turn in the juggle")
            tap(app.buttons["bar-title"].firstMatch, "the logo on its side"); usleep(900_000)
            shot("logo at \(size), a second juggle on its side")
            turn(.portrait); sleep(1)
            check(settledLook(f).differs(from: rest) < 0.002, "\(size): at rest as before after both turns")
            ToolWaits.on()

            launch(.fresh, ["-uiTestingReduceMotion", "-uiTestingForce", "STILLENDS"], textSize: size)
            goTo("Latest")
            let g = atRest(inFront(app.buttons.matching(identifier: "bar-title"))), before = settledLook(g)
            develop(film(1.5) { drag(readable.height * 0.4, from: CGPoint(x: g.midX, y: g.midY), rest: 2.5) }, "\(size): Reduce Motion goes off under the finger")
            check(settledLook(g).differs(from: before) < 0.002, "\(size): the name is dark again after the press")
            tap(inFront(app.buttons.matching(identifier: "bar-title")), "the logo of Latest"); sleep(3)
            check(tab("Home").isSelected && settledLook(g).differs(from: before) < 0.01, "\(size): a tap afterwards goes Home and the name rests")
        }
    }

    // MARK: 5. An essay taken off

    private func site() throws -> (MadeUpSite, [String], [String: String]) {
        let s = try MadeUpSite(port: madeUpSite("AM_SITE_PORT"))
        s.holdItsList(for: 0)
        return (s, ["-uiTestingSiteAt", "\(s.port)"], ["AM_SITE_TEST_ID": UUID().uuidString])
    }
    private func ask(_ s: MadeUpSite, _ version: String) {
        s.serve(version)
        let n = s.timesAsked("/app.json")
        tell("ask")
        until("the app asks for its list", within: 10) { s.timesAsked("/app.json") > n }
    }
    private func inLatest(_ e: Essay) -> XCUIElement { app.buttons["latest-" + e.id].firstMatch }

    func testTakenOffWhileOpen() throws {
        let (s, start, own) = try site(), gone = Essay.likelyStory
        s.serve("a")
        launch(.keeping, start, environment: own)
        // At the top.
        openEssay(gone); sleep(2)
        develop(film(4) { ask(s, "b") }, "taken off at the top")
        check(isUp(gone), "taken off at the top: the page stands")
        drag(-0.7 * readable.height)
        check(look(pagePart).ink > Self.blankInk, "and it scrolls")
        develop(film(2) { goBack() }, "back from the essay taken off")
        goes(app.readerLogo, "the reader")
        appears(inLatest(.camera), "Latest")
        check(!inLatest(gone).exists, "Latest has it no more"); shot("Latest after the essay was taken off")

        // In the middle, with another article over it, then back twice.
        ask(s, "a"); sleep(2)
        openEssay(gone)
        for _ in 0..<4 { drag(-0.7 * readable.height) }
        sleep(1)
        let mark = whereTheReaderStands()
        develop(film(4) { ask(s, "b") }, "taken off in the middle")
        if let mark { standsWhereItStood(mark, "in the middle, taken off") }
        showTheBar()
        shot("the bar over an essay taken off")
        say("Contents is there: \(app.buttons["Contents"].firstMatch.exists)")
        let mark2 = whereTheReaderStands()
        openFromTheMenu(.law)
        develop(film(2) { goBack() }, "from the Law back to the essay taken off")
        sleep(1)
        check(isPage(gone), "one step back is the essay taken off")
        if let mark2 { standsWhereItStood(mark2, "back in the essay taken off") }
        // Its page process ends.
        develop(film(8) { tell("kill.shown") }, "the process of an essay taken off ends")
        shot("after the process of an essay taken off ended")
        say("TAKENOFF after its process ended: page \(app.readerLogo.exists ? "up" : "gone"), \(told.suffix(300))")
        if app.readerLogo.exists {
            check(look(pagePart).ink > Self.blankInk, "the essay taken off is back after its process ended")
            // The site is gone too.
            quitAndComeBack(["-uiTestingOffline"], environment: own)
        }
        sleep(4); shot("next start, offline, after a quit in the essay taken off")
        check(look(pagePart).ink > Self.blankInk, "the next start is not empty")
    }

    func testTakenOffAndNotOnTheDevice() throws {
        let (s, start, own) = try site(), title = s.says("newTitle")
        s.serve("b")
        launch(.keeping, start, environment: own)
        goTo("Latest")
        let new = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'latest-' AND label CONTAINS %@", title)).firstMatch
        if !isThere(new, within: 4) { ask(s, "b") }
        bring(new, "the new essay")
        s.serve("a")                                    // its page is gone, and the app's list still has it
        develop(film(5) { tap(new, "the new essay") }, "an essay that is not on the device, its page gone")
        shot("the page is gone, the list still has it")
        ask(s, "a"); sleep(2)
        shot("now the list has it no more")
        let again = app.buttons["Try again"].firstMatch
        if again.exists {
            develop(film(4) { tap(again, "Try again") }, "Try again on an essay that is gone")
            goes(app.readerLogo, "the reader, by itself")
            appears(inLatest(.camera), "Latest")
        } else { check(false, "Try again is not there") }
        // Over another essay: one step back is that one.
        ask(s, "b"); sleep(1)
        openEssay(.law); drag(-0.7 * readable.height); drag(-0.7 * readable.height); sleep(1)
        let mark = whereTheReaderStands()
        s.serve("a")
        let list = openMenu(), tile = app.buttons["tile-11"].firstMatch
        if !tile.exists, app.buttons["menu-more"].firstMatch.exists { loadMoreArticles(in: list) }
        bring(tile, "the new essay's tile", in: list); tap(tile, "the new essay's tile"); sleep(3)
        ask(s, "a"); sleep(1)
        if app.buttons["Try again"].firstMatch.exists {
            develop(film(4) { tap(app.buttons["Try again"].firstMatch, "Try again") }, "Try again over another essay")
        }
        sleep(1)
        check(isPage(.law), "back at the essay under it")
        if let mark { standsWhereItStood(mark, "the essay under it") }
    }

    // MARK: 6. The page's process ends

    func testProcessEndsInAnEssay() {
        launch()
        openEssay(.law); sleep(1)
        let top = settledLook(window)
        check(develop(film(6) { tell("kill.shown") }, "process ends at the top") == 0, "never empty at the top")
        check(isUp(.law) && settledLook(window).differs(from: top) < 0.05, "at the top as before")
        check(develop(film(9) { tell("kill.shown"); usleep(700_000); tell("kill.shown"); usleep(700_000); tell("kill.shown") }, "process ends three times in a row") == 0, "never empty after three ends")
        until("the page is back", within: 15) { isUp(.law) }
        for _ in 0..<5 { drag(-0.7 * readable.height) }
        sleep(1)
        let mark = whereTheReaderStands()
        check(develop(film(6) { tell("kill.shown") }, "process ends in the middle") == 0, "never empty in the middle")
        until("the page is back", within: 15) { isUp(.law) }
        if let mark { standsWhereItStood(mark, "in the middle") }
        // Away in another app as it happens.
        XCUIDevice.shared.press(.home); sleep(1); tell("kill"); sleep(6)
        develop(film(6) { app.activate() }, "process ended in the background, back in the app")
        until("the page is back", within: 15) { isUp(.law) }
        if let mark { standsWhereItStood(mark, "after the background") }
        // A turn while it is away.
        tell("kill.shown"); turn(.landscapeLeft); sleep(4); shot("process ended, then a turn"); turn(.portrait); sleep(2)
        check(isUp(.law), "the page after an end and two turns")
        if let mark { let now = pageWordsInSight().map(\.label); say("after the turns, the line in sight: \(now.contains(mark.label))"); shot("after an end and two turns") }
    }

    func testProcessEndsAfterASearchResultAndAChapter() {
        launch()
        searchInFull(for: "toddler")
        tap(found("search-row"), "the first result"); articleShown("the result"); sleep(4)
        let mark = whereTheReaderStands(), before = settledLook(window)
        check(develop(film(6) { tell("kill.shown") }, "process ends at a search result, untouched") == 0, "never empty at a result")
        sleep(2)
        if let mark { standsWhereItStood(mark, "at a result") }
        say("the picture at the result differs by \(settledLook(window).differs(from: before))")
        launch(page: Essay.law.path + "#ch3"); sleep(4)
        let there = whereTheReaderStands()
        check(develop(film(6) { tell("kill.shown") }, "process ends at a chapter's address, untouched") == 0, "never empty at a chapter")
        sleep(2)
        if let there { standsWhereItStood(there, "at a chapter") }
        launch(page: "about/about.html"); drag(-0.7 * readable.height); drag(-0.7 * readable.height); sleep(1)
        let about = whereTheReaderStands()
        develop(film(6) { tell("kill.shown") }, "process ends far down About")
        let now = pageItems().first { $0.label == about?.label }?.frame.minY
        say("ABOUT the line stood at \(about?.frame.minY ?? -1), now at \(now ?? -1)")
    }

    func testProcessEndsInAnExperiment() {
        launch()
        openExperiment("mirror-search")
        let page = app.webViews
        for name in ["Begin", "Skip"] { let b = page.buttons[name].firstMatch; bring(b, name); tap(b, name) }
        let field = page.textFields.firstMatch
        appears(field, "the field"); bring(field, "the field"); typeWords("blue sky", into: field, "the field", pause: 1)
        let file = page.buttons["File it"].firstMatch
        appears(file, "File it"); atRest(file); tap(file, "File it"); sleep(2)
        shot("an answer is given")
        check(develop(film(7) { tell("kill.shown") }, "process ends in an experiment with an answer") == 0, "never empty in an experiment")
        shot("the experiment after its process ended")
        check(!pageWordsInSight().isEmpty, "the experiment is back with words")
        let begin = page.buttons["Begin"].firstMatch
        say("EXPERIMENT begins anew: \(begin.exists)")
        if begin.exists { bring(begin, "Begin"); tap(begin, "Begin"); sleep(1); check(!begin.exists || !begin.isHittable, "Begin works again") }
        leaveTheReader()
        // An experiment over an essay, and all processes end.
        openFromItsCardThenExperiment()
        check(develop(film(6) { tell("kill") }, "all processes end in an experiment over an essay") == 0, "never empty in an experiment over an essay")
        develop(film(4) { tap(app.buttons["Close"].firstMatch, "Close") }, "Close, back to the essay whose process ended")
        until("the essay is back", within: 20) { isPage(.searchMe) && look(pagePart).ink > Self.blankInk }
        shot("the essay under the experiment")
    }

    private func openFromItsCardThenExperiment() {
        goTo("Home"); openFromItsCard(.searchMe); goToChapter("ch4")
        let link = app.webViews.links.matching(NSPredicate(format: "label CONTAINS 'Where the Light Begins'")).firstMatch
        bring(link, "the link to the experiment"); tapLink(link, "the link to the experiment")
        appears(app.buttons["Close"].firstMatch, "the experiment"); sleep(2)
    }

    /// The page behind another one loses its process, and the reader comes back to it soon, late, and by a slow swipe.
    func testProcessEndsBehindAnotherPage() {
        for (wait, deep) in [(3, true), (40, true), (40, false)] {
            launch()
            openEssay(.toddler)
            if deep { for _ in 0..<4 { drag(-0.7 * readable.height) } }
            sleep(1)
            showTheBar(); sleep(1)
            let mark = whereTheReaderStands(), name = "\(deep ? "in the middle" : "at the top"), \(wait) s behind"
            openFromTheMenu(.law)
            tell("kill.hidden"); sleep(UInt32(wait))
            let empty = develop(film(5) { goBack() }, "back to a page whose process ended, \(name)")
            check(empty == 0, "never empty, \(name)")
            say("BEHIND \(name): \(told.replacingOccurrences(of: "\n", with: " / ").suffix(700))")
            until("the page is back", within: 20) { isPage(.toddler) && look(pagePart).ink > Self.blankInk }
            if let mark { standsWhereItStood(mark, name) }
            shot("after going back, \(name)")
        }
    }

    // MARK: 7. The folded Duo

    func testDuoLogoOverAnExperiment() {
        for (n, spot) in [0.5, 0.15, 0.85].enumerated() {
            launch()
            openExperiment("mirror-search"); sleep(1)
            let f = atRest(app.readerLogo)
            if n == 0 {
                shot("an experiment on this device")
                say("DUO logo \(f), hittable \(app.readerLogo.isHittable), window \(window), Close \(app.buttons["Close"].firstMatch.frame) hittable \(app.buttons["Close"].firstMatch.isHittable)")
                for x in everything() where x.frame.intersects(f) && !x.inPage { say("DUO at the logo: type \(x.type.rawValue) '\(x.label.prefix(30))' '\(x.id)' \(x.frame)") }
            }
            tap(at: CGPoint(x: f.minX + f.width * spot, y: f.midY)); sleep(3)
            check(!app.readerLogo.exists && tab("Home").isSelected, "a finger at \(spot) of the logo over an experiment goes Home")
            shot("after a finger at \(spot) of the logo")
        }
        launch(); openEssay(.law)
        say("DUO logo over an essay \(app.readerLogo.frame), hittable \(app.readerLogo.isHittable)")
        shot("an essay on this device")
    }

    // MARK: The second round

    private func state(_ what: String) {
        let t = trace.replacingOccurrences(of: "\n", with: " / ")
        let whole = any("reader-trace"), first = whole.exists ? whole.label.components(separatedBy: "\n").first ?? "" : "no reader"
        say("STATE \(what): \(first) | \(t.suffix(1500))")
        say("WORDS \(what): \(everything().filter { [.staticText, .button].contains($0.type) && !$0.label.isEmpty }.map { "\($0.label.prefix(24))@\(Int($0.frame.minY))" }.prefix(24))")
        shot(what)
    }

    private func newRow(_ s: MadeUpSite) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'latest-' AND label CONTAINS %@", s.says("newTitle"))).firstMatch
    }
    private func tapTryAgain(_ what: String) {
        let again = app.buttons["Try again"].firstMatch
        guard again.exists else { say("\(what): there is no Try again"); return }
        develop(film(5) { tap(again, "Try again") }, "\(what), after Try again")
        state("\(what), after Try again")
    }

    /// The list still has the essay, its page is not there and was never on the device. Then the list loses it too.
    func testGoneFromLatest() throws {
        let (s, start, own) = try site()
        s.serve("a")
        launch(.keeping, start, environment: own)
        sleep(4); goTo("Latest"); ask(s, "c")
        let new = newRow(s)
        appears(new, "the new essay in Latest", within: 15)
        develop(film(12) { tap(new, "the new essay") }, "its page is not there")
        state("its page is not there, the list has it")
        ask(s, "a"); sleep(3)
        state("the list has lost it too")
        check(look(pagePart).ink > Self.blankInk, "not empty when the list has lost it")
        tapTryAgain("gone from the list")
        check(!app.readerLogo.exists && inLatest(.camera).exists, "the reader is back in Latest")
        check(!new.exists, "and the row has gone")
    }

    /// The same over another essay, by the Menu.
    func testGoneOverAnotherEssay() throws {
        let (s, start, own) = try site()
        s.serve("a")
        launch(.keeping, start, environment: own)
        sleep(4); ask(s, "c"); sleep(3)
        openEssay(.law); drag(-0.7 * readable.height); drag(-0.7 * readable.height); showTheBar(); sleep(1)
        let mark = whereTheReaderStands()
        openTheNewOne()
        develop(film(12) {}, "over the Law: its page is not there")
        state("over the Law: its page is not there")
        ask(s, "a"); sleep(3)
        state("over the Law: the list has lost it too")
        check(look(pagePart).ink > Self.blankInk, "over the Law: not empty when the list has lost it")
        tapTryAgain("over the Law")
        check(isPage(.law), "back at the Law")
        if let mark { standsWhereItStood(mark, "the Law under it") }
    }

    private func openTheNewOne() {
        let list = openMenu(), tile = app.buttons["tile-11"].firstMatch
        if !tile.exists, app.buttons["menu-more"].firstMatch.exists { loadMoreArticles(in: list) }
        bring(tile, "the new essay's tile", in: list); tap(tile, "the new essay's tile")
    }

    /// The new essay was there, and is taken off soon after it was opened, over another essay: right after the tap, and once it stands.
    func testTakenOffSoonAfterItsOpening() throws {
        let (s, start, own) = try site()
        for early in [true, false] {
            s.serve("b")
            launch(.keeping, start, environment: own)
            ask(s, "b"); sleep(1)
            openEssay(.law); drag(-0.7 * readable.height); drag(-0.7 * readable.height); showTheBar(); sleep(1)
            let mark = whereTheReaderStands(), name = early ? "gone before the tap" : "gone once it stood"
            if early { s.serve("a") }
            openTheNewOne(); sleep(3)
            state("\(name): 3 s after the tap")
            develop(film(8) { ask(s, "a") }, "\(name): the list loses it")
            state("\(name): the list has lost it")
            check(look(pagePart).ink > Self.blankInk, "\(name): the page is not empty")
            tapTryAgain(name)
            sleep(5)
            state("\(name): 5 s later")
            check(look(pagePart).ink > Self.blankInk, "\(name): not empty 5 s later")
            if !isPage(.law) { develop(film(3) { goBack() }, "\(name): back"); state("\(name): back") }
            check(isPage(.law), "\(name): one step back is the Law")
            if let mark { standsWhereItStood(mark, "\(name): the Law under it") }
        }
    }

    /// A picture in sight is opened after a tap on the clock and a drag: where its tile stands before and after.
    func testGalleryPlaceAfterTheClock() {
        launch(.keeping, [Self.namedPictures])
        goTo("Gallery")
        for n in 1...3 {
            drag(-0.7 * readable.height); drag(-0.7 * readable.height); tapTheClock(); sleep(2)
            for _ in 0..<(n + 1) { drag(-0.7 * readable.height) }
            sleep(2)
            guard let tile = everything().filter({ $0.id.hasPrefix("gallery-loaded-") && readable.insetBy(dx: 0, dy: 40).contains($0.frame) }).first else { check(false, "no picture in sight"); continue }
            let e = app.buttons[tile.id].firstMatch, was = atRest(e)
            tap(e, "a picture"); appears(any("viewer-title"), "the picture"); sleep(1); closeThePicture(); sleep(1)
            let now = atRest(e)
            check(abs(now.minY - was.minY) < 3, "round \(n): the picture's tile stands where it stood, \(Int(was.minY)) and now \(Int(now.minY))")
            goTo("Latest"); goTo("Gallery"); sleep(1)
            check(abs(atRest(e).minY - was.minY) < 3, "round \(n): and after another tab, \(Int(atRest(e).minY))")
        }
    }

    /// As the standing test comes there: from Home's card, by the Menu's site map.
    func testDuoLogoAsTheStandingTest() {
        for (n, spot) in [0.5, 0.15, 0.85].enumerated() {
            launch()
            openFromItsCard(.searchMe)
            let map = openTheMenusMap(), mirror = app.scrollViews.containing(.button, identifier: "menu-articles").buttons["The Mirror Search"].firstMatch
            bring(mirror, "The Mirror Search in the site map", in: map); tap(mirror, "The Mirror Search in the site map")
            appears(app.buttons["Close"].firstMatch, "the experiment"); pageIsUp("The Mirror Search"); sleep(2)
            let all = app.buttons.matching(identifier: "reader-home").allElementsBoundByIndex
            for (i, e) in all.enumerated() { say("DUO home button \(i): \(e.frame), hittable \(e.isHittable)") }
            for (i, e) in app.buttons.matching(identifier: "reader-back").allElementsBoundByIndex.enumerated() { say("DUO arrow \(i): \(e.frame), hittable \(e.isHittable)") }
            say("DUO Close \(app.buttons["Close"].firstMatch.frame)")
            if n == 0 { shot("an experiment over an essay from Home") }
            // Where the eye sees the logo: the last of them, in the experiment's own bar.
            guard let f = all.last?.frame else { continue }
            tap(at: CGPoint(x: f.minX + f.width * spot, y: f.midY)); sleep(3)
            shot("after a finger at \(spot) of \(Int(f.minX)), \(Int(f.minY))")
            check(!app.readerLogo.exists && tab("Home").isSelected, "from the site map: a finger at \(spot) of the logo goes Home")
        }
    }

    func testProcessEndsInTheBackground() {
        launch()
        openEssay(.law)
        for _ in 0..<4 { drag(-0.7 * readable.height) }
        sleep(1)
        let mark = whereTheReaderStands()
        for wait in [0, 6] {
            XCUIDevice.shared.press(.home); sleep(1); tell("kill")
            if wait > 0 { sleep(UInt32(wait)) }
            develop(film(6) { app.activate() }, "process ended in the background, back after \(wait) s")
            say("BACKGROUND \(wait): \(told.replacingOccurrences(of: "\n", with: " / ").suffix(500))")
            until("the page is back", within: 15) { isUp(.law) }
            if let mark { standsWhereItStood(mark, "after the background") }
        }
    }

    /// A first start on a new device, while the website has a newer list than the app carries.
    func testTheFirstStartHasTheSitesList() throws {
        let (s, start, own) = try site(), before = s.timesAsked("/app.json")
        s.serve("b")
        launch(.keeping, start, environment: own)
        sleep(6)
        goTo("Latest"); sleep(4)
        say("FIRST the site's list was asked for \(s.timesAsked("/app.json") - before) times, the new essay is there: \(newRow(s).exists)")
        shot("Latest at the first start")
        openEssay(.law)
        say("FIRST \(told.replacingOccurrences(of: "\n", with: " / "))")
        leaveTheReader()
        ask(s, "b"); sleep(3)
        say("FIRST after asking once more: \(newRow(s).exists)")
        quitAndComeBack(start, environment: own); sleep(5)
        goTo("Latest"); sleep(1)
        say("FIRST at the second start: \(newRow(s).exists)")
        shot("Latest at the second start")
    }
}
