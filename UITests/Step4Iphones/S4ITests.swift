import XCTest
import UIKit

/// Step 4 tester iphones: the journeys. Each test is one pass of the workflow (passes-small.txt, passes-large.txt).
/// Every step takes a screenshot or writes a note, straight to the host folder, so a pass cut short keeps what it took.
final class S4ITests: S4IBase3 {

    // MARK: NEW-counter: the visit counter's dry run, one count per page view (and what else counts)

    func testC1_Counter() {
        app.launchArguments += ["-flag.countVisits", "YES"]
        launch()
        sleep(6)
        let h0 = countText()
        note("count-00-home-header", h0)
        // Safety: go on only in a dry run. Home counts nothing, so nothing has been built yet.
        guard h0.contains("mode: dryRun") else {
            note("count-ABORT", "not a dry run, stopping before any page: \(h0.prefix(400))")
            app.terminate()
            return
        }
        countStep("00-home")
        closeIntro()
        // 1. The law essay from Latest.
        guard openFromLatest(lawTitle) else { note("count-no-law", ""); return }
        waitShown(30); sleep(3)
        countStep("01-law-shown")
        // 2. A chapter jump with Contents.
        if openContents() {
            let rows = contentsRows()
            note("count-law-contents", rows.joined(separator: "\n"))
            let pick = rows.first(where: { $0.localizedCaseInsensitiveContains("arguments") }) ?? (rows.count > 2 ? rows[2] : rows.last ?? "")
            if !pick.isEmpty && tapContentsRow(pick) { sleep(4) } else { pullDown(fromY: 0.35) }
        }
        countStep("02-contents-jump")
        // 3. The companion line near the top: another essay.
        if tapPage("A companion to", name: "count-companion") != nil {
            waitShown(30); sleep(4)
            countStep("03-companion-link")
        }
        let inFeel = barTitle
        // 4. The Mirror Search link in the essay: the experiment.
        if tapPage("Mirror Search", name: "count-mirror") != nil {
            sleep(7)
            countStep("04-mirror-open")
            closeExperiment(); sleep(3)
            countStep("05-mirror-closed")
        } else { note("count-no-mirror", "bar \(inFeel)") }
        // 6. Back to the law essay, 7. Back out of the reader.
        readerBack(); sleep(3)
        countStep("06-back-once")
        if app.buttons["Back"].firstMatch.exists { readerBack(); sleep(3) }
        countStep("07-back-out")
        // 8. The same essay again.
        if openFromLatest(lawTitle) { waitShown(30); sleep(3); countStep("08-law-again"); readerBack(); sleep(2) }
        // 9. A search landing, 10. Back to the search.
        if typeSearch("personhood") {
            let rows = searchRows()
            note("count-search-rows", rows.prefix(6).map { $0.label }.joined(separator: "\n"))
            if rows.count > 1 {
                revealTap(rows[1], "count-row"); waitShown(30); sleep(3)
                countStep("09-search-landing")
                readerBack(); sleep(2)
                countStep("10-back-to-search")
            }
            let d = app.buttons["Done"].firstMatch
            if d.exists && d.isHittable { d.tap(); sleep(1) }
        }
        // 11. An experiment from the Experiments tab.
        if openExperiment("The Grammar Trap") { sleep(7); countStep("11-experiment"); closeExperiment(); sleep(2); countStep("12-experiment-closed") }
        // 13. The picture viewer.
        if openToday() { sleep(2); countStep("13-viewer"); let vc = app.buttons["viewer-close"].firstMatch; if vc.exists { vc.tap(); sleep(2) } }
        // 14. The Canon, 15. a book's card.
        if openFromLatest("The AI-Future Canon") {
            waitShown(30); sleep(3)
            countStep("14-canon")
            if tapPage("Open details for Exhalation", type: .button, name: "count-card") != nil {
                sleep(3); countStep("15-canon-card")
                let x = pageLink("Close", type: .button)
                if x.exists && x.frame.height > 0 { tapAt(x.frame); sleep(2) }
                countStep("16-canon-card-closed")
            }
            readerBack(); sleep(2)
        }
        // 17. About from Settings (a page of the site in the reader), 18. Back.
        openSheet("Settings")
        let about = button(containing: "About Artificial Minds")
        if about.exists && about.isHittable {
            about.tap(); waitShown(30); sleep(3)
            countStep("17-about")
            readerBack(); sleep(2)
            countStep("18-about-back")
        }
        let done = app.buttons["Done"].firstMatch
        if done.exists && done.isHittable { done.tap(); sleep(1) }
        tab("Home").tap(); sleep(2)
        countStep("19-home-end")
        note("count-summary-1", countLog.joined(separator: "\n"))
    }

    func testC3_CounterReload() {
        app.launchArguments += ["-flag.countVisits", "YES"]
        // 20. A reload: the page process killed under the reader (the page loads again).
        app.terminate()
        app.launchArguments += ["-uiTestingKillWebOnce"]
        launch()
        sleep(4)
        let h1 = countText()
        note("count-20-home-header", h1)
        guard h1.contains("mode: dryRun") else { note("count-ABORT-2", String(h1.prefix(400))); app.terminate(); return }
        countStep("20-relaunch-home")
        closeIntro()
        if openFromLatest("A Likely Story") {
            shotsOver("killweb", [1, 4, 8, 14])
            countStep("21-killweb-reader")
            readerBack(); sleep(2)
        }
        note("count-summary-2", countLog.joined(separator: "\n"))

        // 22. Slow network: the reader gives up, then Try again (C-09, R2-C-02).
        app.terminate()
        app.launchArguments = app.launchArguments.filter { $0 != "-uiTestingKillWebOnce" } + ["-uiTestingNetSlow"]
        launch()
        sleep(3)
        let h2 = countText()
        guard h2.contains("mode: dryRun") else { note("count-ABORT-3", String(h2.prefix(400))); app.terminate(); return }
        closeIntro()
        if openFromLatest("How Attention Works") {
            shotsOver("C09-slow-reader", [1, 3, 8, 14, 18, 24])
            state("C09-slow-reader")
            countStep("22-slow-reader")
            let t = app.buttons["Try again"].firstMatch
            if t.exists && t.isHittable {
                t.tap()
                shotsOver("slow-tryagain", [1, 5, 12, 20])
                countStep("23-slow-tryagain")
                let s = secondsToShown(50)
                note("slow-tryagain-shown", "page shown \(s) s after the shots (-1 = not within 50 s)")
                shot("slow-tryagain-late")
                countStep("24-slow-tryagain-late")
            } else { note("slow-no-tryagain", "no Try again on screen") }
            readerBack(); sleep(2)
        }
        if openExperiment("The Grammar Trap") {
            shotsOver("C02-slow-experiment", [2, 8, 16, 24])
            countStep("25-slow-experiment")
            let t = app.buttons["Try again"].firstMatch
            if t.exists && t.isHittable { t.tap(); shotsOver("slow-exp-tryagain", [2, 10, 22]); countStep("26-slow-exp-tryagain") }
            closeExperiment()
        }
        note("count-summary-3", countLog.joined(separator: "\n"))
    }

    // MARK: NEW-counter, the default simulator build: Send a message must not open Safari

