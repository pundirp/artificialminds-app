import XCTest
import UIKit
import ObjectiveC

/// Blind tester A, retest round (commit 3336efd): the round-1 rows again and the places round 1 could not reach.
/// XCUITest's wait for the app to go idle is switched off here (it costs 10 to 20 s per gesture on a long web page,
/// makes taps within one second impossible and hangs where an animation never ends); every step waits explicitly.
class BlindA2Base: BlindABase {
    static var fastInstalled = false

    static func noQuiescence() {
        guard !fastInstalled else { return }
        fastInstalled = true
        guard let cls = NSClassFromString("XCUIApplicationProcess") else { return }
        let one: @convention(block) (AnyObject, Bool) -> Void = { _, _ in }
        let two: @convention(block) (AnyObject, Bool, Bool) -> Void = { _, _, _ in }
        if let m = class_getInstanceMethod(cls, NSSelectorFromString("waitForQuiescenceIncludingAnimationsIdle:")) {
            method_setImplementation(m, imp_implementationWithBlock(unsafeBitCast(one, to: AnyObject.self)))
        }
        if let m = class_getInstanceMethod(cls, NSSelectorFromString("waitForQuiescenceIncludingAnimationsIdle:isPreEvent:")) {
            method_setImplementation(m, imp_implementationWithBlock(unsafeBitCast(two, to: AnyObject.self)))
        }
    }

    override func setUp() {
        super.setUp()
        BlindA2Base.noQuiescence()
    }

    /// The topmost web view (an experiment's sheet over the essay), not the first one.
    override var web: XCUIElement {
        let n = app.webViews.count
        return n > 1 ? app.webViews.element(boundBy: n - 1) : app.webViews.firstMatch
    }

    // MARK: Gestures by coordinates (no element lookups in the web page)

    func pt(_ x: CGFloat, _ y: CGFloat) -> XCUICoordinate {
        app.coordinate(withNormalizedOffset: CGVector(dx: x, dy: y))
    }

    /// A drag that stops where it ends (no momentum): moves the page by about (from - to) of the screen height.
    func dragExact(from: CGFloat, to: CGFloat, x: CGFloat = 0.5) {
        pt(x, from).press(forDuration: 0.05, thenDragTo: pt(x, to), withVelocity: XCUIGestureVelocity(rawValue: 500), thenHoldForDuration: 0.3)
        usleep(400_000)
    }

    func flickUp(_ v: CGFloat = 5000) {
        pt(0.5, 0.78).press(forDuration: 0.02, thenDragTo: pt(0.5, 0.3), withVelocity: XCUIGestureVelocity(rawValue: v), thenHoldForDuration: 0)
    }

    func flickDown(_ v: CGFloat = 5000) {
        pt(0.5, 0.3).press(forDuration: 0.02, thenDragTo: pt(0.5, 0.78), withVelocity: XCUIGestureVelocity(rawValue: v), thenHoldForDuration: 0)
    }

    func screenPNG() -> Data { XCUIScreen.main.screenshot().pngRepresentation }

    /// Flicks up until two screenshots in a row are the same (the end).
    @discardableResult
    func toEnd(_ max: Int = 60, v: CGFloat = 7000) -> Int {
        var last = Data()
        for i in 0..<max {
            flickUp(v)
            usleep(1_800_000)
            let d = screenPNG()
            if d == last { return i }
            last = d
        }
        return max
    }

    func shotsOver(_ name: String, _ times: [Double]) {
        var t0 = 0.0
        for t in times {
            usleep(useconds_t(max(0, t - t0) * 1_000_000)); t0 = t
            shot("\(name)-\(String(format: "%.1f", t))s")
        }
    }

    var trace: String {
        for id in ["reader-trace", "experiment-trace"] {
            let t = app.staticTexts[id].firstMatch
            if t.exists { return id + ": " + String(t.label.suffix(1500)) }
        }
        return "(no trace)"
    }

    var barTitle: String {
        let t = app.staticTexts["bar-title"].firstMatch
        return t.exists ? t.label : "(no bar-title)"
    }

    func state(_ name: String) {
        var present: [String] = []
        for id in ["Back", "Close", "Contents", "Share", "More", "Done", "viewer-close", "Search", "Settings"] {
            let b = app.buttons[id].firstMatch
            if b.exists { present.append(id + (b.isHittable ? "" : "(hidden)")) }
        }
        note(name + "-state", "app \(app.state.rawValue) safari \(safari.state.rawValue) bar '\(barTitle)'\nbuttons: \(present.joined(separator: ", "))\n\(trace)")
    }

    override func readerBack() {
        let b = app.buttons["Back"].firstMatch
        if !(b.exists && b.isHittable) { dragExact(from: 0.4, to: 0.55); sleep(1) }
        if b.exists && b.isHittable { b.tap() } else { note("back-missing", "Back not hittable"); edgeSwipeBack() }
        sleep(2)
    }

    /// Scrolls the page until a link whose label contains `text` is in the middle part of the screen; its frame.
    func bringLink(_ text: String, types: Set<XCUIElement.ElementType> = [.link], tries: Int = 8) -> CGRect? {
        let h = screenSize().height
        for _ in 0..<tries {
            let all = snaps(types, under: web).filter { $0.label.localizedCaseInsensitiveContains(text) && $0.frame.width > 2 }
            guard let l = all.min(by: { abs($0.frame.midY - h / 2) < abs($1.frame.midY - h / 2) }) else { return nil }
            if l.frame.minY > 130 && l.frame.maxY < h - 110 { return l.frame }
            let delta = l.frame.midY - h * 0.5
            if abs(delta) > 3 * h {
                let n = Int(abs(delta) / (h * 0.55))
                for _ in 0..<min(n, 25) { delta > 0 ? dragExact(from: 0.82, to: 0.27) : dragExact(from: 0.27, to: 0.82) }
            } else {
                var left = delta
                while abs(left) > 40 {
                    let step = max(-0.55, min(0.55, left / h))
                    if step > 0 { dragExact(from: 0.8, to: 0.8 - step) } else { dragExact(from: 0.25, to: 0.25 - step) }
                    left -= step * h
                }
            }
            sleep(1)
        }
        return nil
    }

