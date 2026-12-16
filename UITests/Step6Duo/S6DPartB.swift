import XCTest

/// Step 6 duo, part B: yesterday's defects F1 to F22 and the Duo's POLISH rows, rechecked on the Duo's cover display.
/// Tests named Owner run with no test argument at all (animations on), as the owner will meet the app.
final class S6DPartB: S6DBase {

    // F22: a Home band opened 30 times with animations on; the screen recorded, every frame's brightness printed.
    func testB01BandsOwner() {
        launch([], waitHome: true)
        sleep(6)
        shot("home-start")
        shotInner("home-start")
        let intro = app.buttons["intro-close"].firstMatch
        if intro.exists { intro.tap(); sleep(1); shot("intro-closed") }
        host("rec-start F22nowin")
        var opened = 0, black = 0
        for i in 0..<30 {
            let n = (i % 10) + 1
            guard bringBand(n) else { say("F22 band \(n) not reachable"); shot("band-\(n)-missing"); continue }
            host("mark open\(i + 1)-band\(n)")
            let t0 = Date()
            band(n).tap()
            for dt in [0.25, 0.6, 1.0, 1.6] {
                while Date().timeIntervalSince(t0) < dt { usleep(20_000) }
                let s = shot(String(format: "F22-open%02d-band%02d-%.2fs", i + 1, n, dt))
                if isMostlyDark(s) { black += 1; say(String(format: "F22 DARK open %d band %d at %.2f s", i + 1, n, dt)) }
            }
            opened += 1
            let read = app.buttons["Read"].firstMatch
            say("F22 open \(i + 1) band \(n): Read \(read.exists), Close \(app.buttons["Close"].firstMatch.exists)")
            closeCard()
            if i % 10 == 9 { shot(String(format: "F22-after-%02d", i + 1)) }
        }
        host("rec-stop")
        say("F22 summary opened \(opened) of 30, dark pictures \(black)")
    }

    /// A screenshot counted as dark when most of a coarse grid of its pixels is near black.
    func isMostlyDark(_ s: XCUIScreenshot) -> Bool {
        guard let cg = s.image.cgImage, let data = cg.dataProvider?.data, let p = CFDataGetBytePtr(data) else { return false }
        let w = cg.width, h = cg.height, bpr = cg.bytesPerRow, bpp = cg.bitsPerPixel / 8
        var dark = 0, n = 0
        var y = h / 10
        while y < h - h / 20 {
            var x = 0
            while x < w { let o = y * bpr + x * bpp; if Int(p[o]) + Int(p[o + 1]) + Int(p[o + 2]) < 90 { dark += 1 }; n += 1; x += 24 }
            y += 24
        }
        return n > 0 && Double(dark) / Double(n) > 0.6
    }

    // F1 and F15 as the owner sees them: a search result opened from three tabs, the screen recorded and photographed.
    func testB02SearchOwner() {
        launch([], waitHome: true)
        sleep(5)
        host("rec-start F1owner")
        for (k, item) in [("Home", "toddler"), ("Gallery", "personhood"), ("Latest", "slow outer loop")].enumerated() {
            goTab(item.0); sleep(2)
            let n = searchFor(item.1)
            say("F1 owner \(item.0) '\(item.1)': \(n) results")
            shot("F1-owner-\(k)-results")
            let r = firstResult()
            guard r.exists else { continue }
            say("F1 owner first result: \(r.label.prefix(160))")
            host("mark tap\(k)-\(item.0)")
            let t0 = Date()
            r.tap()
            burst("F1-owner-\(k)-\(item.0)", from: t0, seconds: 1.8, every: 0.12)
            sleep(3)
            shot("F1-owner-\(k)-landed-5s")
            whereAmI("F1 owner \(k)")
            back(); sleep(1)
            shot("F1-owner-\(k)-after-back")
            clearSearchAndClose()
            leaveToTabs()
        }
        host("rec-stop")
    }

    // F1, F14, F15 with the trace: where the landing is, that it is marked, how long the white page lasts.
    func testB03SearchTrace() {
        launch(["-uiTesting", "-uiTestingForgetPlace"])
        for (k, q) in ["toddler", "slow outer loop", "personhood", "45 million words"].enumerated() {
            let n = searchFor(q)
            say("F1 trace '\(q)': \(n) results; first: \(firstResult().exists ? firstResult().label.prefix(160) : "-")")
            if k == 0 { shot("search-\(k)-results") }
            guard firstResult().exists else { continue }
            let t0 = Date()
            firstResult().tap()
            burst("F1-trace-\(k)", from: t0, seconds: 1.0, every: 0.15)
            let shown = waitShown(30)
            say(String(format: "F1 trace '%@' shown after %.2f s", q, shown))
            sleep(3)
            shot("F15-landed-\(k)-after-shown")
            say("F1 trace '\(q)' reader-trace: \(trace("reader-trace", chars: 600))")
            sleep(5)
            shot("F15-landed-\(k)-8s")
            back(); sleep(1)
            shot("search-\(k)-after-back")
            clearSearchAndClose()
            leaveToTabs()
        }
    }

