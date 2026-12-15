import XCTest
@testable import AMCore

/// The test flag (Pundir, 14 December 2026): defaults per kind of build, and overrides both ways.
final class BuildFlagsTests: XCTestCase {
    func testDefaults() {
        XCTAssertFalse(BuildFlags(isTestBuild: true).isOn(.countVisits), "a simulator build counts no visit")
        XCTAssertFalse(BuildFlags(isTestBuild: false).isOn(.countVisits), "version 1 counts no visit on a device")
        XCTAssertFalse(BuildFlags(isTestBuild: true, arguments: ["app"], environment: [:]).isOn(.countVisits))
    }

    /// Version 1 (Pundir, 15 December 2026): counting is off on devices and in simulators, by one line.
    func testVersionOneCountsNothing() {
        XCTAssertFalse(BuildFlags.countVisitsOnDevices, "version 1 counts no visits; a later release turns this line on")
        XCTAssertEqual(VisitCounter.mode(BuildFlags(isTestBuild: false)), .off, "device: off")
        XCTAssertEqual(VisitCounter.mode(BuildFlags(isTestBuild: true)), .off, "simulator: off")
        // A device in mode off gets the simulator's old rule list, rule for rule, and no count.js.
        XCTAssertEqual(VisitCounter.contentRules(VisitCounter.mode(BuildFlags(isTestBuild: false))), VisitCounter.contentRules(.off))
        XCTAssertFalse(VisitCounter.mode(BuildFlags(isTestBuild: false)).runsScript)
        XCTAssertFalse(VisitCounter.mode(BuildFlags(isTestBuild: false)).sendsCount)
    }

    /// What the later release gets when it sets `countVisitsOnDevices` to true: devices count, simulators still do not.
    func testTheLineTurnsDevicesOnAndLeavesSimulatorsOff() {
        XCTAssertTrue(BuildFlags.defaultValue(.countVisits, isTestBuild: false, countVisitsOnDevices: true))
        XCTAssertFalse(BuildFlags.defaultValue(.countVisits, isTestBuild: true, countVisitsOnDevices: true))
        XCTAssertFalse(BuildFlags.defaultValue(.countVisits, isTestBuild: false, countVisitsOnDevices: false))
        XCTAssertFalse(BuildFlags.defaultValue(.countVisitsDryRun, isTestBuild: false, countVisitsOnDevices: true),
                       "with the line on, a device sends real counts (mode on), never a dry run")
    }

    /// Debug builds keep the overrides, so the dry-run UI tests still prove the counting code.
    func testDebugOverrideTurnsCountingOnAsADryRun() {
        let f = BuildFlags.forApp(isTestBuild: true, isDebugBuild: true, arguments: ["app", "-flag.countVisits", "YES"], environment: [:])
        XCTAssertTrue(f.isOn(.countVisits))
        XCTAssertTrue(f.isOn(.countVisitsDryRun))
        XCTAssertEqual(VisitCounter.mode(f), .dryRun, "a test that turns counting on gets a dry run, which sends nothing")
        XCTAssertFalse(f.isOn(.openMessageForm), "turning counting on does not open Safari from Settings")
        let e = BuildFlags.forApp(isTestBuild: true, isDebugBuild: true, arguments: [], environment: ["AM_FLAG_COUNT_VISITS": "1"])
        XCTAssertEqual(VisitCounter.mode(e), .dryRun)
    }

    /// A Release build ignores every override and takes the defaults alone.
    func testReleaseIgnoresOverrides() {
        let args = ["app", "-flag.countVisits", "YES", "-flag.countVisitsDryRun", "NO", "-flag.openMessageForm", "NO"]
        let env = ["AM_FLAG_COUNT_VISITS": "1", "AM_FLAG_COUNT_VISITS_DRY_RUN": "0", "AM_FLAG_OPEN_MESSAGE_FORM": "0"]
        for test in [true, false] {
            let release = BuildFlags.forApp(isTestBuild: test, isDebugBuild: false, arguments: args, environment: env)
            XCTAssertEqual(release, BuildFlags(isTestBuild: test), "Release, test build \(test): no overrides")
            XCTAssertTrue(release.overrides.isEmpty)
            XCTAssertEqual(VisitCounter.mode(release), .off)
            XCTAssertEqual(release.isOn(.openMessageForm), !test)
        }
        // The same arguments do act in a Debug build, so the test above proves the Release side ignores them.
        XCTAssertEqual(VisitCounter.mode(BuildFlags.forApp(isTestBuild: false, isDebugBuild: true, arguments: args, environment: env)), .on)
    }

    /// Settings > Send a message: opens the About page's form in Safari on a device, opens nothing in a test build.
    /// Its own switch, untied from counting.
    func testSendAMessageRow() {
        XCTAssertTrue(BuildFlags(isTestBuild: false).isOn(.openMessageForm), "device: opens Safari")
        XCTAssertFalse(BuildFlags(isTestBuild: true).isOn(.openMessageForm), "test build: opens nothing, traces the address")
        for line in [true, false] {
            XCTAssertTrue(BuildFlags.defaultValue(.openMessageForm, isTestBuild: false, countVisitsOnDevices: line),
                          "the row does not depend on counting")
            XCTAssertFalse(BuildFlags.defaultValue(.openMessageForm, isTestBuild: true, countVisitsOnDevices: line))
        }
        XCTAssertTrue(BuildFlags(isTestBuild: false, arguments: ["-flag.countVisits", "NO"], environment: [:]).isOn(.openMessageForm),
                      "counting off on a device leaves the row opening Safari")
        XCTAssertEqual(BuildFlags.Flag.openMessageForm.argumentName, "-flag.openMessageForm")
        XCTAssertEqual(BuildFlags.Flag.openMessageForm.environmentName, "AM_FLAG_OPEN_MESSAGE_FORM")
    }

    /// The paperwork follows the line: with counting off the app's privacy manifest declares no collected data, and
    /// with it on the manifest lists the three types of APP-PRIVACY.md section D.
    func testPrivacyManifestMatchesTheLine() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
        let data = try Data(contentsOf: root.appendingPathComponent("App/Resources/PrivacyInfo.xcprivacy"))
        let plist = try XCTUnwrap(PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any])
        let collected = try XCTUnwrap(plist["NSPrivacyCollectedDataTypes"] as? [[String: Any]])
        let types = Set(collected.compactMap { $0["NSPrivacyCollectedDataType"] as? String })
        XCTAssertEqual(plist["NSPrivacyTracking"] as? Bool, false)
        if BuildFlags.countVisitsOnDevices {
            XCTAssertEqual(types, ["NSPrivacyCollectedDataTypeProductInteraction", "NSPrivacyCollectedDataTypeCoarseLocation",
                                   "NSPrivacyCollectedDataTypeOtherDiagnosticData"], "counting on: Data Not Linked to You")
        } else {
            XCTAssertTrue(collected.isEmpty, "counting off: Data Not Collected, so the manifest lists no collected data")
        }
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
