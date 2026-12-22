import XCTest

/// Corner tests of the app as a whole: text sizes, turns, VoiceOver names, relaunches, outside links and addresses.
final class CornerAppTests: CornerCase {
    private let tabs = ["Home", "Latest", "Gallery", "Experiments"]

    private func describe(_ i: Seen) -> String {
        "'\(i.label.prefix(44))' \(i.id) [\(Int(i.frame.minX)),\(Int(i.frame.minY)) \(Int(i.frame.width))x\(Int(i.frame.height))]"
    }

    /// Words and buttons that lie over each other or run off the sides of the window, on the screen shown now.
    private func frames(_ screen: String) {
        let w = window
        let kinds: Set<XCUIElement.ElementType> = [.button, .staticText, .textField, .searchField, .switch, .link]
        let shown = everything().filter { i in
            kinds.contains(i.type) && !i.inWeb && i.frame.width > 2 && i.frame.height > 2 && i.frame.intersects(w)
                && !(i.label.isEmpty && i.id.isEmpty)
        }
        var bad: [String] = []
        for i in shown where i.frame.maxX > w.maxX + 2 || i.frame.minX < w.minX - 2 { bad.append("off the side: " + describe(i)) }
        // Words inside a button belong to it. Compared: a button with a button, words with words outside its own branch.
        for a in 0..<shown.count {
            for b in (a + 1)..<max(a + 1, shown.count) {
                let x = shown[a], y = shown[b]
                if x.path.starts(with: y.path) || y.path.starts(with: x.path) { continue }
                if x.parentButton || y.parentButton { continue }
                // The system's own tab bar reports each tab a little wider than it is drawn.
                if tabs.contains(x.label), tabs.contains(y.label), abs(x.frame.minY - y.frame.minY) < 1 { continue }
                let fx = x.frame.insetBy(dx: 2, dy: 2), fy = y.frame.insetBy(dx: 2, dy: 2)
                guard fx.intersects(fy) else { continue }
                let c = fx.intersection(fy), least = min(fx.width * fx.height, fy.width * fy.height)
                // The bars float over a list on purpose: only things of the same layer count.
                guard x.inScroll == y.inScroll, least > 0, c.width * c.height > 0.12 * least else { continue }
                bad.append("over each other: " + describe(x) + " and " + describe(y))
            }
        }
        say("frames \(screen): \(shown.count) things, \(bad.count) faults")
        if !bad.isEmpty { shot("frames-" + screen); fault("\(screen): " + bad.prefix(5).joined(separator: "; ")) }
    }

    /// The system's own audit. Cut words and missing names fail; the rest is noted.
    private func audit(_ screen: String, _ types: XCUIAccessibilityAuditType) {
        var lines: [String] = []
        do {
            try app.performAccessibilityAudit(for: types) { issue in
                let e = issue.element
                if let e, e.identifier.contains("trace") { return true }
                lines.append("\(issue.compactDescription) '\(e?.label.prefix(40) ?? "?")' \(e?.identifier ?? "") \(e.map { "\($0.frame)" } ?? "")")
                return true
            }
        } catch { say("audit \(screen) threw \(error)") }
        say("audit \(screen): \(lines.count)" + (lines.isEmpty ? "" : " " + lines.prefix(8).joined(separator: " | ")))
        if !lines.isEmpty { shot("audit-" + screen); fault("\(screen): the audit finds \(lines.count): " + lines.prefix(5).joined(separator: " | ")) }
    }

    /// Buttons, links and fields with no name for VoiceOver.
    private func names(_ screen: String) {
        let w = window
        let all = everything()
        // Not a fault: a field with a placeholder (VoiceOver reads it; the system's audit agrees), and the empty shell
        // round a named button of the same place.
        let bare = all.filter { [.button, .link, .switch, .slider].contains($0.type) && $0.label.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                && $0.frame.width > 2 && $0.frame.height > 2 && $0.frame.intersects(w)
        }.filter { b in !all.contains { !$0.label.isEmpty && $0.type != .image && $0.frame.width > 2 && b.frame.insetBy(dx: -4, dy: -4).contains($0.frame) } }
        say("names \(screen): \(bare.count) without a name")
        if !bare.isEmpty { shot("names-" + screen); fault("\(screen): \(bare.count) controls have no name: " + bare.prefix(4).map(describe).joined(separator: "; ")) }
    }

