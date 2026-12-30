import XCTest

// Scratch, never merge: pictures of the experiments' cards in Contents and in the Menu, and of the pages that changed.
final class M37Look: FingerCase {
    private let env = ProcessInfo.processInfo.environment
    private var name5 = "", n = 0
    override func setUp() { super.setUp(); continueAfterFailure = true }
    private func shot(_ what: String, wait: UInt32 = 700_000) {
        usleep(wait); n += 1
        guard let dir = env["M37_OUT"], let data = XCUIScreen.main.screenshot().image.pngData() else { return }
        let name = "\(name5)-\(String(format: "%02d", n))-\(what)".filter { $0.isLetter || $0.isNumber || $0 == "-" }
        try? data.write(to: URL(fileURLWithPath: "\(dir)/\(name).png"))
    }
    override func record(_ issue: XCTIssue) { print("M37 \(name5) at \(n): \(issue.compactDescription.prefix(300))"); if app?.state == .runningForeground { shot("FAILED", wait: 0) }; super.record(issue) }
    private func side() { if env["M37_TURN"] == "1" { turn(.landscapeLeft) } }
    private func contents(_ size: String?, _ name: String) {
        name5 = name; n = 0
        launch(page: Essay.searchMe.path, textSize: size)
        side()
        let list = openContents().frame.intersection(window)
        shot("opens")
        bring(app.buttons["contents-where-the-light-begins"].firstMatch, "the last card", in: list)
        shot("end")
        print("M37 \(name): \(Self.experimentIDs.map { app.buttons["contents-" + $0].firstMatch.frame })")
    }
    private func menu(_ size: String?, _ name: String) {
        name5 = name; n = 0
        launch(.fresh, textSize: size)
        side()
        let list = openMenu()
        shot("opens")
        bring(app.buttons["menu-where-the-light-begins"].firstMatch, "the last card", in: list)
        shot("end")
        print("M37 \(name): \(Self.experimentIDs.map { app.buttons["menu-" + $0].firstMatch.frame })")
    }
    func testContents() { contents(nil, "contents") }
    func testContentsLarge() { contents("XXXL", "contents-xxxl") }
    func testContentsLargest() { contents("AccessibilityXXXL", "contents-ax") }
    func testMenu() { menu(nil, "menu") }
    func testMenuLarge() { menu("XXXL", "menu-xxxl") }
    func testMenuLargest() { menu("AccessibilityXXXL", "menu-ax") }
    func testCard() {
        guard env["M37_TURN"] != "1" else { return }
        name5 = "c03"; n = 0
        launch(environment: ["AM_PROBE": Self.experiment])
        openExperiment("human-or-machine"); press(part: "start"); shot("card")
        press(part: "answer"); shot("author"); press(part: "on"); shot("next-card")
    }
    func testMovie() {
        name5 = "c09"; n = 0
        launch(environment: ["AM_PROBE": Self.experiment])
        openExperiment("stitched-movie"); shot("first"); press(part: "start"); shot("picture"); press(part: "show"); shot("answer")
    }
    func testLight() {
        name5 = "c08"; n = 0
        launch(environment: ["AM_PROBE": Self.experiment])
        openExperiment("where-the-light-begins"); shot("first"); carry("black", to: 5); shot("one"); carry("red", to: 6); shot("two"); press(part: "on"); shot("last")
    }
}
