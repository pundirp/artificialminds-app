import XCTest
import UIKit

/// The independent check of main 63d02f39 (verify-main-1223-v3). Test tools only, never merged. A check that fails is
/// printed as "V3|... FAIL" and the test goes on, so one run shows everything.
@MainActor
class V3Base: XCTestCase {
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

    func say(_ t: String) { print("V3|\(name.split(separator: " ").last ?? "")|" + t.replacingOccurrences(of: "\n", with: " / ").prefix(700)) }
    func check(_ ok: Bool, _ what: String) {
        say((ok ? "PASS " : "FAIL ") + what)
        XCTAssertTrue(ok, what)
    }
    func shot(_ n: String) {
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = "v3-" + n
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

    // MARK: The page as it stands (AM_PROBE)

    static func probe(section: String = "none", more: String = "0") -> String { """
    (function(){
      function r(e){ if(!e) return null; var b=e.getBoundingClientRect(); return [Math.round(b.top),Math.round(b.height)]; }
      function n(s){ return [].filter.call(document.querySelectorAll(s),function(e){ var b=e.getBoundingClientRect(), c=getComputedStyle(e); return b.width>0&&b.height>0&&c.visibility!=='hidden'&&+c.opacity>0; }).length; }
      var t=document.querySelector('[data-am-tint]');
      return JSON.stringify({ y:Math.round(scrollY), h:document.documentElement.scrollHeight, vh:innerHeight, over:document.documentElement.scrollWidth-innerWidth,
        sec:r(document.getElementById('\(section)')), tint:r(t), words:t?t.textContent.replace(/\\s+/g,' ').trim().slice(0,90):'',
        bar:n('.am-band, #am-mini, #site-menu, .runhead'), cr:n('nav.cr'), share:n('#share-panel, .sp-end'), more:\(more) });
    })()
    """ }

    /// Opens the app at Home, or at an address of the site.
    func open(_ path: String?, section: String = "none", more: String = "0", extra: [String] = [], column: Bool = false) {
        app = XCUIApplication()
        app.launchEnvironment["AM_PROBE"] = Self.probe(section: section, more: more)
        app.launchArguments = Self.quiet + extra + (path.map { ["-uiTestingLateAddress", "https://artificial-minds.org/" + $0] } ?? [])
        app.launch()
        guard path != nil else { check(tab("Home").waitForExistence(timeout: 60), "launched"); sleep(2); return }
        let t = app.staticTexts.matching(NSPredicate(format: "identifier ENDSWITH '-trace' AND label CONTAINS 'cover lifted'")).firstMatch
        check(t.waitForExistence(timeout: 60), "\(path!) is up")
        sleep(3)
        if !column { closeColumn() }
    }
    var list: XCUIElement { app.scrollViews["contents-list"].firstMatch }
    func closeColumn() { if isPad, list.exists { app.buttons["Contents"].firstMatch.tap(); sleep(1) } }

    /// The page's numbers once they rest.
    func page() -> [String: Any] {
        var last = "", same = 0
        for _ in 0..<16 {
            usleep(600_000)
            let t = app.staticTexts.matching(NSPredicate(format: "identifier ENDSWITH '-trace-tail'")).firstMatch
            let line = (t.exists ? t.label : "").components(separatedBy: "\n").last { $0.contains("PROBE {") } ?? ""
            same = !line.isEmpty && line == last ? same + 1 : 0
            last = line
            if same == 1 { break }
        }
        guard let at = last.range(of: "PROBE ") else { return [:] }
        return ((try? JSONSerialization.jsonObject(with: Data(last[at.upperBound...].utf8))) as? [String: Any]) ?? [:]
    }
    func num(_ d: [String: Any], _ k: String) -> Int { (d[k] as? NSNumber)?.intValue ?? -9999 }
    func top(_ d: [String: Any], _ k: String) -> Int { (d[k] as? [NSNumber])?.first?.intValue ?? -9999 }

    var barShown: Bool { logo.exists && logo.frame.height > 10 && logo.frame.minY >= 0 && logo.isHittable }
    func barBack() { for _ in 0..<3 where !barShown { drag(W.midX, W.height * 0.35, W.midX, W.height * 0.35 + 50, hold: 0.3) } }
    func openMenu() {
        barBack()
        app.buttons["Menu"].firstMatch.tap()
        check(app.buttons["menu-settings"].firstMatch.waitForExistence(timeout: 10), "the menu is up")
        sleep(1)
    }
    /// Drags inside a list until the row can be tapped.
    func bring(_ e: XCUIElement, x: CGFloat, top: CGFloat, foot: CGFloat, _ most: Int = 30) -> Bool {
        for _ in 0..<most {
            if e.exists, e.isHittable, e.frame.minY >= top, min(e.frame.maxY, e.frame.minY + 60) <= foot { return true }
            let up = !(e.exists && e.frame.height > 0 && e.frame.minY < top)
            let span = (foot - top) * 0.55
            drag(x, up ? foot - 20 : top + 20, x, up ? foot - 20 - span : top + 20 + span, hold: 0.2)
        }
        return e.exists && e.isHittable
    }
    func search(_ words: String) {
        let field = app.textFields["search-field"].firstMatch
        check(field.waitForExistence(timeout: 10), "the search is up")
        sleep(1); field.tap()
        if app.buttons["Clear"].firstMatch.exists { app.buttons["Clear"].firstMatch.tap() }
        field.typeText(words + "\n"); sleep(2)
    }
}
