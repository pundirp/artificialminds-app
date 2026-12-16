import XCTest
import UIKit

/// Step 6 iphones, part C: the whole app, every control, with labelled pictures; and one walk per device as the
/// owner sees it (no test argument, animations on, a screen video).
final class S6IPartC: S6IPartB {

    // MARK: Home: every band, its card, the card's own button, back, and the card closed

    func testCHomeCards() {
        launch()
        closeIntro()
        sleep(2); shot("home-top")
        for b in 1...10 {
            let e = band(b)
            for _ in 0..<10 {
                let h = screenSize().height
                if e.exists && e.isHittable && e.frame.minY > 120 && e.frame.maxY < h - 160 { break }
                if e.exists && e.frame.minY <= 120 { dragExact(from: 0.35, to: 0.7) } else { dragExact(from: 0.72, to: 0.4) }
            }
            guard e.exists else { note("card\(b)-no-band", ""); continue }
            let bandFrame = e.frame
            e.tap(); sleep(3)
            shot("card\(b)-open")
            // The card's own buttons: below the band, within the card.
            let chrome: Set<String> = ["Home", "Latest", "Gallery", "Experiments", "Search", "Settings"]
            let top: CGFloat = bandFrame.minY - 2
            let low: CGFloat = bandFrame.minY + 700
            let below = buttonSnaps().filter { (b: (label: String, frame: CGRect)) -> Bool in
                if b.label.isEmpty || chrome.contains(b.label) { return false }
                return b.frame.minY >= top && b.frame.minY < low
            }
            note("card\(b)-buttons", describe(below))
            let main = below.first(where: { $0.label.hasPrefix("Read") || $0.label.hasPrefix("Open") || $0.label.contains("Continue") })
            if let m = main {
                let h = screenSize().height
                if m.frame.maxY > h - 100 { dragExact(from: 0.7, to: 0.45); sleep(1) }
                let again = buttonSnaps().first(where: { $0.label == m.label })
                if let a = again, a.frame.minY > 90, a.frame.maxY < h - 90 {
                    tapAt(a.frame); sleep(6)
                    shot("card\(b)-opened-\(clean(String(m.label.prefix(20))))")
                    state("card\(b)-opened")
                    if app.buttons["Back"].firstMatch.exists { readerBack() }
                    else if app.buttons["Close"].firstMatch.exists { closeExperiment() }
                    else if tab("Home").exists && !tab("Home").isSelected { tab("Home").tap(); sleep(2) }
                    sleep(1); shot("card\(b)-back-on-home")
                } else { note("card\(b)-main-off-screen", m.label) }
            }
            // Also in this project: the card's other rows (2 and 6 have two pieces).
            let also = below.filter { $0.label.contains("Also in this project") || $0.label.contains("Artificial Minds and the Law") || $0.label.contains("How Attention Works") }
            if !also.isEmpty { note("card\(b)-also", describe(also)) }
            // The card closed by a second tap on its band.
            let e2 = band(b)
            if e2.exists && e2.isHittable { e2.tap(); sleep(2); shot("card\(b)-closed") }
        }
        tab("Home").tap(); sleep(1)
        toEnd(20); shot("home-bottom")
        rotate(.landscapeLeft); shot("home-bottom-landscape"); rotate(.portrait); shot("home-bottom-portrait-again")
    }

    // MARK: Every essay: top, middle places, Contents and a jump, the end and its links