    private func openMenu() { app.buttons["Menu"].firstMatch.tap(); _ = app.buttons["Full site map"].firstMatch.waitForExistence(timeout: 6); sleep(1) }
    private func openSettings() {
        openMenu()
        app.buttons["Settings"].firstMatch.tap()
        _ = app.buttons["Done"].firstMatch.waitForExistence(timeout: 8)
        sleep(1)
    }
    private func closeSheet() {
        for b in ["Done", "Close"] where app.buttons[b].firstMatch.exists && app.buttons[b].firstMatch.isHittable { app.buttons[b].firstMatch.tap(); break }
        sleep(1)
    }

    // MARK: Text sizes

    private func everyScreen(_ size: String, _ check: (String) -> Void) {
        for t in tabs {
            let e = tab(t)
            if !(e.exists && e.isHittable) { shot("no-tab-\(size)-\(t)"); fault("\(size): the \(t) tab cannot be tapped"); continue }
            e.tap()
            sleep(2)
            check("\(t) \(size)")
            drag(-0.5); drag(-0.5)
            sleep(1)
            check("\(t) further down \(size)")
        }
        openMenu(); check("Menu \(size)"); closeSheet()
        openSettings(); check("Settings \(size)"); drag(-0.5); sleep(1); check("Settings further down \(size)"); closeSheet()
    }

    /// The four sizes the app offers in Settings, each with every tab.
    func testAppSizesOnEveryTab() {
        for step in ["1.0", "1.1", "1.2", "1.35"] {
            launch(Self.fresh + ["-textStep", step])
            everyScreen("at \(step)") { frames($0) }
        }
    }

    private func systemSize(_ name: String, _ category: String) {
        launch(Self.fresh + ["-UIPreferredContentSizeCategoryName", category])
        everyScreen(name) { screen in
            frames(screen)
            audit(screen, [.textClipped])
        }
    }
    func testSystemSizeUsual() { systemSize("usual", "UICTContentSizeCategoryL") }
    func testSystemSizeXXXL() { systemSize("XXXL", "UICTContentSizeCategoryXXXL") }
    func testSystemSizeLargest() { systemSize("AX5", "UICTContentSizeCategoryAccessibilityXXXL") }

    // MARK: VoiceOver names

    func testEveryButtonHasAName() {
        launch()
        for t in tabs { tab(t).tap(); sleep(2); names(t); audit(t, [.sufficientElementDescription, .trait]) }
        openMenu(); names("Menu"); audit("Menu", [.sufficientElementDescription, .trait])
        app.buttons["Full site map"].firstMatch.tap(); sleep(1); names("Site map"); closeSheet()
        openSettings(); names("Settings"); audit("Settings", [.sufficientElementDescription, .trait]); closeSheet()
        app.buttons["Search"].firstMatch.tap(); sleep(2); names("Search"); audit("Search", [.sufficientElementDescription, .trait])
        let field = app.textFields["search-field"].firstMatch
        if field.waitForExistence(timeout: 5) { field.tap(); field.typeText("camera"); sleep(2); names("Search results") }
        closeSheet()
        tab("Gallery").tap()
        any("gallery-today").tap()
        _ = any("viewer-close").waitForExistence(timeout: 10)
        sleep(2); names("Viewer"); audit("Viewer", [.sufficientElementDescription, .trait])
        any("viewer-close").tap(); sleep(1)
        for x in ["The Mirror Search", "Human or Machine", "The Grammar Trap", "The Stitched Movie", "Where the Light Begins"] {
            guard openExperiment(x) else { fault("\(x) does not open"); continue }
            sleep(1); names(x)
            app.buttons["Close"].firstMatch.tap(); sleep(1)
        }
        if openArticle("Same Camera") { names("Reader") }
    }

    // MARK: Turns

