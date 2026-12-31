import XCTest

// Scratch, never merge: real cold starts from the icon on the Home Screen, filmed from outside.
final class M55Film: XCTestCase {
    private let board = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    private let app = XCUIApplication()
    private let env = ProcessInfo.processInfo.environment
    private var pad: Bool { UIDevice.current.userInterfaceIdiom == .pad }
    private var tag: String { env["M55_TAG"] ?? "x" }
    private let essay = URL(string: "https://artificial-minds.org/did-ai-write-this/a-likely-story.html")!

    private func mark(_ what: String) { print(String(format: "M55 %@ %@ %.3f", tag, what, Date().timeIntervalSince1970)) }
    private func home() {
        XCUIDevice.shared.press(.home); sleep(2)
        if app.state == .runningForeground { board.activate(); sleep(2) }
    }
    private func swipe() {
        board.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.7))
            .press(forDuration: 0.05, thenDragTo: board.coordinate(withNormalizedOffset: CGVector(dx: 0.1, dy: 0.7)))
        sleep(2)
    }
    private func icon() -> XCUIElement? {
        for _ in 0..<5 {
            for i in board.icons.matching(identifier: "Artificial Minds").allElementsBoundByIndex where i.isHittable && i.frame.minX >= 0 && i.frame.maxX <= board.frame.maxX { return i }
            swipe()
        }
        return nil
    }
    private func tapTheIcon(_ what: String, seconds: UInt32) {
        guard let i = icon() else { mark("no-icon-\(what)"); return XCTFail("no icon") }
        sleep(1)
        let f = i.frame
        mark("\(what)-tap at \(Int(f.midX)),\(Int(f.midY)) of \(Int(board.frame.width))x\(Int(board.frame.height))")
        i.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.42)).tap()
        mark("\(what)-tapped")
        sleep(seconds)
    }
    private func quit() { home(); app.terminate(); sleep(1) }

    func testFilm() {
        continueAfterFailure = true
        for (n, what) in (env["M55_DO"] ?? "cold").split(separator: ",").map(String.init).enumerated() {
            switch what {
            case "cold": quit(); tapTheIcon("cold\(n)", seconds: 7)
            default: XCTFail("Unknown start")
            }
        }
    }
}
