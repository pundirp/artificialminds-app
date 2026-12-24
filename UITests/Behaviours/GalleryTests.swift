import XCTest

final class GalleryTests: FingerCase {
    /// A tap on a picture of the collection opens that picture, a swipe shows the next one with its own name, and Close
    /// goes back to the collection.
    func testAPictureOpensAndASwipeShowsTheNext() {
        launch(.fresh, [Self.namedPictures])
        goTo("Gallery")
        guard let first = bringFirst("gallery-loaded-", "a picture of the collection") else { return }
        settledLook(readable, most: 2)
        tap(app.buttons[first.id].firstMatch, "the picture \(first.label)")
        let title = any("viewer-title"), close = any("viewer-close")
        appears(title, "the picture's name")
        atRest(close)
        XCTAssertTrue(title.label.contains(first.label), "the picture tapped is the one that opens: \(first.label), not \(title.label)")
        let number = placeInCollection()
        // The whole collection has 99 pictures, and the last one has no next.
        let id = String(first.id.dropFirst("gallery-loaded-".count))
        let picture = any("viewer-picture-" + id), frame = atRest(picture)
        XCTAssertEqual(frame.midX, window.midX, accuracy: 4, "the picture stands in the middle")
        swipe(toNext: true, across: frame)
        until("a swipe goes on by one picture, from \(number)") { placeInCollection() == number + 1 }
        let name = title.label.trimmingCharacters(in: CharacterSet(charactersIn: "\u{201C}\u{201D}"))
        XCTAssertNotEqual(name, first.label, "the next picture has its own name")
        let next = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'viewer-picture-' AND label == %@", name)).firstMatch
        appears(next, "the next picture, \(name)")
        XCTAssertEqual(atRest(next).midX, window.midX, accuracy: 4, "the next picture stands in the middle")
        tap(close, "Close")
        goes(close, "the picture, after Close")
        until("the collection is back") { !picturesInSight().isEmpty }
    }

    /// Two fingers that move apart on a picture make it larger, and moved together they bring the whole picture back.
    func testAPinchMakesThePictureLarger() {
        launch(.fresh, [Self.namedPictures])
        goTo("Gallery")
        guard let first = bringFirst("gallery-loaded-", "a picture of the collection") else { return }
        settledLook(readable, most: 2)
        tap(app.buttons[first.id].firstMatch, "the picture \(first.label)")
        appears(any("viewer-title"), "the picture's name")
        let picture = any("viewer-picture-" + first.id.dropFirst("gallery-loaded-".count)), whole = atRest(picture)
        pinch(picture, by: 6)                // the tool's shorter spreads do not reach an iPad's recogniser
        let large = atRest(picture)
        say("the picture is \(Int(whole.width)) wide, and \(Int(large.width)) after the pinch")
        XCTAssertGreaterThan(large.width, whole.width * 1.3, "two fingers that move apart make the picture larger")
        pinch(picture, by: 0.2)
        XCTAssertEqual(atRest(picture).width, whole.width, accuracy: 2, "two fingers that move together bring the whole picture back")
    }

    // MARK: The line with its grip

    /// Opens the first picture of the collection that stands in sight: its tile, and its own frame in the viewer.
    private func openAPicture() -> (tile: Seen, picture: XCUIElement, frame: CGRect)? {
        goTo("Gallery")
        guard let first = bringFirst("gallery-loaded-", "a picture of the collection") else { return nil }
        settledLook(readable, most: 2)
        tap(app.buttons[first.id].firstMatch, "the picture \(first.label)")
        appears(any("viewer-title"), "the picture's name")
        let picture = any("viewer-picture-" + first.id.dropFirst("gallery-loaded-".count))
        return (first, picture, atRest(picture))
    }

    /// The middle of the grip in a picture of the screen, while it is held: the one black pill on the line.
    private func heldGrip(on line: CGRect, in shot: UIImage) -> CGFloat? {
        let rows = points(line.insetBy(dx: 0, dy: line.height / 2 - 8), in: shot)
        guard let first = rows.first else { return nil }
        let dark = first.indices.filter { x in rows.filter { $0[x] < 70 }.count >= 9 }
        guard let a = dark.first, let b = dark.last, dark.count >= 20, b - a < 40 else { return nil }
        return line.minX + CGFloat(a + b + 1) / 2
    }

