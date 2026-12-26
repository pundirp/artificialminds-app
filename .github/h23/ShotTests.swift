import XCTest

final class ShotTests: FingerCase {
    private func keep(_ name: String) {
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = "h23-" + name; a.lifetime = .keepAlways; add(a)
        let p = everything().first { $0.id.hasPrefix("viewer-picture-") && $0.frame.width > 10 && window.contains(CGPoint(x: $0.middle.x, y: window.midY)) }?.frame ?? .null
        say("SHOT \(name) picture \(p) close \(any("viewer-close").frame) title \(any("viewer-title").frame) dots \(inFront(buttons("More")).frame) next \(arrow("Next").frame) window \(window)")
    }
    private func go(_ n: Int) {
        let line = gripLine(), now = placeInCollection(), aside = [15, 50, 85].first { abs($0 - n) > 13 && abs($0 - now) > 13 }!
        pressLine(line, at: aside); until("aside") { placeInCollection() == aside }
        pressLine(line, at: n); until("picture \(n)") { placeInCollection() == n }
        settledLook(window, most: 2)
    }
    private func shots(_ tag: String, _ numbers: [Int]) {
        for n in numbers {
            go(n); keep("\(tag)-\(n)-closed")
            guard any("viewer-about").exists else { continue }
            tap(any("viewer-about"), "the i"); appears(any("viewer-note"), "the note"); sleep(1)
            say("NOTE \(n) \(any("viewer-note").frame)")
            keep("\(tag)-\(n)-open")
            tap(any("viewer-about"), "the i"); goes(any("viewer-note"), "the note")
        }
    }
    func testShots() {
        launch(.fresh, [Self.namedPictures])
        guard let _ = openAPicture() else { return }
        shots("plain", [94, 11, 44, 65, 89, 86, 17])
        if isPad { turn(.landscapeLeft); shots("turned", [94, 11, 44]); turn(.portrait) }
    }
    func testLargest() {
        launch(.fresh, [Self.namedPictures], textSize: "AccessibilityXXXL")
        guard let _ = openAPicture() else { return }
        shots("largest", [11])
    }
    func testBiggest() {
        launch(.fresh, [Self.namedPictures], textSize: "XXXL")
        guard let _ = openAPicture() else { return }
        shots("xxxl", [11, 65])
    }
}
