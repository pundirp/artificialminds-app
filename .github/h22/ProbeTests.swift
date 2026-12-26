import XCTest

/// Temporary: pictures of Settings and of the Menu's cards for the report.
final class ProbeTests: FingerCase {
    private func shot(_ name: String) {
        settledLook(window, most: 2)
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); a.name = "h22-\(isPad ? "ipad" : window.height > 800 ? "pro" : "se")-\(name)"; a.lifetime = .keepAlways; add(a)
    }
    func testPictures() {
        launch()
        let menu = openMenu(); shot("menu")
        for id in isPad ? ["2a"] : ["2a", "8"] {
            let tile = app.buttons["tile-" + id].firstMatch
            if !tile.exists { let more = app.buttons["menu-more"].firstMatch; bring(more, "more", in: menu); tap(more, "more"); sleep(1) }
            bring(tile, "card " + id, in: menu); shot("menu-" + id)
        }
        tap(inFront(buttons("Close")), "Close"); sleep(1)
        openSettings(); shot("settings-100")
        for p in [110, 120, 135] { sizeSlider.choose(p); sleep(1); shot("settings-\(p)") }
        drag(-0.5 * window.height); shot("settings-foot")
        app.terminate()
        launch(textSize: "AccessibilityXXXL")
        let list = openSettings(); shot("large-1")
        sizeSlider.choose(135); sleep(1); shot("large-1-135")
        drag(-0.5 * list.height, in: list); shot("large-2"); drag(-0.7 * list.height, in: list); shot("large-3"); drag(-0.7 * list.height, in: list); shot("large-4")
        app.terminate()
        launch(textSize: "XXXL"); openSettings(); shot("xxxl")
launch(); let part = openSettings(); bring(any("keep-gallery"), "switch", in: part); tap(any("keep-gallery"), "switch"); sleep(1); shot("switch-on")
    }
}
