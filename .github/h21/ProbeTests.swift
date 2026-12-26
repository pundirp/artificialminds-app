import XCTest

/// Temporary: pictures of Search's states for the report.
final class ProbeTests: FingerCase {
    private func shot(_ name: String) {
        settledLook(window, most: 2)
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); a.name = "h21-\(isPad ? "ipad" : window.height > 800 ? "pro" : "se")-\(name)"; a.lifetime = .keepAlways; add(a)
    }
    func testPictures() {
        launch()
        tap(inFront(buttons("Search")), "Search")
        let field = app.textFields["search-field"].firstMatch
        appears(field, "field"); appears(app.keyboards.firstMatch, "keys"); shot("1-before-keys")
        pressSearchKey(); goes(app.keyboards.firstMatch, "keys"); shot("1-before")
        typeWords("memory", into: field, "field"); sleep(1); shot("2-memory-keys")
        pressSearchKey(); goes(app.keyboards.firstMatch, "keys"); shot("2-memory")
        drag(-0.6 * window.height); shot("2-memory-more")
        tap(app.buttons["Clear"].firstMatch, "Clear")
        typeWords("light", into: field, "field"); sleep(1); pressSearchKey(); goes(app.keyboards.firstMatch, "keys"); shot("4-light")
        tap(app.buttons["Clear"].firstMatch, "Clear")
        typeWords("xylophone", into: field, "field"); sleep(1); shot("3-none-keys")
        pressSearchKey(); goes(app.keyboards.firstMatch, "keys"); shot("3-none")
        tap(app.buttons["Close"].firstMatch, "Close")
        openMenu(); let map = app.buttons["menu-map"].firstMatch; tap(map, "map"); sleep(1); shot("5-menu-map")
    }
    func testFiveSheets() {
        launch()
        openMenu(); shot("five-1-menu"); tap(inFront(buttons("Close")), "Close"); sleep(1)
        openEssay(.searchMe)
        if !isPad { _ = openContents() }; shot("five-2-contents")
        if !isPad { tap(inFront(buttons("Close")), "Close"); sleep(1) }
        showTheBar(); tap(inFront(buttons("Share")), "Share"); appears(any("share-card"), "share"); sleep(1); shot("five-4-share")
        tap(any("share-close"), "Close"); sleep(1)
        openSettings(); shot("five-5-settings"); drag(-0.5 * window.height); shot("five-5-settings-more"); closeSettings()
        showTheBar(); tap(app.readerLogo, "logo"); goes(app.readerLogo, "reader")
        let field = search(for: "memory"); sleep(1); shot("five-3-search-keys")
        pressSearchKey(); goes(app.keyboards.firstMatch, "keys"); shot("five-3-search")
        shot("field-search-typed-rest")
        tap(field, "field"); appears(app.keyboards.firstMatch, "keys"); shot("field-search-typed")
        tap(app.buttons["Clear"].firstMatch, "Clear"); sleep(1); shot("field-search-focused")
        pressSearchKey(); goes(app.keyboards.firstMatch, "keys"); shot("field-search-rest")
        tap(inFront(buttons("Close")), "Done"); sleep(1)
        openMenu(); shot("field-menu-rest")
        let menu = app.textFields["menu-field"].firstMatch
        tap(menu, "field"); appears(app.keyboards.firstMatch, "keys"); shot("field-menu-focused")
        typeWords("law", into: menu, "field"); sleep(1); shot("field-menu-typed")
    }
    /// Settings with a connection, to the test server on this machine.
    func testSettingsOnline() {
        launch(.fresh, ["-uiTestingSiteAt", ProcessInfo.processInfo.environment["AM_KEEP_PORT"] ?? "1"])
        openSettings(); sleep(3); shot("five-5-settings-online")
        let keep = app.buttons["Keep"].firstMatch
        bring(keep, "Keep", in: settingsList); shot("settings-keep-online")
    }
    func testPicturesLarge() {
        for size in ["XXXL", "AccessibilityXXXL"] {
            launch(textSize: size)
            tap(inFront(buttons("Search")), "Search")
            let field = app.textFields["search-field"].firstMatch
            appears(field, "field"); appears(app.keyboards.firstMatch, "keys"); shot("6-\(size)-before-keys")
            typeWords("memory", into: field, "field"); sleep(1); shot("6-\(size)-memory-keys"); pressSearchKey(); sleep(1); shot("6-\(size)-memory")
            drag(-0.6 * window.height); shot("6-\(size)-memory-more"); app.terminate()
        }
    }
    /// The two words of a Keep that did not finish, one under the other at the largest text. The server lacks a picture in four.
    func testKeepUnfinishedLarge() {
        for size in ["AccessibilityXXXL", "L"] {
            launch(.fresh, ["-uiTestingSiteAt", ProcessInfo.processInfo.environment["AM_KEEP_PORT"] ?? "1"], textSize: size)
            let list = openSettings(); sleep(3)
            let keep = app.buttons["Keep"].firstMatch
            bring(keep, "Keep", in: list); tap(keep, "Keep")
            let remove = app.buttons["Remove"].firstMatch
            XCTAssertTrue(remove.waitForExistence(timeout: 20), "Remove")
            _ = app.staticTexts["keep-progress"].firstMatch.waitForExistence(timeout: 5)
            _ = app.staticTexts["keep-progress"].firstMatch.waitForNonExistence(timeout: 180)
            sleep(3); bring(remove, "Remove", in: list); shot("keep-unfinished-\(size)")
            let r = remove.frame, k = app.buttons["Keep"].firstMatch.frame
            say("\(size): Keep \(k), Remove \(r)")
            if size == "L" { XCTAssertEqual(k.midY, r.midY, accuracy: 1, "side by side"); XCTAssertLessThan(k.maxX, r.minX, "side by side") }
            else { XCTAssertEqual(k.minX, r.minX, accuracy: 1, "one under the other"); XCTAssertGreaterThan(r.minY, k.maxY - 1, "one under the other") }
            app.terminate()
        }
    }
    func testLinkCopiedPictures() {
        for size in ["AccessibilityXXXL", "L"] {
            launch(textSize: size); openEssay(.law); showTheBar(); tap(inFront(buttons("Share")), "Share")
            let copy = app.buttons["Copy link"].firstMatch
            bring(copy, "Copy link", in: any("share-panel").frame.intersection(window)); tap(copy, "Copy link"); sleep(1)
            let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); a.name = "h21-\(isPad ? "ipad" : "se")-copied-\(size)"; a.lifetime = .keepAlways; add(a)
            app.terminate()
        }
    }
}