    /// In every picture the grip is whole and in one place: under the finger while it is held, before that where it was and
    /// after that where it was let go. Nothing of it stands elsewhere on the line.
    private func nothingStrays(_ film: [UIImage], on line: CGRect, from a: CGFloat, to b: CGFloat, file: StaticString = #filePath, line at: UInt = #line) {
        let band = line.insetBy(dx: -28, dy: line.height / 2 - 5).integral
        var before = true, bad: [String] = []
        for (k, shot) in film.enumerated() {
            let held = heldGrip(on: line, in: shot)
            if held != nil { before = false }
            // The rule itself lies in the middle rows. A quick press can end between two pictures.
            let rows = points(band, in: shot).prefix(4), places = [held ?? (before ? a : b)] + (before ? [b] : [])
            let dark = (rows.first?.indices ?? 0..<0).filter { c in rows.contains { $0[c] < 190 } }.map { band.minX + CGFloat($0) }
            if !places.contains(where: { x in dark.allSatisfy { abs($0 - x) < 32 } }) { bad.append("\(k): \(Int(dark.first ?? 0)) to \(Int(dark.last ?? 0)) for \(places.map { Int($0) })") }
        }
        XCTAssertTrue(bad.isEmpty, "nothing of the grip stands away from it, in \(bad.count) of \(film.count) pictures: \(bad.prefix(5))", file: file, line: at)
    }

    /// The middle of the white grip, by its dark dots, when it stands within a few points of `x`.
    private func restingGrip(on line: CGRect, near x: CGFloat, in shot: UIImage) -> CGFloat? {
        let part = line.insetBy(dx: line.width / 2 - 13, dy: line.height / 2 - 5).offsetBy(dx: x - line.midX, dy: 0).integral
        let rows = points(part, in: shot)
        guard let first = rows.first else { return nil }
        let dark = first.indices.filter { c in rows.contains { $0[c] < 150 } }
        guard let a = dark.first, let b = dark.last, b - a >= 9, b - a <= 16 else { return nil }
        return part.minX + CGFloat(a + b + 1) / 2
    }

    /// A finger takes the grip through the collection: the grip stays under it, the large picture stays as it is, a small
    /// picture stands over the finger, and the viewer moves once, when the finger lifts. A press on the grip changes nothing.
    func testTheGripGoesThroughTheCollection() {
        // Ten times as slow, a jump of the grip as the finger lifts is seen: it lasts a fifth of a second.
        launch(.fresh, [Self.namedPictures, "-uiTestingForce", "SLOWPICTURES"])
        guard let (_, _, frame) = openAPicture() else { return }
        sleep(4)                             // the picture is three seconds on its way from its thumbnail
        let n = placeInCollection(), grip = gripLine(), line = grip.frame, place = grip.place, goal = 61
        let title = any("viewer-title").label
        say("the line stands at \(line), its value is '\(any("viewer-line").value as? String ?? "")', picture \(n)")
        XCTAssertGreaterThanOrEqual(line.height, 44, "a finger finds the line")
        XCTAssertEqual(line.midX, window.midX, accuracy: 1, "the line stands in the middle")
        pressLine(grip, at: n, off: 9)
        sleep(1)
        XCTAssertEqual(placeInCollection(), n, "a press on the grip changes nothing")
        // A finger that presses rolls a little: further than half the way to the next picture, which is 3 points on a phone and 5 on an iPad.
        let rolled = watching(after: 1) { rollOnGrip(grip, at: n, by: isPad ? 3 : 2) }
        XCTAssertEqual(placeInCollection(), n, "a press that rolls changes nothing")
        for x in rolled.compactMap({ heldGrip(on: line, in: $0) }) { XCTAssertEqual(x, place(n), accuracy: 1, "a press that rolls leaves the grip where it is") }
        XCTAssertEqual(restingGrip(on: line, near: place(n), in: rolled[rolled.count - 1]) ?? 0, place(n), accuracy: 1.5, "the grip rests where it was")

        let upper = frame.divided(atDistance: frame.height * 0.6, from: .minYEdge).slice
        let card = CGRect(x: place(goal) - 28, y: line.midY - 34 - 78, width: 56, height: 56)
        let film = watching(after: 5) { dragGrip(grip, from: n, to: goal, off: 6, speed: 160, hold: 2) }
        let held = film.compactMap { shot in heldGrip(on: line, in: shot).map { (x: $0, shot: shot) } }
        say("the grip in \(held.count) of \(film.count) pictures: \(held.map { Int($0.x) }), from \(Int(place(n))) to \(Int(place(goal)))")
        guard let last = held.last else { return XCTFail("the grip is black while a finger holds it: it is in none of \(film.count) pictures") }
        XCTAssertEqual(last.x, place(goal), accuracy: 2, "the grip goes as far as the finger, no more and no less")
        XCTAssertTrue(held.contains { $0.x > place(n) + 20 && $0.x < place(goal) - 20 }, "the grip is under the finger on the way too")
        XCTAssertTrue(zip(held, held.dropFirst()).allSatisfy { $0.x <= $1.x + 1 }, "the grip goes one way, as the finger does")
        for (_, shot) in held {
            XCTAssertLessThan(look(upper, in: shot).differs(from: look(upper, in: film[0])), Self.sameLook, "the large picture stays as it is during the drag")
        }
        XCTAssertGreaterThan(look(card, in: last.shot).differs(from: look(card, in: film[0])), 0.3, "a small picture stands over the finger")

        until("the viewer goes to picture \(goal) when the finger lifts") { placeInCollection() == goal }
        let name = any("viewer-title").label
        XCTAssertNotEqual(name, title, "another picture has another name")
        let value = any("viewer-line").value as? String ?? ""
        XCTAssertEqual(value, "Picture \(goal) of 99, " + name.trimmingCharacters(in: CharacterSet(charactersIn: "\u{201C}\u{201D}")), "what VoiceOver reads on the line")
        settledLook(window, most: 2)
        let rest = XCUIScreen.main.screenshot().image
        XCTAssertNil(heldGrip(on: line, in: rest), "the grip is white again")
        XCTAssertEqual(restingGrip(on: line, near: place(goal), in: rest) ?? 0, place(goal), accuracy: 1.5, "the grip rests at picture \(goal)")
        nothingStrays(film, on: line, from: place(n), to: place(goal))

        // Beside the grip a press goes to that place. The arrows and a swipe work as before.
        nothingStrays(watching(after: 4) { pressLine(grip, at: 20) }, on: line, from: place(goal), to: place(20))
        until("a press beside the grip goes to that place") { placeInCollection() == 20 }
        tap(app.buttons.matching(NSPredicate(format: "label == 'Picture 21' OR label BEGINSWITH 'Next picture, 21 '")).firstMatch, "the arrow to picture 21")
        until("the arrow goes on by one") { placeInCollection() == 21 }
        swipe(toNext: false, across: upper)
        until("a swipe goes back by one") { placeInCollection() == 20 }
    }

