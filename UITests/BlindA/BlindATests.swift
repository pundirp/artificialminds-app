import XCTest
import UIKit

/// Blind tester A: the whole app on an iPhone at the default text size, portrait and landscape.
final class BlindATests: BlindABase {

    let cards: [(Int, String)] = [(1, "Still Point"), (2, "Can Artificial Minds Feel"), (3, "Who Learns Faster"), (4, "A Likely Story"),
                                  (5, "A Talking Machine"), (6, "Who Killed Aldous Finch"), (7, "The AI-Future Canon"),
                                  (8, "Your Order Is on the Truck"), (9, "Folding a Protein"), (10, "Same Camera")]

    // MARK: Home

    func test05_FirstLaunchAndHome() {
        app.launchArguments += ["-uiTestingFreshFolder"]
        app.launch()
        shot("first-00")
        usleep(500_000); shot("first-05")
        sleep(1); shot("first-15")
        _ = tab("Home").waitForExistence(timeout: 40)
        shot("first-home")
        sleep(3)
        shot("home")
        tree("home")
        audit("home")
        // The introduction's close.
        let close = app.buttons["Close"].firstMatch
        if close.exists {
            close.tap(); usleep(300_000); shot("intro-closing"); sleep(2); shot("intro-closed")
        } else { note("intro", "no Close on home") }
        for (n, t) in cards {
            if scrollAndTap(t, max: 10) {
                usleep(300_000); shot(String(format: "card%02d-opening", n))
                sleep(2); shot(String(format: "card%02d-open", n))
            } else { note(String(format: "card%02d-missing", n), "no band containing \(t)") }
        }
        tree("home-after-cards")
        // The end of Home.
        _ = scrollToEnd(20, on: app)
        shot("home-end")
        // Back to the top and part-way, then turn.
        for _ in 0..<6 { app.swipeDown(velocity: .fast) }
        sleep(1)
        if scrollAndTap("A Talking Machine") { sleep(2) }
        app.swipeUp(velocity: .slow)
        sleep(1)
        shot("home-partway")
        rotate(.landscapeLeft); shot("home-partway-landscape"); audit("home-landscape")
        app.swipeUp(velocity: .slow); sleep(1); shot("home-landscape-scrolled")
        rotate(.landscapeRight); shot("home-landscape-right")
        rotate(.portrait); shot("home-partway-portrait-again")
        // Read from a card, then back.
        let read = app.buttons.matching(NSPredicate(format: "label == 'Read'")).firstMatch
        if read.exists && read.isHittable {
            read.tap(); usleep(300_000); shot("card-read-cover"); waitShown(); shot("card-read-page")
            readerBack(); shot("home-after-back")
        } else { note("read-missing", "no hittable Read button") }
        let also = button(containing: "Also in this project")
        if also.exists && also.isHittable {
            also.tap(); sleep(2); shot("also-in-project"); tree("also-in-project")
            let back = app.navigationBars.buttons.firstMatch
            if back.exists && back.isHittable { back.tap(); sleep(1) } else { edgeSwipeBack() }
            shot("also-back")
        } else { note("also-missing", "no hittable Also in this project") }
        // Card 1: Open the gallery.
        for _ in 0..<8 { app.swipeDown(velocity: .fast) }
        if scrollAndTap("Still Point") {
            sleep(2)
            let g = button(containing: "Open the gallery")
            if g.exists && g.isHittable { g.tap(); sleep(3); shot("card1-open-gallery") } else { note("open-gallery-missing", "no Open the gallery") }
        }
        tab("Home").tap(); sleep(2); shot("home-return")
        let cont = button(containing: "Continue reading")
        note("continue-reading", "Continue reading present: \(cont.exists) label: \(cont.exists ? cont.label : "")")
    }

    // MARK: Tabs

