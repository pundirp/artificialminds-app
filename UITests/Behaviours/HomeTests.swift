import XCTest

final class HomeTests: FingerCase {
    /// A tap on a closed card opens it in its place, a tap on its words opens the essay, and a swipe back returns to the
    /// card, still open.
    func testACardOpensAndItsWordsOpenTheEssay() {
        launch()
        let essay = Essay.likelyStory
        let card = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'band-' AND label == %@", essay.title)).firstMatch
        bring(card, "the card of \(essay.title)")
        tap(card, "the card of \(essay.title)")
        let read = app.buttons.matching(NSPredicate(format: "identifier == 'open-card-read' AND label CONTAINS %@", essay.title)).firstMatch
        appears(read, "the open card's way in, which names \(essay.title)")
        let words = any("open-card-line")
        bring(words, "the open card's words")
        tap(words, "the open card's words")
        pageShown(essay)
        XCTAssertTrue(pageWordsInSight().contains { $0.label.contains(essay.title) }, "the page opens with its title on the screen")
        leaveTheReader()
        appears(read, "the open card, after a swipe back")
    }

    /// The logo in the reader's bar goes Home in one step from the second article, with every card closed.
    func testTheLogoGoesHomeFromTheSecondArticleWithEveryCardClosed() {
        launch()
        // The cards are those that Home shows, however many essays there are. A closed list holds them all at once.
        func cards() -> Set<String> { Set(everything().map(\.id).filter { $0.hasPrefix("band-") && !$0.hasPrefix("band-title-") }) }
        let all = cards()
        XCTAssertGreaterThan(all.count, 1, "Home shows its cards")
        let card = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'band-' AND label == %@", Essay.talkingMachine.title)).firstMatch
        bring(card, "the card of \(Essay.talkingMachine.title)")
        tap(card, "the card of \(Essay.talkingMachine.title)")
        let read = app.buttons.matching(NSPredicate(format: "identifier == 'open-card-read' AND label CONTAINS %@", Essay.talkingMachine.title)).firstMatch
        appears(read, "the open card's Read")
        bring(read, "the open card's Read")
        tap(read, "the open card's Read")
        pageShown(.talkingMachine)
        let list = openMenu()
        loadMoreArticles(in: list)
        let tile = app.buttons["tile-" + Essay.law.id].firstMatch
        bring(tile, "the Menu's tile of the second article", in: list)
        tap(tile, "the Menu's tile of the second article")
        pageShown(.law)

        showTheBar()
        tap(app.readerLogo, "the logo in the reader's bar")
        goes(app.readerLogo, "the reader, after a tap on the logo")
        let top = any("band-1")
        until("Home's first card is on the screen and nothing covers it") { isInReach(top) }
        settledLook(readable)
        XCTAssertTrue(tab("Home").isSelected, "the logo leads to the Home tab")
        XCTAssertEqual(app.webViews.count, 0, "no article is left under Home")
        // An iPad always shows a card beside the list: the first one, when the reader has chosen none.
        XCTAssertEqual(cards(), all, "every card stands closed in the list, as before")
        if isPad { XCTAssertTrue(top.isSelected, "the first card shows beside the list, as on a new Home") }
        else { XCTAssertFalse(any("open-card-read").exists, "no card stands open") }
    }
}
