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

    /// Folding and unfolding with the one supported means simctl offers: `simctl io <dev> screenConfig --display=<d> power on|off`
    /// (the cover display is "primary", the inner one "primary-1"). Tried while reading part-way down and while a picture is open.
    private func unfold() -> String { let b = host("screen primary off"); sleep(6); return b }
    private func fold() -> String { let a = host("screen primary on"); sleep(6); return a }

    func test4FoldUnfold() {
        launch()
        XCUIDevice.shared.orientation = .portrait
        guard openFromLatest("Aldous") else { return XCTFail("no essay 6a") }
        waitShown(); sleep(2)
        readerScroll(6); sleep(2)
        shot("reader-before-unfold"); screensNote("before"); tree("reader-before-unfold", maxLines: 400)
        note("unfold", unfold())
        shot("reader-unfolded"); screensNote("unfolded"); host("shot reader-unfolded"); tree("reader-unfolded", maxLines: 400)
        note("reader-unfolded-state", readerState())
        XCUIDevice.shared.orientation = .landscapeLeft; sleep(3); shot("reader-unfolded-landscape"); screensNote("unfolded-landscape")
        XCUIDevice.shared.orientation = .portrait; sleep(3); shot("reader-unfolded-portrait-again")
        note("fold", fold())
        shot("reader-folded-again"); screensNote("folded"); host("shot reader-folded-again"); tree("reader-folded-again", maxLines: 400)
        back()
        tab("Gallery").tap(); sleep(2)
        if tapIf(app.buttons["gallery-today"].firstMatch) {
            sleep(3); app.swipeLeft(); sleep(2)
            shot("viewer-before-unfold")
            _ = unfold(); shot("viewer-unfolded"); host("shot viewer-unfolded"); screensNote("viewer-unfolded"); tree("viewer-unfolded", maxLines: 200)
            _ = fold(); shot("viewer-folded"); host("shot viewer-folded"); tree("viewer-folded", maxLines: 200)
            closeTop()
        }
    }

    /// Every screen on the inner display, upright and turned.
    func test6TourUnfolded() {
        launch()
        _ = unfold()
        screensNote("inner")
        shot("inner-start")
        tour("inner")
        XCUIDevice.shared.orientation = .landscapeLeft; sleep(3)
        screensNote("inner-landscape")
        tour("innerL")
        XCUIDevice.shared.orientation = .portrait
        // Turning while reading part-way down on the inner display
        if openFromLatest("Artificial Minds and the Law") {
            waitShown(); sleep(2); readerScroll(8); sleep(2)
            shot("inner-law-mid"); XCUIDevice.shared.orientation = .landscapeLeft; sleep(3); shot("inner-law-mid-landscape")
            XCUIDevice.shared.orientation = .portrait; sleep(3); shot("inner-law-mid-portrait-again")
            back()
        }
        _ = fold()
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

    /// Retest: the picture must not move when its note opens (C-12), measured by the picture's frame, upright and turned.
    func test7NoteDoesNotMove() {
        launch()
        for o in [UIDeviceOrientation.portrait, .landscapeLeft] {
            XCUIDevice.shared.orientation = o; sleep(2)
            tab("Gallery").tap(); sleep(2)
            guard tapIf(app.buttons["gallery-today"].firstMatch) else { continue }
            sleep(3)
            for k in 0..<3 {
                let pic = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'viewer-picture-'")).firstMatch
                let before = pic.exists ? pic.frame : .zero
                shot("note-o\(o.rawValue)-p\(k)-closed")
                tapIf(any("viewer-about"), wait: 2); sleep(2)
                let after = pic.exists ? pic.frame : .zero
                shot("note-o\(o.rawValue)-p\(k)-open")
                note("note-o\(o.rawValue)-p\(k)", "picture \(pic.exists ? pic.identifier : "?")\nclosed \(before)\nopen   \(after)\nnote: \(any("viewer-note").exists ? any("viewer-note").frame.debugDescription : "-")")
                tapIf(any("viewer-about"), wait: 2); sleep(1)
                app.swipeLeft(); sleep(2)
            }
            closeTop()
        }
        XCUIDevice.shared.orientation = .portrait
    }

    /// Retest: every means to reach the inner display. The Simulator app's menus first (osascript), then simctl.
    func test8FoldAgain() {
        launch()
        guard openFromLatest("Aldous") else { return XCTFail("no essay 6a") }
        waitShown(); sleep(2); readerScroll(5); sleep(2)
        shot("fold-before"); screensNote("fold-before")
        host("enumerate")
        host("menus")
        note("fold-menu", host("fold-try unfold"))
        sleep(5); shot("fold-after-menu"); screensNote("fold-after-menu"); host("shot fold-after-menu")
        // The inner display powered on beside the cover (round 1: SpringBoard crashed). Last, as it may end the test.
        note("inner-on", host("screen primary-1 on"))
        sleep(8); shot("fold-inner-on"); screensNote("fold-inner-on"); host("shot fold-inner-on")
        note("cover-off", host("screen primary off"))
        sleep(8); shot("fold-cover-off"); screensNote("fold-cover-off"); host("shot fold-cover-off")
        note("state", "app \(app.state.rawValue)")
        tree("fold-cover-off", maxLines: 200)
        note("cover-on", host("screen primary on"))
        sleep(8); shot("fold-cover-on"); screensNote("fold-cover-on"); host("shot fold-cover-on")
    }
}