    /// A drag that the system takes away changes nothing: the grip goes back to the picture on show.
    func testADragTakenAwayChangesNothing() {
        for still in [false, true] {
            launch(.fresh, [Self.namedPictures, "-uiTestingForce", "LINECANCEL"] + (still ? ["-uiTestingReduceMotion"] : []))
            guard let (_, _, frame) = openAPicture() else { return }
            let n = placeInCollection(), grip = gripLine(), line = grip.frame, place = grip.place
            let film = watching(after: 1) {
                dragGrip(grip, from: n, to: 80, speed: 600, hold: 5)
            }
            let held = film.map { heldGrip(on: line, in: $0) }
            say("\(still ? "still" : "moving"): the grip in \(film.count) pictures: \(held.map { $0.map { "\(Int($0))" } ?? "-" })")
            XCTAssertTrue(held.contains { $0.map { abs($0 - place(80)) < 2 } ?? false }, "the finger had the grip at picture 80")
            XCTAssertNil(held.last ?? nil, "the grip is let go")
            XCTAssertEqual(placeInCollection(), n, "a drag that is taken away changes nothing")
            XCTAssertEqual(restingGrip(on: line, near: place(n), in: film[film.count - 1]) ?? 0, place(n), accuracy: 1.5, "the grip is back at picture \(n)")
            let picture = frame.divided(atDistance: frame.height * 0.6, from: .minYEdge).slice
            for shot in film { XCTAssertLessThan(look(picture, in: shot).differs(from: look(picture, in: film[0])), Self.sameLook, "the large picture stays") }
        }
    }

    /// A phone is turned while a finger holds the grip: the number under the picture is there again afterwards.
    func testATurnDuringADragKeepsTheNumber() {
        launch(.fresh, [Self.namedPictures, "-uiTestingForce", "LINETURN"])
        guard let _ = openAPicture() else { return }
        let grip = gripLine(), n = placeInCollection()
        XCTAssertGreaterThan(window.height, window.width, "the phone stands upright")
        dragGrip(grip, from: n, to: 40, speed: 600, hold: 5)
        until("the window has turned") { knownWindow = nil; return window.width > window.height }
        let number = app.descendants(matching: .any).matching(NSPredicate(format: "label MATCHES %@", "^[0-9]+,? +of [0-9]+$")).firstMatch
        appears(number, "the number under the picture shows again")
        // An unseen number can still have its place for the tool, so the screen is asked.
        let ink = upright(atRest(number).integral).ink
        say("ink where the number stands: \(ink)")
        XCTAssertGreaterThan(ink, 0.05, "the number under the picture shows again")
        say("after the turn: picture \(placeInCollection()), it was \(n)")
    }

