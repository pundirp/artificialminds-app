import XCTest

final class SettingsTests: FingerCase {
    /// A larger text size chosen in Settings, from inside an article, makes the lines of the open page grow by as much.
    func testALargerTextSizeMakesTheLinesOfTheOpenArticleGrow() {
        launch()
        openEssay(.law)
        chooseTextSize(100)
        let before = lineWidths()
        chooseTextSize(135)
        let grown = growth(before, lineWidths())
        say("the lines grew by \(grown)")
        XCTAssertEqual(grown, 1.35, accuracy: 0.05, "the lines are 35 percent wider at 135 percent")
    }

    /// Settings offers its four sizes on one slider, at every system text size: a tap on a stop, a tap on an A and a drag choose, the
    /// handle, the line and the name show it, the preview is as large as the page will be, and the page is set in the size chosen. A size
    /// that an old version kept past the end of the range reads as the largest, and Settings still
    /// shows the size chosen when it is opened again.
    func testTheFourSizesAtEverySystemText() {
        for (text, step) in [("AccessibilityXXXL", 2.0), ("XXXL", 1.0), ("XS", 1.0), ("L", 1.0)] {
            launch(textSize: text, step: step)
            let list = openSettings(), slider = sizeSlider, f = bring(slider.element, "the slider at \(text)", in: list)
            say("\(text): the slider \(f), its line from \(slider.stop(100).x) to \(slider.stop(135).x)")
            XCTAssertGreaterThanOrEqual(slider.stop(135).x - slider.stop(100).x, 180, "\(text): the slider's line is long enough for a finger")
            for gap in slider.gaps { XCTAssertEqual(look(gap).ink, 0, accuracy: 0.001, "\(text): room between a letter and the line, at \(gap)") }
            if step == 2 { stands(at: 135, "\(text), a kept size of 2") }
            if text == "L" { stands(at: 100, "as Settings opens") }
            let whole = ["AccessibilityXXXL", "L"].contains(text)       // two sizes of the text have the whole walk, two the taps alone
            for percent in whole ? [110, 135, 120, 100] : [135, 110] {
                slider.choose(percent)
                stands(at: percent, "\(text), after a tap")
                shows(percent, text)
            }
            if text == "L" {
                // The words over the line and the box under it are no control. At 135 percent a finger on "Text size" once set 100.
                slider.choose(135)
                stands(at: 135, "before a finger goes beside the line")
                for p in slider.besides {
                    slider.touch(p)
                    usleep(300_000)
                    XCTAssertEqual(slider.name, SizeSlider.names[135], "a finger beside the slider's line, at \(p) in \(slider.element.frame), sets nothing")
                }
                slider.choose(100)
                stands(at: 100, "after fingers beside the line")
            }
            if whole {
                // Let go beside a stop, the handle goes to it.
                slider.drag(from: 100, to: 135, off: -25)
                stands(at: 135, "\(text), after a drag")
                slider.step(larger: true)
                stands(at: 135, "\(text), after a tap on the large A past the end")
                slider.step(larger: false)
                slider.step(larger: false)
                stands(at: 110, "\(text), after two taps on the small A")
            }
            guard text == "AccessibilityXXXL" else { continue }         // once: over a page each question to the tool takes long
            closeSettings()
            openEssay(.folding)
            let set = app.staticTexts.matching(NSPredicate(format: "identifier == 'reader-trace' AND label CONTAINS 'text factor 1.10'")).firstMatch
            appears(set, "\(text): the page, set at 110 percent")
            openSettings()
            stands(at: 110, "\(text), as Settings opens again")
        }

        // With Reduce Motion the handle is drawn at its new stop at once.
        launch(.fresh, ["-uiTestingReduceMotion"], textSize: "L")
        openSettings()
        let slider = sizeSlider, from = slider.stop(100).x, to = slider.stop(135).x
        atRest(slider.element)
        let places = watching(after: 0.6) { slider.choose(135) }.compactMap { handle(of: slider, in: $0) }
        say("the handle in \(places.count) pictures: \(places.map { Int($0) }), from \(Int(from)) to \(Int(to))")
        XCTAssertGreaterThan(places.count, 3, "pictures of the slider")
        XCTAssertEqual(places.filter { abs($0 - from) > 3 && abs($0 - to) > 3 }, [], "with Reduce Motion the handle is never between two stops")
        XCTAssertEqual(places.last ?? 0, to, accuracy: 2, "the handle stands on the last stop")
    }

