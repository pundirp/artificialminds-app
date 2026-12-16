import XCTest

/// Step 6 firstrun, run 1: the smoke run. Launch as the owner would (no test argument), three labelled pictures.
final class S6FSmokeTests: S6FBase {
    func testSmokeThreeShots() {
        let t0 = Date()
        app.launch()
        say("launched in \(String(format: "%.2f", Date().timeIntervalSince(t0))) s")
        shot("launch-plus-0s")
        Thread.sleep(forTimeInterval: 3)
        shot("launch-plus-3s")
        Thread.sleep(forTimeInterval: 5)
        shot("launch-plus-8s")
        say("evidence buttons=\(app.buttons.count) staticTexts=\(app.staticTexts.count)")
    }
}
