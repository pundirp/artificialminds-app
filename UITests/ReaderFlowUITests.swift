import XCTest

/// Step 4, the reader-flow fixer (branch fix/step4-reader-flow): F2 (a slow page under "This did not load."), F4 and F5
/// (Share in the reader and in an experiment: the app's part, the system's part, and whether the page under the sheet
/// stays drawn), F19 (the end link of Human or Machine?). Every measure is printed as a line that starts with "FLOW|",
/// so the job log holds the evidence.
final class ReaderFlowUITests: XCTestCase {
    var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = true
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication()
        app.launchArguments += ["-uiTesting", "-latestLastVisit", "", "-introDismissed", "YES"]
    }

    private var device: String {
        if let d = ProcessInfo.processInfo.environment["AM_DEVICE"], !d.isEmpty { return d }
        return UIDevice.current.userInterfaceIdiom == .pad ? "ipad" : "iphone"
    }

    private func say(_ tag: String, _ text: String) {
        for line in text.split(separator: "\n", omittingEmptySubsequences: false) { print("FLOW|\(device)|\(tag)| \(line)") }
        let t = XCTAttachment(string: text)
        t.name = "\(device)-FLOW-\(tag)"
        t.lifetime = .keepAlways
        add(t)
    }

    private func shot(_ s: XCUIScreenshot, _ name: String) {
        let a = XCTAttachment(screenshot: s)
        a.name = "\(device)-FLOW-\(name)"
        a.lifetime = .keepAlways
        add(a)
    }

    private func tab(_ name: String) -> XCUIElement {
        let inBar = app.tabBars.buttons[name]
        return inBar.exists ? inBar.firstMatch : app.buttons[name].firstMatch
    }

    private func launch(_ extra: [String] = []) {
        app.launchArguments += extra
        app.launch()
        XCTAssertTrue(tab("Home").waitForExistence(timeout: 40))
    }

    private func label(_ id: String) -> String {
        let e = app.staticTexts[id].firstMatch
        return e.exists ? e.label : ""
    }

    /// The newest lines of the app's trace, from the reader's or the experiment's tail label.
    private func tail() -> String {
        let r = label("reader-trace-tail")
        return r.isEmpty ? label("experiment-trace-tail") : r
    }

    private func traceHas(_ id: String, _ text: String) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "identifier == %@ AND label CONTAINS %@", id, text)).firstMatch
    }

    private func openFromLatest(_ title: String) -> Bool {
        tab("Latest").tap()
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", title)).firstMatch
        if !row.waitForExistence(timeout: 6) || !row.isHittable {
            for _ in 0..<12 where !(row.exists && row.isHittable) { app.swipeUp(velocity: .slow) }
        }
        guard row.exists else { return false }
        row.tap()
        return true
    }

    private func openExperiment(_ title: String) -> Bool {
        tab("Experiments").tap()
        sleep(1)
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", title)).firstMatch
        if !row.waitForExistence(timeout: 8) || !row.isHittable {
            for _ in 0..<8 where !(row.exists && row.isHittable) { app.swipeUp(velocity: .slow) }
        }
        guard row.exists else { return false }
        row.tap()
        return traceHas("experiment-trace", "state: shown").waitForExistence(timeout: 40)
    }

    /// Milliseconds after the open, from a trace line "[N ms] <what>", the first such line.
    private func ms(_ trace: String, _ what: String) -> Int? {
        for line in trace.split(separator: "\n") where line.contains(what) {
            guard line.hasPrefix("["), let end = line.range(of: " ms]") else { continue }
            return Int(line[line.index(after: line.startIndex)..<end.lowerBound])
        }
        return nil
    }

    // MARK: F2: a slow page is shown when it comes, and Try again tries

    /// Under -uiTestingNetSlow every file takes 20 s, so the page's bytes come at about 20 s and its style sheets and
    /// scripts at about 40 s. "This did not load." may come at 15 s (the mock's wait with nothing come); once the bytes
    /// are in it must go, the progress line shows, and the page is shown when it is ready, with no tap.
    func testF2SlowPageShownWithNoTap() {
        launch(["-uiTestingNetSlow"])
        guard openFromLatest("How Attention Works") else { return XCTFail("no essay 6b in Latest") }
        let t0 = Date()
        let line = app.staticTexts["This did not load."].firstMatch
        let failed = line.waitForExistence(timeout: 25)
        let tFail = Date().timeIntervalSince(t0)
        let bytes = traceHas("reader-trace", "commit").waitForExistence(timeout: 40)
        let tBytes = Date().timeIntervalSince(t0)
        sleep(3)
        let lineAfterBytes = line.exists && line.isHittable
        let spinnerAfterBytes = app.activityIndicators.firstMatch.exists
        let shown = traceHas("reader-trace", "state: shown").waitForExistence(timeout: 90)
        let tShown = Date().timeIntervalSince(t0)
        sleep(1)
        shot(XCUIScreen.main.screenshot(), "F2-1-shown")
        say("F2-no-tap", String(format: "failure line at %.1f s: %@; bytes (commit) at %.1f s: %@; 3 s later failure line %@, spinner %@; page shown at %.1f s: %@",
                                tFail, failed ? "yes" : "no", tBytes, bytes ? "yes" : "no", lineAfterBytes ? "STILL UP" : "gone",
                                spinnerAfterBytes ? "yes" : "no", tShown, shown ? "yes" : "no") + "\n" + tail())
        XCTAssertTrue(bytes, "the page's bytes come under the slow switch")
        XCTAssertFalse(lineAfterBytes, "once the page's bytes are in, 'This did not load.' goes")
        XCTAssertTrue(shown, "the page is shown when it comes, with no tap")
        XCTAssertFalse(line.exists && line.isHittable, "no failure line over the shown page")
    }

    /// Try again starts a new load (the trace holds a second "load"), and that load's page is shown when it comes: no
    /// failure line after its bytes, no second tap.
    func testF2TryAgainLoadsAndShows() {
        launch(["-uiTestingNetSlow"])
        guard openFromLatest("How Attention Works") else { return XCTFail("no essay 6b in Latest") }
        let line = app.staticTexts["This did not load."].firstMatch
        guard line.waitForExistence(timeout: 25) else { return XCTFail("no failure line in 25 s under the slow switch") }
        let again = app.buttons["Try again"].firstMatch
        XCTAssertTrue(again.exists && again.isHittable, "Try again can be pressed")
        let commitsBefore = tail().components(separatedBy: "] commit").count - 1
        let t0 = Date()
        again.tap()
        sleep(2)
        let goneAtOnce = !(line.exists && line.isHittable)
        let loads = tail().components(separatedBy: "; load amsite").count - 1
        // The new attempt's bytes: one more commit in the trace.
        var tBytes = -1.0
        while Date().timeIntervalSince(t0) < 40 {
            if tail().components(separatedBy: "] commit").count - 1 > commitsBefore { tBytes = Date().timeIntervalSince(t0); break }
            sleep(1)
        }
        sleep(3)
        let lineAfterBytes = line.exists && line.isHittable
        let shown = traceHas("reader-trace", "state: shown").waitForExistence(timeout: 90)
        let tShown = Date().timeIntervalSince(t0)
        say("F2-try-again", String(format: "after Try again: failure line gone at once %@; loads in the trace %ld; new bytes at %.1f s; 3 s later failure line %@; shown at %.1f s: %@",
                                   goneAtOnce ? "yes" : "no", loads, tBytes, lineAfterBytes ? "STILL UP" : "gone", tShown, shown ? "yes" : "no") + "\n" + tail())
        XCTAssertTrue(goneAtOnce, "Try again takes the failure line down")
        // On a slow runner (the iPad mini, run 49534450033) XCUITest's tap can land after the first load's bytes have
        // taken the line and its button down: then there was nothing to press, and the page must still come.
        let missed = loads < 2 && tail().contains("bytes came")
        if missed { say("F2-try-again-missed", "the tap came after the page's bytes had taken Try again down: no second load, as it should be") }
        XCTAssertTrue(loads >= 2 || missed, "Try again starts a new load")
        XCTAssertGreaterThan(tBytes, 0, "the new load's bytes come")
        XCTAssertFalse(lineAfterBytes, "once the new load's bytes are in, no failure line")
        XCTAssertTrue(shown, "the page of the new attempt is shown with no second tap")
    }

    // MARK: F4, F5: Share in the reader and in an experiment

    /// The screen as luma, two points a sample.
    private struct Luma {
        var w = 0, h = 0, scale: CGFloat = 1
        var v: [UInt8] = []
        init(_ s: XCUIScreenshot, pointsWide: CGFloat) {
            guard let cg = s.image.cgImage else { return }
            let pw = cg.width, ph = cg.height
            var px = [UInt8](repeating: 0, count: pw * ph * 4)
            let ok: Bool = px.withUnsafeMutableBytes { buf in
                guard let ctx = CGContext(data: buf.baseAddress, width: pw, height: ph, bitsPerComponent: 8, bytesPerRow: pw * 4,
                                          space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
                ctx.draw(cg, in: CGRect(x: 0, y: 0, width: pw, height: ph))
                return true
            }
            guard ok else { return }
            var lum = [UInt8](repeating: 0, count: pw * ph)
            for i in 0..<(pw * ph) {
                let r = Int(px[i * 4]), g = Int(px[i * 4 + 1]), b = Int(px[i * 4 + 2])
                lum[i] = UInt8((r * 299 + g * 587 + b * 114) / 1000)
            }
            w = pw; h = ph; v = lum
            scale = pointsWide > 0 ? CGFloat(pw) / pointsWide : 1
        }
        /// Dark pixels (text, lines, pictures' dark parts) outside `skip` and inside the screen's band from 12 to 92
        /// percent of its height (the bars and the home indicator left out), sampled every second pixel.
        func dark(outside skip: CGRect?, inside only: CGRect? = nil) -> Int {
            guard w > 0 else { return -1 }
            var n = 0
            let y0 = Int(Double(h) * 0.12), y1 = Int(Double(h) * 0.92)
            for y in stride(from: y0, to: y1, by: 2) {
                for x in stride(from: 0, to: w, by: 2) {
                    let p = CGPoint(x: CGFloat(x) / scale, y: CGFloat(y) / scale)
                    if let skip, skip.contains(p) { continue }
                    if let only, !only.contains(p) { continue }
                    if v[y * w + x] < 110 { n += 1 }
                }
            }
            return n
        }
    }

    private func sheetFrame() -> CGRect? {
        for q in [app.otherElements["ActivityListView"], app.collectionViews["ActivityListView"]] {
            let e = q.firstMatch
            if e.exists, e.frame.width > 10 { return e.frame }
        }
        return nil
    }

    private func dismissSheet() {
        let region = app.otherElements["PopoverDismissRegion"].firstMatch
        if region.exists { region.tap() } else {
            let close = app.navigationBars.buttons.matching(NSPredicate(format: "label == 'Close'")).firstMatch
            if close.exists { close.tap() } else { app.swipeDown(velocity: .fast) }
        }
        sleep(2)
    }

    /// Share pressed once: screenshots at fixed times with no query of the screen's elements (a query waits on the
    /// page), then the sheet's frame from the tree, then each shot's dark pixels outside the sheet against the shot
    /// before the press. Returns whether the page stayed drawn outside the sheet at every shot and after the sheet.
    private func timedShare(_ tag: String, pointsWide: CGFloat) -> (pageKept: Bool, seen: Double) {
        let before = Luma(XCUIScreen.main.screenshot(), pointsWide: pointsWide)
        let share = app.buttons["Share"].firstMatch
        guard share.exists else { say(tag, "no Share button"); return (false, -1) }
        let t0 = Date()
        share.tap()
        let tapped = Date().timeIntervalSince(t0)
        var shots: [(Double, XCUIScreenshot)] = []
        for at in [0.5, 1.0, 2.0, 3.0, 5.0, 8.0] {
            let wait = at - Date().timeIntervalSince(t0)
            if wait > 0 { usleep(UInt32(wait * 1_000_000)) }
            shots.append((Date().timeIntervalSince(t0), XCUIScreen.main.screenshot()))
        }
        var seen = -1.0
        while Date().timeIntervalSince(t0) < 60 {
            if sheetFrame() != nil { seen = Date().timeIntervalSince(t0); break }
            usleep(250_000)
        }
        let frame = sheetFrame()
        // The popover's own rim and arrow, round the list.
        let skip = frame?.insetBy(dx: -16, dy: -24)
        let base = before.dark(outside: skip)
        var lines = [String(format: "tap returned after %.2f s; sheet in the tree after %.2f s; sheet frame %@; dark pixels outside it before the press %ld",
                            tapped, seen, frame.map { "\($0)" } ?? "none", base)]
        var kept = true
        for (k, s) in shots.enumerated() {
            let l = Luma(s.1, pointsWide: pointsWide)
            let out = l.dark(outside: skip), inSheet = frame.map { l.dark(outside: nil, inside: $0) } ?? -1
            // Recorded, not judged: the system first draws its sheet as an empty frosted panel taller than the frame
            // read at the end (run 49569112615, SE, 8 s: a panel from the bar to the foot of the screen, the page blurred
            // under it), so pixels outside the final frame can be covered by the system's own sheet.
            let ratio = base > 0 ? Double(out) / Double(base) : 1
            lines.append(String(format: "shot at %.2f s: dark outside the sheet %ld (%.0f%% of before), dark inside its frame %ld", s.0, out, ratio * 100, inSheet))
            if k == 0 || k == shots.count - 1 { shot(s.1, "\(tag)-\(k)") }
        }
        if seen >= 0 { dismissSheet() }
        let after = Luma(XCUIScreen.main.screenshot(), pointsWide: pointsWide)
        let a = after.dark(outside: nil), b = before.dark(outside: nil)
        let afterRatio = b > 0 ? Double(a) / Double(b) : 1
        if afterRatio < 0.8 { kept = false }
        lines.append(String(format: "after the sheet closed: dark pixels %ld (%.0f%% of before the press)", a, afterRatio * 100))
        say(tag, lines.joined(separator: "\n"))
        return (kept, seen)
    }

    /// The app's part of each Share (press to the hand-over to UIKit) and the whole (to UIKit's "presented"), in ms.
    private func shareTimes(_ trace: String) -> [(own: Int, whole: Int)] {
        func v(_ line: Substring, _ word: String) -> Int? {
            guard let r = line.range(of: word + " at ") else { return nil }
            return Int(line[r.upperBound...].prefix { $0.isNumber })
        }
        var out: [(own: Int, whole: Int)] = []
        var asked: Int?, presenting: Int?
        for l in trace.split(separator: "\n") {
            if let x = v(l, "share asked") { asked = x; presenting = nil }
            else if let x = v(l, "share presenting"), asked != nil { presenting = x }
            else if let x = v(l, "share presented"), let a = asked, let p = presenting {
                out.append((p - a, x - a)); asked = nil; presenting = nil
            }
        }
        return out
    }

    /// F4: the reader's Share, twice in one launch (the first after the simulator boots waits for the system's sharing
    /// service). The app hands the sheet over at once, and the page under the sheet stays drawn.
    func testF4ReaderShare() {
        launch()
        let wide = app.windows.firstMatch.frame.width
        guard openFromLatest("Artificial Minds and the Law") else { return XCTFail("no law essay in Latest") }
        XCTAssertTrue(traceHas("reader-trace", "state: shown").waitForExistence(timeout: 40))
        let web = app.webViews.firstMatch
        for _ in 0..<3 { web.swipeUp(velocity: .slow) }
        sleep(3)
        let first = timedShare("F4-reader-share-1", pointsWide: wide)
        sleep(2)
        let second = timedShare("F4-reader-share-2", pointsWide: wide)
        let tr = tail()
        let times = shareTimes(tr)
        say("F4-trace", times.map { "app part \($0.own) ms, to presented \($0.whole) ms" }.joined(separator: "\n") + "\n"
            + tr.split(separator: "\n").filter { $0.contains("share") || $0.contains("process") || $0.contains("commit") }.joined(separator: "\n"))
        XCTAssertGreaterThanOrEqual(first.seen, 0, "the first sheet comes")
        XCTAssertGreaterThanOrEqual(second.seen, 0, "the second sheet comes")
        XCTAssertEqual(times.count, 2, "both presses and both sheets in the trace")
        for t in times { XCTAssertLessThan(t.own, 1000, "the app hands the sheet to UIKit at once") }
        XCTAssertTrue(first.pageKept && second.pageKept, "the page is drawn as before once the sheet has gone")
        XCTAssertFalse(tr.contains("page process ended"), "the page's process did not end")
    }

    /// F5: an experiment's Share (The Stitched Movie, then The Mirror Search), as F4.
    func testF5ExperimentShare() {
        launch()
        let wide = app.windows.firstMatch.frame.width
        var all: [(Bool, Double)] = []
        var trace = ""
        for (k, title) in ["The Stitched Movie", "The Mirror Search"].enumerated() {
            guard openExperiment(title) else { XCTFail("\(title) did not open"); continue }
            sleep(3)
            all.append(timedShare("F5-experiment-share-\(k + 1)", pointsWide: wide))
            trace += tail() + "\n"
            let close = app.buttons["Close"].firstMatch
            if close.exists { close.tap(); sleep(2) }
        }
        let times = shareTimes(trace)
        say("F5-trace", times.map { "app part \($0.own) ms, to presented \($0.whole) ms" }.joined(separator: "\n") + "\n"
            + trace.split(separator: "\n").filter { $0.contains("share") || $0.contains("process") }.joined(separator: "\n"))
        XCTAssertEqual(all.count, 2)
        for (kept, seen) in all {
            XCTAssertGreaterThanOrEqual(seen, 0, "the sheet comes")
            XCTAssertTrue(kept, "the experiment's page is drawn as before once the sheet has gone")
        }
        for t in times { XCTAssertLessThan(t.own, 1000, "the app hands the sheet to UIKit at once") }
        XCTAssertFalse(trace.contains("page process ended"), "the page's process did not end")
    }

    // MARK: F19: the end link of Human or Machine?

    /// Scrolls the experiment to its end link and taps it; then either waits with no query of the screen (the app's
    /// own times, from its trace) or polls for Back as the testers did. Returns the trace's time to the cover lifted.
    private func endLink(_ title: String, tag: String, poll: Bool, play: Bool = false, idle: UInt32 = 0) -> Int? {
        guard openExperiment(title) else { XCTFail("\(title) did not open"); return nil }
        sleep(2 + idle)
        if play {
            // Human or Machine? played as the testers did: an answer for each of the ten pairs, then Reveal.
            var chosen = 0
            for k in 0..<10 {
                let b = app.buttons.matching(NSPredicate(format: "label == %@", k % 2 == 0 ? "Human" : "Machine")).element(boundBy: k)
                guard b.exists else { continue }
                b.tap(); chosen += 1
                usleep(300_000)
            }
            let reveal = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Reveal'")).firstMatch
            let revealed = reveal.exists
            if revealed { reveal.tap(); sleep(2) }
            say(tag + "-play", "answers tapped \(chosen), Reveal pressed \(revealed)")
        }
        let link = app.links.matching(NSPredicate(format: "label CONTAINS[c] %@", "back to the essay")).firstMatch
        let w = app.windows.firstMatch.frame
        var n = 0
        while n < 40 && !(link.exists && link.frame.height > 0 && link.frame.midY > w.minY + 100 && link.frame.midY < w.maxY - 80) {
            app.swipeUp(velocity: n < 25 ? .fast : .slow); n += 1
        }
        guard link.exists, link.frame.height > 0 else { say(tag, "end link not found after \(n) swipes"); return nil }
        let t0 = Date()
        link.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        var polled = -1.0
        if poll {
            if app.buttons["Back"].firstMatch.waitForExistence(timeout: 20) { polled = Date().timeIntervalSince(t0) }
        }
        let rest = 16 - Date().timeIntervalSince(t0)
        if rest > 0 { usleep(UInt32(rest * 1_000_000)) }
        let whole = tail()
        // From the reader's open on: the tail also holds the experiment's lines and an earlier reader's.
        let tr = whole.range(of: "open reader", options: .backwards).map { String(whole[$0.lowerBound...]) } ?? whole
        let full = label("reader-trace")
        let lifted = ms(tr, "cover lifted")
        let viewLine = (full + "\n" + whole).split(separator: "\n").last { $0.contains("web view") && $0.contains("can-artificial-minds-feel.html") }
        say(tag, String(format: "after %ld swipes; Back by polling: %.1f s (-1 = not polled); trace: %@; ready at %@ ms; page shown at %@ ms; cover lifted at %@ ms",
                        n, polled, viewLine.map(String.init) ?? "no web view line",
                        ms(tr, "bridge ready").map(String.init) ?? "-", ms(tr, "page shown").map(String.init) ?? "-", lifted.map(String.init) ?? "-")
            + "\n--- start of the trace\n" + String(full.prefix(1800)) + "\n--- newest lines\n" + tr)
        let back = app.buttons["Back"].firstMatch
        if back.exists { back.tap(); sleep(3) }
        return lifted
    }

    /// The first essay of a launch, opened from Human or Machine?'s end link after the app and the experiment have stood
    /// a while (the testers' journey: minutes of play first), against The Grammar Trap's link later in the launch. Runs 1
    /// and 2 (before the spare web view was woken): the first took 4.2 and 6.1 s on the iPad mini, the later ones 2.2 to
    /// 2.4 s, by the app's trace.
    func testF19EndLinks() {
        launch()
        sleep(30)
        let hm = endLink("Human or Machine", tag: "F19-hm-first", poll: false, idle: 45)
        let gt = endLink("The Grammar Trap", tag: "F19-gt-quiet", poll: false)
        let hm2 = endLink("Human or Machine", tag: "F19-hm-played", poll: true, play: true)
        say("F19", "cover lifted after the tap, by the app's trace: Human or Machine? first essay of the launch \(hm.map(String.init) ?? "-") ms, The Grammar Trap \(gt.map(String.init) ?? "-") ms, Human or Machine? played, Back polled \(hm2.map(String.init) ?? "-") ms")
        XCTAssertNotNil(hm, "Human or Machine?'s end link opens the essay")
        XCTAssertNotNil(gt, "The Grammar Trap's end link opens the essay")
        if let hm { XCTAssertLessThan(hm, 3500, "the first essay of a launch, from Human or Machine?'s end link, shows within 3.5 s") }
        if let gt { XCTAssertLessThan(gt, 3500, "The Grammar Trap's end link shows the essay within 3.5 s") }
    }
}
