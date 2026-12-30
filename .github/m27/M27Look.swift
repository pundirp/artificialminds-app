import XCTest

// Scratch, never merge: pictures of each button at rest and under a finger.
final class M27Look: FingerCase {
    private let env = ProcessInfo.processInfo.environment
    private func write(_ name: String, _ image: UIImage) {
        guard let dir = env["M27_OUT"], let data = image.pngRepresentation() ?? image.pngData() else { return }
        try? data.write(to: URL(fileURLWithPath: "\(dir)/\(env["M27_TAG"] ?? "x")-\(name).png"))
    }
    private func shot(_ name: String) { write(name, XCUIScreen.main.screenshot().image) }

    /// At rest, and in the middle of a finger's rest on it. The finger slides off far away.
    private func both(_ e: XCUIElement, _ name: String) {
        guard e.waitForExistence(timeout: 20) else { print("M27 \(name): not there"); return shot("\(name)-missing") }
        let f = atRest(e)
        print("M27 \(name) \(env["M27_TAG"] ?? ""): \(f)")
        usleep(700_000); shot("\(name)-rest")
        let down = f.midY > window.midY
        let film = watching { drag((down ? -0.45 : 0.45) * readable.height, from: CGPoint(x: min(f.midX, f.minX + 120), y: f.midY), rest: 0.42) }
        // The frame that is least like the button at rest, while the finger was on it: before the page or the list moved.
        let first = look(f, in: film[0]), beside = CGRect(x: 0, y: 130, width: window.width, height: max(40, f.minY - 140)), still = look(beside, in: film[0])
        let best = film.filter { look(beside, in: $0).differs(from: still) < 0.001 }.max { look(f, in: $0).differs(from: first) < look(f, in: $1).differs(from: first) }
        write("\(name)-held", best ?? film[0])
        sleep(1)
    }

    func testReaderFails() {
        launch(.fresh, ["-uiTestingNetFail", "-uiTestingLateAddress", Self.site + Essay.attention.path])
        both(app.buttons["Try again"].firstMatch, "reader")
    }
    func testExperimentFails() {
        launch(.fresh, ["-uiTestingNetFail", "-uiTestingLateAddress", Self.site + "can-artificial-minds-feel/c03-two-reports.html"])
        both(app.buttons["Try again"].firstMatch, "experiment")
    }
    func testFirstVisit() {
        launch(.fresh, ["-uiTestingFirstLaunch", "-uiTestingWidgets"])
        both(app.buttons["Try again"].firstMatch, "first")
    }
    func testMessage() {
        launch()
        let list = openSettings(), row = buttons("Send a message").firstMatch
        for _ in 0..<4 where !row.isHittable { drag(-160, in: list); sleep(1) }
        row.tap()
        let send = app.buttons["Send"].firstMatch
        _ = send.waitForExistence(timeout: 10)
        for _ in 0..<6 where !(send.exists && window.insetBy(dx: 0, dy: 90).contains(send.frame)) { drag(-0.3 * window.height, in: isPad ? list : nil); sleep(1) }
        both(send, "message")
    }
    /// The page brings the thing to the middle by itself, once. The pages of before and after have the same names for them.
    private func page(_ path: String, _ selector: String, _ n: Int, _ label: String, _ name: String) -> XCUIElement? {
        launch(page: path, probe: "(function(){var e=document.querySelectorAll('\(selector)')[\(n)];if(e&&!window.__m27){window.__m27=1;e.scrollIntoView({block:'center',behavior:'instant'})}return e?Math.round(e.getBoundingClientRect().top):'none'})()")
        sleep(4)
        let all = app.webViews.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH[c] %@", label)).allElementsBoundByIndex.filter { window.insetBy(dx: 0, dy: 60).contains($0.frame) && $0.frame.height > 36 && $0.frame.height < 90 }
        guard let e = all.min(by: { abs($0.frame.midY - window.midY) < abs($1.frame.midY - window.midY) }) else { print("M27 \(name): not in sight"); shot("\(name)-missing"); return nil }
        return e
    }
    func testLikelyStory() {
        let path = Essay.likelyStory.path
        if let e = page(path, "[data-p=A]", 0, "Passage A", "choice") { both(e, "choice") }
        if let e = page(path, "[data-act=run]", 0, "Run Pangram", "pangram") { both(e, "pangram") }
        if let e = page(path, "[data-act=next]", 0, "Next move", "next") { both(e, "next") }
    }
    func testRow() {
        if let e = page(Essay.likelyStory.path, ".apx2-rowbtn", 2, "C", "row") { both(e, "row"); sleep(1); shot("row-closed"); e.tap(); sleep(1); shot("row-open") }
    }
    func testShare() {
        launch(page: Essay.likelyStory.path, probe: "(function(){var e=document.querySelector('.sp-endbtn');if(e&&!window.__m27){window.__m27=1;e.scrollIntoView({block:'center',behavior:'instant'})}return 1})()")
        sleep(4); both(app.pageShare, "share")
    }
    func testLargeText() {
        for size in ["XXXL", "AccessibilityXXXL"] {
            launch(.fresh, ["-uiTestingNetFail", "-uiTestingLateAddress", Self.site + Essay.attention.path], textSize: size)
            both(app.buttons["Try again"].firstMatch, "text\(size)")
        }
    }
    func testStill() {
        launch(.fresh, ["-uiTestingNetFail", "-uiTestingReduceMotion", "-uiTestingLateAddress", Self.site + Essay.attention.path])
        both(app.buttons["Try again"].firstMatch, "still")
    }
    func testHover() {
        guard isPad else { return }
        launch(.fresh, ["-uiTestingNetFail", "-uiTestingLateAddress", Self.site + Essay.attention.path])
        let e = app.buttons["Try again"].firstMatch
        _ = e.waitForExistence(timeout: 20); sleep(1); e.hover(); sleep(2); shot("hover")
        e.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.5)).hover(); sleep(2); shot("hover-2")
    }
}
private extension UIImage { func pngRepresentation() -> Data? { pngData() } }
