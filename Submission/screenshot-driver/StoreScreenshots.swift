import XCTest

/// The App Store screenshots, taken by the workflow `.github/workflows/store-screenshots.yml` on branch
/// `submission/kit`. That workflow copies this file into a fresh checkout of `main`, in place of the UI tests, and runs it
/// against a Release build. A Release build holds no test switch (`App/Support/TestSwitch.swift`), so none of the hidden
/// trace labels exists. Each picture also gets a text attachment that counts any element whose identifier holds "trace";
/// the workflow's last job fails a picture whose count is not 0.
///
/// Launch arguments used here are ordinary saved settings, the same values a person sets by using the app:
/// `-introDismissed YES` is the state after Close on Home's introduction, and `-latestLastVisit ""` is a first visit to
/// Latest, so NEW shows on the newest essay. No `-uiTesting` switch is passed.
///
/// The order and names follow `Submission/SCREENSHOTS.md`, "Which screens, in order". `testStoreScreenshotsEditorial` takes
/// further plain screens (21 to 36) from which the captioned App Store set is composed; none is shown without a headline.
/// `testStoreScreenshotsLibrary` takes the library: many more plain screens on every device, kept for previews and later
/// work (Submission/screenshots/library), run by the workflow in a step of its own.
final class StoreScreenshots: XCTestCase {
    var app: XCUIApplication!

    /// The App Store Connect slot: set by the workflow through TEST_RUNNER_AM_SLOT.
    private var slot: String { ProcessInfo.processInfo.environment["AM_SLOT"] ?? "unknown" }

    override func setUp() {
        continueAfterFailure = true
        app = XCUIApplication()
        app.launchArguments += ["-introDismissed", "YES", "-latestLastVisit", ""]
    }

    // MARK: - Helpers

    private func tab(_ name: String) -> XCUIElement {
        let inBar = app.tabBars.buttons[name]
        if inBar.exists { return inBar.firstMatch }
        // Over the tabs the bar's logo is a button called Home too (since 22 December 2026): it is no tab.
        let b = app.buttons["reader-home"].firstMatch.exists
            ? app.buttons.matching(NSPredicate(format: "label == %@ AND identifier != 'reader-home'", name)).firstMatch
            : app.buttons[name].firstMatch
        if b.exists { return b }
        // On its side an iPad shows the tabs as the rows of a sidebar, which are cells and no buttons.
        let row = app.cells[name].firstMatch
        return row.exists ? row : b
    }

    /// No test leaves the simulator on its side, whatever happened in it.
    override func tearDown() {
        XCUIDevice.shared.orientation = .portrait
        super.tearDown()
    }

    private func button(containing text: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }

    private func note(_ name: String, _ text: String) {
        let t = XCTAttachment(string: text)
        t.name = "\(slot)__\(name)-check"
        t.lifetime = .keepAlways
        add(t)
    }

    /// One picture: the whole screen as the device draws it, and a note with the hidden-label count.
    private func shot(_ name: String) {
        sleep(1)
        let traces = app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier CONTAINS[c] 'trace'")).count
        let screen = XCUIScreen.main.screenshot()
        let a = XCTAttachment(screenshot: screen)
        a.name = "\(slot)__\(name)"
        a.lifetime = .keepAlways
        add(a)
        let size = screen.image.size
        let scale = screen.image.scale
        note(name, "trace elements: \(traces)\npoints: \(Int(size.width)) x \(Int(size.height)) at \(scale)x")
        XCTAssertEqual(traces, 0, "\(name): a hidden test label is present")
    }

    /// Back to the tab bar from a sheet or a full-screen cover.
    private func backToTabs() {
        if duoOpen { barHome() }
        if duoOpen {   // whether a thing can be hit is judged on the cover there, so what exists is tapped
            for _ in 0..<4 {
                if !any("reader-home").exists && tab("Latest").exists { return }
                if !any("reader-home").exists && app.webViews.firstMatch.exists {
                    // The reader with its bar gone (seen on the turned phone, run 51241722520): out by the edge swipe.
                    print("LIBRARY inner: a page with no bar over it; out by the edge")
                    point(3, area.midY).press(forDuration: 0.05, thenDragTo: point(area.width * 0.8, area.midY), withVelocity: .default, thenHoldForDuration: 0.1)
                    sleep(4)
                    continue
                }
                for id in ["Done", "viewer-close", "reader-home"] {
                    let b = app.buttons[id].firstMatch
                    if b.exists { b.tap(); break }
                }
                sleep(4)
            }
            return
        }
        for _ in 0..<8 {
            if tab("Home").exists && tab("Home").isHittable { return }
            for label in ["Done", "Close", "Back", "viewer-close", "reader-home"] {   // the reader has no Back: its logo leads out
                let b = app.buttons[label].firstMatch
                if b.exists && b.isHittable { b.tap(); break }
            }
            sleep(1)
            if tab("Home").exists && tab("Home").isHittable { return }
            app.swipeDown(velocity: .fast)
            sleep(1)
        }
    }

    // MARK: - Helpers for the editorial sources

    /// Settings from a tab: since 21 December 2026 it is in the sheet behind the bar's Menu button.
    private func openSettings() -> Bool {
        guard tapIf(app.buttons["Menu"].firstMatch, wait: 10) else { return false }
        sleep(2)
        guard tapIf(app.buttons["Settings"].firstMatch, wait: 10) else { return false }
        // The menu closes first, then Settings comes up.
        return any("settings-reading").waitForExistence(timeout: 10)
    }

    /// Swipes the list until the element can be tapped: up first, then back down.
    private func bringIntoView(_ e: XCUIElement) -> Bool {
        if duoOpen {
            guard e.waitForExistence(timeout: 8) else { return false }
            let f = e.frame
            if f.minY > barBottom + 4 && f.maxY < area.maxY - 12 { return true }
            _ = settle(e, atY: area.midY - f.height / 2)
            return e.frame.midY > barBottom && e.frame.midY < area.maxY - 10
        }
        if e.waitForExistence(timeout: 6) && e.isHittable { return true }
        for _ in 0..<14 where !(e.exists && e.isHittable) { app.swipeUp(velocity: .slow) }
        if e.exists && e.isHittable { return true }
        for _ in 0..<20 where !(e.exists && e.isHittable) { app.swipeDown(velocity: .slow) }
        return e.exists && e.isHittable
    }

    /// Opens an essay from Latest by its title and waits for the page to settle under its cover.
    private func openFromLatest(_ title: String) -> Bool {
        tab("Latest").tap()
        sleep(3)
        let row = button(containing: title)
        guard bringIntoView(row) else { return false }
        row.tap()
        sleep(15)
        return true
    }

    /// Jumps to a chapter through Contents, then closes it so the page has the whole width.
    private func jump(to chapter: String) {
        if !libJump(chapter) { print("STORE no jump to: \(chapter)") }
        sleep(2)
    }

    // MARK: - The editorial sources: plain screens for the composed App Store set (Submission/screenshots/sources)

    /// Runs after `testStoreScreenshots` (XCTest runs a class's tests in name order), so the plain set starts from a
    /// fresh install. The app then reopens on the tab it was left on, so every step here picks its tab first.
    func testStoreScreenshotsEditorial() {
        app.launch()
        XCTAssertTrue(tab("Home").waitForExistence(timeout: 90), "the tab bar")
        sleep(10)

        // Home, with the band the plain set opened.
        tab("Home").tap()
        sleep(5)
        shot("21-home")

        // Who Killed Aldous Finch?: the cover with the manor, then the first chapter.
        if openFromLatest("Who Killed Aldous Finch?") {
            shot("22-finch-cover")
            jump(to: "A clockmaker is dead")
            shot("23-finch-chapter")
        }
        backToTabs()

        // Who Learns Faster, a Toddler or a Chatbot?: the cover, then chapter 2.
        if openFromLatest("Who Learns Faster") {
            shot("24-toddler-cover")
            jump(to: "45 million words")
            shot("25-toddler-chapter")
        }
        backToTabs()

        // Artificial Minds and the Law: the cover alone, and the sources at its end.
        if openFromLatest("Artificial Minds and the Law") {
            shot("26-law-cover")
            jump(to: "B. Sources")
            shot("27-law-sources")
        }
        backToTabs()

        // Same Camera, New Lens: the adapters trained for the article and their answers.
        if openFromLatest("Same Camera") {
            jump(to: "Three adapters trained")
            shot("28-lora-adapters")
            app.swipeUp(velocity: .slow)
            sleep(3)
            shot("29-lora-adapters-more")
        }
        backToTabs()

        // Two experiments: Where the Light Begins, and Human or Machine?
        tab("Experiments").tap()
        sleep(4)
        let light = button(containing: "Where the Light Begins")
        if bringIntoView(light) {
            light.tap()
            sleep(12)
            shot("30-light")
            app.swipeUp(velocity: .slow)
            sleep(3)
            shot("31-light-column")
        }
        backToTabs()
        tab("Experiments").tap()
        sleep(3)
        let quiz = button(containing: "Human or Machine?")
        if bringIntoView(quiz) {
            quiz.tap()
            sleep(12)
            shot("32-quiz")
            app.swipeUp(velocity: .slow)
            sleep(3)
            shot("33-quiz-more")
        }
        backToTabs()

        // The gallery, a little way down to The Collection, and two single works in the viewer.
        tab("Gallery").tap()
        sleep(6)
        app.swipeUp(velocity: .slow)
        sleep(4)
        shot("34-collection")
        for (name, title) in [("35-work-lichen", "Eight Hundred Years on One Stone"), ("36-work-window", "Held Up to the Window")] {
            let work = app.buttons[title].firstMatch
            if bringIntoView(work) {
                work.tap()
                sleep(8)
                shot(name)
            }
            backToTabs()
            tab("Gallery").tap()
            sleep(3)
        }
    }

    // MARK: - The set

    func testStoreScreenshots() {
        app.launch()
        XCTAssertTrue(tab("Home").waitForExistence(timeout: 90), "the tab bar")
        sleep(8)   // Home's pictures arrive from the site

        // 1. Home with one band open: the illustration, the title, Read.
        // By its band, not its title: the open card's title is a button that opens the essay. On a second attempt a
        // phone has no band 2, because its card is already open.
        let band = any("band-2")
        if band.waitForExistence(timeout: 15) && band.isHittable { band.tap() }
        sleep(5)
        shot("01-home")

        // 2. Search, with results for a common word: chapters, an experiment and the gallery.
        app.buttons["Search"].firstMatch.tap()
        let field = app.textFields["search-field"]
        if field.waitForExistence(timeout: 10) {
            field.tap()
            field.typeText("mirror\n")   // Return runs the full search and puts the keyboard away
            sleep(3)
            let tip = app.buttons["Continue"].firstMatch
            if tip.exists && tip.isHittable { tip.tap(); sleep(1) }
            shot("02-search")
        }
        backToTabs()

        // 7. Latest, with NEW on the newest essay (taken before the reader, which is opened from Latest).
        tab("Latest").tap()
        sleep(5)
        shot("07-latest")

        // 3. The reader on "Artificial Minds and the Law", with the app's bar and Contents open.
        let row = button(containing: "Artificial Minds and the Law")
        if !row.waitForExistence(timeout: 8) || !row.isHittable {
            for _ in 0..<10 where !(row.exists && row.isHittable) { app.swipeUp(velocity: .slow) }
        }
        if row.exists {
            row.tap()
            sleep(15)   // every page ships in the app; the wait covers the hand-over from the cover to the page
            let contents = app.buttons["Contents"].firstMatch
            if contents.waitForExistence(timeout: 10) {
                // On a wide screen Contents already stands open as a column; elsewhere the button opens the sheet.
                if !any("contents-heading").exists { contents.tap() }
                sleep(3)
            }
            shot("03-reader")
        }
        backToTabs()

        // 4. Gallery: Today's picture and The Collection.
        tab("Gallery").tap()
        sleep(6)
        shot("04-gallery")

        // 5. The picture viewer on Today's picture, with its name and "n of 99".
        let today = app.buttons["gallery-today"].firstMatch
        if today.waitForExistence(timeout: 10) {
            today.tap()
            sleep(6)
            shot("05-viewer")
        }
        backToTabs()

        // 6. Offline: Settings as it is today, with the Keep for offline rows and "On this device now".
        XCTAssertTrue(openSettings(), "Settings did not open from the menu")
        sleep(5)
        shot("06-settings-offline")
        backToTabs()

        // 8. Experiments.
        tab("Experiments").tap()
        sleep(5)
        shot("08-experiments")
    }