    /// How different two screenshots are: the share of sampled pixels that differ clearly (0 = same).
    func diff(_ a: Data, _ b: Data) -> Double {
        guard let ia = UIImage(data: a)?.cgImage, let ib = UIImage(data: b)?.cgImage else { return 1 }
        func px(_ i: CGImage) -> [UInt8] {
            let w = 90, h = 160
            var buf = [UInt8](repeating: 0, count: w * h * 4)
            let ctx = CGContext(data: &buf, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
            ctx?.draw(i, in: CGRect(x: 0, y: 0, width: w, height: h))
            return buf
        }
        let pa = px(ia), pb = px(ib)
        var n = 0
        for i in stride(from: 0, to: pa.count, by: 4) {
            if abs(Int(pa[i]) - Int(pb[i])) + abs(Int(pa[i + 1]) - Int(pb[i + 1])) + abs(Int(pa[i + 2]) - Int(pb[i + 2])) > 60 { n += 1 }
        }
        return Double(n) / Double(pa.count / 4)
    }

    /// Scrolls a native list (no momentum) until a button containing the text is hittable, waits for it to settle, taps it.
    func settleTap(_ text: String, max: Int = 14) -> Bool {
        let b = button(containing: text)
        let h = screenSize().height
        for i in 0..<max {
            if b.exists && b.isHittable && b.frame.minY > 90 && b.frame.maxY < h - 90 {
                sleep(1)
                let before = screenPNG()
                b.tap()
                usleep(1_200_000)
                if diff(before, screenPNG()) > 0.02 { return true }
                if b.exists && b.isHittable { b.tap(); sleep(1) }
                return true
            }
            dragExact(from: 0.75, to: i < max / 2 ? 0.4 : 0.45)
            usleep(500_000)
        }
        return false
    }

    override func scrollAndTap(_ text: String, max: Int = 14) -> Bool { settleTap(text, max: max) }

    override func openFromLatest(_ title: String) -> Bool {
        tab("Latest").tap()
        sleep(2)
        tab("Latest").tap()   // the tab again: to the top
        sleep(2)
        for _ in 0..<2 { flickDown(3000) }
        sleep(2)
        return settleTap(title, max: 16)
    }

    override func openContents() -> Bool {
        let c = app.buttons["Contents"].firstMatch
        if !(c.exists && c.isHittable) { dragExact(from: 0.4, to: 0.55); sleep(1) }
        guard c.waitForExistence(timeout: 5), c.isHittable else { return false }
        c.tap()
        sleep(2)
        return true
    }

    /// Several taps in one synthesized event (XCTest's private event record), `gap` seconds apart: taps faster than
    /// XCUITest's own (about one per second). Returns false when the private classes are not there.
    func rapidTaps(_ points: [CGPoint], gap: Double) -> Bool {
        guard let pathCls = NSClassFromString("XCPointerEventPath") as? NSObject.Type,
              let recCls = NSClassFromString("XCSynthesizedEventRecord") as? NSObject.Type else { note("rapid-api", "no classes"); return false }
        typealias InitPath = @convention(c) (AnyObject, Selector, CGPoint, Double) -> Unmanaged<AnyObject>
        typealias Lift = @convention(c) (AnyObject, Selector, Double) -> Void
        typealias InitRec = @convention(c) (AnyObject, Selector, NSString, Int) -> Unmanaged<AnyObject>
        typealias AddPath = @convention(c) (AnyObject, Selector, AnyObject) -> Void
        typealias Synth = @convention(c) (AnyObject, Selector, AnyObject, AnyObject) -> Void
        let selInitPath = NSSelectorFromString("initForTouchAtPoint:offset:")
        let selLift = NSSelectorFromString("liftUpAtOffset:")
        let selInitRec = NSSelectorFromString("initWithName:interfaceOrientation:")
        let selAdd = NSSelectorFromString("addPointerEventPath:")
        guard pathCls.instancesRespond(to: selInitPath), pathCls.instancesRespond(to: selLift),
              recCls.instancesRespond(to: selInitRec), recCls.instancesRespond(to: selAdd) else { note("rapid-api", "no selectors"); return false }
        typealias Alloc = @convention(c) (AnyClass, Selector) -> Unmanaged<AnyObject>
        let selAlloc = NSSelectorFromString("alloc")
        func alloc(_ c: AnyClass) -> AnyObject? {
            guard let m = class_getClassMethod(c, selAlloc) else { return nil }
            return unsafeBitCast(method_getImplementation(m), to: Alloc.self)(c, selAlloc).takeUnretainedValue()
        }
        guard let recAlloc = alloc(recCls) else { return false }
        let rec = unsafeBitCast(recCls.instanceMethod(for: selInitRec), to: InitRec.self)(recAlloc, selInitRec, "blind-rapid" as NSString, 1).takeRetainedValue()
        for (i, p) in points.enumerated() {
            guard let pAlloc = alloc(pathCls) else { return false }
            let path = unsafeBitCast(pathCls.instanceMethod(for: selInitPath), to: InitPath.self)(pAlloc, selInitPath, p, Double(i) * gap).takeRetainedValue()
            unsafeBitCast(pathCls.instanceMethod(for: selLift), to: Lift.self)(path, selLift, Double(i) * gap + 0.06)
            unsafeBitCast(recCls.instanceMethod(for: selAdd), to: AddPath.self)(rec, selAdd, path)
        }
        let selSynth = NSSelectorFromString("synthesizeEvent:completion:")
        var target: AnyObject? = nil
        let selES = NSSelectorFromString("eventSynthesizer")
        if XCUIDevice.shared.responds(to: selES), let es = XCUIDevice.shared.perform(selES)?.takeUnretainedValue(), es.responds(to: selSynth) { target = es }
        if target == nil, let sess: AnyClass = NSClassFromString("XCTRunnerDaemonSession"), let m = class_getClassMethod(sess, NSSelectorFromString("sharedSession")) {
            let shared = unsafeBitCast(method_getImplementation(m), to: Alloc.self)(sess, NSSelectorFromString("sharedSession")).takeUnretainedValue()
            if shared.responds(to: selSynth) { target = shared }
        }
        guard let t = target, let tObj = t as? NSObject else { note("rapid-api", "no synthesizer"); return false }
        let done = expectation(description: "rapid")
        var result = "no answer"
        let block: @convention(block) (Bool, NSError?) -> Void = { ok, err in
            result = "ok \(ok) error \(String(describing: err))"; done.fulfill() }
        unsafeBitCast(tObj.method(for: selSynth), to: Synth.self)(t, selSynth, rec, unsafeBitCast(block, to: AnyObject.self))
        wait(for: [done], timeout: 10)
        note("rapid-api-result", result)
        return true
    }

    /// Taps the bar's Settings or Search and waits for its sheet (Done); one more tap if it did not come.
    func openSheet(_ name: String) {
        let done = app.buttons["Done"].firstMatch
        for _ in 0..<3 {
            let b = app.buttons[name].firstMatch
            if b.waitForExistence(timeout: 4) && b.isHittable { b.tap() }
            if done.waitForExistence(timeout: 4) { sleep(1); return }
            if app.buttons["Back"].firstMatch.exists { readerBack() }
        }
        note("sheet-\(name)-missing", "no Done after tapping \(name)")
    }

    func closeExperiment() {
        let c = app.buttons["Close"].firstMatch
        if c.exists && c.isHittable { c.tap(); sleep(2) }
    }

    func dismissAnySheet() {
        for n in ["Close", "Cancel", "Done"] {
            let b = app.buttons[n].firstMatch
            if b.exists && b.isHittable { b.tap(); sleep(1); return }
        }
    }

    /// After a tap on a link: what opened, in shots at 0.5, 1.5 and 4 s; then back to where we were.
    func judgeTap(_ name: String, label: String, before: Data, backToTitle: String) {
        shotsOver(name, [0.5, 1.5, 4, 8])
        var what = ""
        if safari.state == .runningForeground {
            what = "Safari opened"
            sleep(3); shot(name + "-safari")
            app.activate(); sleep(2)
        } else if app.state != .runningForeground {
            what = "left the app; safari state \(safari.state.rawValue)"
            sleep(2); shot(name + "-elsewhere")
            app.activate(); sleep(2)
        } else if diff(before, screenPNG()) < 0.03 {
            what = "NOTHING CHANGED (dead tap?) diff \(diff(before, screenPNG()))"
        } else {
            what = "in app, bar '\(barTitle)'"
        }
        note(name + "-result", "tapped '\(label)': \(what)\n\(trace)")
        shot(name + "-judged")
    }
}

final class BlindA2Tests: BlindA2Base {

    let pieces: [(String, String)] = [("2a", "Can Artificial Minds Feel"), ("2b", "Artificial Minds and the Law"),
                                      ("3", "Who Learns Faster"), ("4", "A Likely Story"), ("5", "A Talking Machine"),
                                      ("6a", "Who Killed Aldous Finch"), ("6b", "How Attention Works"),
                                      ("7", "The AI-Future Canon"), ("8", "Your Order Is on the Truck"),
                                      ("9", "Folding a Protein"), ("10", "Same Camera")]
    let pieceWords = ["Can Artificial Minds Feel", "Artificial Minds and the Law", "Who Learns Faster", "A Likely Story",
                      "A Talking Machine", "Who Killed Aldous Finch", "How Attention Works", "AI-Future Canon",
                      "Your Order Is on the Truck", "Folding a Protein", "Same Camera", "Still Point"]

    func band(_ n: Int) -> XCUIElement { app.descendants(matching: .any)["band-\(n)"].firstMatch }

    // MARK: Home: A01, A04, A05, A10, A12, C-05, rapid taps

