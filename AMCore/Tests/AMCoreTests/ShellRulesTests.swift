import XCTest
@testable import AMCore

/// Continue reading shows the essay most recently read for a meaningful time and not finished (the owner's finding 6,
/// Duet's B10). Times are seconds on one clock, as the app hands them over.
final class ContinueReadingRuleTests: XCTestCase {
    private let router = LinkRouter(index: Fixture.index)
    private var book = PlaceBook()

    private func essay(_ id: String) -> Piece { Fixture.index.pieces.first { $0.id == id }! }
    private func at(_ t: TimeInterval) -> Date { Date(timeIntervalSince1970: 1_000_000 + t) }
    private var strip: String? { book.continueReading(router: router)?.piece.id }
    private func scroll(_ id: String, to progress: Double, at t: TimeInterval, inBack: Bool = false, atEnd: Bool? = nil) {
        var place = ReadingPlace(url: SiteURL.key(essay(id).url), pageHash: "h", key: "k\(progress)", path: [1], quote: "q",
                               headingID: nil, fraction: 0, progress: progress, inBack: inBack, savedAt: at(t))
        place.atEnd = atEnd
        book.save(place)
    }
    /// Opens an essay, scrolls every ten seconds between two places, and closes it.
    private func read(_ id: String, from a: Double = 0, to b: Double, start: TimeInterval, seconds: TimeInterval) {
        book.opened(essay(id), at: at(start))
        let n = max(1, Int(seconds / 10))
        for i in 1...n { scroll(id, to: a + (b - a) * Double(i) / Double(n), at: start + seconds * Double(i) / Double(n)) }
        book.closed(at: at(start + seconds))
    }

    func testAGlanceFromSearchDoesNotTakeTheStrip() {
        read("3", to: 0.4, start: 0, seconds: 120)
        book.opened(essay("4"), at: at(200))
        scroll("4", to: 0.88, at: 201)
        XCTAssertEqual(strip, "3", "also while the glance is on screen")
        book.closed(atLine: true, at: at(210))
        XCTAssertEqual(strip, "3")
        XCTAssertEqual(book.continueReading(router: router)?.place.progress ?? 0, 0.4, accuracy: 0.0001)
        XCTAssertNil(book.place(for: essay("4").url), "the glanced essay opens at its start, not at the line of the search")
    }

    /// Duet's third walk, N1: a search result looked at for two seconds, then the same essay from the Menu: it opened at
    /// its Conclusion.
    func testAVisitTooShortToReadLeavesNoPlace() {
        // The page can post its landing before it is said to be open, and once more while it slides away.
        scroll("4", to: 0.88, at: 0); book.opened(essay("4"), at: at(0.2)); scroll("4", to: 0.88, at: 1)
        book.closed(atLine: true, at: at(2)); scroll("4", to: 0.88, at: 2.3)
        XCTAssertNil(book.place(for: essay("4").url))
        XCTAssertEqual(strip, "4", "it is still the essay opened last")
        // Opened from a list, moved by one flick and left at once.
        book.opened(essay("5"), at: at(10)); scroll("5", to: 0.3, at: 11); book.closed(at: at(12))
        XCTAssertNil(book.place(for: essay("5").url))
        // Covered by a page it links to, it is still open: Back returns to it.
        book.opened(essay("5"), at: at(20)); scroll("5", to: 0.3, at: 21); book.closed(covered: true, at: at(22))
        XCTAssertEqual(book.place(for: essay("5").url)?.progress, 0.3)
        // Read for a while: the place is where the reader was.
        book.opened(essay("3"), at: at(30)); scroll("3", to: 0.3, at: 36); book.closed(at: at(38))
        XCTAssertEqual(book.place(for: essay("3").url)?.progress, 0.3)
        // A result read for longer than a glance is a place of its own.
        book.opened(essay("4"), at: at(100)); scroll("4", to: 0.88, at: 101); book.closed(atLine: true, at: at(125))
        XCTAssertEqual(book.place(for: essay("4").url)?.progress, 0.88)
    }

    /// The place kept before a glance comes back, also when that essay was never read for long.
    func testAGlanceGivesBackThePlaceOfAShortReading() {
        book.opened(essay("4"), at: at(0)); scroll("4", to: 0.2, at: 8); book.closed(at: at(10))
        book.opened(essay("4"), at: at(50)); scroll("4", to: 0.88, at: 51); book.closed(atLine: true, at: at(53))
        XCTAssertEqual(book.place(for: essay("4").url)?.progress, 0.2)
    }

    func testReadingTheSecondEssayTakesTheStrip() {
        read("3", to: 0.4, start: 0, seconds: 120)
        read("4", to: 0.3, start: 200, seconds: 40)
        XCTAssertEqual(strip, "4")
        read("3", from: 0.4, to: 0.45, start: 300, seconds: 30)
        XCTAssertEqual(strip, "3")
    }

