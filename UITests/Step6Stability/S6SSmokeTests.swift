import XCTest

/// Step 6 stability, run 1: the smoke run. Launch as the owner would (no test argument), three labelled pictures, and
/// the host channel's memory, crash and fault reports proven once.
final class S6SSmokeTests: S6SBase {
    func testSmokeThreeShots() {
        host("mark")
        let t = launchApp([])
        say("launched in \(String(format: "%.2f", t)) s")
        shot("launch-plus-0s")
        Thread.sleep(forTimeInterval: 3)
        shot("launch-plus-3s")
        memory("smoke-after-3s")
        Thread.sleep(forTimeInterval: 5)
        shot("launch-plus-8s")
        say("evidence buttons=\(app.buttons.count) staticTexts=\(app.staticTexts.count) state=\(app.state.rawValue)")
        host("crashes")
        host("faults")
    }
}
