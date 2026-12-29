import XCTest

/// Scratch, never merge: a box of the app that blinks for ever over an open article.
final class SmallTests: FingerCase {
    func testBoxOverAnArticle() {
        launch(page: Essay.law.path, environment: ["AM_BOX": "1"])
        if isPad { closeTheColumn() }
        let began = Date()
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: window.maxX - 4, dy: window.midY)).press(forDuration: 11)
        say("BOX one press of 11 s took \(Int(Date().timeIntervalSince(began))) s")
        let a = XCTAttachment(image: XCUIScreen.main.screenshot().image, quality: .original)
        a.lifetime = .keepAlways
        add(a)
    }
}
