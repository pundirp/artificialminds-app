import XCTest
import UIKit

/// Step 7 firstrun, Part A of the brief: the owner's first ten minutes, as he meets them. A freshly erased simulator,
/// no launch argument (only step 10's second launch passes -uiTestingOffline), animations on, the network on.
/// The ten steps run in order as ten test methods of one session; each starts from where the last one left the app,
/// as his thumb would, and first comes back to Home if a step before it stopped somewhere else.
/// Every transition is marked (S7FBase.mark) so the workflow can cut the screen video into frames around it.
final class S7FJourneyTests: S7FBase {

    let skip: Set<String> = ["Home", "Latest", "Gallery", "Experiments", "Settings", "Search", "Back", "Contents",
                             "Share", "More", "Close", "Done", ""]

    override func setUp() {
        super.setUp()
        executionTimeAllowance = 540
        if !testTag.contains("t01") {
            let s = app.state
            say("app state at start \(s.rawValue)")
            if s != .runningForeground && s != .notRunning { app.activate(); sleep(2) }
        }
    }

    // MARK: Helpers for this journey

    /// Back to Home from wherever a step left the app: sheets closed, readers popped, the Home tab.
    func toHome() {
        for a in [app.alerts.firstMatch, springboard.alerts.firstMatch] where a.exists {
            let l = a.label
            let b = a.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Cancel' OR label == 'OK' OR label BEGINSWITH 'Don'")).firstMatch
            say("toHome: an alert was up: '\(l)'")
            shot("toHome-alert")
            if b.exists { b.tap(); sleep(1) }
        }
        for _ in 0..<4 {
            let done = app.buttons["Done"].firstMatch
            if done.exists && done.isHittable { done.tap(); sleep(1); continue }
            if let c = topClose() { c.tap(); sleep(2); continue }
            let vc = app.buttons["viewer-close"].firstMatch
            if vc.exists { if vc.isHittable { vc.tap() } else { tapAt(vc.frame) }; sleep(1); if !vc.exists { continue } }
            let back = app.buttons["Back"].firstMatch
            if back.exists && back.isHittable { back.tap(); sleep(2); continue }
            break
        }
        let h = tab("Home")
        if h.exists && h.isHittable { h.tap(); sleep(1) }
        say("toHome done")
    }

