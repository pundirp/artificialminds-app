import XCTest
@testable import AMCore

/// Step 4 and step 6, F2: a slow page that is arriving is never put under "This did not load.", and Try again starts
/// the wait again from nothing. Timings from ReaderStateMachine's note: a load that fails says so itself (within
/// FetchPolicy.giveUpAfter); the timer gives up only after 30 s with nothing come, or 45 s after the first bytes.
final class ReaderFlowTests: XCTestCase {
    let t = Date(timeIntervalSince1970: 1_800_000_000)

    /// Nothing of the page in 30 s: "This did not load.", not a moment before; at 15 s (the step 4 rule) still the spinner.
    func testGivesUpAfter30SecondsWithNothing() {
        var m = ReaderStateMachine(openedAt: t)
        m.tick(now: t.addingTimeInterval(3))
        XCTAssertFalse(m.giveUpIfDue(.didNotLoad, now: t.addingTimeInterval(FetchPolicy.giveUpAfter)), "no failure at 15 s")
        XCTAssertFalse(m.giveUpIfDue(.didNotLoad, now: t.addingTimeInterval(29.9)))
        XCTAssertEqual(m.state, .slow)
        XCTAssertTrue(m.giveUpIfDue(.didNotLoad, now: t.addingTimeInterval(ReaderStateMachine.giveUpWithNothingAfter)))
        XCTAssertEqual(ReaderStateMachine.giveUpWithNothingAfter, 30)
        XCTAssertEqual(m.state, .failed(.didNotLoad))
        XCTAssertTrue(m.timedOut)
        XCTAssertFalse(m.giveUpIfDue(.didNotLoad, now: t.addingTimeInterval(60)), "gives up once")
    }

    /// The timer waits clearly longer than a failing load takes to report its own error (two tries of 7 s), so the
    /// line on a dead connection is the error's, and the timer's only for a load that neither fails nor comes.
    func testTheTimerComesAfterARealFailureWould() {
        let ownError = Double(FetchPolicy.retries + 1) * FetchPolicy.firstByteTimeout
        XCTAssertGreaterThanOrEqual(ReaderStateMachine.giveUpWithNothingAfter, 2 * ownError)
        XCTAssertGreaterThan(ReaderStateMachine.giveUpAfterArrival, ReaderStateMachine.giveUpWithNothingAfter)
    }

    /// The switch -uiTestingNetSlow (every file 20 s), second by second: the spinner from 2.5 s, the page's bytes at
    /// about 20 s, its style sheets and scripts by about 48 s, and no failure line at any moment (the testers' F2: the
    /// line from 15 to 21.5 s, then the spinner again by itself).
    func testSlowPageNeverShowsTheFailure() {
        var m = ReaderStateMachine(openedAt: t)
        var seen: [ReaderState] = []
        for tenth in 1...480 {
            let now = t.addingTimeInterval(Double(tenth) / 10)
            if tenth == 206 { m.arrived(now: now) }
            m.tick(now: now)
            m.giveUpIfDue(.didNotLoad, now: now)
            if seen.last != m.state { seen.append(m.state) }
        }
        m.pageReady()
        seen.append(m.state)
        XCTAssertEqual(seen, [.cover, .slow, .shown], "the cover, the spinner, the page: nothing else")
    }

    /// Run 49787082719 on the iPhone 17 under the slow switch: the app served the page at 21 s, WebKit committed it
    /// only at 53 s, the style sheets came at 74.5 s and the page showed at 80.5 s. Each sign of life starts the 45 s
    /// again, so no failure line at any moment.
    func testEverySignOfLifeExtendsTheWait() {
        var m = ReaderStateMachine(openedAt: t)
        var failed = false
        for tenth in 1...805 {
            let now = t.addingTimeInterval(Double(tenth) / 10)
            if [210, 530, 745].contains(tenth) { m.arrived(now: now) }
            m.tick(now: now)
            if m.giveUpIfDue(.didNotLoad, now: now) { failed = true }
        }
        XCTAssertFalse(failed)
        m.pageReady()
        XCTAssertEqual(m.state, .shown)
        // A load that then goes silent for 45 s fails.
        var n = ReaderStateMachine(openedAt: t)
        n.arrived(now: t.addingTimeInterval(21))
        n.arrived(now: t.addingTimeInterval(53))
        XCTAssertFalse(n.giveUpIfDue(.didNotLoad, now: t.addingTimeInterval(97.9)))
        XCTAssertTrue(n.giveUpIfDue(.didNotLoad, now: t.addingTimeInterval(98)))
    }

