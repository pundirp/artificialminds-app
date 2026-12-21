import XCTest
@testable import AMCore

final class CanonBookPlaceTests: XCTestCase {
    func testDetailTravelsWithShelfUntilBack() throws {
        let url = SiteURL.root.appendingPathComponent("canon.html")
        var place = ReadingPlace(url: SiteURL.key(url), pageHash: "page", key: "shelf", path: [3],
                                 quote: "Book", headingID: nil, fraction: 0.2, progress: 0.7,
                                 savedAt: .distantPast, canonFilter: "nonfiction")
        let old = try JSONEncoder().encode(place)
        XCTAssertFalse(String(decoding: old, as: UTF8.self).contains("canonBook"))
        XCTAssertEqual(try JSONDecoder().decode(ReadingPlace.self, from: old), place)
        var places = PlaceBook()
        place.canonBook = try XCTUnwrap(CanonBookPlace(id: "r11", title: "Code Dependent", block: "1234abcd",
                                                      fraction: 0.5, progress: 0.34))
        places.save(place)
        for _ in 0..<2 {
            places = try JSONDecoder().decode(PlaceBook.self, from: JSONEncoder().encode(places))
            XCTAssertEqual(places.place(for: url), place)
        }
        place.canonBook = nil
        places.save(place)
        XCTAssertEqual(places.place(for: url), try JSONDecoder().decode(ReadingPlace.self, from: old))
    }

    func testInvalidDetailDoesNotReplaceShelf() {
        for value in [-0.1, 1.1, .infinity, .nan] as [Double] {
            XCTAssertNil(CanonBookPlace(id: "r11", title: "Code Dependent", block: "",
                                        fraction: value, progress: 0.3))
        }
    }
}
