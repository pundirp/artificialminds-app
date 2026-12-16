import XCTest

/// Step 6 ipads, Part B: yesterday's entries F1 to F22 and the iPad family's POLISH rows, with the rows' own steps.
final class S6IPartBTests: S6IJourneys {

    // MARK: F22 and R2-B-04, as the owner sees it: a freshly erased simulator, no argument, animations on.

    /// Thirty and more Home band openings, recorded on screen; every opening also gets a quick look at 0.6 s.
    func testF22BandsOwner() {
        launch(mode: .owner, waitHome: false)
        _ = tab("Home").waitForExistence(timeout: 40)
        sleep(2)
        shot("owner-first-screen")
        dismissIntro()
        recStart("bands", opts: "prefix=band\nmaxmarks=6\noffsets=0.3,0.8")
        var opened = 0
        var dark = 0
        for round in 0..<4 {
            let order = round % 2 == 0 ? Array(1...10) : Array((1...10).reversed())
            for n in order {
                if opened >= 34 { break }
                guard reachBand(n) else { continue }
                opened += 1
                mark("band\(opened)-n\(n)")
                band(n).tap()
                usleep(600_000)
                let img = XCUIScreen.main.screenshot().image
                let st = lumaStats(img)
                if st.contains("DARK") { dark += 1; shot("band\(opened)-n\(n)-DARK-0.6s") }
                say("band opening \(opened) (band \(n), round \(round)): 0.6 s \(st)")
                if opened % 6 == 1 { sleep(1); shot("band\(opened)-n\(n)-1.6s", stats: true) }
                sleep(1)
            }
        }
        recStop("bands")
        say("F22 summary: \(opened) openings, \(dark) dark looks at 0.6 s")
        // R2-B-04: a tap on the open card's text above Read.
        if reachBand(3) {
            band(3).tap(); sleep(2)
            let line = app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'toddler' OR label CONTAINS 'Toddler'")).firstMatch
            shot("card3-open")
            if line.exists && line.isHittable { tapCenter(line); sleep(3); barState("card3-text-tapped"); shot("card3-text-tapped") }
        }
    }

    // MARK: F18: the return after a quit, as the owner (no argument), on the same simulator after F22.

    func testF18ReturnOwner() {
        launch(mode: .owner)
        sleep(2)
        shot("start")
        barState("start")
        // The previous test may have left an essay open, which the app brings back: note it and go back to the tabs.
        for _ in 0..<3 where has("Back") || any("viewer-close").exists { closeTop(); sleep(1) }
        // 1. An essay at its place.
        if openFromLatest("Who Killed Aldous Finch") {
            sleep(5)
            look("essay-opened-5s")
            for _ in 0..<4 { web.swipeUp(velocity: .default) }
            sleep(4)
            look("essay-before-quit")
            quitAsPerson()
            relaunchTimed("essay", mode: .owner)
            closeTop()
        }
        // 2. An experiment.
        if openExperiment("The Grammar Trap") {
            sleep(4)
            web.swipeUp(velocity: .default); sleep(1)
            look("experiment-before-quit")
            quitAsPerson()
            relaunchTimed("experiment", mode: .owner)
            closeTop()
        }
        // 3. The picture in the viewer, two pictures after today's.
        if openTodaysPicture() {
            sleep(2)
            app.swipeLeft(velocity: .default); sleep(2)
            app.swipeLeft(velocity: .default); sleep(2)
            pictureNote("before-quit")
            shot("viewer-before-quit")
            quitAsPerson()
            relaunchTimed("viewer", mode: .owner)
            pictureNote("after-relaunch")
            closeTop()
        }
        // 4. A tab at its place: the Gallery scrolled.
        goTab("Gallery"); sleep(1)
        for _ in 0..<5 { app.swipeUp(velocity: .default) }
        sleep(1)
        look("gallery-before-quit")
        quitAsPerson()
        relaunchTimed("gallery", mode: .owner)
        // 5. An address never brings an old screen back a second time: essay A open, quit, open B by its address.
        if openFromLatest("A Likely Story") {
            sleep(5)
            quitAsPerson()
            app.open(URL(string: "https://artificial-minds.org/artificial-mind-of-your-own/a-talking-machine-of-your-own.html#ch2")!)
            mark("address-cold")
            _ = burst("address-cold", seconds: 3, saveAt: [0.5, 2.9])
            sleep(5)
            look("address-landed-8s")
            back()
            look("address-after-back")
            quitAsPerson()
            relaunchTimed("after-address", mode: .owner)
        }
    }