    func testC2_SendMessage() {
        launch()
        closeIntro()
        note("count-default-header", countText())
        openSheet("Settings")
        shot("settings")
        for _ in 0..<2 { dragExact(from: 0.8, to: 0.4) }
        sleep(1); shot("settings-scrolled")
        let msg = button(containing: "Send a message")
        if msg.exists && msg.isHittable {
            msg.tap()
            shotsOver("send-message", [0.5, 2, 5])
            note("send-message-state", "app state \(app.state.rawValue) (4 = foreground), safari state \(safari.state.rawValue)\nsettings-trace: \(app.staticTexts["settings-trace"].firstMatch.exists ? app.staticTexts["settings-trace"].firstMatch.label : "none")")
            if app.state != .runningForeground { app.activate(); sleep(2); shot("send-message-returned") }
            let nb = app.navigationBars.buttons.firstMatch
            if nb.exists && nb.isHittable && nb.label != "Done" { nb.tap(); sleep(1) }
        } else { note("send-message-missing", describe(onScreen([.button]))) }
        let done = app.buttons["Done"].firstMatch
        if done.exists && done.isHittable { done.tap(); sleep(1) }
    }

    // MARK: NT-large-text-phones and the rows at large text (A24, A26, A28, A29, R2-a-10, R2-B-07, B-17, NEW-fig9)

