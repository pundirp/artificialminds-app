import XCTest
import UIKit

/// Blind tester A: one journey over every kind of screen, run once per text size and once with the system's
/// accessibility settings and Dark appearance (the workflow sets them; this records what the app shows).
final class BlindAQuickTests: BlindABase {

    func both(_ name: String, auditToo: Bool = true) {
        shot(name)
        if auditToo { audit(name) }
        rotate(.landscapeLeft)
        shot(name + "-landscape")
        rotate(.portrait)
    }

    /// The screens the full journey reaches last: experiment, viewer, search, settings.
    func testQuickRest() {
        launch()
        sleep(3)
        // An experiment.
        tab("Experiments").tap(); sleep(1)
        if scrollAndTap("Human or Machine") {
            sleep(6); both("experiment")
            web.swipeUp(velocity: .slow); sleep(1); shot("experiment-scrolled")
            let close = app.buttons["Close"].firstMatch
            if close.exists { close.tap(); sleep(2) }
        }

        // The viewer: Today's picture, its note and its menu, then the Save alert.
        tab("Gallery").tap(); sleep(2)
        for _ in 0..<4 { app.swipeDown(velocity: .fast) }
        let today = app.buttons["gallery-today"].firstMatch
        if today.waitForExistence(timeout: 5) {
            today.tap(); sleep(3); both("viewer")
            let info = app.buttons["About this picture"].firstMatch
            if info.exists { info.tap(); sleep(1); both("viewer-info", auditToo: false); info.tap() }
            let more = app.buttons["More"].firstMatch
            if more.exists {
                more.tap(); sleep(1); shot("viewer-more")
                let save = app.buttons["Save to Photos"].firstMatch
                if save.exists { save.tap(); sleep(3); shot("viewer-save-alert")
                    let alert = springboard.alerts.firstMatch
                    if alert.exists { note("save-alert", alert.debugDescription)
                        let allow = alert.buttons.matching(NSPredicate(format: "label CONTAINS 'Allow' AND NOT (label CONTAINS 'Don')")).firstMatch
                        if allow.exists { allow.tap() } }
                    sleep(2); shot("viewer-after-save") }
            }
            app.buttons["Close"].firstMatch.tap(); sleep(2)
        }

        // Search with the keyboard up.
        app.buttons["Search"].firstMatch.tap(); sleep(2)
        let field = app.textFields["search-field"]
        if field.waitForExistence(timeout: 5) {
            field.tap(); sleep(1); shot("search-keyboard")
            field.typeText("mind"); sleep(2); both("search-results")
            field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 4) + "zqxjvw"); sleep(2); shot("search-zero")
            let done = app.buttons["Done"].firstMatch
            if done.exists { done.tap(); sleep(1) }
        }

        // Settings.
        app.buttons["Settings"].firstMatch.tap(); sleep(2)
        both("settings"); tree("settings")
        app.swipeUp(velocity: .slow); sleep(1); shot("settings-scrolled")
        let done = app.buttons["Done"].firstMatch
        if done.exists { done.tap(); sleep(1) }
        shot("final")
    }

    func testQuickJourney() {
        launch()
        sleep(animated ? 6 : 3)
        both("home")
        tree("home")
        if animated { for i in 0..<4 { shot("home-anim-\(i)"); usleep(700_000) } }
        // A card opened.
        if scrollAndTap("Who Killed Aldous Finch", max: 10) { sleep(2); both("home-card6", auditToo: false)
            if animated { for i in 0..<4 { shot("home-card6-anim-\(i)"); usleep(700_000) } } }
        if scrollAndTap("Same Camera", max: 10) { sleep(2); shot("home-card10") }
        _ = scrollToEnd(15, on: app); shot("home-end")

        tab("Latest").tap(); sleep(3); both("latest"); tree("latest")
        app.swipeUp(velocity: .slow); app.swipeUp(velocity: .slow); sleep(1); shot("latest-scrolled")
        tab("Gallery").tap(); sleep(3); both("gallery")
        app.swipeUp(velocity: .slow); app.swipeUp(velocity: .slow); sleep(1); shot("gallery-scrolled")
        tab("Experiments").tap(); sleep(3); both("experiments"); tree("experiments")

        // Reader: an essay with chapters.
        if openFromLatest("Can Artificial Minds Feel") {
            usleep(300_000); shot("reader-cover")
            waitShown(); both("reader")
            for _ in 0..<3 { web.swipeUp(velocity: .slow) }
            sleep(1); shot("reader-scrolled")
            if openContents() {
                both("reader-contents", auditToo: true)
                let rows = contentsRows()
                note("contents-rows", rows.joined(separator: "\n"))
                if rows.count > 1, tapContentsRow(rows[rows.count / 2]) { sleep(2); shot("reader-chapter") }
                else { pullDown(fromY: 0.35) }
            }
            let more = app.buttons["More"].firstMatch
            if !(more.exists && more.isHittable) { web.swipeDown(velocity: .slow); sleep(1) }
            if more.exists && more.isHittable { more.tap(); sleep(1); shot("reader-more-menu"); app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.9)).tap(); sleep(1) }
            let share = app.buttons["Share"].firstMatch
            if share.exists && share.isHittable { share.tap(); sleep(3); shot("reader-share"); dismissShareSheet() }
            readerBack()
        }
        // A story's page, for the web content's look.
        if openFromLatest("Who Killed Aldous Finch") { waitShown(); shot("story"); web.swipeUp(velocity: .slow); web.swipeUp(velocity: .slow); sleep(1); shot("story-scrolled"); readerBack() }

        // An experiment.
        tab("Experiments").tap(); sleep(1)
        if scrollAndTap("Human or Machine") {
            sleep(6); both("experiment")
            web.swipeUp(velocity: .slow); sleep(1); shot("experiment-scrolled")
            let close = app.buttons["Close"].firstMatch
            if close.exists { close.tap(); sleep(2) }
        }

        // The viewer: Today's picture, its note and its menu, then the Save alert.
        tab("Gallery").tap(); sleep(2)
        for _ in 0..<4 { app.swipeDown(velocity: .fast) }
        let today = app.buttons["gallery-today"].firstMatch
        if today.waitForExistence(timeout: 5) {
            today.tap(); sleep(3); both("viewer")
            let info = app.buttons["About this picture"].firstMatch
            if info.exists { info.tap(); sleep(1); both("viewer-info", auditToo: false); info.tap() }
            let more = app.buttons["More"].firstMatch
            if more.exists {
                more.tap(); sleep(1); shot("viewer-more")
                let save = app.buttons["Save to Photos"].firstMatch
                if save.exists { save.tap(); sleep(3); shot("viewer-save-alert")
                    let alert = springboard.alerts.firstMatch
                    if alert.exists { note("save-alert", alert.debugDescription)
                        let allow = alert.buttons.matching(NSPredicate(format: "label CONTAINS 'Allow' AND NOT (label CONTAINS 'Don')")).firstMatch
                        if allow.exists { allow.tap() } }
                    sleep(2); shot("viewer-after-save") }
            }
            app.buttons["Close"].firstMatch.tap(); sleep(2)
        }

        // Search with the keyboard up.
        app.buttons["Search"].firstMatch.tap(); sleep(2)
        let field = app.textFields["search-field"]
        if field.waitForExistence(timeout: 5) {
            field.tap(); sleep(1); shot("search-keyboard")
            field.typeText("mind"); sleep(2); both("search-results")
            field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 4) + "zqxjvw"); sleep(2); shot("search-zero")
            let done = app.buttons["Done"].firstMatch
            if done.exists { done.tap(); sleep(1) }
        }

        // Settings.
        app.buttons["Settings"].firstMatch.tap(); sleep(2)
        both("settings"); tree("settings")
        app.swipeUp(velocity: .slow); sleep(1); shot("settings-scrolled")
        let done = app.buttons["Done"].firstMatch
        if done.exists { done.tap(); sleep(1) }
        shot("final")
    }
}