    /// A failure line the timer put up (nothing for 30 s) still goes when the page's bytes come after it, and the page
    /// is shown when it is ready (R2-C-02).
    func testBytesAfterTheTimerTakeTheFailureDown() {
        var m = ReaderStateMachine(openedAt: t)
        m.tick(now: t.addingTimeInterval(2.5))
        m.giveUpIfDue(.didNotLoad, now: t.addingTimeInterval(30))
        XCTAssertEqual(m.state.message, Words.didNotLoad)
        m.arrived(now: t.addingTimeInterval(31))
        XCTAssertEqual(m.state, .slow, "the progress line again, the failure gone")
        XCTAssertNil(m.state.message)
        for s in stride(from: 31.5, to: 75.0, by: 0.5) {
            XCTAssertFalse(m.giveUpIfDue(.didNotLoad, now: t.addingTimeInterval(s)), "no failure while the files come (\(s) s)")
        }
        m.pageReady()
        XCTAssertEqual(m.state, .shown)
    }

    /// Bytes first: no failure at 30 s; a load that then stalls fails 45 s after its bytes.
    func testBytesFirstThenAStall() {
        var m = ReaderStateMachine(openedAt: t)
        m.arrived(now: t.addingTimeInterval(4))
        XCTAssertFalse(m.giveUpIfDue(.didNotLoad, now: t.addingTimeInterval(30)))
        XCTAssertFalse(m.giveUpIfDue(.didNotLoad, now: t.addingTimeInterval(48.9)))
        XCTAssertTrue(m.giveUpIfDue(.didNotLoad, now: t.addingTimeInterval(4 + ReaderStateMachine.giveUpAfterArrival)))
        XCTAssertEqual(m.state, .failed(.didNotLoad))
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
        XCTAssertFalse(m.giveUpIfDue(.didNotLoad, now: again.addingTimeInterval(29)))
        XCTAssertTrue(m.giveUpIfDue(.didNotLoad, now: again.addingTimeInterval(30)))
        m.pageReady()
        XCTAssertEqual(m.state, .shown)
        XCTAssertFalse(m.giveUpIfDue(.didNotLoad, now: again.addingTimeInterval(500)))
        m.arrived(now: again.addingTimeInterval(501))
        XCTAssertEqual(m.state, .shown)
    }

    // MARK: Step 7d: a page that loaded and has not drawn

    /// CI run 50047354694 (the Duo, -uiTestingNetSlow), by the app's clock: the page's files served at 21.5 s and 42.5 s,
    /// the page loaded at 43.5 s before its pictures, the cover kept at 47.7 s (not drawn), the pictures came at 63.5 s
    /// and the page drew at 64.8 s. Step 7c put the line up at 47.8 s (30 s from the open, already past); the rule is
    /// 30 s from the load and never sooner than 45 s after the last file, so no line at any moment of that wait.
    func testSlowPageLoadedLateIsNeverFailedWhileItsFilesCome() {
        var m = ReaderStateMachine(openedAt: t)
        m.tick(now: t.addingTimeInterval(3))
        m.arrived(now: t.addingTimeInterval(21.5))
        m.arrived(now: t.addingTimeInterval(42.5))
        m.loaded(now: t.addingTimeInterval(43.5))
        for tenth in 476...634 {
            XCTAssertFalse(m.giveUpIfDue(.didNotLoad, now: t.addingTimeInterval(Double(tenth) / 10)), "no line at \(tenth / 10) s")
        }
        m.arrived(now: t.addingTimeInterval(63.5))
        XCTAssertFalse(m.giveUpIfDue(.didNotLoad, now: t.addingTimeInterval(64.75)))
        XCTAssertEqual(m.state, .slow)
        m.pageReady()
        XCTAssertEqual(m.state, .shown)
    }

