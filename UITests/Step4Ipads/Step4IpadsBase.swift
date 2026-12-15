import XCTest
import UIKit
import Vision
import ImageIO

/// Step 4, tester "ipads" (iPad mini and iPad Pro 13-inch): shared helpers, adapted from the blind/b harness.
/// Screenshots and notes are attachments named i-<dev>-<test>-<seq>-<step>.
class Step4IpadsBase: XCTestCase {
    var app: XCUIApplication!
    var seq = 0
    var testTag = "t"
    var started = Date()

    var dev: String {
        let e = ProcessInfo.processInfo.environment
        if let d = e["S4_DEV"], !d.isEmpty { return d }
        return "ipad"
    }

    var isPro: Bool { dev.contains("13") || dev.contains("pro") }

    override func setUp() {
        continueAfterFailure = true
        app = XCUIApplication()
        XCUIDevice.shared.orientation = .portrait
        let n = name.components(separatedBy: " ").last ?? "t"
        testTag = n.replacingOccurrences(of: "]", with: "")
        started = Date()
    }

    override func tearDown() {
        XCUIDevice.shared.orientation = .portrait
        super.tearDown()
    }

    // MARK: capture

    func shot(_ step: String) {
        seq += 1
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = String(format: "i-%@-%@-%03d-%@", dev, testTag, seq, step)
        a.lifetime = .keepAlways
        add(a)
    }

    /// A text note: an attachment, and printed to the log line by line ("S4N|name|line"), because the log is the
    /// channel that reaches the tester.
    func note(_ step: String, _ text: String) {
        seq += 1
        let body = String(format: "t=%.1f s\n", Date().timeIntervalSince(started)) + text
        let a = XCTAttachment(string: body)
        let n = String(format: "i-%@-%@-%03d-%@", dev, testTag, seq, step)
        a.name = n
        a.lifetime = .keepAlways
        add(a)
        var count = 0
        for line in body.split(separator: "\n", omittingEmptySubsequences: false) {
            count += 1
            if count > 400 { print("S4N|\(n)|(cut)"); break }
            print("S4N|\(n)|" + String(line.prefix(600)))
        }
    }

    // MARK: what the screen shows, as text: OCR lines with their places, a coarse map of colours, region stats

    /// The screenshot drawn upright at scale 1 (points) into a fresh RGBA buffer of the given size.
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

    /// One character per cell: ' ' white, '-' paper or light tint, '+' light grey, '=' mid grey, '#' dark,
    /// 'R' red, 'b' blue, 'o' other colour.
    func cellChar(_ r: Int, _ g: Int, _ b: Int) -> Character {
        let mx = max(r, g, b), mn = min(r, g, b), avg = (r + g + b) / 3
        if r > 140 && r - g > 60 && r - b > 50 { return "R" }
        if b > 140 && b - r > 50 { return "b" }
        if mx - mn > 45 { return "o" }
        if mn > 246 { return " " }
        if mn > 225 { return "-" }
        if avg > 190 { return "+" }
        if avg > 110 { return "=" }
        return "#"
    }

    /// A coarse map of the screen (about 16 pt per cell) and the OCR lines, as a note.
    func look(_ step: String, ocr: Bool = true, map: Bool = true, cols: Int = 64) {
        shot(step)
        let img = XCUIScreen.main.screenshot().image
        let sz = img.size
        var out: [String] = ["screen \(Int(sz.width))x\(Int(sz.height)) pt"]
        if map {
            let rows = max(1, Int((CGFloat(cols) * sz.height / sz.width).rounded()))
            if let px = pixels(img, crop: CGRect(origin: .zero, size: sz), cols: cols, rows: rows) {
                out.append(String(format: "map %dx%d, cell %.1f pt", cols, rows, sz.width / CGFloat(cols)))
                for y in 0..<rows {
                    var line = ""
                    for x in 0..<cols { let i = (y * cols + x) * 4; line.append(cellChar(Int(px[i]), Int(px[i + 1]), Int(px[i + 2]))) }
                    out.append(String(format: "%4d|", Int(CGFloat(y) * sz.height / CGFloat(rows))) + line + "|")
                }
            }
        }
        if ocr { out.append(contentsOf: ocrLines(img)) }
        note(step + "-look", out.joined(separator: "\n"))
    }

