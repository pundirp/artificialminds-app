import XCTest
@testable import AMCore

final class CanonFilterTests: XCTestCase {
    private let url = SiteURL.root.appendingPathComponent("canon.html")

    private func place(_ filter: String? = nil) -> ReadingPlace {
        ReadingPlace(url: SiteURL.key(url), pageHash: "hash", key: "key", path: [3], quote: "Machinehood",
                     headingID: nil, fraction: 0.4, progress: 0.7, savedAt: .distantPast, canonFilter: filter)
    }

    func testFilterTravelsWithPlaceAndAllClearsIt() throws {
        var book = PlaceBook()
        for filter in ["fiction", "nonfiction", nil] {
            book.save(place(filter))
            let data = try JSONEncoder().encode(book)
            book = try JSONDecoder().decode(PlaceBook.self, from: data)
            XCTAssertEqual(book.place(for: url)?.canonFilter, filter)
            XCTAssertEqual(book.place(for: url)?.quote, "Machinehood")
        }
    }

    func testOlderPlacesAndUnrecognizedSelectionsKeepTheAnchor() throws {
        let data = try JSONEncoder().encode(place())
        XCTAssertFalse(String(decoding: data, as: UTF8.self).contains("canonFilter"))
        XCTAssertEqual(try JSONDecoder().decode(ReadingPlace.self, from: data), place())
        XCTAssertEqual(place("all"), place())
        XCTAssertEqual(place("future"), place())
    }
}
