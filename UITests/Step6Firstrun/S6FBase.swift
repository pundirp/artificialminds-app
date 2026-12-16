import XCTest
import UIKit

/// Step 6 tester firstrun: shared helpers. Screenshots go straight to the host folder named by TEST_RUNNER_S6_OUT
/// as <seq>__<test>__<label>.png (the workflow scales and pushes them), and every step prints a line "S6F t=<s> ...".
class S6FBase: XCTestCase {
    var app: XCUIApplication!
    static var counter = 0
    static var started = Date()

    var env: [String: String] { ProcessInfo.processInfo.environment }
    var outDir: URL? {
        guard let o = env["S6_OUT"], !o.isEmpty else { return nil }
        let u = URL(fileURLWithPath: o)
        try? FileManager.default.createDirectory(at: u, withIntermediateDirectories: true)
        return u
    }
    var testTag: String {
        let n = name.components(separatedBy: " ").last ?? name
        return n.replacingOccurrences(of: "]", with: "")
    }

    override func setUp() {
        continueAfterFailure = true
        S6FBase.started = Date()
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication()
    }

    func say(_ text: String) {
        print("S6F t=\(String(format: "%.2f", Date().timeIntervalSince(S6FBase.started))) \(testTag) \(text)")
    }

    func shot(_ label: String) {
        let s = XCUIScreen.main.screenshot()
        S6FBase.counter += 1
        let clean = label.replacingOccurrences(of: " ", with: "-").replacingOccurrences(of: "/", with: "-")
        let file = String(format: "%04d", S6FBase.counter) + "__" + testTag + "__" + clean
        say("shot \(file)")
        if let d = outDir { try? s.pngRepresentation.write(to: d.appendingPathComponent(file + ".png")) }
    }
}
