import XCTest
import UIKit

/// Step 6 tester reviewer: shared helpers. Screenshots go straight to the host folder named by TEST_RUNNER_S6_OUT as
/// <seq>__<test>__<label>.png (the workflow scales and pushes them), and every step prints a line "S6R t=<s> ...".
/// The app under test is a Release build: it holds no test switch, so nothing here relies on a launch argument, and
/// every wait is explicit.
class S6RBase: XCTestCase {
    var app: XCUIApplication!
    static var counter = 0
    static var started = Date()
    let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    let safari = XCUIApplication(bundleIdentifier: "com.apple.mobilesafari")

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
    var isPad: Bool { UIDevice.current.userInterfaceIdiom == .pad }

    override func setUp() {
        continueAfterFailure = true
        S6RBase.started = Date()
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication()
    }

    func say(_ text: String) {
        let t = String(format: "%.2f", Date().timeIntervalSince(S6RBase.started))
        for line in text.components(separatedBy: "\n") { print("S6R t=\(t) \(testTag) \(line)") }
    }

    func shot(_ label: String) {
        let s = XCUIScreen.main.screenshot()
        S6RBase.counter += 1
        let clean = label.replacingOccurrences(of: " ", with: "-").replacingOccurrences(of: "/", with: "-")
        let file = String(format: "%04d", S6RBase.counter) + "__" + testTag + "__" + clean
        say("shot \(file)")
        if let d = outDir { try? s.pngRepresentation.write(to: d.appendingPathComponent(file + ".png")) }
    }

    func pause(_ s: Double) { usleep(UInt32(s * 1_000_000)) }

    /// Launches the app as a reviewer does (no argument) and waits for Home's first band. Seconds to Home, or -1.
    @discardableResult
    func launchToHome(_ args: [String] = [], label: String = "launch", timeout: Double = 90) -> Double {
        app.launchArguments = args
        let t0 = Date()
        app.launch()
        let ok = band(2).waitForExistence(timeout: timeout)
        let s = Date().timeIntervalSince(t0)
        say("\(label): home band-2 \(ok ? "present" : "MISSING") after \(String(format: "%.2f", s)) s, args \(args)")
        return ok ? s : -1
    }