    func test06_Tabs() {
        launch()
        for name in ["Latest", "Gallery", "Experiments"] {
            tab(name).tap()
            sleep(4)
            shot("\(name)-top")
            tree(name)
            audit(name)
            var i = 0
            var last = Data()
            while i < 25 {
                app.swipeUp(velocity: .slow)
                usleep(800_000)
                let d = XCUIScreen.main.screenshot().pngRepresentation
                if d == last { break }
                last = d
                shot("\(name)-scroll-\(i)")
                if i == 1 {
                    rotate(.landscapeLeft); shot("\(name)-partway-landscape")
                    if name == "Latest" { audit("Latest-landscape") }
                    rotate(.portrait); shot("\(name)-partway-portrait-again")
                }
                i += 1
            }
            shot("\(name)-end")
            rotate(.landscapeLeft); shot("\(name)-end-landscape"); rotate(.portrait)
            // Tapping the tab again: back to the top?
            tab(name).tap(); sleep(2); shot("\(name)-tab-tapped-again")
        }
        // The essay row at the top of Experiments.
        tab("Experiments").tap(); sleep(1)
        for _ in 0..<6 { app.swipeDown(velocity: .fast) }
        let essay = button(containing: "Can Artificial Minds Feel")
        if essay.exists && essay.isHittable { essay.tap(); waitShown(); shot("experiments-essay-row-opens"); readerBack(); shot("experiments-after-back") }
        // Switch tabs mid-scroll and return: is the place kept?
        tab("Latest").tap(); sleep(1)
        app.swipeUp(velocity: .slow); app.swipeUp(velocity: .slow); sleep(1); shot("latest-before-switch")
        tab("Gallery").tap(); sleep(2); tab("Latest").tap(); sleep(2); shot("latest-after-switch")
    }

    // MARK: Reader

