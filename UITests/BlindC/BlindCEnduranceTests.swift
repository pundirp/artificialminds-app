import XCTest

/// Blind tester C: one long session (every piece, every chapter through Contents, every experiment, forty pictures),
/// then five minutes of random taps and swipes.
final class BlindCEnduranceTests: BlindCBase {

    static let essays = ["Can Artificial Minds Feel", "Artificial Minds and the Law", "Who Learns Faster", "A Likely Story",
                         "A Talking Machine of Your Own", "Who Killed Aldous Finch", "How Attention Works",
                         "The AI-Future Canon", "Your Order Is on the Truck", "Folding a Protein", "Same Camera"]
    static let experiments = ["The Mirror Search", "Human or Machine", "The Grammar Trap", "The Stitched Movie", "Where the Light Begins"]

    private func buttonLabels() -> [String] {
        guard let snap = try? app.snapshot() else { return [] }
        var out: [String] = []
        func walk(_ s: XCUIElementSnapshot) {
            if s.elementType == .button { out.append(s.label) }
            for c in s.children { walk(c) }
        }
        walk(snap)
        return out
    }

    func test1Journey() {
        launch()
        var log: [String] = []
        let t0 = Date()
        for (n, title) in BlindCEnduranceTests.essays.enumerated() {
            guard openFromLatest(title) else { log.append("\(title): no row"); continue }
            let shown = waitShown(45)
            sleep(1)
            shot(String(format: "e%02d-open", n))
            log.append(String(format: "%.0f s  %@: shown after %.1f s; %@", Date().timeIntervalSince(t0), title, shown, readerState()))
            // Contents: list the chapters, then go to each in turn
            let before = Set(buttonLabels())
            guard tapIf(app.buttons["Contents"].firstMatch, wait: 4) else { log.append("  no Contents"); back(); continue }
            sleep(1)
            let chapters = buttonLabels().filter { !before.contains($0) && $0 != "Close" && !$0.isEmpty }
            log.append("  contents: " + chapters.joined(separator: " | "))
            shot(String(format: "e%02d-contents", n))
            closeTop()
            for (k, ch) in chapters.enumerated() {
                app.swipeDown(velocity: .slow)   // the bars come back
                guard tapIf(app.buttons["Contents"].firstMatch, wait: 3) else { log.append("  \(ch): Contents gone"); continue }
                let b = app.buttons[ch].firstMatch
                if b.waitForExistence(timeout: 3) {
                    if !b.isHittable { app.swipeUp(velocity: .slow) }
                    let t = Date()
                    b.tap()
                    sleep(2)
                    shot(String(format: "e%02d-ch%02d", n, k + 1))
                    log.append(String(format: "  ch %d %@ (%.1f s) %@", k + 1, ch, Date().timeIntervalSince(t), readerState()))
                } else { log.append("  \(ch): not found"); closeTop() }
            }
            back()
            if app.state != .runningForeground { log.append("APP NOT RUNNING after \(title)"); launch() }
        }
        // The experiments
        for (n, e) in BlindCEnduranceTests.experiments.enumerated() {
            tab("Experiments").tap(); sleep(1)
            if tapIf(btn(e)) {
                sleep(8); shot(String(format: "x%02d", n))
                app.swipeUp(velocity: .slow); sleep(2); shot(String(format: "x%02d-down", n))
                log.append(String(format: "%.0f s  experiment %@", Date().timeIntervalSince(t0), e))
                closeTop()
            } else { log.append("experiment \(e): no row") }
        }
        // Forty pictures in the viewer, one after another with the arrow
        tab("Gallery").tap(); sleep(2)
        if tapIf(app.buttons["gallery-today"].firstMatch) {
            sleep(2)
            for i in 0..<42 {
                let t = Date()
                let arrows = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Picture '"))
                let next = arrows.count > 1 ? arrows.element(boundBy: 1) : arrows.firstMatch
                if !next.exists { log.append("picture \(i): no arrow"); break }
                next.tap()
                usleep(1_200_000)
                let title = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH '\u{201C}'")).firstMatch
                shot(String(format: "p%02d", i))
                log.append(String(format: "  picture %d %@ (%.1f s)", i, title.exists ? title.label : "?", Date().timeIntervalSince(t)))
            }
            // Back again quickly by swiping
            for _ in 0..<15 { app.swipeRight(velocity: .fast) }
            sleep(2); shot("p-swiped-back")
            closeTop()
        }
        log.append(String(format: "total %.0f s, app state %d", Date().timeIntervalSince(t0), app.state.rawValue))
        note("journey-log", log.joined(separator: "\n"))
        host("crash")
    }

    func test2Monkey() {
        launch()
        var g = SystemRandomNumberGenerator()
        var log: [String] = []
        let end = Date().addingTimeInterval(300)
        var n = 0, relaunches = 0
        while Date() < end {
            n += 1
            if app.state != .runningForeground {
                log.append("\(n): app state \(app.state.rawValue): activate")
                shot(String(format: "monkey-%04d-left-app", n))
                if safari.state == .runningForeground || app.state == .runningBackground || app.state == .runningBackgroundSuspended { app.activate() }
                else { relaunches += 1; launch() }
                continue
            }
            let x = Double.random(in: 0.05...0.95, using: &g), y = Double.random(in: 0.06...0.97, using: &g)
            let p = app.coordinate(withNormalizedOffset: CGVector(dx: x, dy: y))
            let r = Int.random(in: 0..<100, using: &g)
            var what = ""
            switch r {
            case 0..<55: p.tap(); what = "tap"
            case 55..<65: app.swipeUp(velocity: .fast); what = "swipeUp"
            case 65..<72: app.swipeDown(velocity: .fast); what = "swipeDown"
            case 72..<78: app.swipeLeft(); what = "swipeLeft"
            case 78..<84: app.swipeRight(); what = "swipeRight"
            case 84..<88: p.doubleTap(); what = "doubleTap"
            case 88..<91: p.press(forDuration: 1.0); what = "longPress"
            case 91..<94:
                let e = app.coordinate(withNormalizedOffset: CGVector(dx: 0.0, dy: y))
                e.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: y))); what = "edgeSwipeBack"
            case 94..<96:
                let tabs = ["Home", "Latest", "Gallery", "Experiments"]
                let t = tabs[Int.random(in: 0..<4, using: &g)]; tab(t).tap(); what = "tab \(t)"
            case 96..<98:
                XCUIDevice.shared.orientation = Bool.random(using: &g) ? .landscapeLeft : .portrait; what = "rotate"
            default:
                if app.keyboards.firstMatch.exists { app.typeText("ai "); what = "type" } else { p.tap(); what = "tap" }
            }
            log.append(String(format: "%d %@ %.2f,%.2f", n, what, x, y))
            usleep(UInt32.random(in: 150_000...700_000, using: &g))
            if n % 25 == 0 { shot(String(format: "monkey-%04d", n)) }
        }
        XCUIDevice.shared.orientation = .portrait
        shot("monkey-end")
        note("monkey-log", "actions \(n), relaunches \(relaunches)\n" + log.joined(separator: "\n"))
        host("crash")
    }
}
