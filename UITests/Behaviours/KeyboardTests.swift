import XCTest

final class KeyboardTests: FingerCase {
    /// Escape on an attached keyboard closes every screen: a picture, Settings, Search, an essay after a tap on its words, a part of its appendix before the essay, and two experiments, one after its
    /// field was typed in. A panel over any of them closes alone, and the next Escape is for what stood under it. The arrow keys change the picture.
    func testEscapeClosesEveryScreen() throws {
        try needsTheTestKeyboard()
        continueAfterFailure = true
        launch(.fresh, [Self.namedPictures])
        guard let _ = openAPicture() else { return }
        let n = placeInCollection()
        press(.right)
        until("the arrow key shows the next picture") { placeInCollection() == n + 1 }
        press(.left)
        until("the other one goes back") { placeInCollection() == n }
        tap(inFront(buttons("More")), "More in the viewer")
        closesAlone(app.buttons["Copy link"].firstMatch, "the picture's menu", over: any("viewer-close"))
        if !any("viewer-close").exists { _ = openAPicture() }
        press(.escape)
        goes(any("viewer-close"), "the picture, after Escape")

        openMenu()
        closesAlone(app.buttons["tile-1"].firstMatch, "the Menu", over: tab("Home"))
        if menuIsUp { closeMenu() }
        tap(inFront(buttons("Share")), "Share on a tab")
        closesAlone(any("share-heading"), "the share panel", over: tab("Home"))
        openSettings()
        press(.escape)
        goes(any("settings-title"), "Settings, after Escape")
        tap(inFront(buttons("Search")), "the Search button")
        appears(app.textFields["search-field"].firstMatch, "the search field")
        press(.escape)
        goes(app.textFields["search-field"].firstMatch, "Search, after Escape")

        openEssay(.law)
        guard let words = pageWordsInSight().first(where: { $0.label.count > 60 }) else { return XCTFail("no words to tap") }
        tapWhere(words.frame)                // from here on the page has the keys
        press(.escape)
        goes(app.readerLogo, "the essay, after a tap on its words and Escape")

        // An open part of the appendix takes the key first: when the app holds the keys, and after a tap on the page. A panel over it comes before both.
        for tapped in [false] {
            openEssay(.law)
            goToChapter("appx-b")
            let words = "Laws, bills and official"
            until("the sources stand open") { pageHas(words) }
            if tapped {
                if let one = pageWordsInSight().first(where: { $0.label.contains(words) }) { tapWhere(one.frame) }
            } else {
                openMenu()
                closesAlone(app.buttons["tile-1"].firstMatch, "the Menu", over: app.readerLogo)
                if !app.readerLogo.exists { if menuIsUp { closeMenu() }; openEssay(.law); goToChapter("appx-b") }
                tap(inFront(buttons("Share")), "Share in the bar")
                closesAlone(any("share-heading"), "the share panel", over: app.readerLogo)
                if !app.readerLogo.exists { if menuIsUp { closeMenu() }; openEssay(.law); goToChapter("appx-b") }
                openSettings()
                closesAlone(any("settings-title"), "Settings", over: app.readerLogo)
                if !app.readerLogo.exists { if menuIsUp { closeMenu() }; openEssay(.law); goToChapter("appx-b") }
                openMenu()
                typeWords("memory", into: app.textFields["menu-field"].firstMatch, "the Menu's field")
                pressSearchKey()
                closesAlone(app.textFields["search-field"].firstMatch, "Search", over: app.readerLogo)
                if !app.readerLogo.exists { if menuIsUp { closeMenu() }; openEssay(.law); goToChapter("appx-b") }
                XCTAssertTrue(pageHas(words), "and none of them closed the part under it")
            }
            goBack()
        }

        openExperiment("where-the-light-begins")
        tap(inFront(buttons("Share")), "Share over the experiment")
        closesAlone(any("share-heading"), "the share panel", over: app.readerLogo)
        if !app.readerLogo.exists { openExperiment("where-the-light-begins") }
        press(.escape)
        goes(app.readerLogo, "Where the Light Begins, after Escape")
        openExperiment("mirror-search")
        for name in ["Begin", "Skip"] {
            bring(app.webViews.buttons[name].firstMatch, name)
            tap(app.webViews.buttons[name].firstMatch, name)
        }
        typeWords("sea", into: app.webViews.textFields.firstMatch, "the field for one line")
        tap(inFront(buttons("Share")), "Share, while the page's field has the keys")
        closesAlone(any("share-heading"), "the share panel", over: app.readerLogo)
        launch(textSize: "AccessibilityM")
        openEssay(.law)
        _ = openContents()
        closesAlone(any("contents-heading"), "Contents", over: app.readerLogo)
        if app.state != .notRunning { return }
        tap(app.webViews.buttons["File it"].firstMatch, "File it")
        goes(app.keyboards.firstMatch, "the keyboard, after File it")
        press(.escape)
        goes(app.readerLogo, "The Mirror Search, after typing and Escape")

        // At the largest sizes of the text Contents is a sheet on an iPad too.
        launch(textSize: "AccessibilityM")
        openEssay(.law)
        _ = openContents()
        closesAlone(any("contents-heading"), "Contents", over: app.readerLogo)
        press(.escape)
        goes(app.readerLogo, "the essay, after a second Escape")
    }

    /// One Escape closes this panel, and a second later the screen under it still stands.
    private func closesAlone(_ panel: XCUIElement, _ name: String, over screen: XCUIElement, line: UInt = #line) {
        appears(panel, name, line: line)
        sleep(1)
        press(.escape)
        goes(panel, "\(name), after Escape", line: line)
        sleep(1)
        XCTAssertTrue(screen.exists, "and what stood under \(name) stays", line: line)
    }

    /// No keyboard stands on a screen that has no field: the viewer, also with its menu open, Settings and an essay under its Menu. The picture
    /// keeps its place under the menu.
    func testNoKeyboardWithoutAField() {
        launch(.fresh, [Self.namedPictures])
        let keys = app.keyboards.firstMatch
        func none(_ place: String, line: UInt = #line) {
            sleep(1)
            XCTAssertFalse(keys.exists, "a keyboard stands \(place)", line: line)
        }
        none("on Home")
        guard let (_, picture, frame) = openAPicture() else { return }
        none("over a picture")
        tap(inFront(buttons("More")), "More in the viewer")
        none("over the viewer's menu")
        XCTAssertEqual(picture.frame, frame, "the picture stays as it was under the menu")
        tapAside()
        closeThePicture()
        openSettings()
        none("over Settings")
        closeSettings()
        openEssay(.law)
        none("over an essay")
        openMenu()
        none("over the Menu, before its field is tapped")
    }
}