    /// A Home card by its title: the band (identifier band-N) or, in the iPad layouts, the element with its label.
    func card(_ title: String) -> XCUIElement {
        let b = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'band-' AND label CONTAINS[c] %@", title)).firstMatch
        if b.exists { return b }
        return app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS[c] %@ AND (elementType == %d OR elementType == %d)",
                                                                      title, XCUIElement.ElementType.button.rawValue, XCUIElement.ElementType.other.rawValue)).firstMatch
    }

    /// Drags the screen until the element's middle sits clear of the bars; true when it does.
    @discardableResult
    func bringIntoView(_ e: XCUIElement, _ name: String, tries: Int = 14) -> Bool {
        guard e.waitForExistence(timeout: 6) else { say("bringIntoView missing \(name)"); return false }
        let s = screenSize()
        let top = s.height * 0.16, bottom = s.height * 0.80
        for _ in 0..<tries {
            guard e.exists else { return false }
            let f = e.frame
            if f.height > 0, f.midY >= top, f.midY <= bottom, f.minX >= 0, f.maxX <= s.width + 1 { return true }
            let far = abs(f.midY - (f.midY < top ? top : bottom)) > s.height * 2.5
            if f.midY > bottom {
                let a = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.78))
                a.press(forDuration: 0.02, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: far ? 0.05 : 0.38)),
                        withVelocity: far ? .fast : .default, thenHoldForDuration: far ? 0 : 0.1)
            } else {
                let a = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.35))
                a.press(forDuration: 0.02, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: far ? 0.98 : 0.72)),
                        withVelocity: far ? .fast : .default, thenHoldForDuration: far ? 0 : 0.1)
            }
            usleep(700_000)
        }
        let f = e.frame
        let ok = f.height > 0 && f.midY >= top && f.midY <= bottom
        say("bringIntoView \(name) gave up: \(ok) frame \(f)")
        return ok
    }

    /// Opens a Home card as a thumb does: the band (opens the card), then its Read or Open the gallery pill.
    func openCard(_ title: String, _ label: String) {
        let c = card(title)
        let openTitle = app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", title)).firstMatch
        if !c.waitForExistence(timeout: 4) && openTitle.exists {
            // The iPad's columns: the open card has no label of its own, its panel shows the title and the pill.
            say("\(label): the card is already open")
            shot(label + "-card-open")
        } else {
            guard bringIntoView(c, label) else { shot(label + "-card-not-found"); return }
            mark(label + "-band-tap", 3)
            c.tap()
            watch(label + "-band-tap", 2.7)
            shot(label + "-card-open")
        }
        if app.buttons["Back"].firstMatch.exists { say("\(label): the band opened the piece itself"); return }
        let pill = app.buttons.matching(NSPredicate(format: "label == 'Read' OR label == 'Open the gallery'")).firstMatch
        guard bringIntoView(pill, label + "-pill") else { shot(label + "-no-pill"); return }
        mark(label + "-open", 11)
        let tt = Date()
        pill.tap()
        say("\(label)-open: the tap returned after \(String(format: "%.2f", Date().timeIntervalSince(tt))) s")
        watch(label + "-open", 10.7 - Date().timeIntervalSince(tt))
        shot(label + "-opened")
        texts(label + "-opened")
        waitWhileLoading(label)
    }

    /// When a page still shows its spinner, wait with no touch (brief 3, item 2: a slow page is shown when it arrives,
    /// without a tap) and log when the spinner goes; at most 40 s more.
    func waitWhileLoading(_ label: String) {
        let sp = app.activityIndicators.firstMatch
        guard sp.exists else { say("\(label): no spinner after the window"); return }
        mark(label + "-wait", 40, cap: 6)
        let t0 = Date()
        while sp.exists && Date().timeIntervalSince(t0) < 40 { usleep(500_000) }
        let w = Date().timeIntervalSince(t0)
        say("\(label): spinner \(sp.exists ? "still there" : "gone") after \(String(format: "%.1f", w)) s more, with no touch")
        shot(label + (sp.exists ? "-still-loading" : "-loaded-without-touch"))
    }

    /// Three screens down, as a reader reads, inside one marked window.
    func readDown(_ label: String, screens: Int = 3) {
        mark(label + "-read", Double(screens) * 2.2 + 1)
        for _ in 0..<screens { swipeUpScreen(); usleep(1_800_000) }
        shot(label + "-read-down")
    }

    /// The reader's bars back on screen (they hide on scroll).
    func showBars() {
        let m = app.buttons["Back"].firstMatch
        if !(m.exists && m.isHittable) { swipeDownScreen(); sleep(1) }
    }

    /// The first hittable button in the content (not the bars), on screen, below `minY`.
    func contentButtons(minY: CGFloat = 110) -> [(label: String, id: String, frame: CGRect)] {
        let s = screenSize()
        return onScreen([.button]).filter { !skip.contains($0.label) && $0.frame.minY > minY && $0.frame.maxY < s.height - 90 && $0.frame.height >= 20 }
    }

    // MARK: 1. Launch

    func test_t01_Launch() {
        executionTimeAllowance = 240
        let t0 = Date()
        mark("s01-launch", 40, cap: 24)
        app.launch()
        let launched = Date().timeIntervalSince(t0)
        say("launch returned after \(String(format: "%.2f", launched)) s, state \(app.state.rawValue)")
        shot("launch-returned")
        // How long until Home is complete: the last band (10) exists and the first band's title is on screen.
        var homeAt = -1.0
        var which = "-"
        // Home is there when a band can be tapped (the iPad's first card is open and is no band; another band is).
        let anyBand = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'band-' AND NOT (identifier BEGINSWITH 'band-title')"))
        // The iPad's columns have no band identifiers: there the open card's pill counts.
        let pill = app.buttons.matching(NSPredicate(format: "label == 'Read' OR label == 'Open the gallery'")).firstMatch
        while Date().timeIntervalSince(t0) < 40 {
            let b = anyBand.allElementsBoundByIndex.first(where: { $0.isHittable })
            if let b { homeAt = Date().timeIntervalSince(t0); which = b.identifier; break }
            if pill.exists && pill.isHittable { homeAt = Date().timeIntervalSince(t0); which = "pill " + pill.label; break }
            usleep(250_000)
        }
        say("home first hittable band (\(which)) at \(String(format: "%.2f", homeAt)) s after the launch call (launch returned at \(String(format: "%.2f", launched)) s)")
        let rest = 40 - Date().timeIntervalSince(t0)
        if rest > 0 { watch("s01-launch", rest) }
        shot("home-at-40s")
        texts("home-at-40s")
        let bands = (1...10).map { app.descendants(matching: .any)["band-\($0)"].firstMatch.exists ? "\($0)" : "-" }
        say("bands present \(bands.joined(separator: ","))")
    }

    // MARK: 2. Home: scroll, three cards

    func test_t02_Home() {
        executionTimeAllowance = 1000
        toHome()
        mark("s02-scroll-to-bottom", 9)
        for _ in 0..<6 { swipeUpScreen(true); usleep(900_000) }
        watch("s02-scroll-to-bottom", 2)
        shot("home-bottom")
        texts("home-bottom")
        mark("s02-scroll-to-top", 8)
        for _ in 0..<7 { swipeDownScreen(true); usleep(700_000) }
        watch("s02-scroll-to-top", 2)
        shot("home-top-again")

        // The first card: the Still Point Gallery.
        openCard("Still Point Gallery", "s02-card1")
        readDown("s02-card1")
        if app.buttons["Back"].firstMatch.exists { readerBack("s02-card1-back") } else {
            mark("s02-card1-back-home-tab", 4); tab("Home").tap(); watch("s02-card1-back-home-tab", 3.7)
        }
        shot("s02-card1-back")

        openCard("Aldous Finch", "s02-finch")
        readDown("s02-finch")
        // On to the end of the essay, as a reader who keeps going (the end of a page is new code: brief, the lone rule).
        mark("s02-finch-to-end", 26, cap: 4)
        for _ in 0..<32 { swipeUpScreen(true); usleep(400_000) }
        sleep(2)
        shot("s02-finch-end")
        texts("s02-finch-end")
        readerBack("s02-finch-back")
        shot("s02-finch-back")

        openCard("Can Artificial Minds Feel", "s02-feel")
        readDown("s02-feel")
        // Step 3 goes on in this essay.
    }

    // MARK: 3. In an essay

    func test_t03_Essay() {
        executionTimeAllowance = 420
        if !app.buttons["Back"].firstMatch.exists { toHome(); openCard("Can Artificial Minds Feel", "s03-feel") }
        showBars()
        // Contents and a chapter jump.
        let c = app.buttons["Contents"].firstMatch
        if tapIt(c, "Contents") {
            mark("s03-contents-open", 3); watch("s03-contents-open", 2.7)
            shot("contents-open")
            func contentsRows() -> [(label: String, id: String, frame: CGRect)] {
                snaps([.button]).filter { !skip.contains($0.label) && $0.frame.width > 150 && $0.frame.minY > 60 && $0.frame.maxY < screenSize().height - 20 }
            }
            var rows = contentsRows()
            if rows.isEmpty {
                // The iPad shows Contents as a column already; the first tap hid it. Once more brings it back.
                say("contents: no rows after the tap, tapping Contents again")
                tapIt(c, "Contents again"); sleep(2); shot("contents-open-again"); rows = contentsRows()
            }
            say("contents rows: " + rows.map { "'\($0.label.prefix(50))' \(Int($0.frame.minY))" }.joined(separator: " | "))
            let pick = rows.first(where: { $0.label.localizedCaseInsensitiveContains("experiment") }) ?? (rows.count > 2 ? Optional(rows[2]) : rows.last)
            if let p = pick {
                say("contents jump to '\(p.label)'")
                mark("s03-contents-jump", 5); tapAt(p.frame); watch("s03-contents-jump", 4.7)
                shot("after-chapter-jump")
            }
        }
        // Text size up twice, down twice.
        for (i, w) in ["Larger", "Larger", "Smaller", "Smaller"].enumerated() {
            showBars()
            let more = app.buttons["More"].firstMatch
            guard tapIt(more, "More") else { continue }
            sleep(1)
            if i == 0 { shot("more-menu") }
            let b = app.buttons[w].firstMatch
            if tapIt(b, w, wait: 3) {
                mark("s03-text-\(i + 1)-\(w)", 4); watch("s03-text-\(i + 1)-\(w)", 3.7)
                shot("text-\(i + 1)-\(w)")
            } else { app.typeKey(XCUIKeyboardKey.escape, modifierFlags: []) ; tapPoint(screenSize().width / 2, screenSize().height / 2) }
        }
        // A link to an experiment.
        let link = app.links.matching(NSPredicate(format: "label CONTAINS[c] 'Mirror Search'")).firstMatch
        if bringIntoView(link, "experiment-link", tries: 30) {
            shot("experiment-link-in-view")
            mark("s03-experiment-open", 12)
            tapAt(link.frame)
            watch("s03-experiment-open", 11.7)
            shot("experiment-opened")
            texts("experiment-opened")
            // Play it for a minute: tap what it offers, scroll on.
            let t0 = Date()
            var tapped: Set<String> = []
            var n = 0
            while Date().timeIntervalSince(t0) < 50 {
                let bs = contentButtons().filter { !tapped.contains($0.label + "\(Int($0.frame.minY))") }
                if let b = bs.first {
                    tapped.insert(b.label + "\(Int(b.frame.minY))")
                    say("play tap '\(b.label.prefix(40))' at \(Int(b.frame.minY))")
                    tapAt(b.frame)
                } else { swipeUpScreen() }
                sleep(3)
                n += 1
                if n % 5 == 0 { shot("experiment-play-\(n)") }
            }
            shot("experiment-after-a-minute")
            readerBack("s03-experiment-back", 6)
            shot("essay-after-experiment")
            texts("essay-after-experiment")
        } else { shot("experiment-link-not-found") }
        readerBack("s03-essay-back", 5)
        shot("after-essay-back")
    }

    // MARK: 4. Gallery and the viewer

    func test_t04_Gallery() {
        executionTimeAllowance = 300
        toHome()
        let g = tab("Gallery")
        mark("s04-gallery-tab", 5); g.tap(); watch("s04-gallery-tab", 4.7)
        shot("gallery")
        mark("s04-gallery-scroll", 8)
        for _ in 0..<3 { swipeUpScreen(); usleep(1_200_000) }
        shot("gallery-scrolled")
        swipeDownScreen(); usleep(1_200_000)
        let s = screenSize()
        let cells = onScreen([.button]).filter { !skip.contains($0.label) && $0.id != "gallery-today" && $0.frame.minY > 120
            && $0.frame.maxY < s.height - 100 && $0.frame.width < s.width * 0.7 && $0.frame.height > 50 }
        say("gallery cells on screen \(cells.count): " + cells.prefix(4).map { "'\($0.label.prefix(30))'" }.joined(separator: ","))
        if let first = cells.first {
            mark("s04-viewer-open", 5); tapAt(first.frame); watch("s04-viewer-open", 4.7)
        } else {
            mark("s04-viewer-open-today", 5); tapIt(app.buttons["gallery-today"].firstMatch, "gallery-today"); watch("s04-viewer-open-today", 4.7)
        }
        shot("viewer-open")
        texts("viewer-open")
        for i in 1...3 {
            mark("s04-swipe-\(i)", 3); app.swipeLeft(); watch("s04-swipe-\(i)", 2.7)
            shot("viewer-swipe-\(i)")
        }
        // Zoom by double tap and out again, on the picture itself (4.6).
        let pics = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'viewer-picture-'")).allElementsBoundByIndex
        let cur = pics.first(where: { $0.frame.midX > 0 && $0.frame.midX < s.width })
        say("viewer pictures \(pics.count), current \(cur?.identifier ?? "none") \(cur?.frame ?? .zero)")
        if let p = cur {
            mark("s04-zoom-in", 3); p.doubleTap(); watch("s04-zoom-in", 2.7); shot("zoomed-in")
            mark("s04-zoom-out", 3); p.doubleTap(); watch("s04-zoom-out", 2.7); shot("zoomed-out")
        } else {
            mark("s04-zoom-in-centre", 3); app.doubleTap(); watch("s04-zoom-in-centre", 2.7); shot("zoomed-in")
            mark("s04-zoom-out-centre", 3); app.doubleTap(); watch("s04-zoom-out-centre", 2.7); shot("zoomed-out")
        }
        // Save to Photos, with the system's question answered as this install's plan says.
        if tapIt(app.buttons["More"].firstMatch, "viewer More") {
            sleep(1); shot("viewer-more-menu")
            if tapIt(app.buttons["Save to Photos"].firstMatch, "Save to Photos", wait: 3) {
                mark("s04-save", 8)
                let words = photosAnswer == "deny" ? ["Don"] : ["Allow"]
                let answered = answerAlert(words, timeout: 8)
                say("photos question answered: \(answered) (plan \(photosAnswer))")
                watch("s04-save", 2)
                shot("after-save")
                let st = app.staticTexts["viewer-status"].firstMatch
                say("viewer-status '\(st.exists ? st.label : "-")'")
                texts("after-save")
                // The app's own answer to a refusal (an alert of its own): read it, then Cancel, as he would.
                let own = app.alerts.firstMatch
                if own.waitForExistence(timeout: 3) {
                    let l = own.label
                    say("app alert after the Photos answer: '\(l)'")
                    shot("app-alert-after-photos")
                    let cancel = own.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Cancel' OR label == 'OK'")).firstMatch
                    if cancel.exists { mark("s04-app-alert-cancel", 3); cancel.tap(); watch("s04-app-alert-cancel", 2.7) }
                    shot("after-app-alert")
                }
            }
        }
        // Share twice in one session (4.6): judge the second.
        for k in 1...2 {
            guard tapIt(app.buttons["More"].firstMatch, "viewer More") else { break }
            sleep(1)
            if tapIt(app.buttons["Share"].firstMatch, "Share", wait: 3) {
                mark("s04-share-\(k)", 7); watch("s04-share-\(k)", 6.7)
                shot("share-\(k)")
                let close = app.buttons.matching(NSPredicate(format: "label == 'Close' AND identifier != 'viewer-close'")).firstMatch
                let dismiss = app.descendants(matching: .any)["PopoverDismissRegion"].firstMatch
                mark("s04-share-\(k)-close", 3)
                if close.exists && close.isHittable { say("share: its Close"); close.tap() } else if dismiss.exists {
                    say("share popover: the region outside it")
                    dismiss.tap()
                } else if screenSize().width > 700 {
                    say("share popover: a tap outside it, top left")
                    app.coordinate(withNormalizedOffset: CGVector(dx: 0.08, dy: 0.08)).tap()
                } else {
                    say("share sheet Close not found, pull down")
                    app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.98)))
                }
                watch("s04-share-\(k)-close", 2.7)
                shot("share-\(k)-closed")
            }
        }
        mark("s04-viewer-close", 4)
        tapIt(app.buttons["viewer-close"].firstMatch, "viewer-close")
        watch("s04-viewer-close", 3.7)
        shot("viewer-closed")
    }

    // MARK: 5. Search

    func searchFor(_ q: String) -> Bool {
        let f = app.textFields["search-field"].firstMatch
        if !f.exists {
            mark("s05-search-open-\(clean(q))", 3)
            tapIt(app.buttons["Search"].firstMatch, "Search")
            watch("s05-search-open-\(clean(q))", 2.7)
        }
        guard f.waitForExistence(timeout: 6) else { shot("no-search-field"); return false }
        f.tap(); usleep(500_000)
        let v = (f.value as? String) ?? ""
        if !v.isEmpty && v != f.placeholderValue { f.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: v.count + 2)) }
        // The whole word inside a marked window: typing to results (the video gives the settle; the test logs when it
        // first sees a result row and how long the typing itself took).
        let k = "s05-key-" + clean(q)
        mark(k, 6, cap: 8)
        let tk = Date()
        f.typeText(q)
        let typed = Date().timeIntervalSince(tk)
        let rows0 = app.buttons.matching(identifier: "search-row")
        var seen = -1.0
        while Date().timeIntervalSince(tk) < 5.5 { if rows0.count > 0 { seen = Date().timeIntervalSince(tk); break }; usleep(100_000) }
        say("\(k): typing took \(String(format: "%.2f", typed)) s; first result row seen \(String(format: "%.2f", seen)) s after typing began")
        watch(k, max(0.2, 5.7 - Date().timeIntervalSince(tk)))
        shot("search-" + clean(q))
        texts("search-" + clean(q))
        return true
    }

    func test_t05_Search() {
        executionTimeAllowance = 300
        toHome()
        for (i, q) in ["toddler", "Smallville experiment"].enumerated() {
            guard searchFor(q) else { continue }
            let rows = app.buttons.matching(identifier: "search-row").allElementsBoundByIndex
            say("search '\(q)' rows \(rows.count): " + rows.prefix(3).map { "'\($0.label.prefix(60))'" }.joined(separator: " | "))
            guard let r = rows.first else { continue }
            let label = "s05-result-\(i + 1)-open"
            mark(label, 9)
            if r.isHittable { r.tap() } else { tapAt(r.frame) }
            watch(label, 8.7)
            shot("result-\(i + 1)-landing")
            texts("result-\(i + 1)-landing")
            waitWhileLoading("s05-result-\(i + 1)")
            readerBack("s05-result-\(i + 1)-back", 7)
            shot("result-\(i + 1)-after-back")
            // Back from a result returns to the search with its results (new code).
            let fv = app.textFields["search-field"].firstMatch
            say("after Back from result \(i + 1): search field \(fv.exists ? "'\((fv.value as? String) ?? "")'" : "absent"), rows \(app.buttons.matching(identifier: "search-row").count)")
            texts("result-\(i + 1)-after-back")
        }
        let done = app.buttons["Done"].firstMatch
        if done.exists && done.isHittable { mark("s05-search-done", 3); done.tap(); watch("s05-search-done", 2.7) }
        shot("search-closed")
    }

    // MARK: 6. Latest and Experiments

    func test_t06_Lists() {
        executionTimeAllowance = 240
        toHome()
        mark("s06-latest-tab", 4); tab("Latest").tap(); watch("s06-latest-tab", 3.7)
        shot("latest")
        let s = screenSize()
        let all = contentButtons()
        say("latest buttons: " + all.prefix(8).map { "'\($0.label.prefix(40))' \(Int($0.frame.minX)),\(Int($0.frame.minY)) \(Int($0.frame.width))x\(Int($0.frame.height))" }.joined(separator: " | "))
        var rows = all.filter { $0.frame.width > min(s.width * 0.4, 300) && $0.frame.height >= 44 }
        if rows.isEmpty {
            rows = snaps([.button, .cell, .other]).filter { !skip.contains($0.label) && $0.label.count > 12 && $0.frame.minY > 110
                && $0.frame.maxY < s.height - 90 && $0.frame.width > min(s.width * 0.4, 300) && $0.frame.height >= 44 && $0.frame.height < s.height * 0.5 }
        }
        say("latest rows: " + rows.prefix(4).map { "'\($0.label.prefix(50))'" }.joined(separator: " | "))
        if let r = rows.first {
            mark("s06-latest-open", 8); tapAt(r.frame); watch("s06-latest-open", 7.7)
            shot("latest-opened")
            readerBack("s06-latest-back", 4)
            shot("latest-after-back")
        }
        mark("s06-experiments-tab", 4); tab("Experiments").tap(); watch("s06-experiments-tab", 3.7)
        shot("experiments")
        let e = app.buttons.matching(NSPredicate(format: "label BEGINSWITH '1. '")).firstMatch
        if bringIntoView(e, "experiment-1") {
            mark("s06-experiment-open", 12); e.tap(); watch("s06-experiment-open", 11.7)
            shot("experiment-opened")
            texts("experiment-opened")
            let close = app.buttons["Close"].firstMatch
            mark("s06-experiment-close", 4)
            if close.exists && close.isHittable { close.tap() } else { readerBackOrSwipe() }
            watch("s06-experiment-close", 3.7)
            shot("experiment-closed")
        }
    }

    func readerBackOrSwipe() {
        let b = app.buttons["Back"].firstMatch
        if b.exists && b.isHittable { b.tap() } else { swipeDownScreen(true) }
    }

    // MARK: 7. Settings

    func openSettings(_ label: String) {
        mark(label, 3)
        tapIt(app.buttons["Settings"].firstMatch, "Settings")
        watch(label, 2.7)
    }

    func test_t07_Settings() {
        executionTimeAllowance = 360
        toHome()
        openSettings("s07-settings-open")
        shot("settings-top")
        texts("settings-top")
        swipeUpScreen(); sleep(1); shot("settings-down")
        texts("settings-down")
        // No swipe down here: on a sheet it closes the sheet.
        // Privacy policy, read, and back.
        let pp = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Privacy policy'")).firstMatch
        if !pp.waitForExistence(timeout: 3) { say("Privacy policy row not found; Settings open: \(app.buttons["Done"].exists)") }
        if pp.exists {
            mark("s07-privacy-open", 10); tapIt(pp, "Privacy policy", wait: 1); watch("s07-privacy-open", 9.7)
            shot("privacy-open")
            readDown("s07-privacy", screens: 2)
            readerBack("s07-privacy-back", 5)
            shot("privacy-after-back")
            texts("privacy-after-back")
        }
        if !app.buttons["Privacy policy"].firstMatch.exists { openSettings("s07-settings-reopen") }
        // Every other row once.
        for w in ["Larger", "Smaller"] {
            if tapIt(app.buttons[w].firstMatch, "settings \(w)", wait: 3) { sleep(1); shot("settings-text-\(w)") }
        }
        let keep = app.buttons["Keep"].firstMatch
        if tapIt(keep, "Keep (the gallery's pictures)", wait: 3) {
            mark("s07-keep", 6); watch("s07-keep", 5.7)
            shot("settings-after-keep")
            texts("settings-after-keep")
        }
        let about = app.buttons["About Artificial Minds"].firstMatch
        if about.waitForExistence(timeout: 3) {
            mark("s07-about-open", 14); tapIt(about, "About Artificial Minds", wait: 1); watch("s07-about-open", 13.7)
            shot("about-open")
            waitWhileLoading("s07-about")
            readerBack("s07-about-back", 5)
            shot("about-after-back")
        }
        // The Privacy policy a second time in the session (step 7, row 03: it once stayed white on the iPhone).
        if !app.buttons["Privacy policy"].firstMatch.exists { openSettings("s07-settings-reopen-3") }
        let pp2 = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Privacy policy'")).firstMatch
        if pp2.waitForExistence(timeout: 3) {
            mark("s07-privacy-open-2", 10); tapIt(pp2, "Privacy policy again", wait: 1); watch("s07-privacy-open-2", 9.7)
            shot("privacy-open-2")
            texts("privacy-open-2")
            readerBack("s07-privacy-back-2", 4)
        }
        if !app.buttons["Send a message"].firstMatch.exists { openSettings("s07-settings-reopen-2") }
        if tapIt(app.buttons["Send a message"].firstMatch, "Send a message", wait: 3) {
            mark("s07-send-message", 5); watch("s07-send-message", 4.7)
            say("after Send a message: app state \(app.state.rawValue) (4 = foreground), Safari state \(safari.state.rawValue)")
            shot("after-send-a-message")
            if app.state != .runningForeground { app.activate(); sleep(2); shot("returned-after-send-a-message") }
        }
        let done = app.buttons["Done"].firstMatch
        if done.exists && done.isHittable { mark("s07-settings-done", 3); done.tap(); watch("s07-settings-done", 2.7) }
        shot("settings-closed")
    }

    // MARK: 8. Rotation

    func turn(_ label: String) {
        texts(label + "-before-turn")
        mark(label + "-landscape", 4)
        XCUIDevice.shared.orientation = .landscapeLeft
        watch(label + "-landscape", 3.7)
        shot(label + "-landscape")
        texts(label + "-landscape")
        mark(label + "-portrait", 4)
        XCUIDevice.shared.orientation = .portrait
        watch(label + "-portrait", 3.7)
        shot(label + "-portrait-again")
        texts(label + "-portrait-again")
    }

    func test_t08_Rotation() {
        executionTimeAllowance = 300
        toHome()
        turn("s08-home")
        openCard("Aldous Finch", "s08-finch")
        readDown("s08-finch", screens: 2)
        turn("s08-essay")
        readerBack("s08-essay-back", 4)
        mark("s08-gallery-tab", 3); tab("Gallery").tap(); watch("s08-gallery-tab", 2.7)
        let s = screenSize()
        let cells = onScreen([.button]).filter { !skip.contains($0.label) && $0.id != "gallery-today" && $0.frame.minY > 120
            && $0.frame.maxY < s.height - 100 && $0.frame.width < s.width * 0.7 && $0.frame.height > 50 }
        if let c = cells.dropFirst(2).first ?? cells.first {
            mark("s08-viewer-open", 4); tapAt(c.frame); watch("s08-viewer-open", 3.7)
            turn("s08-viewer")
            mark("s08-viewer-close", 3); tapIt(app.buttons["viewer-close"].firstMatch, "viewer-close"); watch("s08-viewer-close", 2.7)
        }
        XCUIDevice.shared.orientation = .portrait
        shot("rotation-done")
    }

    // MARK: 9. Background and quit

    func test_t09_BackgroundAndQuit() {
        executionTimeAllowance = 260
        toHome()
        openCard("Can Artificial Minds Feel", "s09-feel")
        readDown("s09-feel", screens: 4)
        shot("before-background")
        texts("before-background")
        mark("s09-to-background", 2)
        XCUIDevice.shared.press(.home)
        sleep(10)
        mark("s09-foreground", 6)
        app.activate()
        watch("s09-foreground", 5.7)
        shot("after-10s-in-background")
        texts("after-10s-in-background")
        // Quit as the app switcher does: the app goes to the background, then it is ended.
        XCUIDevice.shared.press(.home)
        sleep(3)
        app.terminate()
        say("terminated, state \(app.state.rawValue)")
        sleep(2)
        mark("s09-relaunch", 30, cap: 16)
        app.launch()
        watch("s09-relaunch", 29)
        shot("after-quit-and-launch")
        texts("after-quit-and-launch")
        // A second quit right after the return, online, with no touch in between: is the place still kept?
        XCUIDevice.shared.press(.home)
        sleep(3)
        app.terminate()
        sleep(2)
        mark("s09-relaunch-2", 30, cap: 10)
        app.launch()
        watch("s09-relaunch-2", 29)
        shot("after-second-quit-and-launch")
        texts("after-second-quit-and-launch")
    }

    // MARK: 10. No network (second launch with -uiTestingOffline)

    func test_t10_Offline() {
        executionTimeAllowance = 300
        // A quit as the owner makes it: to the Home Screen first, then away from the app switcher.
        say("t10 starts on: " + (app.buttons["Back"].firstMatch.exists ? "a reader" : "no reader"))
        XCUIDevice.shared.press(.home)
        sleep(3)
        app.terminate()
        sleep(2)
        app.launchArguments = ["-uiTestingOffline"]
        mark("s10-offline-launch", 30, cap: 16)
        app.launch()
        watch("s10-offline-launch", 29)
        shot("offline-launch")
        texts("offline-launch")
        toHome()
        shot("offline-home")
        texts("offline-home")
        openCard("Who Learns Faster", "s10-toddler")
        readDown("s10-toddler", screens: 2)
        readerBack("s10-toddler-back", 4)
        mark("s10-gallery-tab", 5); tab("Gallery").tap(); watch("s10-gallery-tab", 4.7)
        shot("offline-gallery")
        texts("offline-gallery")
        let s = screenSize()
        let cells = onScreen([.button]).filter { !skip.contains($0.label) && $0.id != "gallery-today" && $0.frame.minY > 120
            && $0.frame.maxY < s.height - 100 && $0.frame.width < s.width * 0.7 && $0.frame.height > 50 }
        if let c = cells.dropFirst(4).first ?? cells.first {
            mark("s10-viewer-open", 6); tapAt(c.frame); watch("s10-viewer-open", 5.7)
            shot("offline-picture")
            texts("offline-picture")
            mark("s10-viewer-swipe", 4); app.swipeLeft(); watch("s10-viewer-swipe", 3.7)
            shot("offline-picture-next")
            mark("s10-viewer-close", 3); tapIt(app.buttons["viewer-close"].firstMatch, "viewer-close"); watch("s10-viewer-close", 2.7)
        }
        shot("offline-done")
    }
}
