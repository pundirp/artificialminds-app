import XCTest

/// Drives the gallery and the viewer while the job films the simulator's screen (Testing/viewer-film/server.py serves the pictures): does a picture
/// appear at full strength, or under a pale film (the owner, 22 December 2026)? Runs only when the job gives the port of
/// its picture server on 127.0.0.1, whose larger files come 1.5 s late; it never asks the live site.
@MainActor
final class ViewerFilmTests: XCTestCase {
    private let app = XCUIApplication()

    private func launch() throws {
        guard let port = ProcessInfo.processInfo.environment["AM_FILM_PORT"].flatMap(UInt16.init) else {
            throw XCTSkip("no picture server (TEST_RUNNER_AM_FILM_PORT)")
        }
        continueAfterFailure = false
        app.launchArguments = ["-uiTesting", "-uiTestingFreshFolder", "-uiTestingForgetPlace", "-uiTestingSiteAt", String(port), "-introDismissed", "YES", "-latestLastVisit", ""]
        app.launch()
        let gallery = app.tabBars.buttons["Gallery"].firstMatch
        XCTAssertTrue(gallery.waitForExistence(timeout: 30))
        sleep(2)
        gallery.tap()
        XCTAssertTrue(app.buttons["gallery-today"].firstMatch.waitForExistence(timeout: 10))
    }

    /// Opens a picture and goes on by arrow and by swipe, resting 4 s at each.
    func testFilmViewer() throws {
        try launch()
        sleep(3)
        app.buttons["gallery-today"].firstMatch.tap()
        sleep(5)
        // Back from Today's picture, which can be the last; four by the arrow, three by a swipe.
        let back = app.buttons.matching(NSPredicate(format: "label MATCHES '(Previous|Next) picture, .*'")).element(boundBy: 0)
        for _ in 0..<4 { back.tap(); sleep(4) }
        for _ in 0..<3 {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0.35))
                .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.35)))
            sleep(4)
        }
    }

    /// The pictures of Latest and of the menu, as each first opens.
    func testFilmTabs() throws {
        try launch()
        sleep(2)
        app.tabBars.buttons["Latest"].firstMatch.tap()
        sleep(3)
        app.swipeUp(velocity: .fast); sleep(3)
        app.tabBars.buttons["Experiments"].firstMatch.tap()
        sleep(3)
        app.buttons["Menu"].firstMatch.tap()
        sleep(4)
    }

    /// Scrolls the grid to rest ten times.
    func testFilmGrid() throws {
        try launch()
        sleep(3)
        for _ in 0..<10 { app.swipeUp(velocity: .fast); sleep(2) }
    }
}
