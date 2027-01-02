import XCTest

/// The base of every new screen test: it starts the app cut off from the network, acts as a finger does (Finger.swift),
/// reads what the screen shows (Screen.swift) and knows the ways through the app (Places.swift). A test in
/// UITests/Behaviours/ uses these alone, and the rule checker (Tests/pipeline/check_rules.py) holds it to that.
///
/// The helpers come from the finger tests of December 2026 (UITests/Fable/, CornerBase and FingerTests), where they were
/// proven. Lines starting "FINGER" in the log carry what a test measured.
class FingerCase: XCTestCase {
    private(set) var app: XCUIApplication!
    /// The window's frame, asked for once after a launch or a turn: on a long article every question takes a while.
    var knownWindow: CGRect?
    /// This test has made the iPad's window small itself (makeTheWindowSmall).
    var madeSmall = false
    private let began = Date()

    var isPad: Bool { UIDevice.current.userInterfaceIdiom == .pad }

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        ToolWaits.watch { [weak self] in self?.say($0) }
    }

    override func tearDown() {
        app?.terminate()                     // first, so that a turn that never comes to rest cannot hold up what follows
        XCUIDevice.shared.orientation = .portrait
        ToolWaits.on()
        super.tearDown()
    }

    /// The screen at the moment of a failure is kept with the result, also when the app is no longer there: then it shows what is.
    override func record(_ issue: XCTIssue) {
        let a = XCTAttachment(screenshot: app?.state == .runningForeground ? app.screenshot() : XCUIScreen.main.screenshot())
        a.name = "at-the-failure"
        a.lifetime = .keepAlways
        add(a)
        if app?.state != .runningForeground { say("at the failure the app is not in front, its state is \(app?.state.rawValue ?? 0)") }
        super.record(issue)
    }

    func say(_ text: String) {
        print("FINGER \(isPad ? "ipad" : "iphone") \(name.dropFirst(2).dropLast()) \(Int(Date().timeIntervalSince(began)))s: \(text)")
    }

    // MARK: Starting the app

    enum Start {
        /// As new, in an empty folder, with the text size, the introduction and the last visit set for the test.
        case fresh
        /// In the app's own folder, so that `quitAndComeBack` finds it again. No open screen or place in a list is kept
        /// from an earlier test. Nothing the app remembers is set from outside: a test that needs a text size chooses it.
        case keeping
        /// After a quit: the app brings back what it kept.
        case comingBack
    }

    /// Starts the app. Every start is offline, or asks a test server on this machine alone (`-uiTestingSiteAt` and its
    /// port): any other is refused, so that no test can call the live site.
    /// `step`: the app's own text size, 1 to 1.35. `intro`: Home still has its introduction. `lastVisit`: when the reader was
    /// here before. `at`: the app is opened by this address, as a link in a message does it.
    func launch(_ start: Start = .fresh, _ more: [String] = [], textSize: String? = nil, step: Double = 1, intro: Bool = false,
                lastVisit: String = "", at address: String? = nil, environment: [String: String] = [:],
                file: StaticString = #filePath, line: UInt = #line) {
        var arguments = ["-uiTesting"] + more
        if !more.contains("-uiTestingSiteAt"), !more.contains("-uiTestingSiteDown") { arguments.append("-uiTestingOffline") }
        switch start {
        case .fresh: arguments += ["-uiTestingFreshFolder", "-uiTestingForgetPlace", "-latestLastVisit", lastVisit, "-introDismissed", intro ? "NO" : "YES", "-textStep", "\(step)"]
        case .keeping: arguments += ["-uiTestingRestore", "-uiTestingForgetPlace"]
        case .comingBack: arguments.append("-uiTestingRestore")
        }
        // The full run plays some tests in another state of the device: a place "..., turned" or "..., largest text" of the tree.
        let state = ProcessInfo.processInfo.environment["AM_STATE"] ?? ""
        let textSize = textSize ?? (state == "largest" ? "AccessibilityXXXL" : nil)
        if let textSize { arguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategory" + textSize] }
        guard Self.isCutOff(arguments) else {
            return XCTFail("refused to start the app: these switches would let it ask the live site: \(arguments)", file: file, line: line)
        }
        app.launchArguments = arguments
        app.launchEnvironment = environment
        knownWindow = nil
        if let address, let url = URL(string: address) {
            #if AM_ISOLATED_REGRESSION
            XCTFail("the build that is cut off hands nothing to the system: \(url)", file: file, line: line)
            #else
            app.open(url)
            #endif
        } else { app.launch() }
        // What the app brings back, or was asked for, may stand over the tabs.
        if start != .comingBack, address == nil, !more.contains("-uiTestingWidgets") {
            if isPad {
                XCTAssertTrue(comes(within: 60) { any("band-1").exists }, "Home did not load its cards", file: file, line: line)
                XCTAssertFalse(app.tabBars.firstMatch.exists, "the tablet has no tabs", file: file, line: line)
                XCTAssertFalse(app.outlines.firstMatch.exists, "the tablet has no sidebar", file: file, line: line)
            } else {
                XCTAssertTrue(comes(within: 60) { tab("Home").exists }, "the app did not come up with its Home tab", file: file, line: line)
            }
            settledLook(window, most: 1.5)
            keepTheWindowWhole("at the start", file: file, line: line)
            if state == "turned" { turn(.landscapeLeft, file: file, line: line) }
        }
    }

    /// Whether the app, started with these switches, can reach nothing outside this machine.
    static func isCutOff(_ arguments: [String]) -> Bool {
        guard arguments.contains("-uiTesting") else { return false }
        if arguments.contains("-uiTestingOffline") || arguments.contains("-uiTestingSiteDown") { return true }
        guard let at = arguments.firstIndex(of: "-uiTestingSiteAt"), at + 1 < arguments.count else { return false }
        return UInt16(arguments[at + 1]) != nil
    }

    /// The reader leaves the app for a while, without quitting it, and comes back.
    func leaveAndComeBack() {
        XCUIDevice.shared.press(.home)
        sleep(2)
        app.activate()
        _ = app.wait(for: .runningForeground, timeout: 10)
    }

    /// The app is put away, quit and started again, as a reader does overnight. It gets no hint of what it was showing.
    func quitAndComeBack(_ more: [String] = [], environment: [String: String] = [:]) {
        sleep(3)                             // the app writes the reader's place down every two seconds at most
        XCUIDevice.shared.press(.home)
        sleep(1)
        app.terminate()
        launch(.comingBack, more, environment: environment)
    }

    /// The reader goes to another app, the system's Settings, and comes back to this one, which was not quit. The Home button would
    /// not do: the simulated iPhone Duo does not answer it.
    func leaveAndReturn(file: StaticString = #filePath, line: UInt = #line) {
        let other = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
        other.launch()
        XCTAssertTrue(other.wait(for: .runningForeground, timeout: 15), "another app stands in front", file: file, line: line)
        sleep(2)
        app.activate()
        until("the app is back in front", within: 15, file: file, line: line) { isInReach(tab("Home")) }
        other.terminate()
    }

    /// The port of a made-up site on this machine, for the few tests that need one: the full run starts them and names them.
    func madeUpSite(_ name: String) throws -> String {
        let port = ProcessInfo.processInfo.environment[name] ?? ""
        guard UInt16(port) != nil else { throw XCTSkip("this run has no made-up site \(name)") }
        return port
    }
}
