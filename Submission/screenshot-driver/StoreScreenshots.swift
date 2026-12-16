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
        return inBar.exists ? inBar.firstMatch : app.buttons[name].firstMatch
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
        for _ in 0..<8 {
            if tab("Home").exists && tab("Home").isHittable { return }
            for label in ["Done", "Close", "Back", "viewer-close"] {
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

    /// Swipes the list until the element can be tapped: up first, then back down.
    private func bringIntoView(_ e: XCUIElement) -> Bool {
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

    /// Jumps to a chapter through Contents (the sheet on an iPhone, the standing column on an iPad), then closes the
    /// iPad's column so the page has the whole width.
    private func jump(to chapter: String) {
        let entry = button(containing: chapter)
        if !(entry.exists && entry.isHittable) {
            let contents = app.buttons["Contents"].firstMatch
            if contents.waitForExistence(timeout: 8) { contents.tap(); sleep(2) }
        }
        if entry.waitForExistence(timeout: 6) {
            // The iPhone's sheet opens at half height: a swipe on its heading raises it to full height.
            let head = app.staticTexts["Contents"].firstMatch
            if !entry.isHittable && head.exists { head.swipeUp(); sleep(2) }
            if entry.isHittable { entry.tap() }
        }
        sleep(6)
        let close = app.buttons["Close"].firstMatch
        if close.exists && close.isHittable { close.tap(); sleep(2) }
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
        let band = button(containing: "Can Artificial Minds Feel")
        if band.waitForExistence(timeout: 15) { band.tap() }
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
                if !app.buttons["The arguments"].firstMatch.exists { contents.tap() }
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
        app.buttons["Settings"].firstMatch.tap()
        sleep(5)
        shot("06-settings-offline")
        backToTabs()

        // 8. Experiments.
        tab("Experiments").tap()
        sleep(5)
        shot("08-experiments")
    }
}