    /// Zoomed out on purpose, the picture shows for a moment where the reader was looking: four corners. With Reduce Motion none.
    func testCornersShowTheLastZoomedArea() {
        for still in [false, true] {
            launch(.fresh, [Self.namedPictures, "-uiTestingForce", "SLOWPICTURES"] + (still ? ["-uiTestingReduceMotion"] : []))
            guard let (_, picture, frame) = openAPicture() else { return }
            tapTwice(picture, "the picture")
            until("two taps make the picture larger") { picture.frame.width > frame.width * 1.5 }
            let film = watching(after: 6) { tapTwice(picture, "the large picture") }
            XCTAssertEqual(atRest(picture).width, frame.width, accuracy: 2, "two taps more bring the whole picture back")
            let part = frame.intersection(window).insetBy(dx: 1, dy: 1), rest = points(part, in: film[film.count - 1])
            // A picture of the screen in which little is other than at rest, and that little stands at four corners.
            let boxes: [CGRect] = film.compactMap { shot in
                let now = points(part, in: shot)
                var xs: [Int] = [], ys: [Int] = []
                for (y, row) in now.enumerated() { for (x, p) in row.enumerated() where abs(Int(p) - Int(rest[y][x])) > 40 { xs.append(x); ys.append(y) } }
                guard xs.count > 30, xs.count < 600, let a = xs.min(), let b = xs.max(), let c = ys.min(), let d = ys.max(), b - a > 60, d - c > 60 else { return nil }
                // All of it at the four corners of its own box, and something at each: the end of the zoom itself is not that.
                var at = Set<Int>()
                for (x, y) in zip(xs, ys) {
                    guard min(x - a, b - x) < 14, min(y - c, d - y) < 14 else { return nil }
                    at.insert((x - a < 14 ? 0 : 1) + (y - c < 14 ? 0 : 2))
                }
                guard at.count == 4 else { return nil }
                return CGRect(x: part.minX + CGFloat(a), y: part.minY + CGFloat(c), width: CGFloat(b - a + 1), height: CGFloat(d - c + 1))
            }
            say("\(still ? "still" : "moving"): corners in \(boxes.count) of \(film.count) pictures: \(boxes)")
            if still { XCTAssertTrue(boxes.isEmpty, "with Reduce Motion no corners show") } else {
                guard let box = boxes.first else { return XCTFail("four corners show for a moment: they are in none of \(film.count) pictures") }
                XCTAssertEqual(box.width, (window.width - 24) / 2.5, accuracy: 8, "the corners stand as far apart as the part the reader saw")
                XCTAssertEqual(box.midX, frame.midX, accuracy: 8, "the corners stand where the reader looked")
            }
        }
    }

