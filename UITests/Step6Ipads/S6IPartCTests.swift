import XCTest

/// Step 6 ipads, Part C: the whole app, every control.
final class S6IPartCTests: S6IJourneys {

    let essaysA = ["Can Artificial Minds Feel", "Artificial Minds and the Law", "Who Learns Faster", "A Likely Story", "A Talking Machine of Your Own"]
    let essaysB = ["Who Killed Aldous Finch", "How Attention Works", "The AI-Future Canon", "Your Order Is on the Truck", "Folding a Protein", "Same Camera, New Lens"]

    // MARK: Home: all ten cards opened, their Read, and closed again.

    func testC1HomeCards() {
        launch(["-uiTestingForgetPlace"])
        sleep(2)
        look("home-top")
        for n in 1...10 {
            guard reachBand(n) else { continue }
            band(n).tap(); sleep(2)
            shot("card\(n)-open")
            let read = app.buttons.matching(NSPredicate(format: "label == 'Read' OR label == 'Open the gallery'")).allElementsBoundByIndex.first { $0.isHittable }
            guard let r = read else { say("card \(n): no Read button on screen"); continue }
            let lab = r.label
            r.tap(); sleep(4)
            if lab == "Open the gallery" {
                say("card \(n): Open the gallery -> tab Gallery selected=\(tab("Gallery").isSelected)")
                shot("card\(n)-opened")
                goTab("Home"); sleep(1)
            } else {
                waitShown(30)
                look("card\(n)-opened")
                closeTop()
            }
            if n == 2 {
                if reachBand(2) {
                    let also = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Also in this project'")).firstMatch
                    for _ in 0..<3 where !(also.exists && also.isHittable) { app.swipeUp(velocity: .slow) }
                    if also.exists && also.isHittable { say("card 2 also: '\(also.label)'"); also.tap(); waitShown(30); look("card2-also-opened"); closeTop() } else { say("card 2: no Also in this project") }
                }
            }
            if reachBand(n) { band(n).tap(); sleep(1); shot("card\(n)-closed") }
        }
        XCUIDevice.shared.orientation = .landscapeLeft; sleep(2)
        if reachBand(4) { band(4).tap(); sleep(2) }
        shot("home-landscape-card4")
        XCUIDevice.shared.orientation = .portrait; sleep(2)
        shot("home-portrait-card4")
    }

    // MARK: every essay: the top, three places in the middle by Contents, the end, the end links.

    func essayWalk(_ title: String, tag: String) {
        guard openFromLatest(title) else { return }
        let t0 = Date()
        waitShown(40)
        say(String(format: "%@ shown after %.1f s", tag, Date().timeIntervalSince(t0)))
        shot("\(tag)-top")
        tapContents()
        let rows = app.buttons.matching(NSPredicate(format: "label MATCHES '^[0-9]+[.].*'"))
        let n = rows.count
        say("\(tag) contents rows: \(n): " + rows.allElementsBoundByIndex.prefix(18).map { $0.label.prefix(40) }.joined(separator: " | "))
        shot("\(tag)-contents")
        var first = true
        for frac in [0.25, 0.5, 0.8] where n > 0 {
            if !first { tapContents() }
            first = false
            let k = min(n - 1, Int(Double(n) * frac))
            let r = rows.element(boundBy: k)
            if r.exists && !r.isHittable { r.swipeUp() }
            if r.exists && r.isHittable {
                let lab = r.label
                r.tap(); sleep(3)
                say("\(tag) jumped to '\(lab.prefix(50))'")
                shot("\(tag)-ch\(k + 1)")
                if isPro == false, app.buttons.matching(NSPredicate(format: "label MATCHES '^[0-9]+[.].*'")).firstMatch.isHittable { tapContents() }
            }
        }
        if n > 0, rows.firstMatch.isHittable { tapContents() }
        for _ in 0..<25 { web.swipeUp(velocity: .fast) }
        sleep(2)
        look("\(tag)-end")
        let links = web.links.allElementsBoundByIndex.filter { $0.exists && $0.frame.height > 0 && $0.frame.minY > 60 && $0.frame.maxY < app.windows.firstMatch.frame.maxY - 20 }
        say("\(tag) links at the end: " + links.prefix(12).map { "'\($0.label.prefix(50))'" }.joined(separator: ", "))
        closeTop()
    }

