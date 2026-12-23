import XCTest

final class ShareTests: FingerCase {
    /// Copy link at an essay's end says that the link is copied, then goes back to its own words.
    func testCopyLinkSaysThatItCopied() {
        launch()
        openEssay(.finch)
        goToChapter("the-story-was-a-transformer-acted-out-in-a-country-house")
        let copy = app.webViews.buttons["Copy link"].firstMatch
        bring(copy, "Copy link at the essay's end")
        tap(copy, "Copy link")
        XCTAssertTrue(app.webViews.buttons["Link copied"].firstMatch.waitForExistence(timeout: 2), "the button says 'Link copied' after a tap")
        XCTAssertTrue(copy.waitForExistence(timeout: 6), "and goes back to 'Copy link'")
    }
}