    // F2: a slow page is shown when it arrives, without a tap; Try again loads again and shows that load.
    func testB04SlowPage() {
        launch(["-uiTesting", "-uiTestingForgetPlace", "-uiTestingNetSlow"])
        sleep(3)
        shot("slow-home")
        guard openFromLatest("How Attention Works") else { return }
        let t0 = Date()
        var tried = false
        for m in [3.0, 10, 20, 30, 40, 50, 60, 75] {
            while Date().timeIntervalSince(t0) < m { usleep(200_000) }
            shot(String(format: "F2-slow-%02.0fs", m))
            say(String(format: "F2 at %.0f s: try again %@, state %@", m, app.buttons["Try again"].exists ? "shown" : "no", trace("reader-trace", chars: 160)))
            if !tried && app.buttons["Try again"].exists && m >= 20 {
                // Yesterday's failure: if the reader gave up, Try again must start a real load and show it.
                tried = true; app.buttons["Try again"].tap(); say("F2 tapped Try again at \(m) s")
            }
        }
        whereAmI("F2 end")
        back()
        // A second page, then Try again on purpose if the failure line comes.
        guard openFromLatest("A Likely Story") else { return }
        let t1 = Date()
        let tryAgain = app.buttons["Try again"].firstMatch
        if tryAgain.waitForExistence(timeout: 30) {
            shot("F2-second-failed"); say(String(format: "F2 second: failure line at %.1f s", Date().timeIntervalSince(t1)))
            tryAgain.tap()
            let t2 = Date()
            for m in [1.0, 5, 15, 30, 45, 60] {
                while Date().timeIntervalSince(t2) < m { usleep(200_000) }
                shot(String(format: "F2-tryagain-%02.0fs", m))
                say(String(format: "F2 try again +%.0f s: %@", m, trace("reader-trace", chars: 160)))
            }
        } else {
            sleep(25); shot("F2-second-60s"); say("F2 second page: no failure line within 30 s; \(trace("reader-trace", chars: 200))")
        }
    }

    // F3: the offline line on every tab, by the switch and by a real cut of the site from the Mac; and back online.
    func testB05Offline() {
        launch(["-uiTesting", "-uiTestingForgetPlace", "-uiTestingOffline"])
        for t in ["Home", "Latest", "Gallery", "Experiments"] {
            goTab(t); sleep(2)
            let line = text("No connection")
            say("F3 switch \(t): line \(line.exists) \(line.exists ? "\(line.frame)" : "")")
            shot("F3-switch-\(t)")
        }
        app.terminate()
        host("net-off")
        launch(["-uiTesting", "-uiTestingFreshFolder"])
        sleep(8)
        for t in ["Home", "Latest", "Gallery", "Experiments"] {
            goTab(t); sleep(3)
            let line = text("No connection")
            say("F3 cut \(t): line \(line.exists) \(line.exists ? "\(line.frame)" : "")")
            shot("F3-cut-\(t)")
        }
        if openFromLatest("Who Killed Aldous Finch") { waitShown(20); sleep(2); shot("F3-cut-essay"); back() }
        goTab("Home"); sleep(2); shot("F3-cut-home-after-essay")
        say("F3 cut home after essay: line \(text("No connection").exists)")
        host("net-on")
        for s in [10, 30] {
            sleep(UInt32(s == 10 ? 10 : 20))
            goTab("Latest"); sleep(1); goTab("Home"); sleep(1)
            say("F3 back online +\(s) s: line \(text("No connection").exists)")
            shot("F3-online-\(s)s")
        }
    }

    // F20: the first-launch screen with no network; Try again shows a spinner while it tries. Then online.
    func testB06FirstLaunch() {
        launch(["-uiTesting", "-uiTestingFirstLaunch", "-uiTestingOffline"], waitHome: false)
        sleep(6)
        shot("F20-first-offline")
        whereAmI("F20 offline")
        let ta = app.buttons["Try again"].firstMatch
        if ta.waitForExistence(timeout: 10) {
            let t0 = Date()
            ta.tap()
            var seen = -1.0
            while Date().timeIntervalSince(t0) < 3 {
                if seen < 0 && (any("first-visit-trying").exists || app.activityIndicators.firstMatch.exists) { seen = Date().timeIntervalSince(t0) }
                usleep(100_000)
            }
            burst("F20-after-tap", from: t0, seconds: 4, every: 0.4)
            say(String(format: "F20 spinner or trying seen at %.2f s (-1 none)", seen))
            sleep(5); shot("F20-after-tap-10s")
        } else { say("F20 no Try again") }
        app.terminate()
        launch(["-uiTesting", "-uiTestingFirstLaunch"], waitHome: false)
        let t1 = Date()
        let home = app.tabBars.buttons["Home"].firstMatch
        var marks = [1.0, 3, 6, 10, 20]
        while Date().timeIntervalSince(t1) < 30 {
            let t = Date().timeIntervalSince(t1)
            if let m = marks.first, t >= m { marks.removeFirst(); shot(String(format: "F20-first-online-%02.0fs", m)) }
            if home.exists && marks.isEmpty { break }
            usleep(200_000)
        }
        whereAmI("F20 online")
        if app.buttons["Try again"].exists {
            app.buttons["Try again"].tap(); sleep(1); shot("F20-online-tryagain-1s"); sleep(10); shot("F20-online-tryagain-11s"); whereAmI("F20 online after try again")
        }
    }

