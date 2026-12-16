import XCTest
import UIKit
import Vision
import ImageIO

/// Step 6 tester ipads (iPad mini, iPad Pro 13-inch): shared helpers. Adapted from step4/test-ipads and the firstrun
/// smoke harness. Screenshots go straight to the host folder named by TEST_RUNNER_S6_OUT as <seq>__<test>__<label>.png
/// (the workflow scales and pushes them to step6/shots-ipads); every step prints a line "S6I t=<s> <test> <text>".
/// The host folder TEST_RUNNER_S6_CTL is a small channel to the workflow: the test writes a request file there and the
/// host answers with "<name>.done" (a real network cut with pf, a screen recording with simctl).
class S6IBase: XCTestCase {
    var app: XCUIApplication!
    static var counter = 0
    var started = Date()
    var testTag = "t"

    let xs = "UICTContentSizeCategoryXS"
    let xxxl = "UICTContentSizeCategoryXXXL"
    let ax3 = "UICTContentSizeCategoryAccessibilityXL"
    let ax5 = "UICTContentSizeCategoryAccessibilityXXXL"

    var env: [String: String] { ProcessInfo.processInfo.environment }
    var dev: String { env["S6_DEV"].flatMap { $0.isEmpty ? nil : $0 } ?? "ipad" }
    var isPro: Bool { dev.contains("pro") }
    var outDir: URL? {
        guard let o = env["S6_OUT"], !o.isEmpty else { return nil }
        let u = URL(fileURLWithPath: o)
        try? FileManager.default.createDirectory(at: u, withIntermediateDirectories: true)
        return u
    }
    var ctlDir: URL? {
        guard let o = env["S6_CTL"], !o.isEmpty else { return nil }
        let u = URL(fileURLWithPath: o)
        try? FileManager.default.createDirectory(at: u, withIntermediateDirectories: true)
        return u
    }
    var repoDir: String { env["S6_REPO"] ?? "" }
    var springboard: XCUIApplication { XCUIApplication(bundleIdentifier: "com.apple.springboard") }

    override func setUp() {
        continueAfterFailure = true
        started = Date()
        let n = name.components(separatedBy: " ").last ?? name
        testTag = n.replacingOccurrences(of: "]", with: "")
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication()
        say("begin dev=\(dev)")
    }

    override func tearDown() {
        say("end")
        XCUIDevice.shared.orientation = .portrait
        super.tearDown()
    }

    // MARK: log and pictures

    func say(_ text: String) {
        let t = String(format: "%.2f", Date().timeIntervalSince(started))
        for (i, line) in text.split(separator: "\n", omittingEmptySubsequences: false).enumerated() {
            if i > 300 { print("S6I t=\(t) \(testTag) (cut)"); break }
            print("S6I t=\(t) \(testTag) " + String(line.prefix(700)))
        }
    }

    /// A wall-clock marker, to line a step up with the host's screen recording.
    func mark(_ name: String) {
        say(String(format: "mark %@ wall=%.3f", name, Date().timeIntervalSince1970))
    }

    @discardableResult
    func shot(_ label: String, stats: Bool = false) -> UIImage {
        let s = XCUIScreen.main.screenshot()
        S6IBase.counter += 1
        let clean = label.replacingOccurrences(of: " ", with: "-").replacingOccurrences(of: "/", with: "-")
        let file = String(format: "%04d", S6IBase.counter) + "__" + testTag + "__" + clean
        let st = stats ? " " + lumaStats(s.image) : ""
        say("shot \(file)\(st)")
        if let d = outDir { try? s.pngRepresentation.write(to: d.appendingPathComponent(file + ".png")) }
        return s.image
    }

    /// A screenshot and Vision's reading of it (each line of text with its place in points).
    func look(_ label: String) {
        let img = shot(label)
        say("ocr \(label)\n" + ocrLines(img).joined(separator: "\n"))
    }

