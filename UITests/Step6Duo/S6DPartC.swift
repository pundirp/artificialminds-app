import XCTest

/// Step 6 duo, part C: the whole app, every control, on the Duo's cover display.
final class S6DPartC: S6DBase {

    // Home: all ten cards opened and closed, every button in a card used once.
    func testC01HomeCards() {
        launch(["-uiTesting", "-uiTestingForgetPlace"])
        sleep(2)
        shot("home-top")
        shotInner("home-top")
        controls("home-top")
        for n in 1...10 {
            guard bringBand(n) else { say("C01 band \(n) not reachable"); continue }
            shot(String(format: "C01-band%02d-closed", n))
            band(n).tap(); sleep(2)
            shot(String(format: "C01-band%02d-open", n))
            controls(String(format: "C01-card%02d", n))
            // Read opens the piece; Back returns to the card.
            let read = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Read' OR label == 'Open the gallery'")).firstMatch
            if read.exists && read.isHittable {
                read.tap(); sleep(4)
                shot(String(format: "C01-card%02d-read", n))
                whereAmI("C01 card \(n) read")
                leaveToTabs(); sleep(1)
                shot(String(format: "C01-card%02d-after-back", n))
            } else { say("C01 card \(n): no Read") }
            // Also in this project (cards 2 and 6).
            let also = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Also in this project'")).firstMatch
            if also.exists && also.isHittable {
                say("C01 card \(n) also: \(also.label)")
                also.tap(); sleep(4); shot(String(format: "C01-card%02d-also", n)); whereAmI("C01 card \(n) also"); leaveToTabs()
            }
            if app.buttons["Close"].firstMatch.exists { closeCard() }
        }
        for _ in 0..<12 { app.swipeUp(velocity: .fast) }
        sleep(1); shot("home-end"); controls("home-end")
    }

    // Every essay: the top, three places in the middle, the end; Contents and a chapter jump; the end links listed.
    func testC02Essays() {
        launch(["-uiTesting", "-uiTestingForgetPlace"])
        for e in S6DBase.essays {
            guard openFromLatest(e.title) else { continue }
            let shown = waitShown(30)
            sleep(1)
            say(String(format: "C02 %@ shown %.1f s", e.id, shown))
            shot("C02-\(e.id)-top")
            for k in 1...3 { readerScroll(k == 1 ? 6 : 10, velocity: .fast); sleep(1); shot("C02-\(e.id)-middle-\(k)") }
            if tapIf(app.buttons["Contents"].firstMatch, wait: 3) {
                sleep(2); shot("C02-\(e.id)-contents")
                let rows = app.buttons.matching(NSPredicate(format: "label BEGINSWITH '2' OR label CONTAINS 'Chapter 2'"))
                if rows.firstMatch.exists { say("C02 \(e.id) chapter row: \(rows.firstMatch.label.prefix(80))"); rows.firstMatch.tap(); sleep(3); shot("C02-\(e.id)-chapter2") }
                else { controls("C02-\(e.id)-contents"); closeTop() }
            } else { say("C02 \(e.id): no Contents") }
            for _ in 0..<40 { app.webViews.firstMatch.swipeUp(velocity: .fast) }
            sleep(2); shot("C02-\(e.id)-end")
            let links = app.webViews.firstMatch.links.allElementsBoundByIndex.filter { $0.frame.minY > 0 && $0.frame.minY < winFrame.maxY }
            say("C02 \(e.id) end links: " + links.prefix(12).map { "\($0.label.prefix(50))@\(Int($0.frame.minY))" }.joined(separator: " ; "))
            back(); sleep(1)
        }
    }

    // The companion links between essays and experiments, both ways, and every end link of the 2a essay's experiments.
    func testC03Experiments() {
        launch(["-uiTesting", "-uiTestingForgetPlace"])
        for name in S6DBase.experiments {
            goTab("Experiments"); sleep(2)
            guard tapIf(btn(name)) else { say("C03 no \(name)"); continue }
            sleep(6)
            shot("C03-\(name.prefix(10))-top")
            let web = app.webViews.firstMatch
            var used = 0
            for round in 0..<12 {
                let ctrls = web.buttons.allElementsBoundByIndex.filter { $0.isHittable && $0.frame.minY > 40 && $0.frame.maxY < winFrame.maxY - 40 && !$0.label.contains("Back to the essay") && !$0.label.contains("From the essay") }
                for c in ctrls.prefix(4) { say("C03 \(name) tap '\(c.label.prefix(40))'"); c.tap(); used += 1; usleep(900_000) }
                for s in web.sliders.allElementsBoundByIndex where s.isHittable { s.adjust(toNormalizedSliderPosition: 0.8); used += 1; usleep(500_000) }
                shot("C03-\(name.prefix(10))-r\(round)")
                web.swipeUp(velocity: .slow); sleep(1)
                if webText("Back to the essay").exists && webText("Back to the essay").frame.maxY < winFrame.maxY { break }
            }
            say("C03 \(name): \(used) controls used")
            shot("C03-\(name.prefix(10))-end")
            closeTop()
        }
        // From the essay to its experiments and back.
        if openFromLatest("Can Artificial Minds Feel") {
            waitShown(); sleep(1)
            let l = webText("The Mirror Search")
            if scrollTo(l, steps: 80) { shot("C03-2a-link-to-mirror"); l.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap(); sleep(5); shot("C03-2a-opened-mirror"); whereAmI("C03 2a to mirror"); closeTop(); sleep(1); shot("C03-2a-after-close"); whereAmI("C03 back in 2a") }
            back()
        }
    }

