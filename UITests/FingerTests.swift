import XCTest

/// The owner's twenty findings on build 9, done the way a finger does them (task ios-twenty-1221-f5, 21 December 2026).
/// Each test does the reader's whole action and checks what the reader then sees. A control that only exists proves
/// nothing here. A failure is a finding: these tests are not to be weakened to turn green.
/// Every launch is offline (-uiTestingOffline): the pages come from the app's own bundle and nothing is asked of the site.
/// Lines starting "FINGER" in the log carry what was measured.
final class FingerTests: XCTestCase {
    var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = true
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-uiTestingOffline", "-uiTestingFreshFolder", "-uiTestingForgetPlace",
                               "-latestLastVisit", "", "-introDismissed", "YES"]
    }

    // MARK: Helpers

    private func say(_ text: String) { print("FINGER \(name): \(text)") }

    private func shot(_ label: String) {
        let a = XCTAttachment(screenshot: app.screenshot())
        a.name = "finger-" + label
        a.lifetime = .keepAlways
        add(a)
    }

    private func tab(_ name: String) -> XCUIElement {
        let inBar = app.tabBars.buttons[name]
        return inBar.exists ? inBar.firstMatch : app.buttons[name].firstMatch
    }

    private func launch(_ extra: [String] = []) {
        app.launchArguments += extra
        app.launch()
        XCTAssertTrue(tab("Home").waitForExistence(timeout: 60), "Home is up")
    }

    private var window: CGRect { app.windows.firstMatch.frame }

    /// The part of the screen a reader reads: under the bar, above the home indicator.
    private var readable: CGRect {
        let w = window
        return CGRect(x: w.minX, y: w.minY + w.height * 0.13, width: w.width, height: w.height * 0.83)
    }

    private func isOnScreen(_ e: XCUIElement) -> Bool {
        guard e.exists else { return false }
        let f = e.frame
        return f.width > 1 && f.height > 1 && readable.contains(CGPoint(x: f.midX, y: f.midY))
    }

    /// One drag of a finger, by a share of the window's height (negative: the page moves up, reading on).
    private func drag(_ share: CGFloat, hold: Double = 0.3) {
        let w = window
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.6, dy: share < 0 ? 0.8 : 0.3))
        start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: w.height * share)),
                    withVelocity: .slow, thenHoldForDuration: hold)
    }

    private func fling() { app.swipeUp(velocity: .fast) }

    private func waitShown() {
        let lifted = app.staticTexts.matching(NSPredicate(format: "identifier == 'reader-trace' AND label CONTAINS 'state: shown'")).firstMatch
        XCTAssertTrue(lifted.waitForExistence(timeout: 45), "the page is shown")
        sleep(1)
    }

    private func openFromLatest(_ title: String) {
        tab("Latest").tap()
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", title)).firstMatch
        _ = row.waitForExistence(timeout: 10)
        // Latest keeps its place: back to its top first, then down.
        for _ in 0..<4 where !(row.exists && isOnScreen(row) && row.isHittable) { app.swipeDown(velocity: .fast) }
        for _ in 0..<14 where !(row.exists && isOnScreen(row) && row.isHittable) { drag(-0.35) }
        guard row.exists && row.isHittable else { return XCTFail("no row in Latest for \(title)") }
        row.tap()
        waitShown()
    }

    private struct Seen { let type: XCUIElement.ElementType; let label: String; let frame: CGRect }

    /// Everything the front page's web view shows to the accessibility layer, read once.
    private func pageItems() -> [Seen] {
        guard let snap = try? app.snapshot() else { return [] }
        var best: [Seen] = []
        func collect(_ s: XCUIElementSnapshot, _ out: inout [Seen]) {
            out.append(Seen(type: s.elementType, label: s.label, frame: s.frame))
            for c in s.children { collect(c, &out) }
        }
        func walk(_ s: XCUIElementSnapshot) {
            if s.elementType == .webView {
                var out: [Seen] = []
                collect(s, &out)
                if out.count > best.count { best = out }
                return
            }
            for c in s.children { walk(c) }
        }
        walk(snap)
        return best
    }

    private func back() {
        let b = app.buttons["Back"].firstMatch
        guard b.waitForExistence(timeout: 8), b.isHittable else { return XCTFail("no Back to press") }
        b.tap()
        sleep(1)
    }

    /// Which article the reader is in, as the menu marks it.
    private func currentArticle() -> String {
        app.buttons["Menu"].firstMatch.tap()
        let tiles = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'tile-'"))
        _ = tiles.firstMatch.waitForExistence(timeout: 6)
        sleep(1)
        let label = tiles.allElementsBoundByIndex.first { $0.isSelected }?.label ?? ""
        app.buttons["Close"].firstMatch.tap()
        sleep(1)
        return label
    }

    // MARK: 14, The Mirror Search: typing

    /// Letters go in by the on-screen keys, slowly, with a pause longer than several of the key catcher's half-second
    /// turns before the first letter and in the middle. The page must then hold and use the words.
    func test14TypingInTheMirrorSearch() {
        launch()
        tab("Experiments").tap()
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "The Mirror Search")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        row.tap()
        let begin = app.webViews.buttons["Begin"].firstMatch
        XCTAssertTrue(begin.waitForExistence(timeout: 45), "Begin")
        sleep(1)
        begin.tap()
        let skip = app.webViews.buttons["Skip"].firstMatch
        XCTAssertTrue(skip.waitForExistence(timeout: 15), "Skip")
        skip.tap()
        let field = app.webViews.textFields.firstMatch
        guard field.waitForExistence(timeout: 15) else { shot("14-no-field"); return XCTFail("no One line field") }
        sleep(1)
        field.tap()
        let keys = app.keyboards.firstMatch
        let up = keys.waitForExistence(timeout: 5)
        XCTAssertTrue(up, "the keyboard comes up")
        sleep(3)
        XCTAssertTrue(keys.exists, "the keyboard is still up after 3 s without typing")
        shot("14-keyboard")
        let words = "blue sky"
        for (i, ch) in words.enumerated() {
            if i == 4 { sleep(3) }
            let names = ch == " " ? ["space", "Space"] : [String(ch), String(ch).uppercased()]
            guard let k = names.map({ keys.keys[$0] }).first(where: { $0.exists && $0.isHittable }) else {
                XCTFail("no key for '\(ch)'"); continue
            }
            k.tap()
            usleep(300_000)
        }
        sleep(2)
        let value = (field.value as? String) ?? ""
        say("14 keyboard \(up), field holds '\(value)', keyboard still up \(keys.exists)")
        shot("14-typed")
        XCTAssertEqual(value.lowercased(), words, "the page's field holds what the finger typed")
        let file = app.webViews.buttons["File it"].firstMatch
        XCTAssertTrue(file.exists && file.isHittable, "File it can be reached with the keyboard up")
        if file.exists { file.tap() }
        let quote = app.webViews.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", words)).firstMatch
        XCTAssertTrue(quote.waitForExistence(timeout: 6), "the page's report uses the words")
        shot("14-filed")
    }

    // MARK: 4, text size

    private func chooseSize(_ percent: Int) {
        app.buttons["Menu"].firstMatch.tap()
        let settings = app.buttons["Settings"].firstMatch
        XCTAssertTrue(settings.waitForExistence(timeout: 6), "Settings in the menu")
        settings.tap()
        let choice = app.buttons["size-\(percent)"].firstMatch
        XCTAssertTrue(choice.waitForExistence(timeout: 8), "a size of \(percent) percent")
        if choice.exists { choice.tap(); XCTAssertTrue(choice.isSelected, "\(percent) percent is marked as chosen") }
        shot("04-settings-\(percent)")
        app.buttons["Done"].firstMatch.tap()
        sleep(2)
    }

    /// The width of short one-line texts on the page, by their words: a line's width is in proportion to its font size.
    private func lineWidths() -> [String: CGFloat] {
        var out: [String: CGFloat] = [:]
        var twice = Set<String>()
        for i in pageItems() where i.type == .staticText && (4...30).contains(i.label.count) && i.frame.width > 8 && i.frame.height < 50 {
            if out[i.label] != nil { twice.insert(i.label) }
            out[i.label] = i.frame.width
        }
        for t in twice { out[t] = nil }
        return out
    }

    /// The middle of the ratios of each line's width after to before.
    private func growth(_ before: [String: CGFloat], _ after: [String: CGFloat], _ what: String) -> CGFloat {
        let r = before.compactMap { k, v in after[k].map { $0 / v } }.sorted()
        guard r.count >= 5 else { XCTFail("\(what): only \(r.count) lines to compare"); return 0 }
        let m = r[r.count / 2]
        say("4 \(what): \(r.count) lines, middle ratio \(String(format: "%.3f", Double(m))), least \(String(format: "%.3f", Double(r[0]))), most \(String(format: "%.3f", Double(r[r.count - 1])))")
        return m
    }

    /// Text size chosen in Settings from inside an essay changes the open page, holds for the next page, and goes back.
    func test04TextSizeChangesThePage() {
        launch()
        openFromLatest("Artificial Minds and the Law")
        chooseSize(100)
        let base = lineWidths()
        shot("04-page-100")
        chooseSize(135)
        let live = growth(base, lineWidths(), "open page, 100 to 135")
        shot("04-page-135")
        XCTAssertEqual(live, 1.35, accuracy: 0.05, "the open page's text grows by the size chosen")
        back()
        openFromLatest("Artificial Minds and the Law")
        let again = growth(base, lineWidths(), "page opened again at 135")
        XCTAssertEqual(again, 1.35, accuracy: 0.05, "the size holds for a page opened later")
        chooseSize(110)
        let less = growth(base, lineWidths(), "open page, 135 to 110")
        XCTAssertEqual(less, 1.10, accuracy: 0.04, "a smaller size makes the text smaller")
        chooseSize(100)
    }

    /// The same Settings on an iPhone whose own text size is set to the largest standard one (XXXL). A reader who came
    /// for text size must still have a choice there.
    func test04TextSizeHasChoicesAtALargeSystemSize() {
        launch(["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryXXXL"])
        app.buttons["Menu"].firstMatch.tap()
        let settings = app.buttons["Settings"].firstMatch
        XCTAssertTrue(settings.waitForExistence(timeout: 6))
        settings.tap()
        XCTAssertTrue(app.staticTexts["Text size"].firstMatch.waitForExistence(timeout: 8))
        sleep(1)
        let sizes = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'size-'")).allElementsBoundByIndex.map(\.label)
        say("4 at XXXL the sizes offered are \(sizes)")
        shot("04-settings-xxxl")
        // Run 50955483632 offered "Standard 100%" and "Medium 103%": two names, one size to the eye. The smallest step
        // the same screen offers at the usual text size is 10 percent, so that is what counts as a choice here.
        let most = sizes.compactMap { Int($0.filter(\.isNumber)) }.max() ?? 0
        XCTAssertGreaterThanOrEqual(most, 110, "Settings offers a size a reader can tell from the first: \(sizes)")
    }

    // MARK: 6, Continue reading

    private var strip: XCUIElement { app.buttons["continue-reading"].firstMatch }

    func test06ContinueReadingFollowsTheReader() {
        launch()
        openFromLatest("Artificial Minds and the Law")
        for _ in 0..<5 { drag(-0.5); usleep(300_000) }
        sleep(2)
        let safe = readable.insetBy(dx: 0, dy: readable.height * 0.2)
        let line = pageItems().first { $0.type == .staticText && $0.label.count >= 25 && safe.contains(CGPoint(x: $0.frame.midX, y: $0.frame.midY)) }?.label ?? ""
        shot("06-law-left")
        back()
        tab("Home").tap()
        XCTAssertTrue(strip.waitForExistence(timeout: 8), "Home offers Continue reading")
        say("6 after Law: '\(strip.exists ? strip.label : "none")'")
        XCTAssertTrue(strip.exists && strip.label.contains("Artificial Minds and the Law"), "Home names the essay just left")

        openFromLatest("A Likely Story")
        for _ in 0..<4 { drag(-0.5); usleep(300_000) }
        sleep(2)
        back()
        tab("Home").tap()
        sleep(1)
        say("6 after A Likely Story: '\(strip.exists ? strip.label : "none")'")
        shot("06-home-second")
        XCTAssertTrue(strip.exists && strip.label.contains("A Likely Story"), "Home moves on to the second essay")

        // Law again, through Latest and with no scroll at all: opening is reading.
        openFromLatest("Artificial Minds and the Law")
        sleep(2)
        let seen = line.isEmpty ? nil : pageItems().first { $0.label == line }
        say("6 the line left at '\(line.prefix(40))' is at \(seen.map { "\($0.frame)" } ?? "nowhere"), readable \(readable)")
        XCTAssertTrue(seen.map { readable.contains(CGPoint(x: $0.frame.midX, y: $0.frame.midY)) } ?? false, "the essay opens where it was left")
        back()
        tab("Home").tap()
        sleep(1)
        say("6 after opening Law with no scroll: '\(strip.exists ? strip.label : "none")'")
        XCTAssertTrue(strip.exists && strip.label.contains("Artificial Minds and the Law"), "opening an essay is enough")
        if strip.exists && strip.isHittable {
            strip.tap()
            waitShown()
            XCTAssertTrue(currentArticle().contains("Artificial Minds and the Law"), "Continue reading opens the essay it names")
        }
    }

    // MARK: 10, search

    /// Types a word, taps the first result, checks the word is on the screen, and comes back to the same results.
    private func search(_ word: String, opensExperiment: Bool) {
        launch()
        app.buttons["Search"].firstMatch.tap()
        let field = app.textFields["search-field"].firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        let map = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Can Artificial Minds Feel")).firstMatch
        XCTAssertTrue(map.waitForExistence(timeout: 8), "the empty search lists the pieces")
        shot("10-empty")
        field.tap()
        field.typeText(word)
        let rows = app.buttons.matching(identifier: "search-row")
        XCTAssertTrue(rows.firstMatch.waitForExistence(timeout: 30), "a result shows")
        sleep(1)
        let count = rows.count
        let first = rows.firstMatch.exists ? rows.firstMatch.label : ""
        say("10 \(word): \(count) rows, first '\(first.prefix(120))'")
        shot("10-results-\(word)")
        XCTAssertGreaterThanOrEqual(count, 1)
        guard count > 0 else { return }
        rows.firstMatch.tap()
        let close = app.buttons["Close"].firstMatch
        if opensExperiment { XCTAssertTrue(close.waitForExistence(timeout: 20), "the experiment opens") } else { waitShown() }
        sleep(5)
        let hit = pageItems().filter { $0.type == .staticText && $0.label.localizedCaseInsensitiveContains(word) }
        say("10 the word is on the page \(hit.count) times, on the screen \(hit.filter { $0.frame.intersects(readable) }.count) times")
        shot("10-opened-\(word)")
        XCTAssertTrue(hit.contains { $0.frame.intersects(readable) }, "the word is on the screen, not somewhere down the page")
        if opensExperiment { close.tap(); sleep(1) } else { back() }
        XCTAssertTrue(field.waitForExistence(timeout: 8), "coming out returns to the search")
        XCTAssertEqual(field.value as? String, word, "with its words")
        XCTAssertTrue(rows.firstMatch.waitForExistence(timeout: 8), "and its results")
    }

    func test10SearchOpensAnEssay() { search("watermark", opensExperiment: false) }
    func test10SearchOpensAnExperiment() { search("thermostat", opensExperiment: true) }

    // MARK: 13, the Still Point introduction

    func test13StillPointIntroduction() {
        launch()
        tab("Gallery").tap()
        let words = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Zen teachers describe")).firstMatch
        XCTAssertTrue(app.buttons["gallery-today"].firstMatch.waitForExistence(timeout: 15))
        shot("13-gallery-first-sight")
        say("13 the introduction's words are there before any tap: \(words.exists)")
        let open = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "About Still Point")).firstMatch
        guard open.waitForExistence(timeout: 8) else { return XCTFail("nothing leads to the introduction") }
        open.tap()
        XCTAssertTrue(words.waitForExistence(timeout: 6), "a tap shows the introduction's words")
        for _ in 0..<4 where !isOnScreen(words) { drag(-0.25) }
        shot("13-introduction")
        XCTAssertTrue(isOnScreen(words), "the words can be read")
    }

    // MARK: 16, a Canon book as a page

    func test16CanonBookIsAPageWithBack() {
        launch()
        openFromLatest("The AI-Future Canon")
        let card = app.webViews.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", "Open details for Exhalation")).firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 10), "the first book")
        for _ in 0..<20 where !isOnScreen(card) { drag(-0.4) }
        guard isOnScreen(card) else { return XCTFail("the first book does not come on screen") }
        sleep(1)
        let y = card.frame.midY
        shot("16-shelf")
        card.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        let buy = app.webViews.links.matching(NSPredicate(format: "label CONTAINS %@", "Find on Amazon")).firstMatch
        XCTAssertTrue(buy.waitForExistence(timeout: 8), "the book's page opens")
        sleep(1)
        shot("16-book")
        XCTAssertFalse(app.webViews.buttons["Close"].firstMatch.exists, "no pop-up Close: this is a page")
        XCTAssertFalse(card.exists && card.isHittable, "the shelf is not behind the book")
        drag(-0.4)
        shot("16-book-scrolled")
        XCTAssertTrue(app.buttons["Back"].firstMatch.isHittable, "Back stays while the book scrolls")
        back()
        XCTAssertTrue(buy.waitForNonExistence(timeout: 8), "Back leaves the book")
        sleep(1)
        shot("16-shelf-again")
        say("16 the card stood at \(Int(y)), now at \(card.exists ? Int(card.frame.midY) : -1)")
        XCTAssertTrue(card.exists && abs(card.frame.midY - y) <= 12, "the shelf is where it was left")
        // A second book after the first, by the same finger.
        card.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertTrue(buy.waitForExistence(timeout: 8), "the book opens a second time")
        back()
        XCTAssertTrue(buy.waitForNonExistence(timeout: 8))
        back()
        XCTAssertTrue(tab("Latest").waitForExistence(timeout: 8) && tab("Latest").isHittable, "one more Back leaves the Canon")
    }

    // MARK: 18, the appendix; 19, further reading; 3, share at the end

    private func toTheEnd(_ mark: XCUIElement) {
        for _ in 0..<70 where !(mark.exists && isOnScreen(mark)) {
            if mark.exists, mark.frame.height > 1, abs(mark.frame.midY - window.midY) < window.height * 2.5 {
                drag(mark.frame.midY > window.midY ? -0.4 : 0.4)
            } else { fling() }
        }
    }

    /// Contents, then a chapter: the way to the far end of a long page.
    private func jump(to chapter: String) {
        app.buttons["Contents"].firstMatch.tap()
        let list = app.scrollViews["contents-list"].firstMatch
        XCTAssertTrue(list.waitForExistence(timeout: 6))
        let row = list.buttons.matching(NSPredicate(format: "label CONTAINS %@", chapter)).firstMatch
        for _ in 0..<5 where !(row.exists && row.isHittable) { list.swipeUp(velocity: .slow) }
        row.tap()
        XCTAssertTrue(list.waitForNonExistence(timeout: 6))
        sleep(2)
    }

    /// Reads on from the last chapter to the appendix. The button must name its sections, hide their text (`inside`)
    /// until it is tapped, and show it then.
    private func appendix(_ title: String, last: String, names: [String], inside: [String], tag: String) {
        launch()
        openFromLatest(title)
        jump(to: last)
        func button() -> Seen? {
            pageItems().filter { i in i.label.contains(names[0]) && i.frame.height > 10 && readable.contains(CGPoint(x: i.frame.midX, y: i.frame.midY)) }
                .max { $0.frame.minY < $1.frame.minY }
        }
        var found = button()
        for _ in 0..<40 where found == nil { drag(-0.4); found = button() }
        guard found != nil else { shot("18-\(tag)-no-button"); return XCTFail("\(title): no appendix button") }
        // Up to the upper half, so what follows the button shows as well.
        for _ in 0..<4 where (button()?.frame.midY ?? 0) > window.midY { drag(-0.2) }
        guard let b = button() else { return XCTFail("\(title): the button went off the screen") }
        shot("18-\(tag)-closed")
        // Any type: the button's section names are not plain texts to the accessibility layer (run 50962575816).
        let near = pageItems().filter { !$0.label.isEmpty && $0.frame.height < 200 && $0.frame.intersects(readable) }.map(\.label)
        say("18 \(title): the button '\(b.label)' at \(b.frame); on the screen: \(near.map { String($0.prefix(50)) })")
        XCTAssertTrue(near.contains { $0.localizedCaseInsensitiveContains("Appendix") }, "the word Appendix stands with the button")
        for n in names { XCTAssertTrue(near.contains { $0.contains(n) }, "the button names \(n)") }
        func shown(_ words: String) -> XCUIElement {
            app.webViews.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", words)).firstMatch
        }
        for words in inside {
            XCTAssertFalse(shown(words).exists, "\(title): '\(words)' belongs to the appendix and must be hidden while it is closed")
        }
        let w = window
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: b.frame.midX - w.minX, dy: b.frame.midY - w.minY)).tap()
        sleep(1)
        shot("18-\(tag)-open")
        for words in inside { XCTAssertTrue(shown(words).waitForExistence(timeout: 6), "\(title): a tap shows '\(words)'") }
    }

    func test18AppendixOpensALikelyStory() {
        appendix("A Likely Story", last: "In summary", names: ["Most-visited tools", "Sources", "Timeline"],
                 inside: ["No one source counts how much writing"], tag: "likely")
    }

    /// Run 50955483632, by accident: the Law essay's 123 sources stood open under a closed appendix button that names
    /// "B. Sources". The owner's words: "Keep the appendix collapsed".
    func test18AppendixOpensTheLaw() {
        appendix("Artificial Minds and the Law", last: "Conclusion", names: ["Key bills and laws", "Sources"],
                 inside: ["Became law in five states", "Laws, bills and official records"], tag: "law")
    }

    /// Measured, not judged, because the owner has not said what he wants here: an essay read to its end while an older
    /// one is unfinished. What does Home then offer?
    func test06AfterAnEssayIsFinished() {
        launch()
        openFromLatest("A Likely Story")
        for _ in 0..<3 { drag(-0.5) }
        sleep(2)
        back()
        openFromLatest("Who Killed Aldous Finch")
        jump(to: "The story was a transformer")
        let end = app.webViews.staticTexts["Read next"].firstMatch
        toTheEnd(end)
        XCTAssertTrue(isOnScreen(end))
        for _ in 0..<3 { fling() }
        sleep(3)
        back()
        tab("Home").tap()
        sleep(2)
        shot("06-after-finishing")
        say("6 Finch read to its end after a part of A Likely Story: '\(strip.exists ? strip.label : "no strip")'")
    }

    func test19FurtherReadingAtTheEnd() {
        launch()
        openFromLatest("A Likely Story")
        jump(to: "In summary")
        let end = app.webViews.staticTexts["Read next"].firstMatch
        toTheEnd(end)
        XCTAssertTrue(isOnScreen(end), "Read next at the end")
        for _ in 0..<3 where end.exists && end.frame.minY > window.midY { drag(-0.3) }
        sleep(1)
        shot("19-end")
        let top = end.exists ? end.frame.minY : 0
        let titles = ["Artificial Minds and the Law", "Same Camera"]
        let links = pageItems().filter { i in i.type == .link && i.frame.minY >= top && i.frame.height >= 40 && titles.contains { i.label.contains($0) } }
        say("19 links after Read next: \(links.map { "\($0.label) \($0.frame)" })")
        XCTAssertGreaterThanOrEqual(links.count, 1, "links to other essays")
        // 3: the site's ways to share, at the same place.
        let copy = app.webViews.buttons["Copy link"].firstMatch
        XCTAssertTrue(copy.exists, "Copy link at the end")
        guard let first = links.first(where: { readable.contains(CGPoint(x: $0.frame.midX, y: $0.frame.midY)) }) else {
            return XCTFail("no further reading on the screen")
        }
        let w = window
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: first.frame.midX - w.minX, dy: first.frame.midY - w.minY)).tap()
        sleep(4)
        waitShown()
        let now = currentArticle()
        say("19 tapped '\(first.label)', the reader is in '\(now)'")
        shot("19-opened")
        XCTAssertTrue(titles.contains { first.label.contains($0) && now.contains($0) }, "the essay named opens")
        back()
        XCTAssertTrue(currentArticle().contains("A Likely Story"), "Back returns to the first essay")
    }

    // MARK: 1, the bar; 8 and 17, Contents

    func test01BarStaysWhileReading() {
        launch()
        openFromLatest("Folding a Protein")
        let b = app.buttons["Back"].firstMatch
        let start = b.frame
        var moved: [String] = []
        for (i, d) in [CGFloat(-0.5), 0.05, -0.05, -0.4, 0.2, -0.03, 0.03, -0.5].enumerated() {
            drag(d, hold: 0)
            if !(b.exists && b.isHittable && b.frame == start) { moved.append("drag \(i) by \(d)") }
        }
        fling(); fling()
        if !(b.exists && b.isHittable && b.frame == start) { moved.append("two flings") }
        shot("01-after-drags")
        say("1 the bar moved or went: \(moved)")
        XCTAssertTrue(moved.isEmpty, "the bar stands still: \(moved)")
    }

    func test08ContentsGoesToTheChapterAnd17OnlyWhereThereAreChapters() {
        launch()
        openFromLatest("Artificial Minds and the Law")
        let contents = app.buttons["Contents"].firstMatch
        XCTAssertTrue(contents.waitForExistence(timeout: 8) && contents.isHittable, "an essay with chapters has Contents")
        contents.tap()
        let list = app.scrollViews["contents-list"].firstMatch
        XCTAssertTrue(list.waitForExistence(timeout: 6))
        sleep(1)
        shot("08-contents")
        let chapter = "Outside the United States"
        let row = list.buttons.matching(NSPredicate(format: "label CONTAINS %@", chapter)).firstMatch
        guard row.waitForExistence(timeout: 5) else { return XCTFail("no row for \(chapter)") }
        row.tap()
        XCTAssertTrue(list.waitForNonExistence(timeout: 6), "the sheet closes")
        sleep(2)
        let at = pageItems().filter { $0.type == .staticText && $0.label == chapter && $0.frame.intersects(readable) }
        say("8 '\(chapter)' lands at \(at.map(\.frame)); bar ends at \(contents.frame.maxY)")
        shot("08-landed")
        XCTAssertTrue(at.contains { $0.frame.minY >= contents.frame.maxY - 2 && $0.frame.midY < window.midY }, "the chapter's heading is under the bar")
        contents.tap()
        XCTAssertTrue(row.waitForExistence(timeout: 6) && row.isSelected, "Contents marks the chapter being read")
        app.buttons["Close"].firstMatch.tap()
        sleep(1)
        app.buttons["Menu"].firstMatch.tap()
        let about = app.buttons["About Artificial Minds"].firstMatch
        XCTAssertTrue(about.waitForExistence(timeout: 6))
        for _ in 0..<10 where !about.isHittable { drag(-0.4) }
        about.tap()
        sleep(5)
        shot("02-about")
        XCTAssertFalse(contents.exists && contents.isHittable, "About has no Contents")
    }

    // MARK: 12, the viewer under a swiping finger

    func test12ViewerTitleAndButtonsStayPut() {
        launch()
        tab("Gallery").tap()
        let today = app.buttons["gallery-today"].firstMatch
        XCTAssertTrue(today.waitForExistence(timeout: 15))
        today.tap()
        let title = app.descendants(matching: .any)["viewer-title"].firstMatch
        let more = app.buttons["More"].firstMatch
        XCTAssertTrue(title.waitForExistence(timeout: 10) && more.waitForExistence(timeout: 5))
        let place = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Picture '"))
        // Today can be the last picture: swipe toward the side that has more of them.
        let numbers = place.allElementsBoundByIndex.compactMap { Int($0.label.dropFirst("Picture ".count)) }
        let left = (numbers.min() ?? 1) < 50
        let startMore = more.frame
        var seen: [String] = []
        for _ in 0..<12 {
            sleep(1)
            seen.append("\(title.label) centre \(title.frame.midX) more \(more.frame.minX) note \(app.descendants(matching: .any)["viewer-about"].firstMatch.exists)")
            XCTAssertEqual(title.frame.midX, window.midX, accuracy: 1, "the title is centred: \(title.label)")
            XCTAssertEqual(more.frame, startMore, "More stays in its place: \(title.label)")
            if left { app.swipeLeft() } else { app.swipeRight() }
        }
        say("12 " + seen.joined(separator: " | "))
        shot("12-viewer")
        XCTAssertGreaterThan(Set(seen.map { $0.components(separatedBy: " centre ")[0] }).count, 6, "the swipes moved through pictures")
    }

    // MARK: 5, 9, 11, 15, 20: pictures for the eye

    /// Nothing here can fail for taste: it keeps the screens the owner complained of, for a person to look at.
    func test99ScreensForTheEye() {
        launch()
        sleep(3)
        shot("15-home")
        let logo = app.descendants(matching: .any)["bar-title"].firstMatch
        say("15 title \(logo.exists ? "\(logo.frame)" : "none"), Search \(app.buttons["Search"].firstMatch.frame), Menu \(app.buttons["Menu"].firstMatch.frame)")
        let band = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Can Artificial Minds Feel")).firstMatch
        if band.waitForExistence(timeout: 5) { band.tap(); sleep(2); shot("09-card-open") }
        for _ in 0..<2 { drag(-0.3) }
        shot("07-companion")
        tab("Latest").tap()
        sleep(3)
        for i in 1...4 { shot("20-latest-\(i)"); drag(-0.55) }
        tab("Gallery").tap()
        sleep(3)
        shot("11-gallery")
        for _ in 0..<2 { drag(-0.5) }
        sleep(2)
        shot("11-grid")
    }
}