    /// A picture grows out of its own thumbnail and goes back into it, also when the reader has gone on to another one. With
    /// Reduce Motion the viewer is there at once, and gone at once.
    func testAPictureOpensFromItsThumbnail() {
        for still in [false, true] {
            launch(.fresh, [Self.namedPictures, "-uiTestingForce", "SLOWPICTURES"] + (still ? ["-uiTestingReduceMotion"] : []))
            goTo("Gallery")
            guard let tile = bringFirst("gallery-loaded-", "a picture of the collection") else { return }
            settledLook(readable, most: 2)
            let id = tile.id.dropFirst("gallery-loaded-".count), trace = any("gallery-trace"), close = any("viewer-close")
            let opening = watching(after: 5) { tap(app.buttons[tile.id].firstMatch, "the picture \(tile.label)") }
            let frame = atRest(any("viewer-picture-" + id))
            XCTAssertFalse(isInReach(app.buttons[tile.id].firstMatch), "the collection under the viewer is out of reach")
            let closing = watching(after: 5) { tap(close, "Close") }
            goes(close, "the picture, after Close")
            XCTAssertEqual(atRest(app.buttons[tile.id].firstMatch).midY, tile.frame.midY, accuracy: 2, "the collection stands where it stood")
            // Between the first and the last picture of the screen, those that are like neither show the picture on its way.
            func between(_ film: [UIImage]) -> Int {
                let part = window.insetBy(dx: 0, dy: 60), a = look(part, in: film[0]), b = look(part, in: film[film.count - 1])
                return film.filter { let l = look(part, in: $0); return l.differs(from: a) > 0.01 && l.differs(from: b) > 0.01 }.count
            }
            let seen = (between(opening), between(closing)), told = trace.exists ? trace.label : ""
            say("\(still ? "still" : "moving"): on its way in \(seen.0) of \(opening.count) and \(seen.1) of \(closing.count) pictures; \(told)")
            if still {
                XCTAssertEqual(seen.0 + seen.1, 0, "with Reduce Motion nothing moves")
                XCTAssertEqual(told, "", "with Reduce Motion no picture sets out")
                continue
            }
            XCTAssertGreaterThan(seen.0, 0, "the picture is seen on its way in")
            // What the app says it did, against what the screen shows: the thumbnail's place and the picture's.
            func says(_ word: String, _ last: Bool = false) -> [CGRect] {
                let lines = told.components(separatedBy: "\n").filter { $0.contains("picture \(word) ") }
                guard let l = last ? lines.last : lines.first else { return [] }
                return l.components(separatedBy: "{{").dropFirst().map { NSCoder.cgRect(for: "{{" + $0.components(separatedBy: "}}")[0] + "}}") }
            }
            func same(_ a: CGRect, _ b: CGRect) -> Bool { abs(a.midX - b.midX) < 2 && abs(a.midY - b.midY) < 2 && abs(a.width - b.width) < 3 && abs(a.height - b.height) < 3 }
            let out = says("opens"), back = says("closes")
            XCTAssertTrue(out.count == 2 && same(out[0], tile.frame) && same(out[1], frame), "it opens from its thumbnail \(tile.frame) to its place \(frame): \(out)")
            XCTAssertTrue(back.count == 2 && same(back[0], frame) && same(back[1], tile.frame), "it goes back from there into its thumbnail: \(back)")
            // Another picture, far away: it goes back into its own thumbnail.
            tap(app.buttons[tile.id].firstMatch, "the picture \(tile.label) again")
            sleep(4)                         // ten times as slow, the picture is three seconds on its way, and the line comes after it
            pressLine(gripLine(), at: 50)
            until("a press on the line goes to picture 50") { placeInCollection() == 50 }
            let name = any("viewer-title").label.trimmingCharacters(in: CharacterSet(charactersIn: "\u{201C}\u{201D}"))
            tap(close, "Close")
            goes(close, "picture 50, after Close")
            let other = buttons(name).firstMatch, there = atRest(other), last = says50(trace)
            XCTAssertTrue(isInReach(other), "the thumbnail of picture 50 is in sight")
            XCTAssertTrue(last.map { same($0, there) } ?? false, "picture 50 went into its own thumbnail \(there): \(String(describing: last))")
        }
    }

    /// Where the last picture that closed went.
    private func says50(_ trace: XCUIElement) -> CGRect? {
        guard trace.exists, let l = trace.label.components(separatedBy: "\n").last(where: { $0.contains("picture closes ") }),
              let to = l.components(separatedBy: "{{").last else { return nil }
        return NSCoder.cgRect(for: "{{" + to.components(separatedBy: "}}")[0] + "}}")
    }

    /// "7" of "7 of 99" under the picture.
    private func placeInCollection() -> Int {
        let place = app.descendants(matching: .any).matching(NSPredicate(format: "label MATCHES %@", "^[0-9]+,? +of [0-9]+$")).firstMatch
        return place.exists ? Int(place.label.prefix { $0.isNumber }) ?? 0 : 0
    }

    /// A turn of the device, and the turn back, keep the pictures that were in sight on the screen: a third of them at
    /// least, since an iPad on its side shows about half as many.
    func testATurnKeepsThePicturesInSight() {
        launch(.fresh, [Self.namedPictures])
        goTo("Gallery")
        guard bringFirst("gallery-loaded-", "a picture of the collection") != nil else { return }
        flick()                              // far from the top, where any layout would show the same pictures
        flick()
        settledLook(readable)
        let before = picturesInSight()
        XCTAssertFalse(before.isEmpty, "pictures of the collection are in sight before the turn")
        for (side, name) in [(UIDeviceOrientation.landscapeLeft, "on its side"), (.portrait, "upright again")] {
            turn(side)
            var now: Set<String> = []
            until("\(name), a third of the pictures that were in sight still are", within: 6) {
                now = picturesInSight()
                return before.intersection(now).count * 3 >= before.count
            }
            say("\(name): \(before.count) pictures before, \(before.intersection(now).count) of them in sight")
        }
    }
}