    /// The slider shows this size: by its value, by the place of its handle, and by the line and the stops, in ink up to it.
    private func stands(at percent: Int, _ when: String, file: StaticString = #filePath, line: UInt = #line) {
        let slider = sizeSlider, name = SizeSlider.names[percent] ?? ""
        until("\(when): \(name) is the chosen size, it is '\(slider.name)'", within: 4, file: file, line: line) { slider.name == name }
        let place = slider.stop(percent)
        until("\(when): the handle stands on the stop of \(name), \(Int(place.x)), it is at \(handle(of: slider) ?? -1)", within: 3, file: file, line: line) {
            abs((handle(of: slider) ?? -99) - place.x) < 2
        }
        // Halfway between two stops there is the line alone, and beside it paper.
        let shot = XCUIScreen.main.screenshot().image
        for (a, b) in zip(SizeSlider.sizes, SizeSlider.sizes.dropFirst()) {
            let x = (slider.stop(a).x + slider.stop(b).x) / 2
            let shade = points(CGRect(x: x.rounded(), y: (place.y - 4).rounded(), width: 6, height: 8), in: shot).flatMap { $0 }.min() ?? 0
            XCTAssertEqual(shade < 130, b <= percent, "\(when): the line between \(a) and \(b) is in ink up to the handle alone, its shade is \(shade)", file: file, line: line)
        }
        for other in SizeSlider.sizes where other != percent {
            let p = slider.stop(other)
            let dot = points(CGRect(x: (p.x - 1).rounded(), y: (p.y - 1).rounded(), width: 2, height: 2), in: shot).flatMap { $0 }.max() ?? 0
            XCTAssertEqual(dot < 60, other < percent, "\(when): the stop of \(other) is in ink before the handle alone, its shade is \(dot)", file: file, line: line)
        }
    }

    /// The preview is a pink box of one height from margin to margin, and its words are as large as the page's will be.
    private func shows(_ percent: Int, _ text: String, file: StaticString = #filePath, line: UInt = #line) {
        let slider = sizeSlider, want = 0.24 * CGFloat(percent), box = slider.preview, when = "\(percent) percent at \(text)"
        // The tops of the letters are read to half a point, and the system rounds its lines. Between two sizes lie 2.4 points, before the
        // largest 3.6: what is allowed is less than half of that.
        let slack: CGFloat = percent == 135 ? 1.7 : 1.1
        until("\(when): the lines of the preview stand \(want) points apart, they stand \(linePitch(of: slider) ?? -1) apart", within: 3, file: file, line: line) {
            abs((linePitch(of: slider) ?? -9) - want) < slack
        }
        func pink(_ part: CGRect) -> Double { share(of: part) { r, g, b in abs(r - 253) < 3 && abs(g - 245) < 3 && abs(b - 243) < 3 } }
        let sides = box.insetBy(dx: 2, dy: 12), foot = box.insetBy(dx: 14, dy: 1).divided(atDistance: 2, from: .maxYEdge).slice
        for edge in [CGRectEdge.minXEdge, .maxXEdge] {
            XCTAssertGreaterThan(pink(sides.divided(atDistance: 10, from: edge).slice), 0.98, "\(when): the preview's ground reaches the margin", file: file, line: line)
        }
        XCTAssertGreaterThan(share(of: foot) { r, _, _ in r > 230 }, 0.99, "\(when): the preview's words have faded at its foot", file: file, line: line)
        XCTAssertLessThan(pink(foot.offsetBy(dx: 0, dy: 5)), 0.02, "\(when): the preview has one height at every size", file: file, line: line)
    }

    /// Back from a page that was opened in Settings returns to Settings at its row: at the largest text, and by way of an experiment
    /// opened over the page. A new visit to Settings starts at its top. So it is
    /// over other tabs and over a result of a search.
    func testBackFromAPageReturnsToItsRow() {
        for (text, name) in [("AccessibilityXXXL", "Privacy policy"), ("L", "About Artificial Minds")] {
            launch(textSize: text)
            let list = openSettings(), row = buttons(name).firstMatch
            bring(row, "\(name) in Settings", in: list)
            tap(row, "\(name) in Settings")
            articleShown(name)
            if text == "L" {
                let map = openTheMenusMap(), mirror = app.buttons["The Mirror Search"].firstMatch
                bring(mirror, "The Mirror Search in the site map", in: map)
                tap(mirror, "The Mirror Search in the site map")
                appears(app.webViews.staticTexts["The Mirror Search"].firstMatch, "The Mirror Search over About")
                tap(inFront(buttons("Close")), "Close in the experiment")
                until("About is in front again") { isPageUp("About") }
            }
            goBack()
            appears(any("settings-title"), "Settings, one step back from \(name)")
            until("\(name) is whole in sight in Settings") { isInReach(row) && row.frame.maxY <= window.maxY + 1 }
            closeSettings()
            openSettings()
            XCTAssertTrue(isInReach(any("settings-reading")), "a new visit to Settings starts at its top")
        }
        overTheOtherTabsAndAResult()
    }