    // MARK: F1, F14, F15, B-26, S4-ipads-02, B-24, A23: search landings, recorded on screen.

    func testF1SearchLandings() {
        launch(["-uiTestingForgetPlace"])
        sleep(3)
        recStart("search", opts: "prefix=land-\nmaxmarks=6\noffsets=1.0,2.5")
        // B-26: the focused empty field.
        if openSearch() { shot("search-focused-empty"); look("search-focused-empty-ocr"); closeSearch() }
        searchLanding("toddler", tag: "toddler")
        back()
        shot("after-back-search-kept")
        closeSearch()
        goTab("Latest"); sleep(1)
        searchLanding("one blunt fact and no idea", tag: "finch-phrase")
        back(); closeSearch()
        goTab("Gallery"); sleep(1)
        searchLanding("slow outer loop", tag: "fig9")
        back(); closeSearch()
        goTab("Home"); sleep(1)
        searchLanding("Rulings on copyright abroad", tag: "law-phrase")
        back(); closeSearch()
        recStop("search")
        // S4-ipads-02: one count while typing and after Return.
        if openSearch() {
            typeSearch("machine")
            sleep(2)
            say("machine typing count: \(countLabel())")
            shot("machine-typing")
            XCUIDevice.shared.orientation = .landscapeLeft; sleep(2)
            shot("machine-landscape-keyboard")
            searchField.typeText("\n"); sleep(2)
            say("machine after Return count: \(countLabel())")
            shot("machine-landscape-return")
            XCUIDevice.shared.orientation = .portrait; sleep(2)
            closeSearch()
        }
    }

    /// F1 once more with the trace alone (no -uiTesting, so Home moves as for the owner).
    func testF1SearchTrace() {
        launch(["-uiTestingForgetPlace"], mode: .trace)
        sleep(4)
        recStart("search-trace", opts: "prefix=land-\nmaxmarks=6\noffsets=1.0,2.5")
        searchLanding("toddler", tag: "toddler-trace")
        back(); closeSearch()
        goTab("Experiments"); sleep(1)
        searchLanding("four abilities that today", tag: "toddler-mid-trace")
        recStop("search-trace")
    }

    // MARK: F2: a slow page, shown when it arrives; Try again.

