import XCTest

/// Step 6 duo, run 1: the smoke run. Launch as the owner would (no test argument), three labelled pictures, the screens
/// XCUITest knows and the displays the simulator lists.
final class S6DSmokeTests: S6DBase {
    func testSmokeThreeShots() {
        host("enumerate")
        let t0 = Date()
        app.launch()
        say("launched in \(String(format: "%.2f", Date().timeIntervalSince(t0))) s")
        shot("launch-plus-0s")
        Thread.sleep(forTimeInterval: 3)
        shot("launch-plus-3s")
        Thread.sleep(forTimeInterval: 5)
        shot("launch-plus-8s")
        let screens = XCUIScreen.screens
        say("evidence screens=\(screens.count) window=\(app.windows.firstMatch.frame) buttons=\(app.buttons.count) staticTexts=\(app.staticTexts.count)")
        for (i, s) in screens.enumerated() where i > 0 {
            let p = s.screenshot()
            say("screen \(i) size \(p.image.size)")
        }
        controls("smoke-home")
    }
}
