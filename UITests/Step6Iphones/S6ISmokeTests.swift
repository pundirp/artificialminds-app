import XCTest

/// Step 6 iphones, run 1: the smoke run. Launch as the owner would (no test argument), three labelled pictures, and a
/// screen video whose frames the Mac reads, on each of the three iPhones.
final class S6ISmokeTests: S6IBase3 {
    func testSmoke() {
        recStart("smoke-\(dev)")
        mark("launch", window: 10, offsets: [0.5, 2.0, 5.0], distinct: 3)
        let t0 = Date()
        app.launch()
        say("launched in \(String(format: "%.2f", Date().timeIntervalSince(t0))) s")
        shot("launch-plus-0s")
        Thread.sleep(forTimeInterval: 3)
        shot("launch-plus-3s")
        Thread.sleep(forTimeInterval: 5)
        shot("launch-plus-8s")
        say("evidence screen \(screenSize()) buttons=\(app.buttons.count) staticTexts=\(app.staticTexts.count) home=\(tab("Home").exists)")
        recStop("smoke-\(dev)")
    }
}
