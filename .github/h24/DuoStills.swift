import XCTest
// Temporary: the opening standing still at a moment, on a device whose screen simctl cannot photograph.
final class DuoStills: FingerCase {
    func testStills() {
        for at in [0, 600, 1200, 1900, 2100, 2300, 2520, 2560] {
            ToolWaits.off()
            launch(.fresh, ["-uiTestingForce", "OPENING"], environment: ["AM_AT": "\(at)"])
            sleep(1)
            let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); a.name = "brk-at-\(at)"; a.lifetime = .keepAlways; add(a)
        }
    }
}