    private enum Way { case arrow, swipe, escape }

    /// Opens Settings by the Menu and in it this page, and goes one step back: Settings stands there again, at the row. Then it is closed.
    private func throughSettings(_ name: String, back way: Way, from place: String, line: UInt = #line) {
        bring(buttons(name).firstMatch, "\(name) in Settings over \(place)", in: openSettings(line: line), line: line)
        tap(buttons(name).firstMatch, "\(name) in Settings over \(place)", line: line)
        goes(any("settings-title"), "Settings over \(place)", line: line)
        articleShown("\(name), opened over \(place)", line: line)
        sleep(1)
        oneStepBack(way, to: name, from: place, line: line)
        closeSettings(line: line)
    }

    private func oneStepBack(_ way: Way, to name: String, from place: String, line: UInt = #line) {
        switch way {
        case .arrow: tap(app.buttons["reader-back"].firstMatch, "the arrow in \(name)", line: line)
        case .swipe: goBack()
        case .escape: press(.escape, line: line)
        }
        appears(any("settings-title"), "Settings over \(place), one step back from \(name) by \(way)", line: line)
        atRest(any("settings-title"))
        let row = buttons(name).firstMatch
        until("\(name) is whole in sight in Settings over \(place)", line: line) { isInReach(row) && row.frame.maxY <= window.maxY + 1 }
    }

    /// Settings over a page: over an article and over About itself. Back from About and from the privacy policy returns to Settings at its row, by the
    /// arrow, by a swipe and on an iPad by Escape, one step at a time, and Close then leads to the page that was under Settings.
    func testBackLeadsToSettingsOverAPageToo() throws {
        if isPad { try needsTheTestKeyboard() }
        launch()
        openEssay(.law)
        for (name, way) in [(Self.about, Way.arrow), (Self.privacy, isPad ? .escape : .swipe)] {
            throughSettings(name, back: way, from: "the Law")
            XCTAssertTrue(isPage(.law), "the Law stands under Settings")
        }
        bring(buttons(Self.about).firstMatch, Self.about, in: openSettings())
        tap(buttons(Self.about).firstMatch, Self.about)
        articleShown(Self.about)
        openFromTheMenu(.toddler)
        tap(app.buttons["reader-back"].firstMatch, "the arrow in the article opened over About")
        func aboutIsInFront(_ when: String, line: UInt = #line) {
            until("About is in front \(when), with no Settings over it", line: line) { isInReach(app.readerLogo) && pageHas("illustrated and") && !any("settings-title").exists }
        }
        aboutIsInFront("one step back from the article")
        for (name, way) in [(Self.about, Way.swipe), (Self.privacy, .arrow)] {
            throughSettings(name, back: way, from: "About itself")
            aboutIsInFront("under Settings")
        }
        oneStepBack(.arrow, to: Self.about, from: "the Law")
        closeSettings()
        XCTAssertTrue(isPage(.law), "the Law stands under Settings")
        goBack()
        goes(app.readerLogo, "the Law, one step back")
        XCTAssertFalse(any("settings-title").exists, "and no Settings come with it")
    }

    private static let about = "About Artificial Minds", privacy = "Privacy policy"

    /// The same from Settings over two other tabs, and over a result of a search, which then leads back to the results.
    private func overTheOtherTabsAndAResult() {
        launch()
        for (tabName, way) in [("Latest", Way.arrow), ("Experiments", .swipe)] {
            goTo(tabName)
            throughSettings(Self.about, back: way, from: tabName)
            XCTAssertFalse(app.readerLogo.exists, "no page is left over \(tabName)")
            XCTAssertTrue(tab(tabName).isSelected, "\(tabName) stands under Settings")
        }
        let field = searchInFull(for: "watermark")
        tap(found("search-row"), "the first result")
        articleShown("the article of the result")
        throughSettings(Self.privacy, back: .arrow, from: "a result")
        throughSettings(Self.about, back: .swipe, from: "a result")
        goBack()
        until("the results are back") { isInReach(field) && found("search-row").exists }
    }

