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

    /// Settings offers its four sizes at the largest system text and the smallest, its sample grows with each, the chosen one alone has the
    /// dot at its end, and the page is set in the size chosen, which Settings still shows when it is opened again. A size that an old version kept past the end of the range reads as the largest.
    func testTheFourSizesAtEverySystemText() {
        for (text, step) in [("AccessibilityXXXL", 2.0), ("XS", 1.0)] {
            launch(textSize: text, step: step)
            let list = openSettings(), sample = any("size-sample")
            func size(_ percent: Int) -> XCUIElement { app.buttons["size-\(percent)"].firstMatch }
            func choose(_ percent: Int) {
                bring(size(percent), "\(percent) percent at \(text)", in: list)
                tap(size(percent), "\(percent) percent at \(text)")
                until("\(percent) percent is chosen at \(text)") { size(percent).isSelected }
            }
            XCTAssertTrue(size(step == 2 ? 135 : 100).isSelected, "a kept size of \(step) reads as one of the four")
            var heights: [CGFloat] = []
            for percent in [100, 110, 120, 135] {
                choose(percent)
                heights.append(sample.frame.height)
                for other in [100, 110, 120, 135] where text == "XS" {
                    let end = bring(size(other), "\(other) percent", in: list).divided(atDistance: 18, from: .maxXEdge).slice.insetBy(dx: 2, dy: 12)
                    XCTAssertEqual(share(of: end) { r, _, _ in r < 60 } > 0.05, other == percent, "\(percent) is chosen: the dot of \(other)")
                }
            }
            say("\(text): the sample is \(heights) high")
            XCTAssertEqual(heights, heights.sorted(), "\(text): no size makes the sample smaller")
            XCTAssertGreaterThan(heights.last ?? 0, (heights.first ?? 0) * 1.3, "\(text): the sample grows")
            choose(110)
            closeSettings()
            openEssay(.folding)
            let set = app.staticTexts.matching(NSPredicate(format: "identifier == 'reader-trace' AND label CONTAINS 'text factor 1.10'")).firstMatch
            appears(set, "\(text): the page, set at 110 percent")
            guard text == "XS" else { continue }
            let before = lineWidths(), again = openSettings()
            XCTAssertTrue(size(110).isSelected, "Settings still shows the size chosen")
            bring(size(120), "120 percent", in: again)
            tap(size(120), "120 percent")
            closeSettings()
            settledLook(pagePart)
            XCTAssertEqual(growth(before, lineWidths()), 1.2 / 1.1, accuracy: 0.02, "120 percent is larger on the page than 110")
        }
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

    /// A finger that scrolls Settings sets nothing and opens nothing, wherever it goes down and however long it rests. The list goes
    /// under a clean title, Close stays in its place, and at the largest text the list has most of the screen.
    func testAFingerThatScrollsSettingsSetsNothing() {
        launch()
        let list = openSettings(), hundred = app.buttons["size-100"].firstMatch, largest = app.buttons["size-135"].firstMatch, about = buttons("About Artificial Minds").firstMatch
        let done = inFront(buttons("Close")), title = any("settings-title"), stood = done.frame, sample = any("size-sample")
        for (rest, start) in [(0.1, largest), (0.4, largest), (0.8, largest), (0.1, about), (0.8, about)] {
            let f = bring(start, "where the finger goes down", in: list), up = f.midY > list.midY
            drag((up ? -0.3 : 0.25) * list.height, in: list, from: CGPoint(x: f.midX, y: f.midY), rest: rest, speed: 400)
            XCTAssertFalse(app.readerLogo.exists, "a finger that rested \(rest) seconds and scrolled opened a page")
            XCTAssertTrue(title.exists && done.frame == stood, "Close and the title stay where they are")
        }
        bring(hundred, "100 percent", in: list)
        XCTAssertTrue(hundred.isSelected && !largest.isSelected, "a finger that scrolled over the sizes chose none")

        // The sample's words pass under the title's bar, which is paper alone from the title to the way out.
        let s = bring(sample, "the sample", in: list)
        drag(-(s.midY - stood.midY), in: list, from: CGPoint(x: s.midX, y: s.maxY - 4), speed: 300, hold: 0.5)
        let now = atRest(sample), t = title.frame
        say("the sample went from \(s) to \(now), the title at \(t)")
        XCTAssertLessThan(now.minY, stood.maxY, "the sample has gone under the title")
        let gap = stood.height / 8, bar = CGRect(x: t.maxX + gap, y: stood.minY + gap, width: stood.minX - t.maxX - gap - gap, height: stood.height - gap - gap)
        XCTAssertLessThan(look(bar).ink, Self.blankInk, "nothing shows through behind the title")
        tap(done, "Close")
        goes(title, "Settings, after Close")

        launch(textSize: "AccessibilityXXXL")
        XCTAssertGreaterThan(openSettings().height, window.height * (isPad ? 0.6 : 0.7), "at the largest text the list has most of the height")
    }

    /// Keep takes the Gallery's pictures: the row says so while it does and gives its size, and the total has it in. Then no tab offers to keep
    /// anything more. Remove frees what Keep took. The pictures come from a made-up site on this machine.
    func testKeepTakesThePicturesAndRemoveFreesThem() throws {
        let site = ["-uiTestingSiteAt", try madeUpSite("AM_KEEP_PORT")], own = ["AM_SITE_TEST_ID": UUID().uuidString]
        let keep = buttons("Keep").firstMatch, remove = buttons("Remove").firstMatch, progress = any("keep-progress")
        let kept = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Kept on this device'")).firstMatch
        func number(_ e: XCUIElement) -> Double { e.label.components(separatedBy: CharacterSet(charactersIn: "0123456789.").inverted).compactMap(Double.init).last ?? -1 }
        launch(.keeping, site + ["-uiTestingOffline"], environment: own)
        appears(app.buttons["offline-keep"].firstMatch, "Keep for offline on Home, while nothing is kept")

        launch(.keeping, site, environment: own)
        var list = openSettings()
        let total = any("kept-size")
        bring(total, "the size of what is on the device", in: list)
        until("the size is known") { number(total) > 0 }
        let before = number(total)
        XCTAssertEqual(app.buttons.matching(NSPredicate(format: "label IN {'Keep', 'Remove'}")).count, 1, "one row to keep, the Gallery's: the essays are in the app")
        XCTAssertGreaterThanOrEqual(min(keep.frame.width, keep.frame.height), 43.5, "Keep is a finger's size")
        tap(keep, "Keep")
        appears(progress, "the row says that it is keeping")
        until("the row says that the pictures are kept", within: 90) { kept.exists && !progress.exists }
        until("the total has the row in it: \(before) and \(number(kept)) make \(number(total))") { number(total) >= before + number(kept) - 1 }
        XCTAssertGreaterThan(number(kept), 0, "the row gives its size")

        launch(.keeping, site + ["-uiTestingOffline"], environment: own)
        for name in Self.tabs {
            goTo(name)
            appears(inFront(app.staticTexts.matching(identifier: "offline-line")), "the line that there is no connection, on \(name)")
            XCTAssertFalse(app.buttons["offline-keep"].exists, "\(name) offers nothing: all is kept")
        }

        launch(.keeping, site, environment: own)
        list = openSettings()
        bring(remove, "Remove", in: list)
        tap(remove, "Remove")
        appears(keep, "Keep, after Remove")
        until("Remove frees what Keep took: \(number(total)) now, \(before) at first", within: 20) { number(total) <= before + 1 }
    }
}
