import XCTest
@testable import AMCore

/// Step 4, F2: a slow page that is arriving is never left under "This did not load.", and Try again starts the wait
/// again from nothing. Timings from ReaderStateMachine's note.
final class ReaderFlowTests: XCTestCase {
    let t = Date(timeIntervalSince1970: 1_800_000_000)

    /// Nothing of the page in 15 s: "This did not load.", not a moment before.
    func testGivesUpAfter15SecondsWithNothing() {
        var m = ReaderStateMachine(openedAt: t)
        m.tick(now: t.addingTimeInterval(3))
        XCTAssertFalse(m.giveUpIfDue(.didNotLoad, now: t.addingTimeInterval(14.9)))
        XCTAssertEqual(m.state, .slow)
        XCTAssertTrue(m.giveUpIfDue(.didNotLoad, now: t.addingTimeInterval(FetchPolicy.giveUpAfter)))
        XCTAssertEqual(m.state, .failed(.didNotLoad))
        XCTAssertTrue(m.timedOut)
        XCTAssertFalse(m.giveUpIfDue(.didNotLoad, now: t.addingTimeInterval(30)), "gives up once")
    }

    /// The switch -uiTestingNetSlow (every file 20 s): the failure at 15 s, the page's bytes at 20 s take it down, and
    /// the page at 41 s is shown with no tap (the testers' F2).
    func testBytesAfterTheTimerTakeTheFailureDown() {
        var m = ReaderStateMachine(openedAt: t)
        m.tick(now: t.addingTimeInterval(2.5))
        m.giveUpIfDue(.didNotLoad, now: t.addingTimeInterval(15))
        XCTAssertEqual(m.state.message, Words.didNotLoad)
        m.arrived(now: t.addingTimeInterval(20.6))
        XCTAssertEqual(m.state, .slow, "the progress line again, the failure gone")
        XCTAssertNil(m.state.message)
        for s in stride(from: 21.0, to: 41.0, by: 0.5) {
            XCTAssertFalse(m.giveUpIfDue(.didNotLoad, now: t.addingTimeInterval(s)), "no failure while the files come (\(s) s)")
        }
        m.pageReady()
        XCTAssertEqual(m.state, .shown)
    }

    /// Bytes before 15 s: no failure at 15 s; a load that then stalls fails 45 s after its bytes.
    func testBytesFirstThenAStall() {
        var m = ReaderStateMachine(openedAt: t)
        m.arrived(now: t.addingTimeInterval(4))
        XCTAssertFalse(m.giveUpIfDue(.didNotLoad, now: t.addingTimeInterval(15)))
        XCTAssertFalse(m.giveUpIfDue(.didNotLoad, now: t.addingTimeInterval(48.9)))
        XCTAssertTrue(m.giveUpIfDue(.didNotLoad, now: t.addingTimeInterval(4 + ReaderStateMachine.giveUpAfterArrival)))
        XCTAssertEqual(m.state, .failed(.didNotLoad))
        XCTAssertGreaterThan(ReaderStateMachine.giveUpAfterArrival, FetchPolicy.giveUpAfter)
    }

    /// A real error stays until Try again: bytes that come after it (they cannot, in WebKit) do not hide it.
    func testARealErrorStays() {
        var m = ReaderStateMachine(openedAt: t)
        m.failed(.needsConnection)
        m.arrived(now: t.addingTimeInterval(1))
        XCTAssertEqual(m.state, .failed(.needsConnection))
        XCTAssertFalse(m.giveUpIfDue(.didNotLoad, now: t.addingTimeInterval(100)))
        XCTAssertEqual(m.state, .failed(.needsConnection), "the timer never changes an error already up")
    }

    /// Try again: a new wait from nothing, with the old bytes forgotten; a shown page never fails.
    func testTryAgainStartsAfresh() {
        var m = ReaderStateMachine(openedAt: t)
        m.arrived(now: t.addingTimeInterval(5))
        m.giveUpIfDue(.didNotLoad, now: t.addingTimeInterval(60))
        XCTAssertEqual(m.state, .failed(.didNotLoad))
        let again = t.addingTimeInterval(61)
        m.retry(now: again)
        XCTAssertEqual(m.state, .cover)
        XCTAssertNil(m.arrivedAt)
        XCTAssertFalse(m.timedOut)
        XCTAssertFalse(m.giveUpIfDue(.didNotLoad, now: again.addingTimeInterval(14)))
        XCTAssertTrue(m.giveUpIfDue(.didNotLoad, now: again.addingTimeInterval(15)))
        m.pageReady()
        XCTAssertEqual(m.state, .shown)
        XCTAssertFalse(m.giveUpIfDue(.didNotLoad, now: again.addingTimeInterval(500)))
        m.arrived(now: again.addingTimeInterval(501))
        XCTAssertEqual(m.state, .shown)
    }

    /// A clock that reads NaN or jumps back never fails a wait.
    func testOddClocks() {
        var m = ReaderStateMachine(openedAt: t)
        XCTAssertFalse(m.giveUpIfDue(.didNotLoad, now: Date(timeIntervalSinceReferenceDate: .nan)))
        XCTAssertFalse(m.giveUpIfDue(.didNotLoad, now: t.addingTimeInterval(-1000)))
        XCTAssertEqual(m.state, .cover)
    }
}