    /// A Home band: on iPhone its identifier band-N; on iPad a column whose label starts "N. " (HomeColumns has no
    /// identifiers, run 3).
    func band(_ n: Int) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "identifier == %@ OR label BEGINSWITH %@", "band-\(n)", "\(n). ")).firstMatch
    }

    // MARK: The accessibility tree

    struct Node { let type: String; let id: String; let label: String; let value: String; let frame: CGRect }

    /// Every element of the app's tree, from one snapshot.
    func nodes(_ root: XCUIElement? = nil) -> [Node] {
        guard let snap = try? (root ?? app).snapshot() else { say("tree: snapshot failed"); return [] }
        var out: [Node] = []
        func walk(_ s: XCUIElementSnapshot) {
            let v = (s.value as? String) ?? ""
            out.append(Node(type: "\(s.elementType.rawValue)", id: s.identifier, label: s.label, value: v, frame: s.frame))
            for c in s.children { walk(c) }
        }
        walk(snap)
        return out
    }

    /// Words that must not show anywhere in a Release build's tree (identifiers, labels, values).
    let testWords = ["trace", "uitest", "uiTesting", "debug", "testflight", "beta", "dry run", "dryrun", "count-", "plain-tabs",
                     "fixture", "placeholder", "lorem", "TODO", "FIXME", "sitting ", "-flag."]

    /// Prints a census of the tree and every element whose identifier, label or value holds a test word.
    /// Web page text (inside a web view) is reported apart: an essay may use such a word in its prose.
    @discardableResult
    func treeCheck(_ label: String) -> Int {
        let all = nodes()
        let ids = Set(all.map { $0.id }.filter { !$0.isEmpty })
        var hits: [String] = []
        for n in all {
            for w in testWords {
                let hay = [n.id, n.label, n.value]
                if hay.contains(where: { $0.range(of: w, options: .caseInsensitive) != nil }) {
                    hits.append("type \(n.type) id '\(n.id)' label '\(n.label.prefix(120))' value '\(n.value.prefix(60))' word '\(w)' frame \(n.frame)")
                    break
                }
            }
        }
        say("tree \(label): \(all.count) elements, \(ids.count) identifiers, hits \(hits.count)")
        say("tree \(label) ids: " + String(ids.sorted().joined(separator: " ").prefix(1500)))
        for h in hits.prefix(30) { say("tree \(label) HIT \(h)") }
        return hits.count
    }

    /// The texts on the screen (static texts and buttons inside the window), for the log.
    func screenTexts(_ label: String, limit: Int = 60) {
        let all = nodes().filter { ($0.type == "\(XCUIElement.ElementType.staticText.rawValue)" || $0.type == "\(XCUIElement.ElementType.button.rawValue)") && !$0.label.isEmpty }
        let size = app.windows.firstMatch.frame
        let on = all.filter { $0.frame.intersects(size) && $0.frame.height > 2 }
        say("texts \(label): " + on.prefix(limit).map { "[\($0.label.prefix(70))]" }.joined(separator: " "))
    }

    // MARK: Moving about

    func tapIfThere(_ e: XCUIElement, _ name: String, wait: Double = 5) -> Bool {
        guard e.waitForExistence(timeout: wait) else { say("\(name): not found"); return false }
        if e.isHittable { e.tap() } else { e.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap() }
        say("\(name): tapped")
        return true
    }

    func button(_ label: String) -> XCUIElement { app.buttons[label].firstMatch }

    func anyButton(containing s: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", s)).firstMatch
    }

    func text(containing s: String) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", s)).firstMatch
    }

    func swipeUp(_ n: Int = 1) { for _ in 0..<n { drag(0.78, 0.28); pause(0.6) } }
    func swipeDown(_ n: Int = 1) { for _ in 0..<n { drag(0.3, 0.8); pause(0.6) } }

    func drag(_ from: CGFloat, _ to: CGFloat, x: CGFloat = 0.5) {
        let w = app.windows.firstMatch
        let a = w.coordinate(withNormalizedOffset: CGVector(dx: x, dy: from))
        let b = w.coordinate(withNormalizedOffset: CGVector(dx: x, dy: to))
        a.press(forDuration: 0.05, thenDragTo: b, withVelocity: .fast, thenHoldForDuration: 0.05)
    }

    /// Answers a system alert (Photos) by the button's label, from SpringBoard; the alert's text goes to the log.
    @discardableResult
    func answerAlert(_ choice: String, timeout: Double = 10) -> Bool {
        let alert = springboard.alerts.firstMatch
        guard alert.waitForExistence(timeout: timeout) else { say("alert: none within \(timeout) s"); return false }
        // One snapshot of the alert (live queries on it failed with "no matches" in run 3 on the iPad).
        guard let snap = try? alert.snapshot() else { say("alert: snapshot failed"); return false }
        var texts: [String] = []; var buttons: [(String, CGRect)] = []
        func walk(_ e: XCUIElementSnapshot) {
            if e.elementType == .staticText { texts.append(e.label) }
            if e.elementType == .button { buttons.append((e.label, e.frame)) }
            for c in e.children { walk(c) }
        }
        walk(snap)
        say("alert text: \(texts.joined(separator: " | "))")
        say("alert buttons: \(buttons.map { $0.0 }.joined(separator: " | "))")
        shot("system-alert")
        let pick = buttons.first { $0.0.lowercased() == choice.lowercased() } ?? buttons.first { $0.0.lowercased().contains(choice.lowercased()) }
        guard let (label, f) = pick else { say("alert: no button like \(choice)"); return false }
        springboard.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: f.midX, dy: f.midY)).tap()
        say("alert: answered \(label)")
        return true
    }

}