    // Gallery: the grid, thirty pictures in the viewer with the first and the 99th, the "i", and Share.
    func testC04Gallery() {
        launch(["-uiTesting", "-uiTestingForgetPlace"])
        goTab("Gallery"); sleep(3); shot("C04-gallery-top"); controls("C04-gallery")
        guard openPicture(0) else { return }
        sleep(2)
        for i in 1...30 {
            viewerState("C04 picture \(i)")
            if i <= 3 || i % 5 == 0 { shot(String(format: "C04-viewer-%02d", i)) }
            app.swipeLeft(); usleep(1_200_000)
        }
        closeTop()
        goTab("Gallery"); for _ in 0..<40 { app.swipeUp(velocity: .fast) }
        sleep(2); shot("C04-gallery-end")
        let pics = app.scrollViews.firstMatch.buttons
        say("C04 grid buttons at the end: \(pics.count)")
        if pics.count > 0 {
            let last = pics.element(boundBy: pics.count - 1)
            if let f = try? last.snapshot().frame { tapAt(f.midX, f.midY); sleep(3); shot("C04-viewer-last"); viewerState("C04 last"); app.swipeLeft(); sleep(2); viewerState("C04 after last swipe"); closeTop() }
        }
    }

    // Latest: every row opens the right thing, and Back returns to the same place in the list.
    func testC05Latest() {
        launch(["-uiTesting", "-uiTestingForgetPlace"])
        goTab("Latest"); sleep(2)
        shot("C05-latest-top"); controls("C05-latest")
        var seen = Set<String>()
        for page in 0..<6 {
            let rows = app.buttons.allElementsBoundByIndex.filter { $0.isHittable && $0.frame.minY > 90 && $0.frame.maxY < winFrame.maxY - 90 && $0.frame.height > 40 && !["Search", "Settings", "Home", "Latest", "Gallery", "Experiments"].contains($0.label) }
            for r in rows where !seen.contains(r.label) {
                seen.insert(r.label)
                let before = r.frame
                say("C05 open '\(r.label.prefix(70))' at \(Int(before.minY))")
                r.tap(); sleep(4)
                shot("C05-open-\(seen.count)")
                whereAmI("C05 row \(seen.count)")
                leaveToTabs(); sleep(1)
                let again = app.buttons[r.label].firstMatch
                say("C05 back: same row at \(again.exists ? Int(again.frame.minY) : -1) (was \(Int(before.minY)))")
            }
            shot("C05-latest-page\(page)")
            app.swipeUp(velocity: .slow); sleep(1)
        }
        say("C05 rows opened: \(seen.count)")
    }

    // Search: ten words; three landings looked at.
    func testC06Search() {
        launch(["-uiTesting", "-uiTestingForgetPlace"])
        let words = ["toddler", "zzqxvw", "transfomer", "人工知能", "11.7 trillion", "Aldous", "LoRA", "lichen", "protein", "Exhalation"]
        for (k, w) in words.enumerated() {
            let n = searchFor(w)
            say("C06 '\(w)': \(n) result rows; first: \(firstResult().exists ? firstResult().label.prefix(120) : "-")")
            shot("C06-\(k)-results")
            if [0, 4, 7].contains(k), firstResult().exists {
                firstResult().tap(); waitShown(30); sleep(3); shot("C06-\(k)-landed"); say("C06 landed: \(trace("reader-trace", chars: 300))"); back()
            }
        }
        clearSearchAndClose()
    }

