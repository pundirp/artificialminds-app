import XCTest
@testable import AMCore

/// The test flag (Pundir, 14 December 2026): defaults per kind of build, and overrides both ways.
final class BuildFlagsTests: XCTestCase {
    func testDefaults() {
        XCTAssertFalse(BuildFlags(isTestBuild: true).isOn(.countVisits), "a simulator build counts no visit")
        XCTAssertTrue(BuildFlags(isTestBuild: false).isOn(.countVisits), "a device build counts")
        XCTAssertFalse(BuildFlags(isTestBuild: true, arguments: ["app"], environment: [:]).isOn(.countVisits))
    }

    func testNames() {
        XCTAssertEqual(BuildFlags.Flag.countVisits.argumentName, "-flag.countVisits")
        XCTAssertEqual(BuildFlags.Flag.countVisits.environmentName, "AM_FLAG_COUNT_VISITS")
    }

    func testArgumentOverridesBothWays() {
        XCTAssertTrue(BuildFlags(isTestBuild: true, arguments: ["app", "-flag.countVisits", "YES"], environment: [:]).isOn(.countVisits))
        XCTAssertFalse(BuildFlags(isTestBuild: false, arguments: ["app", "-flag.countVisits", "NO"], environment: [:]).isOn(.countVisits))
        // A value that is not a yes or a no leaves the default.
        XCTAssertFalse(BuildFlags(isTestBuild: true, arguments: ["-flag.countVisits", "maybe"], environment: [:]).isOn(.countVisits))
        XCTAssertFalse(BuildFlags(isTestBuild: true, arguments: ["-flag.countVisits"], environment: [:]).isOn(.countVisits))
    }

    func testEnvironmentOverridesBothWays() {
        XCTAssertTrue(BuildFlags(isTestBuild: true, arguments: [], environment: ["AM_FLAG_COUNT_VISITS": "1"]).isOn(.countVisits))
        XCTAssertTrue(BuildFlags(isTestBuild: true, arguments: [], environment: ["AM_FLAG_COUNT_VISITS": "on"]).isOn(.countVisits))
        XCTAssertFalse(BuildFlags(isTestBuild: false, arguments: [], environment: ["AM_FLAG_COUNT_VISITS": "0"]).isOn(.countVisits))
        XCTAssertFalse(BuildFlags(isTestBuild: false, arguments: [], environment: ["AM_FLAG_COUNT_VISITS": "false"]).isOn(.countVisits))
    }

    func testArgumentWinsOverEnvironment() {
        let f = BuildFlags(isTestBuild: true, arguments: ["-flag.countVisits", "NO"], environment: ["AM_FLAG_COUNT_VISITS": "1"])
        XCTAssertFalse(f.isOn(.countVisits))
    }
}
