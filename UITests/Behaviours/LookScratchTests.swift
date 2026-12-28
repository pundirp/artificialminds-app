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

    private func home(_ essay: Essay, _ what: String, finished: Bool = false) {
        if isDuo {
            press(app.readerLogo, "the logo")
            press(app.buttons["Home"].firstMatch, "Home")
        } else {
            if app.readerLogo.exists { leaveTheReader() }
            goTo("Home")
        }
        let strip = app.buttons["continue-reading"].firstMatch
        appears(strip, "the strip")
        let good = strip.label.contains(essay.title) != finished
        say("LOOK \(good ? (finished ? "FINISHED" : "KEPT") : (finished ? "NOT FINISHED" : "LOST")) \(what), \(essay.title): \(strip.label)")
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

    /// Far down an essay, a swipe, and the turn at once. No part of the appendix is opened. `finds`: by a search and its first line.
    private func swipe(_ essay: Essay, _ name: String, from: UIDeviceOrientation, to: UIDeviceOrientation, finds: String? = nil, ends: Bool = false) {
        if let finds, !isDuo {
            searchInFull(for: finds)
            tap(app.buttons.matching(identifier: "search-row").firstMatch, "the first line found")
            articleShown(essay.title)
        } else {
            open(essay)
            chapter(name)
        }
        sleep(18)
        pull()
        if ends { pull() }
        hold(to)
        let what = "\(ends ? "to the end" : "swipe"), \(from.rawValue) to \(to.rawValue)"
        diag("\(essay.id) \(what)")
        if finds != nil, !isDuo { goBack(); if any("search-field").exists { closeSearch() } }
        home(essay, what, finished: ends)
        hold(from)
    }

    private func end() { XCTAssertEqual(lost, [], "essays that counted as read") }

    func testLookOne() {
        begin(.portrait)
        if isDuo { swipeDuo() } else {
            swipe(.law, "", from: .portrait, to: .landscapeLeft, finds: "Lobsters, octopus")
            swipe(.camera, "s4", from: .portrait, to: .landscapeLeft)
        }
        end()
    }
    func testLookTwo() {
        begin(.portrait)
        if isDuo { swipeDuo() } else {
            swipe(.truck, "s8", from: .portrait, to: .landscapeLeft)
            swipe(.likelyStory, "humanizers", from: .portrait, to: .landscapeLeft)
        }
        end()
    }
    func testLookThree() {
        begin(.portrait)
        if isDuo { swipeDuo() } else {
            swipe(.law, "sec4", from: .portrait, to: .landscapeLeft)
            swipe(.camera, "s4", from: .portrait, to: .landscapeLeft)
        }
        end()
    }
    func testLookFour() {
        begin(.portrait)
        swipe(.camera, "conclusion", from: .portrait, to: .landscapeLeft, ends: true)
        end()
    }
    /// The open Duo is narrow when it is held on its side. Contents is opened while it is wide, then it is held on its side to read, and the
    /// turn after the swipe makes the page shorter.
    private func swipeDuo() {
        for (essay, name) in [(Essay.camera, "s4"), (Essay.truck, "ending")] {
            open(essay)
            chapter(name)
            hold(.landscapeLeft)
            sleep(16)
            pull()
            hold(.portrait)
            let what = "swipe, 3 to 1"
            diag("\(essay.id) \(what)")
            home(essay, what)
        }
    }
}
