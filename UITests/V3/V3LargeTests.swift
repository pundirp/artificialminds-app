import XCTest

/// The largest text size, and the iPad on its side: Home, the menu, Search, Contents, one article.
@MainActor
final class V3LargeTests: V3Base {
    private func tour(_ name: String, _ extra: [String], side: Bool) {
        XCUIDevice.shared.orientation = side ? .landscapeLeft : .portrait
        open(nil, extra: extra); sleep(2)
        let left: CGFloat = isPad ? 0.2 : 0.5
        shot("\(name)-01-home"); scroll(0.45, x: left); shot("\(name)-02-home")
        homeLogo.tap(); sleep(2)
        openCard(3); shot("\(name)-03-card3")
        if isPad { scroll(0.4, x: 0.75) } else { scroll(0.4) }
        shot("\(name)-04-card3-foot"); homeLogo.tap(); sleep(2)
        openMenu(); shot("\(name)-05-menu")
        let f = app.textFields.firstMatch.frame
        let foot = isPad ? min(W.height - 20, f.maxY + 460) : W.height - 20
        for k in 6...7 { drag(f.midX, foot, f.midX, f.maxY + 30); shot("\(name)-0\(k)-menu") }
        let map = app.buttons["menu-map"].firstMatch
        check(bring(map, x: f.midX, top: f.maxY, foot: foot), "\(name): Full site map's row"); map.tap(); sleep(2); shot("\(name)-08-site-map")
        app.buttons["Close"].firstMatch.tap(); sleep(2)
        app.buttons["Search"].firstMatch.tap(); sleep(3); shot("\(name)-09-search-empty")
        search("memory"); shot("\(name)-10-search"); scroll(0.4); shot("\(name)-11-search")
        check(app.buttons["Done"].firstMatch.isHittable && app.buttons["Clear"].firstMatch.isHittable, "\(name): Done and Clear can be tapped")
        let row = app.buttons.matching(identifier: "search-row").firstMatch
        check(reach(row), "\(name): a result"); row.tap()
        if pageUp("\(name) result") { shot("\(name)-12-from-search"); logo.tap(); sleep(3) }
        openCard(8); any("open-card-line").tap()
        guard pageUp("\(name) article 8") else { return }
        shot("\(name)-13-article")
        let p = page(); check(num(p, "over") <= 0, "\(name): the page is no wider than the screen: \(num(p, "over"))")
        if !list.exists { barBack(); app.buttons["Contents"].firstMatch.tap(); sleep(2) }
        shot("\(name)-14-contents")
        let l = list.frame; drag(l.midX, l.maxY - 40, l.midX, l.minY + 40); shot("\(name)-15-contents")
        let r = app.buttons["contents-putting-it-together"].firstMatch
        check(bring(r, x: l.midX, top: l.minY, foot: min(l.maxY, W.height - 20)), "\(name): a row of Contents"); r.tap(); sleep(3); shot("\(name)-16-section")
        scroll(0.4); scroll(0.4); shot("\(name)-17-article")
        barBack(); app.buttons["Share"].firstMatch.tap(); sleep(1); shot("\(name)-18-share")
        let bs = app.buttons["Bluesky"].firstMatch; say("\(name): Bluesky \(bs.exists ? bs.frame : .zero) hittable \(bs.exists && bs.isHittable)")
        pt(6, W.height * 0.95).tap(); sleep(1)
        openMenu(); shot("\(name)-19-menu-over-article"); app.buttons["menu-top"].firstMatch.tap(); sleep(3)
        check(num(page(), "y") <= 0, "\(name): Back to top"); shot("\(name)-20-top")
        XCUIDevice.shared.orientation = .portrait
    }
    private let largest = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
    func testLargest() { tour("largest", largest, side: false) }
    func testSide() throws { try XCTSkipUnless(isPad, "iPad"); tour("side", [], side: true) }
    func testSideLargest() throws { try XCTSkipUnless(isPad, "iPad"); tour("side-largest", largest, side: true) }
}
