import XCTest

/// What a finger does. Every act waits, as a reader's eye does, until the thing it is after stands still.
extension FingerCase {
    private func at(_ p: CGPoint) -> XCUICoordinate {
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: p.x, dy: p.y))
    }

    // MARK: Waiting

    /// Whether `holds` comes true within so many seconds. It looks at once and then every 0.15 seconds. The tool's own
    /// waits look for the first time after a whole second, also when the thing stands there already: that was 200 seconds of
    /// each device's tests (run 51455669155).
    func comes(within seconds: Double, _ holds: () -> Bool) -> Bool {
        let end = Date().addingTimeInterval(seconds)
        while !holds() {
            guard Date() < end else { return false }
            usleep(150_000)
        }
        return true
    }

    func isThere(_ e: XCUIElement, within seconds: Double) -> Bool { comes(within: seconds) { e.exists } }

    /// Waits for something to be there; fails with `what` when it does not come.
    func appears(_ e: XCUIElement, _ what: String, within seconds: Double = 10, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(isThere(e, within: seconds), "\(what): it did not come within \(Int(seconds)) seconds", file: file, line: line)
    }

    func goes(_ e: XCUIElement, _ what: String, within seconds: Double = 8, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(comes(within: seconds) { !e.exists }, "\(what): it was still there after \(Int(seconds)) seconds", file: file, line: line)
    }

    /// Waits until `holds`; fails with `what`.
    func until(_ what: @autoclosure () -> String, within seconds: Double = 8, file: StaticString = #filePath, line: UInt = #line, _ holds: () -> Bool) {
        let end = Date().addingTimeInterval(seconds)
        while !holds() {
            guard Date() < end else { return XCTFail("\(what()): not so after \(Int(seconds)) seconds", file: file, line: line) }
            usleep(200_000)
        }
    }

    /// Its frame, once two looks in a row agree: a list that glides, or a sheet on its way up, has come to rest.
    @discardableResult
    func atRest(_ e: XCUIElement, most: Double = 5) -> CGRect {
        let end = Date().addingTimeInterval(most)
        var last = e.exists ? e.frame : .null
        while Date() < end {
            usleep(120_000)
            let now = e.exists ? e.frame : .null
            if !now.isNull, abs(now.minX - last.minX) < 0.5, abs(now.minY - last.minY) < 0.5, now.size == last.size { return now }
            last = now
        }
        return last
    }

    // MARK: Taps

    /// A tap as a finger makes it: the thing is on the screen, at rest and not covered, and the press lasts 0.07 seconds.
    func tap(_ e: XCUIElement, _ what: String, file: StaticString = #filePath, line: UInt = #line) {
        guard isThere(e, within: 10) else { return XCTFail("\(what): it is not there to tap", file: file, line: line) }
        let f = atRest(e)
        guard comes(within: 3, { e.isHittable }), f.width > 1, f.height > 1 else {
            return XCTFail("\(what): a finger cannot reach it, it is covered or off the screen, at \(f) in \(window)", file: file, line: line)
        }
        tap(at: CGPoint(x: f.midX, y: f.midY))
    }

    func tap(at p: CGPoint) { at(p).press(forDuration: 0.07) }

    /// A link in an article. One that runs over two lines has nothing under its middle: the end of its first line is tapped.
    func tapLink(_ e: XCUIElement, _ what: String, file: StaticString = #filePath, line: UInt = #line) {
        guard isThere(e, within: 10) else { return XCTFail("\(what): it is not there to tap", file: file, line: line) }
        let f = atRest(e)
        tap(at: f.height > 34 ? CGPoint(x: f.maxX - 16, y: f.minY + 10) : CGPoint(x: f.midX, y: f.midY))
    }

    /// The system's own question, such as whether the app may add to the photo library, stands over the app and is no part of
    /// it. When it asks within so many seconds, the answer is Allow.
    @discardableResult
    func allowIfTheSystemAsks(within seconds: Double, answer: String = "Allow") -> Bool {
        let system = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let choice = system.buttons.matching(NSPredicate(format: "label == %@", answer)).firstMatch
        guard isThere(choice, within: seconds) else { return false }
        let f = atRest(choice)
        // By the system's own button. A tap at a place in the app makes the tool answer the question first, always with Allow.
        if f.isNull { return false }
        choice.tap()
        if !comes(within: 3, { !choice.exists }), choice.exists { tapWhere(choice.frame) }       // it was still on its way up
        goes(choice, "the system's question, after \(answer)")
        return true
    }

    /// The app may ask for the photo library as if it never had.
    func forgetTheAnswerAboutPhotos() { app.resetAuthorizationStatus(for: .photos) }

    // MARK: Drags

    /// One drag that rests at first (`rest`, in seconds), moves, and stops before the finger lifts, so the list does not
    /// glide. Negative: reading on. It starts at `from`, or low (or high) in `part`, right of the middle.
    /// A pull down starts under the place of the app's bar, also while the bar is away (`barFoot`).
    func drag(_ dy: CGFloat, in part: CGRect? = nil, from: CGPoint? = nil, x: CGFloat? = nil, rest: Double = 0.05,
              speed: CGFloat = 900, hold: Double = 0.25) {
        let a = part ?? readable
        let high = a.maxY > barFoot + 200 ? max(a.minY + 10, barFoot + 10) : a.minY + 10
        let d = max(20 - a.height, min(from == nil ? a.maxY - 10 - high : a.height - 20, dy))
        let low = min(a.maxY - 10, window.minY + window.height * 0.9)      // never from the screen's foot, where the system listens
        let start = from ?? CGPoint(x: x ?? a.minX + a.width * 0.62, y: d < 0 ? low : high)
        at(start).press(forDuration: rest, thenDragTo: at(CGPoint(x: start.x, y: start.y + d)),
                        withVelocity: XCUIGestureVelocity(speed), thenHoldForDuration: hold)
    }

    /// Where the reader's bar ends when it is there. The bar goes away as the page is read and leaves its room to the page.
    /// On an iPhone SE a pull that starts 34 points down, in the bar's place, moves nothing then (12 of 12, on main's app
    /// too), and one from 80 always scrolls. `bring` pulled from 34 and gave up, in one run of six (24 December 2026).
    private var barFoot: CGFloat { window.minY + (isPad ? 86 : window.height < 700 ? 68 : 116) }

    /// Two fingers on an iPad's trackpad, or a mouse's wheel, over the middle of a part of the screen: no finger touches it. Negative: reading on.
    func scrollByTrackpad(_ dy: CGFloat, in part: CGRect? = nil) {
        let a = part ?? readable
        at(CGPoint(x: a.midX, y: a.midY)).scroll(byDeltaX: 0, deltaY: dy)
    }

    /// A flick: quick, with no stop at its end, so the list glides on.
    func flick(down: Bool = true, in part: CGRect? = nil, x: CGFloat? = nil) {
        let a = part ?? readable
        drag((down ? -0.55 : 0.55) * a.height, in: a, x: x, rest: 0.02, speed: 2400, hold: 0)
    }

    /// One movement of a finger from a place to another, in any direction.
    func move(from a: CGPoint, to b: CGPoint, rest: Double = 0.05, speed: CGFloat = 700, hold: Double = 0.25) {
        at(a).press(forDuration: rest, thenDragTo: at(b), withVelocity: XCUIGestureVelocity(speed), thenHoldForDuration: hold)
    }

    /// Taps several things one right after the other, each where it stands at that moment, with no wait for it to rest.
    func tapInARow(_ all: [XCUIElement]) {
        // The list still moves from the last tap, so the finger keeps clear of the bars at its ends.
        let room = readable.insetBy(dx: 0, dy: 16)
        for e in all where isInReach(e) {
            let f = e.frame.intersection(room)
            guard !f.isNull, f.height > 20, e.frame.intersection(room) == f else { continue }     // one that moves is not under the finger
            tap(at: CGPoint(x: f.midX, y: f.midY))
            usleep(250_000)
        }
    }

    /// Taps in the middle of a place where something stood.
    func tapWhere(_ f: CGRect) { tap(at: CGPoint(x: f.midX, y: f.midY)) }

    /// Taps in the band of the phone's clock, over the article: the system's own way to the top. `itself`: at an iPad's clock, which
    /// stands at the left, over the column of contents.
    func tapTheClock(itself: Bool = false) { tap(at: CGPoint(x: !isPad ? window.midX : itself ? window.minX + 40 : window.width * 0.6, y: window.minY + 8)) }

    /// Taps beside a panel or a menu, near the screen's top left.
    func tapAside() { tap(at: CGPoint(x: window.minX + 14, y: window.minY + window.height * 0.12)) }

    /// Pulls a thing down by its middle, as one puts a sheet or a picture away.
    func pullDown(_ e: XCUIElement, by dy: CGFloat = 260) {
        let f = atRest(e)
        move(from: CGPoint(x: f.midX, y: f.midY), to: CGPoint(x: f.midX, y: f.midY + dy), hold: 0)
    }

    /// Sideways across a picture: to the next one, or back.
    func swipe(toNext: Bool, across f: CGRect) {
        let y = f.midY, near = f.minX + f.width * 0.15, far = f.maxX - f.width * 0.15
        at(CGPoint(x: toNext ? far : near, y: y)).press(forDuration: 0.05, thenDragTo: at(CGPoint(x: toNext ? near : far, y: y)),
                                                       withVelocity: 1200, thenHoldForDuration: 0)
    }

    /// A press on the picture viewer's line at the place of the picture with this number, `off` points beside it.
    func pressLine(_ line: GripLine, at number: Int, off: CGFloat = 0) { tap(at: CGPoint(x: line.place(number) + off, y: line.frame.midY)) }

    /// Takes the grip, `off` points from its middle, from one picture's place to another's, and rests there for `hold`
    /// seconds before the finger lifts.
    func dragGrip(_ line: GripLine, from a: Int, to b: Int, off: CGFloat = 0, speed: CGFloat, hold: Double) {
        at(CGPoint(x: line.place(a) + off, y: line.frame.midY)).press(forDuration: 0.1, thenDragTo: at(CGPoint(x: line.place(b) + off, y: line.frame.midY)),
                                                                     withVelocity: XCUIGestureVelocity(speed), thenHoldForDuration: hold)
    }

    /// A press on the grip in which the finger rolls a few points and lifts.
    func rollOnGrip(_ line: GripLine, at number: Int, by dx: CGFloat) {
        let p = CGPoint(x: line.place(number) + 6, y: line.frame.midY)
        at(p).press(forDuration: 0.2, thenDragTo: at(CGPoint(x: p.x + dx, y: p.y)), withVelocity: 60, thenHoldForDuration: 0.3)
    }

    /// Several quick taps in the middle of a thing, in one go of the tool, so that a busy Mac cannot stretch the time between them.
    func tapQuickly(_ e: XCUIElement, _ what: String, times: Int, file: StaticString = #filePath, line: UInt = #line) {
        guard isThere(e, within: 10), comes(within: 3, { e.isHittable }) else { return XCTFail("\(what): it is not there to tap", file: file, line: line) }
        e.tap(withNumberOfTaps: times, numberOfTouches: 1)
    }

    /// Two quick taps in the middle of a thing.
    func tapTwice(_ e: XCUIElement, _ what: String, file: StaticString = #filePath, line: UInt = #line) {
        guard isThere(e, within: 10) else { return XCTFail("\(what): it is not there to tap", file: file, line: line) }
        let f = atRest(e)
        at(CGPoint(x: f.midX, y: f.midY)).doubleTap()
    }

    /// Does something and keeps a picture of the screen as often as the tool can take one, from before it until `after` seconds
    /// later. The pictures are taken beside the act, so they show the screen while a finger is still on it.
    func watching(after: Double = 0, _ act: () -> Void) -> [UIImage] {
        final class Film: @unchecked Sendable {
            private let lock = NSLock()
            private var shots: [XCUIScreenshot] = [], over = false
            var isOver: Bool { lock.withLock { over } }
            func add(_ s: XCUIScreenshot) { lock.withLock { shots.append(s) } }
            func end() -> [UIImage] { lock.withLock { over = true; return shots.map(\.image) } }
        }
        let film = Film(), ended = DispatchSemaphore(value: 0)
        film.add(XCUIScreen.main.screenshot())
        DispatchQueue.global(qos: .userInitiated).async {
            while !film.isOver { film.add(XCUIScreen.main.screenshot()) }
            ended.signal()
        }
        act()
        usleep(UInt32(after * 1_000_000))
        let all = film.end()
        _ = ended.wait(timeout: .now() + 5)
        return all
    }

    /// Two fingers on a thing move apart: `scale` 2.5 leaves them two and a half times as far from each other.
    func pinch(_ e: XCUIElement, by scale: CGFloat) {
        e.pinch(withScale: scale, velocity: scale > 1 ? 2 : -2)
    }

    /// One page back, or out of the reader from its first page: a finger lands 24 points in from the left edge, where a
    /// thumb does, and moves across. The app once took this swipe from the outer 16 points alone.
    func goBack() {
        let w = window
        at(CGPoint(x: w.minX + 24, y: w.midY)).press(forDuration: 0.05, thenDragTo: at(CGPoint(x: w.minX + w.width * 0.8, y: w.midY)))
        usleep(700_000)
        settledLook(window, most: 2)         // what lies under it has its place before anybody measures it
    }

    /// Scrolls until all of `e` stands in `part` and a finger can reach it, however far that is: flicks while it is far
    /// off, drags when it is near. The aim is 12 points clear of the edges. The first or last thing of a list can stand nearer
    /// to its edge than that: where the list moves no further, a thing is in sight when all of it stands in `part`, nothing
    /// covers it and a finger can press it. Else the test fails and says which of these is not so. What lies under the
    /// keyboard or in the strip at the screen's foot is never in sight. Returns where it stands.
    /// A thing taller than 0.8 of its room, which three moves have not brought in whole, is good enough when its middle is in the room and in a
    /// finger's reach, though a part of it is cut off: the tool's drags glide on by more than the little way that is left to stop in (runs
    /// 52877664318 and 52946065281). A list that moves no further is no such case: there the thing has to stand in sight whole. `whole`: it always has to,
    /// since the caller goes on from where it stands.
    @discardableResult
    func bring(_ e: XCUIElement, _ what: String, in part: CGRect? = nil, whole all: Bool = false, file: StaticString = #filePath, line: UInt = #line) -> CGRect {
        let whole = part ?? readable, a = room(in: whole), clear = a.insetBy(dx: 0, dy: 12)
        // The keyboard's row of suggestions stands over its keys and is no part of its frame: a finger starts above it.
        let hand = keyboardTop == nil ? a : CGRect(x: a.minX, y: a.minY, width: a.width, height: max(60, a.height - 50))
        let end = Date().addingTimeInterval(45)
        // On a long article every question to the tool takes up to half a second, so each place is asked for once.
        func place() -> CGRect { e.exists ? atRest(e, most: 3) : .null }
        var f = isThere(e, within: 1) ? place() : .null
        // The finger goes down over the thing's own column: an iPad's Home has two lists side by side.
        let column = f.isNull ? a.minX + a.width * 0.62 : min(max(f.midX, a.minX + 14), a.maxX - 14)
        // `gain`: how far the list went for each point of the last drag. On a busy machine it glides on a little.
        var gain: CGFloat = 1, before: CGFloat = 0, stuck = 0, down = true, turned = false, away = false, trail: [Int] = [], why: String?
        func isGood(_ f: CGRect) -> Bool {
            if f.minY >= clear.minY, f.maxY <= clear.maxY { return isInReach(e) }
            guard f.height > clear.height || (!all && f.height > a.height * 0.8 && trail.count >= 3 && stuck == 0), clear.contains(CGPoint(x: clear.midX, y: f.midY)), isInReach(e) else { return false }
            if f.height <= clear.height { say("\(what): \(Int(f.height)) points high in a room of \(Int(a.height)), its middle is in reach, \(Int(max(a.minY - f.minY, f.maxY - a.maxY, 0))) points of it are cut off") }
            return true
        }
        // On a busy machine a long list and two moves took all of the 45 seconds. They end the search after five moves toward the thing.
        while Date() < end || (!f.isNull && trail.count < 5), stuck < 4 {
            guard !f.isNull, f.height > 1 else {
                // Not made yet: a long list makes its rows as they come near. Down to the list's end, then up once.
                let before = look(a)
                drag((down ? -0.7 : 0.7) * hand.height, in: hand)
                if settledLook(a, most: 1.5).differs(from: before) < Self.sameLook {
                    if turned { break }
                    turned = true
                    down = false
                }
                f = place()
                continue
            }
            let inside = f.minY >= clear.minY && f.maxY <= clear.maxY
            if isGood(f) { return f }
            trail.append(Int(f.midY))
            // Two drags toward it moved nothing, one over the thing and one in the margin: this is the list's end.
            if stuck >= 2 {
                why = notInSight(e, f, whole)
                if why == nil {
                    say("\(what): the list ends here, and it stands in sight at \(f) in \(a)")
                    return f
                }
            }
            // To the middle; when something the page pins covers it, a little further.
            var gap = f.midY - clear.midY
            if inside { gap = gap < 0 ? min(gap, -60) : max(gap, 60) }
            var asked: CGFloat = 0
            // The tool's short drags glide on (see `stand`). When one went past, the way back is one long drag away first.
            let goAway = abs(gap) < 170 && before * gap < 0 && !away
            away = goAway
            if goAway {
                drag(gap < 0 ? -170 : 170, in: hand, x: column, speed: 400, hold: 0.5)
                gain = 1
            } else if abs(gap) > a.height * 1.6 { flick(down: gap > 0, in: hand, x: column) } else {
                if before * gap < 0 { gain = min(gain * 1.5, 6) }            // it went past: a shorter drag this time
                asked = min(hand.height - 20, max(24, abs(gap) / gain))
                // Something under the finger may take the drag for itself: when nothing moved, once from the margin.
                // A short one is slow, or it glides past.
                drag(gap < 0 ? asked : -asked, in: hand, x: stuck % 2 == 1 ? a.maxX - 12 : column, speed: asked < 200 ? 400 : 700, hold: asked < 200 ? 0.5 : 0.35)
            }
            before = gap
            let stood = f
            f = place()
            let went = abs(f.midY - stood.midY)
            if asked > 0, went > 2, went.isFinite { gain = min(6, max(gain, went / asked)) }
            stuck = went < 2 ? stuck + 1 : 0
            if stuck == 0 { why = nil }
            if stuck > 0 { say("\(what): a drag over it moved nothing, at \(Int(stood.midY))") }
        }
        f = e.exists ? e.frame : .null
        // The time ran out, and the last drag had brought it.
        if !f.isNull, isGood(f) { return f }
        why = f.isNull ? "it is not in the list" : why ?? notInSight(e, f, whole) ?? "it is nearer than 12 points to the edge and the list still moves"
        let path = f.isNull ? "" : ", it stood at \(trail.suffix(8)), now \(f)"
        XCTFail("\(what): scrolling does not bring it into sight; \(why ?? "")\(path), the room is \(a)", file: file, line: line)
        return .null
    }

    /// The strip at the screen's foot, in points: the home indicator lies there, and the system listens in it. An iPhone SE has a
    /// Home button and no such strip.
    private var footStrip: CGFloat { !isPad && max(window.width, window.height) <= 667 ? 0 : 20 }

    /// The top of the keyboard, when one stands on the screen. The tool gives the place of its keys: the panel they stand on begins
    /// 17 points higher on a phone, and on an iPad it has a row of tools over them, 49 points high.
    var keyboardTop: CGFloat? {
        let keys = app.keyboards.firstMatch
        guard keys.exists else { return nil }
        let f = keys.frame.intersection(window)
        return f.height > 60 ? f.minY - (isPad ? 50 : 18) : nil
    }

    /// What a reader has of a part of the screen: nothing under the keyboard, and nothing in the strip at the screen's foot.
    private func room(in part: CGRect) -> CGRect {
        let foot = min(part.maxY, window.maxY - footStrip, keyboardTop ?? .infinity)
        return CGRect(x: part.minX, y: part.minY, width: part.width, height: max(1, foot - part.minY))
    }

    /// Why a reader does not have all of `e` in sight, which stands at `f`, in a part of the screen; nil when they do.
    private func notInSight(_ e: XCUIElement, _ f: CGRect, _ part: CGRect) -> String? {
        func points(_ x: CGFloat) -> Int { Int(x.rounded(.up)) }
        let cut = max(part.minY - f.minY, f.maxY - part.maxY, part.minX - f.minX, f.maxX - part.maxX)
        if cut > 0.5 { return "it is cut off: \(points(cut)) points of it stand outside" }
        if let top = keyboardTop, f.maxY - top > 0.5 { return "\(points(f.maxY - top)) points of it are under the keyboard" }
        let low = f.maxY - (window.maxY - footStrip)
        if low > 0.5 { return "\(points(low)) points of it are in the strip at the screen's foot, under the home indicator" }
        if let over = whatCovers(e, f) { return "it is covered by \(over)" }
        if !isInReach(e) { return "a finger cannot reach it" }
        return whatStandsStill(e, f, room(in: part))
    }

    private static let kinds: [XCUIElement.ElementType: String] = [
        .button: "the button", .key: "the key", .textField: "the field", .secureTextField: "the field", .searchField: "the field", .textView: "the field",
        .staticText: "the words", .link: "the link", .switch: "the switch", .toggle: "the switch", .slider: "the slider", .segmentedControl: "the choice",
        .stepper: "the stepper", .image: "the picture", .icon: "the picture", .tabBar: "the tab bar", .toolbar: "the bar", .navigationBar: "the bar",
        .statusBar: "the status bar", .keyboard: "the keyboard", .alert: "the alert", .sheet: "the sheet", .popover: "the panel", .other: "the surface"]

    /// Something else that a finger can reach in the same place: a bar or what stands in it, a key, a link, a switch, a
    /// picture, a sheet. `isHittable` asks for the middle of a thing alone, so a bar over its edge would go unseen.
    private func whatCovers(_ e: XCUIElement, _ f: CGRect) -> String? {
        func same(_ x: CGRect, _ y: CGRect) -> Bool {
            let apart: [CGFloat] = [x.minX - y.minX, x.minY - y.minY, x.width - y.width, x.height - y.height]
            return apart.allSatisfy { abs($0) < 1 }
        }
        let all = everything(), type = e.elementType, id = e.identifier
        guard let own = all.first(where: { $0.type == type && $0.id == id && same($0.frame, f) }) else { return "something: it is not where it was" }
        let place = f.insetBy(dx: 2, dy: 2)
        let near = all.filter { (x: Seen) -> Bool in
            guard Self.kinds[x.type] != nil, x.frame.intersects(place) else { return false }
            if (x.label + x.id).isEmpty, x.frame.contains(window) { return false }                      // a ground as large as the screen: the picture tells
            if x.inPage, [.staticText, .image, .other].contains(x.type) { return false }                 // a page's words and pictures cover nothing
            // The system's own frame round a whole screen, or round a sheet on an iPad (660 points in a window of 1376), calls itself a bar.
            // A bar that covers is a strip.
            if [.toolbar, .navigationBar, .tabBar].contains(x.type), x.frame.height > 300 { return false }
            // A surface with a name and no kind counts when it lies over a part of the thing and stands outside its list, such as
            // a strip at the side. What holds the whole screen lies around everything. One without a name shows in the picture.
            if x.type == .other, (x.label + x.id).isEmpty || x.frame.contains(f) || (x.inList && own.inList) { return false }
            return !x.path.starts(with: own.path) && !own.path.starts(with: x.path)                    // its own parts, or what holds it
        }
        // What lies behind a sheet stands in the same place too, and no finger reaches it.
        for x in near {
            var named = app.descendants(matching: x.type)
            if !x.id.isEmpty { named = named.matching(identifier: x.id) }
            if !x.label.isEmpty { named = named.matching(NSPredicate(format: "label == %@", x.label)) }
            if named.allElementsBoundByIndex.contains(where: { $0.exists && same($0.frame, x.frame) && $0.isHittable }) {
                return "\(Self.kinds[x.type] ?? "something") '\(x.label.prefix(40))' at \(x.frame)"
            }
        }
        return nil
    }

    /// What has no name for the tool: a plain or half clear surface over the thing. The list is moved away from its end and
    /// the two pictures are laid over each other. What belongs to the list has moved with it, and what lies over it has not.
    /// Then the list goes back. nil when all has moved. Where a list does not scroll at all there is nothing to compare.
    private func whatStandsStill(_ e: XCUIElement, _ f: CGRect, _ a: CGRect) -> String? {
        // The list's own scroll mark shows for a moment at its right side after each drag. It is left out.
        let right = min(f.maxX - 2, a.maxX - 12)
        let k = CGFloat(2), strip = CGRect(x: f.minX + 2, y: a.minY, width: right - f.minX - 2, height: a.height)
        let up = f.midY < a.midY, column = min(max(f.midX, a.minX + 14), a.maxX - 14)
        let first = lines(strip, to: k)
        drag(up ? -170 : 170, in: a, x: column, speed: 400, hold: 0.5)
        let moved = atRest(e, most: 3), second = lines(strip, to: k)
        guard !moved.isNull, abs(moved.minY - f.minY) >= 24 else {
            say("the list does not scroll, so no picture can show what lies over it")
            return nil
        }
        // A line of the second picture that lies where the thing stood, beside the line of the first that is the same part of the list.
        let by = Int(((moved.minY - f.minY) * k).rounded()), top = Int(((f.minY - a.minY) * k).rounded()), foot = Int(((f.maxY - a.minY) * k).rounded())
        var still = 0, seen = 0
        let start = max(0, top)
        for y in start..<max(start, min(foot, second.count)) {
            let same = [y - by - 1, y - by, y - by + 1].filter { first.indices.contains($0) }
            guard same.count == 3 else { continue }
            seen += 1
            if same.allSatisfy({ Self.differ(first[$0], second[y]) > 0.04 }) { still += 1 }
        }
        drag(up ? 0.6 * a.height : -0.6 * a.height, in: a, x: column, speed: 700, hold: 0.35)
        let back = atRest(e, most: 3)
        if seen * 4 < foot - top { say("the list moved too far for its two pictures to be compared") }
        say("at the list's end: moved by \(Int(moved.minY - f.minY)) and back by \(Int(back.minY - moved.minY)), \(still) of \(seen) lines of the picture stand still")
        if CGFloat(still) >= 4 * k { return "it is covered by something without a name: \(Int(CGFloat(still) / k)) points of its picture stand still while the list moves" }
        return abs(back.minY - f.minY) < 1 ? nil : "the list did not come back to its end"
    }

    /// The share of points that are another shade in the other line.
    private static func differ(_ a: ArraySlice<UInt8>, _ b: ArraySlice<UInt8>) -> Double {
        guard a.count == b.count, !a.isEmpty else { return 1 }
        return Double(zip(a, b).filter { abs(Int($0) - Int($1)) > 20 }.count) / Double(a.count)
    }

    /// Brings something to the middle of the screen, or near it. Returns where it stands.
    @discardableResult
    func bringToTheMiddle(_ e: XCUIElement, _ what: String, x: CGFloat? = nil, file: StaticString = #filePath, line: UInt = #line) -> CGRect {
        var f = bring(e, what, whole: true, file: file, line: line)
        let end = Date().addingTimeInterval(20), room = readable
        while Date() < end, abs(f.midY - room.midY) > 60 {
            let gap = f.midY - room.midY
            drag(-(gap < 0 ? min(gap * 0.7, -24) : max(gap * 0.7, 24)), x: x, speed: 500, hold: 0.4)
            f = atRest(e)
        }
        return f
    }

    /// Moves the page by slow drags, up or down, until the top of something stands at `height`, within 30 points. The
    /// finger goes down in the page's right margin, halfway down the screen: a drawing beside it, such as the map of the
    /// states, may keep a drag for itself, and a drag from the screen's top can open the system's own panel.
    /// The test tool's short drags glide on, whatever they are told: one of 47 points moved the page by 232, one of 115
    /// by 97 (run 51352886167). So a short way is gone as two long ones, first away and then back.
    func stand(_ e: XCUIElement, at height: CGFloat, _ what: String, file: StaticString = #filePath, line: UInt = #line) {
        var f = bring(e, what, file: file, line: line), trail = [Int(f.minY)]
        let end = Date().addingTimeInterval(45), w = window, most = w.height * 0.5
        while Date() < end, abs(f.minY - height) > 30 {
            let gap = f.minY - height, sign: CGFloat = gap < 0 ? -1 : 1, atItsEnd = trail.count > 1 && trail.suffix(2).first == trail.last
            // About 15 points are lost before the page follows the finger. A short way goes past it first, unless the list ends there.
            let dy = abs(gap) < 130 && !atItsEnd ? sign * 170 : -sign * min(abs(gap) + 15, most)
            drag(dy, from: CGPoint(x: w.maxX - 12, y: w.midY - dy / 2), speed: 400, hold: 0.5)
            f = atRest(e)
            trail.append(Int(f.minY))
        }
        say("\(what): to \(Int(height)) by way of \(trail)")
        XCTAssertEqual(f.minY, height, accuracy: 30, "\(what): slow drags do not bring it to its height, it stood at \(trail)", file: file, line: line)
    }

    /// Reads on until something stands above `height`, a little at a time, so that it is still on the screen.
    func readOn(until e: XCUIElement, isAbove height: CGFloat, _ what: String, file: StaticString = #filePath, line: UInt = #line) {
        var f = bring(e, what, file: file, line: line)
        let end = Date().addingTimeInterval(20)
        while Date() < end, f.minY > height {
            drag(-max(24, (f.minY - height + 100) * 0.5), speed: 500, hold: 0.4)     // half: a busy machine glides on
            f = atRest(e)
        }
    }

    /// The same for the first of many things whose names begin alike, such as the Gallery's pictures: scrolls on until
    /// one of them stands whole in `part`, and returns it.
    func bringFirst(_ prefix: String, _ what: String, in part: CGRect? = nil, file: StaticString = #filePath, line: UInt = #line) -> Seen? {
        let a = part ?? readable, end = Date().addingTimeInterval(60)
        while Date() < end {
            if let found = everything().first(where: { $0.id.hasPrefix(prefix) && $0.frame.height > 1 && a.contains($0.frame) }) { return found }
            let before = look(a)
            drag(-0.6 * a.height, in: a)
            if settledLook(a, most: 2).differs(from: before) < Self.sameLook { break }
        }
        XCTFail("\(what): none comes into sight, the room is \(a)", file: file, line: line)
        return nil
    }

    // MARK: Typing

    /// Taps a field and types on the keyboard on the screen, one key after the other. `pause`: seconds to wait first, as
    /// a reader who thinks does.
    func typeWords(_ words: String, into field: XCUIElement, _ what: String, pause: UInt32 = 0, file: StaticString = #filePath, line: UInt = #line) {
        tap(field, what, file: file, line: line)
        let keys = app.keyboards.firstMatch
        XCTAssertTrue(isThere(keys, within: 6), "\(what): a tap brings no keyboard", file: file, line: line)
        atRest(keys)
        if pause > 0 {
            sleep(pause)
            XCTAssertTrue(keys.exists, "\(what): the keyboard went away before the first letter", file: file, line: line)
        }
        for ch in words {
            let names = ch == " " ? ["space", "Space"] : [String(ch).lowercased(), String(ch).uppercased()]
            guard let key = names.map({ keys.keys[$0] }).first(where: { $0.exists }) else {
                return XCTFail("\(what): no key for '\(ch)' on the keyboard", file: file, line: line)
            }
            let f = key.frame
            tap(at: CGPoint(x: f.midX, y: f.midY))
        }
    }

    /// Holds a finger on an empty field and takes Paste, as a reader does with a copied link. Returns what the field then holds.
    func paste(into field: XCUIElement, _ what: String, file: StaticString = #filePath, line: UInt = #line) -> String {
        tap(field, what, file: file, line: line)
        appears(app.keyboards.firstMatch, "the keyboard for \(what)", within: 6, file: file, line: line)
        let before = field.value as? String, f = atRest(field)
        at(CGPoint(x: f.minX + min(60, f.width / 3), y: f.midY)).press(forDuration: 1.2)
        let choice = app.descendants(matching: .any).matching(NSPredicate(format: "label == 'Paste'")).firstMatch
        appears(choice, "Paste, after a long press on \(what)", within: 6, file: file, line: line)
        tap(choice, "Paste", file: file, line: line)
        until("\(what) holds what was copied", within: 5, file: file, line: line) { (field.value as? String) != before }
        return field.value as? String ?? ""
    }

    /// The keyboard's own Search key.
    func pressSearchKey(file: StaticString = #filePath, line: UInt = #line) {
        tap(app.keyboards.buttons.matching(NSPredicate(format: "label ==[c] 'search'")).firstMatch, "the keyboard's Search key", file: file, line: line)
    }

    // MARK: The device

    /// Turns the device and waits for the window to follow. From here on the test tool's own wait is off (ToolWaits).
    func turn(_ to: UIDeviceOrientation, file: StaticString = #filePath, line: UInt = #line) {
        ToolWaits.off()
        XCUIDevice.shared.orientation = to
        until("the window follows the turn", file: file, line: line) {
            knownWindow = nil
            // A small window that the system brings back stands upright on either side. It is narrower and lower than the screen: a whole
            // one that has not followed yet is only one of the two, and the turn waits for it.
            return (window.width > window.height) == to.isLandscape || (isPad && UserDefaults.standard.bool(forKey: Self.smallOnce) && isSmall(window, wholeScreen))
        }
        sleep(2)
        knownWindow = nil
        keepTheWindowWhole("after a turn", file: file, line: line)
    }

    /// Turns the device and looks where a thing stands in the seconds after it, as often as the tool can.
    func turnAndWatch(_ to: UIDeviceOrientation, _ e: XCUIElement, for seconds: Double) -> [CGRect] {
        ToolWaits.off()
        XCUIDevice.shared.orientation = to
        var stood: [CGRect] = []
        let end = Date().addingTimeInterval(seconds)
        while Date() < end { if e.exists { stood.append(e.frame) } }
        knownWindow = nil
        return stood
    }

    /// Every test but one needs the app in the whole of an iPad's screen: the pictures are measured by it. The system can bring a small
    /// window back long after the test that made it had filled the screen again: seven tests later, as another test turned the iPad (runs
    /// 52429257681, 52468682670 and 52487873359). Then the screen is filled anew. A window that is small though no test on this
    /// simulator ever made it so is the app's own fault, and fails.
    func keepTheWindowWhole(_ when: String, file: StaticString = #filePath, line: UInt = #line) {
        guard isPad, !madeSmall else { return }
        let whole = wholeScreen
        guard !isWhole(window, whole) else { return }
        guard UserDefaults.standard.bool(forKey: Self.smallOnce) else {
            return XCTFail("the app's window is \(window) \(when), on a screen of \(whole.size), and no test had made it small", file: file, line: line)
        }
        say("the system brought back the small window of an earlier test \(when): \(window) on a screen of \(whole.size)")
        fillTheScreen(whole, file: file, line: line)
    }

    /// Kept by the simulator for the tests that come later, also when the tool itself starts anew.
    private static let smallOnce = "a test made the window small"
    private var wholeScreen: CGRect { CGRect(origin: .zero, size: XCUIScreen.main.screenshot().image.size) }
    private func isSmall(_ w: CGRect, _ whole: CGRect) -> Bool { w.width < whole.width - 1 && w.height < whole.height - 1 }
    private func isWhole(_ w: CGRect, _ whole: CGRect) -> Bool { abs(w.width - whole.width) < 0.1 && abs(w.height - whole.height) < 0.1 }

    /// An iPad's reader makes the app's window small: a finger takes its lower right corner and draws it in. The system chooses how
    /// small, and where the window then stands. It keeps the size for the next start of the app, so the test hands the window back
    /// at its end as it was, also when it fails.
    func makeTheWindowSmall(file: StaticString = #filePath, line: UInt = #line) {
        let whole = wholeScreen
        madeSmall = true
        UserDefaults.standard.set(true, forKey: Self.smallOnce)
        addTeardownBlock { [weak self] in self?.fillTheScreen(whole, file: file, line: line) }
        fillTheScreen(whole, file: file, line: line)        // a test that was cut off may have left it small
        move(from: CGPoint(x: whole.maxX - 12, y: whole.maxY - 12), to: CGPoint(x: whole.midX, y: whole.midY), rest: 0.1, hold: 0.4)
        until("the window is smaller than \(whole)", file: file, line: line) {
            knownWindow = nil
            return window.width < whole.width - 100 && window.height < whole.height - 100
        }
        sleep(1)
        knownWindow = nil
        say("the window was \(whole) and is \(window)")
    }

    /// The window's own green button: a tap on the three small buttons makes them large, and the last one fills the screen.
    private func fillTheScreen(_ whole: CGRect, file: StaticString, line: UInt) {
        if app.state != .runningForeground { app.activate() }
        knownWindow = nil
        guard !isWhole(window, whole) else { return }
        let w = window
        sleep(4)                                            // large buttons, after a tap on them, are small again by then
        tap(at: CGPoint(x: w.minX + 25, y: w.minY + 14))
        sleep(1)
        tap(at: CGPoint(x: w.minX + 103, y: w.minY + 28))
        until("the window fills the screen again", file: file, line: line) {
            knownWindow = nil
            return isWhole(window, whole)
        }
    }
}