    /// Rapid screenshots for `seconds`: every frame's luma stats in the log; frames saved at the given times, and any
    /// frame that is mostly dark or mostly blank white is saved too (capped).
    func burst(_ tag: String, seconds: Double, saveAt: [Double], keepOdd: Int = 6) -> [String] {
        var out: [String] = []
        let t0 = Date()
        var pending = saveAt.sorted()
        var odd = 0
        while Date().timeIntervalSince(t0) < seconds {
            let s = XCUIScreen.main.screenshot()
            let t = Date().timeIntervalSince(t0)
            let st = lumaStats(s.image)
            out.append(String(format: "%.2f ", t) + st)
            var save = false
            if let p = pending.first, t >= p { save = true; while let q = pending.first, t >= q { pending.removeFirst() } }
            let dark = st.contains("DARK"), blank = st.contains("BLANK")
            if (dark || blank) && odd < keepOdd { save = true; odd += 1 }
            if save {
                S6IBase.counter += 1
                let file = String(format: "%04d__%@__%@-%.2fs", S6IBase.counter, testTag, tag, t)
                if let d = outDir { try? s.pngRepresentation.write(to: d.appendingPathComponent(file + ".png")) }
                out[out.count - 1] += " saved " + file
            }
        }
        say("burst \(tag)\n" + out.joined(separator: "\n"))
        return out
    }

    /// Mean luma, the share of dark pixels (luma < 40), of near-white pixels and of red pixels, on a 48x64 grid.
    func lumaStats(_ img: UIImage) -> String {
        guard let px = pixels(img, crop: CGRect(origin: .zero, size: img.size), cols: 48, rows: 64) else { return "no pixels" }
        var sum = 0.0, dark = 0, white = 0, red = 0, n = 0
        for i in stride(from: 0, to: px.count, by: 4) {
            let r = Double(px[i]), g = Double(px[i + 1]), b = Double(px[i + 2])
            let l = 0.299 * r + 0.587 * g + 0.114 * b
            sum += l; n += 1
            if l < 40 { dark += 1 }
            if min(r, g, b) > 238 { white += 1 }
            if r > 140 && r - g > 60 && r - b > 50 { red += 1 }
        }
        let d = Double(dark) / Double(max(n, 1)), w = Double(white) / Double(max(n, 1))
        var flag = ""
        if d > 0.5 { flag = " DARK" } else if w > 0.97 { flag = " BLANK" }
        return String(format: "luma %.0f dark %.2f white %.2f red %.3f", sum / Double(max(n, 1)), d, w, Double(red) / Double(max(n, 1))) + flag
    }

    func pixels(_ img: UIImage, crop: CGRect, cols: Int, rows: Int) -> [UInt8]? {
        let fmt = UIGraphicsImageRendererFormat()
        fmt.scale = 1
        let small = UIGraphicsImageRenderer(size: CGSize(width: cols, height: rows), format: fmt).image { _ in
            let sx = CGFloat(cols) / crop.width, sy = CGFloat(rows) / crop.height
            img.draw(in: CGRect(x: -crop.minX * sx, y: -crop.minY * sy, width: img.size.width * sx, height: img.size.height * sy))
        }
        guard let cg = small.cgImage,
              let ctx = CGContext(data: nil, width: cols, height: rows, bitsPerComponent: 8, bytesPerRow: cols * 4,
                                  space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return nil }
        ctx.draw(cg, in: CGRect(x: 0, y: 0, width: cols, height: rows))
        guard let d = ctx.data else { return nil }
        let p = d.bindMemory(to: UInt8.self, capacity: cols * rows * 4)
        return Array(UnsafeBufferPointer(start: p, count: cols * rows * 4))
    }

    func ocrLines(_ img: UIImage) -> [String] {
        guard let cg = img.cgImage else { return ["ocr: no image"] }
        let o: CGImagePropertyOrientation
        switch img.imageOrientation {
        case .down: o = .down
        case .left: o = .left
        case .right: o = .right
        default: o = .up
        }
        var lines: [(CGFloat, CGFloat, String)] = []
        let req = VNRecognizeTextRequest()
        req.recognitionLevel = .accurate
        req.usesLanguageCorrection = false
        let h = VNImageRequestHandler(cgImage: cg, orientation: o, options: [:])
        do { try h.perform([req]) } catch { return ["ocr error \(error)"] }
        let sz = img.size
        for ob in req.results ?? [] {
            guard let t = ob.topCandidates(1).first else { continue }
            let b = ob.boundingBox
            lines.append(((1 - b.maxY) * sz.height, b.minX * sz.width,
                          String(format: "%5.0f,%5.0f %4.0fx%3.0f ", b.minX * sz.width, (1 - b.maxY) * sz.height, b.width * sz.width, b.height * sz.height) + t.string))
        }
        lines.sort { abs($0.0 - $1.0) < 5 ? $0.1 < $1.1 : $0.0 < $1.0 }
        return lines.map { $0.2 }
    }

    func ocrText() -> String { ocrLines(XCUIScreen.main.screenshot().image).joined(separator: " | ") }