    func testR01_Home() {
        launch()
        sleep(3)
        shot("home-top"); audit("home")
        let close = app.buttons["intro-close"].firstMatch
        note("intro-close", close.exists ? "frame \(close.frame)" : "no intro-close")
        // Titles of every band (A05, C-05).
        var titles: [String] = []
        for n in 1...10 {
            let t = app.descendants(matching: .any)["band-title-\(n)"].firstMatch
            titles.append("\(n): " + (t.exists ? "'\(t.label)' \(t.frame)" : "-"))
        }
        note("band-titles", titles.joined(separator: "\n"))
        if close.exists { close.tap(); sleep(2); shot("intro-closed") }
        for _ in 0..<2 { dragExact(from: 0.8, to: 0.35) }
        sleep(1); shot("bands-1"); dragExact(from: 0.8, to: 0.35); sleep(1); shot("bands-2")
        dragExact(from: 0.8, to: 0.35); sleep(1); shot("bands-3")
        for _ in 0..<5 { flickDown() }
        sleep(2)
        // A01: band 1, band 2, then band 3 while 2 is open.
        for n in [1, 2] { let b = band(n); for _ in 0..<6 where !(b.exists && b.isHittable) { dragExact(from: 0.8, to: 0.5) }; if b.exists { b.tap() }; sleep(2) }
        dragExact(from: 0.75, to: 0.55); sleep(1)
        let b3 = band(3)
        for _ in 0..<6 where !(b3.exists && b3.isHittable) { dragExact(from: 0.8, to: 0.55) }
        if b3.exists { b3.tap(); shotsOver("A01-card3", [0.3, 1, 2.5]) }
        // Rapid taps: three bands within a second, several times.
        for round in 0..<4 {
            tab("Home").tap(); sleep(1)
            for _ in 0..<5 { flickDown() }
            sleep(3)
            if round % 2 == 1 { dragExact(from: 0.8, to: 0.45); sleep(1) }
            var frames: [(Int, CGRect)] = []
            let h = screenSize().height
            for n in 1...10 {
                let b = band(n)
                if b.exists { let f = b.frame; if f.minY > 60 && f.maxY < h - 60 { frames.append((n, f)) } }
            }
            let pick = Array(frames.prefix(round % 2 == 0 ? 3 : 4).suffix(3))
            note("rapid-\(round)-bands", pick.map { "\($0.0)" }.joined(separator: ","))
            let t0 = Date()
            let pts = pick.map { CGPoint(x: $0.1.midX, y: $0.1.midY) }
            if !rapidTaps(pts, gap: round < 2 ? 0.3 : 0.15) { for (_, f) in pick { tapAt(f) } }
            note("rapid-\(round)-time", "three taps sent in \(Date().timeIntervalSince(t0)) s")
            shotsOver("rapid-\(round)", [0.3, 1.0, 2.5, 5])
            let closed = (1...10).filter { band($0).exists }
            note("rapid-\(round)-closed", "closed bands: \(closed)")
            if app.buttons["Back"].firstMatch.exists { note("rapid-\(round)-reader", "a reader opened"); readerBack() }
            if app.buttons["Close"].firstMatch.exists && !app.buttons["intro-close"].firstMatch.exists { closeExperiment() }
        }
        // Open and close fast: a card, Read, Back at once.
        for _ in 0..<5 { flickDown() }
        sleep(2)
        let b2 = band(2)
        if b2.exists { b2.tap(); sleep(1) }
        let read = app.buttons.matching(NSPredicate(format: "label == 'Read'")).firstMatch
        if read.exists && read.isHittable {
            read.tap(); usleep(300_000)
            let back = app.buttons["Back"].firstMatch
            if back.exists { back.tap() }
            shotsOver("read-back-fast", [0.3, 1.5, 4])
        }
        // A04: card 5 open, bands 6 to 10 in view, turn and back.
        for _ in 0..<5 { flickDown() }
        sleep(1)
        let b5 = band(5)
        for _ in 0..<6 where !(b5.exists && b5.isHittable) { dragExact(from: 0.8, to: 0.5) }
        if b5.exists { b5.tap(); sleep(2) }
        dragExact(from: 0.8, to: 0.4); sleep(1)
        shot("A04-before")
        rotate(.landscapeLeft); sleep(1); shot("A04-landscape"); audit("home-landscape")
        rotate(.portrait); sleep(1); shot("A04-after")
        // End of Home.
        toEnd(20); shot("home-end")
    }

    // MARK: Reader, essay 2a: A02, A03, A06, A07, A13, C-10, the five experiment links and their "From the essay"

    func testR02_FeelLinks() {
        launch()
        guard openFromLatest("Can Artificial Minds Feel") else { note("no-feel", ""); return }
        shotsOver("feel-cover", [0.1, 0.4, 0.8, 1.5])
        waitShown(); shot("feel-page")
        note("feel-trace", trace)
        rotate(.landscapeLeft); shot("feel-top-landscape"); rotate(.portrait)
        // A02: a short scroll, the bars hide; the status bar.
        dragExact(from: 0.7, to: 0.55); sleep(1); shot("A02-scrolled-a-little")
        dragExact(from: 0.8, to: 0.3); sleep(1); shot("A02-scrolled-more")
        dragExact(from: 0.4, to: 0.5); sleep(1); shot("A02-bars-back")
        rotate(.landscapeLeft); sleep(1); shot("A03-landscape-partway"); rotate(.portrait); sleep(1); shot("A03-portrait-again")
        // A13: More, Larger, then More again.
        let more = app.buttons["More"].firstMatch
        if !(more.exists && more.isHittable) { dragExact(from: 0.4, to: 0.5); sleep(1) }
        if more.exists && more.isHittable {
            more.tap(); sleep(1); shot("A13-more")
            let larger = app.buttons["Larger"].firstMatch
            if larger.exists { larger.tap(); sleep(2); shot("A13-after-larger")
                note("A13-more-after-larger", "More hittable: \(more.exists && more.isHittable)")
                if more.exists && more.isHittable { more.tap(); sleep(1); let s = app.buttons["Smaller"].firstMatch; if s.exists { s.tap(); sleep(2) }; shot("A13-after-smaller") }
                else { dragExact(from: 0.4, to: 0.5); sleep(1); if more.exists && more.isHittable { more.tap(); sleep(1); let s = app.buttons["Smaller"].firstMatch; if s.exists { s.tap(); sleep(2) } } ; shot("A13-after-smaller-2") }
            }
        }
        // Edge swipe back from the reader, then open it again.
        edgeSwipeBack(); shotsOver("feel-edge-swipe", [0.3, 1.5]); state("feel-edge-swipe")
        if !app.buttons["Back"].firstMatch.exists { _ = openFromLatest("Can Artificial Minds Feel"); waitShown() }
        // C-10: the share sheet's header.
        let share = app.buttons["Share"].firstMatch
        if !(share.exists && share.isHittable) { dragExact(from: 0.4, to: 0.5); sleep(1) }
        if share.exists && share.isHittable { share.tap(); sleep(3); shot("C10-share-reader"); dismissShareSheet(); sleep(1) }
        // The five experiment links, each, and each experiment's "From the essay" line.
        let exps = ["The Mirror Search", "Human or Machine", "The Grammar Trap", "The Stitched Movie", "Where the Light Begins"]
        for (i, e) in exps.enumerated() {
            guard let f = bringLink(e) else { note("exp\(i)-link-missing", e); shot("exp\(i)-link-missing"); continue }
            shot("exp\(i)-link-before")
            let before = screenPNG()
            tapAt(f)
            shotsOver("exp\(i)-opened", [0.5, 1.5, 3])
            state("exp\(i)-opened")
            if screenPNG() == before { note("exp\(i)-dead", "nothing changed after tapping the link to \(e)") }
            // The "From the essay" line at the top of the experiment.
            sleep(2)
            var line: CGRect? = nil
            for key in ["Search me", "From the essay", "Can artificial minds feel"] {
                if let r = snaps([.link], under: web).first(where: { $0.label.localizedCaseInsensitiveContains(key) && $0.frame.minY > 60 && $0.frame.maxY < screenSize().height }) { line = r.frame; note("exp\(i)-from-label", "\(key) \(r.frame)"); break }
            }
            if let l = line {
                let b2 = screenPNG()
                tapAt(l)
                shotsOver("exp\(i)-from-essay", [0.5, 1.5, 3])
                state("exp\(i)-from-essay")
                if screenPNG() == b2 { note("exp\(i)-from-dead", "nothing changed after From the essay") }
            } else { note("exp\(i)-no-from-line", describe(onScreen([.link], under: web))) }
            // Back to the essay for the next link.
            closeExperiment()
            if app.buttons["Close"].firstMatch.exists && app.buttons["Close"].firstMatch.isHittable { closeExperiment() }
            shot("exp\(i)-back-in-essay")
            state("exp\(i)-back-in-essay")
            if !app.buttons["Back"].firstMatch.exists {
                note("exp\(i)-lost-essay", "not in the reader any more; reopening")
                _ = openFromLatest("Can Artificial Minds Feel"); waitShown()
            }
        }
        // The end of the essay and its links.
        endOf("2a")
        // Edge swipe back from the reader.
        edgeSwipeBack(); shotsOver("feel-edge-swipe", [0.3, 1.5]); state("feel-edge-swipe")
    }

