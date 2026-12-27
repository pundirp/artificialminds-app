import XCTest

final class KeyboardTests: FingerCase {
    /// Escape on an attached keyboard closes every screen: a picture, Settings, Search, an essay after a tap on its words, a part of its appendix before the essay, and two experiments, one after its
    /// field was typed in. The arrow keys change the picture.
    func testEscapeClosesEveryScreen() throws {
        try needsTheTestKeyboard()
        launch(.fresh, [Self.namedPictures])
        guard let _ = openAPicture() else { return }
        let n = placeInCollection()
        press(.right)
        until("the arrow key shows the next picture") { placeInCollection() == n + 1 }
        press(.left)
        until("the other one goes back") { placeInCollection() == n }
        press(.escape)
        goes(any("viewer-close"), "the picture, after Escape")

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

        // An open part of the appendix takes the key first: when the app holds the keys, and after a tap on the page. Over the Menu it is the Menu's.
        for tapped in [false, true] {
            openEssay(.law)
            goToChapter("appx-b")
            let words = "Laws, bills and official"
            until("the sources stand open") { pageHas(words) }
            if tapped, let one = pageWordsInSight().first(where: { $0.label.contains(words) }) { tapWhere(one.frame) } else {
                closeTheColumn()
                openMenu()
                press(.escape)
                until("Escape closes the Menu") { !menuIsUp }
                sleep(1)
                XCTAssertTrue(app.readerLogo.exists && pageHas(words), "and leaves the open part under it")
            }
            press(.escape)
            until("Escape closes the open part") { !pageHas(words) }
            sleep(1)
            XCTAssertTrue(app.readerLogo.exists, "and the essay stays")
            press(.escape)
            goes(app.readerLogo, "the essay, after a second Escape")
        }

        openExperiment("where-the-light-begins")
        press(.escape)
        goes(app.readerLogo, "Where the Light Begins, after Escape")
        openExperiment("mirror-search")
        for name in ["Begin", "Skip"] {
            bring(app.webViews.buttons[name].firstMatch, name)
            tap(app.webViews.buttons[name].firstMatch, name)
        }
        typeWords("sea", into: app.webViews.textFields.firstMatch, "the field for one line")
        tap(app.webViews.buttons["File it"].firstMatch, "File it")
        goes(app.keyboards.firstMatch, "the keyboard, after File it")
        press(.escape)
        goes(app.readerLogo, "The Mirror Search, after typing and Escape")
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