    // MARK: - The library: many plain screens kept for later use (Submission/screenshots/library)

    /// One essay of the library: where it is in Latest, how far down from its top to step, and the Contents entries to
    /// jump to.
    struct EssayPlan {
        let section: String
        let title: String
        let topSteps: Int
        let smallTopSteps: Bool
        let stops: [Stop]
    }

    /// A Contents entry to jump to (matched by part of its label), and how many screens to take further down after it.
    struct Stop {
        let name: String
        let entry: String
        let more: Int
        var small = false
    }

    /// When the library test started. Past `libraryBudget` seconds every screen still to come is skipped with a note,
    /// so the job ends well inside its time limit.
    private var libraryStart = Date()
    // The Duo's inner screen: lit, turned upright, and which element carries a touch there.
    private var innerLit = false
    private var innerTall = false
    private var anchorWay = 0
    /// 55 minutes, or what the workflow asks for (AM_LIBRARY_MINUTES: shorter turns on the owner's Mac).
    private let libraryBudget: TimeInterval = {
        let asked = ProcessInfo.processInfo.environment["AM_LIBRARY_MINUTES"].flatMap { Double($0) }
        return (asked ?? 55) * 60
    }()
    /// AM_LIBRARY_PART splits the library between two jobs: "1" is everything but the essays, "2" the essays.
    /// "gallery" is the iPad's landscape gallery alone, "tiles" the store-tiles section alone. Unset: all of it.
    private var libraryPart: String { ProcessInfo.processInfo.environment["AM_LIBRARY_PART"] ?? "" }

    private var overBudget: Bool { Date().timeIntervalSince(libraryStart) > libraryBudget }

    private func two(_ n: Int) -> String { n < 10 ? "0\(n)" : "\(n)" }

