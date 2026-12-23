import XCTest

/// The reader's bar as the tests reach it. Since 22 December 2026 it holds the logo (Home, from any depth) and no Back;
/// one page back is a swipe in from the left edge, as a finger does it.
extension XCUIApplication {
    /// The logo in the bar of the reader or an experiment: there while either is up, and never on the tabs.
    var readerLogo: XCUIElement { buttons["reader-home"].firstMatch }

    /// "Share this article" at the page's own end. The website marks it as one that opens a dialog, so it is not a plain
    /// button to the system.
    var pageShare: XCUIElement {
        webViews.descendants(matching: .any).matching(NSPredicate(format: "label ==[c] 'Share this article'")).firstMatch
    }

    /// One page back, or out of the reader from its first page.
    func readerSwipeBack() {
        let w = windows.firstMatch
        w.coordinate(withNormalizedOffset: CGVector(dx: 0, dy: 0.5)).withOffset(CGVector(dx: 3, dy: 0))
            .press(forDuration: 0.05, thenDragTo: w.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.5)))
        usleep(700_000)
    }

    /// The bar after reading on has sent it away: a small slow drag down on the page brings it back.
    func readerBarBack() {
        guard !(readerLogo.exists && readerLogo.isHittable) else { return }
        let a = webViews.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.4))
        a.press(forDuration: 0.05, thenDragTo: a.withOffset(CGVector(dx: 0, dy: 40)), withVelocity: .slow, thenHoldForDuration: 0.2)
        _ = readerLogo.wait(for: \.isHittable, toEqual: true, timeout: 3)
    }

    /// The system's sheet from the reader's Share: it is the last row of the site's panel, which stays under it.
    func tapShareForTheSystemSheet() {
        readerBarBack()
        let more = buttons["More options"].firstMatch
        if !more.exists { buttons["Share"].firstMatch.tap() }
        if more.waitForExistence(timeout: 3) { more.tap() }
    }
}