    func testF2Slow() {
        launch(["-uiTestingNetSlow", "-uiTestingForgetPlace"])
        goTab("Latest"); sleep(1)
        let row = button(containing: "How Attention Works")
        for _ in 0..<8 where !(row.exists && row.isHittable) { app.swipeUp(velocity: .slow) }
        guard row.exists else { say("no row for How Attention Works"); return }
        mark("slow-open")
        row.tap()
        let t0 = Date()
        // Phase 1: no tap at all. Brief 4.6: the page is ready after about 40 to 50 s.
        var shownAt = -1.0
        for t in [3.0, 8, 13, 18, 25, 35, 45, 55, 65] {
            let d = t - Date().timeIntervalSince(t0)
            if d > 0 { usleep(useconds_t(d * 1_000_000)) }
            let failed = app.staticTexts["This did not load."].firstMatch.exists
            let again = app.buttons["Try again"].firstMatch.exists
            let shown = traceShown.exists
            if shown && shownAt < 0 { shownAt = Date().timeIntervalSince(t0) }
            say(String(format: "slow no-tap t=%.0f (real %.1f) shown=%@ failed=%@ tryAgain=%@", t, Date().timeIntervalSince(t0), shown ? "yes" : "no", failed ? "yes" : "no", again ? "yes" : "no"))
            if [3.0, 18, 45, 65].contains(t) { look(String(format: "slow-notap-%.0fs", t)) } else { shot(String(format: "slow-notap-%.0fs", t)) }
        }
        say("slow page shown without a tap at \(shownAt) s")
        traceTail("slow-first", lines: 60)
        // Phase 2: Back, open it again, and this time tap Try again as soon as it shows.
        closeTop()
        goTab("Latest"); sleep(1)
        guard row.exists else { return }
        row.tap()
        let t1 = Date()
        let again = app.buttons["Try again"].firstMatch
        if again.waitForExistence(timeout: 40) {
            say(String(format: "second open: Try again at %.1f s", Date().timeIntervalSince(t1)))
            mark("slow-again")
            again.tap()
            let t2 = Date()
            _ = burst("slow-again", seconds: 1.5, saveAt: [0.1, 0.5, 1.4])
            for u in [10.0, 25, 40, 55, 70] {
                let dd = u - Date().timeIntervalSince(t2)
                if dd > 0 { usleep(useconds_t(dd * 1_000_000)) }
                say(String(format: "after Try again t=%.0f shown=%@ failed=%@", u, traceShown.exists ? "yes" : "no", app.staticTexts["This did not load."].firstMatch.exists ? "yes" : "no"))
                if u == 70 { look("slow-again-70s") } else { shot(String(format: "slow-again-%.0fs", u)) }
            }
        } else { say("second open: no Try again within 40 s, shown=\(traceShown.exists)"); look("slow-second-40s") }
        traceTail("slow-second", lines: 40)
    }

    /// NetFail: the failure, and what Try again shows while it tries.
    func testF2Fail() {
        launch(["-uiTestingNetFail", "-uiTestingForgetPlace"])
        guard openFromLatest("How Attention Works") else { return }
        sleep(6)
        look("fail-reader")
        let again = app.buttons["Try again"].firstMatch
        if again.waitForExistence(timeout: 20) {
            mark("fail-again")
            again.tap()
            _ = burst("fail-again", seconds: 3, saveAt: [0.1, 0.4, 1.0, 2.8])
            sleep(8)
            look("fail-again-11s")
        } else { say("no Try again in the reader") }
        traceTail("fail", lines: 14)
        closeTop()
        if openExperiment("The Mirror Search") {
            sleep(6); look("fail-experiment")
            closeTop()
        }
    }

    // MARK: F3: the "No connection" line with the switches and with a real cut from the host.

    func testF3Offline() {
        for sw in ["-uiTestingOffline", "-uiTestingSiteDown"] {
            launch([sw, "-uiTestingForgetPlace"])
            sleep(4)
            for t in ["Home", "Latest", "Gallery", "Experiments"] { goTab(t); sleep(1); look("\(sw)-\(t)") }
            if openFromLatest("Who Killed Aldous Finch") { sleep(5); shot("\(sw)-essay"); closeTop() }
            sleep(25)
            goTab("Home"); sleep(1); look("\(sw)-home-after-30s")
            app.terminate()
        }
    }

    func testF3RealCut() {
        launch(["-uiTestingForgetPlace"])
        sleep(5)
        look("online-home")
        cutNetwork()
        for (t, tabName) in [(5, "Home"), (12, "Latest"), (20, "Gallery"), (30, "Experiments"), (45, "Home")] {
            _ = t
            goTab(tabName); sleep(3); look("cut-\(tabName)-\(t)")
        }
        // Lost in the middle of an essay, of the gallery and of a search.
        if openFromLatest("Same Camera, New Lens") { sleep(5); look("cut-essay-not-kept"); closeTop() }
        if openTodaysPicture() { app.swipeLeft(); sleep(3); app.swipeLeft(); sleep(3); look("cut-viewer"); closeTop() }
        if openSearch() { typeSearch("lens"); look("cut-search"); closeSearch() }
        restoreNetwork()
        for t in [5, 20, 40] { sleep(t == 5 ? 5 : (t == 20 ? 15 : 20)); goTab("Home"); look("restored-home-\(t)s") }
        traceTail("net", "app-trace", lines: 24)
        // Is the network really back? A new launch now.
        app.terminate(); sleep(2)
        launch(["-uiTestingForgetPlace"])
        sleep(6)
        look("restored-relaunch-home")
        say("line after relaunch: \(has("No connection. What is kept still opens."))")
    }

