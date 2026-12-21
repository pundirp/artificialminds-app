import XCTest
@testable import AMCore

/// fix/f18-address: an address from outside wins over the screen left open at the last quit, in every order of arrival.
final class ScreenReturnTests: XCTestCase {
    let essay = "reader:folding-a-protein-folding-a-shirt"

    /// No address: the kept screen comes back once, after the pause.
    func testNoAddressBringsTheScreenBack() {
        var r = ScreenReturn()
        XCTAssertEqual(r.ready(kept: essay), essay)
        XCTAssertTrue(r.reopenNow(essay))
        XCTAssertEqual(r.phase, .shown(essay))
        XCTAssertNil(r.ready(kept: essay), "ready runs again (a second openPending): nothing more")
        XCTAssertFalse(r.reopenNow(essay), "once")
    }

    /// Nothing kept: nothing comes back.
    func testNothingKept() {
        var r = ScreenReturn()
        XCTAssertNil(r.ready(kept: nil))
        XCTAssertEqual(r.phase, .done)
        XCTAssertEqual(r.address(onScreen: nil), .open)
    }

    /// Order 1: the address before the tabs are ready (GitHub's runners).
    func testAddressBeforeReady() {
        var r = ScreenReturn()
        XCTAssertEqual(r.address(onScreen: nil), .open)
        XCTAssertNil(r.ready(kept: essay), "the kept screen is not brought back")
        XCTAssertFalse(r.reopenNow(essay))
        XCTAssertEqual(r.phase, .done)
    }

    /// Order 2: the address in the pause between ready and the reopen (the owner's Mac, iOS 27.3).
    func testAddressInThePause() {
        var r = ScreenReturn()
        XCTAssertEqual(r.ready(kept: essay), essay)
        XCTAssertEqual(r.address(onScreen: nil), .open)
        XCTAssertFalse(r.reopenNow(essay), "the pause ends after the address: the essay stays closed")
        XCTAssertEqual(r.phase, .done)
    }

    /// Order 3: the address after the kept screen came back, while it is still up: it goes, then the address opens.
    func testAddressAfterTheScreenCameBack() {
        var r = ScreenReturn()
        XCTAssertEqual(r.ready(kept: essay), essay)
        XCTAssertTrue(r.reopenNow(essay))
        XCTAssertEqual(r.address(onScreen: essay), .closeKeptThenOpen)
        XCTAssertEqual(r.phase, .done)
        XCTAssertEqual(r.address(onScreen: "reader:other"), .open, "a later address opens as usual")
    }

    /// The reader moved on from the screen brought back before the address came: the address opens as usual.
    func testAddressAfterTheReaderMovedOn() {
        var r = ScreenReturn()
        _ = r.ready(kept: essay)
        XCTAssertTrue(r.reopenNow(essay))
        XCTAssertEqual(r.address(onScreen: nil), .open)
        XCTAssertEqual(r.address(onScreen: "picture:p1"), .open)
    }

    /// Something else was up when the pause ended (a sheet, a cover): the kept screen does not come back later.
    func testSkippedReopenIsDone() {
        var r = ScreenReturn()
        _ = r.ready(kept: essay)
        r.reopenSkipped()
        XCTAssertEqual(r.phase, .done)
        XCTAssertFalse(r.reopenNow(essay))
        XCTAssertEqual(r.address(onScreen: essay), .open)
    }

    func testLateAddressClosesThePictureActuallyRestored() {
        var r = ScreenReturn()
        XCTAssertEqual(r.ready(kept: "picture:a"), "picture:a")
        XCTAssertTrue(r.reopenNow("picture:a", restoring: .picture(id: "b")))
        XCTAssertEqual(r.phase, .shown("picture:b"))
        var moved = r
        XCTAssertEqual(moved.address(onScreen: "picture:a"), .open)
        XCTAssertEqual(r.address(onScreen: "picture:b"), .closeKeptThenOpen)
        XCTAssertEqual(r.address(onScreen: "picture:b"), .open)
    }

    func testSwipedPictureCannotBypassThePendingKeyOrAnEarlierAddress() {
        var r = ScreenReturn()
        _ = r.ready(kept: "picture:a")
        var wrongKey = r
        XCTAssertFalse(wrongKey.reopenNow("picture:b", restoring: .picture(id: "b")))
        XCTAssertEqual(r.address(onScreen: nil), .open)
        XCTAssertFalse(r.reopenNow("picture:a", restoring: .picture(id: "b")))
        XCTAssertEqual(r.phase, .done)
    }

    /// Every order of the three events gives the same end: never the kept screen over the address.
    func testEveryOrder() {
        enum E: CaseIterable { case ready, address, pauseEnds }
        let orders: [[E]] = [[.ready, .address, .pauseEnds], [.ready, .pauseEnds, .address], [.address, .ready, .pauseEnds]]
        for order in orders {
            var r = ScreenReturn()
            var due: String?
            var shown: String?
            var closedKept = false
            for e in order {
                switch e {
                case .ready: due = r.ready(kept: essay)
                case .pauseEnds: if let d = due, r.reopenNow(d) { shown = d }
                case .address:
                    if r.address(onScreen: shown) == .closeKeptThenOpen { closedKept = true; shown = nil }
                }
            }
            XCTAssertNil(shown, "\(order): the kept screen is not up after the address")
            XCTAssertEqual(closedKept, order == [.ready, .pauseEnds, .address], "\(order)")
            XCTAssertTrue(r.addressCame)
            XCTAssertEqual(r.phase, .done)
        }
    }
}
