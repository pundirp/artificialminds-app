import XCTest

// These read the trace through touch scrolling (swipes), which the Mac has not got. The counter and the label are
// AMCore and WebKit code that the Mac shares; the Mac's test build counts nothing (AM_TEST_BUILD in ci.yml).
#if !targetEnvironment(macCatalyst)

/// The app's name on a visit (the owner's task of 14 December 2026): the About page, opened in the reader, holds the
/// label in the page's own world, where the page's count.js reads it. The reader's trace (under -uiTesting) prints
/// window.goatcounter.referrer and no_onload once the page has finished loading; with the test flag's default in a
/// simulator build, no_onload is true (no visit is sent). Each check prints a line starting "VISITLABEL".
final class VisitLabelTests: XCTestCase {
    var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments += ["-uiTesting", "-latestLastVisit", "", "-introDismissed", "YES"]
    }

    private func say(_ text: String) {
        let line = "VISITLABEL \(name): \(text)"
        print(line)
        XCTContext.runActivity(named: line) { _ in }
    }

    /// The device the workflow named (TEST_RUNNER_AM_DEVICE), as the label names it; nil when not named.
    private var expectedDevice: String? {
        let d = ProcessInfo.processInfo.environment["AM_DEVICE"] ?? ""
        if d == "duo" { return "iPhone Duo" }
        if d.hasPrefix("ipad") { return "iPad" }
        if d.hasPrefix("iphone") { return "iPhone" }
        return nil
    }

    /// The About page's "finished" trace line, after a launch with these extra arguments.
    private func aboutLine(_ extra: [String] = []) -> String {
        app.launchArguments += extra
        app.launch()
        var up = false
        for _ in 0..<40 where !up { up = app.buttons["Home"].firstMatch.exists || app.cells["Home"].firstMatch.exists; if !up { sleep(1) } }
        XCTAssertTrue(up, "Home appears")
        app.buttons["Settings"].firstMatch.tap()
        let about = app.buttons["About Artificial Minds"].firstMatch
        XCTAssertTrue(about.waitForExistence(timeout: 8), "Settings opens")
        about.tap()
        let trace = app.staticTexts["reader-trace"].firstMatch
        XCTAssertTrue(trace.waitForExistence(timeout: 30), "About opens in the reader")
        var line = ""
        for _ in 0..<30 where line.isEmpty {
            line = trace.label.split(separator: "\n").first { $0.contains("finished:") && $0.contains("about.html") }.map(String.init) ?? ""
            if line.isEmpty { sleep(1) }
        }
        say(line.isEmpty ? "no finished line; trace: \(trace.label.prefix(600))" : line)
        return line
    }

    func testAboutCarriesTheLabel() {
        let line = aboutLine()
        // The test flag's default in a simulator build: the counter is told to send no visit.
        XCTAssertTrue(line.contains("no_onload: true"), "counting is off by default in a simulator build: \(line)")
        guard let r = line.range(of: "referrer: ") else { return XCTFail("the trace shows no referrer") }
        let label = String(line[r.upperBound...])
        say("label: \(label)")
        XCTAssertTrue(label.hasPrefix("Artificial Minds "), label)
        XCTAssertTrue(label.hasSuffix(", simulator"), label)
        if let device = expectedDevice {
            XCTAssertTrue(label.hasPrefix("Artificial Minds \(device) App "), "expected \(device): \(label)")
        }
    }

    /// One deliberate run can turn counting on in a simulator: the launch argument overrides the test flag.
    func testCountingCanBeTurnedOn() {
        let line = aboutLine(["-flag.countVisits", "YES"])
        XCTAssertTrue(line.contains("no_onload: false"), "counting on by the launch argument: \(line)")
        XCTAssertTrue(line.contains("referrer: Artificial Minds "), line)
    }
}

#endif
