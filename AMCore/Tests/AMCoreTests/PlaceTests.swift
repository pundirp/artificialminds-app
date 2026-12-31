import XCTest
@testable import AMCore

final class PlaceTests: XCTestCase {
    struct Vector: Decodable { let text: String; let normalised: String; let key: String; let quote: String }

    /// The Swift key equals the key reader.js computes (vectors made by running reader.js in node).
    func testKeyMatchesReaderScript() {
        for v in Fixture.json("place-vectors.json", as: [Vector].self) {
            XCTAssertEqual(PlaceKey.normalise(v.text), v.normalised, v.text)
            XCTAssertEqual(PlaceKey.key(v.text), v.key, v.text)
            XCTAssertEqual(PlaceKey.quote(v.text), v.quote, v.text)
        }
    }

    func place(_ url: String, progress: Double, at t: TimeInterval, hash: String? = "h1") -> ReadingPlace {
        ReadingPlace(url: url, pageHash: hash, key: PlaceKey.key("A general AI model"), path: [3, 1], quote: "A general AI model",
                     headingID: "ch2", fraction: 0.4, progress: progress, savedAt: Date(timeIntervalSince1970: t))
    }

    func testLadder() {
        let p = place("https://artificial-minds.org/x.html", progress: 0.3, at: 0)
        XCTAssertEqual(RestoreStep.ladder(for: p, currentPageHash: "h1").count, 6)
        let edited = RestoreStep.ladder(for: p, currentPageHash: "h2")
        XCTAssertEqual(edited.first, .key(p.key, fraction: 0.4), "after an edit the path is not trusted")
        XCTAssertEqual(edited.last, .top)
    }

    /// A file written by build 26, before the page's own ids were kept: its places are read, and lead to the page as it
    /// was then or, on a changed page, to the words, the chapter and how far down the reader was.
    func testAPlaceOfAnEarlierBuildIsReadOnAChangedPage() throws {
        let url = "https://artificial-minds.org/artificial-minds-and-the-law/artificial-minds-and-the-law.html"
        let old = #"{"places":{"\#(url)":{"url":"\#(url)","pageHash":"h1","key":"1a2b3c4d","path":[4,1,0],"quote":"Tennessee","headingID":"sec2","fraction":0.25,"progress":0.21,"inBack":false,"atEnd":false,"savedAt":788000000}},"seen":["\#(url)"]}"#
        let book = try JSONDecoder().decode(PlaceBook.self, from: Data(old.utf8))
        let p = try XCTUnwrap(book.place(for: XCTUnwrap(URL(string: url))))
        XCTAssertNil(p.anchorID)
        XCTAssertEqual(RestoreStep.ladder(for: p, currentPageHash: "h1").first, .path([4, 1, 0], fraction: 0.25))
        XCTAssertEqual(RestoreStep.ladder(for: p, currentPageHash: "h2"),
                       [.key("1a2b3c4d", fraction: 0.25), .quote("Tennessee", fraction: 0.25), .heading("sec2"), .progress(0.21), .top])
    }

    /// The part of the page with an id of its own is kept, comes back from the disk, and stands before the chapter.
    func testThePartAroundTheWordsIsKept() throws {
        var p = place("https://artificial-minds.org/x.html", progress: 0.3, at: 0)
        p.anchorID = "st-tennessee"; p.anchorFraction = 0.6
        p = try JSONDecoder().decode(ReadingPlace.self, from: JSONEncoder().encode(p))
        XCTAssertEqual(Array(RestoreStep.ladder(for: p, currentPageHash: "h2").suffix(4)),
                       [.anchor("st-tennessee", fraction: 0.6), .heading("ch2"), .progress(0.3), .top])
    }

    /// Nothing leads past the end of the page, whatever the file says, and a place at the top needs no share of it.
    func testNoStepLeadsPastTheEnd() {
        var p = place("https://artificial-minds.org/x.html", progress: 7, at: 0)
        p.anchorID = "a"; p.anchorFraction = 7
        XCTAssertTrue(RestoreStep.ladder(for: p, currentPageHash: "h2").contains(.anchor("a", fraction: 1)))
        XCTAssertTrue(RestoreStep.ladder(for: p, currentPageHash: "h2").contains(.progress(1)))
        p.progress = 7
        XCTAssertTrue(RestoreStep.ladder(for: p, currentPageHash: "h2").contains(.progress(1)))
        p.progress = 0
        XCTAssertFalse(RestoreStep.ladder(for: p, currentPageHash: "h2").contains(.progress(0)))
    }

