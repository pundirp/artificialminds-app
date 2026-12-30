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
        let film = watching { drag((down ? -0.45 : 0.45) * readable.height, from: CGPoint(x: min(f.midX, f.minX + 120), y: f.midY), rest: 1.6) }
        if film.count > 3 { write("\(name)-held", film[Int(Double(film.count) * 0.55)]) }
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
        bring(row, "Send a message", in: list); tap(row, "Send a message")
        let send = app.buttons["Send"].firstMatch
        _ = send.waitForExistence(timeout: 10)
        for _ in 0..<6 where !(send.exists && window.insetBy(dx: 0, dy: 90).contains(send.frame)) { drag(-0.5 * window.height) ; sleep(1) }
        both(send, "message")
    }
    func testLikelyStory() {
        launch(page: Essay.likelyStory.path)
        closeTheColumn()
        for (n, name) in ["Passage A", "Run Pangram on Passage A", "Next move"].enumerated() {
            let b = app.webViews.buttons[name].firstMatch
            bring(b, name); both(b, "likely\(n)")
        }
        let row = app.webViews.buttons.matching(NSPredicate(format: "label BEGINSWITH 'A' AND label CONTAINS[c] 'detector'")).firstMatch
        let any = row.exists ? row : app.webViews.buttons.matching(NSPredicate(format: "label MATCHES '^[A-Z][ ,.].*'")).firstMatch
        print("M27 rows: \(app.webViews.buttons.allElementsBoundByIndex.suffix(14).map(\.label))")
        bring(any, "a row"); both(any, "row")
        tap(any, "a row"); sleep(1); shot("row-open")
        let share = app.pageShare
        tap(any, "a row"); sleep(1)
        bring(share, "Share this article"); both(share, "share")
    }
    func testAbout() {
        launch(page: "about/about.html")
        let send = app.webViews.buttons["Send"].firstMatch
        bring(send, "Send"); both(send, "about")
    }
}
private extension UIImage { func pngRepresentation() -> Data? { pngData() } }