    /// What stands nearest the top of the readable part, with its words.
    private func atTop() -> Seen? {
        let r = readable
        return everything().filter { [.staticText, .button].contains($0.type) && $0.label.count > 6 && $0.frame.minY >= r.minY - 4 && $0.frame.maxY < r.maxY - 40
            && $0.inScroll && $0.frame.height > 8 && !["Home", "Latest", "Gallery", "Experiments"].contains($0.label) }.min { $0.frame.minY < $1.frame.minY }
    }

    private func turn(_ screen: String, inPage: Bool = false) {
        sleep(1)
        let items = inPage ? pageItems() : everything()
        let r = readable
        let words = items.filter { [.staticText, .button].contains($0.type) && $0.label.count > 12 && r.contains(CGPoint(x: $0.frame.midX, y: $0.frame.midY)) && ($0.inScroll || inPage) }
            .sorted { $0.frame.minY < $1.frame.minY }
        guard !words.isEmpty else { shot("turn-\(screen)-nothing"); return fault("\(screen): nothing to hold on to before the turn") }
        shot("turn-\(screen)-before")
        say("turn \(screen), in sight before: \(words.map { String($0.label.prefix(24)) })")
        XCUIDevice.shared.orientation = .landscapeLeft
        sleep(4)
        if !inPage { say("turn \(screen), in sight after: \(everything().filter { $0.type == .button && $0.label.count > 6 && $0.frame.intersects(window) && $0.inScroll }.map { String($0.label.prefix(24)) })") }
        shot("turn-\(screen)-landscape")
        let w = window
        if w.width < w.height { return fault("\(screen): the screen did not turn") }
        func visible(_ s: Seen) -> CGRect? {
            let q = (inPage ? app.webViews.descendants(matching: .any) : app.descendants(matching: .any)).matching(NSPredicate(format: "label == %@", String(s.label)))
            guard s.label.count < 120, q.firstMatch.exists else { return nil }
            return q.firstMatch.frame
        }
        let kept = words.filter { visible($0).map { $0.intersects(window) && $0.maxY > 40 } ?? false }
        say("turn \(screen): \(words.count) lines in sight before, \(kept.count) of them after the turn; first '\(words[0].label.prefix(40))'")
        if kept.isEmpty { fault("\(screen): after the turn none of the lines in sight before is on the screen") }
        XCUIDevice.shared.orientation = .portrait
        sleep(4)
        let first = kept.first ?? words[0]
        let now = visible(first)
        say("turn \(screen): '\(first.label.prefix(40))' stood at \(Int(first.frame.minY)), back upright at \(now.map { "\(Int($0.minY))" } ?? "nowhere")")
        if now == nil || abs(now!.minY - first.frame.minY) > window.height * 0.35 {
            shot("turn-\(screen)-back")
            fault("\(screen): after a turn and back the place moved from \(Int(first.frame.minY)) to \(now.map { "\(Int($0.minY))" } ?? "nowhere")")
        }
    }

    func testTurnKeepsThePlaceOnEveryTab() {
        launch()
        for t in tabs {
            tab(t).tap()
            sleep(2)
            drag(-0.55); drag(-0.55)
            turn(t)
        }
    }

    func testTurnKeepsThePlaceInPages() {
        launch()
        if openArticle("Folding a Protein") {
            for _ in 0..<9 { drag(-0.6) }
            sleep(2)
            turn("reader", inPage: true)
            back()
        }
        if openExperiment("The Stitched Movie") {
            for _ in 0..<4 { drag(-0.6) }
            sleep(1)
            turn("experiment", inPage: true)
        }
    }

    // MARK: Relaunch

    private static let returning = ["-uiTesting", "-uiTestingOffline", "-latestLastVisit", "", "-introDismissed", "YES", "-uiTestingRestore"]
    private func again() {
        sleep(3)
        XCUIDevice.shared.press(.home)
        sleep(2)
        app.terminate()
        sleep(1)
        app.launchArguments = Self.returning
        app.launch()
        sleep(8)
    }

