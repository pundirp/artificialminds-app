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
    private let began = Date()

    var isPad: Bool { UIDevice.current.userInterfaceIdiom == .pad }

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    override func tearDown() {
        app?.terminate()                     // first, so that a turn that never comes to rest cannot hold up what follows
        XCUIDevice.shared.orientation = .portrait
        ToolWaits.on()
        super.tearDown()
    }

    /// The screen at the moment of a failure is kept with the result.
    override func record(_ issue: XCTIssue) {
        if app?.state == .runningForeground {
            let a = XCTAttachment(screenshot: app.screenshot())
            a.name = "at-the-failure"
            a.lifetime = .keepAlways
            add(a)
        }
        super.record(issue)
    }

    func say(_ text: String) {
        print("FINGER \(isPad ? "ipad" : "iphone") \(name.dropFirst(2).dropLast()) \(Int(Date().timeIntervalSince(began)))s: \(text)")
    }

    // MARK: Starting the app

    enum Start {
        /// As new, in an empty folder.
        case fresh
        /// With nothing kept from an earlier test, in the app's own folder, so that `quitAndComeBack` finds it again.
        case keeping
        /// After a quit: the app brings back what it kept.
        case comingBack
    }

    /// Starts the app. Every start is offline, or asks a test server on this machine alone (`-uiTestingSiteAt` and its
    /// port): any other is refused, so that no test can call the live site.
    func launch(_ start: Start = .fresh, _ more: [String] = [], textSize: String? = nil, environment: [String: String] = [:],
                file: StaticString = #filePath, line: UInt = #line) {
        var arguments = ["-uiTesting", "-latestLastVisit", "", "-introDismissed", "YES", "-textStep", "1"] + more
        if !more.contains("-uiTestingSiteAt") { arguments.append("-uiTestingOffline") }
        switch start {
        case .fresh: arguments += ["-uiTestingFreshFolder", "-uiTestingForgetPlace"]
        case .keeping: arguments += ["-uiTestingRestore", "-uiTestingForgetPlace"]
        case .comingBack: arguments.append("-uiTestingRestore")
        }
        if let textSize { arguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategory" + textSize] }
        // SCRATCH: this test's own planted fault, in the app, by a switch it had already, or in the page.
        let test = String(name.dropLast().split(separator: " ").last ?? "")
        arguments += ["-amPlant", test]
        var environment = environment
        switch test {
        case "testAPageHoldsStillAfterItOpens": arguments += ["-uiTestingOld", "NUDGE"]
        case "testAFingerThatRestsAndThenScrollsOpensNothing": arguments += ["-uiTestingOld", "DRAG"]
        case "testAnEssayCanBeReadToItsEnd": environment["AM_PROBE"] = """
            (function () {
              document.querySelectorAll('main *, body > *').forEach(function (e) {
                var y = e.getBoundingClientRect().top + scrollY;
                if (!e.children.length && y > 5000 && y < 11000) e.style.visibility = 'hidden';
              });
              return '';
            })()
            """
        case "testCopyLinkSaysThatItCopied": environment["AM_PROBE"] = """
            (function () {
              document.querySelectorAll('button').forEach(function (b) { if (b.textContent === 'Link copied') b.textContent = 'Copy link'; });
              if (!window.__plant) {
                window.__plant = new MutationObserver(function () { document.querySelectorAll('button').forEach(function (b) { if (b.textContent === 'Link copied') b.textContent = 'Copy link'; }); });
                window.__plant.observe(document.body, { childList: true, subtree: true, characterData: true });
              }
              return '';
            })()
            """
        default: break
        }
        guard Self.isCutOff(arguments) else {
            return XCTFail("refused to start the app: these switches would let it ask the live site: \(arguments)", file: file, line: line)
        }
        app.launchArguments = arguments
        app.launchEnvironment = environment
        knownWindow = nil
        app.launch()
        // What the app brings back may stand over the tabs.
        if start != .comingBack {
            XCTAssertTrue(tab("Home").waitForExistence(timeout: 60), "the app did not come up with its Home tab", file: file, line: line)
        }
    }

    /// Whether the app, started with these switches, can reach nothing outside this machine.
    static func isCutOff(_ arguments: [String]) -> Bool {
        guard arguments.contains("-uiTesting") else { return false }
        if arguments.contains("-uiTestingOffline") { return true }
        guard let at = arguments.firstIndex(of: "-uiTestingSiteAt"), at + 1 < arguments.count else { return false }
        return UInt16(arguments[at + 1]) != nil
    }

    /// The app is put away, quit and started again, as a reader does overnight.
    func quitAndComeBack() {
        sleep(3)                             // the app writes the reader's place down every two seconds at most
        XCUIDevice.shared.press(.home)
        sleep(1)
        app.terminate()
        launch(.comingBack)
    }
}
