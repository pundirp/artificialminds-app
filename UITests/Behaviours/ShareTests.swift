import XCTest

final class ShareTests: FingerCase {
    /// "Share this article" at an essay's end opens the choices, and Copy link there says at its end that the link is copied,
    /// for a few seconds. The system's own sheet stays shut. What was copied is the essay's address: pasted into
    /// the app's search field, it reads so.
    func testShareAtAnEssaysEndCopiesTheLinkAndSaysSo() {
        launch()
        openEssay(.finch)
        goToChapter("the-story-was-a-transformer-acted-out-in-a-country-house")
        let share = app.pageShare
        bring(share, "Share this article at the essay's end")
        tap(share, "Share this article")
        let copy = app.buttons["Copy link"].firstMatch
        appears(copy, "the choices of Share, with Copy link", within: 5)
        XCTAssertTrue(app.buttons["More options"].firstMatch.exists, "the choices end with More options")
        tap(copy, "Copy link")
        let said = app.staticTexts["Link copied"].firstMatch
        XCTAssertTrue(said.waitForExistence(timeout: 2), "the row says 'Link copied' after a tap")
        XCTAssertTrue(said.waitForNonExistence(timeout: 8), "and goes back to 'Copy link' alone")
        launch()                             // what was copied stays with the phone
        tap(inFront(buttons("Search")), "the Search button")
        let field = app.textFields["search-field"].firstMatch
        appears(field, "the search field")
        XCTAssertEqual(paste(into: field, "the search field"), Essay.finch.address, "the copied link is the essay's address")
    }
}