    /// Opens a piece, records its cover, page, contents (first, middle, last), rotation, menus, the end.
    func readPiece(_ key: String, _ title: String, external: String? = nil, figuresSwipes: Int = 0) {
        guard openFromLatest(title) else { note("\(key)-missing", "no row containing \(title) in Latest"); return }
        usleep(250_000); shot("\(key)-cover")
        usleep(500_000); shot("\(key)-cover-2")
        let ok = waitShown()
        shot("\(key)-page")
        note("\(key)-trace", (app.staticTexts["reader-trace"].exists ? app.staticTexts["reader-trace"].label : "") + "\nshown: \(ok)")
        if key == "feel" { audit("\(key)-page") }
        rotate(.landscapeLeft); shot("\(key)-top-landscape"); rotate(.portrait)
        // Part-way, then turn: is the place kept?
        for _ in 0..<3 { web.swipeUp(velocity: .slow) }
        sleep(1); shot("\(key)-partway")
        rotate(.landscapeLeft); shot("\(key)-partway-landscape")
        rotate(.portrait); shot("\(key)-partway-portrait-again")
        // Figures and tables: several screens.
        for i in 0..<figuresSwipes { web.swipeUp(velocity: .slow); sleep(1); shot("\(key)-screen-\(i)") }
        // The More menu, Larger and Smaller.
        let more = app.buttons["More"].firstMatch
        if !(more.exists && more.isHittable) { web.swipeDown(velocity: .slow); sleep(1); shot("\(key)-bars-back") }
        if more.exists && more.isHittable {
            more.tap(); sleep(1); shot("\(key)-more-menu")
            let larger = app.buttons["Larger"].firstMatch
            if larger.exists { larger.tap(); sleep(2); shot("\(key)-larger") }
            if !(more.exists && more.isHittable) { web.swipeDown(velocity: .slow); sleep(1); shot("\(key)-bars-after-larger") }
            if more.exists && more.isHittable {
                more.tap(); sleep(1)
                let smaller = app.buttons["Smaller"].firstMatch
                if smaller.exists { smaller.tap(); sleep(2); shot("\(key)-smaller") }
            } else { note("\(key)-more-gone-after-larger", "More not hittable after Larger") }
        } else { note("\(key)-more-missing", "More not hittable") }
        // Share.
        let share = app.buttons["Share"].firstMatch
        if !(share.exists && share.isHittable) { web.swipeDown(velocity: .slow); sleep(1) }
        if share.exists && share.isHittable {
            share.tap(); sleep(3); shot("\(key)-share-sheet"); dismissShareSheet(); shot("\(key)-after-share")
        }
        // Contents: first, middle and last.
        if openContents() {
            shot("\(key)-contents")
            let rows = contentsRows()
            note("\(key)-contents-rows", rows.joined(separator: "\n"))
            if key == "feel" { audit("\(key)-contents") }
            rotate(.landscapeLeft); shot("\(key)-contents-landscape"); rotate(.portrait)
            if !rows.isEmpty {
                let picks = [rows.first!, rows[rows.count / 2], rows.last!]
                for (j, r) in picks.enumerated() {
                    if j > 0 { _ = openContents() }
                    if tapContentsRow(r) {
                        usleep(400_000); shot("\(key)-chapter-\(j)-moving")
                        sleep(2); shot("\(key)-chapter-\(j)")
                    } else { note("\(key)-chapter-\(j)-not-tapped", r); pullDown(fromY: 0.35) }
                    if j == 0, let ext = external { followExternal(key, ext) }
                }
            } else {
                pullDown(fromY: 0.35); shot("\(key)-contents-pulled-down")
            }
        } else { note("\(key)-no-contents", "no Contents button") }
        // The very end, and what sits there.
        let n = scrollToEnd(90)
        shot("\(key)-end")
        note("\(key)-end", "swipes: \(n)\nlinks:\n" + describe(onScreen([.link, .button])))
        rotate(.landscapeLeft); shot("\(key)-end-landscape"); rotate(.portrait); shot("\(key)-end-portrait-again")
        let links = onScreen([.link], under: web)
        if let last = links.last {
            note("\(key)-end-tap", last.label)
            tapAt(last.frame)
            afterLeaving("\(key)-end-link")
            shot("\(key)-end-link-in-app")
        }
        // Back by edge swipe, then by the button.
        edgeSwipeBack(); shot("\(key)-after-edge-swipe")
        if app.buttons["Back"].exists || app.webViews.count > 0 { readerBack() }
        shot("\(key)-back-in-latest")
        // Open again: is the place kept?
        if scrollAndTap(title, max: 4) { waitShown(); shot("\(key)-reopened"); readerBack() }
    }

    func followExternal(_ key: String, _ label: String) {
        let link = web.links.matching(NSPredicate(format: "label CONTAINS[c] %@", label)).firstMatch
        for _ in 0..<12 {
            if link.exists && link.isHittable { break }
            web.swipeUp(velocity: .slow)
        }
        guard link.exists && link.isHittable else { note("\(key)-external-missing", label); return }
        shot("\(key)-external-before")
        link.tap()
        afterLeaving("\(key)-external")
    }

    func test03_ReaderLongest() {
        launch()
        readPiece("order", "Your Order Is on the Truck", external: "Air Canada")
        tab("Home").tap(); sleep(2); shot("home-continue-reading")
    }

    func test04_ReaderChapters() {
        launch()
        readPiece("feel", "Can Artificial Minds Feel", external: "gutenberg")
    }

    func test01f_ReaderStory() {
        launch()
        readPiece("finch", "Who Killed Aldous Finch")
    }

    func test01g_ReaderFigures() {
        launch()
        readPiece("fold", "Folding a Protein", figuresSwipes: 6)
        readPiece("attention", "How Attention Works", figuresSwipes: 6)
        guard openFromLatest("The AI-Future Canon") else { return }
        waitShown(); shot("canon-page")
        for i in 0..<6 { web.swipeUp(velocity: .slow); sleep(1); shot("canon-screen-\(i)") }
        rotate(.landscapeLeft); shot("canon-landscape"); rotate(.portrait)
        _ = scrollToEnd(90); shot("canon-end")
        readerBack()
        guard openFromLatest("Same Camera") else { return }
        waitShown(); shot("lora-page")
        for i in 0..<4 { web.swipeUp(velocity: .slow); sleep(1); shot("lora-screen-\(i)") }
        _ = scrollToEnd(90); shot("lora-end")
        readerBack()
    }