    /// F3 with the cut made before the launch, then the connection back: does the line come, stay and go?
    func testF3LaunchCut() {
        cutNetwork()
        launch(["-uiTestingForgetPlace"])
        sleep(5)
        for t in ["Home", "Latest", "Gallery", "Experiments"] { goTab(t); sleep(2); look("launchcut-\(t)") }
        if openFromLatest("Who Killed Aldous Finch") { sleep(6); look("launchcut-essay"); closeTop() }
        goTab("Home"); sleep(20); look("launchcut-home-later")
        say("line during the cut: \(has("No connection. What is kept still opens."))")
        traceTail("launchcut", "app-trace", lines: 30)
        restoreNetwork()
        for t in [10, 30, 60] {
            sleep(t == 10 ? 10 : (t == 30 ? 20 : 30))
            goTab(t == 30 ? "Latest" : "Home"); sleep(1)
            say("line \(t) s after the restore: \(has("No connection. What is kept still opens."))")
            look("launchcut-restored-\(t)s")
        }
        traceTail("launchcut-restored", "app-trace", lines: 30)
    }

    // MARK: F20 and C-04: the first launch's Try again, with the switches, and with a real cut that is then restored.

    func testF20FirstLaunch() {
        // Control: the first launch with the site reachable (nothing cut, no switch).
        launch(["-uiTestingFirstLaunch", "-uiTestingFreshFolder"], waitHome: false)
        let homeCtl = tab("Home").waitForExistence(timeout: 45)
        say("control first launch, site reachable: Home within 45 s: \(homeCtl)")
        look("first-control")
        traceTail("first-control", "app-trace", lines: 30)
        say("app-trace-keys: \(traceText("app-trace-keys").prefix(600))")
        app.terminate()
        for sw in ["-uiTestingOffline", "-uiTestingSiteDown"] {
            launch(["-uiTestingFirstLaunch", "-uiTestingFreshFolder", sw], waitHome: false)
            sleep(6)
            look("first-\(sw)")
            let again = app.buttons["Try again"].firstMatch
            if again.waitForExistence(timeout: 10) {
                mark("first-again\(sw)")
                again.tap()
                let spin = any("first-visit-trying")
                say("spinner right after the tap: \(spin.exists)")
                _ = burst("first-again\(sw)", seconds: 3, saveAt: [0.1, 0.3, 0.8, 1.6, 2.9])
                say("spinner at 3 s: \(spin.exists)")
                sleep(6)
                look("first-again\(sw)-9s")
            } else { say("no Try again on the first screen") }
            app.terminate()
        }
        // A real cut: the first launch with the site blocked, Try again, then the site back and Try again.
        cutNetwork()
        launch(["-uiTestingFirstLaunch", "-uiTestingFreshFolder"], waitHome: false)
        sleep(8)
        look("first-cut")
        let again = app.buttons["Try again"].firstMatch
        if again.waitForExistence(timeout: 30) {
            again.tap()
            _ = burst("first-cut-again", seconds: 2, saveAt: [0.2, 1.0])
            sleep(10)
            look("first-cut-again-12s")
            restoreNetwork()
            sleep(5)
            let a2 = app.buttons["Try again"].firstMatch
            if a2.waitForExistence(timeout: 30) {
                mark("first-restored-again")
                a2.tap()
                _ = burst("first-restored-again", seconds: 3, saveAt: [0.2, 1.0, 2.9])
                let home = tab("Home").waitForExistence(timeout: 60)
                say("Home after the network came back and Try again: \(home)")
                look("first-restored-after")
                if !home {
                    // Is it the app or the network? A new first launch now that the site is back.
                    app.terminate(); sleep(2)
                    launch(["-uiTestingFirstLaunch", "-uiTestingFreshFolder"], waitHome: false)
                    let h2 = tab("Home").waitForExistence(timeout: 45)
                    say("relaunch after the restore: Home within 45 s: \(h2)")
                    look("first-restored-relaunch")
                }
            } else { say("no Try again after the cut") }
        } else {
            say("no Try again with the real cut")
            look("first-cut-30s")
        }
        restoreNetwork()
    }