    func testReadingWithoutScrollingCounts() {
        read("3", to: 0.4, start: 0, seconds: 120)
        book.opened(essay("4"), at: at(200))
        book.closed(at: at(200 + PlaceBook.meaningfulSeconds + 1))
        XCTAssertEqual(strip, "4")
        XCTAssertEqual(book.continueReading(router: router)?.place.progress, 0)
    }

    private var offer: String? { book.strip(router: router).map { ($0.isNext ? "next " : "") + $0.piece.id } }

    /// The owner's decision of 22 December: Home always shows the strip.
    func testAfterFinishingTheStripOffersTheOlderUnfinishedEssay() {
        read("4", to: 0.5, start: 0, seconds: 60)
        read("5", to: 0.3, start: 100, seconds: 60)
        XCTAssertEqual(offer, "5")
        read("3", to: 1, start: 200, seconds: 100)
        XCTAssertEqual(offer, "5", "the most recent other unfinished essay")
        read("5", from: 0.3, to: 1, start: 400, seconds: 60)
        XCTAssertEqual(offer, "4")
    }

    func testWithNothingUnfinishedTheStripOffersTheNextUnopened() {
        let order = Fixture.index.pieces.filter { $0.kind == .essay && $0.status.isShown }.map(\.id)
        let at3 = order.firstIndex(of: "3")!
        XCTAssertEqual(offer, "next " + order[0], "a first launch: the first essay of the site's order")
        // The one after essay 3 was glanced at from a search, so it has been opened: the one after that is next.
        book.opened(essay(order[at3 + 1]), at: at(0)); scroll(order[at3 + 1], to: 0.5, at: 2); book.closed(atLine: true, at: at(5))
        read("3", to: 1, start: 10, seconds: 100)
        XCTAssertNil(strip, "nothing read is unfinished")
        XCTAssertEqual(offer, "next " + order[at3 + 2], "never the essay glanced at")
        // The last essay of the order finished: round to the first unopened.
        read(order.last!, to: 1, start: 200, seconds: 60)
        XCTAssertEqual(offer, "next " + order.first { $0 != "3" && $0 != order[at3 + 1] }!)
    }

    func testTheStripShowsUntilEveryEssayIsFinished() {
        let order = Fixture.index.pieces.filter { $0.kind == .essay && $0.status.isShown }.map(\.id)
        for (i, id) in order.enumerated() {
            XCTAssertNotNil(offer, "before essay \(id)")
            if i == 0 { book.opened(essay(id), at: at(0)); scroll(id, to: 0.2, at: 1); book.closed(at: at(3)) }
            else { read(id, to: 1, start: Double(i) * 1000, seconds: 60) }
        }
        XCTAssertEqual(offer, order[0], "the one only glanced at is the last left")
        read(order[0], to: 1, start: 90_000, seconds: 60)
        XCTAssertEqual(offer, "next " + order[1], "every essay is finished: round again, after the last one")
        read(order[1], to: 0.1, start: 95_000, seconds: 60)
        XCTAssertEqual(offer, order[1], "and read again it is the essay to go on with")
    }

    func testFinishedHoldsAfterALookBackAndEndsWithANewStart() {
        book.opened(essay("3"), at: at(0))
        scroll("3", to: 0.6, at: 40); scroll("3", to: 0.99, at: 80); scroll("3", to: 0.7, at: 85)
        book.closed(at: at(90))
        XCTAssertNil(strip)
        read("3", to: 0.2, start: 200, seconds: 60)
        XCTAssertEqual(strip, "3", "read again from the start")
    }

    /// With the appendix open the text can end near the middle of the page.
    func testTheEndOfTheTextFinishesWhateverComesAfterIt() {
        read("4", to: 0.3, start: 0, seconds: 60)
        book.opened(essay("3"), at: at(100))
        scroll("3", to: 0.2, at: 130, atEnd: false); scroll("3", to: 0.41, at: 160, atEnd: false)
        book.closed(at: at(170))
        XCTAssertEqual(strip, "3", "not yet at the end of the text")
        book.opened(essay("3"), at: at(200))
        scroll("3", to: 0.44, at: 230, atEnd: true)
        scroll("3", to: 0.4, at: 235, atEnd: false)   // a look back
        book.closed(at: at(240))
        XCTAssertEqual(strip, "4", "finished at 44 percent of the page: the older unfinished essay is offered")
        // Started again from the top.
        book.opened(essay("3"), at: at(300)); scroll("3", to: 0.05, at: 330, atEnd: false); book.closed(at: at(340))
        XCTAssertEqual(strip, "3")
        // A page that says its text goes on is not finished, however far down it is.
        book.opened(essay("5"), at: at(400)); scroll("5", to: 0.96, at: 430, atEnd: false); book.closed(at: at(440))
        XCTAssertEqual(strip, "5")
    }