    // MARK: Experiments

    let skipWeb: Set<String> = ["Menu", "Site menu", "Share this page", "All 12 articles", "Close", "Copy link", "More options", ""]

    func tapWebButtons(_ key: String, max: Int = 6) {
        let list = onScreen([.button], under: web).filter { !skipWeb.contains($0.label) }
        note("\(key)-web-buttons", describe(list))
        for (i, b) in list.prefix(max).enumerated() {
            tapAt(b.frame); sleep(2); shot("\(key)-tapped-\(i)")
        }
    }

    func tapNamed(_ key: String, _ label: String, wait: UInt32 = 2) -> Bool {
        for _ in 0..<10 {
            if let b = onScreen([.button], under: web).first(where: { $0.label == label }) {
                tapAt(b.frame); sleep(wait); shot("\(key)-\(label.replacingOccurrences(of: " ", with: "_"))"); return true
            }
            web.swipeUp(velocity: .slow); usleep(500_000)
        }
        note("\(key)-no-\(label)", "not found"); return false
    }

    func test01b_Experiments() {
        launch()
        let list: [(String, String)] = [("mirror", "Mirror"), ("human", "Human or Machine"), ("grammar", "Grammar Trap"),
                                        ("light", "Light Begins"), ("stitched", "Stitched Movie")]
        for (k, t) in list {
            tab("Experiments").tap(); sleep(1)
            guard scrollAndTap(t) else { note("\(k)-missing", t); continue }
            usleep(500_000); shot("\(k)-opening")
            sleep(6); shot("\(k)-open")
            if k == "human" { audit("\(k)-open") }
            switch k {
            case "mirror":
                if tapNamed(k, "Begin", wait: 5) {
                    for s in 0..<6 { sleep(15); shot("mirror-running-\(s)") }
                    let field = web.textFields.firstMatch
                    if field.waitForExistence(timeout: 10) {
                        for _ in 0..<6 { if field.isHittable { break }; web.swipeUp(velocity: .slow) }
                        field.tap(); sleep(1); shot("mirror-keyboard")
                        field.typeText("Nobody was there to find."); sleep(1); shot("mirror-typed")
                        _ = tapNamed(k, "File it", wait: 3)
                    } else { note("mirror-no-field", "") }
                }
            case "human":
                var answered = 0
                for round in 0..<25 where answered < 10 {
                    let bs = onScreen([.button], under: web).filter { $0.label == "Human" || $0.label == "Machine" }
                    if let b = bs.first {
                        tapAt(bs.count > 1 && answered % 2 == 1 ? bs[1].frame : b.frame)
                        answered += 1; sleep(1)
                        if answered % 3 == 0 { shot("human-answered-\(answered)") }
                    } else { web.swipeUp(velocity: .slow); if round % 4 == 3 { shot("human-scrolled-\(round)") } }
                }
                shot("human-answered-all")
                _ = tapNamed(k, "Reveal anyway", wait: 3)
            case "stitched":
                _ = tapNamed(k, "Start the flicker", wait: 2)
                shot("stitched-flicker-1"); sleep(2); shot("stitched-flicker-2")
                _ = tapNamed(k, "Pause")
                _ = tapNamed(k, "Swap with no blank")
                _ = tapNamed(k, "Close the gaps", wait: 3)
            default:
                tapWebButtons(k)
                for i in 0..<3 { web.swipeUp(velocity: .slow); sleep(1); shot("\(k)-screen-\(i)"); tapWebButtons("\(k)-s\(i)", max: 3) }
            }
            rotate(.landscapeLeft); shot("\(k)-landscape"); rotate(.portrait); shot("\(k)-portrait-again")
            let share = app.buttons["Share"].firstMatch
            if share.exists && share.isHittable { share.tap(); sleep(3); shot("\(k)-share"); dismissShareSheet() }
            let n = scrollToEnd(40)
            shot("\(k)-end")
            note("\(k)-end", "swipes \(n)\n" + describe(onScreen([.link, .button])))
            if k == "mirror" || k == "light" {
                if let back = onScreen([.link], under: web).first(where: { $0.label.contains("Back to the essay") }) {
                    tapAt(back.frame); sleep(5); shot("\(k)-back-to-essay-landed")
                    afterLeaving("\(k)-back-to-essay")
                }
            }
            if k == "mirror" {
                pullDown(fromY: 0.08); shot("\(k)-pulled-down")
            }
            let close = app.buttons["Close"].firstMatch
            if close.exists && close.isHittable { close.tap(); sleep(2) }
            if app.buttons["Back"].exists && app.buttons["Back"].isHittable { readerBack() }
            shot("\(k)-closed")
        }
    }

