import XCTest

final class ShareTests: FingerCase {
    /// "Share this article" at an essay's end opens the choices, and Copy link there says that the link is copied, then
    /// goes back to its own words. The system's own sheet stays shut. What was copied is the essay's address: pasted into
    /// the app's search field, it reads so.
    func testShareAtAnEssaysEndCopiesTheLinkAndSaysSo() {
        launch()
        openEssay(.finch)
        goToChapter("the-story-was-a-transformer-acted-out-in-a-country-house")
        let share = app.webViews.buttons["Share this article"].firstMatch
        bring(share, "Share this article at the essay's end")
        tap(share, "Share this article")
        let copy = app.buttons["Copy link"].firstMatch
        appears(copy, "the choices of Share, with Copy link", within: 5)
        XCTAssertTrue(app.buttons["More options"].firstMatch.exists, "the choices end with More options")
        tap(copy, "Copy link")
        XCTAssertTrue(app.buttons["Link copied"].firstMatch.waitForExistence(timeout: 2), "the row says 'Link copied' after a tap")
        XCTAssertTrue(copy.waitForExistence(timeout: 6), "and goes back to 'Copy link'")
        launch()                             // what was copied stays with the phone
        tap(inFront(buttons("Search")), "the Search button")
        let field = app.textFields["search-field"].firstMatch
        appears(field, "the search field")
        XCTAssertEqual(paste(into: field, "the search field"), Essay.finch.address, "the copied link is the essay's address")
    }
}