    /// Figure 9 in the toddler essay: its picture and caption on the screen, and the page's width against the screen's.
    func fig9Notes(_ name: String) {
        let caps = app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] 'slow outer loop' OR label CONTAINS[c] 'slow loop builds' OR label CONTAINS[c] 'Figure 9'")).allElementsBoundByIndex
        let imgs = app.images.matching(NSPredicate(format: "label CONTAINS[c] 'loop'")).allElementsBoundByIndex
        var t = "screen \(screenSize())\n"
        t += "texts: " + caps.prefix(6).map { "'\($0.label.prefix(120))' \($0.frame)" }.joined(separator: "\n")
        t += "\nimages: " + imgs.prefix(6).map { "'\($0.label.prefix(160))' \($0.frame)" }.joined(separator: "\n")
        let rt = app.staticTexts["reader-trace"].firstMatch
        if rt.exists { t += "\ntrace: " + rt.label.components(separatedBy: "\n").filter { $0.contains("scroll") || $0.contains("fragment") || $0.contains("text factor") || $0.contains("mark") }.suffix(8).joined(separator: " / ") }
        note(name + "-figure", t)
    }

    func sizeTour(_ tag: String) {
        app.launchArguments += ["-UIPreferredContentSizeCategoryName", size(tag)]
        launch()
        sleep(3)
        shot("\(tag)-home")
        let b1 = band(1)
        var a28 = "first card at launch: not in the tree"
        if b1.exists {
            let screens = b1.frame.minY / screenSize().height
            a28 = "first card at launch: \(b1.frame), " + String(format: "%.2f", screens) + " screens down"
        }
        note("\(tag)-A28-start", a28 + "\nscreen \(screenSize())")
        screenTexts("\(tag)-home")
        // A28: how far the first card is.
        var n = 0
        while !(band(1).exists && band(1).isHittable && band(1).frame.minY < screenSize().height - 120) && n < 8 {
            dragExact(from: 0.8, to: 0.3); n += 1; shot("\(tag)-home-down-\(n)")
        }
        note("\(tag)-A28", "drags to the first card: \(n)")
        var titles: [String] = []
        for i in 1...10 {
            let t = app.descendants(matching: .any)["band-title-\(i)"].firstMatch
            titles.append("\(i): " + (t.exists ? "'\(t.label)' \(t.frame)" : "-"))
        }
        note("\(tag)-band-titles", titles.joined(separator: "\n"))
        for i in 0..<4 { dragExact(from: 0.8, to: 0.3); sleep(1); shot("\(tag)-bands-\(i)") }
        tab("Latest").tap(); sleep(2); shot("\(tag)-latest"); dragExact(from: 0.8, to: 0.3); sleep(1); shot("\(tag)-latest-scrolled")
        tab("Home").tap(); sleep(1)
        // The reader: the Feel essay.
        if openFromLatest(feelTitle) {
            shotsOver("\(tag)-reader-cover", [0.5, 1.5])
            waitShown(30); shot("\(tag)-reader")
            let rt = app.staticTexts["reader-trace"].firstMatch
            note("\(tag)-reader-factor", rt.exists ? rt.label.components(separatedBy: "\n").filter { $0.contains("text factor") || $0.contains("page title lines") || $0.contains("cover title") || $0.contains("finished") }.joined(separator: "\n") : "no trace")
            screenTexts("\(tag)-reader")
            for i in 0..<3 { dragExact(from: 0.8, to: 0.3); sleep(1); shot("\(tag)-reader-\(i)") }
            screenTexts("\(tag)-reader-scrolled")
            rotate(.landscapeLeft); shot("\(tag)-reader-landscape"); rotate(.portrait); sleep(1); shot("\(tag)-reader-portrait-again")
            if openContents() {
                shot("\(tag)-contents")
                audit("\(tag)-contents")
                dragExact(from: 0.8, to: 0.4); sleep(1); shot("\(tag)-contents-scrolled")
                let c = app.buttons["Close"].firstMatch
                if c.exists && c.isHittable { c.tap(); sleep(1) } else { pullDown(fromY: 0.35) }
            }
            let more = app.buttons["More"].firstMatch
            if !(more.exists && more.isHittable) { dragExact(from: 0.4, to: 0.55); sleep(1) }
            if more.exists && more.isHittable {
                more.tap(); sleep(1); shot("\(tag)-more")
                pt(0.5, 0.92).tap(); sleep(1)
            }
            readerBack()
        }
        // NEW-fig9: the toddler essay's Figure 9, reached from search (A29: the count and Clear at this size).
        if typeSearch("slow outer loop") {
            shot("\(tag)-search-results")
            let rows = searchRows()
            note("\(tag)-fig9-rows", rows.prefix(5).map { $0.label }.joined(separator: "\n"))
            searchHeader(tag)
            if let r = rows.first {
                note("\(tag)-fig9-row-frame", "\(r.frame) hittable \(r.isHittable) keyboard \(keyboardUp())")
                revealTap(r, "\(tag)-fig9-row")
                shotsOver("\(tag)-fig9-landing", [0.5, 2])
                waitShown(30); sleep(2); shot("\(tag)-fig9-landed")
                fig9Notes("\(tag)-fig9")
                for i in 0..<3 { dragExact(from: 0.3, to: 0.6); sleep(1); shot("\(tag)-fig9-up-\(i)") }
                rotate(.landscapeLeft); sleep(1); shot("\(tag)-fig9-landscape"); rotate(.portrait); sleep(1)
                readerBack()
            }
            if typeSearch("zqxjvw") { shot("\(tag)-search-zero"); searchHeader("\(tag)-zero") }
            if typeSearch("model") { shot("\(tag)-search-many"); searchHeader("\(tag)-many") }
            let d = app.buttons["Done"].firstMatch
            if d.exists && d.isHittable { d.tap(); sleep(1) }
        }
        // Settings (R2-a-10).
        openSheet("Settings"); shot("\(tag)-settings")
        for i in 0..<3 { dragExact(from: 0.8, to: 0.3); sleep(1); shot("\(tag)-settings-\(i)") }
        let d = app.buttons["Done"].firstMatch
        if d.exists && d.isHittable { d.tap(); sleep(1) }
        // Experiments and one experiment.
        tab("Experiments").tap(); sleep(2); shot("\(tag)-experiments"); dragExact(from: 0.8, to: 0.3); sleep(1); shot("\(tag)-experiments-scrolled")
        if openExperiment("Where the Light Begins") { sleep(5); shot("\(tag)-experiment"); dragExact(from: 0.8, to: 0.3); sleep(1); shot("\(tag)-experiment-scrolled"); closeExperiment() }
        tab("Gallery").tap(); sleep(2); shot("\(tag)-gallery")
    }

    /// The part of the size tour that run 3 did not reach at AX5 (it ran out of time at Settings), and Figure 9 itself.
    func sizeRest(_ tag: String) {
        app.launchArguments += ["-UIPreferredContentSizeCategoryName", size(tag)]
        launch()
        sleep(2)
        closeIntro()
        // Settings (R2-a-10).
        openSheet("Settings"); sleep(1); shot("\(tag)-settings"); screenTexts("\(tag)-settings")
        for i in 0..<4 { dragExact(from: 0.8, to: 0.3); sleep(1); shot("\(tag)-settings-\(i)"); if i % 2 == 1 { screenTexts("\(tag)-settings-\(i)") } }
        var d = app.buttons["Done"].firstMatch
        if d.exists && d.isHittable { d.tap(); sleep(1) }
        // NEW-fig9 at the largest size.
        if typeSearch("slow outer loop"), let r = searchRows().first {
            revealTap(r, "\(tag)-fig9-row")
            waitShown(30); sleep(2); shot("\(tag)-fig9-landed")
            fig9Look("\(tag)-fig9")
            readerBack()
        }
        d = app.buttons["Done"].firstMatch
        if d.exists && d.isHittable { d.tap(); sleep(1) }
        // Experiments and one experiment; the Gallery and the viewer (A30).
        tab("Experiments").tap(); sleep(2); shot("\(tag)-experiments"); screenTexts("\(tag)-experiments")
        dragExact(from: 0.8, to: 0.3); sleep(1); shot("\(tag)-experiments-scrolled")
        if openExperiment("Where the Light Begins") { sleep(5); shot("\(tag)-experiment"); dragExact(from: 0.8, to: 0.3); sleep(1); shot("\(tag)-experiment-scrolled"); closeExperiment() }
        tab("Gallery").tap(); sleep(2); shot("\(tag)-gallery"); screenTexts("\(tag)-gallery")
        if openToday() { shot("\(tag)-viewer"); screenTexts("\(tag)-viewer"); let vc = app.buttons["viewer-close"].firstMatch; if vc.exists { vc.tap(); sleep(1) } }
        tab("Latest").tap(); sleep(2); shot("\(tag)-latest"); screenTexts("\(tag)-latest")
    }

    func testS4_AX5Rest() { sizeRest("ax5") }
    func testS5_XXXLRest() { sizeRest("xxxl") }

    func testS1_AX5() { sizeTour("ax5") }
    func testS2_AX3() { sizeTour("ax3") }
    func testS3_XXXL() { sizeTour("xxxl") }

    // MARK: NT-experiments: The Stitched Movie and Where the Light Begins to their end (also A14, B-23, R2-a-01, R2-B-05)

    /// The line at the top of an experiment, "Can artificial minds feel? Search me.": does it open the essay?
    func fromEssayLine(_ k: String, reopen title: String) {
        for _ in 0..<6 { flickDown() }
        sleep(1)
        guard let l = onScreen([.link], under: web).first(where: { $0.label.localizedCaseInsensitiveContains("Search me") && $0.frame.minY > 40 }) else {
            note("\(k)-no-from-line", describe(onScreen([.link], under: web))); return
        }
        let before = screenPNG()
        tapAt(l.frame)
        judgeTap("\(k)-from-essay-top", label: l.label, before: before, backToTitle: "")
        state("\(k)-from-essay-top")
        // Back to the experiment, wherever the tap went.
        if !app.buttons["Close"].firstMatch.exists {
            if app.buttons["Back"].firstMatch.exists { readerBack() }
            if app.buttons["Back"].firstMatch.exists { readerBack() }
            _ = openExperiment(title); sleep(5)
        }
    }

    func endLink(_ k: String, _ text: String) {
        guard let f = linkNearEnd(text, screens: 4) else { note("\(k)-no-end-link", describe(onScreen([.link], under: web))); return }
        let before = screenPNG()
        tapAt(f)
        judgeTap("\(k)-end-back-to-essay", label: text, before: before, backToTitle: "")
        state("\(k)-end-back-to-essay")
        sleep(3); shot("\(k)-end-back-to-essay-later")
    }

    func tapButtonInPage(_ k: String, _ label: String, after: [Double]) -> Bool {
        guard let f = bringLink(label, types: [.button], tries: 10) else { note("\(k)-no-\(label)", describe(onScreen([.button], under: web))); return false }
        tapAt(f)
        shotsOver("\(k)-\(label.replacingOccurrences(of: " ", with: "_"))", after)
        return true
    }

    func testE1_Stitched() {
        launch()
        closeIntro()
        let k = "stitched"
        guard openExperiment("The Stitched Movie") else { note("no-stitched", ""); return }
        shotsOver("\(k)-opening", [0.5, 1.5, 3, 6])
        state("\(k)-opened")
        shareTiming("\(k)-share", button: app.buttons["Share"].firstMatch)
        fromEssayLine(k, reopen: "The Stitched Movie")
        // Play: the flicker, the swap with no blank, pause; close the gaps.
        _ = tapButtonInPage(k, "Start the flicker", after: [1, 3, 6])
        sleep(4); shot("\(k)-flicker-10s")
        _ = tapButtonInPage(k, "Swap with no blank", after: [1, 3, 6])
        _ = tapButtonInPage(k, "Pause", after: [1])
        note("\(k)-after-flicker", describe(onScreen([.staticText, .button], under: web)))
        _ = tapButtonInPage(k, "Close the gaps", after: [1, 3, 5])
        // Read on to the end.
        var i = 0
        var last = Data()
        while i < 40 {
            dragExact(from: 0.82, to: 0.3); usleep(800_000)
            if i % 2 == 0 { shot("\(k)-read-\(i)") }
            let d = screenPNG()
            if d == last { break }
            last = d; i += 1
        }
        shot("\(k)-end")
        note("\(k)-end-links", describe(onScreen([.link, .button], under: web)))
        rotate(.landscapeLeft); shot("\(k)-end-landscape"); rotate(.portrait); sleep(1)
        toEnd(6)
        endLink(k, "Back to the essay")
        if app.buttons["Close"].firstMatch.exists { closeExperiment() }
        if app.buttons["Back"].firstMatch.exists { readerBack() }
        shot("\(k)-done")
    }

    func testE2_Light() {
        launch()
        closeIntro()
        let k = "light"
        guard openExperiment("Where the Light Begins") else { note("no-light", ""); return }
        shotsOver("\(k)-opening", [0.5, 1.5, 3, 6])
        state("\(k)-opened")
        fromEssayLine(k, reopen: "Where the Light Begins")
        // The column: bring the fish into the middle.
        _ = bringLink("Fish", types: [.staticText], tries: 10)
        sleep(1); shot("\(k)-column")
        let names = ["Adult", "Infant", "Dog", "Crow", "Fish", "Bee", "Worm", "Bacterium", "Thermostat", "Stone"]
        var ys: [String: CGRect] = [:]
        for n in names { if let f = pageText(n) { ys[n] = f } }
        let chip = pageText("Artificial minds")
        var frameLines: [String] = []
        for n in names {
            if let f = ys[n] { frameLines.append("\(n): \(f)") } else { frameLines.append("\(n): -") }
        }
        if let c = chip { frameLines.append("chip: \(c)") } else { frameLines.append("chip: -") }
        note("\(k)-column-frames", frameLines.joined(separator: "\n"))
        let w = screenSize().width
        let laneX = chip.map { $0.midX } ?? (w - 36)
        func tapAtPoint(_ x: CGFloat, _ y: CGFloat) { app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: x, dy: y)).tap() }
        // The red line: a tap on the column at the fish; then the marker in its lane at the dog; then both again.
        let steps: [(String, String, Bool)] = [("line-fish", "Fish", false), ("mark-dog", "Dog", true), ("line-worm", "Worm", false), ("mark-stone", "Stone", true), ("mark-adult", "Adult", true)]
        for (tagStep, who, lane) in steps {
            guard let f = ys[who] else { note("\(k)-\(tagStep)-missing", who); continue }
            tapAtPoint(lane ? laneX : f.midX, f.midY)
            sleep(2); shot("\(k)-\(tagStep)")
            note("\(k)-\(tagStep)-texts", describe(onScreen([.staticText], under: web).filter { $0.label.count > 12 }))
        }
        // A drag of the line (a touch outside the bands scrolls; noted as seen).
        if let a = ys["Bee"], let b = ys["Crow"] {
            app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: a.midX, dy: a.midY))
                .press(forDuration: 0.3, thenDragTo: app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: b.midX, dy: b.midY)))
            sleep(2); shot("\(k)-drag-bee-to-crow")
        }
        // Read on to the end.
        var i = 0
        var last = Data()
        while i < 30 {
            dragExact(from: 0.82, to: 0.3); usleep(800_000)
            if i % 2 == 0 { shot("\(k)-read-\(i)") }
            let d = screenPNG()
            if d == last { break }
            last = d; i += 1
        }
        shot("\(k)-end")
        note("\(k)-end-texts", describe(onScreen([.link, .button, .staticText], under: web)))
        toEnd(6)
        endLink(k, "Back to the essay")
        if app.buttons["Close"].firstMatch.exists { closeExperiment() }
        if app.buttons["Back"].firstMatch.exists { readerBack() }
        shot("\(k)-done")
    }

    // MARK: NT-canon, NEW-canon (C-23, D-F08) and NEW-fig9 at the default size

    func canonClose() -> XCUIElement { pageLink("Close", type: .button) }

    func openCanonCard(_ name: String) -> Bool {
        guard let r = tapPage("Open details for Exhalation", type: .button, name: name + "-card") else { return false }
        say("\(name) card tapped at \(r)")
        shotsOver(name + "-open", [0.5, 1.5, 3])
        let close = canonClose()
        let ok = close.waitForExistence(timeout: 4)
        note(name + "-open-state", "modal Close in the page: " + (ok ? "\(close.frame) hittable \(close.isHittable)" : "none"))
        state(name + "-open")
        return ok
    }

    /// Taps the card's Close if it is on the screen; true when it was.
    @discardableResult
    func tapCanonClose(_ name: String) -> Bool {
        let x = canonClose()
        guard x.exists else { note(name + "-no-close", ""); return false }
        let f = x.frame
        let s = screenSize()
        if f.height > 0 && f.minY > 0 && f.maxY < s.height { tapAt(f); sleep(1); return true }
        note(name + "-close-off-screen", "\(f)")
        return false
    }

    /// The Canon from a fresh start of the app (each way back gets its own, so one failure does not spoil the next).
    @discardableResult
    func freshCanon(_ name: String, extra: [String] = []) -> Bool {
        app.terminate()
        app.launchArguments += extra
        launch()
        closeIntro()
        guard openFromLatest("The AI-Future Canon") else { note(name + "-no-canon", ""); return false }
        waitShown(30); sleep(2)
        return true
    }

    func testK1_Canon() {
        launch()
        closeIntro()
        guard openFromLatest("The AI-Future Canon") else { note("no-canon", ""); return }
        waitShown(30); sleep(2); shot("canon-top")
        // 1. Open a book, read the card down to the elders' verdicts, Close: back at the same place?
        screenTexts("k1-before-card")
        if openCanonCard("k1") {
            screenTexts("k1-card-open")
            for i in 0..<8 { dragExact(from: 0.8, to: 0.35); sleep(1); shot("k1-card-scroll-\(i)"); if i % 3 == 1 { note("k1-card-view-\(i)", describe(onScreen([.image, .staticText]))) } }
            screenTexts("k1-card-end")
            let x = canonClose()
            note("k1-close-frame", x.exists ? "\(x.frame)" : "none")
            if x.exists && x.frame.minY < 0 { for _ in 0..<8 { dragExact(from: 0.3, to: 0.8) }; sleep(1) }
            shot("k1-card-top-again")
            if tapCanonClose("k1") { shotsOver("k1-closed", [0.5, 2]); state("k1-closed"); screenTexts("k1-after-close") }
        }
        // 2. The app's Back while the card is open, then the Canon again: where does it open?
        if openCanonCard("k2") {
            let b = app.buttons["Back"].firstMatch
            note("k2-back", "Back exists \(b.exists) hittable \(b.exists && b.isHittable) frame \(b.exists ? "\(b.frame)" : "-")")
            if b.exists && b.isHittable { b.tap() } else { readerBack() }
            shotsOver("k2-after-back", [0.5, 2])
            state("k2-after-back")
            if openFromLatest("The AI-Future Canon") {
                waitShown(30); sleep(2); shot("k2-reopened-canon")
                state("k2-reopened"); screenTexts("k2-reopened")
            }
        }
        // 3. An edge swipe from the left while the card is open.
        if freshCanon("k3"), openCanonCard("k3") {
            edgeSwipeBack()
            shotsOver("k3-after-edge-swipe", [0.5, 2])
            state("k3-after-edge-swipe")
            note("k3-after", "card Close in the page: \(canonClose().exists)")
        }
        // 4. Escape on a hardware keyboard.
        if freshCanon("k4"), openCanonCard("k4") {
            pressEscape("k4-escape")
            note("k4-after-escape", "Close frame \(canonClose().exists ? "\(canonClose().frame)" : "gone")")
        }
        // 5. A tap on the dimmed backdrop above the card.
        if freshCanon("k5"), openCanonCard("k5") {
            pt(0.5, 0.12).tap(); shotsOver("k5-backdrop", [0.5, 2])
            note("k5-after-backdrop", "Close frame \(canonClose().exists ? "\(canonClose().frame)" : "gone")")
        }
        // 6. Landscape with the card open.
        if freshCanon("k6") {
            rotate(.landscapeLeft)
            if openCanonCard("k6-landscape") {
                for i in 0..<3 { dragExact(from: 0.8, to: 0.35); sleep(1); shot("k6-landscape-scroll-\(i)") }
                note("k6-close", canonClose().exists ? "\(canonClose().frame)" : "none")
                screenTexts("k6-landscape")
            }
            rotate(.portrait); sleep(1); shot("k6-portrait-again")
            note("k6-portrait-close", canonClose().exists ? "\(canonClose().frame)" : "none")
        }
        // NEW-fig9 at the default size: the search landing, then the drawing itself.
        app.terminate(); launch(); closeIntro()
        if typeSearch("slow outer loop") {
            if let r = searchRows().first {
                note("fig9-row", r.label)
                revealTap(r, "fig9-row")
                shotsOver("fig9-landing", [0.5, 2])
                waitShown(30); sleep(2); shot("fig9-landed")
                fig9Notes("fig9")
                screenTexts("fig9-landed")
                fig9Look("fig9")
                rotate(.landscapeLeft); sleep(1)
                fig9Look("fig9-landscape")
                rotate(.portrait); sleep(1)
            }
        }
        // The elders' portraits offline: the app told the network is off.
        if freshCanon("k7", extra: ["-uiTestingOffline"]) {
            shot("offline-canon-top")
            if openCanonCard("k7-offline") {
                for i in 0..<8 { dragExact(from: 0.8, to: 0.35); sleep(1); shot("k7-offline-scroll-\(i)"); if i % 3 == 1 { note("k7-offline-view-\(i)", describe(onScreen([.image, .staticText]))) } }
                let rt = app.staticTexts["reader-trace"].firstMatch
                note("k7-offline-portraits", rt.exists ? rt.label.components(separatedBy: "\n").filter { $0.contains("elder") || $0.contains("served") || $0.contains("fail") || $0.contains("not found") }.suffix(20).joined(separator: "\n") : "no trace")
            }
        }
    }

    // MARK: The app as the owner sees it: no test switch, animations running (C-19, R2-a-09, R2-a-02 without the switch)

    func testP1_Plain() {
        app.launchArguments = []
        app.launch()
        shotsOver("plain-launch", [0.3, 1, 2, 4, 8])
        _ = tab("Home").waitForExistence(timeout: 30)
        closeIntro()
        sleep(3); shot("ref-home")
        for n in [2, 7] {
            let b = band(n)
            for _ in 0..<6 where !(b.exists && b.isHittable) { dragExact(from: 0.8, to: 0.5) }
            if b.exists { b.tap(); shotsOver("plain-card\(n)", [0.2, 0.6, 1.2, 3]) }
        }
        // C-19, R2-a-09: the Feel essay from Latest (three times in runs 3 and 4; once here, to reach the rest).
        for round in 0..<1 {
            tab("Latest").tap(); sleep(2)
            let row = button(containing: feelTitle)
            for _ in 0..<8 where !(row.exists && row.isHittable) { dragExact(from: 0.8, to: 0.45) }
            guard row.exists else { note("plain-no-feel-\(round)", ""); break }
            row.tap()
            shotsOver("plain-feel-\(round)", [0.3, 0.8, 1.5, 2.5, 4, 7])
            dragExact(from: 0.8, to: 0.3); sleep(1); shot("plain-feel-\(round)-scrolled")
            let back = app.buttons["Back"].firstMatch
            if !(back.exists && back.isHittable) { dragExact(from: 0.4, to: 0.55); sleep(1) }
            if back.exists && back.isHittable { back.tap() }
            sleep(2)
        }
        // R2-a-02 as the owner sees it: a search result.
        openSheet("Search")
        let f = searchField()
        if f.waitForExistence(timeout: 6) {
            f.tap(); f.typeText("toddler"); sleep(2); shot("plain-search")
            let rows = searchRows()
            if rows.count > 1 {
                revealTap(rows[1], "plain-row")
                shotsOver("plain-landing", [0.1, 0.25, 0.5, 0.8, 1.2, 2, 4, 7])
                let back = app.buttons["Back"].firstMatch
                if !(back.exists && back.isHittable) { dragExact(from: 0.4, to: 0.55); sleep(1) }
                if back.exists && back.isHittable { back.tap() }
                shotsOver("plain-back-to-search", [0.5, 2])
            }
            let d = app.buttons["Done"].firstMatch
            if d.exists && d.isHittable { d.tap(); sleep(1) }
        }
        if openExperiment("The Stitched Movie") { shotsOver("plain-experiment", [0.5, 1.5, 3, 6]); closeExperiment() }
        if openToday() { shot("plain-viewer"); app.swipeLeft(); sleep(2); shot("plain-viewer-next"); let vc = app.buttons["viewer-close"].firstMatch; if vc.exists { vc.tap(); sleep(1) } }
        // Canon as a user: a book's card.
        tab("Latest").tap(); sleep(2)
        let canon = button(containing: "The AI-Future Canon")
        for _ in 0..<8 where !(canon.exists && canon.isHittable) { dragExact(from: 0.8, to: 0.45) }
        if canon.exists {
            canon.tap(); sleep(8); shot("plain-canon")
            _ = openCanonCard("plain-canon")
            if tapCanonClose("plain") { shot("plain-canon-closed") }
        }
        tab("Home").tap(); sleep(2); shot("plain-home-end")
    }

    // MARK: Run 5: few element queries on long pages (each one can take a minute there on these runners)

    /// Links whose label contains `text`, from one snapshot of the app: label and frame.
    func linkSnaps(_ text: String) -> [(label: String, frame: CGRect)] {
        snaps([.link]).filter { $0.label.localizedCaseInsensitiveContains(text) && $0.frame.width > 1 }
    }

    /// Moves the page by `dy` points (positive: the content moves up) with slow drags that leave no momentum.
    func movePage(by dy: CGFloat) {
        let w = app.windows.firstMatch.frame
        var left = dy
        while abs(left) > 4 {
            let step = max(-w.height * 0.5, min(w.height * 0.5, left))
            let y0 = step > 0 ? w.height * 0.75 : w.height * 0.25
            let a = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: w.width * 0.5, dy: y0))
            let b = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: w.width * 0.5, dy: y0 - step))
            a.press(forDuration: 0.1, thenDragTo: b, withVelocity: .slow, thenHoldForDuration: 0.4)
            left -= step
        }
        sleep(1)
    }

    /// R2-a-11: the end of "Artificial Minds and the Law", its link to the Feel essay, and the time to the page.
    func testL8_LawEnd() {
        launch()
        closeIntro()
        for round in 0..<2 {
            guard openFromLatest(lawTitle) else { note("no-law", ""); break }
            waitShown(30)
            let n = toEnd(70)
            say("law-end-\(round) at the end after \(n) flicks")
            shot("law-end-\(round)")
            let t0 = Date()
            var links = linkSnaps("Search Me")
            say("law-end-\(round) snapshot in \(Int(Date().timeIntervalSince(t0))) s")
            note("law-end-\(round)-links", describe(links))
            guard var f = links.last?.frame else { break }
            let h = screenSize().height
            if f.midY < 140 || f.midY > h - 140 {
                movePage(by: f.midY - h / 2)
                links = linkSnaps("Search Me")
                note("law-end-\(round)-links-moved", describe(links))
                guard let g = links.last?.frame else { break }
                f = g
            }
            shot("law-end-\(round)-link")
            let tap = Date()
            tapAt(f)
            var asked: [String] = []
            for t in [1.0, 2, 4, 6, 8, 12, 16, 20, 25, 30] {
                let wait = t - Date().timeIntervalSince(tap)
                if wait > 0 { usleep(UInt32(wait * 1_000_000)) }
                shot("R2a11-\(round)-" + String(format: "%.0f", t) + "s")
                asked.append(String(format: "%.0f s asked, taken at %.1f s", t, Date().timeIntervalSince(tap)))
            }
            let traces = app.staticTexts.matching(identifier: "reader-trace").allElementsBoundByIndex.map { $0.label }
            var lines: [String] = []
            for (i, tr) in traces.enumerated() {
                let keep = tr.components(separatedBy: "\n").filter { $0.hasPrefix("state:") || $0.contains("open reader") || $0.contains("cover lifted") || $0.contains("page shown") || $0.contains("didFinish") || $0.contains("fail") || $0.contains("can-artificial-minds-feel.html") }
                lines.append("reader \(i): " + keep.suffix(10).joined(separator: " / "))
            }
            note("R2a11-\(round)-time", "shots: " + asked.joined(separator: "; ") + "\n" + lines.joined(separator: "\n"))
            readerBack(); sleep(1)
            if app.buttons["Back"].firstMatch.exists { readerBack() }
        }
    }

    /// R2-C-07 and R2-B-05 on the Pro Max: the reader's and an experiment's share sheet, timed by screenshots.
    func testR2_Share() {
        launch()
        closeIntro()
        if openFromLatest(lawTitle) {
            waitShown(30)
            shareTiming("R2C07-reader-share", button: app.buttons["Share"].firstMatch)
            readerBack()
        }
        if openExperiment("The Stitched Movie") {
            sleep(6)
            shareTiming("R2B05-experiment-share", button: app.buttons["Share"].firstMatch)
            closeExperiment()
        }
    }

    /// NEW-fig9 at the default text size: the search landing for the caption, then the drawing itself.
    func testF1_Fig9() {
        launch()
        closeIntro()
        if typeSearch("slow outer loop"), let r = searchRows().first {
            note("fig9-row", r.label)
            revealTap(r, "fig9-row")
            waitShown(30); sleep(2); shot("fig9-landed")
            fig9Look("fig9")
            rotate(.landscapeLeft); sleep(2)
            fig9Look("fig9-landscape")
            rotate(.portrait); sleep(1)
        }
    }

    /// NEW-canon: the ways back that run 4 did not reach, each from a fresh start.
    func testK2_CanonWays() {
        launch()
        closeIntro()
        if freshCanon("k3"), openCanonCard("k3") {
            edgeSwipeBack()
            shotsOver("k3-after-edge-swipe", [0.5, 2])
            state("k3-after-edge-swipe")
        }
        if freshCanon("k5"), openCanonCard("k5") {
            pt(0.5, 0.1).tap(); shotsOver("k5-backdrop", [0.5, 2])
            state("k5-after-backdrop")
        }
        if freshCanon("k6") {
            rotate(.landscapeLeft)
            if openCanonCard("k6-landscape") {
                for i in 0..<2 { dragExact(from: 0.8, to: 0.35); sleep(1); shot("k6-landscape-scroll-\(i)") }
                state("k6-landscape")
            }
            rotate(.portrait); sleep(1); shot("k6-portrait-again"); state("k6-portrait-again")
        }
        if freshCanon("k4"), openCanonCard("k4") {
            pressEscape("k4-escape")
        }
    }

    // MARK: Search (R2-a-02, R2-a-04, A21, A23, B-24, B-26, C-16, C-20)

    func testL1_Search() {
        launch()
        closeIntro()
        sleep(2); shot("ref-home")
        if openFromLatest(lawTitle) { shotsOver("ref-law-cover", [0.3]); waitShown(30); shot("ref-law-page"); readerBack(); sleep(1); shot("ref-latest") }
        tab("Home").tap(); sleep(2)
        openSheet("Search")
        shot("search-open")
        let field = searchField()
        guard field.waitForExistence(timeout: 6) else { note("no-field", ""); return }
        field.tap(); sleep(1); shot("search-focused")
        field.typeText("finch"); sleep(2); shot("finch-results")
        note("finch-rows", searchRows().prefix(12).map { $0.label }.joined(separator: "\n"))
        dragExact(from: 0.75, to: 0.45); sleep(1); shot("A21-scrolled")
        dragExact(from: 0.75, to: 0.35); sleep(1); shot("A21-scrolled-more")
        rotate(.landscapeLeft); sleep(1); shot("A23-landscape"); dragExact(from: 0.75, to: 0.45); sleep(1); shot("A23-landscape-scrolled"); rotate(.portrait); sleep(1)
        let queries: [(String, Int)] = [("finch", 3), ("personhood", 1), ("toddler", 2), ("slow outer loop", 0)]
        for (q, idx) in queries {
            typeSearch(q)
            shot("C16-\(q)-results")
            let rows = searchRows()
            guard rows.count > 0 else { note("\(q)-no-rows", ""); continue }
            let r = rows[min(idx, rows.count - 1)]
            note("\(q)-row", r.label)
            revealTap(r, "search-row")

            shotsOver("\(q)-landing", [0.1, 0.25, 0.5, 0.8, 1.2, 2, 3.5])
            let s = secondsToShown(30)
            note("\(q)-shown", "shown \(s) s after the last shot\n\(trace)")
            sleep(3); shot("\(q)-landed-plus3s")
            sleep(4); shot("\(q)-landed-plus7s")
            screenTexts("\(q)-landed")
            if q == "slow outer loop" { fig9Notes("fig9-promax"); fig9Look("fig9-promax") }
            readerBack()
            shotsOver("\(q)-after-back", [0.5, 2]); state("C20-\(q)-after-back")
            note("C20-\(q)-field", field.exists ? "field value '\(String(describing: field.value))'" : "no search field")
            if !field.exists { openSheet("Search") }
        }
        typeSearch("zqxjvw"); shot("zero-results")
        let done = app.buttons["Done"].firstMatch
        if done.exists { done.tap(); sleep(1) }
    }

    // MARK: Links at the end of a piece (R2-a-11, R2-a-07)

    func testL2_EndLinks() {
        launch()
        closeIntro()
        // R2-a-11: the law essay's end, the link to the Feel essay; time to the page.
        for round in 0..<2 {
            guard openFromLatest(lawTitle) else { note("no-law", ""); break }
            waitShown(30)
            if let f = lastPageLink("Search Me", name: "law-end-\(round)") {
                shot("law-end-\(round)")
                let t0 = Date()
                tapAt(f)
                let s = readerStates("R2a11-\(round)", from: t0, timeout: 45)
                note("R2a11-\(round)-time", "tap at 0; the new reader shown at \(s < 0 ? "never within 45 s" : String(format: "%.1f s", s))")
                shot("R2a11-\(round)-shown")
                state("R2a11-\(round)-shown")
                readerBack()
            }
            if app.buttons["Back"].firstMatch.exists { readerBack() }
        }
        // R2-a-07: land in the middle of the Finch story first.
        if typeSearch("Then who killed Aldous Finch") {
            let rows = searchRows()
            note("finch-mid-rows", rows.prefix(5).map { $0.label }.joined(separator: "\n"))
            if let r = rows.first { revealTap(r, "finch-row"); waitShown(30); sleep(2); shot("finch-mid-landed"); readerBack() }
            let d = app.buttons["Done"].firstMatch
            if d.exists && d.isHittable { d.tap(); sleep(1) }
        }
        if openFromLatest("How Attention Works") {
            waitShown(30)
            if let f = lastPageLink("Who Killed Aldous Finch", name: "6b-end-finch") {
                shot("6b-end")
                let before = screenPNG(); tapAt(f)
                judgeTap("6b-end-finch", label: "Who Killed Aldous Finch", before: before, backToTitle: "")
                sleep(3); shot("6b-end-finch-later"); state("6b-end-finch-later")
                if app.buttons["Back"].firstMatch.exists { readerBack() }
            }
            if app.buttons["Back"].firstMatch.exists { readerBack() }
        }
    }

    // MARK: Accessibility audits on every screen (H5-A12, A11, A12), Home (A01, A04, R2-B-04)

    func testL3_Audits() {
        launch()
        sleep(3)
        shot("home"); audit("home"); tree("home")
        closeIntro()
        // A01: band 1, band 2, then band 3 while 2 is open.
        for n in [1, 2] { let b = band(n); for _ in 0..<6 where !(b.exists && b.isHittable) { dragExact(from: 0.8, to: 0.5) }; if b.exists { b.tap() }; sleep(2) }
        let b3 = band(3)
        for _ in 0..<6 where !(b3.exists && b3.isHittable) { dragExact(from: 0.8, to: 0.55) }
        if b3.exists { b3.tap(); shotsOver("A01-card3", [0.3, 1, 2.5]) }
        audit("home-card-open")
        // R2-B-04: a tap on the open card's words (not Read).
        let texts = onScreen([.staticText]).filter { $0.label.count > 40 }
        note("R2B04-texts", describe(texts))
        if let t = texts.first {
            let before = screenPNG()
            tapAt(t.frame)
            shotsOver("R2B04-card-text-tap", [0.5, 2])
            note("R2B04-result", "diff \(diff(before, screenPNG())); Back present \(app.buttons["Back"].firstMatch.exists)")
            if app.buttons["Back"].firstMatch.exists { readerBack() }
        }
        tab("Latest").tap(); sleep(2); shot("latest"); audit("latest")
        tab("Gallery").tap(); sleep(2); shot("gallery"); audit("gallery")
        tab("Experiments").tap(); sleep(2); shot("experiments"); audit("experiments")
        openSheet("Search"); shot("search"); audit("search")
        typeSearch("mirror"); audit("search-results")
        var d = app.buttons["Done"].firstMatch
        if d.exists && d.isHittable { d.tap(); sleep(1) }
        openSheet("Settings"); shot("settings"); audit("settings")
        d = app.buttons["Done"].firstMatch
        if d.exists && d.isHittable { d.tap(); sleep(1) }
        if openToday() { shot("viewer"); audit("viewer"); let vc = app.buttons["viewer-close"].firstMatch; if vc.exists { vc.tap(); sleep(1) } }
        if openFromLatest(lawTitle) { waitShown(30); shot("reader"); audit("reader"); readerBack() }
        if openExperiment("The Mirror Search") { sleep(6); shot("experiment"); audit("experiment"); closeExperiment() }
        // A04 last (in run 3 the test stopped answering after this turn): card 5 open, bands 6 to 10 in view, turn and back.
        // The Mac takes its own screenshots 10, 30 and 90 s after the turn, whatever the test does.
        tab("Home").tap(); sleep(2)
        for _ in 0..<5 { flickDown() }
        sleep(1)
        let b5 = band(5)
        for _ in 0..<6 where !(b5.exists && b5.isHittable) { dragExact(from: 0.8, to: 0.5) }
        if b5.exists { b5.tap(); sleep(2) }
        dragExact(from: 0.8, to: 0.4); sleep(1)
        shot("A04-before")
        screenTexts("A04-before")
        hostShots("A04", at: [10, 30, 90])
        say("A04 turning to landscape")
        rotate(.landscapeLeft); say("A04 turned"); sleep(1); shot("A04-landscape")
        say("A04 turning back")
        rotate(.portrait); say("A04 back in portrait"); sleep(1); shot("A04-after")
        screenTexts("A04-after")
    }

    // MARK: The picture viewer (R2-a-05, R2-C-01, R2-a-06, B-08, R2-B-02, R2-C-08, A15 to A18)

    func testL4_Viewer() {
        launch()
        closeIntro()
        guard openToday() else { note("no-today", ""); return }
        shot("viewer")
        note("viewer-keyboard-at-open", "keyboard \(keyboardUp())")
        screenTexts("viewer")
        // A17 first, on a picture nobody touched: pull down.
        pullDown(fromY: 0.35); shotsOver("A17-pull-down-fresh", [0.3, 1.5]); state("A17-pull-down-fresh")
        if !app.buttons["viewer-close"].firstMatch.exists { _ = openToday(); sleep(2) }
        let info = app.buttons["About this picture"].firstMatch
        if info.exists { info.tap(); sleep(1); shot("A15-info-open"); rotate(.landscapeLeft); sleep(1); shot("A15-info-landscape"); rotate(.portrait); sleep(1); info.tap(); sleep(1) }
        rotate(.landscapeLeft); sleep(1); shot("A18-landscape"); rotate(.portrait); sleep(1)
        let more = app.buttons["More"].firstMatch
        if more.exists {
            more.tap(); sleep(1); shot("R2C01-more-menu")
            note("R2C01-more-keyboard", "keyboard with the More menu open: \(keyboardUp())")
            let c = app.buttons["Copy link"].firstMatch
            if c.exists { c.tap(); sleep(1); note("A16-copy-status", viewerStatus()); screenTexts("A16-copied"); shotsOver("A16-copied", [1.5]); note("R2C08-clipboard", host("pbpaste")) } else { pt(0.5, 0.9).tap(); sleep(1) }
        }
        if more.exists {
            more.tap(); sleep(1)
            let s = app.buttons["Share"].firstMatch
            if s.exists { shareTiming("R2B02-viewer-share", button: s) } else { note("viewer-no-share-item", "") }
        }
        // Zoom: double tap and pinch.
        let picFrames = { () -> String in self.app.images.allElementsBoundByIndex.filter { $0.frame.width > 100 }.prefix(3).map { "\($0.frame)" }.joined(separator: "; ") }
        let before = screenPNG()
        let f0 = picFrames()
        pt(0.5, 0.42).doubleTap(); sleep(1); shot("R2a06-double-tap")
        note("R2a06-double-tap-diff", "screen change \(diff(before, screenPNG()))\npicture frames before: \(f0)\nafter: \(picFrames())")
        pt(0.5, 0.42).doubleTap(); sleep(1); shot("R2a06-double-tap-again")
        let pic = app.images.firstMatch
        if pic.exists { pic.pinch(withScale: 2.5, velocity: 2); sleep(1); shot("B08-pinch-in"); pic.pinch(withScale: 0.4, velocity: -2); sleep(1); shot("B08-pinch-out") }
        app.swipeLeft(); sleep(2); shot("swiped-left")
        pullDown(fromY: 0.35); shotsOver("A17-pull-down", [0.3, 1.5]); state("A17-pull-down")
        let vc = app.buttons["viewer-close"].firstMatch
        if vc.exists && vc.isHittable { vc.tap(); sleep(2) }
        // R2-a-05: the viewer after the app is started again.
        app.terminate()
        launch()
        closeIntro()
        if openToday() {
            shot("R2a05-viewer-after-restart")
            screenTexts("R2a05-viewer-after-restart")
            note("R2a05-keyboard", "keyboard \(keyboardUp())")
            if more.exists { more.tap(); sleep(1); shot("R2a05-more"); note("R2a05-more-keyboard", "keyboard \(keyboardUp())"); pt(0.5, 0.9).tap(); sleep(1) }
        }
    }

    func viewerStatus() -> String {
        let s = app.staticTexts["viewer-status"].firstMatch
        return s.exists ? "status '\(s.label)'" : "no status"
    }

    // MARK: Settings: Keep for offline (A20, A22, R2-a-03, C-18, R2-C-03)

    func keepNotes(_ name: String) {
        var parts: [String] = []
        for id in ["kept-size", "keep-carried", "keep-progress"] {
            let all = app.descendants(matching: .any).matching(identifier: id).allElementsBoundByIndex
            parts.append("\(id): " + all.map { "'\($0.label)'" }.joined(separator: ", "))
        }
        parts.append(describe(onScreen([.staticText, .button]).filter { $0.label.count > 2 }))
        note(name, parts.joined(separator: "\n"))
    }

    func testL5_Settings() {
        launch()
        closeIntro()
        if openFromLatest("A Likely Story") { waitShown(30); readerBack() }
        openSheet("Settings")
        shot("settings"); keepNotes("settings-start")
        rotate(.landscapeLeft); sleep(1); shot("settings-landscape"); rotate(.portrait); sleep(1)
        let keeps = app.buttons.matching(NSPredicate(format: "label == 'Keep'"))
        if keeps.count > 0 {
            keeps.element(boundBy: 0).tap()
            shotsOver("keep-essays", [0.3, 1, 3, 6, 10, 20, 35])
            keepNotes("keep-essays-after")
        }
        let keeps2 = app.buttons.matching(NSPredicate(format: "label == 'Keep'"))
        if keeps2.count > 0 {
            keeps2.element(boundBy: 0).tap()
            shotsOver("keep-gallery", [0.3, 3, 10, 20, 35])
            keepNotes("keep-both-after")
        }
        let removes = app.buttons.matching(NSPredicate(format: "label == 'Remove'"))
        var guardN = 0
        while removes.count > 0 && guardN < 3 {
            removes.element(boundBy: 0).tap(); sleep(2); guardN += 1
            shot("remove-\(guardN)"); keepNotes("after-remove-\(guardN)")
        }
        let done = app.buttons["Done"].firstMatch
        if done.exists && done.isHittable { done.tap(); sleep(1) }
        app.terminate()
        launch()
        closeIntro()
        openSheet("Settings"); sleep(2)
        shot("settings-after-relaunch"); keepNotes("settings-after-relaunch")
        // A19: About and Privacy, and Back.
        for row in ["About Artificial Minds", "Privacy policy"] {
            let b = button(containing: row)
            if b.exists && b.isHittable {
                b.tap(); sleep(4); shot("A19-\(row.prefix(5))")
                readerBack()
                shotsOver("A19-\(row.prefix(5))-back", [0.5, 2]); state("A19-\(row.prefix(5))-back")
                if !app.buttons["Done"].firstMatch.exists { openSheet("Settings") }
            }
        }
    }

    // MARK: The reader (R2-a-12, R2-C-11, B-05, R2-C-07, R2-C-01, A13, B-14, R2-B-06, R2-C-04, R2-C-10, C-21, R2-C-06)

    func testL6_Reader() {
        launch()
        closeIntro()
        if openFromLatest(lawTitle) {
            waitShown(30); shot("law")
            dragExact(from: 0.8, to: 0.3); sleep(1)
            edgeSwipeBack(); shotsOver("R2a12-edge-swipe", [0.3, 1.5]); state("R2a12-edge-swipe")
            if !app.buttons["Back"].firstMatch.exists { _ = openFromLatest(lawTitle); waitShown(30) }
            let share = app.buttons["Share"].firstMatch
            if !(share.exists && share.isHittable) { dragExact(from: 0.4, to: 0.55); sleep(1) }
            shareTiming("R2C07-reader-share", button: share)
            let more = app.buttons["More"].firstMatch
            if !(more.exists && more.isHittable) { dragExact(from: 0.4, to: 0.55); sleep(1) }
            if more.exists && more.isHittable {
                more.tap(); sleep(1); shot("R2C01-reader-more")
                note("R2C01-reader-more-keyboard", "keyboard \(keyboardUp())")
                let larger = app.buttons["Larger"].firstMatch
                if larger.exists { larger.tap(); sleep(2); shot("A13-after-larger"); note("A13", "More hittable after Larger: \(more.exists && more.isHittable)") }
                if more.exists && more.isHittable { more.tap(); sleep(1); let s = app.buttons["Smaller"].firstMatch; if s.exists { s.tap(); sleep(2) } }
                if app.buttons["Smaller"].firstMatch.exists { pt(0.5, 0.92).tap(); sleep(1) }
            }
            if openContents() {
                let rows = contentsRows(); note("law-contents", rows.joined(separator: "\n")); shot("law-contents")
                if rows.count > 3, tapContentsRow(rows[3]) { shotsOver("R2B06-jump", [0.3, 1, 3]) }
            }
            readerBack()
        }
        // R2-C-04: Contents with rows that wrap (the toddler essay).
        if openFromLatest("Who Learns Faster") {
            waitShown(30)
            if openContents() { shot("R2C04-toddler-contents"); dragExact(from: 0.8, to: 0.45); sleep(1); shot("R2C04-toddler-contents-2"); pullDown(fromY: 0.35) }
            readerBack()
        }
    }

    func testL7_Return() {
        // R2-C-10: a chapter address handed to the app.
        app.terminate()
        app.open(URL(string: "https://artificial-minds.org/artificial-mind-of-your-own/a-talking-machine-of-your-own.html#ch2")!)
        sleep(1)
        if safari.state == .runningForeground { safari.terminate(); note("R2C10-safari", "Safari came to the front and was ended at once") }
        note("R2C10-who", "app state \(app.state.rawValue), safari state \(safari.state.rawValue)")
        shotsOver("R2C10-chapter-address", [3, 8, 16])
        state("R2C10-chapter-address")
        screenTexts("R2C10-chapter-address")
        // C-21, R2-C-06: the place after the app is ended and opened, as shipped (-uiTestingRestore).
        app.terminate()
        app.launchArguments += ["-uiTestingRestore"]
        launch()
        closeIntro()
        tab("Latest").tap(); sleep(2); dragExact(from: 0.8, to: 0.3); dragExact(from: 0.8, to: 0.3); sleep(1); shot("relaunch-latest-before"); screenTexts("relaunch-latest-before")
        XCUIDevice.shared.press(.home); sleep(3); app.terminate(); sleep(1)
        app.launch(); sleep(6); shot("relaunch-latest-after"); screenTexts("relaunch-latest-after")
        tab("Experiments").tap(); sleep(2); dragExact(from: 0.8, to: 0.4); sleep(1); shot("relaunch-exp-before"); screenTexts("relaunch-exp-before")
        XCUIDevice.shared.press(.home); sleep(3); app.terminate(); sleep(1)
        app.launch(); sleep(6); shot("relaunch-exp-after"); screenTexts("relaunch-exp-after")
        if openToday() {
            app.swipeLeft(); sleep(2); shot("relaunch-viewer-before"); screenTexts("relaunch-viewer-before")
            XCUIDevice.shared.press(.home); sleep(3); app.terminate(); sleep(1)
            app.launch(); sleep(6); shot("relaunch-viewer-after"); screenTexts("relaunch-viewer-after")
        }
        let vc = app.buttons["viewer-close"].firstMatch
        if vc.exists && vc.isHittable { vc.tap(); sleep(1) }
        // C-21: an essay opened from Latest, the app ended from inside it.
        if openFromLatest("A Likely Story") {
            waitShown(30); for _ in 0..<3 { dragExact(from: 0.8, to: 0.3) }
            sleep(2); shot("C21-reading")
            XCUIDevice.shared.press(.home); sleep(3); app.terminate(); sleep(1)
            app.launch(); sleep(6); shot("C21-after-relaunch")
            state("C21-after-relaunch")
            tab("Home").tap(); sleep(2); shot("C21-home")
            note("C21-continue", button(containing: "Continue reading").exists ? button(containing: "Continue reading").label : "no Continue reading")
        }
    }
}
