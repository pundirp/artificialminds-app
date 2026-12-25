import XCTest

/// Scratch: the same word typed after Clear, by keys on the screen and by the tool's own typing.
final class DiagTests: FingerCase {
    func testClearThenTyping() {
        launch()
        let field = searchInFull(for: "protein")
        var got: [String] = []
        for keys in [true, false, false, true] {
            tap(inFront(buttons("Clear")), "Clear")
            sleep(1)
            let after = field.value as? String ?? "-"
            if keys { typeWords("folding", into: field, "the field") } else { tap(field, "the field"); field.typeText("folding") }
            sleep(1)
            got.append("\(keys ? "keys" : "tool"): after Clear '\(after)', typed '\(field.value as? String ?? "-")'")
            pressSearchKey()
            sleep(1)
        }
        say("DIAG \(got)")
        XCTAssertEqual(got.filter { $0.hasSuffix("typed 'folding'") }.count, 4, "\(got)")
    }
}
