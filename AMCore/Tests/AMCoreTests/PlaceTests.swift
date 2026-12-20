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
        XCTAssertEqual(RestoreStep.ladder(for: p, currentPageHash: "h1").count, 5)
        let edited = RestoreStep.ladder(for: p, currentPageHash: "h2")
        XCTAssertEqual(edited.first, .key(p.key, fraction: 0.4), "after an edit the path is not trusted")
        XCTAssertEqual(edited.last, .top)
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

    func testMovedPlaceFollowsTheNewAddress() {
        var book = PlaceBook()
        book.save(place("https://artificial-minds.org/did-ai-write-this/did-ai-write-this.html", progress: 0.4, at: 10))
        book.reconcile(router: LinkRouter(index: Fixture.index))
        XCTAssertNotNil(book.places["https://artificial-minds.org/did-ai-write-this/a-likely-story.html"])
        XCTAssertEqual(book.continueReading(router: LinkRouter(index: Fixture.index))?.piece.id, "4")
    }
}