    func ocrLines(_ img: UIImage) -> [String] {
        guard let cg = img.cgImage else { return ["ocr: no image"] }
        let o: CGImagePropertyOrientation
        switch img.imageOrientation {
        case .up: o = .up
        case .down: o = .down
        case .left: o = .left
        case .right: o = .right
        case .upMirrored: o = .upMirrored
        case .downMirrored: o = .downMirrored
        case .leftMirrored: o = .leftMirrored
        case .rightMirrored: o = .rightMirrored
        @unknown default: o = .up
        }
        var lines: [(CGFloat, CGFloat, String)] = []
        var err = ""
        for level in [VNRequestTextRecognitionLevel.accurate, VNRequestTextRecognitionLevel.fast] {
            let req = VNRecognizeTextRequest()
            req.recognitionLevel = level
            req.usesLanguageCorrection = false
            let h = VNImageRequestHandler(cgImage: cg, orientation: o, options: [:])
            do {
                try h.perform([req])
                let sz = img.size
                for ob in req.results ?? [] {
                    guard let t = ob.topCandidates(1).first else { continue }
                    let b = ob.boundingBox
                    let x = b.minX * sz.width, y = (1 - b.maxY) * sz.height, w = b.width * sz.width, hh = b.height * sz.height
                    lines.append((y, x, String(format: "%5.0f,%5.0f %4.0fx%3.0f ", x, y, w, hh) + t.string))
                }
                err = ""
                break
            } catch {
                err = "ocr error (\(level == .accurate ? "accurate" : "fast")): \(error)"
            }
        }
        lines.sort { abs($0.0 - $1.0) < 5 ? $0.1 < $1.1 : $0.0 < $1.0 }
        return (err.isEmpty ? ["ocr lines: \(lines.count) (x,y wxh text, points)"] : [err]) + lines.map { $0.2 }
    }

    /// Mean colour, white and paper fractions and spread of a region of the screen (points).
    func regionStats(_ r: CGRect) -> String {
        let img = XCUIScreen.main.screenshot().image
        let c = r.intersection(CGRect(origin: .zero, size: img.size))
        guard c.width >= 2, c.height >= 2 else { return "empty region \(r)" }
        let cols = max(2, min(80, Int(c.width / 4))), rows = max(2, min(80, Int(c.height / 4)))
        guard let px = pixels(img, crop: c, cols: cols, rows: rows) else { return "no pixels" }
        var sr = 0, sg = 0, sb = 0, white = 0, red = 0, n = 0
        var lum: [Double] = []
        for i in stride(from: 0, to: px.count, by: 4) {
            let r = Int(px[i]), g = Int(px[i + 1]), b = Int(px[i + 2])
            sr += r; sg += g; sb += b; n += 1
            if min(r, g, b) > 240 { white += 1 }
            if r > 140 && r - g > 60 && r - b > 50 { red += 1 }
            lum.append(Double(r + g + b) / 3)
        }
        let mean = lum.reduce(0, +) / Double(max(n, 1))
        let sd = (lum.map { ($0 - mean) * ($0 - mean) }.reduce(0, +) / Double(max(n, 1))).squareRoot()
        return String(format: "region %@: mean rgb %d,%d,%d white %.0f%% red %.0f%% sd %.1f", "\(c)", sr / max(n, 1), sg / max(n, 1), sb / max(n, 1), 100 * Double(white) / Double(max(n, 1)), 100 * Double(red) / Double(max(n, 1)), sd)
    }

    /// True when the element is in the window and has a size (no hittability check, which page links can fail).
    func onScreen(_ e: XCUIElement) -> Bool {
        guard e.exists else { return false }
        let f = e.frame, w = app.windows.firstMatch.frame
        return f.height > 0 && f.width > 0 && f.midY > w.minY + 60 && f.midY < w.maxY - 40
    }

    func tree(_ step: String, _ el: XCUIElement? = nil) {
        note(step + "-tree", (el ?? app!).debugDescription)
    }

