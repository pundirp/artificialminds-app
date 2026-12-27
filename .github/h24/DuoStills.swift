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

    // Home pressed right at the launch, while the app loads: does the app live on? A new process says "began 1; ended not" again.
    private func early(_ switches: String) {
        continueAfterFailure = true
        var lost = 0
        for n in 1...7 {
            launch(.comingBack, ["-uiTestingForce", switches])
            if n % 2 == 0 { usleep(700_000) }
            XCUIDevice.shared.press(.home)
            sleep(2)
            let back = Date()
            app.activate()
            _ = comes(within: 15) { tab("Home").exists }
            let took = Date().timeIntervalSince(back)
            say("EARLY \(switches) \(n): back after \(String(format: "%.1f", took)) s; \(any("app-trace-opening").label)")
            if took > 7.5 { lost += 1 }
        }
        say("EARLY \(switches): \(lost) of 7 loaded anew")
    }
    func testEarlyWith() { early("OPENING,SLOWSTART") }
    func testEarlyWithout() { early("SLOWSTART") }
}
