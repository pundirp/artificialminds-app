import XCTest

/// Scratch, never merged: a look at the sources by Contents with a turn there and back, by the steps of a tester's walk.
final class LookScratchTests: FingerCase {
    private var lost: [String] = [], kept = 0
    private var isDuo = false

    private func hold(_ to: UIDeviceOrientation) {
        ToolWaits.off()
        XCUIDevice.shared.orientation = to
        usleep(2_500_000)
        knownWindow = nil
    }
    /// On the open Duo a point measured from the app lands on the outer screen, so there it is measured from the window.
    private func spot(_ x: CGFloat, _ y: CGFloat) -> XCUICoordinate {
        let e = app.windows.firstMatch, f = e.frame, w = window
        return e.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: w.width * x - f.minX, dy: w.height * y - f.minY))
    }
    private func pull() {
        if isDuo { spot(0.5, 0.72).press(forDuration: 0.02, thenDragTo: spot(0.5, 0.3), withVelocity: 850, thenHoldForDuration: 0.05) }
        else { drag(-0.42 * window.height, speed: 850, hold: 0.05) }
    }

    private func begin(_ side: UIDeviceOrientation) {
        launch()
        isDuo = !isPad && min(window.width, window.height) > 380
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

    private func press(_ e: XCUIElement, _ what: String) {
        guard e.waitForExistence(timeout: 8) else { return XCTFail("\(what) is not there") }
        e.tap()
        usleep(1_200_000)
    }
    private func open(_ essay: Essay) {
        guard isDuo else { return openEssay(essay) }
        press(app.buttons["Latest"].firstMatch, "Latest")
        press(app.buttons["latest-" + essay.id].firstMatch, essay.title)
        let up = app.staticTexts.matching(NSPredicate(format: "identifier == 'reader-trace' AND label CONTAINS 'state: shown'")).firstMatch
        XCTAssertTrue(up.waitForExistence(timeout: 12), "\(essay.title) is shown")
        sleep(1)
    }
    private func chapter(_ id: String) {
        guard isDuo else { return goToChapter(id) }
        press(app.buttons["Contents"].firstMatch, "Contents")
        press(app.buttons["contents-" + id].firstMatch, "the row \(id) of Contents")
        sleep(1)
    }

    private func home(_ essay: Essay, _ what: String) {
        if isDuo {
            press(app.readerLogo, "the logo")
            press(app.buttons["Home"].firstMatch, "Home")
        } else {
            leaveTheReader()
            goTo("Home")
        }
        let strip = app.buttons["continue-reading"].firstMatch
        appears(strip, "the strip")
        let good = strip.label.contains(essay.title)
        say("LOOK \(good ? "KEPT" : "LOST") \(what), \(essay.title): \(strip.label)")
        if good { kept += 1 } else { lost.append("\(what) \(essay.title)") }
    }

    private func look(_ essay: Essay, _ id: String, from: UIDeviceOrientation, to: UIDeviceOrientation, gap: Double) {
        open(essay)
        for _ in 0..<5 { pull(); usleep(1_300_000) }
        chapter(id)
        sleep(1)
        pull()
        usleep(700_000)
        pull()
        usleep(UInt32(gap * 1_000_000))
        hold(to)
        hold(from)
        let close = app.webViews.buttons["Close"].firstMatch
        if close.exists, close.isHittable || isDuo {
            if isDuo { close.tap() } else { let f = close.frame; tap(at: CGPoint(x: f.midX, y: f.midY)) }
        } else { say("LOOK no slim bar") }
        usleep(1_600_000)
        let what = "look, \(from.rawValue) to \(to.rawValue), gap \(gap)"
        diag("\(essay.id) \(what)")
        home(essay, what)
    }

    /// The middle of an essay, a swipe, and the turn at once. No part of the appendix is opened.
    private func swipe(_ essay: Essay, _ name: String, from: UIDeviceOrientation, to: UIDeviceOrientation) {
        open(essay)
        chapter(name)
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
    func testLookFour() {
        begin(.landscapeLeft)
        look(.truck, "sources", from: .landscapeLeft, to: .portrait, gap: 0)
        look(.toddler, "sources", from: .landscapeLeft, to: .portrait, gap: 0.9)
        end()
    }
    func testLookTwo() {
        begin(.portrait)
        look(.likelyStory, "sources", from: .portrait, to: .landscapeLeft, gap: 0.9)
        look(.camera, "apx-d", from: .portrait, to: .landscapeLeft, gap: 0.3)
        end()
    }
    func testLookThree() {
        begin(.portrait)
        swipe(.camera, "s4", from: .portrait, to: .landscapeLeft)
        look(.toddler, "sources", from: .portrait, to: .landscapeLeft, gap: 0.3)
        end()
    }
}
