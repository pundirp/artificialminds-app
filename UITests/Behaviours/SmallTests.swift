import XCTest

/// Scratch, never merge: what size the app's window has, before and after the test that makes it small, and how long a page is blank
/// after its process has ended.
final class SmallTests: FingerCase {
    private func size(_ what: String) {
        knownWindow = nil
        let w = window, s = XCUIScreen.main.screenshot().image.size
        say("WINDOW \(what): \(w) on a screen of \(s)")
        let a = XCTAttachment(image: XCUIScreen.main.screenshot().image, quality: .medium)
        a.name = what
        a.lifetime = .keepAlways
        add(a)
    }
    private func round(_ what: String) {
        launch()
        size("\(what), upright")
        turn(.landscapeLeft)
        size("\(what), on its side")
        turn(.portrait)
        size("\(what), upright again")
    }
    private func small() { launch(); makeTheWindowSmall() }

    /// The page's process ends two seconds after the page: the ink of the page every quarter of a second.
    func testA1Kill() { kill(1); XCTFail("the pictures are kept") }
    func testA2Kill() { kill(2) }
    func testA3Kill() { kill(3) }
    private func kill(_ n: Int) {
        launch(.fresh, ["-uiTestingKillWebOnce"])
        goTo("Latest")
        let row = app.buttons["latest-" + Essay.law.id].firstMatch
        bring(row, "the row")
        tap(row, "the row")
        articleShown("the Law")
        let began = Date(), part = pagePart
        var last = false, line: [String] = []
        while Date().timeIntervalSince(began) < 9 {
            let t = Date().timeIntervalSince(began), full = look(part).ink > Self.blankInk
            if line.isEmpty || full != last { line.append(String(format: "%.1f %@", t, full ? "drawn" : "blank")); size("\(Int(t * 10)) tenths, \(full ? "drawn" : "blank")") }
            last = full
            usleep(100_000)
        }
        say("KILL \(n): \(line)")
        let told = (any("reader-trace").label).components(separatedBy: "\n").filter { l in ["ready", "killing", "process ended", "painted", "cover lifted", "blank", "nudg", "finished", "state"].contains { l.contains($0) } }
        for l in told { say("KILL \(n) T \(l.prefix(140))") }
    }

    func testB1New() { round("new") }
    func testB2Small() { small() }
    func testB3After() { round("after the small window"); XCTFail("the pictures are kept") }
    func testB4AfterThat() { round("the next start") }
    /// The same, and the window is also filled on its side.
    func testB5SmallAgain() { small() }
    func testB6FilledOnItsSide() {
        launch()
        turn(.landscapeLeft)
        size("on its side, before it is filled")
        let s = XCUIScreen.main.screenshot().image.size, whole = CGRect(x: 0, y: 0, width: max(s.width, s.height), height: min(s.width, s.height))
        fillTheScreen(whole, file: #filePath, line: #line)
        size("on its side, filled")
    }
    func testB7After() { round("after both were filled") }
    func testB8AfterThat() { round("and the next start") }
}
