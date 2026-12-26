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

    /// Each stop of the slider can be chosen by a tap and by a drag, and each A goes one stop its way. The handle stands on
    /// the chosen stop, the line and the stops are in ink up to it, and the size's name is the slider's value.
    func testTheSliderSetsTheTextSize() {
        launch()
        openSettings()
        let slider = sizeSlider
        stands(at: 100, "as Settings opens")
        for percent in [135, 100, 120, 110] {
            slider.choose(percent)
            stands(at: percent, "after a tap")
        }
        slider.step(larger: true)
        stands(at: 120, "after a tap on the large A")
        slider.step(larger: false)
        stands(at: 110, "after a tap on the small A")
        // Let go beside a stop, the handle goes to it. The next stop is 95 points away on a phone.
        slider.drag(from: 110, to: 135, off: -25)
        stands(at: 135, "after a drag")
        slider.step(larger: true)
        stands(at: 135, "after a tap on the large A at the last stop")
        slider.drag(from: 135, to: 100, off: 25)
        stands(at: 100, "after a drag back")
        XCTAssertEqual(slider.name, "Standard 100%", "back where it began")
    }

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

    /// The words under the slider are as large as the page's will be, at once, and their pink box has one height.
    func testThePreviewShowsTheChosenSize() {
        launch()
        openSettings()
        let slider = sizeSlider
        for percent in [100, 110, 120, 135] {
            slider.choose(percent)
            until("\(percent) is chosen", within: 4) { slider.name == SizeSlider.names[percent] }
            let want = 0.24 * CGFloat(percent)
            until("the lines of the preview stand \(want) points apart at \(percent), they stand \(linePitch(of: slider) ?? -1) apart", within: 3) {
                abs((linePitch(of: slider) ?? -9) - want) < 1.1
            }
            let sides = slider.preview.insetBy(dx: 2, dy: 12), foot = slider.preview.insetBy(dx: 14, dy: 1).divided(atDistance: 2, from: .maxYEdge).slice
            func pink(_ part: CGRect) -> Double { share(of: part) { r, g, b in abs(r - 253) < 3 && abs(g - 245) < 3 && abs(b - 243) < 3 } }
            XCTAssertGreaterThan(pink(sides.divided(atDistance: 10, from: .minXEdge).slice), 0.98, "\(percent): the ground of the preview is pink from margin to margin, at the left")
            XCTAssertGreaterThan(pink(sides.divided(atDistance: 10, from: .maxXEdge).slice), 0.98, "\(percent): the ground of the preview is pink from margin to margin, at the right")
            XCTAssertGreaterThan(share(of: foot) { r, _, _ in r > 230 }, 0.99, "\(percent): the words of the preview have faded at its foot")
            XCTAssertLessThan(pink(foot.offsetBy(dx: 0, dy: 5)), 0.02, "\(percent): the preview has one height at every size")
        }
    }

    /// A finger that comes down on the slider and moves up scrolls Settings, and the text size stays.
    func testAScrollOverTheSliderChangesNothing() {
        launch()
        openSettings()
        let slider = sizeSlider, stood = atRest(slider.element)
        for rest in [0.05, 0.4] {
            for percent in [100, 135] {
                let p = slider.stop(percent)
                drag(-130, from: p, rest: rest)
                let now = atRest(slider.element)
                say("a drag of 130 up from \(p): the slider stood at \(stood.minY) and stands at \(now.minY)")
                XCTAssertEqual(slider.name, "Standard 100%", "a scroll that starts on the slider leaves the size alone")
                if !isPad { XCTAssertLessThan(now.minY, stood.minY - 40, "a drag up that starts on the slider scrolls Settings") }
                // Back to the top, from the list's margin.
                drag(300, from: CGPoint(x: now.minX - 8, y: now.maxY + 60))
                until("Settings is back at its top", within: 4) { abs(atRest(slider.element).minY - stood.minY) < 2 }
            }
        }
    }

    /// VoiceOver has the slider as one control with its name and the chosen size. A swipe up or down goes one stop, and a
    /// double tap changes nothing. The preview's words are not read out.
    func testVoiceOverAdjustsTheTextSize() {
        launch(.fresh, ["-uiTestingAdjust"])
        let list = openSettings(), slider = sizeSlider
        let inside = app.scrollViews.containing(.any, identifier: "size-slider").firstMatch
        XCTAssertFalse(inside.staticTexts.matching(NSPredicate(format: "label CONTAINS 'machinery'")).firstMatch.exists, "the words of the preview are not read out")
        XCTAssertFalse(inside.staticTexts.matching(NSPredicate(format: "label == 'Text size' AND identifier != 'size-slider'")).firstMatch.exists, "the words Text size belong to the slider and are read once")
        let seen = any("adjust-seen")
        func adjust(_ way: String, _ name: String) {
            let button = app.buttons["adjust-" + way].firstMatch
            bring(button, "the test's button " + way, in: list)
            tap(button, "the test's button " + way)
            until("VoiceOver after \(way) says Text size, \(name), adjustable; it has '\(seen.label)'", within: 4) { seen.label == "Text size, \(name), adjustable" }
            XCTAssertEqual(slider.name, name, "the size after \(way)")
        }
        adjust("up", "Medium 110%")
        adjust("press", "Medium 110%")
        adjust("up", "Large 120%")
        adjust("up", "Extra large 135%")
        adjust("up", "Extra large 135%")
        adjust("down", "Large 120%")
    }

    /// With Reduce Motion the handle is drawn at its new stop at once.
    func testTheHandleDoesNotGlideWithReduceMotion() {
        launch(.fresh, ["-uiTestingReduceMotion"])
        openSettings()
        let slider = sizeSlider, from = slider.stop(100).x, to = slider.stop(135).x
        atRest(slider.element)
        let places = watching(after: 0.6) { slider.choose(135) }.compactMap { handle(of: slider, in: $0) }
        say("the handle in \(places.count) pictures: \(places.map { Int($0) }), from \(Int(from)) to \(Int(to))")
        XCTAssertGreaterThan(places.count, 3, "pictures of the slider")
        XCTAssertEqual(places.last ?? 0, to, accuracy: 2, "the handle stands on the last stop")
        XCTAssertEqual(places.filter { abs($0 - from) > 3 && abs($0 - to) > 3 }, [], "with Reduce Motion the handle is never between two stops")
    }

    /// No hair line stands in Settings. Its three sections are parted by 40 points over each heading and 8 under it. In the last
    /// one the row that leaves the app stands under the two that do not.
    func testSettingsHasNoLinesAndItsSectionsStandApart() {
        launch()
        let list = openSettings(), slider = sizeSlider
        let inside = app.scrollViews.containing(.any, identifier: "size-slider").firstMatch
        noLine("the top of Settings", in: list, but: slider)
        let second = atRest(inside.staticTexts["On this device"].firstMatch), offline = any("settings-offline").frame
        say("the preview ends at \(slider.preview.maxY), the second heading \(second), its first row \(offline)")
        XCTAssertEqual(second.minY - slider.preview.maxY, 40, accuracy: 1.5, "the space over the second section")
        XCTAssertEqual(offline.minY - second.maxY, 8, accuracy: 1.5, "the space under its heading")
        let last = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Send a message'")).firstMatch
        bring(last, "Send a message, the last row", in: list)
        let third = atRest(inside.staticTexts["Artificial Minds"].firstMatch), about = buttons("About Artificial Minds").firstMatch.frame, now = any("kept-size").frame
        say("what the device holds \(now), the third heading \(third), its first row \(about)")
        // The grey line over it has 10 of its own.
        XCTAssertEqual(third.minY - now.maxY, 50, accuracy: 1.5, "the space over the third section")
        XCTAssertEqual(about.minY - third.maxY, 8, accuracy: 1.5, "the space under its heading")
        // The two rows that open here stand together, and the one that opens in Safari comes after them.
        let privacy = buttons("Privacy policy").firstMatch.frame
        XCTAssertEqual(privacy.minY, about.maxY, accuracy: 1, "Privacy policy follows About Artificial Minds")
        XCTAssertEqual(atRest(last).minY, privacy.maxY, accuracy: 1, "Send a message follows Privacy policy")
        noLine("the foot of Settings", in: list, but: slider)
    }

    /// A line is a row of the picture that is a light grey over more than half of the sheet's width.
    private func noLine(_ what: String, in list: CGRect, but control: SizeSlider, file: StaticString = #filePath, line: UInt = #line) {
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

    /// At the system's largest text the slider's line is still long enough for a finger, each stop can be chosen, and the size's
    /// name stands under "Text size".
    func testTheSliderAtTheLargestText() {
        launch(textSize: "AccessibilityXXXL")
        let list = openSettings(), slider = sizeSlider
        let f = bring(slider.element, "the slider", in: list)
        say("the slider \(f), its line from \(slider.stop(100)) to \(slider.stop(135))")
        XCTAssertGreaterThan(f.height, 180, "the name stands under the words, else this test proves nothing")
        XCTAssertGreaterThanOrEqual(slider.stop(135).x - slider.stop(100).x, 180, "the slider's line")
        for percent in [135, 110, 120, 100] {
            slider.choose(percent)
            stands(at: percent, "at the largest text, after a tap")
        }
        // The letters keep to their ends of the line: paper alone stands between each A and the handle's room.
        for gap in slider.gaps { XCTAssertEqual(look(gap).ink, 0, accuracy: 0.001, "room between a letter and the line, at \(gap)") }
        bring(app.buttons["Keep"].firstMatch, "Keep, under the gallery's row", in: list)
    }
}
