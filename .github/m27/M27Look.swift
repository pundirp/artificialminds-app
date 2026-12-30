import XCTest

// Scratch, never merge: pictures of the five experiments in the app, from the first screen to the last.
final class M27Look: FingerCase {
    private let env = ProcessInfo.processInfo.environment
    private var name5 = "", n = 0
    override func setUp() { super.setUp(); continueAfterFailure = true }
    private func write(_ name: String, _ image: UIImage) {
        guard let dir = env["M27_OUT"], let data = image.pngData() else { return }
        try? data.write(to: URL(fileURLWithPath: "\(dir)/\(name.filter { $0.isLetter || $0.isNumber || $0 == "-" }).png"))
    }
    private func shot(_ what: String, wait: UInt32 = 500_000) {
        usleep(wait); n += 1
        write("\(name5)-\(String(format: "%02d", n))-\(what)", XCUIScreen.main.screenshot().image)
    }
    override func record(_ issue: XCTIssue) { print("M27 \(name5) at \(n): \(issue.compactDescription.prefix(300))"); if app?.state == .runningForeground { shot("FAILED", wait: 0) }; super.record(issue) }
    private var page: XCUIElementQuery { app.webViews }
    private func press(_ label: String, _ pause: UInt32 = 900_000) {
        let b = page.descendants(matching: .any).matching(NSPredicate(format: "label == %@ AND elementType != 48", label)).firstMatch
        guard b.waitForExistence(timeout: 8) else { print("M27 \(name5): no \(label)"); shot("no-" + label.prefix(8)); return }
        if !(isInReach(b) && window.contains(b.frame)) { bring(b, label) }; tap(b, label); usleep(pause)
    }
    private func start(_ id: String, _ name: String, large: Bool = false) {
        name5 = name; n = 0
        launch(textSize: large ? "AccessibilityXXXL" : nil, environment: ["AM_PROBE": Self.probe])
        if env["M27_TURN"] == "1" { turn(.landscapeLeft) }
        openExperiment(id)
        if env["M27_OPEN"] == "1", let pose = NSClassFromString("AMLookPose") as? NSObject.Type { _ = pose.perform(NSSelectorFromString("pose:"), with: NSNumber(value: 180)); knownWindow = nil; print("M27 window \(window)") }
        shot("first", wait: 900_000)
    }
    private func ends(_ most: Int = 4) {
        shot("last")
        for i in 1...most { let was = settledLook(readable, most: 1); drag(-0.62 * readable.height); usleep(300_000); if settledLook(readable, most: 1).differs(from: was) < 0.0005 { break }; shot("last-\(i)", wait: 100_000) }
    }
    private func turnAndBack() { guard env["M27_TURN"] != "1", env["M27_OPEN"] != "1" else { return }; turn(.landscapeLeft); shot("turned"); turn(.portrait); shot("turned-back") }
    private static let probe = """
    (function () { var f = function (q) { var e = document.querySelector(q); if (!e) return null; var r = e.getBoundingClientRect(); return [r.left, r.top, r.right, r.bottom].map(Math.round); };
      var ring = document.getElementById('ring'), at = null;
      if (ring && ring.getAttribute('viewBox')) { var b = ring.getAttribute('viewBox').split(' ').map(Number), d = (ring.lastElementChild.getAttribute('d') || '').match(/[0-9.]+/g) || [0, 0], m = function (i) { var a = d.filter(function (_, k) { return k % 2 === i; }).map(Number); return (Math.min.apply(0, a) + Math.max.apply(0, a)) / 2; }, p = document.getElementById('pic').getBoundingClientRect(); at = [Math.round(p.x + (m(0) - b[0]) / b[2] * p.width), Math.round(p.y + (m(1) - b[1]) / b[3] * p.height)]; }
      return JSON.stringify({ iw: innerWidth, ih: innerHeight, sh: document.documentElement.scrollHeight, sw: document.documentElement.scrollWidth, y: Math.round(scrollY), black: f('#black .knob'), red: f('#red .knob'), full: f('#full'), ways: f('main .ways'), line: f('#line'), egg: at,
        pad: document.documentElement.style.getPropertyValue('--am-bottom'), calm: matchMedia('(prefers-reduced-motion: reduce)').matches, vv: window.visualViewport ? Math.round(visualViewport.height) : 0 }); })()
    """
    private func says(_ what: String) -> [String: Any] { let s = pageSays(); if let d = try? JSONSerialization.data(withJSONObject: s, options: .sortedKeys), let t = String(data: d, encoding: .utf8) { print("M27 \(name5) \(what): \(t)") }; return s }
    private var web: CGRect { app.webViews.containing(NSPredicate(format: "label == 'What does this mean?'")).firstMatch.frame }

