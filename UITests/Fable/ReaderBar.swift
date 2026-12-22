import XCTest

/// The reader's bar as the tests reach it. Since 22 December 2026 it holds the logo (Home, from any depth) and no Back;
/// one page back is a swipe in from the left edge, as a finger does it.
extension XCUIApplication {
    /// The logo in the bar of the reader or an experiment: there while either is up, and never on the tabs.
    var readerLogo: XCUIElement { buttons["reader-home"].firstMatch }

    /// One page back, or out of the reader from its first page.
    func readerSwipeBack() {
        let w = windows.firstMatch
        w.coordinate(withNormalizedOffset: CGVector(dx: 0, dy: 0.5)).withOffset(CGVector(dx: 3, dy: 0))
            .press(forDuration: 0.05, thenDragTo: w.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.5)))
        usleep(700_000)
    }
}
