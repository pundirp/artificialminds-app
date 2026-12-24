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