    private func mirror(_ large: Bool = false) {
        start("mirror-search", large ? "c01L" : "c01", large: large); _ = says("first")
        press("Start"); shot("step1"); _ = says("step1")
        for (i, a) in ["Found it", "Can’t find it", "I’m not sure", "Behind my eyes", "Can’t find it", "A thought"].enumerated() { if i == 3 { shot("step4"); turnAndBack() }; press(a, 1_100_000); if i == 4 { shot("step6") } }
        shot("step7"); _ = says("step7")
        let field = page.textViews.firstMatch
        if field.waitForExistence(timeout: 5) { typeWords("i found a voice", into: field, "the box", pause: 1) }
        shot("keyboard"); _ = says("keyboard")
        press("See both lines", 1_300_000); ends()
        press("Your exact steps and answers", 1_200_000); shot("open-row"); drag(-0.5 * readable.height); shot("open-row-2")
    }
    func testC01() { mirror() }
    func testC01Large() { mirror(true) }
    func testC03() {
        start("human-or-machine", "c03"); press("Start", 1_200_000); shot("card"); _ = says("card")
        for i in 0..<8 { press(i % 2 == 0 ? "Human" : "Machine", 1_400_000); if i < 2 { shot("answer\(i)"); if i == 1 { turnAndBack() } }; press(i < 7 ? "Next" : "See results", 1_100_000) }
        ends()
    }
    func testC05() {
        start("grammar-trap", "c05"); _ = says("first")
        for (i, w) in ["It", "The lightning", "I", "I"].enumerated() { press("Lift out “\(w)”", 1_200_000); shot("out\(i)"); if i == 1 { turnAndBack() } }
        press("What does this mean?", 1_200_000); ends()
    }
    private func num(_ s: [String: Any], _ k: String) -> CGRect { let a = s[k] as? [CGFloat] ?? [0, 0, 0, 0]; return CGRect(x: a[0], y: a[1], width: a[2] - a[0], height: a[3] - a[1]).offsetBy(dx: web.minX, dy: web.minY) }
    private func light(_ large: Bool = false) {
        start("where-the-light-begins", large ? "c08L" : "c08", large: large)
        var s = says("first"); let b = num(s, "black"), f = num(s, "full"), r = num(s, "red")
        move(from: CGPoint(x: b.midX, y: b.midY), to: CGPoint(x: b.midX, y: b.midY + f.height * 0.5), speed: 500); shot("black"); s = says("black")
        move(from: CGPoint(x: r.midX, y: r.midY), to: CGPoint(x: r.midX, y: r.midY - f.height * 0.7), speed: 2800, hold: 0); shot("red-thrown"); s = says("red"); turnAndBack()
        s = says("both"); let r2 = num(s, "red"), b2 = num(s, "black")
        move(from: CGPoint(x: r2.midX, y: r2.midY), to: CGPoint(x: r2.midX, y: b2.midY), speed: 500); shot("one-place"); _ = says("one place")
        press("What does this mean?", 1_900_000); ends()
    }
    func testC08() { light() }
    func testC08Large() { light(true) }
    func testC09() {
        start("stitched-movie", "c09"); let calm = says("first")["calm"] as? Bool ?? false; press("Start", 2_600_000); shot("blinks", wait: 0); shot("blinks", wait: 90_000); _ = says("look")
        if calm { press("Show the other version", 2_600_000); shot("other") }
        press("Give me a hint", 1_200_000); shot("hint"); turnAndBack()
        let s = says("egg"), e = s["egg"] as? [CGFloat] ?? [0, 0], w = pageItems().first?.frame ?? .zero
        restOn(CGPoint(x: w.minX + e[0], y: w.minY + e[1])); shot("held-1.2s"); if !page.staticTexts.matching(NSPredicate(format: "label CONTAINS 'You found it'")).firstMatch.exists { tap(at: CGPoint(x: w.minX + e[0], y: w.minY + e[1])); print("M27 \(name5): a held finger does not count, a tap follows") } else { print("M27 \(name5): a held finger counts") }
        shot("found")
        press("Next picture", 2_600_000); shot("two"); press("Show me", 1_000_000); shot("two-shown"); press("Next picture", 2_600_000); shot("three"); press("Show me", 1_000_000)
        press("Next: Close the gaps", 1_000_000); shot("strips"); press("Close all the gaps", 2_000_000); shot("shut"); press("What does this mean?", 1_200_000); ends()
    }
    func testShareAndLand() {
        start("mirror-search", "way"); openThePanel5(); shot("share"); tap(any("share-close"), "Close"); sleep(1)
        let from = page.links.matching(NSPredicate(format: "label CONTAINS[c] 'From the essay'")).firstMatch; tap(from, "From the essay"); sleep(4); shot("essay-from-the-tab")
        goBack(); openExperiment("where-the-light-begins")
        let s = says("first"), b = num(s, "black"), f = num(s, "full"), r = num(s, "red")
        move(from: CGPoint(x: b.midX, y: b.midY), to: CGPoint(x: b.midX, y: b.midY + f.height * 0.3)); move(from: CGPoint(x: r.midX, y: r.midY), to: CGPoint(x: r.midX, y: r.midY - f.height * 0.2)); sleep(1)
        press("What does this mean?", 1_500_000); shot("end")
        let back = page.links["Back to the essay"].firstMatch; bring(back, "Back"); shot("end-foot"); tap(back, "Back"); sleep(4); shot("essay-s4-5")
    }
    private func openThePanel5() { tap(inFront(buttons("Share")), "Share"); sleep(2) }
}
