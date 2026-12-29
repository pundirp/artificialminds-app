import XCTest

// Scratch, never merge: puts the widget on the simulator's Home Screen and takes pictures.
final class M22WidgetProbe: XCTestCase {
    private let board = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    private let env = ProcessInfo.processInfo.environment
    private var tag: String { env["M22_TAG"] ?? "x" }
    private var pad: Bool { UIDevice.current.userInterfaceIdiom == .pad }

    private func write(_ name: String, _ data: Data) {
        guard let dir = env["M22_OUT"] else { return }
        try? data.write(to: URL(fileURLWithPath: dir + "/\(tag)-\(name)"))
    }
    private func shot(_ name: String) { write(name + ".png", XCUIScreen.main.screenshot().pngRepresentation) }
    private func tree(_ name: String) { write(name + ".txt", Data(board.debugDescription.utf8)) }

    @discardableResult
    private func press(_ label: String, optional: Bool = false) -> Bool {
        let e = board.descendants(matching: .any).matching(NSPredicate(format: "label ENDSWITH[c] %@", label))
        guard e.firstMatch.waitForExistence(timeout: optional ? 5 : 15) else {
            tree("missing-" + label.replacingOccurrences(of: " ", with: "-")); shot("missing-" + label.replacingOccurrences(of: " ", with: "-"))
            if !optional { XCTFail("no \(label)") }
            return false
        }
        let all = e.allElementsBoundByIndex
        (all.first { $0.isHittable && $0.elementType == .button } ?? all.first { $0.isHittable } ?? e.firstMatch).tap()
        sleep(2)
        return true
    }

    private func home() {
        XCUIDevice.shared.press(.home); sleep(2)
        if XCUIApplication().state == .runningForeground { board.activate(); sleep(2) }        // the Duo has no answer to the button
    }

