import XCTest
@testable import AMCore

/// Step 7e, S7-firstrun-03e: a load WebKit does not start is asked for again on the same web view after 4 s, and moved
/// to another web view 4 s after that; a load that has started is never touched; the reader's 30 s limit stays behind it.
/// Times are binary fractions, so the clock sums are exact.
final class LoadStartWatchTests: XCTestCase {
    let t = Date(timeIntervalSince1970: 1_800_000_000)

    /// The reader's first web view: ask again at 4 s, another web view at 8 s, then nothing more.
    func testFullLadder() {
        var w = LoadStartWatch(askedAt: t, askAgain: true, changeView: true)
        XCTAssertNil(w.check(now: t.addingTimeInterval(0.5), active: true))
        XCTAssertNil(w.check(now: t.addingTimeInterval(3.75), active: true))
        XCTAssertEqual(w.check(now: t.addingTimeInterval(4), active: true), .askAgain)
        XCTAssertEqual(w.asked, 2)
        XCTAssertNil(w.check(now: t.addingTimeInterval(4.5), active: true), "each step once")
        XCTAssertNil(w.check(now: t.addingTimeInterval(7.75), active: true))
        XCTAssertEqual(w.check(now: t.addingTimeInterval(8), active: true), .otherView)
        XCTAssertTrue(w.finished)
        XCTAssertNil(w.check(now: t.addingTimeInterval(20), active: true))
        XCTAssertNil(w.check(now: t.addingTimeInterval(100), active: true))
    }

    /// A load that starts is never asked for again and never moved, however late the check.
    func testStartedLoadIsLeftAlone() {
        var w = LoadStartWatch(askedAt: t, askAgain: true, changeView: true)
        XCTAssertNil(w.check(now: t.addingTimeInterval(3.5), active: true))
        w.start()
        XCTAssertNil(w.check(now: t.addingTimeInterval(4), active: true))
        XCTAssertNil(w.check(now: t.addingTimeInterval(8), active: true))
        XCTAssertNil(w.check(now: t.addingTimeInterval(60), active: true))
        XCTAssertTrue(w.started)
    }

    /// Started after the second ask: the page stays in this web view.
    func testStartAfterAskingAgainKeepsTheView() {
        var w = LoadStartWatch(askedAt: t, askAgain: true, changeView: true)
        XCTAssertEqual(w.check(now: t.addingTimeInterval(4), active: true), .askAgain)
        w.start()
        XCTAssertNil(w.check(now: t.addingTimeInterval(8), active: true))
        XCTAssertNil(w.check(now: t.addingTimeInterval(30), active: true))
    }

    /// The reader's second web view: no third ask, no third view; the reader's limit ends the wait.
    func testSecondViewOnlyWatches() {
        var w = LoadStartWatch(askedAt: t, askAgain: false, changeView: false)
        XCTAssertNil(w.check(now: t.addingTimeInterval(3.75), active: true))
        XCTAssertEqual(w.check(now: t.addingTimeInterval(4), active: true), .leave)
        XCTAssertNil(w.check(now: t.addingTimeInterval(30), active: true))
    }

    /// An experiment: asked again once, then the experiment's own limit.
    func testExperimentAsksAgainOnly() {
        var w = LoadStartWatch(askedAt: t, askAgain: true, changeView: false)
        XCTAssertEqual(w.check(now: t.addingTimeInterval(4), active: true), .askAgain)
        XCTAssertEqual(w.check(now: t.addingTimeInterval(8), active: true), .leave)
        XCTAssertNil(w.check(now: t.addingTimeInterval(12), active: true))
    }

    /// Time while the app is not active does not count: the count starts again when it is back in front.
    func testBackgroundTimeDoesNotCount() {
        var w = LoadStartWatch(askedAt: t, askAgain: true, changeView: true)
        XCTAssertNil(w.check(now: t.addingTimeInterval(3), active: false))
        XCTAssertNil(w.check(now: t.addingTimeInterval(20), active: false))
        XCTAssertNil(w.check(now: t.addingTimeInterval(23.75), active: true))
        XCTAssertEqual(w.check(now: t.addingTimeInterval(24), active: true), .askAgain)
    }

    /// The whole ladder ends well inside the reader's 30 s with nothing come, so the second web view has time to load
    /// before "This did not load." comes.
    func testLadderFitsInsideTheReadersLimit() {
        XCTAssertEqual(LoadStartWatch.limit, 4)
        XCTAssertLessThanOrEqual(2 * LoadStartWatch.limit, ReaderStateMachine.giveUpWithNothingAfter / 3)
    }
}
