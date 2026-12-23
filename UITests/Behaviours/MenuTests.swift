import XCTest

final class MenuTests: FingerCase {
    /// A tap on an article in the Menu opens that article.
    func testAnArticleInTheMenuOpens() {
        launch()
        let list = openMenu(), tile = app.buttons["tile-" + Essay.toddler.id].firstMatch, what = "the Menu's tile of \(Essay.toddler.title)"
        bring(tile, what, in: list)
        tap(tile, what)
        pageShown(.toddler)
    }

    /// A finger that rests on an article and then scrolls the list opens nothing, however long it rested.
    func testAFingerThatRestsAndThenScrollsOpensNothing() {
        launch()
        let list = openMenu()
        var moved = 0
        for (rest, down) in [(0.1, true), (0.4, true), (0.8, false), (0.2, true), (0.5, false)] {
            // The article nearest the place where a thumb rests, low in the list or high in it.
            let thumb = list.minY + list.height * (down ? 0.75 : 0.3)
            let tiles = everything().filter { $0.id.hasPrefix("tile-") && list.contains($0.middle) }
            guard let under = tiles.min(by: { abs($0.middle.y - thumb) < abs($1.middle.y - thumb) }) else { return XCTFail("no article in the Menu's list") }
            drag((down ? -0.35 : 0.35) * list.height, in: list, from: under.middle, rest: rest, speed: 400)
            sleep(1)
            XCTAssertFalse(app.readerLogo.exists, "a finger that rested \(rest) seconds on '\(under.label)' and then scrolled opened an article")
            XCTAssertTrue(menuIsUp, "the Menu went away under a finger that rested \(rest) seconds and then scrolled")
            let now = app.buttons[under.id].firstMatch
            if !now.exists || abs(now.frame.midY - under.middle.y) > 20 { moved += 1 }
        }
        XCTAssertGreaterThanOrEqual(moved, 3, "the list follows the finger: it moved at \(moved) of 5 drags")
    }
}
