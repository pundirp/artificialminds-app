import XCTest
import UIKit

/// Corner tests (task corners-1222-f11): shared helpers. Every launch is offline (`-uiTestingOffline`), so what opens
/// comes from the app's own bundle and nothing is asked of the site. Lines starting "CORNER" in the log carry what was
/// seen. A failure on real behaviour is a finding: these tests are not to be weakened to turn green.
class CornerCase: XCTestCase {
    var app: XCUIApplication!
    var isPad: Bool { UIDevice.current.userInterfaceIdiom == .pad }
    var device: String { isPad ? "ipad" : "iphone" }

    override func setUp() {
        continueAfterFailure = true
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication()
    }

    override func tearDown() {
        XCUIDevice.shared.orientation = .portrait
        super.tearDown()
    }

    private let began = Date()
    func say(_ text: String) { print("CORNER \(device) \(Int(Date().timeIntervalSince(began)))s \(name.split(separator: " ").last?.dropLast() ?? ""): \(text)") }

    func fault(_ text: String, file: StaticString = #filePath, line: UInt = #line) {
        say("FAULT " + text)
        XCTFail(text, file: file, line: line)
    }

    func shot(_ label: String) {
        let a = XCTAttachment(screenshot: app.screenshot())
        a.name = "corner-\(device)-\(label)"
        a.lifetime = .keepAlways
        add(a)
    }

    static let fresh = ["-uiTesting", "-uiTestingOffline", "-uiTestingFreshFolder", "-uiTestingForgetPlace",
                        "-latestLastVisit", "", "-introDismissed", "YES"]

    func launch(_ arguments: [String] = CornerCase.fresh) {
        app.launchArguments = arguments
        thaw()
        app.launch()
        XCTAssertTrue(tab("Home").waitForExistence(timeout: 60), "Home is up")
    }

