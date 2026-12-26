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
    /// that an old version kept past the end of the range reads as the largest.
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
            guard ["AccessibilityXXXL", "XS"].contains(text) else { continue }
            closeSettings()
            openEssay(.folding)
            let set = app.staticTexts.matching(NSPredicate(format: "identifier == 'reader-trace' AND label CONTAINS 'text factor 1.10'")).firstMatch
            appears(set, "\(text): the page, set at 110 percent")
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
    /// opened over the page. A new visit to Settings starts at its top.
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
                appears(app.webViews.buttons["Begin"].firstMatch, "The Mirror Search over About")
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
    }

    private func isPageUp(_ name: String) -> Bool { isInReach(app.readerLogo) && !app.webViews.buttons["Begin"].firstMatch.exists }

    /// A finger that scrolls Settings sets nothing and opens nothing, wherever it goes down and however long it rests: on the slider, on the
    /// switch or on a row. The list goes under a clean title, Close stays in its place, and at the largest text the list has most of the screen.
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

        // The words pass under the title's bar, which is paper alone from the title to the way out.
        let s = bring(slider.element, "the slider", in: list)
        drag(-(s.midY - stood.midY), in: list, from: CGPoint(x: s.midX, y: s.maxY - 4), speed: 300, hold: 0.5)
        let now = atRest(slider.element), t = title.frame
        say("the slider went from \(s) to \(now), the title at \(t)")
        XCTAssertLessThan(now.minY, stood.maxY, "the slider has gone under the title")
        let gap = stood.height / 8, bar = CGRect(x: t.maxX + gap, y: stood.minY + gap, width: stood.minX - t.maxX - gap - gap, height: stood.height - gap - gap)
        XCTAssertLessThan(look(bar).ink, Self.blankInk, "nothing shows through behind the title")
        tap(done, "Close")
        goes(title, "Settings, after Close")

        launch(textSize: "AccessibilityXXXL")
        XCTAssertGreaterThan(openSettings().height, window.height * (isPad ? 0.6 : 0.7), "at the largest text the list has most of the height")
    }

    /// VoiceOver has the slider and the switch as one control each, with a name and a value, and stops at each once. A swipe up or down goes
    /// one size, a double tap turns the switch and leaves the size alone. The preview's words are not read out.
    func testVoiceOverHasTheSliderAndTheSwitch() {
        let size = "Text size", keep = "Keep the gallery\u{2019}s pictures offline", seen = any("adjust-seen")
        for (control, name, steps) in [
            ("size-slider", size, [("up", "Medium 110%, adjustable"), ("press", "Medium 110%, adjustable"), ("up", "Large 120%, adjustable"),
                                   ("up", "Extra large 135%, adjustable"), ("up", "Extra large 135%, adjustable"), ("down", "Large 120%, adjustable")]),
            ("keep-gallery", keep, [("press", "On, 44\u{00A0}MB, switch"), ("press", "Off, 44\u{00A0}MB, switch")])] {
            launch(.fresh, ["-uiTestingAdjust", control])
            let list = openSettings()
            for (way, says) in steps {
                let button = app.buttons["adjust-" + way].firstMatch
                bring(button, "the test's button " + way, in: list)
                tap(button, "the test's button " + way)
                until("VoiceOver after \(way) says \(name), \(says); it has '\(seen.label)'", within: 4) { seen.label == "\(name), \(says)" }
            }
            let stops = any("adjust-all").label.split(separator: "\n").map(String.init)
            XCTAssertEqual(stops.filter { $0.contains("Text size") || $0.contains("Large") || $0 == "A" || $0.contains("pictures offline") || $0.contains("44\u{00A0}MB") }, [size, keep],
                           "VoiceOver stops at the slider once and at the switch once")
            XCTAssertFalse(stops.contains { $0.contains("machinery") }, "the words of the preview are not read out")
        }
    }

    /// No hair line stands in Settings. Its three sections are parted by 40 points over a heading after a row,
    /// which brings 12 of its own, and by 56 after the preview box. 8 stand under each heading. In the last
    /// one the row that leaves the app stands under the two that do not.
    func testSettingsHasNoLinesAndItsSectionsStandApart() {
        launch()
        let list = openSettings(), slider = sizeSlider
        let inside = app.scrollViews.containing(.any, identifier: "size-slider").firstMatch
        noHairLineStands("the top of Settings", in: list, but: slider)
        let second = atRest(inside.staticTexts["On this device"].firstMatch), keep = any("keep-gallery").frame
        say("the preview ends at \(slider.preview.maxY), the second heading \(second), its row \(keep)")
        XCTAssertEqual(second.minY - slider.preview.maxY, 56, accuracy: 1.5, "the space over the second section")
        XCTAssertEqual(keep.minY - second.maxY, 8, accuracy: 1.5, "the space under its heading")
        let last = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Send a message'")).firstMatch
        bring(last, "Send a message, the last row", in: list)
        let third = atRest(inside.staticTexts["Artificial Minds"].firstMatch), about = buttons("About Artificial Minds").firstMatch.frame, over = any("keep-gallery").frame
        say("the switch's row \(over), the third heading \(third), its first row \(about)")
        XCTAssertEqual(third.minY - over.maxY, 40, accuracy: 1.5, "the space over the third section")
        XCTAssertEqual(about.minY - third.maxY, 8, accuracy: 1.5, "the space under its heading")
        // The two rows that open here stand together, and the one that opens in Safari comes after them.
        let privacy = buttons("Privacy policy").firstMatch.frame
        XCTAssertEqual(privacy.minY, about.maxY, accuracy: 1, "Privacy policy follows About Artificial Minds")
        XCTAssertEqual(atRest(last).minY, privacy.maxY, accuracy: 1, "Send a message follows Privacy policy")
        noHairLineStands("the foot of Settings", in: list, but: slider)
    }

    /// A line is a row of the picture that is a light grey over more than half of the sheet's width.
    private func noHairLineStands(_ what: String, in list: CGRect, but control: SizeSlider, file: StaticString = #filePath, line: UInt = #line) {
        settledLook(list, most: 2)
        // Left out are the slider with its own line, and the words of the preview, which fade through every shade.
        let slider = control.element.frame, preview = control.preview
        let part = CGRect(x: slider.minX, y: list.minY.rounded(), width: slider.width.rounded(), height: (list.height - 1).rounded())
        let rows = points(part, in: XCUIScreen.main.screenshot().image)
        XCTAssertGreaterThan(rows.count, 200, "\(what): a picture of it", file: file, line: line)
        let lines = rows.indices.filter { y in
            let there = part.minY + CGFloat(y)
            return !(slider.minY...slider.maxY).contains(there) && !(preview.minY...preview.maxY).contains(there) && rows[y].filter { (195...243).contains($0) }.count * 2 > rows[y].count
        }
        XCTAssertEqual(lines.map { Int(part.minY) + $0 }, [], "\(what): a hair line stands there", file: file, line: line)
    }
}
