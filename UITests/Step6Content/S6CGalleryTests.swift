import XCTest

/// Step 6 content, Part H gallery: all 99 pictures in the viewer, in order, each with its title, its place ("N of 99")
/// and its note; the grid scrolled from top to end; today's picture in the gallery and in the widget's preview.
final class S6CGalleryTests: S6CBase {

    /// The picture shown now: the viewer's picture element whose middle is on the screen.
    func shownPicture() -> XCUIElement? {
        let screen = app.windows.firstMatch.frame
        let all = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'viewer-picture-'"))
        for k in 0..<min(all.count, 6) {
            let e = all.element(boundBy: k)
            let f = e.frame
            if f.width > 10, f.midX > screen.minX, f.midX < screen.maxX { return e }
        }
        return nil
    }

    func arrow(_ n: Int) -> XCUIElement { app.buttons["Picture \(n)"].firstMatch }

    /// The title above the picture: the text in curly quotes that is on the screen.
    func shownTitle() -> String {
        let screen = app.windows.firstMatch.frame
        let all = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH '\u{201C}'")).allElementsBoundByIndex
        for e in all where e.frame.midX > screen.minX && e.frame.midX < screen.maxX && e.frame.height > 1 { return e.label }
        return "(none)"
    }

    func shownPlace() -> String {
        let all = app.staticTexts.matching(NSPredicate(format: "label CONTAINS ' of 99' OR label CONTAINS 'of 99'")).allElementsBoundByIndex
        let screen = app.windows.firstMatch.frame
        for e in all where e.frame.midX > screen.minX && e.frame.midX < screen.maxX { return e.label }
        return "(none)"
    }

    func walk99(_ start: String) {
        openAddress("stillpoint/collection.html#\(start)")
        guard any("viewer-close").waitForExistence(timeout: 40) else { say("PIC no viewer"); shot("no-viewer"); return }
        sleep(3)
        var seen: [String] = []
        for k in 1...99 {
            usleep(1_200_000)
            let id = shownPicture()?.identifier.replacingOccurrences(of: "viewer-picture-", with: "") ?? "(none)"
            let title = shownTitle()
            let place = shownPlace()
            let about = any("viewer-about")
            var note = "-"
            if about.exists && about.isHittable {
                about.tap()
                usleep(700_000)
                let n = any("viewer-note")
                note = n.exists ? n.label : "(about, no note text)"
                shot(String(format: "p%02d-%@-note", k, id))
                about.tap()
                usleep(500_000)
            } else {
                shot(String(format: "p%02d-%@-nonote", k, id))
            }
            seen.append(id)
            say("PIC \(k)\t\(id)\t\(title)\t\(place)\t\(note)")
            if k < 99 {
                let next = arrow(k + 1)
                if next.exists && next.isHittable { next.tap() } else {
                    say("PIC \(k) no arrow to \(k + 1); swiping")
                    app.swipeLeft()
                }
            } else {
                say("PIC after 99: arrow 100 exists \(arrow(100).exists)")
            }
        }
        say("PIC SUMMARY seen \(seen.count) distinct \(Set(seen).count)")
    }

    func testG1All99() {
        launch()
        sleep(3)
        walk99("eight-hundred-years-on-one-stone")
    }

    /// The grid: Gallery tab, the collection, top to end; then today's picture and the widget's preview.
    func testG2GridAndToday() {
        launch()
        sleep(3)
        tab("Gallery").tap()
        sleep(4)
        shot("gallery-top")
        let today = app.buttons["gallery-today"].firstMatch
        say("TODAY gallery-today exists \(today.exists) label '\(today.exists ? today.label : "")'")
        tree("gallery", cap: 120, filter: { !$0.contains("Image, ") })
        scrollThrough("grid", maxScreens: 80)
        if today.exists {
            app.swipeDown(velocity: .fast); app.swipeDown(velocity: .fast); app.swipeDown(velocity: .fast)
            sleep(1)
            if today.isHittable { today.tap(); sleep(4)
                say("TODAY viewer picture \(shownPicture()?.identifier ?? "(none)") title \(shownTitle())")
                shot("today-in-viewer")
            }
        }
        app.terminate()
        sleep(2)
        launch(["-uiTesting", "-uiTestingWidgets"], waitHome: false)
        sleep(5)
        shot("widget-preview")
        tree("widgets", cap: 120)
        say("TODAY widget bundle-only \(any("widget-bundle-only").exists ? any("widget-bundle-only").label : "-")")
    }
}
