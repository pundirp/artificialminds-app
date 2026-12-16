import XCTest
import UIKit

/// Step 6 tester content (Part H: nothing missing, nothing wrong): shared helpers. Screenshots go straight to the host
/// folder named by TEST_RUNNER_S6_OUT as <seq>__<test>__<label>.png (the workflow scales and pushes them), and every
/// step prints a line "S6C t=<s> <test> ...". Evidence lines carry their own short tag after the test name.
class S6CBase: XCTestCase {
    var app: XCUIApplication!
    static var counter = 0
    static var started = Date()
    let site = "https://artificial-minds.org/"

    var env: [String: String] { ProcessInfo.processInfo.environment }
    var outDir: URL? {
        guard let o = env["S6_OUT"], !o.isEmpty else { return nil }
        let u = URL(fileURLWithPath: o)
        try? FileManager.default.createDirectory(at: u, withIntermediateDirectories: true)
        return u
    }
    var testTag: String {
        let n = name.components(separatedBy: " ").last ?? name
        return n.replacingOccurrences(of: "]", with: "")
    }
    var isPad: Bool { UIDevice.current.userInterfaceIdiom == .pad }

    override func setUp() {
        continueAfterFailure = true
        S6CBase.started = Date()
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication()
    }

    // MARK: Log and pictures

    func say(_ text: String) {
        let one = text.replacingOccurrences(of: "\n", with: " / ")
        print("S6C t=\(String(format: "%.2f", Date().timeIntervalSince(S6CBase.started))) \(testTag) \(one)")
    }

    /// A screenshot written to the host folder. Returns the PNG bytes, so two pictures can be compared.
    @discardableResult
    func shot(_ label: String) -> Data {
        let s = XCUIScreen.main.screenshot()
        S6CBase.counter += 1
        let clean = label.map { $0.isLetter || $0.isNumber || $0 == "-" || $0 == "_" ? String($0) : "-" }.joined()
        let file = String(format: "%04d", S6CBase.counter) + "__" + testTag + "__" + String(clean.prefix(80))
        let png = s.pngRepresentation
        say("shot \(file)")
        if let d = outDir { try? png.write(to: d.appendingPathComponent(file + ".png")) }
        return png
    }

    /// The middle of the screen (80 percent across, 70 percent down: clear of the clock and the scroll indicator) as
    /// 48 x 80 grey levels, to tell whether the page moved.
    func thumb(_ s: XCUIScreenshot) -> [UInt8] {
        guard let cg = s.image.cgImage else { return [] }
        let w = CGFloat(cg.width), h = CGFloat(cg.height)
        let r = CGRect(x: w * 0.08, y: h * 0.15, width: w * 0.8, height: h * 0.7).integral
        guard let c = cg.cropping(to: r) else { return [] }
        let tw = 48, th = 80
        var px = [UInt8](repeating: 0, count: tw * th)
        let ok: Bool = px.withUnsafeMutableBytes { buf in
            guard let ctx = CGContext(data: buf.baseAddress, width: tw, height: th, bitsPerComponent: 8, bytesPerRow: tw,
                                      space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue) else { return false }
            ctx.interpolationQuality = .medium
            ctx.draw(c, in: CGRect(x: 0, y: 0, width: tw, height: th))
            return true
        }
        return ok ? px : []
    }

    /// Mean difference of two thumbs in grey levels (0 to 255); 255 when they cannot be compared.
    func diff(_ a: [UInt8], _ b: [UInt8]) -> Double {
        guard a.count == b.count, !a.isEmpty else { return 255 }
        var t = 0
        for k in 0..<a.count { t += abs(Int(a[k]) - Int(b[k])) }
        return Double(t) / Double(a.count)
    }

    /// The accessibility tree under an element, one log line per row, capped.
    func tree(_ label: String, _ e: XCUIElement? = nil, cap: Int = 400, filter: ((String) -> Bool)? = nil) {
        let target: XCUIElement = e ?? app
        let text = target.debugDescription
        var n = 0
        for line in text.components(separatedBy: "\n") {
            let l = line.trimmingCharacters(in: .whitespaces)
            if l.isEmpty { continue }
            if let f = filter, !f(l) { continue }
            print("S6C TREE \(testTag) \(label)| \(String(line.prefix(400)))")
            n += 1
            if n >= cap { print("S6C TREE \(testTag) \(label)| (cut at \(cap) lines)"); break }
        }
    }