    /// The last of the text of an essay with an appendix sits well before the end of its page.
    func testScrollingIntoTheAppendixFinishes() {
        book.opened(essay("3"), at: at(0))
        scroll("3", to: 0.4, at: 30); scroll("3", to: 0.74, at: 60); scroll("3", to: 0.78, at: 70, inBack: true)
        book.closed(at: at(80))
        XCTAssertNil(strip)
        // A jump there from Contents is not the end of a reading.
        book.opened(essay("4"), at: at(100))
        scroll("4", to: 0.3, at: 130); scroll("4", to: 0.8, at: 140, inBack: true)
        book.closed(at: at(150))
        XCTAssertEqual(strip, "4")
        XCTAssertEqual(book.continueReading(router: router)?.place.progress, 0.3)
    }

    /// With the sources open one fast throw goes from the middle of the essay past its end, and comes to rest among them. The page tells no
    /// place on the way, and says at rest that the end was passed.
    func testAThrowPastTheEndIntoAnOpenPartFinishes() {
        read("4", to: 0.3, start: 0, seconds: 60)
        book.opened(essay("3"), at: at(100))
        scroll("3", to: 0.5, at: 130, atEnd: false); scroll("3", to: 0.8, at: 132, inBack: true, atEnd: true)
        book.closed(at: at(140))
        XCTAssertEqual(strip, "4", "read to its end: the older unfinished essay is offered")
        XCTAssertEqual(book.place(for: essay("3").url)?.progress, 0.5, "the place stays in the essay's own text")
        // A look back up keeps it finished, and a new start ends that.
        book.opened(essay("3"), at: at(200)); scroll("3", to: 0.4, at: 230, atEnd: false); book.closed(at: at(240))
        XCTAssertEqual(strip, "4")
        book.opened(essay("3"), at: at(300)); scroll("3", to: 0.1, at: 330, atEnd: false); book.closed(at: at(340))
        XCTAssertEqual(strip, "3")
    }

    /// Contents, Sources, from the last chapter: the page says that the text's end was not read, however near the sources lie.
    func testALookAtTheSourcesFromTheLastChapterDoesNotFinish() {
        book.opened(essay("4"), at: at(0))
        scroll("4", to: 0.92, at: 30, atEnd: false); scroll("4", to: 0.97, at: 40, inBack: true, atEnd: false)
        book.closed(at: at(50))
        XCTAssertEqual(strip, "4")
        XCTAssertEqual(book.place(for: essay("4").url)?.progress, 0.92)
    }

    /// Opened from a list, and the sources looked at by Contents before a line was read.
    func testAnEssayWithOnlyALookAtItsSourcesOpensAtItsStart() {
        book.opened(essay("4"), at: at(0)); scroll("4", to: 0.97, at: 5, inBack: true, atEnd: false)
        book.closed(covered: true, at: at(30))
        XCTAssertEqual(book.place(for: essay("4").url)?.progress, 0.97, "under the page that a source links to it stays where it was")
        book = PlaceBook()
        book.opened(essay("4"), at: at(0)); scroll("4", to: 0.97, at: 5, inBack: true, atEnd: false)
        book.closed(at: at(30))
        XCTAssertNil(book.place(for: essay("4").url))
    }

    func testAShortLastVisitCanFinish() {
        read("3", to: 0.72, start: 0, seconds: 60)
        book.opened(essay("3"), at: at(100))
        scroll("3", to: 0.75, at: 104); scroll("3", to: 0.79, at: 108, inBack: true)
        book.closed(at: at(110))
        XCTAssertNil(strip)
    }

    func testAGlanceAtALineOfTheEssayBeingReadKeepsItsPlace() {
        read("3", to: 0.4, start: 0, seconds: 120)
        book.opened(essay("3"), at: at(200)); scroll("3", to: 0.88, at: 201)
        book.closed(atLine: true, at: at(208))
        scroll("3", to: 0.88, at: 208.2)   // the page's last post while it slides away
        XCTAssertEqual(book.place(for: essay("3").url)?.progress ?? 0, 0.4, accuracy: 0.0001)
        // Opened from Home and moved on a little, however briefly: that is reading on.
        book.opened(essay("3"), at: at(300)); scroll("3", to: 0.42, at: 303); book.closed(at: at(305))
        XCTAssertEqual(book.place(for: essay("3").url)?.progress, 0.42)
    }