    /// The end of a piece: what sits there, and a tap on each kind of link found on the last screens.
    func endOf(_ key: String) {
        if key == "7" {
            if openContents() { let rows = contentsRows(); note("7-contents", rows.joined(separator: "\n")); if let l = rows.last, tapContentsRow(l) { sleep(3) } else { pullDown(fromY: 0.35) } }
            let n = toEnd(70); shot("7-end"); note("7-end", "swipes \(n)")
            for s in 1...3 { dragExact(from: 0.25, to: 0.8); sleep(1); shot("7-end-minus-\(s)") }
            return
        }
        // Jump with Contents' last row when there is one.
        if openContents() {
            let rows = contentsRows()
            note("\(key)-contents", rows.joined(separator: "\n"))
            if let l = rows.last, tapContentsRow(l) { sleep(3); shot("\(key)-last-row") } else { pullDown(fromY: 0.35) }
        }
        let n = toEnd(70)
        shot("\(key)-end")
        rotate(.landscapeLeft); sleep(1); shot("\(key)-end-landscape"); rotate(.portrait); sleep(1)
        toEnd(4)
        var seen: [(label: String, frame: CGRect, screen: Int)] = []
        for s in 0..<4 {
            if s > 0 { dragExact(from: 0.25, to: 0.8); sleep(1); shot("\(key)-end-minus-\(s)") }
            for l in onScreen([.link], under: web) where l.frame.minY > 110 && l.frame.maxY < screenSize().height - 90 {
                if !seen.contains(where: { $0.label == l.label }) { seen.append((l.label, l.frame, s)) }
            }
        }
        note("\(key)-end-links", "swipes to end: \(n)\n" + seen.map { "[\($0.screen)] '\($0.label)' \(Int($0.frame.minY))" }.joined(separator: "\n"))
        // One of each kind: a piece, the main site, the email line, an outside source.
        var kinds: [String: String] = [:]
        for l in seen.reversed() {
            let k: String
            if l.label.localizedCaseInsensitiveContains("main site") { k = "home" }
            else if l.label.localizedCaseInsensitiveContains("email") { k = "email" }
            else if pieceWords.contains(where: { l.label.localizedCaseInsensitiveContains($0) }) { k = "piece" }
            else if l.label.hasPrefix("#") || l.label.count < 2 { k = "skip" }
            else { k = "other" }
            if k != "skip" && kinds[k] == nil { kinds[k] = l.label }
        }
        note("\(key)-end-kinds", kinds.map { "\($0.key): \($0.value)" }.sorted().joined(separator: "\n"))
        for k in ["piece", "other", "home", "email"] {
            guard let label = kinds[k] else { continue }
            toEnd(6)
            var fr: CGRect? = nil
            for s in 0..<4 {
                if let l = onScreen([.link], under: web).first(where: { $0.label == label && $0.frame.minY > 110 && $0.frame.maxY < screenSize().height - 90 }) { fr = l.frame; break }
                if s < 3 { dragExact(from: 0.25, to: 0.8); sleep(1) }
            }
            guard let f = fr else { note("\(key)-end-\(k)-gone", label); continue }
            let before = screenPNG()
            let title = barTitle
            tapAt(f)
            judgeTap("\(key)-end-\(k)", label: label, before: before, backToTitle: title)
            // Back to the piece.
            if app.buttons["Cancel"].firstMatch.exists && app.buttons["Cancel"].firstMatch.isHittable { app.buttons["Cancel"].firstMatch.tap(); sleep(1)
                let del = app.buttons["Delete Draft"].firstMatch; if del.exists { del.tap(); sleep(1) } }
            if barTitle != title && app.buttons["Back"].firstMatch.exists { readerBack(); shot("\(key)-end-\(k)-back"); state("\(key)-end-\(k)-back") }
            if !app.buttons["Back"].firstMatch.exists { note("\(key)-end-\(k)-left-reader", "the reader is gone after the tap"); return }
        }
    }

    // MARK: The end of every piece (half A or half B, by the pass name)

    func endsOf(_ keys: [String]) {
        launch()
        for (k, t) in pieces where keys.contains(k) {
            guard openFromLatest(t) else { note("\(k)-missing", t); continue }
            shotsOver("\(k)-open", [0.3, 1.2])
            waitShown(30); shot("\(k)-top"); note("\(k)-trace", trace)
            if k == "7" && false {
                // C-23, D-F08: a book's card.
                let card = snaps([.button, .link], under: web).first(where: { $0.label.localizedCaseInsensitiveContains("Exhalation") || $0.label.localizedCaseInsensitiveContains("Power and Progress") })
                if let c = card, let f = bringLink(c.label, types: [.button, .link]) {
                    tapAt(f); sleep(2); shot("7-book-card"); state("7-book-card")
                    edgeSwipeBack(); shot("7-book-card-edge-swipe"); state("7-book-card-edge-swipe")
                    let x = onScreen([.button], under: web).first(where: { $0.label.localizedCaseInsensitiveContains("close") })
                    if let x = x { note("7-card-close", "\(x.frame)"); tapAt(x.frame); sleep(1) }
                    shot("7-book-card-closed")
                } else { note("7-no-card", describe(snaps([.button], under: web).prefix(40).map { $0 })) }
            }
            endOf(k)
            readerBack(); sleep(1)
            if app.buttons["Back"].firstMatch.exists { readerBack() }
            shot("\(k)-closed")
        }
    }

    func testR03_EndsA() { endsOf(["2b", "3", "4", "5", "6a"]) }
    func testR03_EndsB() { endsOf(["6b", "7", "8", "9", "10"]) }
    func testR03_EndsC() { endsOf(["8", "9", "10"]) }

    // MARK: The five experiments, played to their end; their links; edge swipe and pull down; the background

    func play(_ key: String, max steps: Int) {
        let prefer = ["Begin", "Continue", "Advance →", "Skip", "Start the flicker", "Pause", "Swap with no blank", "Close the gaps", "Reveal", "Reveal anyway", "Put them back", "File it"]
        let skip: Set<String> = ["Menu", "Site menu", "Share this page", "All articles", "All 12 articles", "Close", "Copy link", "More options", "", "Keep it to myself", "Email", "WhatsApp", "LinkedIn", "X", "Bluesky"]
        var tapped: [String] = []
        var answered = Set<Int>()
        var tappedFrames: [CGRect] = []
        var lastScreen = Data()
        var still = 0
        for s in 0..<steps {
            let h = screenSize().height
            let field = web.textFields.firstMatch
            if !tapped.contains("typed") && field.exists && field.isHittable && field.frame.minY > 100 && field.frame.maxY < h - 30 {
                field.tap(); sleep(1); shot("\(key)-keyboard")
                field.typeText("Only these words."); tapped.append("typed"); sleep(1); shot("\(key)-typed")
                let kd = app.buttons["Done"].firstMatch
                if kd.exists && kd.isHittable { kd.tap() } else { app.typeText("\n") }
                sleep(1); shot("\(key)-keyboard-down")
                continue
            }
            let bs = snaps([.button], under: web).filter { $0.frame.minY > 100 && $0.frame.maxY < h - 20 && $0.frame.width > 4 && !skip.contains($0.label) && !$0.label.hasPrefix("http") }
            var pick: (label: String, frame: CGRect)? = nil
            let hm = bs.filter { $0.label == "Human" || $0.label == "Machine" }
            if !hm.isEmpty {
                // One answer per numbered row, by the row's number.
                let nums = snaps([.staticText], under: web).filter { Int($0.label.trimmingCharacters(in: .whitespaces)) != nil }
                for b in hm where b.label == "Human" {
                    let n = nums.first(where: { abs($0.frame.midY - b.frame.midY) < 18 }).flatMap { Int($0.label.trimmingCharacters(in: .whitespaces)) } ?? -1
                    if n > 0 && !answered.contains(n) {
                        let target = (n % 3 == 0) ? hm.first(where: { $0.label == "Machine" && abs($0.frame.midY - b.frame.midY) < 5 }) ?? b : b
                        pick = (target.label + " \(n)", target.frame); answered.insert(n); break
                    }
                }
            }
            if pick == nil {
                if let p = prefer.compactMap({ w in bs.first(where: { $0.label.hasPrefix(w) && (["Continue", "Advance →", "Skip"].contains(w) || !tappedFrames.contains($0.frame)) && !(w == "Begin" && tapped.contains("Begin")) && !(w == "File it" && !tapped.contains("typed")) }) }).first {
                    pick = p
                } else if let p = bs.first(where: { !tapped.contains($0.label) && $0.label != "Human" && $0.label != "Machine" && !prefer.contains($0.label) && $0.frame.height < 120 }) {
                    pick = p
                }
            }
            if let p = pick {
                tapAt(p.frame)
                tapped.append(p.label); tappedFrames.append(p.frame)
                if tappedFrames.count > 6 { tappedFrames.removeFirst() }
                usleep(1_500_000)
                shot("\(key)-step-\(s)-\(p.label.prefix(14).replacingOccurrences(of: " ", with: "_"))")
            } else {
                // Sliders: move each once.
                let sl = web.sliders.allElementsBoundByIndex.filter { $0.exists && $0.isHittable }
                if !sl.isEmpty && !tapped.contains("sliders-\(s / 6)") {
                    for (j, x) in sl.enumerated() { x.adjust(toNormalizedSliderPosition: j == 0 ? 0.35 : 0.7) }
                    tapped.append("sliders-\(s / 6)"); sleep(1); shot("\(key)-sliders-\(s)")
                }
                dragExact(from: 0.75, to: 0.4); usleep(1_000_000)
                let d = screenPNG()
                if diff(d, lastScreen) < 0.005 { still += 1; if still >= 2 { break } } else { still = 0 }
                lastScreen = d
                if s % 2 == 0 { shot("\(key)-scrolled-\(s)") }
            }
        }
        note("\(key)-played", "answered rows \(answered.sorted())\n" + tapped.joined(separator: " | "))
    }