    // MARK: Picture viewer

    let notPictures: Set<String> = ["Settings", "Search", "Home", "Latest", "Gallery", "Experiments", ""]

    func gridButtons() -> [(label: String, frame: CGRect)] {
        let size = screenSize()
        return snaps([.button]).filter { !notPictures.contains($0.label) && !$0.label.hasPrefix("Today") && $0.frame.minY > 100 && $0.frame.maxY < size.height - 90 && $0.frame.width > 40 }
    }

    func viewerTour(_ key: String, deep: Bool) {
        shot("\(key)-viewer")
        if deep {
            tree("\(key)-viewer"); audit("\(key)-viewer")
            rotate(.landscapeLeft); shot("\(key)-viewer-landscape"); audit("\(key)-viewer-landscape"); rotate(.portrait)
            let info = app.buttons["About this picture"].firstMatch
            if info.exists { info.tap(); sleep(1); shot("\(key)-info-open"); rotate(.landscapeLeft); shot("\(key)-info-landscape"); rotate(.portrait); info.tap(); sleep(1); shot("\(key)-info-closed") }
            else { note("\(key)-no-info", "") }
            let more = app.buttons["More"].firstMatch
            if more.exists {
                more.tap(); sleep(1); shot("\(key)-more-menu")
                if app.buttons["Copy link"].exists { app.buttons["Copy link"].tap(); sleep(1); shot("\(key)-copied") }
                more.tap(); sleep(1)
                if app.buttons["Share"].exists { app.buttons["Share"].firstMatch.tap(); sleep(3); shot("\(key)-share");  dismissShareSheet(); shot("\(key)-after-share") }
                more.tap(); sleep(1)
                if app.buttons["Save to Photos"].exists {
                    app.buttons["Save to Photos"].tap(); sleep(3); shot("\(key)-save-asked")
                    let alert = springboard.alerts.firstMatch
                    if alert.exists {
                        note("\(key)-save-alert", alert.debugDescription)
                        let allow = alert.buttons.matching(NSPredicate(format: "label CONTAINS 'Allow' AND NOT (label CONTAINS 'Don')")).firstMatch
                        if allow.exists { allow.tap() }
                    } else { app.tap() }
                    usleep(500_000); shot("\(key)-saved-0"); sleep(2); shot("\(key)-saved-2")
                }
            }
            // Zoom.
            let pic = app.images.firstMatch
            let centre = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.4))
            centre.doubleTap(); sleep(1); shot("\(key)-double-tap")
            centre.doubleTap(); sleep(1)
            if pic.exists { pic.pinch(withScale: 2.5, velocity: 2); sleep(1); shot("\(key)-pinched"); pic.pinch(withScale: 0.4, velocity: -2); sleep(1) }
        }
        app.swipeLeft(); sleep(2); shot("\(key)-swiped-left")
        app.swipeRight(); sleep(2); shot("\(key)-swiped-right")
        let next = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Picture '")).allElementsBoundByIndex
        note("\(key)-arrows", next.map { $0.label }.joined(separator: ", "))
        if let last = next.last { last.tap(); sleep(2); shot("\(key)-arrow-tapped") }
    }

    func test01c_Viewer() {
        launch()
        tab("Gallery").tap(); sleep(4)
        let today = app.buttons["gallery-today"].firstMatch
        if today.exists { today.tap(); sleep(3); viewerTour("today", deep: false); app.buttons["Close"].firstMatch.tap(); sleep(2) }
        // First picture of the grid.
        for _ in 0..<3 { app.swipeUp(velocity: .slow) }
        sleep(1); shot("grid-first-row")
        var g = gridButtons()
        note("grid-buttons-1", describe(g))
        if let first = g.first { tapAt(first.frame); sleep(3); viewerTour("first", deep: true); pullDown(fromY: 0.2); shot("first-pulled-down")
            if app.buttons["Close"].exists && app.buttons["Close"].isHittable { app.buttons["Close"].tap(); sleep(2) } }
        // The middle.
        for _ in 0..<8 { app.swipeUp(velocity: .fast) }
        sleep(2); shot("grid-middle")
        g = gridButtons()
        if !g.isEmpty { tapAt(g[g.count / 2].frame); sleep(3); viewerTour("middle", deep: false); app.buttons["Close"].firstMatch.tap(); sleep(2) }
        // The last.
        _ = scrollToEnd(40, on: app)
        shot("grid-end")
        rotate(.landscapeLeft); shot("grid-end-landscape"); rotate(.portrait)
        g = gridButtons()
        note("grid-buttons-end", describe(g))
        if let last = g.last { tapAt(last.frame); sleep(3); shot("last-viewer"); app.swipeLeft(); sleep(2); shot("last-swiped-past-end")
            rotate(.landscapeLeft); shot("last-landscape"); rotate(.portrait); app.buttons["Close"].firstMatch.tap(); sleep(2) }
        shot("grid-after-close")
    }

    // MARK: Search

    func test01d_Search() {
        launch()
        app.buttons["Search"].firstMatch.tap()
        sleep(2); shot("search-open"); tree("search-open"); audit("search-open")
        let field = app.textFields["search-field"]
        field.tap(); sleep(1); shot("search-keyboard")
        for (i, ch) in "toddler".enumerated() {
            field.typeText(String(ch)); usleep(700_000); shot("search-letter-\(i)")
        }
        note("search-toddler", describe(snaps([.staticText]).filter { $0.label.contains("result") }))
        field.typeText("\n"); sleep(2)
        let tip = app.buttons["Continue"]
        if tip.exists { shot("search-tip"); tip.tap(); sleep(1) }
        shot("search-toddler-submitted"); tree("search-toddler-submitted")
        // Scroll the results with the keyboard down.
        app.swipeUp(velocity: .slow); sleep(1); shot("search-results-scrolled")
        rotate(.landscapeLeft); shot("search-landscape"); audit("search-landscape"); rotate(.portrait)
        // A result lands where?
        let rows = app.buttons.matching(identifier: "search-row")
        if rows.count > 0 {
            let r = rows.element(boundBy: min(2, rows.count - 1))
            note("search-row-tapped", r.label)
            r.tap(); waitShown(); sleep(2); shot("search-landed")
            readerBack(); shot("search-after-back")
        }
        // Clear and other queries.
        func clear() {
            let c = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'clear'")).firstMatch
            if c.exists && c.isHittable { c.tap() } else {
                field.tap(); field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 30))
            }
            sleep(1)
        }
        if field.exists {
            clear(); shot("search-cleared")
            field.tap(); field.typeText("thermostat"); sleep(2); shot("search-one")
            clear(); field.tap(); field.typeText("zqxjvw"); sleep(2); shot("search-zero"); tree("search-zero")
            clear(); field.tap(); field.typeText("attention"); sleep(2); shot("search-many-keyboard")
            rotate(.landscapeLeft); shot("search-many-keyboard-landscape"); rotate(.portrait)
            let r = app.buttons.matching(identifier: "search-row").firstMatch
            if r.exists && r.isHittable { note("search-many-first", r.label); r.tap(); waitShown(); shot("search-many-landed"); readerBack() }
            shot("search-state-after-return")
            let done = app.buttons["Done"].firstMatch
            if done.exists { done.tap(); sleep(2); shot("search-done") }
        }
        // Pull down to dismiss.
        app.buttons["Search"].firstMatch.tap(); sleep(2); shot("search-reopened")
        app.swipeDown(velocity: .slow)
        pullDown(fromY: 0.1); shot("search-pulled-down")
        // From another tab, too.
        tab("Gallery").tap(); sleep(2)
        app.buttons["Search"].firstMatch.tap(); sleep(2); app.textFields["search-field"].tap(); app.textFields["search-field"].typeText("stone"); sleep(2); shot("search-from-gallery")
        let pr = app.buttons.matching(identifier: "search-row").allElementsBoundByIndex
        note("search-stone-rows", pr.map { $0.label }.joined(separator: "\n"))
    }

    // MARK: Settings

    func test01e_Settings() {
        launch()
        app.buttons["Settings"].firstMatch.tap()
        sleep(2); shot("settings"); tree("settings"); audit("settings")
        rotate(.landscapeLeft); shot("settings-landscape"); rotate(.portrait)
        for l in ["Larger", "Larger", "Smaller"] { let b = app.buttons[l].firstMatch; if b.exists { b.tap(); usleep(600_000); shot("settings-\(l)") } }
        app.swipeUp(velocity: .slow); sleep(1); shot("settings-scrolled"); tree("settings-scrolled")
        let skip: Set<String> = ["Done", "Keep", "Remove", "Stop", "Larger", "Smaller", "Home", "Latest", "Gallery", "Experiments", "Settings", "Search", ""]
        let labels = snaps([.button]).map { $0.label }.filter { !skip.contains($0) }
        note("settings-rows", labels.joined(separator: "\n"))
        for (i, l) in labels.enumerated() {
            let b = app.buttons[l].firstMatch
            for _ in 0..<3 { if b.isHittable { break }; app.swipeUp(velocity: .slow) }
            guard b.exists && b.isHittable else { continue }
            b.tap(); sleep(2)
            if app.state != .runningForeground || safari.state == .runningForeground {
                afterLeaving("settings-row-\(i)")
            } else {
                shot("settings-row-\(i)")
                _ = scrollToEnd(12, on: app); shot("settings-row-\(i)-end")
                let back = app.navigationBars.buttons.firstMatch
                if back.exists && back.isHittable && back.label != "Done" { back.tap(); sleep(1) } else { edgeSwipeBack() }
                shot("settings-row-\(i)-back")
            }
            if !app.buttons["Done"].exists { app.buttons["Settings"].firstMatch.tap(); sleep(2) }
        }
        // Keep: start, watch, stop or remove.
        let keep = app.buttons["Keep"].firstMatch
        if keep.exists && keep.isHittable {
            keep.tap(); usleep(500_000); shot("keep-0"); sleep(3); shot("keep-3"); sleep(8); shot("keep-11")
            let stop = app.buttons["Stop"].firstMatch
            if stop.exists { stop.tap(); sleep(1); shot("keep-stopped") }
            let rm = app.buttons["Remove"].firstMatch
            if rm.exists { rm.tap(); sleep(2); shot("keep-removed") }
        }
        app.buttons["Done"].firstMatch.tap(); sleep(1); shot("settings-done")
        app.buttons["Settings"].firstMatch.tap(); sleep(2)
        pullDown(fromY: 0.1); shot("settings-pulled-down")
    }
}