    /// The accessibility audit, recorded (never failing the test).
    func audit(_ step: String) {
        final class Box { var lines: [String] = [] }
        let box = Box()
        do {
            try app.performAccessibilityAudit(for: .all) { issue in
                var s = "[\(issue.auditType)] \(issue.compactDescription)"
                if let e = issue.element {
                    s += " | element: '\(e.label)' id='\(e.identifier)' type=\(e.elementType.rawValue) frame=\(e.frame)"
                }
                s += " | " + issue.detailedDescription
                box.lines.append(s)
                return true
            }
        } catch {
            box.lines.append("audit error: \(error)")
        }
        let lines = box.lines
        note("audit-" + step, lines.isEmpty ? "NO ISSUES" : "\(lines.count) issues\n" + lines.joined(separator: "\n"))
    }

    // MARK: app

    /// Launches the app. `uiTesting` adds -uiTesting; `intro` false adds -introDismissed YES.
    func launch(_ extra: [String] = [], uiTesting: Bool = true, intro: Bool = false, wait: Bool = true) {
        var args: [String] = []
        if uiTesting { args.append("-uiTesting") }
        if !intro { args += ["-introDismissed", "YES"] }
        app.launchArguments = args + extra
        app.launch()
        if wait { _ = tab("Home").waitForExistence(timeout: 40) }
    }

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
        if t.waitForExistence(timeout: 5) && t.isHittable { t.tap() } else { note("missing-tab-\(name)", "tab \(name) not found or not hittable") }
    }

    func button(containing text: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }

    func rotate(_ o: UIDeviceOrientation) {
        XCUIDevice.shared.orientation = o
        sleep(2)
    }

    var web: XCUIElement { app.webViews.firstMatch }

    func has(_ label: String) -> Bool {
        let b = app.buttons[label].firstMatch
        return b.exists && b.isHittable
    }

    var traceShown: XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "identifier == 'reader-trace' AND label CONTAINS 'state: shown'")).firstMatch
    }

    @discardableResult
    func waitShown(_ t: TimeInterval = 45) -> Bool {
        let ok = traceShown.waitForExistence(timeout: t)
        sleep(2)
        return ok
    }

    func traceText() -> String {
        let t = app.staticTexts["reader-trace"].firstMatch
        return t.exists ? t.label : "no trace"
    }

    func barState(_ step: String) {
        let names = ["Back", "Contents", "Share", "More", "Close", "Done"]
        note(step + "-bar", names.map { "\($0)=\(has($0))" }.joined(separator: " ") + "\nkeyboard: \(app.keyboards.count)\n" + String(traceText().suffix(500)))
    }

    /// Scrolls the current screen until a button whose label contains `title` is hittable, then taps it.
    func findAndTap(_ title: String, swipes: Int = 12) -> Bool {
        let el = button(containing: title)
        for _ in 0..<swipes {
            if el.exists && el.isHittable { el.tap(); return true }
            app.swipeUp(velocity: .default)
        }
        if el.exists && el.isHittable { el.tap(); return true }
        note("not-found", "could not reach '\(title)'")
        return false
    }

    func openFromLatestTop(_ title: String) -> Bool {
        goTab("Latest"); sleep(1)
        for _ in 0..<3 { app.swipeDown(velocity: .fast) }
        return findAndTap(title, swipes: 10)
    }

    func back() {
        let b = app.buttons["Back"].firstMatch
        if b.exists && b.isHittable { b.tap() } else { note("no-back", "no Back button") }
        sleep(2)
    }

    func closeCover() {
        let c = app.buttons["Close"].firstMatch
        if c.exists && c.isHittable { c.tap() } else { note("no-close", "no Close button") }
        sleep(2)
    }

    /// Buttons whose frame starts above `maxY` (the bars), with labels and frames.
    func topButtons(_ step: String, maxY: CGFloat = 150) {
        var s: [String] = []
        let all = app.buttons.allElementsBoundByIndex
        for b in all.prefix(120) where b.exists && b.frame.minY < maxY {
            s.append("'\(b.label)' id='\(b.identifier)' \(b.frame) hit=\(b.isHittable)")
        }
        note(step + "-top-buttons", s.joined(separator: "\n"))
    }

    func buttonList(_ step: String) {
        var s: [String] = []
        let all = app.buttons.allElementsBoundByIndex
        for b in all.prefix(200) where b.exists {
            s.append("'\(b.label)' id='\(b.identifier)' \(b.frame) hit=\(b.isHittable)")
        }
        note(step + "-buttons", s.joined(separator: "\n"))
    }

    /// Screenshots at the given seconds after now (cumulative).
    func burst(_ tag: String, _ times: [Double]) {
        var t0 = 0.0
        for t in times {
            let d = max(0, t - t0)
            usleep(useconds_t(d * 1_000_000))
            t0 = t
            shot("\(tag)-\(String(format: "%.1fs", t))")
        }
    }

    func swipes(_ el: XCUIElement, up: Bool, n: Int, v: XCUIGestureVelocity = .fast) {
        for _ in 0..<n { if up { el.swipeUp(velocity: v) } else { el.swipeDown(velocity: v) } }
    }

    /// A tap at the middle of an element's frame (for page elements XCUITest calls not hittable).
    func tapCenter(_ e: XCUIElement) {
        let f = e.frame
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: f.midX, dy: f.midY)).tap()
    }

    /// As JourneyTests: short drags until the element's middle is clear of the bars.
    @discardableResult
    func scrollIntoView(_ e: XCUIElement, steps: Int = 14) -> Bool {
        guard e.waitForExistence(timeout: 8) else { return false }
        let w = app.windows.firstMatch.frame
        let top = w.minY + w.height * 0.22, bottom = w.maxY - w.height * 0.22
        for _ in 0..<steps {
            guard e.exists else { return false }
            let y = e.frame.midY
            if e.frame.height <= 0 { web.swipeUp(velocity: .slow); continue }
            if y >= top, y <= bottom { return true }
            if abs(y - (y < top ? top : bottom)) > w.height * 3 {
                if y > bottom { web.swipeUp(velocity: .fast) } else { web.swipeDown(velocity: .fast) }
                sleep(1)
                continue
            }
            let from = web.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: y > bottom ? 0.7 : 0.35))
            let to = web.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: y > bottom ? 0.35 : 0.7))
            from.press(forDuration: 0.05, thenDragTo: to, withVelocity: .slow, thenHoldForDuration: 0.3)
        }
        let y = e.frame.midY
        return e.frame.height > 0 && y >= top && y <= bottom
    }

    /// The frame of the first page text that contains `text`.
    func frameOf(_ text: String) -> String {
        let e = web.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
        return e.exists ? "\(e.frame)" : "none"
    }

    // MARK: reader

    func chapter(_ prefix: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", prefix)).firstMatch
    }

    func contentsIsOpen(_ probe: String) -> Bool {
        let c = chapter(probe)
        return c.exists && c.isHittable
    }

    func tapContents() {
        let c = app.buttons["Contents"].firstMatch
        if !(c.exists && c.isHittable) { web.swipeDown(velocity: .slow); sleep(1) }
        if c.exists && c.isHittable { c.tap(); sleep(2) } else { note("no-contents-button", "Contents not hittable") }
    }

    func jump(_ name: String, probe: String, tag: String, times: [Double] = [0.3, 1.0, 3.0]) {
        if !contentsIsOpen(probe) { tapContents() }
        let c = chapter(name)
        if c.exists && !c.isHittable { c.swipeUp(); usleep(500_000) }
        if c.exists && c.isHittable {
            c.tap()
            burst(tag, times)
            barState(tag)
        } else { note("\(tag)-missing", "chapter \(name) not reachable") }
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

    func dismissPopover() {
        key(.escape)
        sleep(1)
        let r = app.otherElements["PopoverDismissRegion"].firstMatch
        if r.exists { r.tap(); sleep(1) }
    }

    // MARK: the visit counter's trace (under -uiTesting)

    func countLines() -> [String] {
        let el = app.staticTexts["count-trace"].firstMatch
        guard el.exists else { return [] }
        return el.label.split(separator: "\n").dropFirst().map(String.init)
    }

    func countHeader() -> String {
        let el = app.staticTexts["count-trace"].firstMatch
        return el.exists ? (el.label.split(separator: "\n").first.map(String.init) ?? "") : "no count trace"
    }

    func countNote(_ step: String) {
        let c = countLines()
        note(step + "-counts", "n=\(c.count)\n" + countHeader() + "\n" + c.joined(separator: "\n"))
    }

    @discardableResult
    func waitForCounts(_ n: Int, timeout: TimeInterval = 25) -> Int {
        let start = Date()
        var c = countLines().count
        while c < n && Date().timeIntervalSince(start) < timeout { sleep(1); c = countLines().count }
        return c
    }
}