    // MARK: Launch and places

    func launch(_ extra: [String] = ["-uiTesting", "-uiTestingFreshFolder", "-uiTestingForgetPlace"], waitHome: Bool = true) {
        app.launchArguments = extra
        let t0 = Date()
        app.launch()
        let ok = waitHome ? tab("Home").waitForExistence(timeout: 40) : true
        say("launched \(extra.joined(separator: " ")) home=\(ok) in \(String(format: "%.1f", Date().timeIntervalSince(t0))) s")
    }

    /// The app opened at an address of the site (XCUIApplication.open: the app itself takes the address; nothing is
    /// handed to Safari; brief 4.7 and the two cold-start tests it names).
    func openAddress(_ path: String) {
        let u = path.hasPrefix("http") ? path : site + path
        say("open address \(u)")
        app.open(URL(string: u)!)
    }

    func any(_ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

    func tab(_ name: String) -> XCUIElement {
        let inBar = app.tabBars.buttons[name]
        return inBar.exists ? inBar.firstMatch : app.buttons[name].firstMatch
    }

    func button(containing text: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }

    func trace() -> String {
        let e = app.staticTexts["app-trace"].firstMatch
        return e.exists ? e.label : ""
    }

    func readerTrace() -> String {
        let all = app.staticTexts.matching(identifier: "reader-trace").allElementsBoundByIndex
        return all.last?.label ?? ""
    }

    func barTitle() -> String {
        let all = app.staticTexts.matching(identifier: "bar-title").allElementsBoundByIndex
        return all.last.map { $0.label } ?? ""
    }

    /// Waits until the reader says its page is shown (trace), at most `timeout` seconds. Seconds taken, or -1.
    @discardableResult
    func waitShown(_ timeout: Double = 40) -> Double {
        let t0 = Date()
        while Date().timeIntervalSince(t0) < timeout {
            let traces = app.staticTexts.matching(identifier: "reader-trace").allElementsBoundByIndex
                + app.staticTexts.matching(identifier: "experiment-trace").allElementsBoundByIndex
            for e in traces {
                let l = e.label
                if l.contains("cover lifted") || l.contains("state: shown") || l.contains("text there") {
                    return Date().timeIntervalSince(t0)
                }
            }
            usleep(500_000)
        }
        return -1
    }

    // MARK: Scrolling a page

    /// One screen down in the page: a press and a slow drag near the left margin (clear of a figure's own controls),
    /// held at the end so the page does not glide on.
    func pageDown(_ fraction: CGFloat = 0.62) {
        let x: CGFloat = 0.04
        let top: CGFloat = 0.2
        let a = app.coordinate(withNormalizedOffset: CGVector(dx: x, dy: top + fraction))
        let b = app.coordinate(withNormalizedOffset: CGVector(dx: x, dy: top))
        a.press(forDuration: 0.05, thenDragTo: b, withVelocity: XCUIGestureVelocity(rawValue: 900), thenHoldForDuration: 0.25)
    }

    /// Screens from the top of the open page to its end, one picture per screen. The end is two screens in a row that
    /// look the same. Returns the number of pictures.
    @discardableResult
    func scrollThrough(_ name: String, maxScreens: Int = 160, fraction: CGFloat = 0.62) -> Int {
        shot("\(name)-s000")
        var last = thumb(XCUIScreen.main.screenshot())
        var same = 0
        var n = 1
        let t0 = Date()
        for i in 1...maxScreens {
            pageDown(fraction)
            usleep(450_000)
            let s = XCUIScreen.main.screenshot()
            let mid = thumb(s)
            if diff(mid, last) < 1.5 {
                same += 1
                if same >= 2 { break }
                continue
            }
            same = 0
            last = mid
            let png = s.pngRepresentation
            S6CBase.counter += 1
            let file = String(format: "%04d", S6CBase.counter) + "__" + testTag + "__" + "\(name)-s" + String(format: "%03d", i)
            if let d = outDir { try? png.write(to: d.appendingPathComponent(file + ".png")) }
            n += 1
        }
        say("SCROLL \(name) screens=\(n) seconds=\(Int(Date().timeIntervalSince(t0)))")
        return n
    }
}
