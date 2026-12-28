import XCTest

/// Scratch, never merge: pictures of the five things, before and after.
final class FiveTests: FingerCase {
    private func keep(_ what: String, _ shot: UIImage? = nil, _ part: CGRect? = nil) {
        let whole = shot ?? XCUIScreen.main.screenshot().image
        var image = whole
        if let part, let cg = whole.cgImage {
            let k = CGFloat(cg.width) / window.width
            if let cut = cg.cropping(to: CGRect(x: part.minX * k, y: part.minY * k, width: part.width * k, height: part.height * k)) { image = UIImage(cgImage: cut) }
        }
        let a = XCTAttachment(image: image, quality: .original)
        a.name = what
        a.lifetime = .keepAlways
        add(a)
        say("PICTURE \(what)")
    }

    func testTheFivePictures() {
        launch(page: Essay.law.path)
        let list = openContents()
        sleep(1)
        keep("1-contents-top")
        drag(-0.6 * list.frame.intersection(window).height, in: list.frame.intersection(window))
        sleep(1)
        keep("1-contents-further")

        launch()
        openEssay(.law)
        openSettings()
        let about = buttons("About Artificial Minds").firstMatch
        bring(about, "About", in: settingsList)
        tap(about, "About")
        goes(any("settings-title"), "Settings")
        articleShown("About")
        sleep(1)
        keep("3-about")
        tap(app.buttons["reader-back"].firstMatch, "the arrow")
        usleep(250_000)
        keep("3-on-the-way-back")
        sleep(2)
        keep("3-one-step-back")
        if any("settings-title").exists { closeSettings() }

        openMenu()
        typeWords("therm", into: app.textFields["menu-field"].firstMatch, "the Menu's field")
        sleep(1)
        keep("4-therm-over-an-article")
        tap(inFront(buttons("Close")), "Close")
        sleep(1)
        showTheBar()
        tap(app.readerLogo, "the logo")
        sleep(2)

        goTo("Gallery")
        for _ in 0..<4 { drag(-0.6 * readable.height, speed: 1200) }
        openMenu()
        sleep(1)
        keep("5-menu-over-the-gallery")
        let row = app.buttons["menu-still-point"].firstMatch
        if row.exists {
            tap(row, "About Still Point")
            sleep(2)
            keep("5-after-the-tap")
        } else { closeMenu() }

        goTo("Home")
        tap(inFront(buttons("Share")), "Share")
        let copy = app.buttons["Copy link"].firstMatch
        appears(copy, "Copy link")
        let f = atRest(copy), part = CGRect(x: f.minX - 8, y: f.minY, width: min(window.width, 420), height: f.height)
        ToolWaits.off()
        let film = watching(after: 2.7) { tap(copy, "Copy link") }
        for (k, shot) in film.enumerated().prefix(36) { keep(String(format: "2-copy-%02d", k), shot, part) }
        keep("2-panel", film[min(film.count - 1, film.count / 2)])
        XCTFail("the pictures are kept")
    }
}