    private func isPageUp(_ name: String) -> Bool { isInReach(app.readerLogo) && !app.webViews.staticTexts["The Mirror Search"].firstMatch.exists }

    /// A finger that scrolls Settings sets nothing and opens nothing, wherever it goes down and however long it rests: on the slider, on the
    /// switch or on a row. Nor does one that slides sideways over the switch's words or over a row. The list goes under a
    /// clean title, Close stays in its place, and at the largest text the list has most of the screen.
    func testAFingerThatScrollsSettingsSetsNothing() {
        launch()
        let list = openSettings(), slider = sizeSlider, about = buttons("About Artificial Minds").firstMatch, keep = any("keep-gallery")
        let done = inFront(buttons("Close")), title = any("settings-title"), stood = done.frame
        for (rest, start) in [(0.1, slider.element), (0.4, slider.element), (0.8, slider.element), (0.1, keep), (0.8, keep), (0.1, about), (0.8, about)] {
            let f = bring(start, "where the finger goes down", in: list), up = f.midY > list.midY
            // On the slider the finger lands on the third stop, which a tap would choose.
            let from = start.identifier == "size-slider" ? slider.stop(120) : CGPoint(x: f.midX, y: f.midY)
            drag((up ? -0.3 : 0.25) * list.height, in: list, from: from, rest: rest, speed: 400)
            let went = abs(atRest(start).midY - f.midY)
            if !isPad, start.identifier == "size-slider", up { XCTAssertGreaterThan(went, 40, "a drag up from the slider scrolls Settings") }
            XCTAssertFalse(app.readerLogo.exists, "a finger that rested \(rest) seconds and scrolled opened a page")
            XCTAssertTrue(title.exists && done.frame == stood, "Close and the title stay where they are")
            XCTAssertEqual(slider.name, "Standard 100%", "a finger that scrolled over the sizes chose none")
            XCTAssertEqual((keep.value as? String)?.hasPrefix("Off"), true, "a finger that scrolled over the switch left it off")
        }

        // Where nothing scrolls, the finger leaves the row above and lifts off it. Here it stays on its row, sideways, on every device.
        for (start, what) in [(keep, "the switch's row"), (about, "About")] {
            let f = bring(start, what, in: list)
            move(from: CGPoint(x: f.midX, y: f.midY), to: CGPoint(x: f.midX - 100, y: f.midY), rest: 0.3, speed: 300)
            atRest(start)
            XCTAssertEqual((keep.value as? String)?.hasPrefix("Off"), true, "a finger that slid and scrolled over the switch left it off")
            XCTAssertFalse(app.readerLogo.exists, "a finger that slid over \(what) opened a page")
            XCTAssertTrue(title.exists, "a finger that slid over \(what) opened a page, and Settings went away")
        }

        // On an iPad Pro 13-inch held upright all of Settings fits, at the largest text too (gate run 52082855043), so nothing can pass under its title.
        if isPad { closeSettings() } else { theWordsPassUnderACleanTitle(in: list) }

        launch(textSize: "AccessibilityXXXL")
        XCTAssertGreaterThan(openSettings().height, window.height * (isPad ? 0.6 : 0.7), "at the largest text the list has most of the height")
    }

    /// The title's bar is paper alone from the title to the way out, also with the slider under it. The finger that brings it there starts
    /// on the slider and leaves the size as it was. Then Close closes.
    private func theWordsPassUnderACleanTitle(in list: CGRect) {
        let slider = sizeSlider, done = inFront(buttons("Close")), title = any("settings-title"), stood = done.frame, size = slider.name
        let s = bring(slider.element, "the slider", in: list)
        drag(-(s.midY - stood.midY), in: list, from: CGPoint(x: s.midX, y: s.maxY - 4), speed: 300, hold: 0.5)
        let now = atRest(slider.element), t = title.frame
        say("the slider went from \(s) to \(now), the title at \(t)")
        XCTAssertLessThan(now.minY, stood.maxY, "the slider has gone under the title")
        let gap = stood.height / 8, bar = CGRect(x: t.maxX + gap, y: stood.minY + gap, width: stood.minX - t.maxX - gap - gap, height: stood.height - gap - gap)
        XCTAssertLessThan(look(bar).ink, Self.blankInk, "nothing shows through behind the title")
        XCTAssertEqual(slider.name, size, "a finger that scrolled from the slider chose none")
        tap(done, "Close")
        goes(title, "Settings, after Close")
    }
}
