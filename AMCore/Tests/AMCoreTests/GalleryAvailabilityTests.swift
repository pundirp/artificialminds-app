import Foundation
import XCTest
@testable import AMCore

final class GalleryAvailabilityTests: XCTestCase {
    func testPartialKeepCountsOnlyAvailableVisibleOriginals() {
        var index = Fixture.index
        index.pictures = Array(index.pictures.prefix(5))
        guard index.pictures.count == 5 else { return XCTFail("Expected five picture fixtures") }
        index.pictures[3].retired = PieceDate(year: 2026, month: 12, day: 1)
        index.retired = [.init(id: index.pictures[4].id, date: nil)]
        let pictures = index.pictures
        var ledger = Ledger()
        ledger.keep.insert(.galleryPictures)
        let bundled = pictures[1].file
        let missing = pictures[2].file
        ledger.files[SiteURL.key(pictures[0].file)] = "shared"
        ledger.files[SiteURL.key(pictures[1].file)] = "shared"
        ledger.files[SiteURL.key(pictures[2].smallFile)] = "thumbnail"
        ledger.files[SiteURL.key(missing)] = "absent"
        ledger.files[SiteURL.key(pictures[3].file)] = "shared"
        func check(_ expected: Int, stored: Set<String>) {
            let count = KeepPass.galleryAvailability(index: index, ledger: ledger, stored: stored.contains,
                                                      carries: { $0 == bundled })
            XCTAssertEqual(count.available, expected)
            XCTAssertEqual(count.total, 3)
            XCTAssertEqual(KeepPass.galleryComplete(index: index, ledger: ledger, stored: stored.contains,
                                                    carries: { $0 == bundled }), expected == 3)
        }
        check(1, stored: [])
        check(2, stored: ["shared", "thumbnail"])
        check(3, stored: ["shared", "thumbnail", "absent"])
    }
}
