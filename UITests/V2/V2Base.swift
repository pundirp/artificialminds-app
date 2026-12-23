import XCTest
import UIKit

/// The independent check of main cb65cb7 (verify-main-1223-v2). Test tools only, never merged. A check that fails is
/// printed as "V2|... FAIL" and the test goes on, so one run shows everything.
@MainActor
class V2Base: XCTestCase {
    var app: XCUIApplication!
    var isPad: Bool { UIDevice.current.userInterfaceIdiom == .pad }
    var env: [String: String] { ProcessInfo.processInfo.environment }
    var W: CGRect { app.windows.firstMatch.frame }

    override func setUp() async throws {
        continueAfterFailure = true
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication()
    }
    override func tearDown() async throws { XCUIDevice.shared.orientation = .portrait }

    static let quiet = ["-uiTesting", "-uiTestingOffline", "-uiTestingFreshFolder", "-uiTestingForgetPlace", "-latestLastVisit", "", "-introDismissed", "YES"]

    func start(_ args: [String]) {
        app.launchArguments = args
        app.launch()
        check(tab("Home").waitForExistence(timeout: 60), "launched")
        sleep(2)
    }

    func say(_ t: String) { print("V2|\(name.split(separator: " ").last ?? "")|" + t.replacingOccurrences(of: "\n", with: " / ").prefix(700)) }
    func check(_ ok: Bool, _ what: String) {
        say((ok ? "PASS " : "FAIL ") + what)
        XCTAssertTrue(ok, what)
    }
    func shot(_ n: String) {
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = "v2-" + n
        a.lifetime = .keepAlways
        add(a)
    }

    func any(_ id: String) -> XCUIElement { app.descendants(matching: .any).matching(identifier: id).firstMatch }
    func tab(_ n: String) -> XCUIElement {
        let b = app.tabBars.buttons[n]
        return b.exists ? b.firstMatch : app.buttons[n].firstMatch
    }
    func button(_ words: String) -> XCUIElement { app.buttons.matching(NSPredicate(format: "label CONTAINS %@", words)).firstMatch }
    var logo: XCUIElement { app.buttons["reader-home"].firstMatch }
    var homeLogo: XCUIElement { app.buttons["bar-title"].firstMatch }

    func pt(_ x: CGFloat, _ y: CGFloat) -> XCUICoordinate { app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: x, dy: y)) }
    func drag(_ x0: CGFloat, _ y0: CGFloat, _ x1: CGFloat, _ y1: CGFloat, hold: Double = 0.15) {
        pt(x0, y0).press(forDuration: 0.05, thenDragTo: pt(x1, y1), withVelocity: .default, thenHoldForDuration: hold)
        usleep(500_000)
    }
    /// Scrolls the thing in the middle of the screen up by a share of the height.
    func scroll(_ share: CGFloat, x: CGFloat = 0.5) {
        let w = W, y = share > 0 ? 0.78 : 0.3
        drag(w.width * x, w.height * y, w.width * x, w.height * (y - share))
    }
    func edgeBack(from x: CGFloat = 4) {
        let w = W
        pt(x, w.height * 0.55).press(forDuration: 0.05, thenDragTo: pt(w.width * 0.7, w.height * 0.55))
        sleep(2)
    }
    func reach(_ e: XCUIElement, x: CGFloat = 0.5, _ most: Int = 25) -> Bool {
        for _ in 0..<most {
            if e.exists && e.isHittable && e.frame.maxY < W.height - 80 && e.frame.minY > 60 { return true }
            scroll(0.35, x: x)
        }
        return e.exists && e.isHittable
    }

    func openCard(_ n: Int) {
        let b = any("band-\(n)")
        check(reach(b, x: isPad ? 0.2 : 0.5), "band \(n) reached")
        b.tap()
        sleep(2)
    }
    var cardsClosed: Bool {
        guard (1...12).allSatisfy({ any("band-\($0)").exists }) else { return false }
        if isPad { return any("home-intro").exists && (2...12).allSatisfy { !any("band-\($0)").isSelected } }
        return !any("open-card-line").exists
    }
    /// The page is there: the reader's trace says its cover has lifted.
    @discardableResult func pageUp(_ what: String) -> Bool {
        let t = app.staticTexts.matching(NSPredicate(format: "identifier == 'reader-trace' AND label CONTAINS 'cover lifted'")).firstMatch
        let ok = logo.waitForExistence(timeout: 20) && t.waitForExistence(timeout: 40)
        check(ok, "\(what): the article is up")
        sleep(1)
        return ok
    }
    func homeNow(_ what: String) {
        let gone = logo.waitForNonExistence(timeout: 8)
        sleep(2)
        shot(what)
        check(gone, "\(what): one tap closed everything over Home")
        check(tab("Home").isSelected && any("band-1").isHittable, "\(what): Home is shown at its first card")
        check(cardsClosed, "\(what): every card is closed")
        check(!app.textFields["search-field"].exists && !any("settings-title").exists && app.webViews.count == 0, "\(what): nothing left over Home")
    }
    /// The words at the top of the page now, and where they stand.
    func topWords() -> (String, CGFloat)? {
        guard let web = try? app.webViews.firstMatch.snapshot() else { return nil }
        var best: (String, CGFloat)?
        let low = logo.exists ? logo.frame.maxY + 8 : 70, high = W.height - 60
        func walk(_ s: XCUIElementSnapshot) {
            if s.elementType == .staticText, s.label.count > 24, s.frame.minY >= low, s.frame.minY < high, s.frame.width > 40,
               best == nil || s.frame.minY < best!.1 { best = (String(s.label.prefix(60)), s.frame.minY) }
            s.children.forEach(walk)
        }
        walk(web)
        return best
    }
    /// Every button on the screen as VoiceOver names it, from one picture of the tree (elements that go meanwhile cannot fail it).
    func buttons(_ what: String) {
        let w = W
        var all: [String] = []
        func walk(_ s: XCUIElementSnapshot) {
            let f = s.frame
            if s.elementType == .button, f.intersects(w), !f.isEmpty { all.append("\(s.label.prefix(30)) [\(Int(f.minX)),\(Int(f.minY)) \(Int(f.width))x\(Int(f.height))]") }
            s.children.forEach(walk)
        }
        if let tree = try? app.snapshot() { walk(tree) }
        say("\(what) buttons: " + all.prefix(30).joined(separator: "; "))
    }
}