    // Settings: every row, both states, Keep and Remove with the numbers; the privacy policy; Send a message opens nothing.
    func testC07Settings() {
        launch(["-uiTesting", "-uiTestingFreshFolder"])
        sleep(3)
        guard tapIf(app.buttons["Settings"].firstMatch) else { say("C07 no Settings"); return }
        sleep(2); shot("C07-settings"); controls("C07-settings")
        func numbers(_ l: String) { say("C07 \(l): kept-size=\(any("kept-size").exists ? any("kept-size").label : "-") carried=\(any("keep-carried").exists ? any("keep-carried").label : "-") rows=\(app.staticTexts.allElementsBoundByIndex.filter { $0.label.contains("MB") }.map(\.label))") }
        numbers("before")
        tapIf(app.buttons["Larger"].firstMatch); sleep(1); shot("C07-larger"); tapIf(app.buttons["Smaller"].firstMatch); sleep(1); tapIf(app.buttons["Smaller"].firstMatch); sleep(1); shot("C07-smaller"); tapIf(app.buttons["Larger"].firstMatch)
        let keeps = app.buttons.matching(NSPredicate(format: "label == 'Keep'"))
        say("C07 Keep buttons: \(keeps.count)")
        if keeps.count > 0 {
            keeps.element(boundBy: keeps.count - 1).tap()
            for s in [2, 10, 30, 60] { sleep(UInt32(s == 2 ? 2 : (s == 10 ? 8 : (s == 30 ? 20 : 30)))); numbers("keeping \(s) s"); if s == 10 { shot("C07-keeping") } }
            shot("C07-kept"); numbers("kept")
            let rm = app.buttons.matching(NSPredicate(format: "label == 'Remove'")).firstMatch
            if tapIf(rm) { sleep(2); let conf = app.buttons.matching(NSPredicate(format: "label == 'Remove'")); if conf.count > 1 { conf.element(boundBy: conf.count - 1).tap() }; sleep(3); shot("C07-removed"); numbers("removed") }
        }
        app.swipeUp(velocity: .slow); sleep(1); shot("C07-settings-down"); controls("C07-settings-down")
        if tapIf(btn("Privacy policy")) { sleep(4); shot("C07-privacy"); let sec = webText("The app for iPhone and iPad"); say("C07 privacy section: \(scrollTo(sec, steps: 40))"); shot("C07-privacy-app-section"); back(); sleep(1) }
        if tapIf(btn("About")) { sleep(4); shot("C07-about"); back(); sleep(1) }
        if tapIf(btn("Send a message")) { sleep(3); shot("C07-send-message"); say("C07 send a message: app state \(app.state.rawValue), settings-trace \(trace("settings-trace", chars: 200))"); leaveToTabs() }
        shot("C07-end"); whereAmI("C07 end")
    }

    // The reader's own text size, smallest to largest, on three essays and one experiment.
    func testC08ReaderTextSize() {
        launch(["-uiTesting", "-uiTestingForgetPlace"])
        for t in ["Who Learns Faster", "A Likely Story", "Who Killed Aldous Finch"] {
            guard openFromLatest(t) else { continue }
            waitShown(); sleep(1); readerScroll(4); sleep(1)
            sizeSteps("C08-\(t.prefix(10))")
            back()
        }
        goTab("Experiments"); sleep(2)
        if tapIf(btn("The Grammar Trap")) { sleep(5); sizeSteps("C08-grammar"); closeTop() }
    }

    func sizeSteps(_ tag: String) {
        let more = app.buttons["More"].firstMatch
        for (dir, n) in [("Smaller", 6), ("Larger", 12)] {
            for i in 0..<n {
                guard tapIf(more, wait: 3) else { say("\(tag) no More"); return }
                usleep(600_000)
                let b = app.buttons[dir].firstMatch
                if b.exists && b.isEnabled { b.tap() } else { say("\(tag) \(dir) stops after \(i)"); tapAway(); break }
                usleep(800_000)
            }
            shot("\(tag)-\(dir == "Smaller" ? "smallest" : "largest")")
        }
        for _ in 0..<6 { if tapIf(more, wait: 2) { usleep(500_000); if app.buttons["Smaller"].exists { app.buttons["Smaller"].tap() } else { tapAway() } } }
    }

    // Back by the edge swipe from an essay and from a chapter jump; and the cover turned (it does not turn).
    func testC09BackAndTurn() {
        launch(["-uiTesting", "-uiTestingForgetPlace"])
        if openFromLatest("A Talking Machine of Your Own") {
            waitShown(); sleep(1); readerScroll(5); shot("C09-before-edge"); edgeSwipe(); sleep(1); shot("C09-after-edge"); whereAmI("C09 edge")
        }
        leaveToTabs()
        XCUIDevice.shared.orientation = .landscapeLeft; sleep(2); shot("C09-turned-left"); say("C09 turned: window \(winFrame)")
        host("enumerate")
        XCUIDevice.shared.orientation = .portrait; sleep(2); shot("C09-portrait")
    }
}
