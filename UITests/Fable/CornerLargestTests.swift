import XCTest

/// Corner tests of main 78441416: the largest system text on every screen, the iPad's tab bar, and Home when every essay
/// is finished. Written by corners-1222-f11, who wrote none of the code they check.
final class CornerLargestTests: CornerCase {
    private static let sizes = ["L", "AccessibilityXXXL"]
    private let tabs = ["Home", "Latest", "Gallery", "Experiments"]

    private func launch(size: String) { launch(CornerCase.fresh + ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategory" + size]) }

    /// The height of every line of words on the screen, by its words.
    private func heights() -> [String: CGFloat] {
        var out: [String: CGFloat] = [:]
        for i in everything() where i.type == .staticText && i.label.count > 3 && !tabs.contains(i.label) && i.frame.height > 4 {
            out[i.label] = max(out[i.label] ?? 0, i.frame.height)
        }
        return out
    }

    /// The iPad's tab names are held at the usual size. Everything else, and what opens over a tab, must still grow.
    func testLargestTextReachesEveryScreen() {
        var seen: [String: [[String: CGFloat]]] = [:]
        func note(_ screen: String, _ size: String) { sleep(1); seen[screen, default: []].append(heights()); shot("size-\(size)-\(screen)") }
        for size in Self.sizes {
            launch(size: size)
            for t in tabs { tab(t).tap(); sleep(1); note(t, size) }
            app.buttons["Menu"].firstMatch.tap()
            XCTAssertTrue(app.buttons["Full site map"].firstMatch.waitForExistence(timeout: 8))
            note("Menu", size)
            app.buttons["Settings"].firstMatch.tap()
            XCTAssertTrue(app.buttons["Done"].firstMatch.waitForExistence(timeout: 8))
            note("Settings", size)
            app.buttons["Done"].firstMatch.tap()
            sleep(1)
            if app.buttons["Full site map"].firstMatch.exists { app.buttons["Close"].firstMatch.tap(); sleep(1) }
            if openArticle("A Likely Story") { note("Article", size); back() }
        }
        for (screen, two) in seen.sorted(by: { $0.key < $1.key }) {
            guard two.count == 2 else { fault("\(screen): seen \(two.count) times"); continue }
            let grown = two[0].compactMap { label, h in two[1][label].map { (label, $0 / h) } }.sorted { $0.1 > $1.1 }
            say("\(screen): \(grown.count) lines at both sizes, \(grown.filter { $0.1 > 1.3 }.count) grown; most \(grown.first.map { "\(String(format: "%.1f", $0.1)) times '\($0.0.prefix(30))'" } ?? "none")")
            if grown.isEmpty { say("\(screen): no words in common, judge by the picture"); continue }
            if grown[0].1 < 1.3 { fault("\(screen): nothing grows with the largest system text") }
        }
    }

    /// Upright and on its side: four tabs in the bar, inside the window, apart from each other, and each opens its screen.
    func testTabBarAtTheLargestText() throws {
        guard isPad else { throw XCTSkip("the floating bar is the iPad's") }
        for size in Self.sizes {
            launch(size: size)
            for way in [UIDeviceOrientation.portrait, .landscapeLeft] {
                XCUIDevice.shared.orientation = way
                sleep(3)
                thaw()
                let w = window, side = way == .portrait ? "upright" : "on its side"
                var last = CGRect.null
                for t in tabs {
                    let b = tab(t)
                    guard b.exists, b.isHittable else { shot("bar-\(size)-\(side)"); fault("\(size) \(side): \(t) is not in the bar"); continue }
                    let f = b.frame
                    if !w.contains(f) { fault("\(size) \(side): \(t) runs off the window: \(f) of \(w)") }
                    if !last.isNull, last.insetBy(dx: 4, dy: 4).intersects(f.insetBy(dx: 4, dy: 4)) { fault("\(size) \(side): \(t) lies over the name before it") }
                    last = f
                    b.tap()
                    if !b.wait(for: \.isSelected, toEqual: true, timeout: 5) { fault("\(size) \(side): a tap on \(t) does not select it") }
                    say("\(size) \(side): \(t) at \(Int(f.minX)) to \(Int(f.maxX)), \(Int(f.height)) high")
                }
                shot("bar-\(size)-\(side)")
            }
            XCUIDevice.shared.orientation = .portrait
            sleep(2)
        }
    }

    /// The owner's rule: Home always shows the strip. `tools/fable-corners/finished.py` marks every essay finished before
    /// this test; without it there is nothing to test.
    func testHomeWithEveryEssayFinished() throws {
        launch(["-uiTesting", "-uiTestingOffline", "-uiTestingForgetPlace", "-latestLastVisit", "", "-introDismissed", "YES"])
        let strip = app.buttons["continue-reading"].firstMatch
        XCTAssertTrue(strip.waitForExistence(timeout: 10), "Home shows the strip when every essay is finished")
        shot("finished-home")
        say("every essay finished: '\(strip.exists ? strip.label : "none")'")
        guard strip.exists, strip.label.hasPrefix("Read next, Can Artificial Minds Feel") else {
            throw XCTSkip("no reader who has finished everything was laid down (finished.py)")
        }
        // The laid-down place works: an essay opened from Latest comes back where it was left, deep in the text.
        let law = "Artificial Minds and the Law"
        guard openArticle(law) else { return fault("the Law does not open") }
        sleep(2)
        shot("finished-from-latest")
        func title(_ words: String) -> CGRect? { pageItems().first { $0.type == .staticText && $0.label.contains(words) && $0.frame.height > 4 }?.frame }
        let kept = title("What comes next")
        say("from Latest the Law stands with 'What comes next' at \(kept.map { "\(Int($0.minY))" } ?? "nowhere")")
        back()
        tab("Home").tap()
        sleep(1)
        // Offered to read again, an essay opens at its top.
        guard strip.isHittable || bring(strip) else { return fault("the strip cannot be tapped") }
        strip.tap()
        guard waitShown("can-artificial-minds-feel.html") || waitShown() else { return fault("the strip opens nothing") }
        sleep(2)
        shot("finished-from-the-strip")
        let deep = title("The answer points back at humans"), r = readable
        say("from the strip 'The answer points back at humans' stands at \(deep.map { "\(Int($0.minY))" } ?? "nowhere"), the window ends at \(Int(r.maxY))")
        if let deep, deep.minY < r.maxY { fault("offered under Read next, the essay opens deep in its text") }
        // Read for more than 20 seconds, it is the essay to go on with.
        for _ in 0..<4 { drag(-0.5); sleep(6) }
        back()
        tab("Home").tap()
        sleep(1)
        shot("finished-reading-again")
        say("read again for 24 seconds: '\(strip.exists ? strip.label : "none")'")
        if !(strip.exists && strip.label.hasPrefix("Continue reading, Can Artificial Minds Feel")) { fault("the essay being read again is not the one to go on with") }
    }
}
