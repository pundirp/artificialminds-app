import XCTest

// Scratch, never merge: Where the Light Begins on the iPad, black under Fish and red under Dog, at three reading sizes.
final class StoreLight: FingerCase {
    private var n = 0
    override func setUp() { super.setUp(); continueAfterFailure = true }
    private func shot(_ what: String) {
        usleep(900_000); n += 1
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot(), quality: .original)
        a.name = "am__\(what)__"; a.lifetime = .keepAlways; add(a)
    }
    private func take(_ name: String, _ step: Double) {
        launch(step: step, environment: ["AM_PROBE": Self.experiment])
        openExperiment("where-the-light-begins")
        shot("\(name)-first")
        carry("black", to: 5); carry("red", to: 3); shot("\(name)-placed")
        drag(-0.12 * readable.height); shot("\(name)-down")
    }
    func testOne() { take("100", 1) }
    func testLarge() { take("120", 1.2) }
    func testLargest() { take("135", 1.35) }
}
