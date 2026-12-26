import XCTest
import Network

/// Version 1.0 follows the website (owner's decision, 17 December 2026). This test proves the whole path on a
/// simulator, with no visit to the live site: a test server on 127.0.0.1 (Testing/follow-site/site-server.py) serves
/// version A of a small site (the site as the app ships it), the app launches and shows it, the server switches to
/// version B (Testing/follow-site/make-sites.py), Home is pulled to refresh, and each change must show: essay 10's new
/// words and its picture replaced under the same name, a new essay with its card, an essay removed, a changed About, a
/// new gallery picture, and a search word that exists only in version B. Then two bad app.json files (an HTML error
/// page, a half-built file) are served and pulled in turn, and nothing may change.
///
/// Runs only when the job gives the server's port (TEST_RUNNER_AM_SITE_PORT); otherwise it is skipped, so it can never
/// reach the live site. Every check prints a line starting "FOLLOW".
final class FollowTheSiteUITests: XCTestCase {
    var app: XCUIApplication!
    var port: UInt16 = 0
    var expect: [String: Any] = [:]

    override func setUpWithError() throws {
        continueAfterFailure = true
        XCUIDevice.shared.orientation = .portrait
        guard let p = ProcessInfo.processInfo.environment["AM_SITE_PORT"].flatMap(UInt16.init) else {
            throw XCTSkip("no test server (TEST_RUNNER_AM_SITE_PORT): this test never asks the live site")
        }
        port = p
        let e = try XCTUnwrap(control("/__am/expect"), "the server's expect.json")
        expect = try XCTUnwrap(try JSONSerialization.jsonObject(with: Data(e.utf8)) as? [String: Any])
        app = XCUIApplication()
        app.launchEnvironment["AM_SITE_TEST_ID"] = UUID().uuidString
        app.launchArguments += ["-uiTesting", "-uiTestingTrace", "-uiTestingSiteAt", String(port), "-uiTestingWatchFile", "hero.webp",
                                "-latestLastVisit", "", "-introDismissed", "YES"]
    }

    // MARK: Reporting

    private func say(_ text: String) {
        let line = "FOLLOW \(text)"
        print(line)
        XCTContext.runActivity(named: String(line.prefix(900))) { _ in }
    }

    private func check(_ ok: Bool, _ what: String) {
        say((ok ? "PASS " : "FAIL ") + what)
        XCTAssertTrue(ok, what)
    }

    private func shot(_ name: String) {
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = name
        a.lifetime = .keepAlways
        add(a)
    }

    // MARK: The test server (a plain GET on 127.0.0.1; the Network framework, so no ATS exception is needed)

    private func control(_ target: String) -> String? {
        guard let p = NWEndpoint.Port(rawValue: port) else { return nil }
        let c = NWConnection(host: "127.0.0.1", port: p, using: .tcp)
        let q = DispatchQueue(label: "follow-site-control")
        let done = DispatchSemaphore(value: 0)
        let buffer = Buffer()
        func receive() {
            c.receive(minimumIncompleteLength: 1, maximumLength: 1 << 20) { data, _, complete, error in
                if let data { buffer.data.append(data) }
                if complete || error != nil { done.signal() } else { receive() }
            }
        }
        c.stateUpdateHandler = { state in
            switch state {
            case .ready:
                c.send(content: Data("GET \(target) HTTP/1.1\r\nHost: 127.0.0.1\r\nConnection: close\r\n\r\n".utf8),
                       completion: .contentProcessed { _ in })
                receive()
            case .failed, .waiting: done.signal()
            default: break
            }
        }
        c.start(queue: q)
        _ = done.wait(timeout: .now() + 10)
        c.cancel()
        let text = q.sync { String(decoding: buffer.data, as: UTF8.self) }
        guard let r = text.range(of: "\r\n\r\n"), text.hasPrefix("HTTP/1.0 200") || text.hasPrefix("HTTP/1.1 200") else { return nil }
        return String(text[r.upperBound...])
    }

    /// The bytes of one answer, written on the connection's queue only.
    private final class Buffer: @unchecked Sendable { var data = Data() }