    func testC2EssaysA() { launch(["-uiTestingForgetPlace"]); for (i, e) in essaysA.enumerated() { essayWalk(e, tag: "a\(i + 1)") } }
    func testC2EssaysB() { launch(["-uiTestingForgetPlace"]); for (i, e) in essaysB.enumerated() { essayWalk(e, tag: "b\(i + 1)") } }

    /// Every end link of the essays that have one: tapped, timed, and Back.
    func testC2EndLinks() {
        launch(["-uiTestingForgetPlace"])
        for (i, e) in (essaysA + essaysB).enumerated() {
            guard openFromLatest(e) else { continue }
            waitShown(40)
            for _ in 0..<30 { web.swipeUp(velocity: .fast) }
            sleep(2)
            let h = app.windows.firstMatch.frame.maxY
            let links = web.links.allElementsBoundByIndex.filter { $0.exists && $0.frame.height > 0 && $0.frame.minY > 80 && $0.frame.maxY < h - 20 && !$0.label.isEmpty }
            say("e\(i + 1) end links: " + links.prefix(10).map { "'\($0.label.prefix(50))'" }.joined(separator: ", "))
            if let l = links.last {
                let lab = l.label
                let t0 = Date()
                tapCenter(l)
                sleep(1)
                _ = traceShown.waitForExistence(timeout: 20)
                say(String(format: "e%d end link '%@' -> shown after %.1f s, Back=%d, viewer=%d", i + 1, String(lab.prefix(50)), Date().timeIntervalSince(t0), has("Back") ? 1 : 0, viewerUp ? 1 : 0))
                sleep(2)
                shot("e\(i + 1)-end-link-landed")
                if has("Back") { back(); shot("e\(i + 1)-end-link-back") }
            }
            closeTop()
            goTab("Latest")
        }
    }

    // MARK: every experiment, played to its end; the companion links both ways.