    func essayWalk(_ title: String, endLinks: Bool = true) {
        guard openFromLatest(title) else { note("essay-missing-\(clean(title))", ""); return }
        let k = clean(String(title.prefix(16)))
        let t0 = Date()
        waitShown(40)
        note("\(k)-open", String(format: "shown after %.1f s; bar '%@'", Date().timeIntervalSince(t0), barTitle))
        shot("\(k)-top")
        if openContents() {
            let rows = contentsRows()
            note("\(k)-contents", rows.joined(separator: " | "))
            shot("\(k)-contents")
            if rows.count > 2, tapContentsRow(rows[rows.count / 2]) {
                sleep(3); shot("\(k)-jump-\(clean(String(rows[rows.count / 2].prefix(24))))")
                note("\(k)-jump", "to '\(rows[rows.count / 2])'; " + readerTraceTail(["jump", "scroll", "chapter"]))
            } else { pullDown(fromY: 0.3) }
        } else { note("\(k)-no-contents", "") }
        // Middle places: three, a few screens apart, by flicks.
        for i in 1...3 {
            for _ in 0..<3 { flickUp(5000); usleep(700_000) }
            sleep(1); shot("\(k)-middle-\(i)")
        }
        let n = toEnd(70)
        sleep(1); shot("\(k)-end")
        note("\(k)-end", "at the end after \(n) more flicks")
        guard endLinks else { readerBack(); return }
        let links = onScreen([.link], under: web).filter { !$0.label.isEmpty }
        note("\(k)-end-links", describe(links))
        dragExact(from: 0.3, to: 0.75); sleep(1)
        let links2 = onScreen([.link], under: web).filter { !$0.label.isEmpty }
        note("\(k)-end-links-above", describe(links2))
        dragExact(from: 0.75, to: 0.3); sleep(1)
        if let l = links.first(where: { $0.frame.minY > 100 && $0.frame.maxY < screenSize().height - 90 }) {
            let before = screenPNG()
            tapAt(l.frame)
            judgeTap("\(k)-endlink", label: l.label, before: before, backToTitle: barTitle)
            if app.buttons["Back"].firstMatch.exists { readerBack() }
            if app.buttons["Close"].firstMatch.exists { closeExperiment() }
            shot("\(k)-after-endlink-back")
            state("\(k)-after-endlink-back")
        }
        if app.buttons["Back"].firstMatch.exists { readerBack() }
    }

    func testCEssays1() {
        launch(); closeIntro()
        for t in ["Can Artificial Minds Feel", "Who Learns Faster", "A Likely Story", "A Talking Machine"] { essayWalk(t) }
    }

    func testCEssays2() {
        launch(); closeIntro()
        for t in ["Who Killed Aldous Finch", "How Attention Works", "The AI-Future Canon", "Your Order Is on the Truck"] { essayWalk(t) }
    }

    func testCEssays3() {
        launch(); closeIntro()
        for t in ["Folding a Protein", "Same Camera, New Lens"] { essayWalk(t) }
        essayWalk(lawTitle, endLinks: false)
    }

    // MARK: Every experiment: every button in the page pressed once, sliders moved, to the end; the companion links