    func openExperiment(_ title: String) -> Bool {
        tab("Experiments").tap(); sleep(2)
        for _ in 0..<3 { flickDown() }
        sleep(1)
        let b = button(containing: title)
        for _ in 0..<8 where !(b.exists && b.isHittable) { dragExact(from: 0.8, to: 0.45) }
        guard b.exists else { return false }
        b.tap()
        return true
    }

    func testR04_Experiments() {
        launch()
        let list: [(String, String, Int)] = [("mirror", "The Mirror Search", 40), ("human", "Human or Machine", 45), ("grammar", "The Grammar Trap", 25),
                                             ("stitched", "The Stitched Movie", 25), ("light", "Where the Light Begins", 25)]
        for (i, (k, t, steps)) in list.enumerated() {
            guard openExperiment(t) else { note("\(k)-missing", t); continue }
            shotsOver("\(k)-opening", [0.3, 1, 2.5, 6])
            note("\(k)-trace", trace)
            if let from = onScreen([.link], under: web).first(where: { $0.label.localizedCaseInsensitiveContains("Search me") }) {
                let before = screenPNG(); tapAt(from.frame)
                judgeTap("\(k)-from-essay-top", label: from.label, before: before, backToTitle: "")
                state("\(k)-from-essay-top")
                if app.buttons["Back"].firstMatch.exists && app.buttons["Back"].firstMatch.isHittable && !app.buttons["Close"].firstMatch.exists { readerBack(); _ = openExperiment(t); sleep(4) }
            } else { note("\(k)-no-from-line", describe(onScreen([.link], under: web))) }
            if k == "human" {
                // Background for more than 60 s in the middle, Home then another app.
                play(k + "-a", max: 8)
                XCUIDevice.shared.press(.home); sleep(2)
                XCUIApplication(bundleIdentifier: "com.apple.Preferences").activate(); sleep(63)
                app.activate(); shotsOver("\(k)-back-from-background", [0.3, 2, 5])
                state("\(k)-back-from-background")
            }
            play(k, max: steps)
            shot("\(k)-played")
            toEnd(30, v: 4000)
            shot("\(k)-end")
            note("\(k)-end-links", describe(onScreen([.link, .button], under: web)))
            if i == 1 { rotate(.landscapeLeft); shot("\(k)-end-landscape"); rotate(.portrait) }
            // Back to the essay from the end line, if any.
            if let back = onScreen([.link], under: web).first(where: { $0.label.localizedCaseInsensitiveContains("Back to the essay") }) {
                let before = screenPNG(); tapAt(back.frame)
                judgeTap("\(k)-back-to-essay", label: back.label, before: before, backToTitle: "")
                if app.buttons["Back"].firstMatch.exists && !app.buttons["Close"].firstMatch.exists { readerBack() }
            }
            closeExperiment()
            // Another experiment's link at the end, then the "From the essay" line, then edge swipe and pull down.
            if i == 2 {
                guard openExperiment(t) else { continue }
                sleep(4)
                toEnd(30, v: 4000)
                if let other = onScreen([.link], under: web).first(where: { $0.label.contains("Stitched Movie") || $0.label.contains("Mirror Search") }) {
                    let before = screenPNG(); tapAt(other.frame)
                    judgeTap("\(k)-other-experiment", label: other.label, before: before, backToTitle: "")
                }
                for _ in 0..<8 { flickDown() }
                sleep(1)
                if let from = onScreen([.link], under: web).first(where: { $0.label.localizedCaseInsensitiveContains("Search me") }) {
                    let before = screenPNG(); tapAt(from.frame)
                    judgeTap("\(k)-from-essay", label: from.label, before: before, backToTitle: "")
                    if app.buttons["Back"].firstMatch.exists { readerBack() }
                }
                closeExperiment()
                guard openExperiment("The Stitched Movie") else { continue }
                sleep(4)
                edgeSwipeBack(); shotsOver("exp-edge-swipe", [0.3, 1.5]); state("exp-edge-swipe")
                pullDown(fromY: 0.08); shotsOver("exp-pull-down", [0.3, 1.5]); state("exp-pull-down")
                closeExperiment()
            }
        }
        // C-10: an experiment's share sheet.
        if openExperiment("The Grammar Trap") {
            sleep(4)
            let s = app.buttons["Share"].firstMatch
            if s.exists && s.isHittable { s.tap(); sleep(3); shot("C10-share-experiment"); dismissShareSheet() }
            closeExperiment()
        }
    }

    // MARK: Viewer: A15 to A18, C-10, C-11, A16, zoom, swipes, edge swipe, pull down

    func openToday() -> Bool {
        tab("Gallery").tap(); sleep(2)
        for _ in 0..<4 { flickDown() }
        sleep(1)
        let t = app.buttons["gallery-today"].firstMatch
        guard t.waitForExistence(timeout: 6) else { return false }
        t.tap(); sleep(3)
        return true
    }

    func save(_ name: String) {
        let more = app.buttons["More"].firstMatch
        guard more.waitForExistence(timeout: 4) else { note(name + "-no-more", ""); return }
        more.tap(); sleep(1)
        let s = app.buttons["Save to Photos"].firstMatch
        guard s.waitForExistence(timeout: 3) else { note(name + "-no-save", ""); return }
        s.tap()
        shotsOver(name, [0.5, 1.5])
    }

    func springTap(_ labels: [String]) -> String? {
        for _ in 0..<12 {
            for l in labels where springboard.buttons[l].firstMatch.exists { springboard.buttons[l].firstMatch.tap(); return l }
            usleep(500_000)
        }
        return nil
    }

    func viewerStatus() -> String {
        let s = app.staticTexts["viewer-status"].firstMatch
        return s.exists ? "status '\(s.label)'" : "no status"
    }