    /// Second walk, 1: a search result in the sources, then the same essay from the Menu.
    func testALookAtTheSourcesOfAnEssayNotOpenedBeforeLeavesNoPlace() {
        for seconds in [6.0, PlaceBook.meaningfulSeconds + 10] {
            book = PlaceBook()
            scroll("4", to: 0.88, at: 0, inBack: true)   // the page can post before it is said to be open
            book.opened(essay("4"), at: at(1)); scroll("4", to: 0.88, at: 2, inBack: true)
            book.closed(atLine: true, at: at(seconds))
            scroll("4", to: 0.88, at: seconds + 0.3, inBack: true)   // the last post while it slides away
            XCTAssertNil(book.place(for: essay("4").url), "after \(seconds) s it opens at its start")
            XCTAssertEqual(strip, "4", "it is still the essay opened last")
            XCTAssertEqual(book.continueReading(router: router)?.place.progress, 0)
        }
        // From the sources up into the text: that is a place to come back to.
        book = PlaceBook()
        book.opened(essay("4"), at: at(0)); scroll("4", to: 0.88, at: 1, inBack: true); scroll("4", to: 0.3, at: 9)
        book.closed(atLine: true, at: at(PlaceBook.meaningfulSeconds + 1))
        XCTAssertEqual(book.place(for: essay("4").url)?.progress, 0.3)
        // An essay being read keeps its own place.
        read("3", to: 0.4, start: 100, seconds: 120)
        book.opened(essay("3"), at: at(300)); scroll("3", to: 0.9, at: 301, inBack: true)
        book.closed(atLine: true, at: at(303))
        XCTAssertEqual(book.place(for: essay("3").url)?.progress ?? 0, 0.4, accuracy: 0.0001)
    }

    func testTimeAwayDoesNotCount() {
        read("3", to: 0.4, start: 0, seconds: 120)
        book.opened(essay("4"), at: at(200)); scroll("4", to: 0.1, at: 202)
        book.paused(at: at(204)); book.resumed(at: at(4000))
        book.closed(at: at(4003))
        XCTAssertEqual(strip, "3")
    }

    func testTheRuleOutlivesAQuitAndReadsAnOldFile() throws {
        read("3", to: 0.4, start: 0, seconds: 120)
        book.opened(essay("4"), at: at(200)); scroll("4", to: 0.88, at: 201)
        book = try JSONDecoder().decode(PlaceBook.self, from: JSONEncoder().encode(book))
        XCTAssertEqual(strip, "3")
        // A file from before the rule: the newest place, as it was, until an essay is read.
        var o = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(book)) as? [String: Any])
        o["read"] = nil
        book = try JSONDecoder().decode(PlaceBook.self, from: JSONSerialization.data(withJSONObject: o))
        XCTAssertEqual(strip, "4")
        read("5", to: 0.2, start: 400, seconds: 30)
        XCTAssertEqual(strip, "5")
    }
}

final class ReadingSizeTests: XCTestCase {
    /// iOS's body sizes from xSmall to AX5, over the usual 17.
    private let scales = [14, 15, 16, 17, 19, 21, 23, 28, 33, 40, 47, 53].map { Double($0) / 17 }

    func testEveryOfferedSizeWorksAtEverySystemSize() {
        for scale in scales {
            for size in ReadingSize.offered {
                let step = ReadingSize.kept(ReadingSize.step(for: size, scale: scale))   // as read back after a quit
                XCTAssertEqual(ReadingSize.factor(step: step, scale: scale), size, accuracy: 0.0001, "\(size) at \(scale)")
                XCTAssertEqual(ReadingSize.selected(step: step, scale: scale), size)
            }
        }
    }

    func testUnchosenFollowsTheSystemWithinTodaysLimits() {
        XCTAssertEqual(ReadingSize.kept(0), 1)
        for scale in scales {
            let f = ReadingSize.factor(step: 1, scale: scale)
            XCTAssertEqual(f, max(1, min(1.35, scale)), accuracy: 0.0001)
        }
        XCTAssertEqual(ReadingSize.selected(step: 2, scale: 1), 1.35, "an old overshoot")
        XCTAssertEqual(ReadingSize.factor(step: 1.35, scale: 1, ceiling: 1.2), 1.2, "a page's own ceiling")
    }
}

/// A relaunch while About or the privacy policy is open comes back to it, and never to a page outside the app.
final class KeptSitePageTests: XCTestCase {
    func testSitePagesComeBack() {
        let router = LinkRouter(index: Fixture.index)
        for path in ["about/about.html", "privacy/privacy.html"] {
            let url = SiteURL.root.appendingPathComponent(path)
            XCTAssertEqual(router.keptScreen("page:" + url.absoluteString, lastPicture: nil), .sitePage(url))
        }
        for other in ["https://example.com/a.html", "https://artificial-minds.org/", "https://artificial-minds.org/stats/stats.html", ""] {
            XCTAssertNil(router.keptScreen("page:" + other, lastPicture: nil), other)
        }
    }
}
