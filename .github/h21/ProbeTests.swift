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
    func testShortLists() {
        launch()
        let field = search(for: "x")
        for w in isPad ? ["correction", "ordinary", "windows", "strongest", "signals", "simpler", "octopus"] : ["lobster", "piano", "violin", "umbrella", "whale", "octopus"] {
            tap(inFront(buttons("Clear")), "Clear")
            typeWords(w, into: field, "field"); sleep(1)
            let rows = { self.everything().filter { ["search-row", "search-section", "search-more", "search-group"].contains($0.id) }.map(\.frame) }
            let a = rows(), top = app.keyboards.firstMatch.frame.minY - 19, foot = isPad ? 1344.0 : 667.0
            let low = a.map(\.maxY).max() ?? 0
            drag(-150, from: CGPoint(x: window.midX, y: top - 60), speed: 300, hold: 0.5); sleep(1)
            let b = rows()
            say("PROBE \(w): \(a.count) rows, lowest \(low), keys from \(top), foot \(foot), \(low > top && low + 44 < foot ? "SHORT" : "-"); after a drag \(b.map(\.maxY).max() ?? 0)")
        }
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
