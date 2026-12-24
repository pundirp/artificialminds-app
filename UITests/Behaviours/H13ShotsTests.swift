import XCTest

/// Temporary: every kind of screen after typing and a turn (h13).
final class H13ShotsTests: FingerCase {
    private func shot(_ name: String) {
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot()), o = XCUIDevice.shared.orientation
        let l = app.scrollViews.containing(.button, identifier: "search-group").firstMatch, k = app.keyboards.firstMatch, f = app.textFields["search-field"].firstMatch
        say("\(name) list \(l.exists ? l.frame : .zero) keyboard \(k.exists ? k.frame : .zero) field \(f.exists ? f.frame : .zero) window \(window)")
        a.name = "h13-\(name)-\(o == .landscapeLeft ? "L" : o == .landscapeRight ? "R" : "P")"; a.lifetime = .keepAlways; add(a)
    }
    func testScreens() {
        continueAfterFailure = true
        launch()
        openMenu()
        typeWords("mem", into: app.textFields.firstMatch, "the Menu's field")
        sleep(1); shot("menu-typing")
        tap(inFront(buttons("Close")), "Close")
        sleep(1)
        _ = search(for: "mem")
        sleep(1); shot("search-typing")
        tap(inFront(buttons("Done")), "Done")
        turn(.landscapeLeft)
        openMenu(); shot("menu"); tap(inFront(buttons("Close")), "Close"); sleep(1)
        tap(inFront(buttons("Search")), "Search"); sleep(2); shot("search")
        tap(inFront(buttons("Done")), "Done"); sleep(1)
        goTo("Gallery"); sleep(2); shot("gallery")
        openSettings(); shot("settings"); closeSettings()
        goTo("Latest"); sleep(1); shot("latest")
        openEssay(.finch); sleep(2); shot("reader")
        tap(inFront(buttons("Share")), "Share"); sleep(1); shot("share")
    }
    func testExperiment() {
        continueAfterFailure = true
        launch()
        _ = search(for: "mem")
        tap(inFront(buttons("Done")), "Done")
        turn(.landscapeLeft)
        openExperiment("mirror-search"); sleep(2); shot("experiment")
        turn(.portrait); sleep(1); shot("experiment-up")
    }
    /// The Mirror Search with a keyboard, upright and turned with the keyboard up.
    func testMenuTurnedWithTheKeyboardUp() {
        continueAfterFailure = true
        launch()
        _ = search(for: "mem")
        turn(.landscapeRight); sleep(1); shot("search-typing-turned")
        turn(.portrait); sleep(1); shot("search-typing-turned-back")
        tap(inFront(buttons("Done")), "Done"); sleep(1)
        openMenu(); shot("menu-after")
    }
}