    /// The Home Screen's edit state, and one entry of its Edit menu.
    private func edit(_ entry: String, optional: Bool = false) -> Bool {
        // An empty place of the Home Screen: on the first page that has one.
        for _ in 0..<4 {
            board.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: pad ? 0.72 : 0.66)).press(forDuration: 1.8); sleep(2)
            if board.buttons["Edit"].firstMatch.waitForExistence(timeout: 3) { break }
            home(); for _ in 0..<2 { swipe() }
        }
        for _ in 0..<3 {
            guard press("Edit", optional: optional) else { return false }
            if board.descendants(matching: .any).matching(NSPredicate(format: "label ENDSWITH[c] %@", entry)).firstMatch.waitForExistence(timeout: 4) { return press(entry, optional: optional) }
        }
        return press(entry, optional: optional)
    }

    private func search(_ words: String) -> XCUIElementQuery {
        let field = board.searchFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 15), "no search field")
        field.tap(); sleep(1)
        let x = board.buttons["Clear text"].firstMatch
        if x.exists, x.isHittable { x.tap(); sleep(1); field.tap(); sleep(1) }
        field.typeText(words); sleep(3)
        return board.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", "Artificial Minds"))
    }

    private func pages(_ name: String) {
        home(); home()
        for page in 0..<4 {
            shot("\(name)-page\(page)")
            board.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.7))
                .press(forDuration: 0.05, thenDragTo: board.coordinate(withNormalizedOffset: CGVector(dx: 0.1, dy: 0.7)))
            sleep(2)
        }
        home()
    }

    private func add(_ n: Int) {
        home()
        guard edit("Add Widget") else { return }
        if n == 0 {
            for words in ["Still Point", "Artificial Minds"] {
                let found = search(words)
                print("M22 the list, searched for \(words): \(found.count) finds: \(found.allElementsBoundByIndex.prefix(6).map { "\($0.elementType.rawValue) \($0.label)" })")
                shot("list-\(words.replacingOccurrences(of: " ", with: "-"))")
            }
        } else { _ = search("Artificial") }
        let ours = board.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", "Artificial Minds"))
        XCTAssertTrue(ours.firstMatch.waitForExistence(timeout: 10), "the app is not in the list")
        let rows = ours.allElementsBoundByIndex.filter { $0.isHittable }
        (rows.first { $0.elementType == .cell || $0.elementType == .button } ?? rows.first ?? ours.firstMatch).tap()
        sleep(6)
        for _ in 0..<n {
            board.coordinate(withNormalizedOffset: CGVector(dx: pad ? 0.7 : 0.75, dy: 0.55))
                .press(forDuration: 0.01, thenDragTo: board.coordinate(withNormalizedOffset: CGVector(dx: pad ? 0.5 : 0.15, dy: 0.55)), withVelocity: .fast, thenHoldForDuration: 0)
            sleep(2)
        }
        sleep(4); shot("add-\(n)")
        press("Add Widget")
        sleep(1); home(); sleep(8); shot("home-\(n)")
    }

    private func look(_ name: String) {
        home()
        guard edit("Customize", optional: true) else { return shot("no-customize") }
        shot("customize")
        press(name, optional: true)
        sleep(2); shot("customize-\(name)")
        if name == "Clear" { tree("customize-tree") }
        home(); home(); sleep(40)
        pages(name.lowercased())
    }

    /// One size alone: what it needs in memory is read from its own words in the log.
    func testOne() {
        XCUIApplication().launch(); sleep(3)
        add(Int(env["M22_FAMILY"] ?? "") ?? 0)
        sleep(6)
    }

    func testAll() {
        XCUIApplication().launch(); sleep(3)
        for n in (env["M22_FAMILIES"] ?? "0 1 2").split(separator: " ").compactMap({ Int($0) }) { add(n) }
        pages("plain"); tree("home-tree"); gallery("first-day")
        if pad {
            XCUIDevice.shared.orientation = .landscapeLeft; sleep(4); pages("turned")
            XCUIDevice.shared.orientation = .portrait; sleep(4)
        }
        taps()
        for name in ["Clear", "Tinted"] { look(name) }
    }

    /// The app's Gallery beside it: the same picture on the same day.
    private func gallery(_ name: String) {
        let app = XCUIApplication()
        app.launch(); sleep(3)
        let tab = app.tabBars.buttons["Gallery"].exists ? app.tabBars.buttons["Gallery"].firstMatch : app.buttons["Gallery"].firstMatch
        if tab.waitForExistence(timeout: 10) { tab.tap() }
        let today = app.buttons["gallery-today"].firstMatch
        print("M22 the Gallery, \(name): \(today.waitForExistence(timeout: 15) ? today.label : "nothing")")
        shot("gallery-\(name)")
        home()
    }

    /// A tap on each widget opens the app at the picture.
    private func taps() {
        let app = XCUIApplication()
        home(); home()
        var tapped = 0
        for page in 0..<4 {
            let widgets = board.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", "Today's picture"))
            for w in widgets.allElementsBoundByIndex.filter({ $0.isHittable && $0.frame.minX >= 0 && $0.frame.maxX <= board.frame.width + 1 }).prefix(3) {
                app.terminate(); sleep(1)
                let label = w.label, frame = w.frame
                w.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
                let title = app.descendants(matching: .any).matching(identifier: "viewer-title").firstMatch
                let came = title.waitForExistence(timeout: 25)
                print("M22 tap on page \(page), \(Int(frame.width)) x \(Int(frame.height)), \(label): \(came ? "the viewer shows \(title.label)" : "no viewer")")
                if tapped == 0 { sleep(2); shot("tapped") }
                tapped += 1
                home(); home()
                for _ in 0..<page { swipe() }
            }
            swipe()
        }
        print("M22 tapped \(tapped) widgets")
        home()
    }
    private func swipe() {
        board.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.7))
            .press(forDuration: 0.05, thenDragTo: board.coordinate(withNormalizedOffset: CGVector(dx: 0.1, dy: 0.7)))
        sleep(2)
    }

    /// The widget's own midnight, which this build has moved to a minute that the job knows.
    func testMidnight() {
        XCUIApplication().launch(); sleep(3)
        for n in (env["M22_FAMILIES"] ?? "0 1").split(separator: " ").compactMap({ Int($0) }) { add(n) }
        pages("plain")
        for name in ["Clear", "Tinted"] { look(name) }
        look("Default")
        let at = Double(env["M22_MIDNIGHT"] ?? "") ?? 0
        home(); home()
        print("M22 \(Int(at - Date().timeIntervalSince1970)) s before the widget's midnight")
        if at - Date().timeIntervalSince1970 > 5 { shot("before-midnight") }
        while Date().timeIntervalSince1970 < at + 20, at - Date().timeIntervalSince1970 < 900 { sleep(5) }
        shot("after-midnight-20s"); if !pad { gallery("after-midnight") }; sleep(40); shot("after-midnight-60s"); pages("next-day")
        // StandBy, if this simulator has it: locked, on its side.
        guard !pad else { return }
        XCUIDevice.shared.orientation = .landscapeLeft; sleep(2)
        let lock = NSSelectorFromString("pressLockButton")
        if XCUIDevice.shared.responds(to: lock) { XCUIDevice.shared.perform(lock) }
        sleep(8); shot("standby-1"); sleep(10); shot("standby-2")
    }
}
