import XCTest

/// Scratch, never merge: the ways to give the mark in Contents its room, the address, the cursor.
final class SmallTests: FingerCase {
    private func keep(_ what: String) {
        let a = XCTAttachment(image: XCUIScreen.main.screenshot().image, quality: .original)
        a.name = what
        a.lifetime = .keepAlways
        add(a)
        say("PICTURE \(what)")
    }

    func testAddresses() {
        var bad = 0
        for n in 0..<9 {
            launch(page: Essay.searchMe.path + "#ch2")
            _ = openContents()
            let ok = comes(within: 5) { marked == ["ch2"] }
            if !ok { bad += 1 }
            let lines = any("reader-trace").label.components(separatedBy: "\n").filter { l in ["passing", "chapter", "cover lifted", "nudg", "ready", "painted", "blank", "layout", "place"].contains { l.contains($0) } }
            say("ADDRESS \(n) \(ok ? "right" : "WRONG \(marked)"): " + lines.suffix(25).joined(separator: " / "))
        }
        say("ADDRESSES wrong \(bad) of 9")
    }

    func testCaretCursor() {
        launch(environment: ["AM_CARET": "cursor"])
        let began = Date()
        let field = search(for: "wa")
        say("CARET cursor: \(field.value ?? "") after \(Int(Date().timeIntervalSince(began))) s")
        searchAgain(for: "to")
        say("CARET cursor: again after \(Int(Date().timeIntervalSince(began))) s")
    }

    func testCaretBox() {
        launch(environment: ["AM_CARET": "box"])
        tap(inFront(buttons("Search")), "the Search button")
        let began = Date()
        tap(app.textFields["search-field"].firstMatch, "the field")
        say("CARET box: one tap took \(Int(Date().timeIntervalSince(began))) s")
    }

    func testAddressesAgain() { testAddresses() }

    /// The lost end of an animation comes while the test goes on: a box that never rests is still found by the picture.
    func testBoxAfterCursor() {
        launch(environment: ["AM_CARET": "cursor"])
        let began = Date()
        let field = search(for: "wa")
        say("AFTER: a stretch by the picture took \(Int(Date().timeIntervalSince(began))) s, \(field.value ?? "")")
        // A tap on a picture that moves for ever: the experiments' cards play while they are in sight.
        let one = Date()
        for _ in 0..<5 { tap(at: CGPoint(x: field.frame.midX, y: field.frame.midY)) }
        say("AFTER: five taps took \(Date().timeIntervalSince(one)) s")
    }
}