    func testRelaunchReturnsToEveryScreen() {
        launch(Self.returning + ["-uiTestingForgetPlace"])
        for t in ["Latest", "Gallery", "Experiments", "Home"] {
            tab(t).tap(); sleep(1)
            if t != "Home" { drag(-0.6) }
            sleep(2)
            let mark = atTop()
            again()
            let on = tab(t).isSelected
            let now = mark.flatMap { m in app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", m.label)).firstMatch }
            let place = now?.exists == true ? now!.frame : nil
            say("relaunch on \(t): selected \(on); '\(mark?.label.prefix(40) ?? "-")' from \(mark.map { "\(Int($0.frame.minY))" } ?? "-") to \(place.map { "\(Int($0.minY))" } ?? "nowhere")")
            if !on { shot("relaunch-\(t)"); fault("a relaunch on \(t) does not return to it") }
            if let mark, place == nil || abs(place!.minY - mark.frame.minY) > window.height * 0.4 { shot("relaunch-\(t)-place"); fault("a relaunch on \(t) loses the place in the list") }
        }
        // An experiment.
        if openExperiment("The Grammar Trap") {
            again()
            let up = app.webViews.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Lift the subject'")).firstMatch.waitForExistence(timeout: 25)
            say("relaunch in an experiment: back in it \(up)")
            if !up { shot("relaunch-experiment"); fault("a relaunch in an experiment does not return to it") }
            app.buttons["Close"].firstMatch.tap(); sleep(1)
        }
        // A picture.
        tab("Gallery").tap(); tab("Gallery").tap(); sleep(2)
        if any("gallery-today").waitForExistence(timeout: 8) {
            any("gallery-today").tap()
            _ = any("viewer-title").waitForExistence(timeout: 10)
            sleep(2)
            let title = any("viewer-title").label
            again()
            let now = any("viewer-title").exists ? any("viewer-title").label : "none"
            say("relaunch in the viewer: '\(title)' then '\(now)'")
            if now != title { shot("relaunch-viewer"); fault("a relaunch in the viewer: '\(title)' then '\(now)'") }
            if any("viewer-close").exists { any("viewer-close").tap(); sleep(1) }
        }
        // An article at its place.
        if openArticle("Your Order Is on the Truck") {
            for _ in 0..<5 { drag(-0.6) }
            sleep(3)
            let r = readable
            let all = pageItems(), times = Dictionary(all.filter { $0.type == .staticText }.map { ($0.label, 1) }, uniquingKeysWith: +)
            // Words the page has once: a chapter's name stands in the list of chapters and over the chapter.
            let line = all.first { $0.type == .staticText && times[$0.label] == 1 && (20...110).contains($0.label.count) && r.contains(CGPoint(x: $0.frame.midX, y: $0.frame.midY)) }
            again()
            let shown = waitShown("your-order-is-on-the-truck.html", 25)
            sleep(3)
            let f = line.map { app.webViews.staticTexts[$0.label].firstMatch }
            say("relaunch in an article: shown \(shown); line '\(line?.label.prefix(40) ?? "-")' from \(line.map { "\(Int($0.frame.minY))" } ?? "-") to \(f?.exists == true ? "\(Int(f!.frame.minY))" : "nowhere")")
            if !shown { shot("relaunch-article"); fault("a relaunch in an article does not return to it") }
            else if let line, let f, !f.exists || abs(f.frame.minY - line.frame.minY) > r.height * 0.5 { shot("relaunch-article-place"); fault("a relaunch in an article loses the line being read") }
        }
    }

    /// About has no place of its own in the app's memory (openScreenKey keeps pieces alone).
    func testRelaunchInAbout() {
        launch(Self.returning + ["-uiTestingForgetPlace"])
        openMenu()
        let about = app.buttons["About Artificial Minds"].firstMatch
        for _ in 0..<12 where !(about.exists && about.isHittable) { drag(-0.4) }
        about.tap()
        // The tool scrolls the Menu itself and taps in the same breath, and that tap is lost (CornerSearchTests holds the
        // finger's case). This test is about the relaunch.
        if about.waitForExistence(timeout: 3) && !app.buttons["Back"].firstMatch.exists { say("the tool's tap on About was lost, tapping again"); about.tap() }
        if !waitShown("about.html", 30) { shot("about-from-menu"); return fault("About does not open from the Menu") }
        again()
        let shown = app.buttons["Back"].firstMatch.exists
        say("relaunch in About: a page is open \(shown)")
        if !shown { shot("relaunch-about"); fault("a relaunch in About comes back to the tab under it") }
    }

    // MARK: Out of the app and into it

    /// A link to another site. The host is blocked on the test machine, so Safari finds nothing there.
    func testOutsideLinkLeavesTheAppAndTheArticleStays() {
        launch()
        guard openArticle("A Likely Story") else { return fault("it does not open") }
        let l = "a 2021 study"
        let e = app.webViews.links.matching(NSPredicate(format: "label CONTAINS %@", l)).firstMatch
        guard bring(e, most: 60) else { return fault("'\(l)' cannot be brought on screen") }
        sleep(1)
        let y = e.frame.midY
        e.tap()
        let safari = XCUIApplication(bundleIdentifier: "com.apple.mobilesafari")
        let asked = app.alerts.firstMatch.waitForExistence(timeout: 2)
        let out = safari.wait(for: .runningForeground, timeout: 12)
        say("'\(l)': the app asked first \(asked), Safari in front \(out)")
        if !asked && !out { shot("outside-nothing"); fault("a tap on '\(l)' neither asks nor opens Safari") }
        app.activate()
        sleep(2)
        let after = e.exists ? e.frame.midY : -1
        say("back in the app: the link stood at \(Int(y)), now \(Int(after))")
        if abs(after - y) > 12 { shot("outside-return"); fault("after Safari the article is at another place: \(Int(y)) to \(Int(after))") }
    }

    /// Addresses handed to the running app from outside, one launch each (AppModel.openFromOutside).
    func testAddressesFromOutside() {
        let site = "https://artificial-minds.org/"
        enum Land { case page(String), experiment(String), viewer, tab(String), search(String) }
        let all: [(String, Land)] = [
            (site + "did-ai-write-this/did-ai-write-this.html", .page("a-likely-story.html")),
            (site + "why-so-much-data/why-so-much-data.html#ch2", .page("who-learns-faster-a-toddler-or-a-chatbot.html")),
            (site + "feeding-an-ai-agent-the-facts/feeding-an-ai-agent-the-facts.html", .page("your-order-is-on-the-truck.html")),
            (site + "artificial-mind-of-your-own/an-artificial-mind-of-your-own.html", .page("a-talking-machine-of-your-own.html")),
            ("http://www.artificial-minds.org/lora-fine-tuning/same-camera-new-lens.html?ref=mail", .page("same-camera-new-lens.html")),
            (site + "can-artificial-minds-feel/c05-grammar-trap.html", .experiment("Lift the subject")),
            (site + "stillpoint/collection.html#nearer-now", .viewer),
            (site + "stillpoint/stillpoint.html", .tab("Gallery")),
            (site, .tab("Home")),
            (site + "site-map/site-map.html#q=thermostat", .search("thermostat")),
            (site + "about/about.html", .page("about.html")),
            (site + "privacy/privacy.html", .page("privacy.html")),
        ]
        for (address, land) in all {
            launch(Self.fresh + ["-uiTestingLateAddress", address])
            tab("Latest").tap()     // away from Home, so a landing on Home shows
            var ok = false, what = ""
            switch land {
            case .page(let file): ok = waitShown(file, 25); what = file
            case .experiment(let b): ok = app.webViews.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", b)).firstMatch.waitForExistence(timeout: 25); what = "the experiment"
            case .viewer: ok = any("viewer-title").waitForExistence(timeout: 15); what = "the picture \(any("viewer-title").exists ? any("viewer-title").label : "")"
            case .tab(let t): for _ in 0..<12 where !ok { sleep(1); ok = tab(t).isSelected }; what = t
            case .search(let q):
                let f = app.textFields["search-field"].firstMatch
                ok = f.waitForExistence(timeout: 15) && ((f.value as? String) ?? "") == q; what = "Search with '\(q)'"
            }
            say("\(address) -> \(what): \(ok)")
            if !ok { shot("address-\(address.suffix(28).replacingOccurrences(of: "/", with: "-"))"); fault("\(address) does not land on \(what)") }
        }
    }
}
