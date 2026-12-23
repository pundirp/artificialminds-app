import XCTest

/// What a finger does. Every act waits, as a reader's eye does, until the thing it is after stands still.
extension FingerCase {
    private func at(_ p: CGPoint) -> XCUICoordinate {
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: p.x, dy: p.y))
    }

    // MARK: Waiting

    /// Waits for something to be there; fails with `what` when it does not come.
    func appears(_ e: XCUIElement, _ what: String, within seconds: Double = 10, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(e.waitForExistence(timeout: seconds), "\(what): it did not come within \(Int(seconds)) seconds", file: file, line: line)
    }

    func goes(_ e: XCUIElement, _ what: String, within seconds: Double = 8, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(e.waitForNonExistence(timeout: seconds), "\(what): it was still there after \(Int(seconds)) seconds", file: file, line: line)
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
        guard e.waitForExistence(timeout: 10) else { return XCTFail("\(what): it is not there to tap", file: file, line: line) }
        let f = atRest(e)
        if !e.isHittable { _ = e.wait(for: \.isHittable, toEqual: true, timeout: 3) }
        guard e.isHittable, f.width > 1, f.height > 1 else {
            return XCTFail("\(what): a finger cannot reach it, it is covered or off the screen, at \(f) in \(window)", file: file, line: line)
        }
        tap(at: CGPoint(x: f.midX, y: f.midY))
    }

    func tap(at p: CGPoint) { at(p).press(forDuration: 0.07) }

    /// A link in an article. One that runs over two lines has nothing under its middle: the end of its first line is tapped.
    func tapLink(_ e: XCUIElement, _ what: String, file: StaticString = #filePath, line: UInt = #line) {
        guard e.waitForExistence(timeout: 10) else { return XCTFail("\(what): it is not there to tap", file: file, line: line) }
        let f = atRest(e)
        tap(at: f.height > 34 ? CGPoint(x: f.maxX - 16, y: f.minY + 10) : CGPoint(x: f.midX, y: f.midY))
    }

    // MARK: Drags

    /// One drag that rests at first (`rest`, in seconds), moves, and stops before the finger lifts, so the list does not
    /// glide. Negative: reading on. It starts at `from`, or low (or high) in `part`, right of the middle.
    func drag(_ dy: CGFloat, in part: CGRect? = nil, from: CGPoint? = nil, x: CGFloat? = nil, rest: Double = 0.05,
              speed: CGFloat = 900, hold: Double = 0.25) {
        let a = part ?? readable
        let d = max(20 - a.height, min(a.height - 20, dy))
        let low = min(a.maxY - 10, window.height * 0.9)      // never from the screen's foot, where the system listens
        let start = from ?? CGPoint(x: x ?? a.minX + a.width * 0.62, y: d < 0 ? low : a.minY + 10)
        at(start).press(forDuration: rest, thenDragTo: at(CGPoint(x: start.x, y: start.y + d)),
                        withVelocity: XCUIGestureVelocity(speed), thenHoldForDuration: hold)
    }

    /// A flick: quick, with no stop at its end, so the list glides on.
    func flick(down: Bool = true, in part: CGRect? = nil, x: CGFloat? = nil) {
        let a = part ?? readable
        drag((down ? -0.55 : 0.55) * a.height, in: a, x: x, rest: 0.02, speed: 2400, hold: 0)
    }

    /// Sideways across a picture: to the next one, or back.
    func swipe(toNext: Bool, across f: CGRect) {
        let y = f.midY, near = f.minX + f.width * 0.15, far = f.maxX - f.width * 0.15
        at(CGPoint(x: toNext ? far : near, y: y)).press(forDuration: 0.05, thenDragTo: at(CGPoint(x: toNext ? near : far, y: y)),
                                                       withVelocity: 1200, thenHoldForDuration: 0)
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
    }

    /// Scrolls until all of `e` stands in `part` and a finger can reach it, however far that is: flicks while it is far
    /// off, drags when it is near. The aim is 12 points clear of the edges. The first or last thing of a list can stand nearer
    /// to its edge than that: where the list moves no further, a thing is in sight when all of it stands in `part`, nothing
    /// covers it and a finger can press it. Else the test fails and says which of these is not so. Returns where it stands.
    @discardableResult
    func bring(_ e: XCUIElement, _ what: String, in part: CGRect? = nil, file: StaticString = #filePath, line: UInt = #line) -> CGRect {
        let a = part ?? readable, clear = a.insetBy(dx: 0, dy: 12)
        let end = Date().addingTimeInterval(45)
        // The finger goes down over the thing's own column: an iPad's Home has two lists side by side.
        let column = e.exists ? min(max(e.frame.midX, a.minX + 14), a.maxX - 14) : a.minX + a.width * 0.62
        _ = e.waitForExistence(timeout: 1)
        // `gain`: how far the list went for each point of the last drag. On a busy machine it glides on a little.
        var gain: CGFloat = 1, before: CGFloat = 0, stuck = 0, down = true, turned = false, away = false, trail: [Int] = []
        while Date() < end, stuck < 4 {
            guard e.exists, e.frame.height > 1 else {
                // Not made yet: a long list makes its rows as they come near. Down to the list's end, then up once.
                let before = look(a)
                drag((down ? -0.7 : 0.7) * a.height, in: a)
                if settledLook(a, most: 1.5).differs(from: before) < Self.sameLook {
                    if turned { break }
                    turned = true
                    down = false
                }
                continue
            }
            let f = atRest(e, most: 3)
            let whole = f.minY >= clear.minY && f.maxY <= clear.maxY
            if whole || (f.height > clear.height && clear.contains(CGPoint(x: clear.midX, y: f.midY))), isInReach(e) { return f }
            trail.append(Int(f.midY))
            // Two drags toward it moved nothing, one over the thing and one in the margin: this is the list's end.
            if stuck >= 2, notInSight(e, f, a) == nil {
                say("\(what): the list ends here, and it stands in sight at \(f) in \(a)")
                return f
            }
            // To the middle; when something the page pins covers it, a little further.
            var gap = f.midY - clear.midY
            if whole { gap = gap < 0 ? min(gap, -60) : max(gap, 60) }
            var asked: CGFloat = 0
            // The tool's short drags glide on (see `stand`). When one went past, the way back is one long drag away first.
            let goAway = abs(gap) < 130 && before * gap < 0 && !away
            away = goAway
            if goAway {
                drag(gap < 0 ? -170 : 170, in: a, x: column, speed: 400, hold: 0.5)
                gain = 1
            } else if abs(gap) > a.height * 1.6 { flick(down: gap > 0, in: a, x: column) } else {
                if before * gap < 0 { gain = min(gain * 1.5, 6) }            // it went past: a shorter drag this time
                asked = min(a.height - 20, max(24, abs(gap) / gain))
                // Something under the finger may take the drag for itself: when nothing moved, once from the margin.
                drag(gap < 0 ? asked : -asked, in: a, x: stuck % 2 == 1 ? a.maxX - 12 : column, speed: 700, hold: 0.35)
            }
            before = gap
            let went = abs(atRest(e, most: 3).midY - f.midY)
            if asked > 0, went > 2, went.isFinite { gain = min(6, max(gain, went / asked)) }
            stuck = went < 2 ? stuck + 1 : 0
            if stuck > 0 { say("\(what): a drag over it moved nothing, at \(Int(f.midY))") }
        }
        let f = e.exists ? e.frame : .null
        let why = f.isNull ? "it is not in the list" : (notInSight(e, f, a) ?? "it is nearer than 12 points to the edge and the list still moves")
        let place = f.isNull ? "" : ", it stood at \(trail.suffix(8)), now \(f)"
        XCTFail("\(what): scrolling does not bring it into sight; \(why)\(place), the room is \(a)", file: file, line: line)
        return .null
    }

    /// Why a reader does not have all of `e` in sight, which stands at `f`, in the part `a` of the screen; nil when they do.
    private func notInSight(_ e: XCUIElement, _ f: CGRect, _ a: CGRect) -> String? {
        let cut = max(a.minY - f.minY, f.maxY - a.maxY, a.minX - f.minX, f.maxX - a.maxX)
        if cut > 0.5 { return "it is cut off: \(Int(cut.rounded(.up))) points of it stand outside" }
        if let over = whatCovers(e, f) { return "it is covered by \(over)" }
        return isInReach(e) ? nil : "a finger cannot reach it"
    }

    /// Something else that a finger can reach in the same place: a bar's button or words, a key of the keyboard, a sheet's row.
    /// `isHittable` asks for the middle of a thing alone, so a bar over its edge would go unseen.
    private func whatCovers(_ e: XCUIElement, _ f: CGRect) -> String? {
        func same(_ x: CGRect, _ y: CGRect) -> Bool {
            let apart: [CGFloat] = [x.minX - y.minX, x.minY - y.minY, x.width - y.width, x.height - y.height]
            return apart.allSatisfy { abs($0) < 1 }
        }
        let all = everything(), type = e.elementType, id = e.identifier
        guard let own = all.first(where: { $0.type == type && $0.id == id && same($0.frame, f) }) else { return "something: it is not where it was" }
        let kinds: Set<XCUIElement.ElementType> = [.button, .key, .textField, .searchField, .staticText]
        let place = f.insetBy(dx: 2, dy: 2)
        let near = all.filter { (x: Seen) -> Bool in
            guard kinds.contains(x.type), x.frame.intersects(place) else { return false }
            if x.inPage, x.type == .staticText { return false }                                          // a page's words cover nothing
            return !x.path.starts(with: own.path) && !own.path.starts(with: x.path)                    // its own parts, or what holds it
        }
        // What lies behind a sheet stands in the same place too, and no finger reaches it.
        for x in near {
            let named = app.descendants(matching: x.type).matching(NSPredicate(format: "identifier == %@ AND label == %@", x.id, x.label))
            if named.allElementsBoundByIndex.contains(where: { same($0.frame, x.frame) && $0.isHittable }) { return "'\(x.label.prefix(40))' at \(x.frame)" }
        }
        return nil
    }

    /// Brings something to the middle of the screen, or near it. Returns where it stands.
    @discardableResult
    func bringToTheMiddle(_ e: XCUIElement, _ what: String, file: StaticString = #filePath, line: UInt = #line) -> CGRect {
        var f = bring(e, what, file: file, line: line)
        let end = Date().addingTimeInterval(20), room = readable
        while Date() < end, abs(f.midY - room.midY) > 60 {
            let gap = f.midY - room.midY
            drag(-(gap < 0 ? min(gap * 0.7, -24) : max(gap * 0.7, 24)), speed: 500, hold: 0.4)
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
            let gap = f.minY - height, sign: CGFloat = gap < 0 ? -1 : 1
            // About 15 points are lost before the page follows the finger.
            let dy = abs(gap) < 130 ? sign * 170 : -sign * min(abs(gap) + 15, most)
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
        XCTAssertTrue(keys.waitForExistence(timeout: 6), "\(what): a tap brings no keyboard", file: file, line: line)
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
            return (window.width > window.height) == to.isLandscape
        }
        sleep(2)
        knownWindow = nil
    }
}