    func scrollDown(_ n: Int = 1) {
        let w = app.windows.firstMatch
        for _ in 0..<n {
            w.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.75)).press(forDuration: 0.05, thenDragTo: w.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.4)), withVelocity: .default, thenHoldForDuration: 0.2)
        }
        sleep(1)
    }

    func tapWebButton(_ label: String) -> Bool {
        let b = web.buttons.matching(NSPredicate(format: "label ==[c] %@", label)).firstMatch
        if b.exists { swipeTo(b, max: 12) }
        if b.exists && onScreen(b) { tapCenter(b); sleep(1); say("tapped '\(label)'"); return true }
        say("no button '\(label)' on screen")
        return false
    }

    func webButtonsNote(_ step: String) {
        let s = web.buttons.allElementsBoundByIndex.prefix(40).filter { $0.exists }.map { "'\($0.label.prefix(40))' \(Int($0.frame.minY))" }
        say("web buttons \(step): " + s.joined(separator: ", "))
    }

    func endOfExperiment(_ tag: String) {
        for _ in 0..<20 { web.swipeUp(velocity: .fast) }
        sleep(1)
        look("\(tag)-end")
        let endLink = pageLink("Back to the essay")
        if onScreen(endLink) {
            let t0 = Date()
            tapCenter(endLink)
            let got = app.buttons["Back"].firstMatch.waitForExistence(timeout: 20)
            say(String(format: "%@ end link: reader after %.1f s (%@)", tag, Date().timeIntervalSince(t0), got ? "yes" : "no"))
            sleep(3)
            look("\(tag)-end-link-landed")
            back()
            shot("\(tag)-after-back")
        } else { say("\(tag): no end link on screen") }
    }

    func testC3Experiments() {
        launch(["-uiTestingForgetPlace"])
        // The Mirror Search.
        if openExperiment("The Mirror Search") {
            sleep(4); look("mirror-open"); webButtonsNote("mirror")
            _ = tapWebButton("Begin")
            for i in 0..<12 {
                sleep(8)
                if i % 3 == 0 { shot("mirror-step-\(i)") }
                let next = web.buttons.allElementsBoundByIndex.first { b in b.exists && onScreen(b) && ["Next", "Continue", "Done", "Skip", "skip"].contains(where: { w in b.label.contains(w) }) }
                if let n = next { say("mirror tap '\(n.label)'"); tapCenter(n) }
                if web.textFields.firstMatch.exists && onScreen(web.textFields.firstMatch) { break }
            }
            let f = web.textFields.firstMatch
            if f.exists { swipeTo(f, max: 10); tapCenter(f); sleep(1); f.typeText("a pressure behind the eyes"); sleep(1); shot("mirror-typed"); _ = tapWebButton("File it"); sleep(2); look("mirror-filed") }
            endOfExperiment("mirror")
            closeTop()
        }
        // Human or Machine?: one answer per pair, then Reveal.
        if openExperiment("Human or Machine") {
            sleep(4); look("hm-open")
            var tapped = 0
            for _ in 0..<14 {
                let choices = web.buttons.matching(NSPredicate(format: "label ==[c] 'Human' OR label ==[c] 'Machine'")).allElementsBoundByIndex.filter { $0.exists && onScreen($0) }
                var lastY: CGFloat = -100
                for c in choices.sorted(by: { $0.frame.minY < $1.frame.minY }) where abs(c.frame.midY - lastY) > 20 {
                    tapCenter(c); tapped += 1; lastY = c.frame.midY; usleep(400_000)
                }
                let tally = web.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] 'of 10 chosen'")).firstMatch
                if tally.exists && tally.label.hasPrefix("10") { break }
                scrollDown()
            }
            say("hm taps: \(tapped)")
            shot("hm-answered")
            if !tapWebButton("Reveal") { _ = tapWebButton("Reveal anyway") }
            sleep(2); look("hm-revealed")
            endOfExperiment("hm")
            closeTop()
        }
        // The Grammar Trap: lift every red word, Put them back.
        if openExperiment("The Grammar Trap") {
            sleep(4); look("gt-open")
            let lift = web.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Lift the subject'"))
            for i in 0..<6 {
                guard lift.count > 0 else { break }
                let t = lift.element(boundBy: 0)
                swipeTo(t, max: 10)
                if onScreen(t) { tapCenter(t); sleep(2); say("gt lift \(i + 1): left \(lift.count)") } else { break }
            }
            look("gt-lifted")
            _ = tapWebButton("Put them back")
            sleep(1); shot("gt-put-back")
            endOfExperiment("gt")
            closeTop()
        }
        // The Stitched Movie.
        if openExperiment("The Stitched Movie") {
            sleep(4); look("sm-open"); webButtonsNote("sm")
            if tapWebButton("Start the flicker") { sleep(4); shot("sm-flicker") }
            if tapWebButton("Pause") { shot("sm-paused") }
            if tapWebButton("Swap with no blank") { sleep(3); shot("sm-swap") }
            webButtonsNote("sm-after")
            let rest = web.buttons.allElementsBoundByIndex.filter { $0.exists && !["Start the flicker", "Pause", "Swap with no blank", "Share", "Close"].contains($0.label) && !$0.label.isEmpty }
            for b in rest.prefix(6) { swipeTo(b, max: 15); if onScreen(b) { let l = b.label; tapCenter(b); sleep(2); shot("sm-button-\(l.prefix(16))") } }
            endOfExperiment("sm")
            closeTop()
        }
        // Where the Light Begins: drag the red line and the marker.
        if openExperiment("Where the Light Begins") {
            sleep(4); look("wl-open")
            let adult = pageText("Adult"), fish = pageText("Fish"), dog = pageText("Dog"), marker = pageText("Artificial minds")
            swipeTo(fish, max: 10)
            say("wl frames: adult \(adult.frame) fish \(fish.frame) marker \(marker.frame)")
            tree("wl-column", web, maxLines: 120)
            let base = app.coordinate(withNormalizedOffset: .zero)
            if adult.exists && fish.exists {
                let x = adult.frame.midX + 120
                base.withOffset(CGVector(dx: x, dy: adult.frame.maxY + 8)).press(forDuration: 0.4, thenDragTo: base.withOffset(CGVector(dx: x, dy: fish.frame.maxY + 8)), withVelocity: .slow, thenHoldForDuration: 0.3)
                sleep(2); look("wl-line-dragged")
            }
            if marker.exists && dog.exists {
                base.withOffset(CGVector(dx: marker.frame.midX, dy: marker.frame.midY)).press(forDuration: 0.4, thenDragTo: base.withOffset(CGVector(dx: marker.frame.midX, dy: dog.frame.midY)), withVelocity: .slow, thenHoldForDuration: 0.3)
                sleep(2); look("wl-marker-dragged")
            }
            endOfExperiment("wl")
            closeTop()
        }
        // The companion links: an experiment's "From the essay", and the essay's experiments section to an experiment.
        goTab("Experiments"); sleep(1)
        let from = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'From the essay'")).firstMatch
        if from.exists && from.isHittable { from.tap(); waitShown(30); look("experiments-tab-from-the-essay"); closeTop() }
        if openExperiment("The Stitched Movie") {
            sleep(3)
            let top = pageLink("Search Me")
            if onScreen(top) { tapCenter(top); waitShown(30); look("sm-companion-essay"); back(); shot("sm-companion-back") } else { say("sm: no companion link at the top") }
            closeTop()
        }
        if openFromLatest("Can Artificial Minds Feel") {
            waitShown()
            let l = pageLink("The Grammar Trap")
            if swipeTo(l, max: 40) {
                tapCenter(l); sleep(5); look("2a-to-grammar-trap"); barState("2a-to-grammar-trap")
                closeTop(); shot("2a-after-experiment-closed")
            } else { say("2a: no link to The Grammar Trap reached") }
        }
    }

    // MARK: the gallery and the viewer: thirty pictures, the first and the 99th, the "i", zoom, share.

    func testC4Gallery() {
        launch(["-uiTestingForgetPlace"])
        goTab("Gallery"); sleep(2)
        look("gallery-top")
        for i in 1...3 { app.swipeUp(velocity: .default); sleep(1); if i == 2 { shot("gallery-scrolled") } }
        for _ in 0..<6 { app.swipeDown(velocity: .fast) }
        guard openTodaysPicture() else { return }
        sleep(2)
        var ids: [String] = []
        for i in 0..<30 {
            let p = shownPicture
            ids.append(p.exists ? p.identifier.replacingOccurrences(of: "viewer-picture-", with: "") : "?")
            if i % 5 == 0 { shot("viewer-\(i)") }
            app.swipeLeft(velocity: .default); usleep(900_000)
        }
        say("thirty pictures: " + ids.joined(separator: " "))
        say("distinct: \(Set(ids).count)")
        pictureNote("after-30")
        let about = any("viewer-about")
        if about.exists { about.tap(); sleep(1); look("viewer-i-open"); about.tap(); sleep(1); shot("viewer-i-closed") }
        closeTop()
        // The first and the 99th: from the grid's first and last items.
        goTab("Gallery"); sleep(1)
        let cells = app.buttons.matching(NSPredicate(format: "identifier == '' AND label != ''"))
        say("gallery buttons: \(cells.count)")
        let firstPic = app.images.matching(NSPredicate(format: "label != ''")).firstMatch
        if firstPic.exists && firstPic.isHittable { firstPic.tap(); sleep(3); pictureNote("first-in-grid"); look("viewer-first-in-grid"); closeTop() }
        for _ in 0..<40 { app.swipeUp(velocity: .fast) }
        sleep(2)
        shot("gallery-bottom")
        let pics = app.images.matching(NSPredicate(format: "label != ''")).allElementsBoundByIndex.filter { $0.exists && $0.isHittable }
        if let last = pics.last { say("last grid item '\(last.label)'"); last.tap(); sleep(3); pictureNote("last-in-grid"); look("viewer-last-in-grid"); app.swipeLeft(); sleep(2); pictureNote("after-last-swipe"); closeTop() }
    }

    // MARK: Save to Photos: Allow on this fresh simulator; then Don't Allow after the next erase (testC4PhotosDeny).

    func photos(_ answer: String) {
        launch(["-uiTestingForgetPlace"])
        guard openTodaysPicture() else { return }
        sleep(2)
        let m = app.buttons["More"].firstMatch
        guard m.exists else { say("no More"); return }
        m.tap(); sleep(1)
        let save = app.buttons["Save to Photos"].firstMatch
        guard save.exists else { say("no Save to Photos"); return }
        save.tap(); sleep(2)
        let alert = springboard.alerts.firstMatch
        if alert.waitForExistence(timeout: 6) {
            say("system question: '\(alert.label)' buttons: " + alert.buttons.allElementsBoundByIndex.map { $0.label }.joined(separator: " | "))
            look("photos-question")
            let b = alert.buttons.matching(NSPredicate(format: "label CONTAINS %@", answer)).firstMatch
            if b.exists { b.tap() } else { alert.buttons.element(boundBy: answer == "Allow" ? 1 : 0).tap() }
        } else { say("no system question") }
        _ = burst("photos-after-\(answer)", seconds: 2, saveAt: [0.3, 1.0, 1.9])
        sleep(1)
        look("photos-after-\(answer)-3s")
        let inAlert = app.alerts.firstMatch
        if inAlert.exists { say("app alert: '\(inAlert.label)'"); inAlert.buttons.firstMatch.tap(); sleep(1) }
        // Saved again: the app's own question.
        if answer == "Allow" {
            m.tap(); sleep(1)
            if save.exists { save.tap(); sleep(2); look("photos-again"); if app.alerts.firstMatch.exists { app.alerts.firstMatch.buttons.matching(NSPredicate(format: "label == 'Cancel'")).firstMatch.tap() } }
        }
        app.swipeLeft(); sleep(2)
        m.tap(); sleep(1)
        let share = app.buttons["Share"].firstMatch
        if share.exists { share.tap(); sleep(3); look("viewer-share"); dismissPopover() }
        closeTop()
    }

    func testC4PhotosAllow() { photos("Allow") }
    func testC4PhotosDeny() { photos("Don") }

    // MARK: Latest and Experiments: every row opens its piece, Back returns to the same place in the list.

    func testC5Lists() {
        launch(["-uiTestingForgetPlace"])
        goTab("Latest"); sleep(2)
        look("latest-top")
        var seen = Set<String>()
        for page in 0..<6 {
            let rows = app.buttons.allElementsBoundByIndex.filter { $0.exists && $0.isHittable && $0.frame.minY > 120 && $0.frame.height > 40 && !["Search", "Settings", "Home", "Latest", "Gallery", "Experiments"].contains($0.label) && !$0.label.isEmpty }
            for r in rows where !seen.contains(r.label) {
                let lab = r.label
                seen.insert(lab)
                let y0 = r.frame.minY
                r.tap(); sleep(4)
                let what = has("Back") ? "reader" : (has("Close") ? "experiment" : (viewerUp ? "viewer" : "other"))
                say("latest row '\(lab.prefix(60))' -> \(what) | " + String(ocrText().prefix(200)))
                if seen.count % 4 == 1 { shot("latest-opened-\(seen.count)") }
                closeTop()
                let again = app.buttons.matching(NSPredicate(format: "label == %@", lab)).firstMatch
                say(String(format: "  back: row at %.0f (was %.0f)", again.exists ? again.frame.minY : -1, y0))
            }
            app.swipeUp(velocity: .slow); sleep(1)
            if page == 5 { shot("latest-bottom") }
        }
        say("latest rows opened: \(seen.count)")
        goTab("Experiments"); sleep(2)
        look("experiments-top")
        for title in ["The Mirror Search", "Human or Machine", "The Grammar Trap", "The Stitched Movie", "Where the Light Begins"] {
            if openExperiment(title) { sleep(3); say("experiments row '\(title)' -> close=\(has("Close")) | " + String(ocrText().prefix(160))); closeTop() }
        }
    }

    // MARK: search: ten words; three landings.

    func testC6Search() {
        launch(["-uiTestingForgetPlace"])
        let words = ["toddler", "qqzxv", "tranformer", "人工知能", "watermark", "0.0002", "Rosenblatt", "Exhalation", "LoRA",
                     String(repeating: "a long query about artificial minds and their feelings ", count: 6)]
        guard openSearch() else { return }
        for (i, w) in words.enumerated() {
            clearSearch()
            typeSearch(w)
            say("search \(i + 1) '\(w.prefix(40))' (\(w.count) chars): count '\(countLabel())' rows \(app.buttons.matching(identifier: "search-row").count) field \((searchField.value as? String)?.count ?? -1) chars")
            shot("search-\(i + 1)")
        }
        clearSearch()
        closeSearch()
        searchLanding("Rosenblatt", tag: "land-rosenblatt"); back(); closeSearch()
        searchLanding("0.0002", tag: "land-number"); back(); closeSearch()
        searchLanding("Exhalation", tag: "land-exhalation"); back(); closeSearch()
    }

    // MARK: Settings: every row, both states of every control, Keep and Remove with the figures.

    func testC7Settings() {
        launch(["-uiTestingForgetPlace", "-uiTestingFreshFolder"])
        let s = app.buttons["Settings"].firstMatch
        guard s.waitForExistence(timeout: 5) else { return }
        s.tap(); sleep(2)
        look("settings-top")
        func figures(_ step: String) {
            let t = app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'MB' OR label CONTAINS 'Kept' OR label CONTAINS 'On this device'")).allElementsBoundByIndex.map { $0.label }
            say("figures \(step): " + t.joined(separator: " | "))
        }
        figures("start")
        let smaller = app.buttons["Smaller"].firstMatch, larger = app.buttons["Larger"].firstMatch
        for _ in 0..<3 { if larger.exists { larger.tap() } }
        shot("settings-larger-x3")
        for _ in 0..<3 { if smaller.exists { smaller.tap() } }
        // The gallery's pictures: Keep, wait, then Remove.
        let keeps = app.buttons.matching(NSPredicate(format: "label == 'Keep'"))
        say("Keep buttons: \(keeps.count)")
        if keeps.count >= 1 {
            keeps.element(boundBy: keeps.count - 1).tap()
            for t in [3, 15, 40, 80] { sleep(t == 3 ? 3 : (t == 15 ? 12 : (t == 40 ? 25 : 40))); figures("keep-gallery-\(t)s"); if t == 15 { shot("settings-keeping") } }
            look("settings-kept")
            let rem = app.buttons.matching(NSPredicate(format: "label == 'Remove'"))
            if rem.count > 0 { rem.element(boundBy: rem.count - 1).tap(); sleep(3); figures("removed"); shot("settings-removed") }
        }
        let privacy = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Privacy policy'")).firstMatch
        if privacy.exists && privacy.isHittable {
            privacy.tap(); sleep(5)
            look("privacy-top")
            let sec = pageText("The app for iPhone and iPad")
            say("privacy section present: \(sec.exists)")
            if swipeTo(sec, max: 20) { look("privacy-app-section") }
            closeTop()
            if !app.buttons["Smaller"].exists { s.tap(); sleep(2) }
        }
        let about = app.buttons.matching(NSPredicate(format: "label CONTAINS 'About'")).firstMatch
        if about.exists && about.isHittable { about.tap(); sleep(5); look("about"); closeTop(); if !app.buttons["Smaller"].exists { s.tap(); sleep(2) } }
        let msg = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Send a message'")).firstMatch
        if msg.exists && msg.isHittable {
            msg.tap(); sleep(3)
            let safari = XCUIApplication(bundleIdentifier: "com.apple.mobilesafari")
            say("send a message: app state \(app.state.rawValue) safari state \(safari.state.rawValue)")
            shot("send-a-message")
            traceTail("settings", "settings-trace", lines: 4)
        }
        app.swipeUp(); sleep(1); look("settings-bottom")
        closeSearch()
    }

    // MARK: text size, smallest to largest, on three essays and one experiment.

    func testC8TextSize() {
        launch(["-uiTestingForgetPlace"])
        for (i, title) in ["Who Killed Aldous Finch", "Same Camera, New Lens", "The AI-Future Canon"].enumerated() {
            guard openFromLatest(title) else { continue }
            waitShown()
            tapContents()
            let r = app.buttons.matching(NSPredicate(format: "label BEGINSWITH '2'")).firstMatch
            if r.exists && r.isHittable { r.tap(); sleep(3) } else if isPro == false { tapContents() }
            readerMore("Smaller", times: 8)
            shot("ts\(i)-smallest")
            readerMore("Larger", times: 20)
            look("ts\(i)-largest")
            XCUIDevice.shared.orientation = .landscapeLeft; sleep(2); shot("ts\(i)-largest-L"); XCUIDevice.shared.orientation = .portrait; sleep(2)
            readerMore("Smaller", times: 20)
            shot("ts\(i)-back-small")
            closeTop()
        }
        // The experiment: Settings' text size, then the experiment.
        let s = app.buttons["Settings"].firstMatch
        if s.exists { s.tap(); sleep(2); for _ in 0..<20 { app.buttons["Larger"].firstMatch.tap() }; shot("settings-largest"); closeSearch() }
        if openExperiment("The Stitched Movie") { sleep(4); look("experiment-largest"); closeTop() }
        if s.exists { s.tap(); sleep(2); for _ in 0..<25 { app.buttons["Smaller"].firstMatch.tap() }; closeSearch() }
        if openExperiment("The Stitched Movie") { sleep(4); shot("experiment-smallest"); closeTop() }
    }

    // MARK: rotation on every screen, and back.

    func turn(_ tag: String) {
        XCUIDevice.shared.orientation = .landscapeLeft; sleep(2); shot("\(tag)-L")
        XCUIDevice.shared.orientation = .portrait; sleep(2); shot("\(tag)-P")
    }

    func testC9Rotation() {
        launch(["-uiTestingForgetPlace"])
        for t in ["Home", "Latest", "Gallery", "Experiments"] { goTab(t); sleep(1); turn("tab-\(t)") }
        if openFromLatest("A Likely Story") { waitShown(); for _ in 0..<3 { web.swipeUp() }; sleep(1); turn("reader"); tapContents(); turn("reader-contents"); if isPro == false { tapContents() }; closeTop() }
        if openExperiment("Where the Light Begins") { sleep(3); turn("experiment"); closeTop() }
        if openTodaysPicture() { sleep(2); turn("viewer"); closeTop() }
        if openSearch() { typeSearch("lens"); turn("search"); closeSearch() }
        let s = app.buttons["Settings"].firstMatch
        if s.exists { s.tap(); sleep(2); turn("settings"); closeSearch() }
    }

    // MARK: Back by its button, the edge swipe, and the keyboard.

    func edgeSwipe() {
        let w = app.windows.firstMatch.frame
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: 2, dy: w.midY))
            .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: w.width * 0.75, dy: w.midY)), withVelocity: .fast, thenHoldForDuration: 0.1)
        sleep(2)
    }

    func testC10Back() {
        launch(["-uiTestingForgetPlace"])
        for way in ["button", "edge", "cmd-bracket", "escape"] {
            if openFromLatest("Who Learns Faster") {
                waitShown()
                switch way {
                case "button": back()
                case "edge": edgeSwipe()
                case "cmd-bracket": keyChar("[", .command); sleep(2)
                default: key(.escape); sleep(2)
                }
                say("reader Back by \(way): reader still up=\(has("Back"))")
                shot("reader-back-\(way)")
                if has("Back") { back() }
            }
            if openExperiment("The Grammar Trap") {
                sleep(3)
                switch way {
                case "button": closeTop()
                case "edge": edgeSwipe()
                case "cmd-bracket": keyChar("[", .command); sleep(2)
                default: key(.escape); sleep(2)
                }
                say("experiment closed by \(way): still up=\(has("Close"))")
                if has("Close") { closeTop() }
            }
            if openTodaysPicture() {
                sleep(2)
                switch way {
                case "button": closeTop()
                case "edge": app.swipeDown(velocity: .fast); sleep(2)
                case "cmd-bracket": keyChar("[", .command); sleep(2)
                default: key(.escape); sleep(2)
                }
                say("viewer closed by \(way): still up=\(viewerUp)")
                if viewerUp { closeTop() }
            }
        }
    }

    // MARK: one whole walk as the owner sees it (no argument; run after an erase).

    func testC11OwnerWalk() {
        launch(mode: .owner, waitHome: false)
        _ = tab("Home").waitForExistence(timeout: 40)
        shot("owner-launch")
        barState("owner-launch")
        for _ in 0..<3 where has("Back") || any("viewer-close").exists { closeTop(); sleep(1) }
        sleep(3)
        look("owner-home")
        for _ in 0..<6 { app.swipeUp(velocity: .default) }
        shot("owner-home-bottom")
        for _ in 0..<8 { app.swipeDown(velocity: .fast) }
        dismissIntro()
        if reachBand(6) {
            band(6).tap(); sleep(2); shot("owner-card6")
            if let r = app.buttons.matching(NSPredicate(format: "label == 'Read'")).allElementsBoundByIndex.first(where: { $0.isHittable }) {
                recStart("owner-open")
                mark("owner-read")
                r.tap()
                _ = burst("owner-read", seconds: 3, saveAt: [0.2, 0.6, 1.2, 2.5])
                recStop("owner-open")
                sleep(2); look("owner-finch")
                tapContents(); shot("owner-contents")
                let ch = app.buttons.matching(NSPredicate(format: "label BEGINSWITH '3'")).firstMatch
                if ch.exists && ch.isHittable { ch.tap(); sleep(3); shot("owner-ch3") }
                readerMore("Larger", times: 2); shot("owner-larger"); readerMore("Smaller", times: 2)
                closeTop()
            }
        }
        recStart("owner-search")
        searchLanding("toddler", tag: "owner-toddler")
        recStop("owner-search")
        back(); closeSearch()
        if openTodaysPicture() { sleep(2); app.swipeLeft(); sleep(1); app.swipeLeft(); sleep(1); shot("owner-viewer"); p6zoom(); closeTop() }
        if openExperiment("Human or Machine") { sleep(4); shot("owner-experiment"); closeTop() }
        goTab("Latest"); sleep(1); shot("owner-latest")
        let s = app.buttons["Settings"].firstMatch
        if s.exists { s.tap(); sleep(2); look("owner-settings"); closeSearch() }
        XCUIDevice.shared.press(.home); sleep(10)
        app.activate(); sleep(2); shot("owner-back-from-background")
    }

    func p6zoom() { let p = shownPicture; if p.exists { p.doubleTap(); sleep(2); shot("owner-zoomed"); p.doubleTap(); sleep(1) } }
}