    /// On a long article every question to the accessibility layer takes seconds, so the window and the bar are asked
    /// for once (`freeze`) and again after a launch or a turn (`thaw`).
    private var frozen: (window: CGRect, readable: CGRect)?
    func freeze() { thaw(); let r = readable, w = window; frozen = (w, r) }
    func thaw() { frozen = nil }
    var window: CGRect { frozen?.window ?? app.windows.firstMatch.frame }
    func any(_ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

    func tab(_ name: String) -> XCUIElement {
        let inBar = app.tabBars.buttons[name]
        if inBar.exists { return inBar.firstMatch }
        let b = app.buttons[name].firstMatch
        return b.exists ? b : app.cells[name].exists ? app.cells[name].firstMatch : b
    }

    /// The part of the screen under the app's bar and above the tab bar or the home indicator.
    var readable: CGRect {
        if let frozen { return frozen.readable }
        let w = window, back = app.buttons["Menu"].firstMatch
        let top = back.exists && back.frame.maxY < w.height * 0.3 ? back.frame.maxY : w.minY + w.height * 0.12
        return CGRect(x: w.minX, y: top, width: w.width, height: w.maxY - top - 24)
    }

    /// One drag of a finger that stops before it lifts, so the page does not glide. Negative: reading on.
    func drag(_ share: CGFloat, x: CGFloat = 0.62) {
        let w = window
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: x, dy: share < 0 ? 0.86 : 0.22))
        start.press(forDuration: 0.02, thenDragTo: start.withOffset(CGVector(dx: 0, dy: w.height * share)),
                    withVelocity: XCUIGestureVelocity(800), thenHoldForDuration: 0.4)
    }

    func tapPoint(_ p: CGPoint) {
        let w = app.frame
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: p.x - w.minX, dy: p.y - w.minY)).tap()
    }

    /// Brings an element of a list or page into the readable part by drags; false when it cannot.
    @discardableResult
    func bring(_ e: XCUIElement, most: Int = 24) -> Bool {
        guard e.waitForExistence(timeout: 10) else { say("bring: no such element"); return false }
        var trail: [Int] = []
        for i in 0..<most {
            let f = e.frame, r = readable
            // Clear of a bar the page itself pins at its foot (Human or Machine?).
            if f.midY > r.minY + 10 && f.midY < r.maxY - 90 { return true }
            // Two drags and it has not stirred: the page pins it there (Human or Machine?'s Reveal).
            if trail.count >= 2, trail.suffix(2).allSatisfy({ abs($0 - Int(f.midY)) <= 1 }), e.isHittable { return true }
            trail.append(Int(f.midY))
            let gap = f.midY > r.midY ? f.midY - r.midY : r.midY - f.midY
            let share = min(0.6, max(0.08, gap / window.height))
            // Something under the finger may take it: every third try goes from the margin.
            drag(f.midY > r.midY ? -share : share, x: i % 3 == 2 ? 0.96 : 0.62)
        }
        let f = e.frame, ok = f.midY > readable.minY && f.midY < readable.maxY - 20
        if !ok { say("bring: '\(e.label.prefix(30))' stood at \(trail), now \(f), readable \(readable)") }
        return ok
    }

    /// The same for something found by reading the page anew each time (a button whose element is not steady).
    func bringSeen(most: Int = 60, _ find: () -> Seen?) -> Seen? {
        for _ in 0..<most {
            guard let s = find() else { return nil }
            let y = s.frame.midY, r = readable
            if y > r.minY + 20 && y < r.maxY - 60 { return s }
            drag((y > r.midY ? -1 : 1) * min(0.6, max(0.08, abs(y - r.midY) / window.height)))
        }
        return nil
    }

    // MARK: What the screen shows, in pixels

    /// A small grey copy of the page's part of the screen: under the bar, above the foot, right of the iPad's Contents.
    struct Look { var px: [UInt8]; var w: Int; var h: Int
        /// The share of pixels that differ from the commonest shade by more than 10.
        var ink: Double {
            var count = [Int](repeating: 0, count: 256)
            for p in px { count[Int(p)] += 1 }
            let paper = count.indices.max { count[$0] < count[$1] } ?? 255
            return Double(px.filter { abs(Int($0) - paper) > 10 }.count) / Double(max(1, px.count))
        }
        func differs(from o: Look) -> Double {
            guard px.count == o.px.count else { return 1 }
            var n = 0
            for i in px.indices where abs(Int(px[i]) - Int(o.px[i])) > 14 { n += 1 }
            return Double(n) / Double(max(1, px.count))
        }
    }

    /// An article on the iPad stands beside its Contents; everything else has the whole width.
    var besideContents = false
    func look(_ rect: CGRect? = nil) -> Look {
        let image = app.screenshot().image
        let w = window, r = readable
        let part = rect ?? CGRect(x: besideContents ? w.width * 0.36 : 0, y: r.minY + 14, width: besideContents ? w.width * 0.62 : w.width, height: r.height - 24)
        guard let cg = image.cgImage else { return Look(px: [], w: 0, h: 0) }
        let k = CGFloat(cg.width) / max(1, w.width)
        let cut = CGRect(x: part.minX * k, y: part.minY * k, width: part.width * k, height: part.height * k)
        let W = Int(part.width / 2), H = Int(part.height / 2)
        var px = [UInt8](repeating: 0, count: max(1, W * H))
        guard W > 0, H > 0, let small = cg.cropping(to: cut),
              let c = CGContext(data: &px, width: W, height: H, bitsPerComponent: 8, bytesPerRow: W, space: CGColorSpaceCreateDeviceGray(),
                                bitmapInfo: CGImageAlphaInfo.none.rawValue) else { return Look(px: [], w: 0, h: 0) }
        c.draw(small, in: CGRect(x: 0, y: 0, width: W, height: H))
        return Look(px: px, w: W, h: H)
    }

    /// Fewer than 1 pixel in 1,000 is anything but paper.
    static let blankInk = 0.001

    // MARK: Snapshots

    struct Seen { let type: XCUIElement.ElementType; let label: String; let id: String; let value: String; let frame: CGRect
        let path: [Int]; let inWeb: Bool; let inScroll: Bool; let parentButton: Bool }

    /// Everything the accessibility layer shows, read once. `front` keeps only the last full-screen cover's branch.
    func everything() -> [Seen] {
        guard let snap = try? app.snapshot() else { return [] }
        var out: [Seen] = []
        func walk(_ s: XCUIElementSnapshot, _ path: [Int], web: Bool, scroll: Bool, button: Bool) {
            let t = s.elementType
            if s.identifier.contains("trace") { return }
            out.append(Seen(type: t, label: s.label, id: s.identifier, value: (s.value as? String) ?? "", frame: s.frame, path: path,
                            inWeb: web, inScroll: scroll, parentButton: button))
            for (i, c) in s.children.enumerated() {
                walk(c, path + [i], web: web || t == .webView, scroll: scroll || t == .scrollView || t == .collectionView || t == .table,
                     button: button || t == .button || t == .link)
            }
        }
        walk(snap, [], web: false, scroll: false, button: false)
        return out
    }

    /// The page in front: the web view with the most in it (a parked spare web view holds almost nothing).
    func pageItems() -> [Seen] {
        let all = everything()
        let webs = all.filter { $0.type == .webView && !$0.inWeb }
        let best = webs.map { w in all.filter { $0.path.starts(with: w.path) } }.max { $0.count < $1.count }
        return best ?? []
    }

    // MARK: The reader

    static let titles: [(id: String, latest: String, file: String)] = [
        ("2a", "Can Artificial Minds Feel", "can-artificial-minds-feel.html"),
        ("2b", "Artificial Minds and the Law", "artificial-minds-and-the-law.html"),
        ("3", "Who Learns Faster", "who-learns-faster-a-toddler-or-a-chatbot.html"),
        ("4", "A Likely Story", "a-likely-story.html"),
        ("5", "A Talking Machine", "a-talking-machine-of-your-own.html"),
        ("6a", "Who Killed Aldous Finch", "who-killed-aldous-finch.html"),
        ("6b", "How Attention Works", "how-attention-works-in-a-transformer.html"),
        ("7", "The AI-Future Canon", "ai-future-canon.html"),
        ("8", "Your Order Is on the Truck", "your-order-is-on-the-truck.html"),
        ("9", "Folding a Protein", "folding-a-protein-folding-a-shirt.html"),
        ("10", "Same Camera", "same-camera-new-lens.html"),
    ]

    var tail: String {
        for id in ["reader-trace-tail", "experiment-trace-tail"] {
            let q = app.staticTexts.matching(identifier: id)
            if q.count > 0 { return q.element(boundBy: q.count - 1).label }
        }
        return ""
    }

    /// The trace's newest "this page has loaded" line.
    var finished: String { tail.split(separator: "\n").last { $0.contains("finished: ") }.map(String.init) ?? "" }

    /// A page is shown; with `file`, that page, by a line newer than `old`.
    func waitShown(_ file: String? = nil, _ seconds: Double = 40, after old: String = "") -> Bool {
        let shown = app.staticTexts.matching(NSPredicate(format: "identifier == 'reader-trace' AND label CONTAINS 'state: shown'")).firstMatch
        guard shown.waitForExistence(timeout: seconds) else { return false }
        guard let file else { sleep(1); return true }
        let end = Date().addingTimeInterval(seconds)
        while Date() < end {
            let line = finished
            if line != old, line.contains("/" + file) { sleep(1); return true }
            usleep(400_000)
        }
        return false
    }

    /// Opens an article the way a reader does, from its row in Latest.
    @discardableResult
    func openArticle(_ latest: String) -> Bool {
        tab("Latest").tap()
        sleep(1)
        // The tab bar keeps Home alive under Latest, and its bands and open card carry the same titles.
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS %@ AND NOT identifier BEGINSWITH 'band' AND identifier != 'Read' AND identifier != 'continue-reading'", latest)).firstMatch
        guard bring(row) else { fault("no row in Latest for \(latest)"); return false }
        row.tap()
        return waitShown()
    }

    func back() {
        let b = app.buttons["Back"].firstMatch
        guard b.waitForExistence(timeout: 8) else { return fault("no Back to press") }
        b.tap()
        sleep(1)
    }

    func openExperiment(_ title: String) -> Bool {
        tab("Experiments").tap()
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", title)).firstMatch
        guard bring(row) else { fault("no row for \(title)"); return false }
        row.tap()
        let up = app.staticTexts.matching(NSPredicate(format: "identifier == 'experiment-trace' AND label CONTAINS 'cover lifted'")).firstMatch
        let ok = up.waitForExistence(timeout: 40)
        sleep(1)
        return ok
    }
}
