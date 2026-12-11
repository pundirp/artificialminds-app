import XCTest

/// Blind tester C, half 1: the iPhone Duo in every posture and display the simulator lets a test reach.
final class BlindCDuoTests: BlindCBase {

    private func screensNote(_ label: String) {
        let s = XCUIScreen.screens.enumerated().map { i, sc -> String in
            let img = sc.screenshot().image
            return "screen \(i): \(Int(img.size.width))x\(Int(img.size.height)) pt, scale \(img.scale), main=\(sc == XCUIScreen.main)"
        }
        note(label + "-screens", "orientation \(XCUIDevice.shared.orientation.rawValue)\n" + s.joined(separator: "\n")
             + "\nwindow frame: \(app.windows.firstMatch.exists ? "\(app.windows.firstMatch.frame)" : "none")")
    }

    /// What the simulator offers: its screens, displays and menus.
    func test0Explore() {
        launch()
        sleep(3)
        screensNote("start")
        host("enumerate")
        host("menus")
        host("shot explore-start")
        shot("explore-start")
    }

    func test1TourPortrait() {
        launch(["-uiTesting", "-latestLastVisit", "", "-introDismissed", "NO"])
        XCUIDevice.shared.orientation = .portrait
        sleep(2)
        screensNote("portrait")
        tour("portrait")
    }

    func test2TourLandscape() {
        launch()
        XCUIDevice.shared.orientation = .landscapeLeft
        sleep(3)
        screensNote("landscape")
        tour("landscapeL")
        XCUIDevice.shared.orientation = .portrait
    }

    /// Turning while reading part-way down, with Contents open, and while a picture is open.
    func test3TurnWhileReadingAndViewing() {
        launch()
        XCUIDevice.shared.orientation = .portrait
        guard openFromLatest("Artificial Minds and the Law") else { return XCTFail("no law essay") }
        waitShown(); sleep(2)
        readerScroll(8); sleep(2)
        shot("law-mid-portrait"); tree("law-mid-portrait", maxLines: 600)
        XCUIDevice.shared.orientation = .landscapeLeft; sleep(3)
        shot("law-mid-landscapeL"); tree("law-mid-landscapeL", maxLines: 600)
        XCUIDevice.shared.orientation = .landscapeRight; sleep(3)
        shot("law-mid-landscapeR")
        XCUIDevice.shared.orientation = .portrait; sleep(3)
        shot("law-mid-portrait-again"); tree("law-mid-portrait-again", maxLines: 600)
        // Contents open while turning
        app.swipeDown(velocity: .slow); sleep(1)
        if tapIf(app.buttons["Contents"].firstMatch, wait: 3) {
            sleep(2); shot("contents-portrait")
            XCUIDevice.shared.orientation = .landscapeLeft; sleep(3); shot("contents-landscape")
            XCUIDevice.shared.orientation = .portrait; sleep(3); shot("contents-portrait-again")
            closeTop()
        }
        // Text size larger, then turn
        if tapIf(app.buttons["More"].firstMatch, wait: 3) { sleep(1); tapIf(app.buttons["Larger"].firstMatch, wait: 2); sleep(2) }
        if tapIf(app.buttons["More"].firstMatch, wait: 3) { sleep(1); tapIf(app.buttons["Larger"].firstMatch, wait: 2); sleep(2) }
        shot("law-larger-portrait")
        XCUIDevice.shared.orientation = .landscapeLeft; sleep(3); shot("law-larger-landscape")
        XCUIDevice.shared.orientation = .portrait; sleep(2)
        if tapIf(app.buttons["More"].firstMatch, wait: 3) { sleep(1); tapIf(app.buttons["Smaller"].firstMatch, wait: 2); sleep(1) }
        if tapIf(app.buttons["More"].firstMatch, wait: 3) { sleep(1); tapIf(app.buttons["Smaller"].firstMatch, wait: 2); sleep(1) }
        back()

        // A picture open while turning: picture 10 of the collection
        tab("Gallery").tap(); sleep(3)
        app.swipeUp(velocity: .slow); sleep(1)
        let pics = app.scrollViews.firstMatch.buttons
        let target = pics.count > 12 ? pics.element(boundBy: 12) : pics.element(boundBy: max(0, pics.count - 1))
        let label = target.exists ? target.label : "?"
        if target.exists { target.tap(); sleep(3) }
        shot("viewer-portrait"); tree("viewer-portrait", maxLines: 300)
        note("viewer-opened", label)
        XCUIDevice.shared.orientation = .landscapeLeft; sleep(3)
        shot("viewer-landscape"); tree("viewer-landscape", maxLines: 300); audit("viewer-landscape")
        app.swipeLeft(); sleep(2); shot("viewer-landscape-next")
        XCUIDevice.shared.orientation = .portrait; sleep(3)
        shot("viewer-portrait-again"); tree("viewer-portrait-again", maxLines: 300)
        // Zoomed, then turned
        if app.images.firstMatch.exists { app.images.firstMatch.doubleTap() } else { app.doubleTap() }
        sleep(2); shot("viewer-zoomed")
        XCUIDevice.shared.orientation = .landscapeLeft; sleep(3); shot("viewer-zoomed-landscape")
        XCUIDevice.shared.orientation = .portrait; sleep(2)
        closeTop()
    }

    /// Folding and unfolding: every means the simulator and simctl offer, tried while reading and while a picture is open.
    func test4FoldUnfold() {
        launch()
        XCUIDevice.shared.orientation = .portrait
        guard openFromLatest("Who Killed Aldous Finch") else { return XCTFail("no essay 6a") }
        waitShown(); sleep(2)
        readerScroll(6); sleep(2)
        shot("before-fold"); screensNote("before-fold"); host("shot before-fold")
        for posture in ["unfold", "open", "fold", "close", "flat", "half"] {
            let r = host("fold-try \(posture)", timeout: 120)
            sleep(4)
            shot("after-\(posture)"); screensNote("after-\(posture)"); host("shot after-\(posture)")
            note("fold-\(posture)", r)
        }
        back()
        tab("Gallery").tap(); sleep(2)
        if tapIf(app.buttons["gallery-today"].firstMatch) {
            sleep(3); shot("viewer-before-fold")
            host("fold-try unfold"); sleep(4); shot("viewer-after-unfold"); host("shot viewer-after-unfold")
            host("fold-try fold"); sleep(4); shot("viewer-after-fold")
            closeTop()
        }
    }

    /// With the animations running, as the owner sees the app (no -uiTesting): explicit waits only.
    func test5WithoutTestSwitch() {
        launch([], waitHome: false)
        _ = app.buttons["Home"].firstMatch.waitForExistence(timeout: 40)
        for i in 1...4 { shot(String(format: "live-home-%02d", i)); usleep(700_000) }
        let band = btn("Who Killed Aldous Finch")
        if band.waitForExistence(timeout: 5) { band.tap(); for i in 1...4 { shot(String(format: "live-card6-%02d", i)); usleep(700_000) } }
        XCUIDevice.shared.orientation = .landscapeLeft; sleep(3)
        shot("live-home-landscape")
        XCUIDevice.shared.orientation = .portrait; sleep(3)
        shot("live-home-portrait-again")
        tab("Gallery").tap(); sleep(4); shot("live-gallery")
        tab("Latest").tap(); sleep(2)
        if tapIf(btn("Folding a Protein")) {
            for i in 1...6 { shot(String(format: "live-reader-%02d", i)); usleep(500_000) }
            sleep(6); shot("live-reader-later")
            back()
        }
    }
}