    // MARK: F21: the widget's tap (the widget opens collection.html#<id>), cold and warm, pictures slow.

    func testF21WidgetTap() {
        launch(["-uiTestingPicturesSlow"])
        goTab("Gallery"); sleep(2)
        let t = any("gallery-today")
        let title = t.exists ? (t.label.components(separatedBy: ": ").dropFirst().joined(separator: ": ")) : ""
        let id = pictureID(title: title) ?? "nearer-now"
        say("today's picture '\(title)' id \(id)")
        app.terminate()
        sleep(2)
        let url = URL(string: "https://artificial-minds.org/stillpoint/collection.html#\(id)")!
        for (i, extra) in [["-uiTestingPicturesSlow"], []].enumerated() {
            app.launchArguments = ["-uiTesting", "-introDismissed", "YES"] + extra
            mark("widget-cold\(i)")
            app.open(url)
            _ = burst("widget-cold\(i)", seconds: 3, saveAt: [0.2, 0.5, 1.0, 2.0, 2.9])
            sleep(2)
            pictureNote("cold\(i)")
            look("widget-cold\(i)-5s")
            closeTop()
            XCUIDevice.shared.press(.home); sleep(3)
            mark("widget-warm\(i)")
            app.open(url)
            _ = burst("widget-warm\(i)", seconds: 2, saveAt: [0.2, 0.6, 1.9])
            pictureNote("warm\(i)")
            closeTop()
            app.terminate(); sleep(2)
        }
        // The app's own preview of the widget.
        launch(["-uiTestingWidgets"], waitHome: false)
        sleep(5)
        look("widget-preview")
        let b = any("widget-bundle-only")
        say("widget-bundle-only: \(b.exists ? b.label : "-")")
    }

    // MARK: F4, F5, R2-B-05, R2-B-02, R2-C-08, B-14: share, twice per kind, judged on the second.

    func testF4F5Share() {
        launch(["-uiTestingForgetPlace"])
        if openFromLatest("Your Order Is on the Truck") {
            waitShown()
            shot("reader-bar")
            shareTimed("reader-1", control: app.buttons["Share"].firstMatch)
            sleep(2)
            shareTimed("reader-2", control: app.buttons["Share"].firstMatch)
            closeTop()
        }
        if openExperiment("The Mirror Search") {
            sleep(5)
            shot("experiment-bar")
            shareTimed("experiment-1", control: app.buttons["Share"].firstMatch)
            sleep(2)
            shareTimed("experiment-2", control: app.buttons["Share"].firstMatch)
            closeTop()
        }
        if openTodaysPicture() {
            sleep(2)
            for i in 1...2 {
                let m = app.buttons["More"].firstMatch
                if m.exists { m.tap(); sleep(1); shot("viewer-more-\(i)") }
                shareTimed("viewer-\(i)", control: app.buttons["Share"].firstMatch)
                sleep(1)
            }
            closeTop()
        }
    }

    // MARK: F6, F7, S4-ipads-03, NEW-canon: the Canon's pop-up at four text sizes; Escape; the edge swipe; Back.