    // F18: after a quit the app returns to what was open; a quit on a tab returns there; a link never brings an old
    // screen back a second time. As the owner: no test argument.
    func testB07ReturnOwner() {
        func quitAndOpen(_ label: String) {
            XCUIDevice.shared.press(.home); sleep(2)
            app.terminate(); sleep(1)
            app.launchArguments = []
            app.launch()
            for s in [1, 3, 6] { sleep(UInt32(s == 1 ? 1 : (s == 3 ? 2 : 3))); shot("\(label)-relaunch-\(s)s") }
            whereAmI(label)
        }
        launch([], waitHome: true)
        sleep(4)
        if app.buttons["intro-close"].exists { app.buttons["intro-close"].tap(); sleep(1) }
        // 1. An essay, read down.
        if openFromLatest("Who Killed Aldous Finch") {
            sleep(5); readerScroll(8); sleep(2); shot("F18-essay-before-quit")
            quitAndOpen("F18-essay")
        }
        leaveToTabs()
        // 2. An experiment.
        goTab("Experiments"); sleep(2)
        if tapIf(btn("The Grammar Trap")) { sleep(6); shot("F18-experiment-before-quit"); quitAndOpen("F18-experiment") }
        leaveToTabs()
        // 3. A picture in the viewer.
        if openPicture(5) { sleep(3); app.swipeLeft(); sleep(2); shot("F18-viewer-before-quit"); viewerState("F18 viewer before"); quitAndOpen("F18-viewer"); viewerState("F18 viewer after") }
        leaveToTabs()
        // 4. The Latest list scrolled.
        goTab("Latest"); sleep(1); app.swipeUp(velocity: .slow); app.swipeUp(velocity: .slow); sleep(1); shot("F18-latest-before-quit")
        quitAndOpen("F18-latest")
        // 5. An essay open, then the app opened at a picture's address, then a plain launch.
        leaveToTabs()
        if openFromLatest("A Likely Story") {
            sleep(5); readerScroll(3)
            XCUIDevice.shared.press(.home); sleep(2); app.terminate(); sleep(1)
            app.open(URL(string: "https://artificial-minds.org/stillpoint/collection.html#nearer-now")!)
            sleep(6); shot("F18-link-opened"); whereAmI("F18 link")
            quitAndOpen("F18-after-link")
        }
    }

    // F21: a tap on the widget shows its picture at once: the widget's own preview, and the widget's address handed to a
    // cold app with the network's pictures held back 20 s (the picture must come from the copy on the device).
    func testB08Widget() {
        launch(["-uiTesting", "-uiTestingWidgets"], waitHome: false)
        sleep(8)
        shot("F21-widget-preview")
        controls("F21-preview")
        app.terminate()
        launch(["-uiTesting", "-uiTestingForgetPlace", "-uiTestingPicturesSlow"])
        goTab("Gallery"); sleep(2)
        let today = app.buttons["gallery-today"].firstMatch
        say("F21 gallery-today: \(today.exists ? today.label : "-")")
        XCUIDevice.shared.press(.home); sleep(1); app.terminate(); sleep(1)
        let t0 = Date()
        app.open(URL(string: "https://artificial-minds.org/stillpoint/collection.html#nearer-now")!)
        burst("F21-cold-open", from: t0, seconds: 4, every: 0.5)
        sleep(4); shot("F21-cold-open-8s")
        shotInner("viewer-cold")
        viewerState("F21 cold")
        whereAmI("F21 cold")
        // Warm: the app in the background, the address again.
        XCUIDevice.shared.press(.home); sleep(2)
        let t1 = Date()
        app.open(URL(string: "https://artificial-minds.org/stillpoint/collection.html#they-found-the-light-themselves")!)
        burst("F21-warm-open", from: t1, seconds: 3, every: 0.5)
        viewerState("F21 warm")
        // The real home screen of the Duo: a long press, to see what the cover's springboard offers (no labels there).
        XCUIDevice.shared.press(.home); sleep(2)
        springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.55)).press(forDuration: 2.0); sleep(2)
        shot("F21-springboard-long-press")
        say("F21 springboard buttons: \(springboard.buttons.count) labels: \(springboard.buttons.allElementsBoundByIndex.prefix(12).map(\.label))")
        XCUIDevice.shared.press(.home); sleep(1)
    }
}
