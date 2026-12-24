import XCTest

/// The Menu as the tests reach it. Since 23 December 2026 it is the website's: Close beside the search field, then the rows of
/// what can be done, then the first articles, and "Load more", which brings the rest.
extension XCUIApplication {
    /// Load more, by a finger: all twelve articles. Nothing when they are there.
    func loadMenuArticles() {
        let more = buttons["menu-more"].firstMatch
        guard more.waitForExistence(timeout: 3) else { return }
        bringMenuRow(more)
        more.tap()
        XCTAssertTrue(more.waitForNonExistence(timeout: 5), "Load more goes")
    }

    /// Drags the Menu's list, from its middle, until `row` can be tapped. The Menu must be up. An article that is not in the
    /// first view comes with Load more.
    func bringMenuRow(_ row: XCUIElement) {
        let field = textFields.firstMatch
        _ = field.waitForExistence(timeout: 10)
        if !row.waitForExistence(timeout: 2) { loadMenuArticles() }
        let w = windows.firstMatch
        for _ in 0..<40 {   // at the largest text the twelve cards stand one under the other, about ten screens
            // On an iPad the sheet is a card about 660 points tall, which moves up while the keyboard shows.
            let top = field.frame.minY - 12
            let sheet = w.frame.width > 600 ? min(w.frame.maxY - top, top + 640) : w.frame.maxY
            let keys = keyboards.firstMatch
            let foot = keys.exists && keys.frame.minY > field.frame.maxY ? min(sheet, keys.frame.minY) : sheet
            if row.exists && row.isHittable && row.frame.maxY < foot - 8 { return }
            let up = !(row.exists && row.frame.maxY < field.frame.maxY)
            let from = w.coordinate(withNormalizedOffset: .zero)
                .withOffset(CGVector(dx: field.frame.midX, dy: field.frame.maxY + (foot - field.frame.maxY) * (up ? 0.75 : 0.35)))
            from.press(forDuration: 0.05, thenDragTo: from.withOffset(CGVector(dx: 0, dy: (foot - field.frame.maxY) * (up ? -0.5 : 0.4))),
                       withVelocity: .slow, thenHoldForDuration: 0.2)
        }
    }

    /// From the open Menu, the site map by its row.
    func openMenuSiteMap() {
        let map = buttons["menu-map"].firstMatch
        bringMenuRow(map)
        map.tap()
        XCTAssertTrue(buttons["menu-articles"].firstMatch.waitForExistence(timeout: 5), "the site map is shown")
    }
}
