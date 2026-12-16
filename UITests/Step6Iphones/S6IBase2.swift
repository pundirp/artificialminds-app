import XCTest
import UIKit
import ObjectiveC

/// Step 6 tester iphones (copied from blind/a): gestures by coordinates, no wait for idle.
/// XCUITest's wait for the app to go idle is switched off here (it costs 10 to 20 s per gesture on a long web page,
/// makes taps within one second impossible and hangs where an animation never ends); every step waits explicitly.
class S6IBase2: S6IBase {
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
        S6IBase2.noQuiescence()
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
            // A row taller than the space between the bars (large text): tap the part that shows.
            if b.exists && b.frame.height > h - 200 {
                let top = Swift.max(b.frame.minY, 100), low = Swift.min(b.frame.maxY, h - 90)
                if low - top >= 60 {
                    app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: b.frame.midX, dy: (top + low) / 2)).tap()
                    sleep(1)
                    return true
                }
            }
            dragExact(from: 0.75, to: i < max / 2 ? 0.4 : 0.45)
            usleep(500_000)
        }
        print("S6I settleTap failed for '\(text)': exists \(b.exists) frame \(b.exists ? "\(b.frame)" : "-")")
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
        let big = (ProcessInfo.processInfo.environment["S6_SIZE"] ?? "").contains("Accessibility")
        return settleTap(title, max: big ? 60 : 16)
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
        let rec = unsafeBitCast(recCls.instanceMethod(for: selInitRec), to: InitRec.self)(recAlloc, selInitRec, "s6i-rapid" as NSString, 1).takeRetainedValue()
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
            _ = app.buttons[name].firstMatch.waitForExistence(timeout: 4)
            // Several tabs keep their own bar: take the one on the screen.
            if let b = app.buttons.matching(NSPredicate(format: "identifier == %@ OR label == %@", name, name)).allElementsBoundByIndex.first(where: { $0.isHittable }) { b.tap() }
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
