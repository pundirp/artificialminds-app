import XCTest
@testable import AMCore

/// Step 4, F3: "No connection" with the site cut must not depend on whether the system's path report comes before or
/// after the site's failure.
final class ConnectivityTests: XCTestCase {

    /// The old rule, one flag written by both sources, kept here to show the order mattered.
    private struct OneFlag {
        var online = true
        mutating func path(_ up: Bool) { online = up }
        mutating func siteDidNotAnswer() { online = false }
    }

    func testPathReportAfterTheSiteFailedKeepsOffline() {
        var old = OneFlag()
        old.siteDidNotAnswer()
        old.path(true)
        XCTAssertTrue(old.online, "the old rule: a late path report wrote the app back online (the fault)")

        var c = Connectivity()
        c.siteDidNotAnswer()
        XCTAssertFalse(c.path(true), "a path that was up and is up is not a return")
        XCTAssertFalse(c.online, "the site's failure stands")
    }

    func testPathReportBeforeTheSiteFailed() {
        var c = Connectivity()
        c.path(true)
        c.siteDidNotAnswer()
        XCTAssertFalse(c.online)
    }

    func testRepeatedPathReportsChangeNothing() {
        var c = Connectivity()
        c.siteDidNotAnswer()
        for _ in 0..<5 { c.path(true) }
        XCTAssertFalse(c.online)
        c.siteAnswered()
        XCTAssertTrue(c.online)
    }

    func testPathDownIsOffline() {
        var c = Connectivity()
        c.path(false)
        XCTAssertFalse(c.online)
        XCTAssertFalse(c.siteFailed)
    }

    func testPathBackClearsTheSiteFailureForANewTry() {
        var c = Connectivity()
        c.siteDidNotAnswer()
        c.path(false)
        XCTAssertTrue(c.path(true), "the path came back")
        XCTAssertTrue(c.online, "a new network gets a new try")
        c.siteDidNotAnswer()
        XCTAssertFalse(c.online)
    }
}