    func testR05_Viewer() {
        launch()
        guard openToday() else { note("no-today", ""); return }
        shot("viewer"); tree("viewer")
        // A15: the note.
        let info = app.buttons["About this picture"].firstMatch
        if info.exists { info.tap(); sleep(1); shot("A15-info-open"); rotate(.landscapeLeft); sleep(1); shot("A15-info-landscape"); rotate(.portrait); sleep(1); info.tap(); sleep(1) }
        rotate(.landscapeLeft); sleep(1); shot("A18-landscape"); rotate(.portrait); sleep(1)
        // Copy link (A16).
        let more = app.buttons["More"].firstMatch
        if more.exists { more.tap(); sleep(1); shot("more-menu")
            let c = app.buttons["Copy link"].firstMatch
            if c.exists { c.tap(); shotsOver("A16-copied", [0.3, 1, 2.5]); note("A16-copy-status", viewerStatus()) } }
        // C-10: the share sheet.
        if more.exists { more.tap(); sleep(1); let s = app.buttons["Share"].firstMatch
            if s.exists { let t0 = Date(); s.tap()
                let sheet = app.otherElements["ActivityListView"].firstMatch
                let ok = sheet.waitForExistence(timeout: 12)
                note("C10-share-picture-time", "sheet shown: \(ok) after \(Date().timeIntervalSince(t0)) s")
                sleep(1); shot("C10-share-picture"); dismissShareSheet(); sleep(2) } }
        // C-11: first save, allowed.
        save("C11-save-1")
        note("C11-save-1-alert", springboard.alerts.firstMatch.exists ? springboard.alerts.firstMatch.debugDescription.prefix(1500).description : "no system alert")
        let a1 = springTap(["Allow Full Access", "Allow Access to All Photos", "Allow", "OK"])
        shotsOver("C11-save-1-after", [0.5, 1.5, 3])
        note("C11-save-1-result", "tapped \(a1 ?? "nothing"); \(viewerStatus()); app alert: \(app.alerts.firstMatch.exists ? app.alerts.firstMatch.label : "none")")
        // Second save of the same picture.
        sleep(2)
        save("C11-save-2")
        shot("C11-save-2-asks")
        note("C11-save-2-result", "\(viewerStatus()); app alert: \(app.alerts.firstMatch.exists ? app.alerts.firstMatch.debugDescription.prefix(1200).description : "none")")
        if app.alerts.firstMatch.exists {
            let bs = app.alerts.firstMatch.buttons.allElementsBoundByIndex.map { $0.label }
            note("C11-save-2-buttons", bs.joined(separator: ", "))
            let again = app.alerts.firstMatch.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'save'")).firstMatch
            if again.exists { again.tap(); shotsOver("C11-save-2-again", [0.5, 2]) } else { app.alerts.firstMatch.buttons.firstMatch.tap() }
        }
        // Zoom: double tap and pinch.
        let centre = pt(0.5, 0.42)
        centre.doubleTap(); sleep(1); shot("zoom-double-tap")
        centre.doubleTap(); sleep(1); shot("zoom-double-tap-again")
        let pic = app.images.firstMatch
        if pic.exists { pic.pinch(withScale: 2.5, velocity: 2); sleep(1); shot("zoom-pinch-in"); pic.pinch(withScale: 0.4, velocity: -2); sleep(1); shot("zoom-pinch-out") }
        // Swipes, edge swipe, arrows.
        app.swipeLeft(); sleep(2); shot("swiped-left")
        edgeSwipeBack(); sleep(1); shot("edge-swipe"); state("edge-swipe")
        // A17: pull down closes?
        pullDown(fromY: 0.35); shotsOver("A17-pull-down", [0.3, 1.5]); state("A17-pull-down")
        let vc = app.buttons["viewer-close"].firstMatch
        if vc.exists && vc.isHittable { vc.tap(); sleep(2) }
        // Permission denied: reset (the app restarts), save, Don't Allow.
        app.resetAuthorizationStatus(for: .photos)
        launch()
        guard openToday() else { return }
        save("C11-deny")
        let d = springTap(["Don’t Allow", "Don't Allow"])
        shotsOver("C11-denied", [0.5, 1.5, 3])
        note("C11-denied-result", "tapped \(d ?? "nothing"); \(viewerStatus()); app alert: \(app.alerts.firstMatch.exists ? app.alerts.firstMatch.debugDescription.prefix(1200).description : "none")")
        if app.alerts.firstMatch.exists {
            let bs = app.alerts.firstMatch.buttons.allElementsBoundByIndex.map { $0.label }
            note("C11-denied-buttons", bs.joined(separator: ", "))
            let st = app.alerts.firstMatch.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'settings'")).firstMatch
            if st.exists { st.tap(); sleep(4); shot("C11-denied-open-settings"); app.activate(); sleep(2); shot("C11-denied-back") }
            else { app.alerts.firstMatch.buttons.firstMatch.tap() }
        }
        save("C11-denied-again")
        shotsOver("C11-denied-again-after", [1, 3])
        note("C11-denied-again", "\(viewerStatus()); app alert: \(app.alerts.firstMatch.exists ? app.alerts.firstMatch.label : "none")")
        if app.alerts.firstMatch.exists { app.alerts.firstMatch.buttons.firstMatch.tap(); sleep(1) }
        // Allowed later.
        app.resetAuthorizationStatus(for: .photos)
        launch()
        guard openToday() else { return }
        save("C11-later")
        let a2 = springTap(["Allow Full Access", "Allow Access to All Photos", "Allow", "OK"])
        shotsOver("C11-later-after", [0.5, 1.5, 3])
        note("C11-later-result", "tapped \(a2 ?? "nothing"); \(viewerStatus())")
        sleep(3)
        save("C11-later-second")
        shotsOver("C11-later-second-after", [1, 3])
        note("C11-later-second", "\(viewerStatus()); app alert: \(app.alerts.firstMatch.exists ? app.alerts.firstMatch.debugDescription.prefix(1200).description : "none")")
        if app.alerts.firstMatch.exists {
            let again = app.alerts.firstMatch.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'save'")).firstMatch
            if again.exists { again.tap(); shotsOver("C11-later-second-again", [0.5, 2]); note("C11-later-second-again", viewerStatus()) } else { app.alerts.firstMatch.buttons.firstMatch.tap() }
        }
        // The last picture of the grid (A08) and the viewer at its end.
        app.buttons["viewer-close"].firstMatch.tap(); sleep(2)
        toEnd(40); shot("A08-grid-end")
        rotate(.landscapeLeft); sleep(1); shot("grid-end-landscape"); rotate(.portrait); sleep(1)
        let h = screenSize().height
        let tiles = snaps([.button]).filter { $0.frame.minY > 90 && $0.frame.maxY < h - 85 && $0.frame.width > 40 && !["Settings", "Search", "Home", "Latest", "Gallery", "Experiments"].contains($0.label) }
        note("grid-end-tiles", describe(tiles))
        if let last = tiles.max(by: { ($0.frame.minY, $0.frame.minX) < ($1.frame.minY, $1.frame.minX) }) {
            tapAt(last.frame); sleep(3); shot("last-picture"); app.swipeLeft(); sleep(2); shot("last-swiped-past")
            app.buttons["viewer-close"].firstMatch.tap(); sleep(2)
        }
        // A09: the tab again.
        tab("Gallery").tap(); sleep(2); shot("A09-tab-again")
        // Rapid open and close of the viewer.
        if let t = Optional(app.buttons["gallery-today"].firstMatch), t.exists {
            t.tap(); usleep(400_000); app.buttons["viewer-close"].firstMatch.tap(); shotsOver("viewer-open-close-fast", [0.3, 1.5])
        }
    }

    // MARK: Search: A21, A23, C-16, C-20, D-F03, three landings, zero results

    func searchField() -> XCUIElement { app.textFields["search-field"].firstMatch }

