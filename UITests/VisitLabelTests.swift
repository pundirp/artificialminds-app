import XCTest

/// The app's name on a visit (the owner's task of 14 December 2026): the About page, opened in the reader, holds the
/// label in the page's own world, where the page's count.js reads it. The reader's trace (under -uiTesting) prints
/// window.goatcounter.referrer once the page has finished loading. Each check prints a line starting "VISITLABEL".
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

    func testAboutCarriesTheLabel() {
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
        guard let r = line.range(of: "referrer: ") else { return XCTFail("the trace shows no referrer") }
        let label = String(line[r.upperBound...])
        say("label: \(label)")
        XCTAssertTrue(label.hasPrefix("Artificial Minds "), label)
        XCTAssertTrue(label.hasSuffix(", simulator"), label)
        if let device = expectedDevice {
            XCTAssertTrue(label.hasPrefix("Artificial Minds \(device) App "), "expected \(device): \(label)")
        }
    }
}