    func playExperiment(_ title: String) {
        guard openExperiment(title) else { note("exp-missing-\(clean(title))", ""); return }
        let k = clean(String(title.prefix(14)))
        sleep(6); shot("\(k)-top")
        var pressed: [String] = []
        var shots = 0
        let skip = ["Close", "Share", "Back", "More", "Contents"]
        for screen in 0..<14 {
            let h = screenSize().height
            let btns = snaps([.button], under: web).filter { (b: (label: String, frame: CGRect)) -> Bool in
                if b.label.isEmpty || skip.contains(b.label) { return false }
                return b.frame.minY > 110 && b.frame.maxY < h - 100 && b.frame.width > 8
            }
            for b in btns where !pressed.contains(b.label) {
                pressed.append(b.label)
                tapAt(b.frame); usleep(1_500_000)
                if shots < 10 { shot("\(k)-pressed-\(clean(String(b.label.prefix(18))))"); shots += 1 }
                if app.buttons["Back"].firstMatch.exists && !app.buttons["Close"].firstMatch.exists { note("\(k)-left-page", b.label); readerBack() }
            }
            let sliders = snaps([.slider], under: web).filter { $0.frame.minY > 110 && $0.frame.maxY < h - 100 }
            for s in sliders {
                let a = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: s.frame.minX + s.frame.width * 0.2, dy: s.frame.midY))
                a.press(forDuration: 0.1, thenDragTo: app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: s.frame.minX + s.frame.width * 0.85, dy: s.frame.midY)))
                sleep(1); if shots < 12 { shot("\(k)-slider-moved"); shots += 1 }
            }
            let before = screenPNG()
            dragExact(from: 0.8, to: 0.35); usleep(800_000)
            if diff(before, screenPNG()) < 0.005 && screen > 0 { break }
        }
        note("\(k)-pressed", pressed.joined(separator: " | "))
        shot("\(k)-end")
        let links = onScreen([.link], under: web).filter { !$0.label.isEmpty }
        note("\(k)-end-links", describe(links))
        if let back = links.first(where: { $0.label.contains("Back to the essay") }) {
            let b4 = screenPNG(); tapAt(back.frame)
            judgeTap("\(k)-back-to-essay", label: back.label, before: b4, backToTitle: barTitle)
            if app.buttons["Back"].firstMatch.exists { readerBack() }
        }
        if app.buttons["Close"].firstMatch.exists { closeExperiment() }
        // The companion line at the top: "From the essay ...".
        if openExperiment(title) {
            sleep(6)
            let comp = snaps([.link, .button], under: web).first(where: { $0.label.contains("From the essay") || $0.label.contains("Can Artificial Minds Feel") })
            if let c = comp, c.frame.minY > 90 {
                let b4 = screenPNG(); tapAt(c.frame)
                judgeTap("\(k)-companion", label: c.label, before: b4, backToTitle: barTitle)
                if app.buttons["Back"].firstMatch.exists { readerBack(); shot("\(k)-companion-back"); state("\(k)-companion-back") }
            } else { note("\(k)-no-companion", "") }
            if app.buttons["Close"].firstMatch.exists { closeExperiment() }
        }
    }

    func testCExperiments() {
        launch(); closeIntro()
        for t in ["The Mirror Search", "Human or Machine?", "The Grammar Trap", "Where the Light Begins", "The Stitched Movie"] { playExperiment(t) }
        // The other direction: the Feel essay's experiments chapter and its links to the five.
        if openFromLatest(feelTitle) {
            waitShown(40)
            if openContents() {
                let rows = contentsRows()
                if let r = rows.first(where: { $0.localizedCaseInsensitiveContains("experiment") }), tapContentsRow(r) {
                    sleep(3); shot("feel-experiments-chapter")
                    let links = onScreen([.link], under: web).filter { !$0.label.isEmpty }
                    note("feel-experiments-links", describe(links))
                    if let l = links.first(where: { $0.frame.minY > 100 && $0.frame.maxY < screenSize().height - 90 }) {
                        let b4 = screenPNG(); tapAt(l.frame)
                        judgeTap("feel-to-experiment", label: l.label, before: b4, backToTitle: barTitle)
                        if app.buttons["Close"].firstMatch.exists { closeExperiment(); shot("feel-after-experiment-close"); state("feel-after-experiment-close") }
                    }
                } else { pullDown(fromY: 0.3) }
            }
            if app.buttons["Back"].firstMatch.exists { readerBack() }
        }
    }

    // MARK: Gallery and the viewer: the grid, thirty pictures, the first and the 99th, zoom, the i, Save, Share

    func testCGallery() {
        launch(); closeIntro()
        tab("Gallery").tap(); sleep(3); shot("gallery-top")
        for i in 1...3 { dragExact(from: 0.8, to: 0.3); sleep(1); shot("gallery-scroll-\(i)") }
        rotate(.landscapeLeft); shot("gallery-landscape"); rotate(.portrait)
        // The first picture of the collection.
        let first = button(containing: "Eight Hundred Years on One Stone")
        if settleTap("Eight Hundred Years on One Stone", max: 20) {
            sleep(3); shot("viewer-first"); note("viewer-first", "\(viewerStatus()) \(pictureId())")
        } else { note("no-first-button", "exists \(first.exists)") }
        if !app.buttons["viewer-close"].firstMatch.exists { _ = openToday() }
        // Thirty pictures by swipes, the status of each.
        var seen: [String] = []
        for i in 1...30 {
            app.swipeLeft(); usleep(1_300_000)
            seen.append("\(i): \(viewerStatus()) \(pictureId())")
            if i % 6 == 0 { shot("viewer-swipe-\(i)") }
        }
        note("viewer-thirty", seen.joined(separator: "\n"))
        // The note ("i").
        let about = app.buttons["viewer-about"].firstMatch
        if about.exists { about.tap(); sleep(2); shot("viewer-about-open"); about.tap(); sleep(1); shot("viewer-about-closed") } else { note("no-viewer-about", "") }
        // Zoom.
        let id = pictureId().components(separatedBy: ",").first ?? ""
        let pic = app.descendants(matching: .any)[id].firstMatch
        let target = pic.exists ? pic : app.windows.firstMatch
        target.doubleTap(); sleep(2); shot("viewer-double-tap"); target.doubleTap(); sleep(1)
        target.pinch(withScale: 6, velocity: 4); sleep(2); shot("viewer-pinch-6"); target.pinch(withScale: 0.2, velocity: -4); sleep(2)
        // Save to Photos: Allow first.
        savePicture("save-allow")
        savePicture("save-again")
        let vc = app.buttons["viewer-close"].firstMatch
        if vc.exists && vc.isHittable { vc.tap(); sleep(2) }
        // The 99th: the grid's end.
        tab("Gallery").tap(); sleep(2)
        toEnd(40)
        sleep(1); shot("gallery-end")
        if settleTap("The Egret, Listening", max: 6) { sleep(3); shot("viewer-99th"); note("viewer-99th", "\(viewerStatus()) \(pictureId())") ; app.swipeLeft(); sleep(2); note("viewer-after-99th", "\(viewerStatus()) \(pictureId())"); shot("viewer-after-99th") }
        if vc.exists && vc.isHittable { vc.tap(); sleep(2) }
        // Don't Allow: the permission forgotten, then a save answered with Don't Allow.
        app.terminate()
        note("photos-reset", host("photos-reset"))
        photosAnswer = "Dont"
        launch(); closeIntro()
        if openToday() { savePicture("save-dont-allow"); if vc.exists { vc.tap(); sleep(1) } }
    }

    func savePicture(_ name: String) {
        var save = app.buttons["Save to Photos"].firstMatch
        if !save.exists {
            let more = app.buttons["More"].firstMatch
            if more.exists { more.tap(); sleep(1); shot("\(name)-more-menu") }
            save = app.buttons["Save to Photos"].firstMatch
        }
        guard save.waitForExistence(timeout: 3) else { note("\(name)-no-save", ""); return }
        save.tap()
        sleep(2)
        app.tap()   // lets the interruption monitor answer the system's question
        sleep(3)
        shot(name)
        let texts = onScreen([.staticText]).filter { $0.label.contains("Saved") || $0.label.contains("saved") || $0.label.contains("Not saved") || $0.label.contains("Photos") }
        note(name, describe(texts) + " | alerts \(app.alerts.count) | buttons " + app.alerts.firstMatch.buttons.allElementsBoundByIndex.map { $0.label }.joined(separator: ","))
        let a = app.alerts.firstMatch
        if a.exists { shot(name + "-alert"); let c = a.buttons["Cancel"].firstMatch; if c.exists { c.tap() } else { a.buttons.firstMatch.tap() }; sleep(1) }
    }

    // MARK: Latest and Experiments: every row opens the right thing, and Back returns to the same place

    func listWalk(_ tabName: String, max rows: Int) {
        tab(tabName).tap(); sleep(2); tab(tabName).tap(); sleep(2)
        shot("\(tabName)-top")
        var done: [String] = []
        for _ in 0..<12 {
            let h = screenSize().height
            let visible = buttonSnaps().filter { (b: (label: String, frame: CGRect)) -> Bool in
                if b.label.count <= 8 || done.contains(b.label) { return false }
                let f: CGRect = b.frame
                return f.minY > 100 && f.maxY < h - 100 && f.width > 200
            }
            guard let r = visible.first else {
                let b4 = screenPNG(); dragExact(from: 0.8, to: 0.4); sleep(1)
                if diff(b4, screenPNG()) < 0.005 { break }
                continue
            }
            done.append(r.label)
            let before = screenPNG()
            tapAt(r.frame); sleep(6)
            note("\(tabName)-row-\(done.count)", "tapped '\(r.label.prefix(120))'; bar '\(barTitle)'; trace " + readerTraceTail(["open "]))
            shot("\(tabName)-row-\(done.count)-opened")
            if app.buttons["Back"].firstMatch.exists { readerBack() } else if app.buttons["Close"].firstMatch.exists { closeExperiment() } else { let vc = app.buttons["viewer-close"].firstMatch; if vc.exists { vc.tap(); sleep(2) } }
            sleep(1)
            note("\(tabName)-row-\(done.count)-back", "same place: screen change \(String(format: "%.3f", diff(before, screenPNG())))")
            if done.count % 4 == 0 { shot("\(tabName)-row-\(done.count)-back") }
            if done.count >= rows { break }
        }
        note("\(tabName)-rows", done.map { String($0.prefix(60)) }.joined(separator: " | "))
    }

    func testCLists() {
        launch(); closeIntro()
        listWalk("Latest", max: 20)
        listWalk("Experiments", max: 8)
    }

    // MARK: Search: ten words, three landings, A21, A23, B-24, B-26, R2-C-09

    func testCSearch() {
        launch(); closeIntro()
        openSheet("Search")
        let f = searchField()
        if f.waitForExistence(timeout: 5) {
            f.tap(); sleep(2); shot("B26-focused-empty")
            let chips = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS[c] 'AutoFill' OR label CONTAINS[c] 'Passwords'")).allElementsBoundByIndex
            note("B26-autofill", "AutoFill items: " + chips.map { "'\($0.label)' \($0.frame)" }.joined(separator: "; "))
        }
        let long = String(repeating: "artificial minds and the law of attention ", count: 6) + "end"
        let words = ["finch", "qzxvbnw", "tranformer", "人工知能", "кошка", "45 million", "11.7", "lichen", "LoRA", long]
        for (i, w) in words.enumerated() {
            guard typeSearch(w) else { continue }
            sleep(1)
            shot("search-\(i)-\(clean(String(w.prefix(14))))")
            searchHeader("search-\(i)")
            let rows = searchRows()
            note("search-\(i)-rows", "query length \(w.count); field value length \((searchField().value as? String)?.count ?? -1); rows \(rows.count): " + rows.prefix(4).map { String($0.label.prefix(90)) }.joined(separator: " | "))
            if [0, 5, 7].contains(i), let r = rows.first {
                searchField().typeText("\n"); sleep(1)
                if tapRowMarked(r, "search-\(i)-open", offsets: [], distinct: 0) {
                    sleep(8); shot("search-\(i)-landed"); screenTexts("search-\(i)-landed")
                    if app.buttons["Back"].firstMatch.exists { readerBack() }
                    let vc = app.buttons["viewer-close"].firstMatch; if vc.exists { vc.tap(); sleep(2) }
                    shot("search-\(i)-back")
                }
            }
        }
        // A21: the results scroll under the field; A23: landscape with results, keyboard down; B-24 Return.
        if typeSearch("machine") {
            searchField().typeText("\n"); sleep(1)
            note("B24", "keyboard after Return \(keyboardUp()); rows \(searchRows().count)")
            dragExact(from: 0.75, to: 0.3); sleep(1); shot("A21-scrolled-under-field")
            rotate(.landscapeLeft); sleep(1); shot("A23-landscape"); rotate(.portrait); sleep(1); shot("A23-portrait-again")
        }
        closeSearch()
    }

    // MARK: Settings: every row, both states, Keep and Remove with the numbers

    func keepNotes(_ name: String) {
        var parts: [String] = []
        for id in ["kept-size", "keep-carried", "keep-progress", "device-full"] {
            let all = app.descendants(matching: .any).matching(identifier: id).allElementsBoundByIndex
            if !all.isEmpty { parts.append("\(id): " + all.map { "'\($0.label)'" }.joined(separator: ", ")) }
        }
        parts.append(describe(onScreen([.staticText, .button, .switch]).filter { $0.label.count > 1 }))
        note(name, parts.joined(separator: "\n"))
    }

    func testCSettings() {
        launch(); closeIntro()
        openSheet("Settings")
        shot("settings-top"); keepNotes("settings-start")
        dragExact(from: 0.8, to: 0.35); sleep(1); shot("settings-lower"); keepNotes("settings-lower")
        let sw = app.switches.allElementsBoundByIndex
        note("settings-switches", sw.map { "'\($0.label)' value \(String(describing: $0.value))" }.joined(separator: "; "))
        for s in sw where s.isHittable { s.tap(); sleep(1); shot("switch-\(clean(String(s.label.prefix(16))))-flipped"); s.tap(); sleep(1) }
        dragExact(from: 0.35, to: 0.8); sleep(1)
        // Keep both, then Remove both, with the numbers.
        for round in 0..<2 {
            let keeps = app.buttons.matching(NSPredicate(format: "label == 'Keep'"))
            guard keeps.count > 0 else { break }
            keeps.element(boundBy: 0).tap()
            shotsOver("keep-\(round)", [1, 10, 30])
            keepNotes("keep-\(round)-after")
        }
        let removes = app.buttons.matching(NSPredicate(format: "label == 'Remove'"))
        var n = 0
        while removes.count > 0 && n < 3 {
            removes.element(boundBy: 0).tap(); sleep(3); n += 1
            shot("remove-\(n)"); keepNotes("remove-\(n)-after")
            let a = app.alerts.firstMatch
            if a.exists { note("remove-\(n)-alert", a.label); a.buttons.element(boundBy: a.buttons.count - 1).tap(); sleep(2); keepNotes("remove-\(n)-after-alert") }
        }
        // About, Privacy policy (its section on the app), Send a message.
        for row in ["About", "Privacy policy"] {
            let b = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", row)).firstMatch
            if !(b.exists && b.isHittable) { dragExact(from: 0.8, to: 0.4); sleep(1) }
            if b.exists && b.isHittable {
                b.tap(); sleep(6); shot("settings-\(clean(row))")
                if row == "Privacy policy" {
                    let sec = pageLink("The app for iPhone and iPad", type: .staticText)
                    note("privacy-app-section", "heading exists \(sec.waitForExistence(timeout: 6))")
                    if sec.exists && scrollIntoView(sec, steps: 30) { shot("privacy-app-section") }
                }
                readerBack()
                shotsOver("settings-\(clean(row))-back", [0.5, 2]); state("settings-\(clean(row))-back")
                if !app.buttons["Done"].firstMatch.exists { openSheet("Settings") }
            } else { note("settings-no-\(clean(row))", "") }
        }
        let msg = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Send a message'")).firstMatch
        if !(msg.exists && msg.isHittable) { dragExact(from: 0.8, to: 0.4); sleep(1) }
        if msg.exists && msg.isHittable {
            msg.tap(); sleep(4)
            note("send-message", "app state \(app.state.rawValue) (4 = foreground), safari state \(safari.state.rawValue); settings-trace: " + (app.staticTexts["settings-trace"].firstMatch.exists ? String(app.staticTexts["settings-trace"].firstMatch.label.suffix(300)) : "-"))
            shot("send-message-tapped")
            if app.state != .runningForeground { app.activate(); sleep(2) }
        }
        rotate(.landscapeLeft); shot("settings-landscape"); rotate(.portrait)
        dismissAnySheet()
        app.terminate()
        launch(); closeIntro()
        openSheet("Settings"); sleep(2); shot("settings-after-relaunch"); keepNotes("settings-after-relaunch")
        dismissAnySheet()
    }

    // MARK: The reader's own text size, smallest to largest, on three essays and one experiment

    func sizeSteps(_ k: String) {
        let more = app.buttons["More"].firstMatch
        for dir in ["Smaller", "Larger"] {
            var n = 0
            for _ in 0..<10 {
                if !(more.exists && more.isHittable) { dragExact(from: 0.4, to: 0.55); sleep(1) }
                guard more.exists && more.isHittable else { break }
                more.tap(); sleep(1)
                let b = app.buttons[dir].firstMatch
                if b.exists && b.isEnabled { b.tap(); n += 1; sleep(2) } else { if n == 0 { shot("\(k)-more-menu") }; pt(0.5, 0.92).tap(); sleep(1); break }
            }
            shot("\(k)-\(dir.lowercased())-x\(n)")
            note("\(k)-\(dir)", "pressed \(n) times; " + readerTraceTail(["text factor", "size"]))
        }
        // Back to the middle: Smaller until it is the default again is unknown, so smallest then 2 up.
    }

    func testCTextSizes() {
        launch(); closeIntro()
        for t in ["A Likely Story", "Who Killed Aldous Finch", "Same Camera, New Lens"] {
            if openFromLatest(t) { waitShown(40); dragExact(from: 0.8, to: 0.3); sizeSteps(clean(String(t.prefix(12)))); readerBack() }
        }
        if openExperiment("The Grammar Trap") { sleep(6); sizeSteps("grammar-trap"); closeExperiment() }
    }

    // MARK: Rotation on every screen, and the ways back

    func turn(_ name: String) {
        rotate(.landscapeLeft); sleep(1); shot("\(name)-landscape")
        rotate(.portrait); sleep(1); shot("\(name)-portrait-again")
    }

    func testCRotationAndBack() {
        launch(); closeIntro()
        turn("home")
        band(5).tap(); sleep(2); turn("home-card5")
        tab("Latest").tap(); sleep(2); turn("latest")
        tab("Experiments").tap(); sleep(2); turn("experiments")
        if openToday() { turn("viewer"); pullDown(fromY: 0.35); shot("viewer-pulled-down"); state("viewer-pulled-down") }
        openSheet("Search"); turn("search"); closeSearch()
        openSheet("Settings"); turn("settings"); pullDown(fromY: 0.08); shot("settings-swiped-down"); state("settings-swiped-down")
        if openFromLatest(feelTitle) {
            waitShown(40); for _ in 0..<3 { dragExact(from: 0.8, to: 0.3) }
            turn("reader-feel")
            if openContents() { turn("contents"); pullDown(fromY: 0.3) }
            edgeSwipeBack(); shotsOver("reader-edge-swipe", [0.5, 2]); state("reader-edge-swipe")
            if app.buttons["Back"].firstMatch.exists { readerBack() }
        }
        if openExperiment("Where the Light Begins") {
            sleep(6); turn("experiment")
            edgeSwipeBack(); shotsOver("experiment-edge-swipe", [0.5, 2]); state("experiment-edge-swipe")
            if app.buttons["Close"].firstMatch.exists { closeExperiment() }
        }
        // A04: card 5 open, the list after a turn.
        tab("Home").tap(); sleep(2)
        let b5 = band(5)
        for _ in 0..<6 where !(b5.exists && b5.isHittable) { dragExact(from: 0.75, to: 0.45) }
        if b5.exists { b5.tap(); sleep(2); shot("A04-before"); let f0 = b5.frame; turn("A04"); note("A04", "band 5 before \(f0), after \(band(5).frame); band 10 \(band(10).frame)") }
    }

    // MARK: One whole walk as the owner sees it (no test argument, animations on, a screen video)

    func ownerStep(_ label: String, _ offsets: [Double] = [0.3, 1.0], distinct: Int = 3) {
        mark(label, window: 4, offsets: offsets, distinct: distinct)
    }

    func testOwnerWalk() {
        recStart("walk-\(dev)")
        ownerStep("launch", [0.5, 1.0, 2.0, 4.0], distinct: 6)
        app.launch()
        sleep(12); shot("walk-home")
        closeIntroFast(); sleep(1); shot("walk-home-intro-closed")
        toEnd(20); shot("walk-home-bottom")
        for _ in 0..<2 { flickDown(6000); sleep(1) }
        toTop()
        shot("walk-home-top-again")
        // The first card, then two of his likely first interest.
        for (b, name) in [(2, "feel"), (6, "finch"), (3, "toddler")] {
            guard let p = bandPoint(b) else { note("walk-no-band-\(b)", ""); continue }
            ownerStep("band-\(name)", [0.3, 0.8, 1.5])
            tapPoint(p.x, p.y); sleep(3); shot("walk-card-\(name)")
            var t = nodes()
            let anyRead = t.all.first(where: { $0.type == .button && $0.label.hasPrefix("Read") && $0.frame.width > 1 })
            note("walk-read-\(name)", anyRead.map { "Read at \($0.frame), screen height \(t.screen.height)" } ?? "no Read button in the tree")
            if let r = anyRead, r.frame.maxY > t.screen.height - 110 {
                // The Read button low on the screen, under the tab bar: one short scroll up, as the owner would.
                dragExact(from: 0.7, to: 0.45); sleep(2); shot("walk-card-\(name)-scrolled"); t = nodes()
            }
            let read = t.all.first(where: { $0.type == .button && $0.label.hasPrefix("Read") && $0.frame.minY > 90 && $0.frame.maxY < t.screen.height - 90 })
            if let r = read {
                ownerStep("read-\(name)", [0.3, 0.8, 1.5, 3.0, 5.0, 8.0], distinct: 6)
                tapPoint(r.frame.midX, r.frame.midY); sleep(8); shot("walk-\(name)-open")
                for i in 1...3 { dragExact(from: 0.8, to: 0.25); sleep(1); if i == 3 { shot("walk-\(name)-three-screens") } }
                if name == "feel" {
                    if openContents() {
                        shot("walk-contents")
                        let rows = contentsRows()
                        if rows.count > 2 { ownerStep("jump", [0.3, 1.0, 2.0]); _ = tapContentsRow(rows[2]); sleep(3); shot("walk-jumped") }
                    }
                    for dir in ["Larger", "Larger", "Smaller", "Smaller"] {
                        let more = app.buttons["More"].firstMatch
                        if !(more.exists && more.isHittable) { dragExact(from: 0.4, to: 0.55); sleep(1) }
                        if more.exists && more.isHittable { more.tap(); sleep(1); let b = app.buttons[dir].firstMatch; if b.exists { b.tap(); sleep(2) } else { pt(0.5, 0.92).tap() } }
                    }
                    shot("walk-size-back")
                    // Background in the middle of the essay for ten seconds.
                    ownerStep("background", [0.5, 1.5], distinct: 2)
                    XCUIDevice.shared.press(.home); sleep(10)
                    ownerStep("foreground", [0.3, 1.0, 2.0], distinct: 4)
                    app.activate(); sleep(3); shot("walk-back-from-background")
                    turn("walk-essay")
                }
                ownerStep("back-\(name)", [0.3, 1.0])
                readerBack(); sleep(1); shot("walk-\(name)-back-home")
            }
        }
        // Gallery: a picture, the next three, double tap, back out, close.
        tab("Gallery").tap(); sleep(3); shot("walk-gallery")
        dragExact(from: 0.8, to: 0.3); sleep(1)
        let cell = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Picture' OR identifier BEGINSWITH 'gallery'")).allElementsBoundByIndex.first(where: { $0.isHittable && $0.frame.minY > 120 })
        ownerStep("picture-open", [0.3, 0.8, 1.5], distinct: 4)
        if let c = cell { c.tap() } else { _ = openToday() }
        sleep(3); shot("walk-viewer")
        for i in 1...3 { app.swipeLeft(); sleep(2); if i == 3 { shot("walk-viewer-third") } }
        app.windows.firstMatch.doubleTap(); sleep(2); shot("walk-viewer-zoom"); app.windows.firstMatch.doubleTap(); sleep(1)
        turn("walk-viewer")
        let vc = app.buttons["viewer-close"].firstMatch
        ownerStep("viewer-close", [0.3, 1.0])
        if vc.exists { vc.tap(); sleep(2) }
        // Search.
        tab("Home").tap(); sleep(2)
        if searchFor("toddler"), let r = searchRows().first {
            if tapRowMarked(r, "walk-search-landing", offsets: [0.1, 0.3, 0.6, 1.2, 2.5], distinct: 5) { sleep(6); shot("walk-search-landed"); readerBack() }
        }
        closeSearch()
        // Latest and Experiments: one item each.
        tab("Latest").tap(); sleep(2); shot("walk-latest")
        if let r = buttonSnaps().first(where: { $0.frame.minY > 150 && $0.frame.width > 200 && $0.label.count > 8 }) { ownerStep("latest-item", [0.3, 1.0, 2.0]); tapAt(r.frame); sleep(8); shot("walk-latest-item"); if app.buttons["Back"].firstMatch.exists { readerBack() } }
        tab("Experiments").tap(); sleep(2); shot("walk-experiments")
        if openExperiment("The Mirror Search") { ownerStep("experiment", [0.3, 1.0, 2.0, 3.0], distinct: 4); sleep(8); shot("walk-experiment"); closeExperiment() }
        // Settings and its Privacy policy.
        openSheet("Settings"); shot("walk-settings")
        let p = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Privacy policy'")).firstMatch
        if !(p.exists && p.isHittable) { dragExact(from: 0.8, to: 0.4); sleep(1) }
        if p.exists && p.isHittable { p.tap(); sleep(6); shot("walk-privacy"); readerBack(); shot("walk-privacy-back") }
        dismissAnySheet()
        // Quit from the app switcher in the middle of an essay, and open again.
        if openFromLatest("Who Killed Aldous Finch") {
            sleep(8); for _ in 0..<3 { dragExact(from: 0.8, to: 0.3) }
            sleep(1); shot("walk-before-quit")
            quitFromSwitcher()
            ownerStep("relaunch", [0.5, 1.0, 2.0, 4.0], distinct: 6)
            app.launch(); sleep(8); shot("walk-relaunched"); screenTexts("walk-relaunched")
        }
        recStop("walk-\(dev)")
    }

    func toTop() {
        let t = tab("Home")
        if t.exists { t.tap(); sleep(1); t.tap(); sleep(2) }
    }
}