    /// The same page if it never drew: the line comes 45 s after its last file (63.5 + 45), not a moment before.
    func testLoadedPageThatNeverDrawsEndsOnTheLine() {
        var m = ReaderStateMachine(openedAt: t)
        m.arrived(now: t.addingTimeInterval(42.5))
        m.loaded(now: t.addingTimeInterval(43.5))
        m.arrived(now: t.addingTimeInterval(63.5))
        XCTAssertFalse(m.giveUpIfDue(.didNotLoad, now: t.addingTimeInterval(108.25)))
        XCTAssertTrue(m.giveUpIfDue(.didNotLoad, now: t.addingTimeInterval(63.5 + ReaderStateMachine.giveUpAfterArrival)))
        XCTAssertEqual(m.state, .failed(.didNotLoad))
        XCTAssertTrue(m.timedOut)
        // A late drawing still shows the page.
        m.pageReady()
        XCTAssertEqual(m.state, .shown)
    }

    /// A quick page that loads and does not draw: never sooner than 30 s after the load, even with nothing come (a load
    /// with no sign of life), and by the 45 s after its last file when that is later.
    func testLoadedUndrawnWaitsAtLeast30SecondsFromTheLoad() {
        XCTAssertEqual(ReaderStateMachine.giveUpUndrawnAfterLoad, 30)
        var quiet = ReaderStateMachine(openedAt: t)
        quiet.loaded(now: t.addingTimeInterval(5))
        XCTAssertFalse(quiet.giveUpIfDue(.didNotLoad, now: t.addingTimeInterval(30)), "30 s from the open is not enough")
        XCTAssertFalse(quiet.giveUpIfDue(.didNotLoad, now: t.addingTimeInterval(34.75)))
        XCTAssertTrue(quiet.giveUpIfDue(.didNotLoad, now: t.addingTimeInterval(35)))

        var quick = ReaderStateMachine(openedAt: t)
        quick.arrived(now: t.addingTimeInterval(1.0))
        quick.loaded(now: t.addingTimeInterval(1.25))
        quick.loaded(now: t.addingTimeInterval(2.0))   // the load is handled twice; the first counts
        XCTAssertEqual(quick.loadedAt, t.addingTimeInterval(1.25))
        XCTAssertFalse(quick.giveUpIfDue(.didNotLoad, now: t.addingTimeInterval(45.75)))
        XCTAssertTrue(quick.giveUpIfDue(.didNotLoad, now: t.addingTimeInterval(46)))
    }

    /// The timer's line on a loaded page goes when a file comes after it, and comes back 45 s after that file if the
    /// page still has not drawn; a page that never draws and gets no more files keeps the line (never a cover for good).
    func testLoadedUndrawnLineGoesWithAFileAndComesBack() {
        var m = ReaderStateMachine(openedAt: t)
        m.arrived(now: t.addingTimeInterval(1))
        m.loaded(now: t.addingTimeInterval(2))
        XCTAssertTrue(m.giveUpIfDue(.didNotLoad, now: t.addingTimeInterval(46)))
        m.arrived(now: t.addingTimeInterval(50))
        XCTAssertEqual(m.state, .slow)
        XCTAssertFalse(m.giveUpIfDue(.didNotLoad, now: t.addingTimeInterval(94.75)))
        XCTAssertTrue(m.giveUpIfDue(.didNotLoad, now: t.addingTimeInterval(95)))
        XCTAssertEqual(m.state, .failed(.didNotLoad))
    }

    /// Try again forgets the load: the new attempt's wait starts from nothing.
    func testTryAgainForgetsTheLoad() {
        var m = ReaderStateMachine(openedAt: t)
        m.arrived(now: t.addingTimeInterval(1))
        m.loaded(now: t.addingTimeInterval(2))
        m.giveUpIfDue(.didNotLoad, now: t.addingTimeInterval(50))
        let again = t.addingTimeInterval(60)
        m.retry(now: again)
        XCTAssertNil(m.loadedAt)
        XCTAssertFalse(m.giveUpIfDue(.didNotLoad, now: again.addingTimeInterval(29.75)))
        XCTAssertTrue(m.giveUpIfDue(.didNotLoad, now: again.addingTimeInterval(30)))
    }

    /// A clock that reads NaN or jumps back never fails a wait.
    func testOddClocks() {
        var m = ReaderStateMachine(openedAt: t)
        XCTAssertFalse(m.giveUpIfDue(.didNotLoad, now: Date(timeIntervalSinceReferenceDate: .nan)))
        XCTAssertFalse(m.giveUpIfDue(.didNotLoad, now: t.addingTimeInterval(-1000)))
        XCTAssertEqual(m.state, .cover)
    }
}