    private func use(_ version: String) {
        let r = control("/__am/use?v=\(version)")
        check(r == "ok \(version)", "the server now serves version \(version)")
    }

    private func asked(_ path: String) -> Int { Int(control("/__am/count?path=\(path)") ?? "") ?? -1 }

    // MARK: The app

    private func tab(_ name: String) -> XCUIElement {
        let inBar = app.tabBars.buttons[name]
        if inBar.exists { return inBar.firstMatch }
        let b = app.buttons[name].firstMatch
        if b.exists { return b }
        return app.cells[name].firstMatch
    }

    private func button(containing text: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }

    /// Every row title in Latest, read from its top to its end in short drags.
    private func latestLabels() -> Set<String> {
        tab("Latest").tap()
        sleep(1)
        tab("Latest").tap()   // a second tap goes back to the top
        sleep(1)
        var seen = Set<String>()
        var quiet = 0
        for _ in 0..<30 where quiet < 3 {
            let before = seen.count
            for b in app.buttons.allElementsBoundByIndex where !b.label.isEmpty { seen.insert(b.label) }
            quiet = seen.count == before ? quiet + 1 : 0
            let from = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.75))
            let to = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.35))
            from.press(forDuration: 0.05, thenDragTo: to, withVelocity: .default, thenHoldForDuration: 0.3)
        }
        tab("Latest").tap()
        return seen
    }

    private func latestHas(_ title: String, in labels: Set<String>) -> Bool { labels.contains { $0.contains(title) } }

    private func openFromLatest(_ title: String) -> Bool {
        tab("Latest").tap()
        sleep(1)
        tab("Latest").tap()
        let row = button(containing: title)
        if !row.waitForExistence(timeout: 6) || !row.isHittable {
            for _ in 0..<12 where !(row.exists && row.isHittable) { app.swipeUp(velocity: .slow) }
        }
        guard row.exists && row.isHittable else { return false }
        row.tap()
        return true
    }

    private func waitShown(_ seconds: Double = 40) -> Bool {
        app.staticTexts.matching(NSPredicate(format: "identifier == 'reader-trace' AND label CONTAINS 'state: shown'"))
            .firstMatch.waitForExistence(timeout: seconds)
    }

    private func pageHas(_ text: String, _ seconds: Double = 12) -> Bool {
        app.webViews.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch.waitForExistence(timeout: seconds)
    }

    /// How the page's hero.webp was served last: "served hero.webp <bytes> bytes from <where> in <n> ms".
    private func served() -> String {
        let t = app.staticTexts["reader-trace-watch"].firstMatch
        return t.exists ? t.label : ""
    }

    private func back() {
        let b = app.readerLogo
        if !(b.exists && b.isHittable) {
            let a = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3))
            a.press(forDuration: 0.02, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.7)))
            sleep(1)
        }
        if b.exists && b.isHittable { app.readerSwipeBack() } else {
            let close = app.buttons["Close"].firstMatch
            if close.exists && close.isHittable { close.tap() }
        }
        sleep(2)
    }

    /// Pull to refresh on Home, until the app asks the server for app.json again. If no pull is taken (a layout with
    /// nothing to pull), the app is quit and launched again: a launch always asks for the index. Says which.
    private func refresh(_ why: String) {
        let before = asked("/app.json")
        tab("Home").tap()
        sleep(1)
        tab("Home").tap()
        sleep(1)
        for attempt in 1...3 {
            let a = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.22))
            let b = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.85))
            a.press(forDuration: 0.1, thenDragTo: b, withVelocity: .slow, thenHoldForDuration: 0.6)
            for _ in 0..<10 where asked("/app.json") <= before { usleep(500_000) }
            if asked("/app.json") > before {
                say("\(why): pulled to refresh (attempt \(attempt)), app.json asked \(asked("/app.json") - before) time(s)")
                sleep(4)   // the index applied, the search words fetched
                return
            }
        }
        say("\(why): no pull taken; the app is launched again")
        app.terminate()
        app.launch()
        _ = tab("Home").waitForExistence(timeout: 40)
        for _ in 0..<20 where asked("/app.json") <= before { usleep(500_000) }
        check(asked("/app.json") > before, "\(why): app.json asked again after the launch")
        sleep(4)
    }

    private func gallery(_ total: Int) -> Bool {
        tab("Gallery").tap()
        sleep(1)
        // The count line is drawn in small capitals from lower-case text ("all 99 ai artworks").
        return app.staticTexts.matching(NSPredicate(format: "label ==[c] %@", "All \(total) AI artworks")).firstMatch.waitForExistence(timeout: 8)
    }

    private func search(_ word: String) -> Bool {
        app.buttons["Search"].firstMatch.tap()
        let field = app.textFields["search-field"]
        guard field.waitForExistence(timeout: 5) else { return false }
        field.tap()
        // The app keeps the last query in the field: clear it first.
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 40) + word + "\n")
        let found = app.staticTexts["1 result"].waitForExistence(timeout: 6)
        shot("search-\(word)")
        let done = app.buttons["Close search"].firstMatch
        if done.exists { done.tap() }
        sleep(1)
        return found
    }

    // B keeps the A search entries even though the catalog no longer contains essay 4.
    // Other essays still match its title, so an empty or unresponsive sheet cannot pass.
    private func checkSearchGroup(_ title: String, present: Bool, when: String) {
        app.buttons["Search"].firstMatch.tap()
        let field = app.textFields["search-field"].firstMatch
        guard field.waitForExistence(timeout: 5) else {
            check(false, "\(when): Search opens")
            return
        }
        let clear = app.buttons["Clear"].firstMatch
        if clear.exists { clear.tap() }
        field.tap()
        field.typeText(title + "\n")
        let groups = app.buttons.matching(identifier: "search-group")
        check(groups.firstMatch.waitForExistence(timeout: 6), "\(when): search still returns matching articles")
        if !present {
            // This surviving group confirms the new query has replaced the previous one.
            let survivor = groups.matching(NSPredicate(format: "label CONTAINS[c] %@", "The AI-Future Canon")).firstMatch
            check(survivor.waitForExistence(timeout: 6), "\(when): matching published essay remains")
        }
        let match = groups.matching(NSPredicate(format: "label CONTAINS[c] %@", title)).firstMatch
        let correct = present ? match.waitForExistence(timeout: 4) : match.waitForNonExistence(timeout: 4)
        check(correct, "\(when): \(title) search group present = \(present)")
        shot("search-inventory-\(when)")
        app.buttons["Close search"].firstMatch.tap()
        _ = field.waitForNonExistence(timeout: 5)
    }

    /// What must hold after version B, whatever was served since.
    private func checkB(_ when: String, full: Bool) {
        let newTitle = expect["newTitle"] as? String ?? "?"
        let removed = expect["removedTitle"] as? String ?? "?"
        let labels = latestLabels()
        check(latestHas(newTitle, in: labels), "\(when): Latest lists the new essay")
        check(!latestHas(removed, in: labels), "\(when): Latest no longer lists the removed essay (\(removed))")
        let picturesB = expect["picturesB"] as? Int ?? -1
        check(gallery(picturesB), "\(when): the gallery counts \(picturesB) pictures")
        check(search(expect["word"] as? String ?? "?"), "\(when): search finds the word only in version B")
        checkSearchGroup(removed, present: false, when: when)
        guard full else { return }
        // Home: the new essay's card.
        tab("Home").tap()
        sleep(1)
        let card = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", newTitle)).firstMatch
        for _ in 0..<24 where !card.exists { app.swipeUp(velocity: .default) }
        check(card.exists, "\(when): Home has the new essay's card")
        shot("home-new-card")
        // The gallery's new picture.
        _ = gallery(picturesB)
        let pic = app.buttons[expect["pictureTitle"] as? String ?? "?"].firstMatch
        for _ in 0..<40 where !pic.exists { app.swipeUp(velocity: .fast) }
        check(pic.exists, "\(when): the gallery shows the new picture")
    }

    // MARK: The test

    func testTheAppFollowsTheSite() {
        let newTitle = expect["newTitle"] as? String ?? "?"
        let removed = expect["removedTitle"] as? String ?? "?"
        let essay = "Same Camera, New Lens"
        let sentence = expect["newSentence"] as? String ?? "?"
        let about = expect["aboutSentence"] as? String ?? "?"
        let heroA = expect["heroBytesA"] as? Int ?? -1, heroB = expect["heroBytesB"] as? Int ?? -1
        let word = expect["word"] as? String ?? "?"

        // Version A: the app launches and shows the site as shipped.
        use("a")
        app.launch()
        check(tab("Home").waitForExistence(timeout: 40), "A: Home appears")
        for _ in 0..<20 where asked("/app.json") < 1 { usleep(500_000) }
        check(asked("/app.json") >= 1, "A: the launch asked the test server for app.json")
        sleep(2)
        shot("a-home")
        let labelsA = latestLabels()
        check(latestHas(removed, in: labelsA), "A: Latest lists \(removed)")
        check(!latestHas(newTitle, in: labelsA), "A: Latest has no new essay")
        check(gallery(expect["picturesA"] as? Int ?? -1), "A: the gallery counts \(expect["picturesA"] ?? "?") pictures")
        checkSearchGroup(removed, present: true, when: "A")
        check(!search(word), "A: search does not find the word of version B")
        check(openFromLatest(essay), "A: essay 10 opens")
        check(waitShown(), "A: essay 10 shown")
        check(!pageHas(sentence, 3), "A: essay 10 has the words as shipped")
        check(served().contains("served hero.webp \(heroA) bytes from app"), "A: the hero picture as shipped, from the app (\(heroA) bytes): \(served())")
        back()

        // Version B on the server; Home pulled.
        use("b")
        refresh("B")
        shot("b-home")
        checkB("B", full: true)

        // Essay 10: the copy on the device at once, the new words (and the new picture) on the next open.
        check(openFromLatest(essay), "B: essay 10 opens")
        check(waitShown(), "B: essay 10 shown (first open)")
        // Essay 10 is one of the three newest essays, which the keep pass fetches ahead after an index update: by the
        // first open the new copy may already be stored. Either way the page is served from the device at once.
        let s1 = served()
        check(s1.contains("served hero.webp \(heroA) bytes from kept copy") || s1.contains("served hero.webp \(heroB) bytes from store"),
              "B first open: hero.webp served from the device at once: \(s1)")
        back()
        sleep(3)
        check(openFromLatest(essay), "B: essay 10 opens again")
        check(waitShown(), "B: essay 10 shown (second open)")
        check(pageHas(sentence), "B: essay 10 shows its new words")
        let s2 = served()
        check(s2.contains("served hero.webp \(heroB) bytes from store"), "B: the picture replaced under the same name (\(heroB) bytes): \(s2)")
        shot("b-essay-10")
        back()

        // The new essay opens from the network.
        check(openFromLatest(newTitle), "B: the new essay opens")
        check(waitShown(), "B: the new essay shown")
        check(pageHas(expect["newText"] as? String ?? "?"), "B: the new essay's words")
        shot("b-new-essay")
        back()

        // About: the copy in the app at once, version B's About on the next open.
        for n in 1...2 {
            app.buttons["Menu"].firstMatch.tap()
            let settings = app.buttons["Settings"].firstMatch
            guard settings.waitForExistence(timeout: 6) else { check(false, "B: Settings in Menu"); break }
            settings.tap()
            let row = button(containing: "About Artificial Minds")
            guard row.waitForExistence(timeout: 6) else { check(false, "B: About in Settings"); break }
            row.tap()
            check(waitShown(), "B: About shown (open \(n))")
            // Open 1: the copy in the app at once (About is not kept ahead); the new page is fetched behind it.
            if n == 1 { check(!pageHas(about, 3), "B: About's first open shows the copy in the app") }
            if n == 2 { check(pageHas(about), "B: About shows version B's words"); shot("b-about") }
            back()
            let done = app.buttons["Done"].firstMatch
            if done.waitForExistence(timeout: 3) { done.tap(); sleep(1) }
            sleep(2)
        }

        // Bad files next: nothing may change.
        for bad in ["bad-html", "bad-half"] {
            use(bad)
            refresh(bad)
            shot("\(bad)-home")
            checkB(bad, full: false)
        }
        use("b")
    }
}