    /// What reader.js is told: each search for the words says where they stood, since a page can hold them many times.
    func testTheStepsSayWhereTheWordsStood() throws {
        var p = place("https://artificial-minds.org/x.html", progress: 0.3, at: 0)
        p.anchorID = "st-tennessee"; p.anchorFraction = 0.6
        let steps = RestoreStep.messages(for: p, currentPageHash: "h1")
        XCTAssertEqual(steps.map { $0["kind"] as? String }, ["path", "key", "quote", "anchor", "heading", "progress", "top"])
        for step in steps[1...2] {
            XCTAssertEqual(step["heading"] as? String, "ch2")
            XCTAssertEqual(step["anchor"] as? String, "st-tennessee")
            XCTAssertEqual(step["progress"] as? Double, 0.3)
            XCTAssertEqual(step["depth"] as? Int, 2)
            XCTAssertEqual(step["fraction"] as? Double, 0.4)
        }
        XCTAssertEqual(Set(steps[0].keys), ["kind", "path", "fraction"], "on the same page the path alone decides")
        XCTAssertEqual(steps[4]["id"] as? String, "ch2")
        XCTAssertEqual(steps[4]["progress"] as? Double, 0.3)
        XCTAssertTrue(JSONSerialization.isValidJSONObject(steps))
        p.anchorID = nil; p.headingID = nil
        let bare = RestoreStep.messages(for: p, currentPageHash: "h2")
        XCTAssertEqual(bare.map { $0["kind"] as? String }, ["key", "quote", "progress", "top"])
        XCTAssertNil(bare[0]["heading"])
    }

    func testOpenBeforeScrollingAndReopenWithoutLosingPosition() throws {
        let router = LinkRouter(index: Fixture.index)
        let essay = try XCTUnwrap(Fixture.index.pieces.first { $0.id == "3" })
        let other = try XCTUnwrap(Fixture.index.pieces.first { $0.id == "4" })
        var book = try JSONDecoder().decode(PlaceBook.self, from: Data(#"{"places":{}}"#.utf8))
        book.opened(essay)
        XCTAssertNil(book.place(for: essay.url))
        XCTAssertEqual(book.continueReading(router: router)?.place.progress, 0)
        book = try JSONDecoder().decode(PlaceBook.self, from: JSONEncoder().encode(book))
        XCTAssertEqual(book.continueReading(router: router)?.piece.id, essay.id)
        book.save(place(SiteURL.key(essay.url), progress: 0.4, at: 20))
        book.opened(other)
        XCTAssertEqual(book.continueReading(router: router)?.piece.id, other.id)
        book.opened(essay)
        XCTAssertEqual(book.continueReading(router: router)?.place.progress, 0.4)
        XCTAssertEqual(book.place(for: essay.url)?.path, [3, 1])
    }

    func testContinueReading() throws {
        let lora = "https://artificial-minds.org/lora-fine-tuning/same-camera-new-lens.html"
        let toddler = "https://artificial-minds.org/why-so-much-data/who-learns-faster-a-toddler-or-a-chatbot.html"
        let exp = "https://artificial-minds.org/can-artificial-minds-feel/c05-grammar-trap.html"
        var book = PlaceBook()
        book.save(place(lora, progress: 0.99, at: 300))          // finished
        book.save(place(exp, progress: 0.2, at: 200))            // an experiment
        book.save(place(toddler, progress: 0.5, at: 100))
        let router = LinkRouter(index: Fixture.index)
        XCTAssertEqual(book.continueReading(router: router)?.piece.id, "3")

        // An appendix place never overwrites the reading place.
        var back = place(toddler, progress: 0.9, at: 400); back.inBack = true
        book.save(back)
        XCTAssertEqual(book.places[toddler]?.progress, 0.5)

        // Withdrawn: gone from Continue reading at the next index.
        let i = try IndexDecoder.decode(Fixture.appJSON { top in Fixture.piece(&top, "3") { $0["status"] = "withdrawn" } })
        book.reconcile(router: LinkRouter(index: i))
        XCTAssertNil(book.continueReading(router: LinkRouter(index: i)))
    }

    /// A place on the way is kept in case the app ends there. A finished essay that the page flies back through is not begun again, one that it
    /// flies through to its end is not finished, and the appendix does not take the place of the text.
    func testAPlaceOnTheWayIsKeptAndReadsNothing() throws {
        let piece = try XCTUnwrap(Fixture.index.pieces.first { $0.id == "3" }), key = SiteURL.key(piece.url)
        func at(_ progress: Double, end: Bool = false, back: Bool = false) -> ReadingPlace {
            var p = place(key, progress: progress, at: 1_000); p.atEnd = end; p.inBack = back; return p
        }
        let router = LinkRouter(index: Fixture.index)
        for finished in [false, true] {
            var book = PlaceBook()
            book.opened(piece, at: Date(timeIntervalSince1970: 900))
            book.save(at(0.6, end: finished))
            var same = book
            for p in [at(0.1), at(0.9, end: true), at(0.3)] { book.pass(p) }
            XCTAssertEqual(book.places[key]?.progress, 0.3, "the last place on the way")
            book.pass(at(0.95, back: true))
            XCTAssertEqual(book.places[key]?.progress, 0.3, "the appendix does not take its place")
            book.closed(at: Date(timeIntervalSince1970: 1_100)); same.closed(at: Date(timeIntervalSince1970: 1_100))
            XCTAssertEqual(book.continueReading(router: router)?.piece.id, same.continueReading(router: router)?.piece.id, "read or not, as at the last rest")
        }
    }

    func testMovedPlaceFollowsTheNewAddress() {
        var book = PlaceBook()
        book.save(place("https://artificial-minds.org/did-ai-write-this/did-ai-write-this.html", progress: 0.4, at: 10))
        book.reconcile(router: LinkRouter(index: Fixture.index))
        XCTAssertNotNil(book.places["https://artificial-minds.org/did-ai-write-this/a-likely-story.html"])
        XCTAssertEqual(book.continueReading(router: LinkRouter(index: Fixture.index))?.piece.id, "4")
    }
}