    func testF6F7Canon() {
        for (cat, tag) in [("", "default"), (xxxl, "xxxl"), (ax3, "ax3"), (ax5, "ax5")] {
            launch((cat.isEmpty ? [] : size(cat)) + ["-uiTestingForgetPlace"])
            guard openFromLatest("The AI-Future Canon") else { app.terminate(); continue }
            waitShown()
            if openBook("Exhalation") {
                shot("\(tag)-popup-open")
                scrollPopupToVerdicts()
                look("\(tag)-verdicts")
                if tag == "default" {
                    key(.escape)
                    say("after Escape: pop-up close=\(web.buttons["Close"].firstMatch.exists) reader back=\(has("Back"))")
                    shot("default-after-escape")
                    if web.buttons["Close"].firstMatch.exists {
                        // S4-ipads-03: the edge swipe with the pop-up open.
                        let w = app.windows.firstMatch.frame
                        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: 2, dy: w.midY))
                            .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: w.width * 0.7, dy: w.midY)), withVelocity: .fast, thenHoldForDuration: 0.1)
                        sleep(2)
                        say("after edge swipe: pop-up=\(web.buttons["Close"].firstMatch.exists) reader=\(has("Back"))")
                        shot("default-after-edge-swipe")
                    }
                } else {
                    let c = web.buttons["Close"].firstMatch
                    if c.exists { tapCenter(c); sleep(1); say("\(tag) Close: pop-up gone=\(!c.exists)") }
                }
            }
            app.terminate()
        }
    }

    // MARK: F8, F10, F11, F12: the figures and tops that broke at large text, on the iPads.

    func testFigures() {
        for (cat, tag) in [("", "default"), (xxxl, "xxxl")] {
            launch((cat.isEmpty ? [] : size(cat)) + ["-uiTestingForgetPlace"])
            if openFromLatest("A Talking Machine of Your Own") {
                waitShown()
                let r = pageText("Rosenblatt")
                if swipeTo(r, max: 40) { sleep(1); look("\(tag)-clip-sheet") } else { say("\(tag): Rosenblatt not reached"); shot("\(tag)-clip-miss") }
                closeTop()
            }
            if openFromLatest("How Attention Works") {
                waitShown()
                let g = pageText("as downloaded")
                if swipeTo(g, max: 40) { web.swipeUp(velocity: .slow); sleep(1); look("\(tag)-gpt2-figure") } else { say("\(tag): figure not reached"); shot("\(tag)-gpt2-miss") }
                closeTop()
            }
            if openFromLatest("Who Killed Aldous Finch") { waitShown(); look("\(tag)-finch-top"); closeTop() }
            if tag == "default", openExperiment("The Mirror Search") { sleep(4); look("default-mirror-top"); closeTop() }
            app.terminate()
        }
    }

    // MARK: F9: 2a keeps the reading place on a turn.

    func testF9Turn() {
        launch(["-uiTestingForgetPlace"])
        guard openFromLatest("Can Artificial Minds Feel") else { return }
        waitShown()
        tapContents()
        let c = app.buttons.matching(NSPredicate(format: "label BEGINSWITH '2'")).firstMatch
        if c.exists && c.isHittable { c.tap(); sleep(3) }
        if app.buttons["Contents"].exists && chapter("1.").isHittable { tapContents() }
        for _ in 0..<2 { web.swipeUp(velocity: .slow) }
        sleep(2)
        look("2a-before-turn")
        XCUIDevice.shared.orientation = .landscapeLeft; sleep(3)
        look("2a-landscape")
        XCUIDevice.shared.orientation = .portrait; sleep(3)
        look("2a-back-portrait")
    }

    // MARK: F16 (and brief 3.5): Contents at the accessibility sizes, as a sheet, no word broken.

    func testF16Contents() {
        for (cat, tag) in [(ax3, "ax3"), (ax5, "ax5")] {
            launch(size(cat) + ["-uiTestingForgetPlace"])
            for title in ["Your Order Is on the Truck", "Folding a Protein"] {
                guard openFromLatest(title) else { continue }
                waitShown()
                tapContents()
                look("\(tag)-\(title.prefix(12))-contents")
                XCUIDevice.shared.orientation = .landscapeLeft; sleep(2)
                shot("\(tag)-\(title.prefix(12))-contents-L")
                XCUIDevice.shared.orientation = .portrait; sleep(2)
                let rows = app.buttons.matching(NSPredicate(format: "label BEGINSWITH '3'")).firstMatch
                if rows.exists && rows.isHittable { rows.tap(); sleep(3); shot("\(tag)-\(title.prefix(12))-after-jump") }
                closeTop()
            }
            app.terminate()
        }
    }

    // MARK: F17: the viewer zooms (the picture itself, double tap, pinch at scale 6).

    func testF17Zoom() {
        launch(["-uiTestingForgetPlace"])
        guard openTodaysPicture() else { return }
        sleep(3)
        pictureNote("open")
        shot("zoom-0-open", stats: true)
        let p = shownPicture
        guard p.exists else { say("no picture element"); return }
        p.doubleTap(); sleep(2)
        shot("zoom-1-double-tap", stats: true)
        pictureNote("double-tap")
        p.doubleTap(); sleep(2)
        shot("zoom-2-double-tap-out", stats: true)
        p.pinch(withScale: 6, velocity: 4); sleep(2)
        shot("zoom-3-pinch-6", stats: true)
        p.pinch(withScale: 0.15, velocity: -4); sleep(2)
        shot("zoom-4-pinch-back", stats: true)
        // B-07: keys in the viewer.
        key(.rightArrow); sleep(1); pictureNote("right-arrow")
        key(.leftArrow); sleep(1); pictureNote("left-arrow")
    }

    // MARK: F19: Human or Machine?'s end link.

    func testF19EndLink() {
        launch(["-uiTestingForgetPlace"])
        guard openExperiment("Human or Machine") else { return }
        sleep(4)
        let link = pageLink("Back to the essay")
        guard swipeTo(link, max: 40) else { say("end link not reached"); shot("end-miss"); return }
        shot("end-link")
        let t0 = Date()
        mark("hm-end-link")
        tapCenter(link)
        let got = app.buttons["Back"].firstMatch.waitForExistence(timeout: 20)
        say(String(format: "end link: reader Back after %.1f s (%@)", Date().timeIntervalSince(t0), got ? "yes" : "no"))
        _ = burst("hm-end", seconds: 1, saveAt: [0.1])
        waitShown(20)
        look("hm-end-landed")
        traceTail("hm-end", lines: 8)
    }

    // MARK: B-19, R2-B-03, B-10: keys, the More menu, the sidebar in landscape.

    func testKeysAndBars() {
        launch(["-uiTestingForgetPlace"])
        sleep(2)
        keyChar("f", .command); sleep(2)
        say("Command-F on Home: search field \(searchField.exists)")
        shot("cmd-f-home")
        if searchField.exists { closeSearch() }
        XCUIDevice.shared.orientation = .landscapeLeft; sleep(2)
        look("home-landscape-sidebar")
        goTab("Experiments"); sleep(1); shot("experiments-landscape-sidebar")
        XCUIDevice.shared.orientation = .portrait; sleep(2)
        guard openFromLatest("Your Order Is on the Truck") else { return }
        waitShown()
        web.tap(); sleep(1)
        let probe = pageText("Context window")
        func pos(_ s: String) { say("key \(s): probe \(probe.exists ? "\(Int(probe.frame.minY))" : "none")") }
        pos("start")
        key(.space); pos("space")
        key(.space, .shift); pos("shift-space")
        key(.downArrow); key(.downArrow); pos("down x2")
        key(.pageDown); pos("page-down")
        key(.pageUp); pos("page-up")
        key(.end); pos("end")
        key(.home); pos("home")
        key(.downArrow, .command); pos("cmd-down")
        key(.upArrow, .command); pos("cmd-up")
        keyChar("[", .command); sleep(2)
        say("after Command-[: reader=\(has("Back")) tabs=\(tab("Home").exists)")
        shot("after-cmd-bracket")
        if !has("Back") { _ = openFromLatest("Your Order Is on the Truck"); waitShown() }
        let m = app.buttons["More"].firstMatch
        if m.exists && m.isHittable {
            m.tap(); sleep(1); shot("more-open")
            key(.escape); say("More after Escape: Larger shown=\(app.buttons["Larger"].exists)")
            key(.space); sleep(1); say("More after Space: Larger shown=\(app.buttons["Larger"].exists)")
            shot("more-after-space")
        }
        traceTail("keys", "reader-trace-keys", lines: 10)
        traceTail("keys", "app-trace-keys", lines: 10)
    }

    // MARK: yesterday's NOT TESTED rows: R2-a-07 (a link opens its target at the top), R2-a-11 (the law essay's end
    // link), C-07 (offline, a piece that is not kept), NEW-fig9 at the reader's largest size with AX5.

    func endLinks(_ contains: String) -> XCUIElement {
        for _ in 0..<40 {
            let l = pageLink(contains)
            if onScreen(l) { return l }
            web.swipeUp(velocity: .fast)
        }
        return pageLink(contains)
    }

    func testNotTestedRows() {
        launch(["-uiTestingForgetPlace"])
        // R2-a-07: Finch read to its middle first, then reached from the end of 6b.
        if openFromLatest("Who Killed Aldous Finch") {
            waitShown()
            for _ in 0..<8 { web.swipeUp(velocity: .fast) }
            sleep(2); shot("r2a07-finch-middle")
            closeTop()
        }
        if openFromLatest("How Attention Works") {
            waitShown()
            let l = endLinks("Aldous Finch")
            if onScreen(l) {
                shot("r2a07-6b-end-link")
                let t0 = Date()
                tapCenter(l)
                _ = traceShown.waitForExistence(timeout: 20)
                say(String(format: "R2-a-07 Finch from 6b's end: shown after %.1f s", Date().timeIntervalSince(t0)))
                sleep(2)
                look("r2a07-finch-landed")
                back()
            } else { say("R2-a-07: no Finch link at 6b's end"); shot("r2a07-no-link") }
            closeTop()
        }
        // R2-a-11: the law essay's end link to the Feel essay.
        if openFromLatest("Artificial Minds and the Law") {
            waitShown()
            let l = endLinks("Search Me")
            if onScreen(l) {
                shot("r2a11-law-end-link")
                let t0 = Date()
                mark("law-end-link")
                tapCenter(l)
                _ = burst("r2a11", seconds: 3, saveAt: [0.5, 1.5, 2.9])
                let ok = traceShown.waitForExistence(timeout: 25)
                say(String(format: "R2-a-11 law end link: shown=%@ after %.1f s", ok ? "yes" : "no", Date().timeIntervalSince(t0)))
                look("r2a11-feel-landed")
                back()
            } else { say("R2-a-11: no Search Me link at the law essay's end"); look("r2a11-no-link") }
            closeTop()
        }
        app.terminate()
        // C-07: offline from a fresh folder, every Latest row.
        launch(["-uiTestingOffline", "-uiTestingFreshFolder", "-uiTestingForgetPlace"])
        goTab("Latest"); sleep(2)
        look("c07-latest-offline")
        var opened = 0
        for _ in 0..<5 {
            let rows = app.buttons.allElementsBoundByIndex.filter { $0.exists && $0.isHittable && $0.frame.minY > 120 && $0.frame.height > 40 && !["Search", "Settings", "Home", "Latest", "Gallery", "Experiments"].contains($0.label) && !$0.label.isEmpty }
            for r in rows.prefix(4) {
                let lab = r.label
                r.tap(); sleep(4)
                opened += 1
                let alert = app.alerts.firstMatch
                say("c07 '\(lab.prefix(50))': alert=\(alert.exists ? alert.label : "-") reader=\(has("Back")) experiment=\(has("Close"))")
                if alert.exists { shot("c07-alert"); alert.buttons.firstMatch.tap(); sleep(1) } else { closeTop() }
            }
            app.swipeUp(velocity: .slow); sleep(1)
        }
        app.terminate()
        // NEW-fig9 at the reader's largest size with AX5.
        launch(size(ax5) + ["-uiTestingForgetPlace"])
        if openFromLatest("Who Learns Faster") {
            waitShown()
            readerMore("Larger", times: 20)
            let f9 = pageText("FIGURE 9")
            if swipeTo(f9, max: 60) { web.swipeUp(velocity: .slow); sleep(1); look("fig9-ax5-largest") } else { shot("fig9-ax5-not-reached") }
            readerMore("Smaller", times: 20)
        }
    }
}
