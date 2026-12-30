import XCTest

/// Scratch, never merge: the tester's own tries of fable/two-1229-m20.
final class TryM23Tests: FingerCase {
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

    private func signal(_ signal: String) {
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

    // MARK: The website's lists

    private func site(_ version: String) throws -> (MadeUpSite, [String], [String: String]) {
        let s = try MadeUpSite(port: madeUpSite("AM_SITE_PORT"))
        s.holdItsList(for: 0); s.serve(version)
        return (s, ["-uiTestingSiteAt", "\(s.port)", Self.namedPictures], ["AM_SITE_TEST_ID": UUID().uuidString])
    }
    private func words(_ mark: String = "TELL") -> String {
        let e = any("try-words")
        _ = comes(within: 6) { e.exists && e.label.hasPrefix(mark) }
        return e.exists ? e.label : "nothing told"
    }
    private func told() -> String { signal("tell"); usleep(500_000); return words() }
    /// The app asks for its list now, and it stands.
    private func ask(_ s: MadeUpSite, _ version: String, _ how: String = "ask") {
        s.serve(version)
        let n = s.timesAsked("/app.json")
        signal(how)
        until("the app asks for its list", within: 12) { s.timesAsked("/app.json") > n }
        sleep(2)
    }
    private func rows(_ name: String) -> [String: CGFloat] {
        let prefix = ["Latest": "latest-", "Home": "band-", "Gallery": "gallery-loaded-", "Experiments": "experiment-"][name]!, part = readable
        return Dictionary(everything().filter { $0.id.hasPrefix(prefix) && !$0.id.hasPrefix("band-title") && part.contains($0.middle) }.map { (name == "Home" ? $0.label : $0.id, $0.frame.minY) }, uniquingKeysWith: { a, _ in a })
    }
    /// How far the rows in sight before have moved, but those under the one that went.
    @discardableResult
    private func moved(_ name: String, _ before: [String: CGFloat], _ what: String, least: CGFloat = 3) -> CGFloat {
        let after = rows(name), gone = before[Essay.likelyStory.title] ?? before["latest-4"] ?? .infinity
        let by = before.filter { $0.value < gone }.compactMap { k, y in after[k].map { $0 - y } }, most = by.max { abs($0) < abs($1) } ?? 9999
        check(abs(most) <= least, "\(what): \(by.count) of \(before.count) rows are still in sight, moved by \(Int(most))")
        if abs(most) > least { say("ROWS before \(before), after \(after)") }
        return most
    }
    private func down(_ n: Int = 2) { for _ in 0..<n { drag(-0.6 * readable.height) }; settledLook(readable); sleep(1) }

    /// Three lists far down, the new list comes while a fourth thing is on the screen, and then a restart.
    func testListsBehindOtherTabsAndAfterARestart() throws {
        let (s, start, own) = try site("a")
        launch(.keeping, start, environment: own); sleep(4)
        var before: [String: [String: CGFloat]] = [:]
        for name in ["Latest", "Gallery", "Home"] { goTo(name); down(); before[name] = rows(name) }
        ask(s, "b")
        moved("Home", before["Home"]!, "Home in front")
        for name in ["Latest", "Gallery"] { goTo(name); sleep(2); moved(name, before[name]!, "\(name) behind another tab"); say(told()) }
        for name in ["Latest", "Home", "Gallery"] { goTo(name); sleep(1); before[name] = rows(name) }
        quitAndComeBack(start, environment: own)
        until("the last tab is back", within: Self.patienceAtStart) { tab("Gallery").exists && tab("Gallery").isSelected }
        sleep(3)
        for name in ["Gallery", "Latest", "Home"] { if name != "Gallery" { goTo(name) }; sleep(2); moved(name, before[name]!, "\(name) after a restart, untouched since the new list", least: 12); shot("\(name) after a restart") }
    }

    /// The list comes in while Latest, the Gallery and Home are on their way to their top.
    func testListWhileAListGoesToItsTop() throws {
        let (s, start, own) = try site("a")
        launch(.keeping, start, environment: own); sleep(4)
        var other = true
        for name in ["Latest", "Home", "Gallery"] {
            goTo(name)
            for round in 1...3 {
                down(3)
                ask(s, other ? "b" : "a", "top.ask"); other.toggle(); sleep(1)
                let t = told()
                say("TOP \(name) \(round): \(t)")
                let l = t.components(separatedBy: "lists: ").last ?? "", n = l.components(separatedBy: CharacterSet(charactersIn: "-0123456789").inverted).compactMap(Int.init)
                check(n.count >= 2 && n[0] - n[1] <= 20, "\(name) \(round): it came to its top although the list came in on the way")
                if n.count >= 2, n[0] - n[1] > 20 { tap(tab(name), "the tab again"); sleep(1) }
            }
        }
    }

    /// A card is opened on Home as the list comes in, and a list is thrown as it comes in.
    func testListWhileACardOpensAndAListGlides() throws {
        let (s, start, own) = try site("a")
        launch(.keeping, start, environment: own); sleep(4)
        var version = "b"
        for wait in ["ask.300", "ask.700", "ask.1100"] {
            goTo("Home"); down(1)
            let card = card(.talkingMachine)
            bring(card, "a card")
            s.serve(version); version = version == "b" ? "a" : "b"
            let roll = film(4) { signal(wait); tap(at: CGPoint(x: card.frame.midX, y: card.frame.midY)) }
            develop(roll, "Home: a card opens, the list \(wait)")
            let read = readOfCard(.talkingMachine)
            say("CARD \(wait): way in \(read.exists ? "\(read.frame)" : "none") in \(readable), \(told())")
            check(read.exists && window.contains(read.frame), "\(wait): the open card's way in is in sight")
            shot("the open card, \(wait)")
            tap(inFront(app.buttons.matching(identifier: "bar-title")), "the logo"); sleep(2)
        }
        for wait in ["ask.300", "ask.700", "ask.1100"] {
            goTo("Latest"); sleep(1)
            s.serve(version); version = version == "b" ? "a" : "b"
            let n = s.timesAsked("/app.json")
            signal(wait); flick(); flick(); flick(down: false)
            sleep(4)
            let t = told()
            say("GLIDE \(wait): asked \(s.timesAsked("/app.json") - n), \(t)")
            check(!t.contains("PAST") && t.contains(version == "a" ? "pieces 17" : "pieces 17"), "\(wait): the list stands inside its ends")
            tap(tab("Latest"), "the tab again"); sleep(1)
            check(app.buttons["latest-11"].firstMatch.exists == (version == "a"), "\(wait): the newest list is there after a glide")
        }
        // Away in the middle of a glide.
        goTo("Latest"); s.serve(version); flick(); XCUIDevice.shared.press(.home); sleep(2); signal("ask"); sleep(4); app.activate(); sleep(4)
        tap(tab("Latest"), "the tab again"); sleep(1)
        check(app.buttons["latest-11"].firstMatch.exists == (version == "b"), "away in a glide: the newest list is there, \(told())")
    }

    /// At the very end of a list a much shorter one comes in, and longer again.
    func testAShorterListAtTheEnd() throws {
        let (s, start, own) = try site("a")
        launch(.keeping, start, environment: own); sleep(4)
        for name in ["Latest", "Home", "Gallery"] {
            goTo(name)
            for _ in 0..<(name == "Gallery" ? 14 : 5) { flick() }
            sleep(3)
            let before = rows(name)
            for v in ["few", "a"] {
                ask(s, v); sleep(1)
                let t = told()
                check(!t.contains("PAST") && !rows(name).isEmpty, "\(name) at its end, the list \(v): \(t)")
            }
            say("END \(name): before \(before), after \(rows(name))")
            shot("\(name) at its end, after a shorter and a longer list")
        }
    }

    /// A new picture stands over the reader in the Gallery: at rest, with a picture open, and at the next start.
    func testAPictureAboveTheReader() throws {
        let (s, start, own) = try site("a")
        launch(.keeping, start, environment: own); sleep(4)
        goTo("Gallery")
        for depth in [2, 4] {
            down(depth); let before = rows("Gallery"); shot("Gallery before, \(depth)")
            let roll = film(3) { signal("tell"); s.serve("above"); signal("ask") }
            develop(roll, "Gallery, a new picture above, \(depth)")
            let after = rows("Gallery"), same = before.keys.filter { after[$0] != nil }
            say("ABOVE \(depth): \(same.count) of \(before.count) pictures still in sight, before \(before), after \(after), \(told())")
            shot("Gallery after, \(depth)")
            check(!same.isEmpty && told().contains("pictures 100"), "depth \(depth): pictures that were in sight still are")
            tap(tab("Gallery"), "the tab again"); sleep(1); ask(s, "a")
        }
        down(3)
        guard let tile = everything().filter({ $0.id.hasPrefix("gallery-loaded-") && readable.insetBy(dx: 0, dy: 30).contains($0.frame) }).first else { return check(false, "no picture in sight") }
        let e = app.buttons[tile.id].firstMatch
        tap(e, "a picture"); appears(any("viewer-title"), "the picture"); sleep(1)
        let name = pictureName
        ask(s, "above")
        check(pictureName == name, "the open picture stays the same one")
        develop(film(2) { closeThePicture() }, "Close, with a new picture above")
        sleep(1)
        check(e.exists && window.intersects(e.frame) && isInReach(e), "after Close its tile is in sight, it stood at \(Int(tile.frame.minY)), now \(e.exists ? Int(e.frame.minY) : -1)")
        shot("Gallery after Close, with a new picture above")
        let last = rows("Gallery")
        quitAndComeBack(start, environment: own); sleep(5)
        say("ABOVE after a restart: \(rows("Gallery").keys.filter { last[$0] != nil }.count) of \(last.count) still in sight")
    }

    // MARK: The connection

    /// The site is away at the start, and when it answers again its list hangs. Then all is well.
    func testTheSiteAnswersButItsListHangs() throws { try hangs() }
    func testTheSiteAnswersButItsListHangsAgain() throws { try hangs() }
    private func hangs() throws {
        let (s, start, own) = try site("b")
        s.holdItsList(for: 60)
        launch(.keeping, start + ["-uiTestingCutAt", "0", "-uiTestingCutFor", "8"], environment: own)
        goTo("Latest")
        let line = app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'No connection'")).firstMatch
        var at: [String] = []
        for k in 0..<9 { sleep(5); at.append("\(k * 5 + 5)s \(line.exists ? "offline" : "online") asked \(s.timesAsked("/app.json"))") }
        s.holdItsList(for: 0)
        for k in 0..<18 { sleep(5); at.append("well since \(k * 5 + 5)s \(line.exists ? "offline" : "online") asked \(s.timesAsked("/app.json"))\(app.buttons["latest-11"].firstMatch.exists ? " new list" : "")") }
        say("HANGS \(at)")
        shot("90 seconds after the site is well again")
        check(!line.exists, "90 seconds after the site is well again the line No connection is gone")
        check(app.buttons["latest-11"].firstMatch.exists, "and the site's list is there")
        leaveAndReturn(); sleep(6)
        say("HANGS after another app: \(line.exists ? "offline" : "online"), new list \(app.buttons["latest-11"].firstMatch.exists)")
    }

    /// The first start with a slow answer, while the reader scrolls and reads.
    func testASlowFirstStartWhileReading() throws {
        let (s, start, _) = try site("b")
        s.holdItsList(for: 6)
        launch(.fresh, start)
        goTo("Latest"); down(1)
        let before = rows("Latest")
        openEssay(.toddler); sleep(9); leaveTheReader(); sleep(1)
        s.holdItsList(for: 0)
        say("SLOW \(before) then \(rows("Latest")), \(told())")
        tap(tab("Latest"), "the tab again"); sleep(1)
        check(app.buttons["latest-11"].firstMatch.exists, "the new list is there behind the essay")
        s.serve("b"); let n = s.timesAsked("/app.json"); sleep(30)
        check(s.timesAsked("/app.json") - n <= 1, "in half a minute of rest the app asks \(s.timesAsked("/app.json") - n) times")
    }

    // MARK: The app is updated, and odd dates

    private func titleNow() -> String {
        goTo("Latest"); sleep(1)
        for (id, name) in [("9", "Older List"), ("8", "Equal List"), ("7", "Newer List"), ("6b", "No Date List"), ("5", "Bad Date List")] where !app.buttons["latest-" + id].firstMatch.exists { return name }
        return app.buttons["latest-4"].firstMatch.exists ? "Same Camera, the app's own" : "the changed site's"
    }

    /// run_tests.sh has put build 65's code on this simulator and started it once with each of three lists. This app is laid over it.
    func testUpdateOverBuild65() throws {
        for (n, list, want) in [(1, "older", "Same Camera"), (2, "equal", "Equal List"), (3, "newer", "Newer List")] {
            let s = try MadeUpSite(port: madeUpSite("AM_SITE_PORT")), own = ["AM_SITE_TEST_ID": "0000000\(n)-0000-4000-8000-000000000000"], at = ["-uiTestingSiteAt", "\(s.port)"]
            s.holdItsList(for: 0); s.serve(list)
            for time in ["first", "second"] {
                launch(.keeping, at + ["-uiTestingOffline"], environment: own); sleep(3)
                let t = titleNow(); shot("update, kept list \(list), offline, \(time) start")
                check(t.contains(want), "update over a kept list that is \(list), offline, \(time) start: \(t)")
            }
            launch(.keeping, at, environment: own); sleep(6)
            check(titleNow().lowercased().contains(list), "then the site still has the list \(list): \(titleNow())")
            s.serve("b"); launch(.keeping, at, environment: own); sleep(6); _ = titleNow()
            check(app.buttons["latest-11"].firstMatch.exists, "then the site has a new essay, after \(list)")
        }
    }

    func testListsWithOddDates() throws {
        for (list, want) in [("nodate", "No Date List"), ("baddate", "Bad Date List"), ("older", "Same Camera"), ("newer", "Newer List")] {
            let (_, start, own) = try site(list)
            launch(.keeping, start, environment: own); sleep(7)
            let on = titleNow()
            launch(.keeping, start + ["-uiTestingOffline"], environment: own); sleep(3)
            let off = titleNow()
            check(on.lowercased().contains(list == "nodate" ? "no date" : list == "baddate" ? "bad date" : list), "the list \(list) on the first start: \(on)")
            check(off.contains(want), "the list \(list) at the next start, offline: \(off)")
        }
    }

    // MARK: How smoothly a throw goes

    func testThrowsAreSmooth() {
        launch(.fresh, [Self.namedPictures]); sleep(6)
        for round in 1...3 {
            for name in ["Home", "Latest", "Gallery"] {
                goTo(name); sleep(1)
                signal("meter.on"); usleep(300_000)
                for _ in 0..<4 { flick() }
                for _ in 0..<4 { flick(down: false) }
                sleep(1); signal("meter.off"); usleep(400_000)
                say("SMOOTH \(name) \(round): \(words("METER"))")
                tap(tab(name), "the tab again"); sleep(1)
            }
        }
    }

    // MARK: The watch over the site (de402a57)

    private var noLine: XCUIElement { app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'No connection'")).firstMatch }
    private var newest: Bool { app.buttons["latest-11"].firstMatch.exists }
    /// Every request goes through the app's own counter: a cut long over.
    private let counted = ["-uiTestingCutAt", "0", "-uiTestingCutFor", "0.01"]
    /// What stands on Latest every two seconds.
    private func diary(_ seconds: Int, _ s: MadeUpSite) -> [String] {
        var out: [String] = []
        for k in 0..<(seconds / 2) { sleep(2); out.append("\(k * 2 + 2):\(noLine.exists ? "off" : "on")\(newest ? "+" : "")\(s.timesAsked("/app.json"))") }
        return out
    }

    func testTheListHangsOnceAndTwice() throws {
        for times in [1, 2] {
            let (s, start, own) = try site("b"), n = s.timesAsked("/app.json")
            s.holdItsList(for: 60)
            launch(.keeping, start + ["-uiTestingCutAt", "0", "-uiTestingCutFor", "6"], environment: own)
            goTo("Latest")
            until("the list hangs \(times) time(s)", within: 60) { s.timesAsked("/app.json") >= n + times }
            s.holdItsList(for: 0)
            let began = Date()
            until("the new list, after \(times)", within: 60) { newest }
            say("HUNG \(times): the new list \(Int(Date().timeIntervalSince(began))) s after the site was well, \(told())")
            let after = diary(40, s)
            say("HUNG \(times), then: \(after)")
            check(!noLine.exists, "hung \(times): no line, and it stays away")
            check(!after.contains { $0.contains("off") }, "hung \(times): the line does not come back")
        }
    }

    /// Requests fail every two seconds with a site that is well, then the site comes and goes every four seconds.
    func testRequestsThatFailAndASiteThatComesAndGoes() throws {
        for flap in [false, true] {
            let (s, start, own) = try site("a")
            launch(.keeping, start + counted + (flap ? ["-uiTestingForce", "FLAP"] : []), environment: own); sleep(5)
            goTo("Latest")
            say("STORM flap \(flap), before: \(told())")
            let began = Date()
            var line = 0, looks = 0
            while Date().timeIntervalSince(began) < 80 { signal("fail"); usleep(1_900_000); looks += 1; if noLine.exists { line += 1 } }
            say("STORM flap \(flap), after 80 s of failures, the line on \(line) of \(looks) looks: \(told())")
            sleep(30)
            say("STORM flap \(flap), 30 s later: \(told()), line \(noLine.exists)")
            if !flap { check(!noLine.exists, "the line is gone after the failures") }
        }
    }

    /// After a list that hung, the site has a broken list. How often is it asked for, and does the good one come then?
    func testABrokenListAfterOneThatHung() throws {
        let (s, start, own) = try site("a")
        launch(.keeping, start + counted, environment: own); sleep(5)
        goTo("Latest")
        s.holdItsList(for: 60); signal("ask")
        let n = s.timesAsked("/app.json")
        until("the list hangs", within: 20) { s.timesAsked("/app.json") > n || noLine.exists }
        s.serve("bad-html"); s.holdItsList(for: 0); sleep(10)
        say("BROKEN \(told()); \(diary(150, s))")
        s.serve("b")
        until("the good list comes by itself", within: 75) { newest }
        let last = s.timesAsked("/app.json"); sleep(70)
        check(s.timesAsked("/app.json") == last, "with the good list the asking ends: \(s.timesAsked("/app.json") - last) more")
    }

    /// The watch runs, and the app goes to the background for 50 seconds.
    func testTheWatchInTheBackground() throws {
        let (s, start, own) = try site("b")
        s.holdItsList(for: 60)
        launch(.keeping, start + ["-uiTestingCutAt", "0", "-uiTestingCutFor", "6"], environment: own)
        goTo("Latest"); sleep(12)
        XCUIDevice.shared.press(.home)
        var asked: [Int] = []
        for _ in 0..<10 { sleep(5); asked.append(s.timesAsked("/app.json")) }
        s.holdItsList(for: 0)
        app.activate()
        let began = Date()
        until("the new list, back in the app", within: 70) { newest }
        say("BACKGROUND asked \(asked), the new list \(Int(Date().timeIntervalSince(began))) s after the return, \(told())")
        sleep(5)
        check(!noLine.exists, "and the line is gone")
    }

    // MARK: The words for Search

    private func finds(_ s: MadeUpSite, _ when: String) -> Bool {
        searchInFull(for: s.says("word")); sleep(1)
        let one = app.staticTexts["1 result"].firstMatch.exists
        shot("Search, \(when)"); closeSearch()
        say("WORDS \(when): \(one)")
        return one
    }

    func testTheWordsForSearchComeLater() throws {
        for quits in [false, true] {
            let (s, start, own) = try site("a")
            s.holdItsWords(for: 0)
            launch(.keeping, start + counted, environment: own); sleep(5)
            goTo("Latest")
            s.holdItsWords(for: 60); s.serve("b"); signal("ask")
            until("the new list", within: 20) { newest }
            sleep(2)
            check(!finds(s, "while they hang, quits \(quits)"), "the new words are not there yet")
            if quits {
                app.terminate(); s.holdItsWords(for: 0)
                launch(.keeping, start + counted, environment: own); sleep(6)
            } else { sleep(8); s.holdItsWords(for: 0); sleep(25) }
            say("WORDS \(told())")
            check(finds(s, "later, quits \(quits)"), "the new words have come, quits \(quits)")
            goTo("Latest"); let n = s.timesAsked("/search-index.json"); sleep(25)
            check(s.timesAsked("/search-index.json") == n && !noLine.exists, "and nobody asks for them any more")
        }
    }
}
