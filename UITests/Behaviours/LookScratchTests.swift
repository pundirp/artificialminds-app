import XCTest

/// Scratch, never merged: a look at the sources by Contents with a turn there and back, by the steps of a tester's walk.
final class LookScratchTests: FingerCase {
    private var lost: [String] = []
    private var isDuo: Bool { !isPad && min(window.width, window.height) > 380 }

    private func hold(_ to: UIDeviceOrientation) {
        ToolWaits.off()
        XCUIDevice.shared.orientation = to
        usleep(2_500_000)
        knownWindow = nil
    }
    private func pull() { drag(-0.42 * window.height, speed: 850, hold: 0.05) }

    private func begin(_ side: UIDeviceOrientation) {
        launch()
        if isDuo {
            let pose = NSClassFromString("AMDuetPose") as? NSObject.Type
            _ = pose?.perform(NSSelectorFromString("pose:"), with: NSNumber(value: 180))
        }
        hold(side)
        say("LOOK window \(window), screens \(XCUIScreen.screens.count)")
    }

    private func diag(_ what: String) {
        let t = app.staticTexts["reader-trace-watch"].firstMatch
        let all = (t.exists ? t.label : "none").components(separatedBy: "|")
        say("DIAG \(what) \(all.count)")
        for part in stride(from: 0, to: all.count, by: 8) { say("DIAG \(what): " + all[part..<min(part + 8, all.count)].joined(separator: " | ")) }
    }

    private func home(_ essay: Essay, _ what: String) {
        leaveTheReader()
        goTo("Home")
        let strip = app.buttons["continue-reading"].firstMatch
        appears(strip, "the strip")
        let kept = strip.label.contains(essay.title)
        say("LOOK \(kept ? "KEPT" : "LOST") \(what), \(essay.title): \(strip.label)")
        if !kept { lost.append("\(what) \(essay.title)") }
    }

    private func look(_ essay: Essay, _ id: String, from: UIDeviceOrientation, to: UIDeviceOrientation, gap: Double) {
        openEssay(essay)
        for _ in 0..<5 { pull(); usleep(1_300_000) }
        goToChapter(id)
        sleep(1)
        pull()
        usleep(700_000)
        pull()
        usleep(UInt32(gap * 1_000_000))
        hold(to)
        hold(from)
        let close = app.webViews.buttons["Close"].firstMatch
        if close.exists, close.isHittable { let f = close.frame; tap(at: CGPoint(x: f.midX, y: f.midY)) } else { say("LOOK no slim bar") }
        usleep(1_600_000)
        let what = "look, \(from.rawValue) to \(to.rawValue), gap \(gap)"
        diag("\(essay.id) \(what)")
        home(essay, what)
    }

    /// The middle of an essay, a swipe, and the turn at once. No part of the appendix is opened.
    private func swipe(_ essay: Essay, _ chapter: String, from: UIDeviceOrientation, to: UIDeviceOrientation) {
        openEssay(essay)
        goToChapter(chapter)
        sleep(18)
        pull()
        hold(to)
        let what = "swipe, \(from.rawValue) to \(to.rawValue)"
        diag("\(essay.id) \(what)")
        hold(from)
        home(essay, what)
    }

    private func end() { XCTAssertEqual(lost, [], "essays that counted as read") }

    func testLookOne() {
        begin(.landscapeLeft)
        look(.likelyStory, "sources", from: .landscapeLeft, to: .portrait, gap: 0.9)
        look(.camera, "apx-d", from: .landscapeLeft, to: .portrait, gap: 0.3)
        end()
    }
    func testLookTwo() {
        begin(.portrait)
        look(.truck, "sources", from: .portrait, to: .landscapeLeft, gap: 0.9)
        look(.attention, "sources", from: .portrait, to: .landscapeLeft, gap: 0)
        end()
    }
    func testLookThree() {
        begin(.portrait)
        swipe(.camera, "s4", from: .portrait, to: .landscapeLeft)
        look(.toddler, "sources", from: .portrait, to: .landscapeLeft, gap: 0.3)
        end()
    }
}