    func testR06_Search() {
        launch()
        openSheet("Search")
        let field = searchField()
        guard field.waitForExistence(timeout: 6) else { note("no-field", ""); return }
        field.tap(); sleep(1); shot("search-keyboard")
        for (i, ch) in "finch".enumerated() { field.typeText(String(ch)); usleep(600_000); shot("letter-\(i)") }
        sleep(1); shot("finch-results")
        note("finch-rows", app.buttons.matching(identifier: "search-row").allElementsBoundByIndex.prefix(12).map { $0.label }.joined(separator: "\n"))
        dragExact(from: 0.75, to: 0.45); sleep(1); shot("A21-scrolled")
        rotate(.landscapeLeft); sleep(1); shot("A23-landscape"); rotate(.portrait); sleep(1)
        // Three landings in different pieces: Finch (6a), the law essay (2b), the toddler essay (3).
        let queries = [("finch", "Finch"), ("personhood", "Law"), ("toddler", "Toddler")]
        for (qi, (q, _)) in queries.enumerated() {
            if qi > 0 {
                let c = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'clear'")).firstMatch
                if c.exists && c.isHittable { c.tap(); sleep(1) } else { field.tap(); field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 20)) }
                field.tap(); field.typeText(q); sleep(2)
                shot("C16-\(q)-results")
            }
            let rows = app.buttons.matching(identifier: "search-row")
            let n = rows.count
            let r = rows.element(boundBy: min(qi == 0 ? 3 : 1, max(0, n - 1)))
            guard r.exists else { note("\(q)-no-row", ""); continue }
            note("\(q)-row", r.label)
            r.tap()
            shotsOver("\(q)-landing", [0.5, 2])
            waitShown(25); sleep(2); shot("\(q)-landed"); note("\(q)-landed-trace", trace)
            readerBack()
            shotsOver("\(q)-after-back", [0.5, 2]); state("C20-\(q)-after-back")
            note("C20-\(q)-field", field.exists ? "field value '\(String(describing: field.value))'" : "no search field")
            if !field.exists { openSheet("Search") }
        }
        // Zero results.
        let c = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'clear'")).firstMatch
        if c.exists && c.isHittable { c.tap(); sleep(1) }
        field.tap(); field.typeText("zqxjvw"); sleep(2); shot("zero-results")
        let done = app.buttons["Done"].firstMatch
        if done.exists { done.tap(); sleep(1) }
        // Quick open and close.
        app.buttons["Search"].firstMatch.tap(); usleep(300_000)
        if done.exists { done.tap() }
        shotsOver("search-open-close-fast", [0.3, 1.5])
    }

    // MARK: Settings: A19, A20, A22, C-14, C-15

    func testR07_Settings() {
        launch()
        // C-15: read a little first.
        if openFromLatest("A Likely Story") { waitShown(25); readerBack() }
        openSheet("Settings")
        shot("settings"); tree("settings")
        rotate(.landscapeLeft); sleep(1); shot("settings-landscape"); rotate(.portrait); sleep(1)
        for l in ["Larger", "Larger", "Smaller", "Smaller"] { let b = app.buttons[l].firstMatch; if b.exists { b.tap(); usleep(700_000); shot("text-\(l)") } }
        // Keep for offline.
        let keep = app.buttons["Keep"].firstMatch
        if keep.exists {
            keep.tap()
            shotsOver("A20-keep", [0.3, 1, 3, 6, 10, 20, 35])
            tree("A20-keep-after")
            let rm = app.buttons["Remove"].firstMatch
            if rm.exists { rm.tap(); shotsOver("keep-removed", [0.3, 2]) }
        }
        dragExact(from: 0.8, to: 0.4); sleep(1); shot("settings-scrolled")
        for row in ["About Artificial Minds", "Privacy policy"] {
            let b = button(containing: row)
            if b.exists && b.isHittable {
                b.tap(); sleep(3); shot("A19-\(row.prefix(5))")
                toEnd(25); shot("A19-\(row.prefix(5))-end")
                note("A19-\(row.prefix(5))-links", describe(onScreen([.link], under: web)))
                let back = app.buttons["Back"].firstMatch
                if back.exists && back.isHittable { back.tap() } else { let nb = app.navigationBars.buttons.firstMatch; if nb.exists { nb.tap() } }
                shotsOver("A19-\(row.prefix(5))-back", [0.5, 2]); state("A19-\(row.prefix(5))-back")
                if !app.buttons["Done"].firstMatch.exists { openSheet("Settings") }
            }
        }
        let msg = button(containing: "Send a message")
        if msg.exists && msg.isHittable { msg.tap(); sleep(3); shot("send-message"); state("send-message")
            if safari.state == .runningForeground { app.activate(); sleep(2) } else { let nb = app.navigationBars.buttons.firstMatch; if nb.exists && nb.label != "Done" { nb.tap(); sleep(1) } } }
        // Edge swipe back from About.
        let about = button(containing: "About Artificial Minds")
        if about.exists && about.isHittable { about.tap(); sleep(3); edgeSwipeBack(); shotsOver("about-edge-swipe", [0.3, 1.5]); state("about-edge-swipe") }
        let done = app.buttons["Done"].firstMatch
        if done.exists { done.tap(); sleep(1) }
        openSheet("Settings")
        pullDown(fromY: 0.1); shot("settings-pulled-down")
    }

    // MARK: The background, the web process, the place on return (C-21, C-22)

    func testR08_Background() {
        launch()
        guard openFromLatest("Can Artificial Minds Feel") else { return }
        waitShown(); for _ in 0..<3 { dragExact(from: 0.8, to: 0.3) }
        sleep(1); shot("reader-before-background")
        XCUIDevice.shared.press(.home); sleep(2)
        XCUIApplication(bundleIdentifier: "com.apple.Preferences").activate(); sleep(3); shot("other-app")
        sleep(62)
        app.activate(); shotsOver("reader-after-background", [0.3, 1.5, 4]); state("reader-after-background")
        readerBack()
        app.terminate()
        // The web content process killed under the reader (test switch).
        app.launchArguments += ["-uiTestingKillWebOnce"]
        launch()
        if openFromLatest("A Likely Story") {
            shotsOver("killweb-reader", [1, 3, 6, 10]); state("killweb-reader")
            readerBack(); shot("killweb-back")
        }
        if openExperiment("The Grammar Trap") { shotsOver("killweb-experiment", [1, 4, 8]); state("killweb-experiment"); closeExperiment() }
    }

    /// C-21, C-22 need the place-keeping that -uiTesting turns off: -uiTestingRestore turns it back on.
    func testR09_Relaunch() {
        app.launchArguments += ["-uiTestingRestore"]
        launch()
        tab("Gallery").tap(); sleep(2); dragExact(from: 0.8, to: 0.3); dragExact(from: 0.8, to: 0.3); sleep(1); shot("C21-gallery-before")
        XCUIDevice.shared.press(.home); sleep(3)
        app.terminate(); sleep(1)
        app.launch(); sleep(5); shot("C21-after-relaunch")
        // C-22: in the reader, ended without going to the background first.
        if openFromLatest("A Likely Story") {
            waitShown(25); for _ in 0..<3 { dragExact(from: 0.8, to: 0.3) }
            sleep(3); shot("C22-reading")
            app.terminate(); sleep(1)
            app.launch(); sleep(6); shot("C22-after-relaunch")
            tab("Home").tap(); sleep(2); shot("C22-home")
            note("C22-continue", button(containing: "Continue reading").exists ? button(containing: "Continue reading").label : "no Continue reading")
        }
    }

    // MARK: Network states (C-02, C-06, C-07, C-08, C-09)

    func testR10_Network() {
        app.launchArguments += ["-uiTestingNetSlow"]
        launch()
        if openFromLatest("How Attention Works") { shotsOver("C09-slow-reader", [1, 3, 8, 15]); readerBack() }
        if openExperiment("The Grammar Trap") { shotsOver("C02-slow-experiment", [1, 3, 8, 15]); closeExperiment() }
        app.terminate()
        app.launchArguments = app.launchArguments.filter { $0 != "-uiTestingNetSlow" } + ["-uiTestingNetFail"]
        launch()
        if openExperiment("The Mirror Search") { shotsOver("C02-failed-experiment", [2, 8, 15]); closeExperiment() }
        app.terminate()
        app.launchArguments = app.launchArguments.filter { $0 != "-uiTestingNetFail" } + ["-uiTestingOffline", "-uiTestingFreshFolder"]
        launch()
        sleep(2); shot("C08-offline-home")
        tab("Latest").tap(); sleep(2); shot("C08-offline-latest")
        let rows = snaps([.button]).filter { $0.frame.minY > 150 && $0.frame.width > 200 }
        if rows.count > 3 { tapAt(rows[3].frame); shotsOver("C07-offline-tap", [0.5, 2, 5]); state("C07-offline-tap"); if app.buttons["Back"].firstMatch.exists { readerBack() } }
        if openExperiment("Human or Machine") { shotsOver("C02-offline-experiment", [2, 8]); closeExperiment() }
        tab("Gallery").tap(); sleep(2); dragExact(from: 0.8, to: 0.4); sleep(1)
        let h = screenSize().height
        if let t = snaps([.button]).first(where: { $0.frame.minY > 150 && $0.frame.maxY < h - 90 && $0.frame.width > 40 && $0.frame.width < 200 }) {
            tapAt(t.frame); shotsOver("C06-offline-viewer", [1, 4, 8]); app.swipeLeft(); sleep(3); shot("C06-offline-viewer-next")
        }
    }

    // MARK: The app as the owner sees it: no test switch at all, animations running

    func testR11_Plain() {
        app.launchArguments = []
        if let s = sizeArg { app.launchArguments += ["-UIPreferredContentSizeCategoryName", s] }
        app.launch()
        shotsOver("plain-launch", [0.3, 1, 2, 4, 8])
        _ = tab("Home").waitForExistence(timeout: 30)
        for i in 0..<4 { shot("plain-home-\(i)"); usleep(700_000) }
        let close = app.buttons["intro-close"].firstMatch
        if close.exists { close.tap(); sleep(2) }
        for n in [2, 6] {
            let b = band(n)
            for _ in 0..<6 where !(b.exists && b.isHittable) { dragExact(from: 0.8, to: 0.5) }
            if b.exists { b.tap(); shotsOver("plain-card\(n)", [0.2, 0.6, 1.2, 3]) }
        }
        // Rapid taps with the motions running.
        for _ in 0..<5 { flickDown() }
        sleep(2)
        let h = screenSize().height
        var fr: [CGRect] = []
        for n in 1...10 { let b = band(n); if b.exists { let f = b.frame; if f.minY > 60 && f.maxY < h - 60 { fr.append(f) } } }
        for f in fr.prefix(3) { tapAt(f) }
        shotsOver("plain-rapid", [0.3, 1, 2.5, 5])
        // C-19: the attention essay, opened from Latest.
        tab("Latest").tap(); sleep(2)
        let row = button(containing: "How Attention Works")
        for _ in 0..<8 where !(row.exists && row.isHittable) { dragExact(from: 0.8, to: 0.45) }
        if row.exists { row.tap(); shotsOver("C19-attention", [0.3, 1, 2, 3, 5, 8, 12]) }
        dragExact(from: 0.8, to: 0.3); sleep(1); shot("plain-reader-scrolled")
        let back = app.buttons["Back"].firstMatch
        if back.exists && back.isHittable { back.tap() } else { dragExact(from: 0.4, to: 0.5); if back.exists { back.tap() } }
        sleep(2)
        if openExperiment("The Stitched Movie") { shotsOver("plain-experiment", [0.5, 2, 5]); closeExperiment() }
        if openToday() { shot("plain-viewer"); app.buttons["viewer-close"].firstMatch.tap(); sleep(1) }
        openSheet("Search")
        let f = searchField(); if f.exists { f.tap(); f.typeText("mirror"); sleep(2); shot("plain-search") ; let d = app.buttons["Done"].firstMatch; if d.exists { d.tap() } }
        sleep(1)
        // C-21 as a user: leave from Gallery scrolled, end the app, open it.
        tab("Gallery").tap(); sleep(2); dragExact(from: 0.8, to: 0.3); sleep(1); shot("plain-gallery-before")
        XCUIDevice.shared.press(.home); sleep(3); app.terminate(); sleep(1)
        app.launch(); shotsOver("plain-relaunch", [1, 4, 8])
    }

    // MARK: Text sizes and accessibility settings: every screen (the quick journey with a few more stops)

    func testR12_Sizes() { sizesBody("") }

    func sizesBody(_ tag: String) {
        launch()
        sleep(3)
        shot(tag + "home"); rotate(.landscapeLeft); shot(tag + "home-landscape"); rotate(.portrait)
        dragExact(from: 0.8, to: 0.3); sleep(1); shot(tag + "home-scrolled")
        let b6 = band(6)
        for _ in 0..<8 where !(b6.exists && b6.isHittable) { dragExact(from: 0.8, to: 0.45) }
        if b6.exists { b6.tap(); sleep(2); shot(tag + "home-card6") }
        tab("Latest").tap(); sleep(2); shot(tag + "latest"); dragExact(from: 0.8, to: 0.3); sleep(1); shot(tag + "latest-scrolled")
        tab("Gallery").tap(); sleep(2); shot(tag + "gallery"); dragExact(from: 0.8, to: 0.3); sleep(1); shot(tag + "gallery-scrolled")
        tab("Experiments").tap(); sleep(2); shot(tag + "experiments"); dragExact(from: 0.8, to: 0.3); sleep(1); shot(tag + "experiments-scrolled")
        if openExperiment("Human or Machine") { sleep(5); shot(tag + "experiment"); dragExact(from: 0.8, to: 0.3); sleep(1); shot(tag + "experiment-scrolled"); closeExperiment() }
        if openToday() {
            shot(tag + "viewer"); rotate(.landscapeLeft); shot(tag + "viewer-landscape"); rotate(.portrait)
            let info = app.buttons["About this picture"].firstMatch
            if info.exists { info.tap(); sleep(1); shot(tag + "viewer-info"); info.tap(); sleep(1) }
            app.buttons["viewer-close"].firstMatch.tap(); sleep(2)
        }
        openSheet("Search")
        let f = searchField()
        if f.exists { f.tap(); f.typeText("mind"); sleep(2); shot(tag + "search-results")
            rotate(.landscapeLeft); shot(tag + "search-landscape"); rotate(.portrait)
            f.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 4) + "zqxjvw"); sleep(2); shot(tag + "search-zero")
            let d = app.buttons["Done"].firstMatch; if d.exists { d.tap(); sleep(1) } }
        openSheet("Settings"); shot(tag + "settings"); dragExact(from: 0.8, to: 0.3); sleep(1); shot(tag + "settings-scrolled")
        rotate(.landscapeLeft); shot(tag + "settings-landscape"); rotate(.portrait)
        let d = app.buttons["Done"].firstMatch; if d.exists { d.tap(); sleep(1) }
        if openFromLatest("Can Artificial Minds Feel") {
            shotsOver(tag + "reader-cover", [0.3, 1]); waitShown(30); shot(tag + "reader")
            dragExact(from: 0.8, to: 0.3); sleep(1); shot(tag + "reader-scrolled")
            rotate(.landscapeLeft); shot(tag + "reader-landscape"); rotate(.portrait)
            if openContents() { shot(tag + "reader-contents"); pullDown(fromY: 0.35) }
            readerBack()
        }
        if openFromLatest("Who Killed Aldous Finch") { waitShown(30); shot(tag + "finch-top"); readerBack() }
    }

    func sized(_ cats: [(String, String)]) {
        let base = app.launchArguments
        for (tag, cat) in cats {
            app.terminate()
            app.launchArguments = base + ["-UIPreferredContentSizeCategoryName", cat]
            sizesBody(tag + "-")
        }
    }

    func testR13a_SizesSmall() { sized([("xs", "UICTContentSizeCategoryXS"), ("xxxl", "UICTContentSizeCategoryXXXL")]) }
    func testR13b_SizesLarge() { sized([("ax3", "UICTContentSizeCategoryAccessibilityXL"), ("ax5", "UICTContentSizeCategoryAccessibilityXXXL")]) }

    /// D-F01, D-F04: the tops of the pieces, opened fresh (first test of its pass, so no reading place yet).
    func testR00_Tops() {
        launch()
        for (k, t) in pieces where ["6a", "3", "4", "5", "6b", "2b"].contains(k) {
            guard openFromLatest(t) else { note("\(k)-missing", t); continue }
            shotsOver("\(k)-top", [0.4, 1.5, 3]); waitShown(30); sleep(1); shot("\(k)-top-shown")
            if k == "6a" { rotate(.landscapeLeft); shot("6a-top-landscape"); rotate(.portrait); sleep(1) }
            readerBack()
        }
    }

    func testR14_Rest() {
        launch()
        // Where the Light Begins, played.
        if openExperiment("Where the Light Begins") {
            shotsOver("light-opening", [0.5, 3])
            play("light", max: 25); toEnd(20, v: 4000); shot("light-end")
            note("light-end-links", describe(onScreen([.link, .button], under: web)))
            closeExperiment()
        }
        // C-06: offline viewer is in testR10; here the Canon's book card (C-23, D-F08).
        if openFromLatest("The AI-Future Canon") {
            waitShown(30)
            for _ in 0..<3 { dragExact(from: 0.8, to: 0.25) }
            sleep(2); shot("canon-shelf")
            let h = screenSize().height
            let bs = snaps([.button], under: web).filter { $0.frame.minY > 130 && $0.frame.maxY < h - 100 && $0.frame.width > 60 }
            note("canon-buttons", describe(bs))
            if let b = bs.first {
                tapAt(b.frame); shotsOver("canon-card", [0.5, 2]); state("canon-card")
                edgeSwipeBack(); shotsOver("canon-card-edge-swipe", [0.5, 2]); state("canon-card-edge-swipe")
                if let x = onScreen([.button], under: web).first(where: { $0.label.localizedCaseInsensitiveContains("close") }) { note("canon-card-close", "\(x.frame)"); tapAt(x.frame); sleep(1); shot("canon-card-closed") }
            }
            readerBack()
        }
        endsOf(["5", "6a"])
    }

    func testR15_OfflineViewer() {
        app.launchArguments += ["-uiTestingOffline"]
        launch()
        tab("Gallery").tap(); sleep(3)
        for _ in 0..<2 { dragExact(from: 0.8, to: 0.4) }
        sleep(2); shot("C06-grid")
        let h = screenSize().height
        let tiles = snaps([.button]).filter { $0.frame.minY > 130 && $0.frame.maxY < h - 100 && $0.frame.width > 80 && !["Settings", "Search"].contains($0.label) }
        note("C06-tiles", describe(tiles))
        if let t = tiles.first { tapAt(t.frame); shotsOver("C06-offline-viewer", [1, 4, 8]); app.swipeLeft(); sleep(3); shot("C06-offline-next") }
    }
}
