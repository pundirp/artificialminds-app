import XCTest

/// Scratch, never merge: a hundred first starts.
final class ProbeTests: FingerCase {
    private func starts(_ kind: Int) throws {
        let site = try MadeUpSite(port: madeUpSite("AM_SITE_PORT"))
        site.holdItsList(for: 0)
        for n in 0..<11 {
            site.serve(kind % 2 == 1 ? "a" : "b")
            launch(.fresh, ["-uiTestingSiteAt", "\(site.port)", "-uiTestingAskAgainAt", "20", "-uiTestingForce", "ASKONTHEWAY", Self.namedPictures])
            goTo("Latest")
            drag(-0.6 * readable.height)
            drag(-0.6 * readable.height)
            settledLook(readable)
            XCTAssertFalse(everything().isEmpty)
            site.serve(kind % 2 == 1 ? "b" : "a")
            sleep(2)
            XCTAssertEqual(app.state, .runningForeground, "start \(n)")
        }
    }
    func testStart1() throws { try starts(1) }
    func testStart2() throws { try starts(2) }
    func testStart3() throws { try starts(3) }
    func testStart4() throws { try starts(4) }
    func testStart5() throws { try starts(5) }
    func testStart6() throws { try starts(6) }
    func testStart7() throws { try starts(7) }
    func testStart8() throws { try starts(8) }
}
