import XCTest

/// The owner's findings on build 9 that need no decision of his (branch fix/build9-first-four):
/// item 14, The Mirror Search's "One line" field takes typing; item 12, the viewer's title on the centre line and its
/// buttons in fixed places; item 11, no model's name on the gallery's screen; item 7, "Companion article" on Home.
/// Every test launches with -uiTestingOffline: what opens comes from the app's own bundle, and nothing is asked of the site.
final class Build9FixTests: XCTestCase {
    var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = true
        app = XCUIApplication()
        app.launchArguments += ["-uiTesting", "-uiTestingOffline", "-latestLastVisit", "", "-introDismissed", "YES"]
    }

    override func tearDown() {
        XCUIDevice.shared.orientation = .portrait
        super.tearDown()
    }

    private var device: String {
        if let d = ProcessInfo.processInfo.environment["AM_DEVICE"], !d.isEmpty { return d }
        return UIDevice.current.userInterfaceIdiom == .pad ? "ipad" : "iphone"
    }

    private func shot(_ name: String) {
        let a = XCTAttachment(screenshot: app.screenshot())
        a.name = "\(device)-B9-\(name)"
        a.lifetime = .keepAlways
        add(a)
    }

    private func note(_ name: String, _ text: String) {
        let t = XCTAttachment(string: text)
        t.name = "\(device)-B9-\(name)"
        t.lifetime = .keepAlways
        add(t)
        print("B9 \(name): \(text.split(separator: "\n").joined(separator: " | "))")
    }

    private func tab(_ name: String) -> XCUIElement {
        let inBar = app.tabBars.buttons[name]
        return inBar.exists ? inBar.firstMatch : app.buttons[name].firstMatch
    }

    private func any(_ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

    private func launch() {
        app.launch()
        XCTAssertTrue(tab("Home").waitForExistence(timeout: 30))
    }

    // MARK: Item 14, The Mirror Search's "One line"

    private func experimentTrace() -> String {
        let t = app.staticTexts["experiment-trace"].firstMatch
        return t.exists ? t.label : "no trace"
    }

    private func traceLines(_ word: String) -> [String] {
        experimentTrace().split(separator: "\n").map(String.init).filter { $0.contains(word) }
    }

    /// A key of the software keyboard by its letter, small or capital (the field starts a sentence with a capital).
    private func key(_ letter: Character) -> XCUIElement? {
        let kb = app.keyboards.firstMatch
        for l in [String(letter).lowercased(), String(letter).uppercased()] {
            let k = kb.keys[l]
            if k.exists && k.isHittable { return k }
        }
        return nil
    }

    /// The owner on build 9: "I cannot type anything in One Line." The report panel is reached with the page's own Skip,
    /// the field is tapped, and "test" is typed by tapping the software keyboard's keys, one every 0.4 s, so the typing
    /// spans several of the key catcher's half-second turns. The field's value is read through the web view.
    /// Then File it: the field goes, and the keyboard goes with it.
    func testMirrorSearchOneLineTakesTyping() throws { try mirror(checkEscape: false) }
    func testEscapeAfterFiling() throws { try mirror(checkEscape: true) }

    private func mirror(checkEscape: Bool) throws {
        launch()
        tab("Experiments").tap()
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "The Mirror Search")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10), "the Mirror Search row")
        row.tap()
        let shown = app.staticTexts.matching(NSPredicate(format: "identifier == 'experiment-trace' AND label CONTAINS 'cover lifted'")).firstMatch
        XCTAssertTrue(shown.waitForExistence(timeout: 30), "the experiment is shown")
        sleep(1)
        // Any of the app's web views: a parked spare one may come first in the tree, and holds no page.
        let web = app.webViews
        let begin = web.buttons["Begin"].firstMatch
        XCTAssertTrue(begin.waitForExistence(timeout: 10), "Begin")
        begin.tap()
        let skip = web.buttons["Skip"].firstMatch
        XCTAssertTrue(skip.waitForExistence(timeout: 10), "the page's Skip")
        skip.tap()
        let field = web.textFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 10), "the One line field")
        sleep(1)
        shot("14-1-report-panel")
        field.tap()
        sleep(1)
        let kb = app.keyboards.firstMatch
        let kbUp = kb.waitForExistence(timeout: 3)
        shot("14-2-after-tap")
        var typed = ""
        var missing: [Character] = []
        if kbUp {
            for ch in "test" {
                if let k = key(ch) { k.tap(); typed.append(ch) } else { missing.append(ch) }
                usleep(400_000)
            }
        } else {
            // No software keyboard: a hardware keyboard may be attached to this simulator. Typed through XCUITest then,
            // so the note still tells whether the field took the letters.
            typed = "(typeText, no software keyboard)"
            field.typeText("test")
        }
        sleep(2)
        shot("14-3-after-typing")
        let value = (field.value as? String) ?? ""
        let kbAfter = app.keyboards.firstMatch.exists
        note("14-typing", "software keyboard up after the tap: \(kbUp)\nkeys tapped: \(typed), not found: \(String(missing))\n"
             + "field value: \(value)\nkeyboard still up 2 s after typing: \(kbAfter)\ntrace:\n"
             + traceLines("key").joined(separator: "\n"))
        XCTAssertTrue(kbUp, "the software keyboard comes up for the field")
        XCTAssertEqual(value.lowercased(), "test", "the field holds what was typed")
        XCTAssertTrue(kbAfter, "the keyboard stays while the field has the focus")
        // File it: the page takes the field away, and the keyboard goes.
        let file = web.buttons["File it"].firstMatch
        if file.exists && file.isHittable {
            file.tap()
            let gone = app.keyboards.firstMatch.waitForNonExistence(timeout: 4)
            sleep(1)
            shot("14-4-after-file-it")
            note("14-file-it", "keyboard gone after File it: \(gone)\n" + traceLines("keyboard").joined(separator: "\n"))
            XCTAssertTrue(gone, "the keyboard goes when the field loses the focus")
            // A dismissed keyboard alone does not prove the report was filed. Check the rendered quote.
            let quote = web.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", "“test”")).firstMatch
            XCTAssertTrue(quote.waitForExistence(timeout: 5), "the first report contains what the reader typed")
            guard checkEscape else { return }
            hardwareKey(XCUIKeyboardKey.escape)
            let closed = shown.waitForNonExistence(timeout: 6)
            if !closed {
                let trace = traceLines("key").joined(separator: " | ")
                note("14-escape-experiment", trace)
                shot("14-5-still-open")
                // The isolated Duo uses the same virtual keyboard as the viewer. A missing close must fail.
                if device != "duo" { try requireEscapeDelivery(trace) }
            }
            XCTAssertTrue(closed)
            XCTAssertTrue(tab("Experiments").isHittable)
            shot("14-5-escape")
        } else {
            XCTFail("File it is not there to press")
        }
    }

    // ShellTests B-07 documents missing Escape delivery on simulator. Never count missing input as a pass.
    private func requireEscapeDelivery(_ trace: String) throws {
        #if targetEnvironment(simulator)
        if !trace.isEmpty && !trace.contains("code 41") && !trace.lowercased().contains("escape") {
            throw XCTSkip("No Escape event recorded. Verify with a hardware keyboard.")
        }
        #endif
    }

    func testViewerHardwareKeysWithoutEditing() throws { try viewerKeys(checkEscape: false) }
    func testEscapeAfterArrows() throws { try viewerKeys(checkEscape: true) }

    private func hardwareKey(_ key: XCUIKeyboardKey) {
        #if targetEnvironment(simulator)
        if device == "duo", ProcessInfo.processInfo.environment["SIMULATOR_DEVICE_NAME"]?.hasPrefix("am-ci-") == true {
            guard let keyboard = NSClassFromString("AMTestKeyboard") as? NSObject.Type else {
                XCTFail("Simulator keyboard unavailable")
                return
            }
            let usage = key == .rightArrow ? 79 : key == .leftArrow ? 80 : 41
            _ = keyboard.perform(NSSelectorFromString("press:"), with: NSNumber(value: usage))
            return
        }
        #endif
        app.typeKey(key, modifierFlags: [])
    }

    private func viewerKeys(checkEscape: Bool) throws {
        app.launchArguments.append("-uiTestingTrace")
        launch()
        tab("Gallery").tap()
        let today = any("gallery-today")
        guard today.waitForExistence(timeout: 10) else { return XCTFail("No picture") }
        today.tap()
        let title = any("viewer-title")
        guard title.waitForExistence(timeout: 10) else { return XCTFail("No title") }
        sleep(1)
        // Today can be the last picture in the collection.
        let arrows = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Picture '"))
        let forward = arrows.count > 1 || arrows.firstMatch.label == "Picture 2"
        let first = title.label
        XCTAssertFalse(first.isEmpty)
        shot("14-keys-start")
        hardwareKey(forward ? XCUIKeyboardKey.rightArrow : XCUIKeyboardKey.leftArrow)
        sleep(2)
        XCTAssertTrue(title.exists)
        XCTAssertNotEqual(title.label, first)
        shot("14-keys-next")
        hardwareKey(forward ? XCUIKeyboardKey.leftArrow : XCUIKeyboardKey.rightArrow)
        sleep(2)
        XCTAssertEqual(title.label, first)
        guard checkEscape else { return }
        hardwareKey(XCUIKeyboardKey.escape)
        let closed = any("viewer-close").waitForNonExistence(timeout: 6)
        if !closed {
            let keys = any("app-trace-keys")
            note("14-escape-viewer", keys.exists ? keys.label : "no key trace")
            if device != "duo", keys.exists { try requireEscapeDelivery(keys.label) }
        }
        XCTAssertTrue(closed)
        XCTAssertTrue(today.isHittable)
        shot("14-keys-return")
    }

    // MARK: Item 12, the viewer's title and buttons

    private struct ViewerFrames {
        var title: CGRect
        var more: CGRect
        var close: CGRect
        var about: CGRect?
        var arrows: [CGRect]
    }

    private func frames() -> ViewerFrames? {
        var title = any("viewer-title")
        if !title.waitForExistence(timeout: 2) {
            // A build before this branch names no title: the lowest text in curly quotes on the screen is the title.
            let quoted = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "\u{201C}"))
            var lowest: XCUIElement?
            for k in 0..<min(quoted.count, 6) {
                let e = quoted.element(boundBy: k)
                if e.frame.height > 0, e.frame.minY > (lowest?.frame.minY ?? -1) { lowest = e }
            }
            guard let lowest else { return nil }
            title = lowest
        }
        let more = app.buttons["More"].firstMatch
        let close = any("viewer-close")
        guard more.exists, close.exists else { return nil }
        let about = any("viewer-about")
        let arrows = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Picture '"))
        var a: [CGRect] = []
        for k in 0..<min(arrows.count, 4) { a.append(arrows.element(boundBy: k).frame) }
        return ViewerFrames(title: title.frame, more: more.frame, close: close.frame, about: about.exists ? about.frame : nil, arrows: a)
    }

    private func nextArrow() -> XCUIElement? {
        let arrows = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Picture '"))
        var best: (Int, XCUIElement)?
        for k in 0..<min(arrows.count, 4) {
            let e = arrows.element(boundBy: k)
            if let n = Int(e.label.dropFirst("Picture ".count)), n > (best?.0 ?? -1) { best = (n, e) }
        }
        return best?.1
    }

    /// One picture with a note and one without, from the current picture on: their frames.
    private func withAndWithoutNote(_ tag: String) -> (ViewerFrames, ViewerFrames)? {
        var with: ViewerFrames?
        var without: ViewerFrames?
        for step in 0..<40 {
            sleep(1)
            if let f = frames() {
                if f.about != nil, with == nil { with = f; shot("12-\(tag)-with-note") }
                if f.about == nil, without == nil { without = f; shot("12-\(tag)-no-note") }
            }
            if let with, let without { return (with, without) }
            guard let next = nextArrow() else { note("12-\(tag)-walk", "no next arrow after \(step) steps"); return nil }
            next.tap()
        }
        return nil
    }

    private func checkViewer(_ tag: String, centredOnScreen: Bool) {
        guard let pair = withAndWithoutNote(tag) else { return XCTFail("\(tag): no pair of pictures, with and without a note") }
        let (a, b) = pair
        let window = app.windows.firstMatch.frame
        note("12-\(tag)-frames", "window \(window)\nwith a note: title \(a.title) more \(a.more) about \(a.about.map { "\($0)" } ?? "-") close \(a.close) arrows \(a.arrows)\n"
             + "no note: title \(b.title) more \(b.more) close \(b.close) arrows \(b.arrows)")
        if centredOnScreen {
            // The folded Duo reserves one side of the window for the system.
            // Its picture is centred in the remaining area.
            var centre = window.midX
            if device == "duo" {
                let images = app.images.matching(NSPredicate(format: "identifier BEGINSWITH 'viewer-picture-'"))
                let visible = images.allElementsBoundByIndex.filter { window.contains(CGPoint(x: $0.frame.midX, y: $0.frame.midY)) }
                guard let picture = visible.first else { return XCTFail("No visible picture for alignment") }
                centre = picture.frame.midX
            }
            XCTAssertEqual(a.title.midX, centre, accuracy: 1, "\(tag): the title on the usable centre line, picture with a note")
            XCTAssertEqual(b.title.midX, centre, accuracy: 1, "\(tag): the title on the usable centre line, picture with no note")
        } else {
            XCTAssertEqual(a.title.midX, b.title.midX, accuracy: 1, "\(tag): the title on one centre line for both pictures")
        }
        XCTAssertEqual(a.more, b.more, "\(tag): More in one place on both pictures")
        XCTAssertEqual(a.close, b.close, "\(tag): Close in one place on both pictures")
        if let about = a.about {
            XCTAssertEqual(about.maxX + 8, a.more.minX, accuracy: 1, "\(tag): About this picture just left of More")
        }
        // The arrow to the next picture is the rightmost "Picture N" on both.
        if let ra = a.arrows.max(by: { $0.midX < $1.midX }), let rb = b.arrows.max(by: { $0.midX < $1.midX }) {
            XCTAssertEqual(ra, rb, "\(tag): the next arrow in one place on both pictures")
        }
    }

    /// The owner on build 9: "the label is not centered. Icons are floating around." Upright, then on its side.
    func testViewerTitleCentredAndButtonsFixed() {
        launch()
        tab("Gallery").tap()
        let today = app.buttons["gallery-today"].firstMatch
        XCTAssertTrue(today.waitForExistence(timeout: 10), "Today's picture")
        today.tap()
        XCTAssertTrue(any("viewer-close").waitForExistence(timeout: 10), "the viewer")
        checkViewer("portrait", centredOnScreen: true)
        XCUIDevice.shared.orientation = .landscapeLeft
        sleep(3)
        let w = app.windows.firstMatch.frame
        // A phone on its side has the controls in a column beside the picture: the title is centred in that column.
        let phoneSideways = w.width > w.height && w.height < 600
        checkViewer("landscape", centredOnScreen: !phoneSideways)
        XCUIDevice.shared.orientation = .portrait
        sleep(2)
    }

    // MARK: Item 11, the gallery's screen without the model's names

    /// The model's name is drawn on the viewer alone. It is hidden from VoiceOver everywhere (the picture's title is
    /// the label), so the proof is the screenshot pair; the test checks the labels and keeps the screenshots.
    func testGalleryShowsNoModelNames() {
        launch()
        tab("Gallery").tap()
        let today = app.buttons["gallery-today"].firstMatch
        XCTAssertTrue(today.waitForExistence(timeout: 10))
        sleep(3)
        shot("11-1-gallery-today")
        XCTAssertTrue(today.label.hasPrefix("Today"), "Today's picture is named by its title (\(today.label))")
        app.swipeUp(velocity: .slow)
        sleep(3)
        shot("11-2-gallery-grid")
        // Back to the top, then Today's picture opens the viewer, which keeps the name on the picture.
        app.swipeDown(velocity: .fast); app.swipeDown(velocity: .fast); sleep(1)
        today.tap()
        XCTAssertTrue(any("viewer-close").waitForExistence(timeout: 10))
        sleep(3)
        shot("11-3-viewer-keeps-the-name")
    }

    // MARK: Item 7, "Companion article"

    func testHomeCompanionArticle() {
        launch()
        sleep(2)
        let band = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Can Artificial Minds Feel")).firstMatch
        XCTAssertTrue(band.waitForExistence(timeout: 10))
        band.tap()
        sleep(2)
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Companion article: ")).firstMatch
        for _ in 0..<4 where !(card.exists && card.isHittable) { app.swipeUp(velocity: .slow); sleep(1) }
        shot("07-companion-article")
        XCTAssertTrue(card.exists, "the open card's second piece is headed Companion article")
        let old = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Also in this project")).firstMatch
        XCTAssertFalse(old.exists, "the old heading is gone")
    }

    private func latest(_ title: String, open: Bool = true) {
        tab("Latest").tap()
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", title)).firstMatch
        _ = row.waitForExistence(timeout: 5)
        for _ in 0..<12 where !row.exists || !row.isHittable { app.swipeUp(velocity: .slow) }
        guard row.exists && row.isHittable else { return XCTFail("Missing row: " + title) }
        sleep(1)
        shot("20-" + title)
        if !open { return }
        row.tap()
        let ready = app.staticTexts.matching(NSPredicate(format: "identifier == 'reader-trace' AND label CONTAINS 'cover lifted'")).firstMatch
        XCTAssertTrue(ready.waitForExistence(timeout: 30))
        sleep(1)
    }

    func testLatestArtworkForVisualComparison() {
        launch()
        latest("Same Camera", open: false)
        // Compare the entire camera and both lenses with the bundled source.
        XCUIDevice.shared.orientation = .landscapeLeft
        sleep(2)
        shot("20-landscape")
    }

    func testTwoHundredPercentAndSavedPreset() {
        app.launchArguments += ["-textStep", "2.0"]
        launch()
        app.buttons["Menu"].firstMatch.tap()
        app.buttons["Settings"].firstMatch.tap()
        let size = app.steppers["reading-scale"].firstMatch
        XCTAssertTrue(size.waitForExistence(timeout: 5))
        XCTAssertEqual(size.value as? String, "200%")
        app.buttons["size-135"].firstMatch.tap()
        XCTAssertTrue(app.buttons["size-135"].firstMatch.isSelected)
        app.buttons["size-120"].firstMatch.tap()
        XCTAssertTrue(app.buttons["size-120"].firstMatch.isSelected)
        shot("04-smaller-preset")
        app.buttons["Done"].firstMatch.tap()
        latest("Artificial Minds and the Law")
        shot("04-smaller-page")
        app.buttons["Menu"].firstMatch.tap()
        app.buttons["Settings"].firstMatch.tap()
        XCTAssertTrue(app.buttons["size-120"].firstMatch.waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["size-120"].firstMatch.isSelected)
    }

    func testHomeBeforeFirstScroll() {
        // This case opens an unread essay. A previous walk can leave it at its final page,
        // where the reader correctly omits it from Continue Reading.
        app.launchArguments.append("-uiTestingFreshFolder")
        launch()
        let title = "Folding a Protein"
        latest(title)
        app.buttons["Back"].firstMatch.tap()
        tab("Home").tap()
        let resume = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Continue reading' AND label CONTAINS %@", title)).firstMatch
        XCTAssertTrue(resume.waitForExistence(timeout: 6))
        shot("06-home")
        note("06-resume", "button \(resume.frame), hittable \(resume.isHittable)")
        XCTAssertTrue(resume.isHittable)
        resume.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertTrue(app.buttons["Back"].firstMatch.waitForExistence(timeout: 15))
        shot("06-reopened")
    }

    func testContentsFirstDrag() {
        launch()
        latest("Folding a Protein")
        if device == "ipad" {
            XCUIDevice.shared.orientation = .landscapeLeft
            sleep(3)
        }
        let row = app.buttons["contents-s-the-dozen-networks"].firstMatch
        if !row.exists { app.buttons["Contents"].firstMatch.tap() }
        guard row.waitForExistence(timeout: 5) else { return XCTFail("No chapters") }
        sleep(1)
        let header = app.staticTexts["contents-heading"].firstMatch
        let y = header.frame.minY, old = row.frame.minY
        let list = app.scrollViews["contents-list"].firstMatch
        guard list.waitForExistence(timeout: 5) else { return XCTFail("No list") }
        shot("08-before")
        list.swipeUp(velocity: .slow)
        XCTAssertTrue(header.exists, "A swipe cannot activate a chapter")
        sleep(1)
        shot("08-after")
        note("08-positions", "header \(y) to \(header.frame.minY), chapter \(old) to \(row.exists ? row.frame.minY : -1)")
        XCTAssertEqual(header.frame.minY, y, accuracy: 3)
        XCTAssertTrue(!row.exists || row.frame.minY < old - 10)
    }

    func testBackStaysFixedThroughReversals() {
        launch()
        latest("Folding a Protein")
        let back = app.buttons["Back"].firstMatch
        XCTAssertTrue(back.isHittable)
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.67, dy: 0.55))
        func drag(_ points: CGFloat) {
            start.press(forDuration: 0.1, thenDragTo: start.withOffset(CGVector(dx: 0, dy: points)), withVelocity: .slow, thenHoldForDuration: 0.3)
            sleep(1)
        }
        let initialFrame = back.frame
        drag(-220)
        XCTAssertTrue(back.exists && back.isHittable)
        XCTAssertEqual(back.frame, initialFrame)
        drag(22)
        shot("01-short-reversal")
        XCTAssertTrue(back.exists && back.isHittable)
        XCTAssertEqual(back.frame, initialFrame)
        drag(130)
        XCTAssertTrue(back.waitForExistence(timeout: 3) && back.isHittable)
        shot("01-sustained")
    }

    func testMenuChaptersAndRelatedReading() {
        launch()
        let menu = app.buttons["Menu"].firstMatch
        XCTAssertTrue(menu.waitForExistence(timeout: 8))
        menu.tap()
        let tile = app.buttons["tile-2a"].firstMatch
        guard tile.waitForExistence(timeout: 5) else { return XCTFail("Missing illustrated article") }
        shot("15-menu")
        tile.tap()
        let back = app.buttons["Back"].firstMatch
        guard back.waitForExistence(timeout: 10) else { return XCTFail("Missing reader") }
        XCTAssertTrue(app.buttons["Contents"].firstMatch.exists)
        XCTAssertTrue(app.buttons["Share"].firstMatch.exists)
        let web = app.webViews.firstMatch
        guard web.waitForExistence(timeout: 10) else { return XCTFail("Missing page") }
        sleep(3)
        shot("01-top")
        menu.tap()
        XCTAssertTrue(tile.waitForExistence(timeout: 5))
        XCTAssertTrue(tile.isSelected)
        shot("15-current")
        app.buttons["Close"].firstMatch.tap()
        XCTAssertTrue(back.waitForExistence(timeout: 5))
        let copy = web.buttons["Copy link"].firstMatch
        for _ in 0..<36 where !copy.exists || !copy.isHittable {
            web.swipeUp(velocity: .fast)
        }
        shot("19-ending")
        XCTAssertTrue(copy.exists && copy.isHittable)
        let title = "Artificial Minds and the Law"
        let match = NSPredicate(format: "label CONTAINS[c] %@", title)
        let links = web.links.matching(match).allElementsBoundByIndex
        let labels = web.staticTexts.matching(match).allElementsBoundByIndex
        let targets = links + labels
        let safe = web.frame.intersection(app.windows.firstMatch.frame).insetBy(dx: 4, dy: 12)
        note("19-targets", "links \(links.count), labels \(labels.count), viewport \(safe), copy \(copy.frame), candidates \(targets.map { $0.frame })")
        guard let related = targets.last(where: {
            let rect = $0.frame
            return !rect.isEmpty && safe.contains(CGPoint(x: rect.midX, y: rect.midY)) && rect.midY < copy.frame.minY
        }) else { return XCTFail("Companion not visible above Copy link") }
        // As in JourneyTests, exercise the point the reader touches, then prove the destination.
        related.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        sleep(3)
        shot("19-companion")
        menu.tap()
        let law = app.buttons["tile-2b"].firstMatch
        XCTAssertTrue(law.waitForExistence(timeout: 5) && law.isSelected, "The Law essay opened")
        app.buttons["Close"].firstMatch.tap()
        back.tap()
        XCTAssertTrue(copy.waitForExistence(timeout: 5) && copy.isHittable, "Back restores the article ending")
    }

    func testEmptySearchMapAndGalleryIntroduction() {
        launch()
        app.buttons["Search"].firstMatch.tap()
        let page = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Can Artificial Minds Feel")).firstMatch
        XCTAssertTrue(page.waitForExistence(timeout: 6))
        shot("10-empty-map")
        let field = app.textFields["search-field"].firstMatch
        guard field.waitForExistence(timeout: 5) else { return XCTFail("Missing field") }
        field.tap()
        field.typeText("toddler")
        XCTAssertTrue(app.buttons.matching(identifier: "search-row").firstMatch.waitForExistence(timeout: 8))
        shot("10-toddler")
        field.typeText("xyzzyqqqq")
        sleep(2)
        XCTAssertFalse(app.buttons.matching(identifier: "search-row").firstMatch.exists)
        shot("10-no-result")
        app.terminate()
        launch()
        tab("Gallery").tap()
        let intro = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "About Still Point")).firstMatch
        guard intro.waitForExistence(timeout: 5) else { return XCTFail("Missing introduction") }
        intro.tap()
        shot("13-introduction")
        XCTAssertTrue(app.buttons["gallery-today"].firstMatch.exists)
    }
}