    private func any(_ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

    /// One library picture. The workflow's last job puts it at library/<device>/<section>/<name>.png. No hidden-label
    /// count here (it walks the whole tree, which is slow on a long page): the Release build has no test switch, and the
    /// build step checks the binary for it.
    private func libShot(_ section: String, _ name: String) {
        if overBudget {
            libSkip(section, name, "the library's time budget ran out")
            return
        }
        sleep(1)
        if duoOpen { innerShot(section, name); return }
        // Always the whole screen. On its side the bitmap stays upright-shaped and carries its turn as orientation data,
        // which finish.py applies. The app's own screenshot cuts the turned window's shape out of that bitmap: a picture
        // on its side with a black strip (run 51137818649).
        let screen = XCUIScreen.main.screenshot()
        let win = app.windows.firstMatch.frame
        if win.width > win.height {
            print("LIBRARY \(name): window \(win), screen \(screen.image.size) at \(screen.image.scale)x, turn \(screen.image.imageOrientation.rawValue)")
        }
        let a = XCTAttachment(screenshot: screen)
        a.name = "\(slot)__lib__\(section)__\(name)"
        a.lifetime = .keepAlways
        add(a)
    }

    /// A screen that could not be reached: the index lists it as not taken, with this reason.
    private func libSkip(_ section: String, _ name: String, _ reason: String) {
        let t = XCTAttachment(string: reason)
        t.name = "\(slot)__lib__\(section)__\(name)-skip"
        t.lifetime = .keepAlways
        add(t)
        print("LIBRARY not taken: \(section)/\(name): \(reason)")
    }

    private func tapIf(_ e: XCUIElement, wait: TimeInterval = 6) -> Bool {
        guard e.waitForExistence(timeout: wait), e.isHittable else { return false }
        e.tap()
        return true
    }

    /// The app in front again, after a crash or a tap that left it.
    private func keepRunning() {
        if app.state != .runningForeground {
            app.launch()
            _ = tab("Home").waitForExistence(timeout: 90)
            sleep(8)
        }
    }

    /// A tab, from wherever the app is. A tap on the tab already shown takes it back to its top.
    private func goTab(_ name: String) -> Bool {
        keepRunning()
        let done = app.buttons["Done"].firstMatch
        if done.exists && done.isHittable { done.tap(); sleep(2) }
        backToTabs()
        let t = tab(name)
        guard t.waitForExistence(timeout: 10) else { return false }
        t.tap()
        sleep(3)
        return true
    }

    /// A short scroll of the page, about a fifth of the screen, with no fling (the idiom of AppListsTests).
    private func nudge(up: Bool) {
        let a = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.72))
        let b = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.50))
        if up {
            a.press(forDuration: 0.05, thenDragTo: b, withVelocity: .slow, thenHoldForDuration: 0.4)
        } else {
            b.press(forDuration: 0.05, thenDragTo: a, withVelocity: .slow, thenHoldForDuration: 0.4)
        }
    }

    /// The same short scroll at a given x: inside the Contents column on an iPad, or the sheet on a phone.
    private func nudgeUp(atX x: CGFloat) {
        let w = app.windows.firstMatch.frame
        let origin = app.coordinate(withNormalizedOffset: CGVector(dx: 0, dy: 0))
        let from = origin.withOffset(CGVector(dx: x - w.minX, dy: w.height * 0.72))
        let to = origin.withOffset(CGVector(dx: x - w.minX, dy: w.height * 0.50))
        from.press(forDuration: 0.05, thenDragTo: to, withVelocity: .slow, thenHoldForDuration: 0.4)
    }

    /// A tap at a point on the screen (the idiom of HuntDeviceTests).
    private func tapAt(x: CGFloat, y: CGFloat) {
        if duoOpen { point(x, y).tap(); return }
        let w = app.windows.firstMatch.frame
        let point = app.coordinate(withNormalizedOffset: CGVector(dx: 0, dy: 0))
            .withOffset(CGVector(dx: x - w.minX, dy: y - w.minY))
        point.tap()
    }

    /// A line of a page in a web view whose whole text is `label` (upper or lower case).
    private func webText(_ label: String) -> XCUIElement {
        app.webViews.staticTexts.matching(NSPredicate(format: "label ==[c] %@", label)).firstMatch
    }

    // MARK: Library: the tab screens

    private func libraryHome() {
        let s = "home"
        guard goTab("Home") else {
            libSkip(s, "01-top", "the Home tab was not found")
            return
        }
        sleep(3)
        libShot(s, "01-top")
        // Each of the twelve cards opened in turn, in the index's order.
        let cards: [(Int, String, String)] = [
            (1, "Still Point Gallery", "02-card-1-gallery"),
            (2, "Can Artificial Minds Feel", "03-card-2-feel"),
            (3, "Artificial Minds and the Law", "04-card-3-law"),
            (4, "Who Learns Faster", "05-card-4-toddler"),
            (5, "A Likely Story", "06-card-5-likely-story"),
            (6, "A Talking Machine", "07-card-6-talking-machine"),
            (7, "Who Killed Aldous Finch", "08-card-7-finch"),
            (8, "How Attention Works", "09-card-8-attention"),
            (9, "Canon", "10-card-9-canon"),
            (10, "Your Order Is on the Truck", "11-card-10-truck"),
            (11, "Folding a Protein", "12-card-11-folding"),
            (12, "Same Camera", "13-card-12-lora"),
        ]
        for (n, title, name) in cards {
            if overBudget {
                libSkip(s, name, "the library's time budget ran out")
                continue
            }
            guard openHomeCard(n, title) else {
                libSkip(s, name, "card \(n) could not be opened on Home")
                continue
            }
            libShot(s, name)
        }
    }

    /// Opens Home's card `n`: a band on a phone (none for the card already open), a column on a wide iPad.
    private func openHomeCard(_ n: Int, _ title: String) -> Bool {
        let band = any("band-\(n)")
        if band.waitForExistence(timeout: 3) {
            // Beside the open card (an iPad) the bands are a list of their own at the left: scrolled there.
            for _ in 0..<6 where band.exists && !band.isHittable {
                if band.frame.midY < app.windows.firstMatch.frame.midY { break }
                nudgeUp(atX: band.frame.midX)
                sleep(1)
            }
            guard bringIntoView(band) else { return false }
            band.tap()
            sleep(4)
            return true
        }
        // Bands on screen, but none for this card: it is the open one.
        if any("band-1").exists || any("band-2").exists || any("band-3").exists { return true }
        let column = button(containing: title)
        guard column.waitForExistence(timeout: 3), column.isHittable else { return false }
        column.tap()
        sleep(4)
        return true
    }

    /// A list tab at its top and two steps down.
    private func libraryList(_ tabName: String, _ s: String) {
        guard goTab(tabName) else {
            libSkip(s, "01-top", "the \(tabName) tab was not found")
            return
        }
        sleep(2)
        libShot(s, "01-top")
        app.swipeUp(velocity: .slow)
        sleep(3)
        libShot(s, "02-scroll-1")
        app.swipeUp(velocity: .slow)
        sleep(3)
        libShot(s, "03-scroll-2")
    }

    private func librarySearch() {
        let s = "search"
        guard goTab("Home"), tapIf(app.buttons["Search"].firstMatch, wait: 10) else {
            for n in ["01-empty", "02-toddler", "03-toddler-more", "04-thermostat"] { libSkip(s, n, "Search did not open") }
            return
        }
        let field = app.textFields["search-field"]
        guard field.waitForExistence(timeout: 10) else {
            for n in ["01-empty", "02-toddler", "03-toddler-more", "04-thermostat"] { libSkip(s, n, "no search field") }
            backToTabs()
            return
        }
        // An earlier query stays in the field while the app runs: Clear empties it.
        let clear = app.buttons["Clear"].firstMatch
        if clear.exists && clear.isHittable { clear.tap(); sleep(1) }
        sleep(2)
        libShot(s, "01-empty")
        if searchFor("toddler", field) {
            libShot(s, "02-toddler")
            app.swipeUp(velocity: .slow)
            sleep(3)
            libShot(s, "03-toddler-more")
        } else {
            libSkip(s, "02-toddler", "the search field could not be used")
            libSkip(s, "03-toddler-more", "the search field could not be used")
        }
        if searchFor("thermostat", field) {
            libShot(s, "04-thermostat")
        } else {
            libSkip(s, "04-thermostat", "the search field could not be used")
        }
        backToTabs()
    }

    /// Types a word and Return in the search field (Return runs the full search and puts the keyboard away).
    private func searchFor(_ word: String, _ field: XCUIElement) -> Bool {
        let clear = app.buttons["Clear"].firstMatch
        if clear.exists && clear.isHittable { clear.tap(); sleep(1) }
        guard field.exists && field.isHittable else { return false }
        field.tap()
        field.typeText(word + "\n")
        sleep(3)
        let tip = app.buttons["Continue"].firstMatch
        if tip.exists && tip.isHittable { tip.tap(); sleep(1) }
        return true
    }

    private func librarySettings() {
        let s = "settings"
        guard goTab("Home"), openSettings() else {
            libSkip(s, "01-offline", "Settings did not open")
            libSkip(s, "02-scroll-1", "Settings did not open")
            return
        }
        sleep(4)
        libShot(s, "01-offline")
        app.swipeUp(velocity: .slow)
        sleep(2)
        libShot(s, "02-scroll-1")
        backToTabs()
    }

    // MARK: Library: the experiments

    /// Opens an experiment from the Experiments tab and waits for its page.
    private func openExperiment(_ title: String) -> Bool {
        guard goTab("Experiments") else { return false }
        let row = button(containing: title)
        guard bringIntoView(row) else { return false }
        row.tap()
        sleep(12)
        return true
    }

    /// The placement's answer under the column ("From the crow up. The fish is out."), or "" when none shows.
    private func lineAnswer() -> String {
        let t = app.webViews.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", " up. The ")).firstMatch
        return t.exists ? t.label : ""
    }

    /// Where the Light Begins: untouched, the line placed between the crow and the fish (the designers' "From the crow
    /// up. The fish is out."), the marker placed, the answers. A tap on the column places the line at the nearest gap
    /// (the page's own tap rule); a tap in the column's right-hand lane places the marker.
    private func libraryLight() {
        let s = "exp-where-the-light-begins"
        guard openExperiment("Where the Light Begins") else {
            libSkip(s, "01-top", "the experiment did not open")
            return
        }
        libShot(s, "01-top")
        app.swipeUp(velocity: .slow)
        sleep(3)
        let crow = webText("Crow"), fish = webText("Fish"), bee = webText("Bee")
        let win = app.windows.firstMatch.frame
        if crow.waitForExistence(timeout: 6) && bee.exists {
            for _ in 0..<4 {
                if bee.frame.maxY > win.maxY - 90 {
                    nudge(up: true)
                    sleep(2)
                } else if crow.frame.minY < win.minY + 130 {
                    nudge(up: false)
                    sleep(2)
                } else {
                    break
                }
            }
        }
        libShot(s, "02-column-untouched")
        guard crow.exists && fish.exists && bee.exists && crow.frame.height > 0 && fish.frame.height > 0 else {
            for n in ["03-line-placed", "04-marker-placed", "05-answers", "06-history"] { libSkip(s, n, "the column's names were not found") }
            backToTabs()
            return
        }
        let step = fish.frame.midY - crow.frame.midY
        var y = (crow.frame.midY + fish.frame.midY) / 2
        var said = ""
        for _ in 0..<3 {
            tapAt(x: crow.frame.midX, y: y)
            sleep(2)
            said = lineAnswer()
            if said.contains("From the crow up") { break }
            if said.contains("From the fish up") || said.contains("From the bee up") {
                y -= step * 0.25
            } else if said.contains("From the dog up") || said.contains("From the infant up") {
                y += step * 0.25
            } else {
                break
            }
        }
        if said.isEmpty {
            libSkip(s, "03-line-placed", "no answer showed after a tap on the column")
        } else {
            libShot(s, "03-line-placed")
            print("LIBRARY the line landed at: \(said)")
        }
        // The marker: its slider, else its chip, gives the lane's x; it goes between the fish and the bee.
        let slider = app.webViews.sliders.matching(NSPredicate(format: "label CONTAINS %@", "marker for artificial minds")).firstMatch
        let chip = webText("Artificial minds")
        let lane: XCUIElement = slider.exists ? slider : chip
        if lane.exists && lane.frame.width > 0 {
            tapAt(x: lane.frame.midX, y: (fish.frame.midY + bee.frame.midY) / 2)
            sleep(3)
            libShot(s, "04-marker-placed")
        } else {
            libSkip(s, "04-marker-placed", "the marker was not found")
        }
        app.swipeUp(velocity: .slow)
        sleep(3)
        libShot(s, "05-answers")
        app.swipeUp(velocity: .slow)
        sleep(3)
        libShot(s, "06-history")
        backToTabs()
    }

    /// Human or Machine?: before an answer, after two choices, after Reveal.
    private func libraryHumanOrMachine() {
        let s = "exp-human-or-machine"
        guard openExperiment("Human or Machine?") else {
            libSkip(s, "01-top", "the experiment did not open")
            return
        }
        libShot(s, "01-top")
        let human = app.webViews.buttons.matching(NSPredicate(format: "label == %@", "Human"))
        let machine = app.webViews.buttons.matching(NSPredicate(format: "label == %@", "Machine"))
        var first = -1
        for _ in 0..<3 where first < 0 {
            let count = min(human.count, 10)
            for i in 0..<count where first < 0 {
                let b = human.element(boundBy: i)
                if b.exists && b.isHittable { first = i }
            }
            if first < 0 {
                app.swipeUp(velocity: .slow)
                sleep(2)
            }
        }
        libShot(s, "02-before-an-answer")
        if first >= 0 {
            human.element(boundBy: first).tap()
            sleep(1)
            let count = min(machine.count, 10)
            if first + 1 < count {
                let m = machine.element(boundBy: first + 1)
                if m.exists && m.isHittable { m.tap(); sleep(1) }
            }
            libShot(s, "03-chosen")
        } else {
            libSkip(s, "03-chosen", "no Human button could be tapped")
        }
        let reveal = app.webViews.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Reveal")).firstMatch
        if reveal.exists && reveal.isHittable {
            reveal.tap()
            sleep(5)   // the page scrolls to its closing part 1.2 s after the reveal
            libShot(s, "04-revealed")
            app.swipeDown(velocity: .slow)
            sleep(3)
            libShot(s, "05-revealed-cards")
        } else {
            libSkip(s, "04-revealed", "the Reveal button was not found")
            libSkip(s, "05-revealed-cards", "the Reveal button was not found")
        }
        backToTabs()
    }

    /// The Grammar Trap: the four sentences, one subject lifted, all four lifted, the summary.
    private func libraryGrammarTrap() {
        let s = "exp-the-grammar-trap"
        guard openExperiment("The Grammar Trap") else {
            libSkip(s, "01-top", "the experiment did not open")
            return
        }
        libShot(s, "01-top")
        let lift = app.webViews.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Lift the subject"))
        for _ in 0..<4 where !(lift.firstMatch.exists && lift.firstMatch.isHittable) {
            app.swipeUp(velocity: .slow)
            sleep(2)
        }
        libShot(s, "02-before")
        guard lift.firstMatch.exists && lift.firstMatch.isHittable else {
            for n in ["03-one-lifted", "04-all-lifted", "05-summary"] { libSkip(s, n, "the red word was not found") }
            backToTabs()
            return
        }
        lift.firstMatch.tap()
        sleep(3)
        libShot(s, "03-one-lifted")
        for _ in 0..<3 {
            let b = lift.firstMatch
            if b.exists && b.isHittable { b.tap(); sleep(2) }
        }
        sleep(2)
        libShot(s, "04-all-lifted")
        app.swipeUp(velocity: .slow)
        sleep(3)
        libShot(s, "05-summary")
        backToTabs()
    }

    /// An experiment taken as it opens and two steps down.
    private func libraryPlainExperiment(_ s: String, _ title: String) {
        guard openExperiment(title) else {
            libSkip(s, "01-top", "the experiment did not open")
            return
        }
        libShot(s, "01-top")
        app.swipeUp(velocity: .slow)
        sleep(3)
        libShot(s, "02-scroll-1")
        app.swipeUp(velocity: .slow)
        sleep(3)
        libShot(s, "03-scroll-2")
        backToTabs()
    }

    // MARK: Library: the gallery and the viewer

    private func libraryGallery() {
        let s = "gallery"
        guard goTab("Gallery") else {
            libSkip(s, "01-top-today", "the Gallery tab was not found")
            return
        }
        _ = tapIf(tab("Gallery"))   // a second tap takes the list back to its top
        sleep(5)
        libShot(s, "01-top-today")
        for k in 1...6 {
            app.swipeUp(velocity: .slow)
            sleep(3)
            libShot(s, "\(two(k + 1))-collection-\(k)")
        }
        // The viewer on today's picture.
        _ = tapIf(tab("Gallery"))
        sleep(3)
        if tapIf(app.buttons["gallery-today"].firstMatch, wait: 10) {
            sleep(6)
            libShot(s, "08-viewer-today")
        } else {
            libSkip(s, "08-viewer-today", "today's picture was not found")
        }
        backToTabs()
    }

    /// The viewer's title line holds the picture's name in curly quotes.
    private func viewerTitle() -> String {
        let named = any("viewer-title")
        let t = named.exists ? named : app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "\u{201C}")).firstMatch
        guard t.exists else { return "" }
        return t.label.trimmingCharacters(in: CharacterSet(charactersIn: "\u{201C}\u{201D}"))
    }

    /// The viewer on chosen works: it opens on the collection's first picture and steps forward with its arrow
    /// ("Picture n"), taking each chosen work as its title comes up, and the note of one work.
    private func libraryViewer() {
        let s = "gallery"
        let works: [(String, String)] = [
            ("Eight Hundred Years on One Stone", "10-viewer-eight-hundred-years-on-one-stone"),
            ("Held Up to the Window", "11-viewer-held-up-to-the-window"),
            ("A City of Spruce", "12-viewer-a-city-of-spruce"),
            ("Someone Was Called Away", "13-viewer-someone-was-called-away-scissors"),
            ("What the Knot Was Holding", "14-viewer-what-the-knot-was-holding"),
            ("What the Mirror Sees When You Leave", "15-viewer-what-the-mirror-sees-when-you-leave"),
            ("Where the Night Wears Thin", "16-viewer-where-the-night-wears-thin"),
            ("The Egret, Listening", "17-viewer-the-egret-listening"),
        ]
        let infoName = "18-viewer-info-what-the-knot-was-holding"
        var left: [String: String] = [:]
        for (title, name) in works { left[title] = name }
        guard goTab("Gallery") else {
            for (_, name) in works { libSkip(s, name, "the Gallery tab was not found") }
            libSkip(s, infoName, "the Gallery tab was not found")
            return
        }
        _ = tapIf(tab("Gallery"))
        sleep(4)
        let first = app.buttons[works[0].0].firstMatch
        guard bringIntoView(first) else {
            for (_, name) in works { libSkip(s, name, "the collection's first picture was not found") }
            libSkip(s, infoName, "the collection's first picture was not found")
            backToTabs()
            return
        }
        first.tap()
        sleep(6)
        var infoTaken = false
        var lastNext = 0
        var misses = 0
        for _ in 0..<110 {
            if left.isEmpty || overBudget { break }
            let title = viewerTitle()
            if let name = left[title] {
                sleep(3)   // the full picture arrives from the site
                libShot(s, name)
                left[title] = nil
                if title == "What the Knot Was Holding" {
                    let about = any("viewer-about")
                    if about.exists && about.isHittable {
                        about.tap()
                        sleep(2)
                        libShot(s, infoName)
                        infoTaken = true
                        if about.exists && about.isHittable { about.tap(); sleep(1) }
                    }
                }
            }
            // The forward arrow is the "Picture n" button with the highest number, above the last one used.
            let arrows = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Picture "))
            var next: XCUIElement? = nil
            var best = lastNext
            let count = min(arrows.count, 4)
            for k in 0..<count {
                let b = arrows.element(boundBy: k)
                if let n = Int(b.label.dropFirst(8)), n > best {
                    best = n
                    next = b
                }
            }
            if let go = next, go.isHittable {
                misses = 0
                lastNext = best
                go.tap()
            } else {
                // No forward arrow: the note may stand in its place, or this is the last picture. A swipe tries again.
                misses += 1
                if misses > 2 { break }
                app.swipeLeft()
            }
            usleep(800_000)
        }
        for (_, name) in left { libSkip(s, name, "not reached in the viewer") }
        if !infoTaken { libSkip(s, infoName, "the note of the work was not opened") }
        backToTabs()
    }

    // MARK: Library: the essays

    /// Opens an essay from Latest by part of its title and waits for the page under its cover.
    private func openEssay(_ title: String) -> Bool {
        guard goTab("Latest") else { return false }
        let row = button(containing: title)
        guard bringIntoView(row) else { return false }
        row.tap()
        sleep(15)
        return true
    }

    /// Opens Contents: the sheet on a phone, the column on an iPad. The bars come back first if a scroll hid them.
    private func openContents() -> Bool {
        let contents = app.buttons["Contents"].firstMatch
        if !(contents.exists && contents.isHittable) {
            // A scroll down the page hides the bars; a short pull back up brings them again (ReaderFixTests).
            app.swipeDown(velocity: .slow)
            sleep(2)
        }
        guard contents.waitForExistence(timeout: 6), contents.isHittable else { return false }
        contents.tap()
        sleep(2)
        return true
    }

    /// Closes the Contents sheet or column, if one is open.
    private func closeContents() {
        let close = app.buttons["Close"].firstMatch
        if close.exists && close.isHittable {
            close.tap()
            sleep(2)
        }
    }

    /// Jumps to a chapter through Contents and closes Contents again, so the page has the whole width.
    private func libJump(_ entryText: String) -> Bool {
        let entry = button(containing: entryText)
        if !entry.exists {
            guard openContents() else { return false }
        }
        guard entry.waitForExistence(timeout: 6) else {
            closeContents()
            return false
        }
        if !entry.isHittable {
            // The iPhone's sheet opens at half height: a swipe on its heading raises it to full height.
            let head = app.staticTexts["Contents"].firstMatch
            if head.exists && head.isHittable {
                head.swipeUp()
                sleep(2)
            }
        }
        for _ in 0..<5 where !entry.isHittable {
            nudgeUp(atX: entry.frame.midX)
            sleep(1)
        }
        guard entry.isHittable else {
            closeContents()
            return false
        }
        entry.tap()
        sleep(6)
        closeContents()
        sleep(1)
        return true
    }

    private func libraryEssay(_ e: EssayPlan) {
        let s = e.section
        if overBudget {
            libSkip(s, "01-top", "the library's time budget ran out")
            return
        }
        guard openEssay(e.title) else {
            libSkip(s, "01-top", "the essay was not found in Latest")
            return
        }
        // The iPad's Contents column stands open when a reader opens: closed first, so the top has the whole width.
        closeContents()
        libShot(s, "01-top")
        if openContents() {
            libShot(s, "02-contents")
            closeContents()
        } else {
            libSkip(s, "02-contents", "no Contents button")
        }
        for k in 0..<e.topSteps {
            if e.smallTopSteps {
                nudge(up: true)
            } else {
                app.swipeUp(velocity: .slow)
            }
            sleep(3)
            libShot(s, "\(two(3 + k))-top-scroll-\(k + 1)")
        }
        for (i, stop) in e.stops.enumerated() {
            let base = 10 + i * 5
            let name = "\(two(base))-\(stop.name)"
            if overBudget {
                libSkip(s, name, "the library's time budget ran out")
                continue
            }
            guard libJump(stop.entry) else {
                libSkip(s, name, "Contents had no entry to tap holding \"\(stop.entry)\"")
                continue
            }
            libShot(s, name)
            for m in 0..<stop.more {
                if stop.small {
                    nudge(up: true)
                } else {
                    app.swipeUp(velocity: .slow)
                }
                sleep(3)
                libShot(s, "\(two(base + 1 + m))-\(stop.name)-scroll-\(m + 1)")
            }
        }
        backToTabs()
    }

    /// Every essay in the app, most wanted first (the budget skips from the end).
    private var essayPlans: [EssayPlan] {
        [
            EssayPlan(section: "essay-who-killed-aldous-finch", title: "Who Killed Aldous Finch", topSteps: 2, smallTopSteps: false, stops: [
                Stop(name: "cast", entry: "The people in this story", more: 2),
                Stop(name: "chapter-1", entry: "A clockmaker is dead", more: 1),
                Stop(name: "chapter-3", entry: "read the room", more: 1),
                Stop(name: "chapter-5", entry: "The last witness", more: 1),
                Stop(name: "ending", entry: "acted out in a country house", more: 1),
            ]),
            EssayPlan(section: "essay-who-learns-faster", title: "Who Learns Faster", topSteps: 2, smallTopSteps: false, stops: [
                Stop(name: "chapter-1", entry: "brain comes ready", more: 2),
                Stop(name: "chapter-2", entry: "45 million words", more: 3),
                Stop(name: "chapter-3", entry: "Four Harry Potter", more: 4),
                Stop(name: "chapter-4", entry: "still there on Friday", more: 2),
                Stop(name: "chapter-5", entry: "Four abilities", more: 1),
            ]),
            EssayPlan(section: "essay-artificial-minds-and-the-law", title: "Artificial Minds and the Law", topSteps: 2, smallTopSteps: false, stops: [
                Stop(name: "legal-person", entry: "Legal person", more: 1),
                Stop(name: "united-states", entry: "In the United States", more: 1),
                Stop(name: "the-arguments", entry: "The arguments", more: 1),
                Stop(name: "what-comes-next", entry: "What comes next", more: 1),
                Stop(name: "sources", entry: "B. Sources", more: 2),
            ]),
            EssayPlan(section: "essay-folding-a-protein-folding-a-shirt", title: "Folding a Protein", topSteps: 6, smallTopSteps: true, stops: [
                Stop(name: "the-dozen-networks", entry: "The dozen networks", more: 2, small: true),
                Stop(name: "protein", entry: "Predict how a protein folds", more: 1),
                Stop(name: "shirt", entry: "Fold a shirt", more: 1),
                Stop(name: "why-protein-first", entry: "Why protein folding was solved", more: 1),
            ]),
            EssayPlan(section: "essay-same-camera-new-lens", title: "Same Camera", topSteps: 2, smallTopSteps: false, stops: [
                Stop(name: "how-lora-works", entry: "How LoRA works", more: 1),
                Stop(name: "three-adapters", entry: "Three adapters trained", more: 4, small: true),
                Stop(name: "using-lora", entry: "Using LoRA", more: 1),
                Stop(name: "inside-a-transformer", entry: "Where the strips sit", more: 1),
            ]),
            EssayPlan(section: "essay-can-artificial-minds-feel", title: "Can Artificial Minds Feel", topSteps: 2, smallTopSteps: false, stops: [
                Stop(name: "chapter-1", entry: "First, the artificial mind", more: 1),
                Stop(name: "chapter-2", entry: "Now, humans", more: 1),
                Stop(name: "chapter-3", entry: "try to survive", more: 1),
                Stop(name: "chapter-4", entry: "points back at humans", more: 1),
            ]),
            EssayPlan(section: "essay-a-likely-story", title: "A Likely Story", topSteps: 2, smallTopSteps: false, stops: [
                Stop(name: "detectors", entry: "AI detectors", more: 1),
                Stop(name: "watermarks", entry: "Watermarks", more: 1),
                Stop(name: "editing-history", entry: "Editing history", more: 1),
                Stop(name: "humanizers", entry: "Humanizers", more: 1),
                Stop(name: "timeline", entry: "C. Timeline", more: 0),
            ]),
            EssayPlan(section: "essay-your-order-is-on-the-truck", title: "Your Order Is on the Truck", topSteps: 2, smallTopSteps: false, stops: [
                Stop(name: "context-window", entry: "Context window", more: 1),
                Stop(name: "semantic-layer", entry: "Semantic layer", more: 1),
                Stop(name: "rag", entry: "RAG: search documents", more: 1),
                Stop(name: "agents-and-mcp", entry: "Agents and MCP", more: 1),
                Stop(name: "final-reply", entry: "The final reply", more: 1),
            ]),
            EssayPlan(section: "essay-a-talking-machine-of-your-own", title: "A Talking Machine", topSteps: 2, smallTopSteps: false, stops: [
                Stop(name: "chapter-1", entry: "Is it a brain", more: 1),
                Stop(name: "chapter-2", entry: "How does it learn", more: 1),
                Stop(name: "chapter-4", entry: "How do you run one", more: 1),
                Stop(name: "chapter-5", entry: "What else can this trick", more: 1),
            ]),
            EssayPlan(section: "essay-how-attention-works", title: "How Attention Works", topSteps: 2, smallTopSteps: false, stops: [
                Stop(name: "big-picture", entry: "The big picture", more: 2),
                Stop(name: "inside-each-layer", entry: "Inside each layer", more: 2),
                Stop(name: "putting-it-together", entry: "Putting it together", more: 1),
            ]),
            EssayPlan(section: "essay-the-ai-future-canon", title: "Canon", topSteps: 2, smallTopSteps: false, stops: [
                Stop(name: "top-shelf", entry: "The Top Shelf", more: 2),
                Stop(name: "next-50", entry: "The Next 50", more: 2),
                Stop(name: "advice-from-the-elders", entry: "Advice From the Elders", more: 1),
            ]),
        ]
    }

    // MARK: Library: the store tiles (18 December 2026)

    /// Scrolls until the element's top (or its bottom) sits at `fraction` of the window's height: short drags that hold
    /// still before the finger lifts, so nothing flings. False when the element is not found or does not get there.
    private func settle(_ e: XCUIElement, at fraction: CGFloat, bottom: Bool = false, x: CGFloat = 0.5) -> Bool {
        let win = app.windows.firstMatch.frame
        return settle(e, atY: win.minY + win.height * fraction, bottom: bottom, x: x)
    }

    /// Where the app's bar ends (the logo stands in the middle of its 48 points). The bar stays on every
    /// screen, the reader's too, and on an iPad's tabs it sits lower, under the tab bar.
    private var barBottom: CGFloat {
        let over = any("reader-home")
        let title = over.exists ? over : any("bar-title")
        let win = app.windows.firstMatch.frame
        return title.exists && title.frame.height > 0 ? title.frame.midY + 24 : win.minY + win.height * 0.09
    }

    /// The same, to a height on the screen in points.
    private func settle(_ e: XCUIElement, atY target: CGFloat, bottom: Bool = false, x: CGFloat = 0.5) -> Bool {
        guard e.waitForExistence(timeout: 8) else { return false }
        if duoOpen { return settleOpen(e, atY: target, bottom: bottom, x: x) }
        let win = app.windows.firstMatch.frame
        guard win.height > 0 else { return false }
        for _ in 0..<20 {
            let f = e.frame
            guard f.height > 0 else { return false }
            let delta = (bottom ? f.maxY : f.minY) - target
            if abs(delta) <= 16 { return true }
            let step = max(-0.6, min(0.6, delta / win.height))
            let fromY: CGFloat = step > 0 ? 0.8 : 0.2
            let a = app.coordinate(withNormalizedOffset: CGVector(dx: x, dy: fromY))
            let b = app.coordinate(withNormalizedOffset: CGVector(dx: x, dy: fromY - step))
            a.press(forDuration: 0.05, thenDragTo: b, withVelocity: .slow, thenHoldForDuration: 0.4)
            sleep(1)
        }
        let f = e.frame
        return abs((bottom ? f.maxY : f.minY) - target) <= 40
    }

    /// A drag on the screen from one point to another, in window points (the marker of Where the Light Begins).
    private func dragAt(x: CGFloat, fromY: CGFloat, toY: CGFloat) {
        if duoOpen {
            point(x, fromY).press(forDuration: 0.2, thenDragTo: point(x, toY), withVelocity: .slow, thenHoldForDuration: 0.5)
            return
        }
        let w = app.windows.firstMatch.frame
        let origin = app.coordinate(withNormalizedOffset: CGVector(dx: 0, dy: 0))
        let from = origin.withOffset(CGVector(dx: x - w.minX, dy: fromY - w.minY))
        let to = origin.withOffset(CGVector(dx: x - w.minX, dy: toY - w.minY))
        from.press(forDuration: 0.2, thenDragTo: to, withVelocity: .slow, thenHoldForDuration: 0.5)
    }

    private var isPad: Bool { slot == "ipad" }

    /// Back to the top of the page before leaving it: the reader keeps the place it was left at, and the essays later in
    /// the library start from their tops.
    private func pageToTop() {
        for _ in 0..<8 {
            app.swipeDown(velocity: .fast)
            usleep(400_000)
        }
        sleep(2)
    }

    /// How Attention Works in a Transformer: the top, and Figure 3 (layer 3 enlarged) whole on the screen.
    private func tilesAttention(_ s: String) {
        guard openEssay("How Attention Works") else {
            libSkip(s, "01-attention-top", "the essay was not found in Latest")
            libSkip(s, "02-attention-figure-3", "the essay was not found in Latest")
            return
        }
        closeContents()
        libShot(s, "01-attention-top")
        guard libJump("Inside each layer") else {
            libSkip(s, "02-attention-figure-3", "Contents had no entry \"Inside each layer\"")
            backToTabs()
            return
        }
        let caption = app.webViews.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Layer 3, enlarged. Attention")).firstMatch
        let drawing = app.webViews.images.matching(NSPredicate(format: "label CONTAINS %@", "Layer 3, enlarged, around")).firstMatch
        var placed = settle(caption, at: 0.9, bottom: true)
        // A drawing taller than the room above its caption: its top goes just under the bar instead.
        if drawing.exists && drawing.frame.height > 0 && drawing.frame.minY < barBottom + 8 {
            placed = settle(drawing, atY: barBottom + 20)
        }
        if placed {
            libShot(s, "02-attention-figure-3")
        } else {
            libSkip(s, "02-attention-figure-3", "Figure 3's caption was not found or could not be scrolled into place")
        }
        pageToTop()
        backToTabs()
    }

    /// Where the Light Begins as published on 17 and 18 December 2026: the marker's white card waiting below the
    /// column ("Where do artificial minds go?"), the line placed where it waits, the marker dragged onto the line, the
    /// answers. The card's words are hidden from VoiceOver, so the marker is found by its slider.
    private func tilesLight(_ s: String) {
        let names = ["03-light-marker-at-rest", "04-light-line-placed", "05-light-marker-on-the-line", "06-light-answers"]
        guard openExperiment("Where the Light Begins") else {
            for n in names { libSkip(s, n, "the experiment did not open") }
            return
        }
        let marker = app.webViews.sliders.matching(NSPredicate(format: "label BEGINSWITH[c] %@", "Marker for artificial minds")).firstMatch
        let line = app.webViews.sliders.matching(NSPredicate(format: "label BEGINSWITH[c] %@", "The line where experience begins")).firstMatch
        // The drags go between the plate's two bands (the line's at the left, the marker's at the right): on the Duo the
        // middle of the screen is in the marker's band, and a drag there moved the marker.
        let win = app.windows.firstMatch.frame
        let clear: CGFloat = isPad || win.width <= 0 ? 0.5 : 145 / win.width
        guard settle(marker, at: 0.86, bottom: true, x: clear) else {
            for n in names { libSkip(s, n, "the marker's slider was not found") }
            backToTabs()
            return
        }
        sleep(1)
        libShot(s, names[0])
        guard line.exists && line.frame.height > 0 else {
            for n in names.dropFirst() { libSkip(s, n, "the line's slider was not found") }
            backToTabs()
            return
        }
        // A tap on the waiting handle, in the line's band at the left of the plate, places the line where it sits.
        tapAt(x: line.frame.minX + 28, y: line.frame.midY)
        sleep(2)
        libShot(s, names[1])
        // The marker's band is the right-hand strip of the plate; the card's right edge lies inside it.
        let m = marker.frame
        dragAt(x: m.maxX - 14, fromY: m.midY, toY: line.frame.midY)
        sleep(3)
        print("LIBRARY the marker says: \(marker.value as? String ?? "")")
        libShot(s, names[2])
        app.swipeUp(velocity: .slow)
        sleep(3)
        libShot(s, names[3])
        backToTabs()
    }

    /// The gallery's grid at its top, "The Collection" just under the bar.
    private func tilesGallery(_ s: String, _ name: String) {
        guard goTab("Gallery") else {
            libSkip(s, name, "the Gallery tab was not found")
            return
        }
        _ = tapIf(tab("Gallery"))   // a second tap takes the list back to its top
        sleep(4)
        if settle(app.staticTexts["The Collection"].firstMatch, atY: barBottom + 24) {
            sleep(3)   // the pictures arrive
            libShot(s, name)
        } else {
            libSkip(s, name, "the collection's heading was not found")
        }
    }

    /// The same grid with the iPad on its side. The tab is opened and the heading found upright; then the iPad is turned.
    /// On its side the tabs stand in a sidebar: one picture with it, then it is closed and the grid has the whole width,
    /// at its top and one screen further down. Upright again at the end, however this ends.
    private func tilesGalleryLandscape(_ s: String) {
        let beside = "14-gallery-grid-landscape-sidebar", wide = "07-gallery-grid-landscape", down = "15-gallery-grid-landscape-down"
        defer {
            XCUIDevice.shared.orientation = .portrait
            sleep(3)
        }
        XCUIDevice.shared.orientation = .portrait
        guard goTab("Gallery") else {
            for n in [beside, wide, down] { libSkip(s, n, "the Gallery tab was not found") }
            return
        }
        _ = tapIf(tab("Gallery"))
        sleep(4)
        let header = app.staticTexts["The Collection"].firstMatch
        _ = settle(header, atY: barBottom + 24)
        XCUIDevice.shared.orientation = .landscapeLeft
        var turned = false
        for _ in 0..<10 where !turned {
            sleep(1)
            let w = app.windows.firstMatch.frame
            turned = w.width > w.height
        }
        sleep(4)   // the grid is laid out again for the new width
        guard turned else {
            for n in [beside, wide, down] { libSkip(s, n, "the iPad did not turn on its side") }
            return
        }
        let row = app.cells["Gallery"].firstMatch
        if row.exists && row.isHittable {
            if settle(header, atY: barBottom + 24) {
                sleep(3)
                libShot(s, beside)
            } else {
                libSkip(s, beside, "the collection's heading was not found")
            }
            let toggles = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'sidebar'"))
            for k in 0..<min(toggles.count, 3) {
                let t = toggles.element(boundBy: k)
                if t.exists && t.isHittable { t.tap(); break }
            }
            sleep(4)
            if row.exists && row.isHittable { print("LIBRARY the sidebar did not close") }
        } else {
            libSkip(s, beside, "no sidebar on this iPad")
        }
        guard settle(header, atY: barBottom + 24) else {
            libSkip(s, wide, "the collection's heading was not found")
            libSkip(s, down, "the collection's heading was not found")
            return
        }
        sleep(4)   // the pictures arrive
        libShot(s, wide)
        // One screen down, in two drags with no fling, then the first whole row set just under the bar.
        for _ in 0..<2 {
            let a = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.88))
            let b = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.46))
            a.press(forDuration: 0.05, thenDragTo: b, withVelocity: .slow, thenHoldForDuration: 0.4)
            sleep(1)
        }
        let edge = barBottom
        var first: XCUIElement? = nil
        var top = CGFloat.greatestFiniteMagnitude
        for b in app.scrollViews.buttons.allElementsBoundByIndex.prefix(80) {
            let f = b.frame
            if f.height > 120 && f.minY > edge && f.minY < top { first = b; top = f.minY }
        }
        if let first { _ = settle(first, atY: edge + 16) }
        sleep(4)
        libShot(s, down)
    }

    /// A Likely Story: the two-passage quiz with Passage A chosen, and the Pangram dials before and after a run.
    private func tilesLikelyStory(_ s: String) {
        let names = ["09-likely-story-passage-a", "10-likely-story-pangram", "11-likely-story-pangram-run"]
        guard openEssay("A Likely Story") else {
            for n in names { libSkip(s, n, "the essay was not found in Latest") }
            return
        }
        closeContents()
        let heading = app.webViews.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Guess which of these two passages")).firstMatch
        let pickA = app.webViews.buttons.matching(NSPredicate(format: "label == %@", "Passage A")).firstMatch
        let win = app.windows.firstMatch.frame
        _ = settle(heading, atY: barBottom + 24)
        if !(pickA.exists && pickA.isHittable && pickA.frame.maxY < win.maxY - 40) {
            _ = settle(pickA, at: slot == "duo" ? 0.8 : 0.88, bottom: true)
        }
        if pickA.exists && pickA.isHittable {
            pickA.tap()
            sleep(2)
            libShot(s, names[0])
        } else {
            libSkip(s, names[0], "the Passage A button could not be reached")
        }
        _ = libJump("AI detectors")
        let title = app.webViews.staticTexts.matching(NSPredicate(format: "label ==[c] %@", "Run Pangram on both passages")).firstMatch
        guard settle(title, atY: barBottom + 24) else {
            libSkip(s, names[1], "the Pangram figure was not found")
            libSkip(s, names[2], "the Pangram figure was not found")
            backToTabs()
            return
        }
        libShot(s, names[1])
        var ran = 0
        for p in ["A", "B"] {
            let run = app.webViews.buttons.matching(NSPredicate(format: "label == %@", "Run Pangram on Passage \(p)")).firstMatch
            if run.exists && run.isHittable {
                run.tap()
                ran += 1
                sleep(2)
            }
        }
        if ran > 0 {
            sleep(3)   // the dials fill
            libShot(s, names[2])
        } else {
            libSkip(s, names[2], "no Run Pangram button could be tapped")
        }
        pageToTop()
        backToTabs()
    }

    /// Artificial Minds and the Law on the iPad: the map's title just under the bar, the key's tiles and the whole map
    /// below it; then Ohio's tile tapped.
    private func tilesLaw(_ s: String) {
        let names = ["12-law-map", "13-law-map-ohio"]
        guard openEssay("Artificial Minds and the Law") else {
            for n in names { libSkip(s, n, "the essay was not found in Latest") }
            return
        }
        closeContents()
        _ = libJump("In the United States")
        let title = app.webViews.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", "laws and bills on AI personhood")).firstMatch
        guard settle(title, atY: barBottom + 24) else {
            for n in names { libSkip(s, n, "the map's title was not found") }
            backToTabs()
            return
        }
        libShot(s, names[0])
        let ohio = app.webViews.buttons.matching(NSPredicate(format: "label == %@", "Ohio")).firstMatch
        if ohio.exists && ohio.isHittable {
            ohio.tap()
            sleep(2)
            libShot(s, names[1])
        } else {
            libSkip(s, names[1], "Ohio's tile was not found")
        }
        pageToTop()
        backToTabs()
    }

    /// The same map on a phone, where the key stands under it: its title just under the bar; the map just under the bar,
    /// with the key below; the map in the middle of the screen.
    private func tilesLawPhone(_ s: String) {
        let names = ["12-law-map", "16-law-map-whole", "17-law-map-centred"]
        guard openEssay("Artificial Minds and the Law") else {
            for n in names { libSkip(s, n, "the essay was not found in Latest") }
            return
        }
        closeContents()
        _ = libJump("In the United States")
        let title = app.webViews.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", "laws and bills on AI personhood")).firstMatch
        guard settle(title, atY: barBottom + 14) else {
            for n in names { libSkip(s, n, "the map's title was not found") }
            pageToTop()
            backToTabs()
            return
        }
        sleep(1)
        libShot(s, names[0])
        let map = app.webViews.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", "Map of AI personhood")).firstMatch
        let edge = barBottom, foot = app.windows.firstMatch.frame.maxY
        let found = map.exists && map.frame.height > 60
        let top = found ? map.frame.minY - title.frame.minY : 113      // from the title's top to the map's
        let height = found ? map.frame.height : 199
        print("LIBRARY law map: found \(found), \(top) under its title, \(height) high, bar ends \(edge), screen ends \(foot)")
        if settle(title, atY: edge + 10 - top) { sleep(1); libShot(s, names[1]) } else { libSkip(s, names[1], "the page did not settle") }
        if settle(title, atY: (edge + foot - height) / 2 - top) { sleep(1); libShot(s, names[2]) } else { libSkip(s, names[2], "the page did not settle") }
        pageToTop()
        backToTabs()
    }

    /// Home at its top, every card closed.
    private func tilesHome(_ s: String) {
        guard goTab("Home") else {
            libSkip(s, "20-home", "the Home tab was not found")
            return
        }
        _ = tapIf(tab("Home"))   // a second tap takes the list back to its top
        sleep(5)
        libShot(s, "20-home")
    }

    /// Home on a phone with one card open, as the app leaves it after the tap: the card just under the bar. Steps with the
    /// band above it in view too go in the run's artifact and are not filed.
    private func tilesHomeOpen(_ s: String, only: Int? = nil) {
        let cards: [(Int, String, String)] = [(2, "Can Artificial Minds Feel", "24-home-card-open-feel"),
                                              (3, "Artificial Minds and the Law", "25-home-card-open-law"),
                                              (7, "Who Killed Aldous Finch", "26-home-card-open-finch"),
                                              (4, "Who Learns Faster", "27-home-card-open-toddler")]
        for (k, title, name) in cards where only == nil || only == k {
            guard goTab("Home") else { libSkip(s, name, "the Home tab was not found"); continue }
            _ = tapIf(tab("Home"))
            sleep(3)
            guard openHomeCard(k, title), any("open-card-read").waitForExistence(timeout: 6) else {
                libSkip(s, name, "the card did not open")
                continue
            }
            sleep(2)
            let read = any("open-card-read")
            print("LIBRARY home open: \(name): Read at \(read.frame), bar ends \(barBottom), next band \(any("band-\(k + 1)").frame)")
            libShot(s, name)
            let at = read.frame.minY
            // The moves after which the list ends on a whole row, or on a hair of the next one, its title not yet in.
            let foot = app.windows.firstMatch.frame.maxY
            var ends: [CGFloat] = []
            for n in (k + 1)...(k + 3) {
                let f = any("band-\(n)").frame
                if f.height > 0 && abs(foot - f.maxY) < 70 { ends += [foot - f.maxY, foot - f.maxY - 5, foot - f.maxY - 10] }
            }
            print("LIBRARY home open: rows end at moves \(ends)")
            for w in [30, 60, 82, 94] + ends {
                _ = settleFine(to: at + w) { read.frame.minY }
                let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
                a.name = "steps__\(name)__\(Int(w))"
                a.lifetime = .keepAlways
                add(a)
            }
        }
    }

    /// Home with the toddler's card open, the closed phone on its side, both ways round. The card is opened after the turn
    /// (another one first), so the app itself brings it under the bar.
    private func tilesHomeLandscape(_ s: String) {
        defer {
            XCUIDevice.shared.orientation = .portrait
            sleep(3)
        }
        let ways: [(UIDeviceOrientation, String)] = [(.landscapeLeft, "28-home-card-open-toddler-landscape-camera-top-left"),
                                                     (.landscapeRight, "28-home-card-open-toddler-landscape")]
        for (way, name) in ways {
            XCUIDevice.shared.orientation = way
            var turned = false
            for _ in 0..<10 where !turned {
                sleep(1)
                let w = app.windows.firstMatch.frame
                turned = w.width > w.height
            }
            sleep(2)
            print("LIBRARY landscape \(name): window \(app.windows.firstMatch.frame), turned \(turned)")
            guard turned else { libSkip(s, name, "the app did not turn on the cover screen"); continue }
            guard goTab("Home") else { libSkip(s, name, "the Home tab was not found"); continue }
            _ = tapIf(tab("Home"))
            sleep(3)
            _ = openHomeCard(3, "Artificial Minds and the Law")
            sleep(2)
            guard openHomeCard(4, "Who Learns Faster"), any("open-card-read").waitForExistence(timeout: 6) else {
                libSkip(s, name, "the card did not open")
                continue
            }
            sleep(3)
            let read = any("open-card-read")
            print("LIBRARY landscape \(name): Read at \(read.frame), title \(any("Read").frame), bar ends \(barBottom)")
            libShot(s, name)
            let at = read.frame.minY
            for w in [20, 45, 66, 80, -20, -45] as [CGFloat] {
                _ = settleFine(to: at + w) { read.frame.minY }
                sleep(2)   // the scroll bar fades
                let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
                a.name = "steps__\(name)__\(Int(w))"
                a.lifetime = .keepAlways
                add(a)
            }
        }
    }

    /// The top of an essay as the app opens it.
    private func tilesTop(_ s: String, _ name: String, _ title: String) {
        guard openEssay(title) else {
            libSkip(s, name, "the essay was not found in Latest")
            return
        }
        closeContents()
        libShot(s, name)
        backToTabs()
    }

    /// Scrolls until `now()` is `target`, to about a point. A finger's first points do not scroll; how many is learnt.
    private func settleFine(to target: CGFloat, _ now: () -> CGFloat) -> Bool {
        let h = app.windows.firstMatch.frame.height
        guard h > 0 else { return false }
        var slop: CGFloat = 10
        for _ in 0..<14 {
            let before = now()
            let delta = before - target
            if abs(delta) <= 1.2 { return true }
            let want = max(-0.5 * h, min(0.5 * h, delta))
            let drag = want + (want > 0 ? slop : -slop)
            let fromY: CGFloat = drag > 0 ? 0.8 * h : 0.25 * h
            let origin = app.coordinate(withNormalizedOffset: CGVector(dx: 0.35, dy: 0))
            origin.withOffset(CGVector(dx: 0, dy: fromY)).press(forDuration: 0.05, thenDragTo: origin.withOffset(CGVector(dx: 0, dy: fromY - drag)),
                                                               withVelocity: .slow, thenHoldForDuration: 0.5)
            usleep(700_000)
            let moved = before - now()
            if abs(want) < 0.45 * h && abs(moved) > 0.5 { slop = max(0, min(24, slop + abs(want) - abs(moved))) }
        }
        return abs(now() - target) <= 4
    }

    /// Folding a Protein, Folding a Shirt on a closed phone, each picture ending between two lines: the top, the grid of
    /// networks, network 1. Steps on either side of each stop go in the run's artifact and are not filed.
    private func tilesFolding(_ s: String) {
        let names = ["23-folding-top-clean", "21-folding-networks", "22-folding-network-1"]
        guard openEssay("Folding a Protein") else {
            for n in names { libSkip(s, n, "the essay was not found in Latest") }
            return
        }
        closeContents()
        let bar = barBottom, foot = app.windows.firstMatch.frame.maxY
        func steps(_ name: String, _ ways: [CGFloat], _ at: CGFloat, _ now: () -> CGFloat) {
            for w in ways {
                _ = settleFine(to: at + w, now)
                let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
                a.name = "steps__\(name)__\(Int(w))"
                a.lifetime = .keepAlways
                add(a)
            }
        }
        func texts(_ format: String, _ v: String) -> XCUIElement {
            app.webViews.staticTexts.matching(NSPredicate(format: format, v)).firstMatch
        }
        // The top: the essay's second line of small capitals ended in a cut row; 20 points show it whole.
        let lead = texts("label CONTAINS[c] %@", "most famous win")
        if lead.waitForExistence(timeout: 8) {
            let at = lead.frame.minY - 20
            print("LIBRARY folding: lead \(lead.frame), bar \(bar), foot \(foot)")
            _ = settleFine(to: at) { lead.frame.minY }
            libShot(s, names[0])
            steps("top", [-2], at) { lead.frame.minY }
        } else { libSkip(s, names[0], "the opening lines were not found") }

        let line = app.webViews.links.matching(NSPredicate(format: "label ==[c] %@", "The dozen networks")).firstMatch
        if line.waitForExistence(timeout: 8) {
            _ = settle(line, atY: bar + 40, x: 0.35)
            // The fifth card's foot, from whatever of the card can be found below the heading.
            var under: CGFloat = 0
            for q in [app.webViews.links, app.webViews.staticTexts, app.webViews.otherElements] {
                let found = q.matching(NSPredicate(format: "label CONTAINS %@ OR label CONTAINS %@", "Stable Diffusion", "Make a picture"))
                for k in 0..<min(found.count, 6) where under == 0 {
                    let e = found.element(boundBy: k), f = e.frame
                    let down = f.minY - line.frame.minY
                    print("LIBRARY folding: fifth card? '\(e.label.prefix(50))' \(f), \(down) under the heading")
                    if down > 300 && down < 800 {
                        under = f.maxY - line.frame.minY + (f.height > 60 ? 0 : e.label.contains("Stable") ? 12 : 34)
                    }
                }
            }
            print("LIBRARY folding: the fifth card ends \(under) under the heading")
            // 19 points past the card's foot: the line above the heading is gone under the bar, the sixth title not yet in.
            let at = under > 0 ? foot - 22 - under : bar + 38
            _ = settleFine(to: at) { line.frame.minY }
            libShot(s, names[1])
            steps("grid", [1.5, 3, -1.5], at) { line.frame.minY }
        } else { libSkip(s, names[1], "the heading was not found") }

        let dek = texts("label BEGINSWITH %@", "Now Playing runs in the background")
        if dek.waitForExistence(timeout: 8) {
            _ = settle(dek, atY: bar + 60, x: 0.35)
            let at = bar - 6        // the card stands 20 points under these lines
            _ = settleFine(to: at) { dek.frame.maxY }
            print("LIBRARY folding: network 1's lines \(dek.frame)")
            libShot(s, names[2])
            steps("network", [-1.5, 1.5], at) { dek.frame.maxY }
        } else { libSkip(s, names[2], "network 1 was not found") }
        pageToTop()
        backToTabs()
    }

    /// The screens for the App Store tiles that were put together by hand: first in the library, so the time budget
    /// never reaches them. All in one section, store-tiles.
    private func libraryTiles() {
        let s = "store-tiles"
        tilesHome(s)   // first: once an essay has been read, Home shows Continue reading at its top
        tilesTop(s, "18-folding-top", "Folding a Protein")
        tilesTop(s, "19-finch-top", "Who Killed Aldous Finch")
        tilesAttention(s)
        tilesLight(s)
        if isPad {
            tilesGalleryLandscape(s)
        } else {
            libSkip(s, "07-gallery-grid-landscape", "taken on the iPad only")
        }
        tilesGallery(s, "08-gallery-grid-portrait")
        tilesLikelyStory(s)
        if isPad {
            tilesLaw(s)
        } else {
            tilesLawPhone(s)
            tilesFolding(s)
            tilesHomeOpen(s)
            libSkip(s, "13-law-map-ohio", "taken on the iPad only")
        }
    }

    // MARK: Library: the iPhone Duo's inner screen (23 December 2026)

    /// Turns the simulator's hinge: 180 is flat open, 0 closed (AMStorePose.m).
    private func hinge(_ degrees: Double) {
        guard let pose = NSClassFromString("AMStorePose") as? NSObject.Type else { print("LIBRARY no hinge helper"); return }
        _ = pose.perform(NSSelectorFromString("pose:"), with: NSNumber(value: degrees))
    }

    /// Asks the job, outside the simulator, for something (a file named `name` in the shared folder) and waits for it.
    private func askHost(_ name: String) {
        guard let dir = ProcessInfo.processInfo.environment["AM_HOST_DIR"], !dir.isEmpty else { return }
        FileManager.default.createFile(atPath: dir + "/" + name + ".ask", contents: Data())
        for _ in 0..<120 where !FileManager.default.fileExists(atPath: dir + "/" + name + ".done") { usleep(500_000) }
    }

    /// True while the Duo stands open and the app is on its inner screen. The test's own idea of the app then stays on the
    /// cover: points measured from the app land there, and XCUIScreen.main is the dark cover.
    private var duoOpen: Bool { innerLit }

    /// The inner screen in points: 951 x 669 as the phone opens, 669 x 951 turned. The app's own frame can come with its
    /// sides swapped, so the sides follow the posture.
    private var area: CGRect {
        let f = app.windows.firstMatch.frame
        let long = max(f.width, f.height), short = min(f.width, f.height)
        return innerTall ? CGRect(x: 0, y: 0, width: short, height: long) : CGRect(x: 0, y: 0, width: long, height: short)
    }

    /// A point on the inner screen, measured from an element that is on it. Which element carries a touch there is found
    /// by trying (`anchorWay` moves on when a drag moved nothing).
    private func point(_ x: CGFloat, _ y: CGFloat) -> XCUICoordinate {
        let ways: [XCUIElement] = [app.windows.firstMatch, app.webViews.firstMatch, app.scrollViews.firstMatch, app.buttons.firstMatch]
        let there = ways.filter { $0.exists && $0.frame.height > 0 }
        guard !there.isEmpty else { return app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: x, dy: y)) }
        let e = there[anchorWay % there.count]
        let f = e.frame
        return e.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: x - f.minX, dy: y - f.minY))
    }

    /// `settle` on the inner screen.
    private func settleOpen(_ e: XCUIElement, atY target: CGFloat, bottom: Bool, x: CGFloat) -> Bool {
        let a = area
        var still = 0
        for _ in 0..<60 {
            let f = e.frame
            guard f.height > 0 else { return false }
            let delta = (bottom ? f.maxY : f.minY) - target
            if abs(delta) <= 14 { return true }
            let most = a.height * 0.6
            let step = max(-most, min(most, delta))
            let from: CGFloat = step > 0 ? a.height * 0.86 : a.height * 0.24
            point(a.width * x, from).press(forDuration: 0.05, thenDragTo: point(a.width * x, from - step),
                                           withVelocity: abs(delta) > a.height ? .default : .slow, thenHoldForDuration: 0.3)
            usleep(600_000)
            if abs(e.frame.minY - f.minY) < 2 {
                still += 1
                anchorWay += 1
                if still == 1 || still == 4 { print("LIBRARY inner: a drag moved nothing, way \(anchorWay)") }
                if still > 8 { break }
            } else {
                still = 0
            }
        }
        let f = e.frame
        print("LIBRARY inner: not settled, \(f) for \(target)")
        return abs((bottom ? f.maxY : f.minY) - target) <= 40
    }

    /// One picture of the inner screen: the app's own (whole when the phone stands as it opens, a pixel short on each side),
    /// and one the job takes from outside the simulator, which finish.py prefers when it has the screen's full size.
    private func innerShot(_ section: String, _ name: String) {
        if overBudget { libSkip(section, name, "the library's time budget ran out"); return }
        sleep(1)
        let screen = app.screenshot()
        let a = XCTAttachment(screenshot: screen)
        a.name = "\(slot)__lib__\(section)__\(name)"
        a.lifetime = .keepAlways
        add(a)
        askHost("\(section)__\(name)")
        print("LIBRARY \(name): area \(area), app picture \(screen.image.size) turn \(screen.image.imageOrientation.rawValue)")
    }

    /// Opens the phone, and turns it when `tall`. False when the app did not reach the inner screen.
    private func openDuo(tall: Bool) -> Bool {
        for _ in 0..<3 where !innerLit {
            hinge(180)
            sleep(3)
            let f = app.windows.firstMatch.frame
            innerLit = max(f.width, f.height) > 900
            print("LIBRARY inner: window \(f), app \(app.frame), \(XCUIScreen.screens.count) screens")
        }
        guard innerLit else { return false }
        if tall {
            XCUIDevice.shared.orientation = .landscapeLeft   // the open phone's upright posture (ReaderInsetTests)
            sleep(6)
            innerTall = true
            print("LIBRARY inner, turned: window \(app.windows.firstMatch.frame), app \(app.frame), bar \(any("bar-title").frame)")
        }
        return true
    }

    /// On the turned open phone a scroll in an essay moves the app's bar up by 48 points, under the strip with the clock,
    /// where it can be neither seen nor tapped (runs 51241722520 and 51247983336; told to the owner). A turn away and
    /// back puts it right.
    private func barHome() {
        let logo = any("reader-home")
        guard innerTall, logo.exists, logo.frame.minY < 70 else { return }
        print("LIBRARY inner: the bar is up at \(logo.frame.minY)")
        XCUIDevice.shared.orientation = .portrait
        sleep(4)
        XCUIDevice.shared.orientation = .landscapeLeft
        sleep(6)
        print("LIBRARY inner: after a turn the bar is at \(logo.frame.minY)")
    }

    /// The Duo's inner screen: Home, the gallery, the essays, two experiments, the law map, as it opens or turned.
    private func innerSet(tall: Bool) {
        let s = "store-tiles-inner"
        func n(_ k: Int, _ name: String) -> String { "\(two(tall ? k + 20 : k))-\(name)" + (tall ? "-tall" : "") }
        func text(_ part: String) -> XCUIElement {
            app.webViews.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", part)).firstMatch
        }
        guard openDuo(tall: tall) else {
            libSkip(s, n(1, "home"), "the phone did not open")
            return
        }
        /// Settles, then takes; a page that did not settle is taken too, since it may do, and the log tells.
        func take(_ k: Int, _ name: String, _ e: XCUIElement, atY y: CGFloat, bottom: Bool = false, x: CGFloat = 0.4) {
            if e.waitForExistence(timeout: 8) {
                _ = settle(e, atY: y, bottom: bottom, x: x)
                barHome()
                print("LIBRARY inner: \(name) stands at \(e.frame), asked for \(y)")
                libShot(s, n(k, name))
            } else {
                libSkip(s, n(k, name), "what it shows was not found")
            }
        }
        func essay(_ k: Int, _ name: String, _ title: String) -> Bool {
            guard openEssay(title) else { libSkip(s, n(k, name), "the essay was not found in Latest"); return false }
            libShot(s, n(k, name))
            return true
        }

        sleep(3)
        libShot(s, n(1, "home"))
        let band = any("band-2")
        if band.exists {
            band.tap()
            sleep(4)
            libShot(s, n(16, "home-card-open"))
        } else {
            libSkip(s, n(16, "home-card-open"), "the second card was not found")
        }
        if goTab("Gallery") {
            sleep(3)
            take(2, "gallery-collection", app.staticTexts["The Collection"].firstMatch, atY: barBottom + 14)
            sleep(2)
            for _ in 0..<2 {
                let a = area
                point(a.width * 0.4, a.height * 0.86).press(forDuration: 0.05, thenDragTo: point(a.width * 0.4, a.height * 0.5), withVelocity: .slow, thenHoldForDuration: 0.3)
                sleep(1)
            }
            let edge = barBottom
            var row: XCUIElement? = nil
            var top = CGFloat.greatestFiniteMagnitude
            for b in app.scrollViews.buttons.allElementsBoundByIndex.prefix(80) {
                let f = b.frame
                if f.height > 90 && f.minY > edge && f.minY < top { row = b; top = f.minY }
            }
            if let row { _ = settle(row, atY: edge + 14, x: 0.4) }
            sleep(3)
            libShot(s, n(3, "gallery-down"))
        } else {
            libSkip(s, n(2, "gallery-collection"), "the Gallery tab was not found")
        }
        if goTab("Experiments") { sleep(2); libShot(s, n(15, "experiments")) }

        if essay(4, "finch-top", "Who Killed Aldous Finch") { backToTabs() }
        if essay(5, "attention-top", "How Attention Works") { backToTabs() }
        if essay(6, "feel-top", "Can Artificial Minds Feel") { backToTabs() }
        if essay(9, "law-top", "Artificial Minds and the Law") {
            // Turned, the title, the key and the whole map fit; as the phone opens, the map with the key's tiles above it.
            if tall {
                take(13, "law-map", text("laws and bills on AI personhood"), atY: barBottom + 20)
            } else {
                _ = settle(text("laws and bills on AI personhood"), atY: barBottom + 20, x: 0.4)
                let map = app.webViews.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", "Map of AI personhood")).firstMatch
                take(13, "law-map", map, atY: area.maxY - 34, bottom: true)
            }
            backToTabs()
        }
        if essay(7, "likely-story-top", "A Likely Story") {
            let pick = app.webViews.buttons.matching(NSPredicate(format: "label == %@", "Passage A")).firstMatch
            if pick.waitForExistence(timeout: 8) {
                _ = settle(pick, atY: area.maxY - 100, bottom: true, x: 0.06)
                pick.tap()
                sleep(2)
                barHome()
                libShot(s, n(11, "likely-story-passage-a"))
            } else { libSkip(s, n(11, "likely-story-passage-a"), "the button was not found") }
            let title = text("Run Pangram on both passages")
            if title.waitForExistence(timeout: 8) {
                _ = settle(title, atY: barBottom + 20, x: 0.06)
                for p in ["A", "B"] {
                    let run = app.webViews.buttons.matching(NSPredicate(format: "label == %@", "Run Pangram on Passage \(p)")).firstMatch
                    if run.exists && run.frame.midY < area.maxY - 12 { run.tap(); sleep(2) }
                }
                sleep(3)
                barHome()
                libShot(s, n(12, "likely-story-pangram-run"))
            } else { libSkip(s, n(12, "likely-story-pangram-run"), "the figure was not found") }
            backToTabs()
        }
        if openExperiment("Where the Light Begins") {
            let marker = app.webViews.sliders.matching(NSPredicate(format: "label BEGINSWITH[c] %@", "Marker for artificial minds")).firstMatch
            let line = app.webViews.sliders.matching(NSPredicate(format: "label BEGINSWITH[c] %@", "The line where experience begins")).firstMatch
            if settle(marker, atY: area.maxY - 24, bottom: true, x: 0.4) && line.exists {
                libShot(s, n(17, "light-marker-at-rest"))
                tapAt(x: line.frame.minX + 28, y: line.frame.midY)
                sleep(2)
                let m = marker.frame
                dragAt(x: m.maxX - 14, fromY: m.midY, toY: line.frame.midY)
                sleep(3)
                print("LIBRARY inner: the marker says: \(marker.value as? String ?? "")")
                libShot(s, n(10, "light-marker-on-the-line"))
            } else { libSkip(s, n(10, "light-marker-on-the-line"), "the marker was not found") }
            backToTabs()
        }
        // Last: after a long way down this essay the turned phone had lost the app's bar.
        if essay(8, "folding-top", "Folding a Protein") {
            // The line "The dozen networks" in the page's own contents, with the grid of twelve under it.
            let line = app.webViews.links.matching(NSPredicate(format: "label ==[c] %@", "The dozen networks")).firstMatch
            take(14, "folding-networks", line, atY: barBottom + 14)
            print("LIBRARY inner: the bar is there after the grid: \(any("reader-home").exists)")
            let first = app.webViews.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Now Playing runs in the background")).firstMatch
            take(18, "folding-network-1", first, atY: barBottom + 74)
            print("LIBRARY inner: the bar is there after network 1: \(any("reader-home").exists), \(any("reader-home").frame)")
            backToTabs()
        }
    }

    /// Diagrams of the transformer on the open phone held tall. The phone folds across the middle of that screen, so each
    /// diagram is taken twice: wholly above the middle with its caption below it, and centred across the middle.
    private func innerFigures() {
        let s = "store-tiles-inner"
        guard openDuo(tall: true) else {
            libSkip(s, "41-attention-layer-above-tall", "the phone did not open")
            return
        }
        let middle = area.midY
        func figure(_ name: String, _ words: String, drawn: String, high: CGFloat, above: Bool = true, across: Bool = true) {
            let caption = app.webViews.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", words)).firstMatch
            guard caption.waitForExistence(timeout: 8) else {
                for w in ["above", "across"] { libSkip(s, "\(name)-\(w)-tall", "its caption was not found") }
                return
            }
            // The drawing's height: measured where it can be found, else worked out from its shape and the column.
            let art = app.webViews.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", drawn)).firstMatch
            let found = art.exists ? art.frame : .zero
            let height = found.height > 60 && found.height < 760 ? found.height : high
            print("LIBRARY figure \(name): caption \(caption.frame), drawing \(found), height taken \(height)")
            for (way, y) in [("above", middle + 14), ("across", middle + height / 2 + 10)] where way == "above" ? above : across {
                _ = settle(caption, atY: y, x: 0.03)
                barHome()
                print("LIBRARY figure \(name) \(way): caption at \(caption.frame.minY), asked for \(y), middle \(middle)")
                libShot(s, "\(name)-\(way)-tall")
            }
        }
        if openEssay("How Attention Works") {
            figure("47-attention-twelve-layers", "run through the 12 layers from left to right", drawn: "\u{201C}The\u{201D}, \u{201C}Golden", high: 164)
            figure("41-attention-layer", "Layer 3, enlarged. Attention", drawn: "Layer 3, enlarged, around", high: 269)
            figure("43-attention-one-head", "enlarged. Q is compared", drawn: "Head 3 of layer 3, enlarged", high: 349)
            figure("42-attention-search", "One search, in head 3 of layer 3", drawn: "One search in head 3", high: 282)
            figure("44-attention-whole", "All of attention for", drawn: "Attention for \u{201C}Gate", high: 590, above: false)
            backToTabs()
        } else { libSkip(s, "41-attention-layer-above-tall", "the essay was not found in Latest") }
        // This essay has no drawing of a transformer: the row of chairs stands for its words, and a table matches the story
        // to the machine.
        if openEssay("Who Killed Aldous Finch") {
            figure("46-finch-chairs", "Nine seated. The answer takes", drawn: "Nine chairs taken", high: 110)
            let head = app.webViews.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Now match the story")).firstMatch
            if head.waitForExistence(timeout: 8) {
                _ = settle(head, atY: barBottom + 16, x: 0.03)
                barHome()
                libShot(s, "45-finch-story-and-machine-tall")
            } else { libSkip(s, "45-finch-story-and-machine-tall", "the table was not found") }
            backToTabs()
        }
    }

    // MARK: - The library test

    /// The library (Submission/screenshots/library): many plain screens on every device, for previews and later work,
    /// never for the App Store listing as they are. Run by the workflow in a step of its own after the two tests above.
    /// Each screen that cannot be reached is skipped with a note and the test goes on; nothing here asserts.
    func testStoreScreenshotsLibrary() {
        libraryStart = Date()
        app.launch()
        if !tab("Home").waitForExistence(timeout: 90) { backToTabs() }   // the app reopens on a screen left open
        guard tab("Home").waitForExistence(timeout: 10) else {
            libSkip("home", "01-top", "the tab bar did not appear after launch")
            return
        }
        sleep(10)   // Home's pictures arrive from the site
        if libraryPart == "gallery" {
            tilesGalleryLandscape("store-tiles")
            backToTabs()
            return
        }
        if libraryPart == "home-landscape" {
            tilesHomeLandscape("store-tiles")
            return
        }
        if libraryPart == "home-toddler" {
            tilesHomeOpen("store-tiles", only: 4)
            return
        }
        if libraryPart == "inner-figures" {
            innerFigures()
            return
        }
        if libraryPart == "home" {
            tilesHomeOpen("store-tiles")
            return
        }
        if libraryPart == "folding" {
            tilesFolding("store-tiles")
            return
        }
        if libraryPart == "inner" || libraryPart == "inner-tall" {
            innerSet(tall: libraryPart == "inner-tall")
            return
        }
        if libraryPart == "tiles" {
            libraryTiles()
            backToTabs()
            return
        }
        if libraryPart != "2" {
            libraryTiles()
            libraryHome()
            libraryList("Latest", "latest")
            librarySearch()
            librarySettings()
            libraryList("Experiments", "experiments")
            libraryLight()
            libraryHumanOrMachine()
            libraryGrammarTrap()
            libraryPlainExperiment("exp-the-stitched-movie", "The Stitched Movie")
            libraryPlainExperiment("exp-the-mirror-search", "The Mirror Search")
            libraryGallery()
            libraryViewer()
        }
        if libraryPart != "1" {
            for e in essayPlans { libraryEssay(e) }
        }
        backToTabs()
        print("LIBRARY done in \(Int(Date().timeIntervalSince(libraryStart))) s")
    }

    // MARK: - The App Store tiles, retaken on 27 December 2026 (branch fable/tiles-1227-t1)

    /// One screen of a tile, and a line in the log that says where its anchor stands.
    private func tile(_ name: String, _ anchor: XCUIElement? = nil) {
        sleep(1)
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = "\(slot)__tile__\(name)"
        a.lifetime = .keepAlways
        add(a)
        let place = anchor.map { $0.exists ? "\($0.frame)" : "gone" } ?? "-"
        print("TILE \(slot) \(name): anchor \(place), bar ends \(barBottom), window \(app.windows.firstMatch.frame)")
    }

    private func pageText(_ part: String) -> XCUIElement {
        app.webViews.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", part)).firstMatch
    }

    /// The same screen at a few heights round the wanted one, so that the one that fits the tile best can be taken.
    private func tiles(_ name: String, _ e: XCUIElement, at y: CGFloat, _ ways: [CGFloat] = [0]) {
        guard e.waitForExistence(timeout: 10) else { print("TILE \(slot) \(name): NOT FOUND"); return }
        _ = settle(e, atY: y, x: 0.35)
        for w in ways {
            let ok = settleFine(to: y + w) { e.frame.minY }
            print("TILE \(slot) \(name): asked \(y + w), settled \(ok)")
            tile(ways.count == 1 ? name : "\(name)-\(Int(w))", e)
        }
    }

    /// An essay as it opens.
    private func tileTop(_ name: String, _ title: String) {
        guard openEssay(title) else { print("TILE \(slot) \(name): NOT OPENED"); return }
        closeContents()
        sleep(3)
        tile(name)
        backToTabs()
    }

    /// The light experiment with the line under one animal and the marker between two.
    private func tileLight(_ name: String, adult: CGFloat, above: String, below: String, marker between: (String, String), says: String) {
        guard openExperiment("Where the Light Begins") else { print("TILE \(slot) \(name): NOT OPENED"); return }
        let first = webText("Adult")
        guard first.waitForExistence(timeout: 10) else { print("TILE \(slot) \(name): no column"); return }
        _ = settle(first, atY: adult, x: 0.45)
        _ = settleFine(to: adult) { first.frame.midY }
        tile(name + "-before", first)
        let a = webText(above).frame, b = webText(below).frame
        tapAt(x: b.midX, y: (a.midY + b.midY) / 2 + 3)
        sleep(2)
        print("TILE \(slot) \(name): the line says '\(lineAnswer())', wanted '\(says)'")
        let marker = app.webViews.sliders.matching(NSPredicate(format: "label BEGINSWITH[c] %@", "Marker for artificial minds")).firstMatch
        for _ in 0..<3 {
            let m = marker.frame, c = webText(between.0).frame, d = webText(between.1).frame, to = (c.midY + d.midY) / 2
            if abs(m.midY - to) < 6 { break }
            dragAt(x: m.maxX - 30, fromY: m.midY, toY: to)
            sleep(2)
            print("TILE \(slot) \(name): the marker went from \(m.midY) to \(marker.frame.midY), wanted \(to), it says '\(marker.value as? String ?? "")'")
        }
        _ = settleFine(to: adult) { first.frame.midY }
        sleep(3)
        print("TILE \(slot) \(name): at the end the line says '\(lineAnswer())'")
        tile(name, first)
        backToTabs()
    }

    /// The gallery's grid with one picture's row right under the bar.
    private func tileGallery(_ name: String, _ picture: String) {
        let e = app.buttons[picture].firstMatch
        for _ in 0..<30 where !e.exists { nudge(up: true) }
        guard e.waitForExistence(timeout: 5) else { print("TILE \(slot) \(name): NOT FOUND"); return }
        let bar = barBottom
        for w in [0, 1, -1] as [CGFloat] {
            _ = settle(e, atY: bar + w, x: 0.35)
            _ = settleFine(to: bar + w) { e.frame.minY }
            sleep(5)                                  // the pictures arrive
            tile("\(name)-\(Int(w))", e)
        }
    }

    /// The bar goes away while the page is read on and comes back when it is pulled down. So the page goes a little past the
    /// place, and one pull brings it there with the bar.
    private func tileWithBar(_ name: String, _ e: XCUIElement, at y: CGFloat, near: CGFloat = 5) {
        guard e.waitForExistence(timeout: 10) else { print("TILE \(slot) \(name): NOT FOUND"); return }
        let origin = app.coordinate(withNormalizedOffset: CGVector(dx: 0.35, dy: 0.35))
        var slop: CGFloat = 10
        _ = settle(e, atY: y - 150, x: 0.35)
        for k in 0..<8 {
            _ = settleFine(to: y - 150) { e.frame.minY }
            let from = e.frame.minY
            origin.press(forDuration: 0.05, thenDragTo: origin.withOffset(CGVector(dx: 0, dy: y - from + slop)), withVelocity: .slow, thenHoldForDuration: 0.6)
            sleep(2)
            let off = e.frame.minY - y, bar = barBottom > (isPad ? 70 : 100)
            print("TILE \(slot) \(name): pull \(k), off by \(off), the bar is \(bar ? "there" : "away")")
            if abs(off) <= near && bar { tile(name, e); return }
            slop = max(-20, min(40, slop - off))
        }
        tile(name + "-last", e)
    }

    func testTiles1227() {
        app.launch()
        if !tab("Home").waitForExistence(timeout: 90) { backToTabs() }
        sleep(8)
        switch slot {
        case "iphone":
            tileLightLineLast()
        default:
            tileFigure()
        }
    }

    /// The marker first and the line after it, so that the answer in sight is the line's.
    private func tileLightLineLast() {
        guard openExperiment("Where the Light Begins") else { print("TILE 09: NOT OPENED"); return }
        let first = webText("Adult")
        guard first.waitForExistence(timeout: 10) else { print("TILE 09: no column"); return }
        _ = settle(first, atY: 311, x: 0.45)
        _ = settleFine(to: 311) { first.frame.minY }
        let marker = app.webViews.sliders.matching(NSPredicate(format: "label BEGINSWITH[c] %@", "Marker for artificial minds")).firstMatch
        let m = marker.frame
        dragAt(x: m.maxX - 30, fromY: m.midY, toY: (webText("Fish").frame.midY + webText("Bee").frame.midY) / 2)
        sleep(2)
        _ = settleFine(to: 311) { first.frame.minY }
        tapAt(x: webText("Fish").frame.midX, y: (webText("Crow").frame.midY + webText("Fish").frame.midY) / 2 + 3)
        sleep(4)
        print("TILE 09: the line says '\(lineAnswer())', the marker '\(marker.value as? String ?? "")'")
        for y in [319.7, 318.3, 321] as [CGFloat] {
            _ = settleFine(to: y) { first.frame.minY }
            tile("09-light-\(Int(y * 10))", first)
        }
        backToTabs()
    }

    private func tilePangram() {
        guard openEssay("A Likely Story") else { print("TILE 06: NOT OPENED"); return }
        closeContents()
        _ = libJump("AI detectors")
        let title = webText("Run Pangram on both passages")
        guard settle(title, atY: barBottom + 24) else { print("TILE 06: no figure"); return }
        for p in ["A", "B"] {
            let run = app.webViews.buttons.matching(NSPredicate(format: "label == %@", "Run Pangram on Passage \(p)")).firstMatch
            if tapIf(run) { sleep(3) } else { print("TILE 06: no button \(p)") }
        }
        sleep(4)
        tileWithBar("06-pangram", title, at: 128, near: 3)
        backToTabs()
    }

    private func tileFigure() {
        guard openEssay("How Attention Works") else { print("TILE 04: NOT OPENED"); return }
        closeContents()
        _ = libJump("Inside each layer")
        for y in [397, 393, 401] as [CGFloat] { tileWithBar("04-figure-\(Int(y))", pageText("Layer 3, enlarged. Attention"), at: y, near: 2) }
        backToTabs()
    }

    private func tilePassages() {
        guard openEssay("A Likely Story") else { print("TILE 07: NOT OPENED"); return }
        closeContents()
        let pick = app.webViews.buttons.matching(NSPredicate(format: "label == %@", "Passage A")).firstMatch
        guard settle(pick, atY: 584, x: 0.1) else { print("TILE 07: no button"); return }
        pick.tap()
        sleep(2)
        tileWithBar("07-passages", pick, at: 581, near: 4)
        backToTabs()
    }

    private func tileMap() {
        guard openEssay("Artificial Minds and the Law") else { print("TILE 10: NOT OPENED"); return }
        closeContents()
        _ = libJump("In the United States")
        tileWithBar("10-map", pageText("laws and bills on AI personhood"), at: 104, near: 4)
        backToTabs()
    }

    private func tileWide() {
        guard goTab("Gallery") else { print("TILE 02: no gallery"); return }
        XCUIDevice.shared.orientation = .landscapeLeft
        for _ in 0..<12 where app.windows.firstMatch.frame.width < app.windows.firstMatch.frame.height { sleep(1) }
        sleep(4)
        tile("02-beside")
        let row = app.cells["Gallery"].firstMatch
        let toggles = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'sidebar'"))
        if row.exists && row.isHittable {
            for k in 0..<min(toggles.count, 3) where toggles.element(boundBy: k).isHittable { toggles.element(boundBy: k).tap(); break }
            sleep(4)
            print("TILE 02: the sidebar is \(row.exists && row.isHittable ? "still there" : "closed")")
        }
        tileGallery("02-gallery", "A City of Spruce")
        XCUIDevice.shared.orientation = .portrait
        sleep(3)
    }
}