    // MARK: the host channel

    /// Writes a request file and waits for the host's answer ("<name>.done"). Returns the answer's text.
    @discardableResult
    func host(_ name: String, _ body: String = "", timeout: TimeInterval = 40) -> String {
        guard let c = ctlDir else { say("host \(name): no channel"); return "" }
        let done = c.appendingPathComponent(name + ".done")
        try? FileManager.default.removeItem(at: done)
        try? body.write(to: c.appendingPathComponent(name + ".req"), atomically: true, encoding: .utf8)
        let t0 = Date()
        while Date().timeIntervalSince(t0) < timeout {
            if let s = try? String(contentsOf: done, encoding: .utf8) {
                say(String(format: "host %@ answered in %.1f s: %@", name, Date().timeIntervalSince(t0), s.trimmingCharacters(in: .whitespacesAndNewlines)))
                return s
            }
            usleep(200_000)
        }
        say("host \(name): no answer in \(Int(timeout)) s")
        return ""
    }

    func cutNetwork() { host("cut") }
    func restoreNetwork() { host("restore") }
    func recStart(_ name: String, opts: String = "") { host("recstart", opts.isEmpty ? name : name + "\n" + opts); mark("rec-\(name)") }
    func recStop(_ name: String, marks: String = "") { host("recstop", name + "\n" + marks, timeout: 80) }

    // MARK: launching

    enum Mode { case test, trace, owner }

    /// `.test`: -uiTesting (trace labels, the Home motions stop after 8 s). `.trace`: the trace alone. `.owner`: no
    /// argument at all (the intro shows on a first launch). `noIntro` adds -introDismissed YES for test and trace.
    func launch(_ extra: [String] = [], mode: Mode = .test, noIntro: Bool = true, waitHome: Bool = true) {
        var a: [String] = []
        switch mode {
        case .test: a.append("-uiTesting")
        case .trace: a.append("-uiTestingTrace")
        case .owner: break
        }
        if noIntro && mode != .owner { a += ["-introDismissed", "YES"] }
        app.launchArguments = a + extra
        let t0 = Date()
        app.launch()
        say(String(format: "launched %@ in %.2f s", (a + extra).joined(separator: " "), Date().timeIntervalSince(t0)))
        if waitHome {
            let ok = tab("Home").waitForExistence(timeout: 40)
            say(String(format: "tabs %@ at %.2f s", ok ? "up" : "NOT up", Date().timeIntervalSince(t0)))
        }
    }

    func size(_ cat: String) -> [String] { ["-UIPreferredContentSizeCategoryName", cat] }

    // MARK: finding things

    func tab(_ name: String) -> XCUIElement {
        let inBar = app.tabBars.buttons[name]
        if inBar.exists { return inBar.firstMatch }
        for q in [app.buttons, app.cells] {
            let e = q.matching(NSPredicate(format: "label == %@", name)).firstMatch
            if e.exists && e.isHittable { return e }
        }
        return app.buttons[name].firstMatch
    }

    func goTab(_ name: String) {
        let t = tab(name)
        if t.waitForExistence(timeout: 6) && t.isHittable { t.tap(); usleep(800_000) } else { say("tab \(name) not found or not hittable") }
    }

    func button(containing text: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }

    func any(_ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

    func has(_ label: String) -> Bool {
        let b = app.buttons[label].firstMatch
        return b.exists && b.isHittable
    }

    var web: XCUIElement { app.webViews.firstMatch }

    @discardableResult
    func findAndTap(_ title: String, swipes: Int = 12) -> Bool {
        let el = button(containing: title)
        for _ in 0..<swipes {
            if el.exists && el.isHittable { el.tap(); return true }
            app.swipeUp(velocity: .default)
        }
        if el.exists && el.isHittable { el.tap(); return true }
        say("could not reach '\(title)'")
        return false
    }

    @discardableResult
    func openFromLatest(_ title: String) -> Bool {
        goTab("Latest"); sleep(1)
        for _ in 0..<3 { app.swipeDown(velocity: .fast) }
        return findAndTap(title, swipes: 10)
    }

    @discardableResult
    func openExperiment(_ title: String) -> Bool {
        goTab("Experiments"); sleep(1)
        for _ in 0..<2 { app.swipeDown(velocity: .fast) }
        return findAndTap(title, swipes: 8)
    }

    func back() {
        let b = app.buttons["Back"].firstMatch
        if b.exists && b.isHittable { b.tap() } else { say("no Back button") }
        sleep(2)
    }

    func closeTop() {
        let v = any("viewer-close")
        if v.exists && v.isHittable { v.tap(); sleep(2); return }
        for n in ["Back", "Close", "Done"] {
            let b = app.buttons[n].firstMatch
            if b.exists && b.isHittable { b.tap(); sleep(2); return }
        }
        say("closeTop: nothing to close")
    }

    // MARK: the reader

    var traceShown: XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "identifier == 'reader-trace' AND label CONTAINS 'state: shown'")).firstMatch
    }

    @discardableResult
    func waitShown(_ t: TimeInterval = 45) -> Bool {
        let t0 = Date()
        let ok = traceShown.waitForExistence(timeout: t)
        say(String(format: "reader shown=%@ after %.1f s", ok ? "yes" : "no", Date().timeIntervalSince(t0)))
        sleep(1)
        return ok
    }

    func traceText(_ id: String = "reader-trace") -> String {
        let t = app.staticTexts[id].firstMatch
        return t.exists ? t.label : "no \(id)"
    }

    func traceTail(_ step: String, _ id: String = "reader-trace", lines: Int = 14) {
        say("trace \(step) \(id)\n" + traceText(id).split(separator: "\n").suffix(lines).joined(separator: "\n"))
    }

    func barState(_ step: String) {
        let names = ["Back", "Contents", "Share", "More", "Close", "Done", "Search", "Settings"]
        say("bar \(step): " + names.map { "\($0)=\(has($0) ? 1 : 0)" }.joined(separator: " ") + " keyboards=\(app.keyboards.count) viewer=\(any("viewer-close").exists ? 1 : 0)")
    }

    func chapter(_ prefix: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", prefix)).firstMatch
    }

    func tapContents() {
        let c = app.buttons["Contents"].firstMatch
        if !(c.exists && c.isHittable) { web.swipeDown(velocity: .slow); sleep(1) }
        if c.exists && c.isHittable { c.tap(); sleep(2) } else { say("Contents not hittable") }
    }

    func onScreen(_ e: XCUIElement) -> Bool {
        guard e.exists else { return false }
        let f = e.frame, w = app.windows.firstMatch.frame
        return f.height > 0 && f.width > 0 && f.midY > w.minY + 60 && f.midY < w.maxY - 40
    }

    func tapCenter(_ e: XCUIElement) {
        let f = e.frame
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: f.midX, dy: f.midY)).tap()
    }

    func tapAt(_ x: CGFloat, _ y: CGFloat) {
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: x, dy: y)).tap()
    }

    func pageText(_ contains: String) -> XCUIElement {
        web.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", contains)).firstMatch
    }

    func pageLink(_ contains: String) -> XCUIElement {
        web.links.matching(NSPredicate(format: "label CONTAINS[c] %@", contains)).firstMatch
    }

    @discardableResult
    func swipeTo(_ e: XCUIElement, up: Bool = true, max: Int = 20) -> Bool {
        var n = 0
        while !onScreen(e) && n < max { if up { web.swipeUp(velocity: .fast) } else { web.swipeDown(velocity: .fast) }; n += 1 }
        return onScreen(e)
    }

    // MARK: keys

    func key(_ k: XCUIKeyboardKey, _ mods: XCUIElement.KeyModifierFlags = []) {
        app.typeKey(k, modifierFlags: mods)
        usleep(700_000)
    }

    func keyChar(_ s: String, _ mods: XCUIElement.KeyModifierFlags = []) {
        app.typeKey(s, modifierFlags: mods)
        usleep(700_000)
    }

    // MARK: audit

    func audit(_ step: String) {
        final class Box { var lines: [String] = [] }
        let box = Box()
        do {
            try app.performAccessibilityAudit(for: .all) { issue in
                var s = "[\(issue.auditType)] \(issue.compactDescription)"
                if let e = issue.element { s += " | '\(e.label.prefix(60))' id='\(e.identifier)' type=\(e.elementType.rawValue) frame=\(e.frame)" }
                box.lines.append(s)
                return true
            }
        } catch { box.lines.append("audit error: \(error)") }
        say("audit \(step): \(box.lines.count) issues\n" + box.lines.joined(separator: "\n"))
    }

    func tree(_ step: String, _ root: XCUIElement? = nil, maxLines: Int = 200) {
        let d = (root ?? app!).debugDescription.split(separator: "\n").prefix(maxLines).joined(separator: "\n")
        say("tree \(step)\n" + d)
    }
}
