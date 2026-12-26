import XCTest

/// Temporary: pictures of Search's states for the report.
final class ProbeTests: FingerCase {
    private func shot(_ name: String) {
        settledLook(window, most: 2)
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); a.name = "h21-\(isPad ? "ipad" : "se")-\(name)"; a.lifetime = .keepAlways; add(a)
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
        tap(app.buttons["Close search"].firstMatch, "Close")
        openMenu(); let map = app.buttons["menu-map"].firstMatch; tap(map, "map"); sleep(1); shot("5-menu-map")
    }
    func testKeyboardProbe() {
        launch()
        let field = search(for: "octopus"); sleep(2)
        func tell(_ w: String) {
            let p = any("h21-probe"), l = app.scrollViews.containing(.button, identifier: "search-row").firstMatch
            say("PROBE \(w): \(p.exists ? p.label : "none") LIST \(l.exists ? l.frame : .null) KEYS \(app.keyboards.firstMatch.exists ? app.keyboards.firstMatch.frame : .null) field \(field.frame)")
        }
        tell("typed")
        let row = app.buttons.matching(identifier: "search-row").firstMatch, k = app.keyboards.firstMatch.frame.minY
        for up: CGFloat in [5, 15, 25, 40] {
            let before = row.frame.minY; drag(-120, from: CGPoint(x: window.midX, y: k - up), speed: 400, hold: 0.4)
            say("PROBE from \(up) over the keys: moved \(row.frame.minY - before)"); drag(100, from: CGPoint(x: window.midX, y: k - 180), speed: 400, hold: 0.4)
        }
        tell("dragged")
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
}
