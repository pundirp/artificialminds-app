import XCTest
import UIKit

/// Step 4 tester iphones: the second set of journeys (network, keys, widget and Spotlight, the reader at large text).
final class S4ITests2: S4IBase3 {

    // MARK: Network failure states on a phone (C-03, C-04, C-08, C-07); the site is cut on the Mac by host.sh

    func offlineLine() -> String {
        let l = app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] 'connection'")).allElementsBoundByIndex
        return l.isEmpty ? "no connection line" : l.map { "'\($0.label)' \($0.frame)" }.joined(separator: "; ")
    }

    func testN1_Network() {
        // C-04: the first visit with the site cut, Try again while cut, then with the site back.
        note("N-net-off", host("net-off"))
        app.launchArguments += ["-uiTestingFirstLaunch"]
        app.launch()
        shotsOver("C04-first-visit-cut", [2, 6, 12])
        screenTexts("C04-first-visit-cut")
        var t = app.buttons["Try again"].firstMatch
        if t.waitForExistence(timeout: 5) {
            let before = screenPNG()
            t.tap()
            shotsOver("C04-tryagain-cut", [0.3, 1, 4])
            note("C04-tryagain-cut-diff", "screen change 0.3 to 4 s after Try again: \(diff(before, screenPNG()))")
            screenTexts("C04-tryagain-cut")
        } else { note("C04-no-tryagain", "") }
        note("N-net-on-1", host("net-on"))
        sleep(5)
        t = app.buttons["Try again"].firstMatch
        if t.exists && t.isHittable {
            t.tap()
            shotsOver("C04-tryagain-back", [1, 4, 10, 20, 35])
            screenTexts("C04-tryagain-back")
            note("C04-home", "Home tab \(tab("Home").exists) Latest \(tab("Latest").exists)")
        }
        app.terminate()

        // The control for C-04: the same first visit started again with the site back. Then C-03: in that build
        // nothing is bundled, so a piece never opened needs the site; it is opened with the site cut, then back.
        app.launch()
        let homeCame = tab("Home").waitForExistence(timeout: 40)
        shot("C04-control-relaunch")
        note("C04-control", "a new first visit with the site back: Home tab within 40 s \(homeCame)")
        screenTexts("C04-control")
        closeIntro()
        if homeCame {
            note("N-net-off-2", host("net-off"))
            sleep(2)
            let title = "Folding a Protein"
            if openFromLatest(title) {
                shotsOver("C03-cut-open", [1, 4, 10, 20])
                state("C03-cut-open")
                screenTexts("C03-cut-open")
                let alert = app.alerts.firstMatch
                if alert.exists { note("C03-cut-alert", alert.label + " | " + alert.buttons.allElementsBoundByIndex.map { $0.label }.joined(separator: ", ")); alert.buttons.firstMatch.tap(); sleep(1) }
                if app.buttons["Back"].firstMatch.exists { readerBack() }
            } else { note("C03-no-row", title) }
            tab("Home").tap(); sleep(2); shot("C08-home-cut"); note("C08-home-line", offlineLine())
            tab("Latest").tap(); sleep(2); shot("C08-latest-cut"); note("C08-latest-line", offlineLine())
            tab("Gallery").tap(); sleep(3); shot("C08-gallery-cut"); note("C08-gallery-line", offlineLine())
            tab("Home").tap(); sleep(1)
            note("N-net-on-2", host("net-on"))
            sleep(8)
            shot("C08-home-site-back"); note("C08-home-site-back-line", offlineLine())
            if openFromLatest(title) {
                let t0 = Date()
                let s2 = readerStates("C03-back", from: t0, timeout: 40)
                note("C03-back-shown", "after the site came back: shown at \(s2) s (-1 = not within 40 s)")
                shotsOver("C03-back-open", [0.5, 3])
                state("C03-back-open")
                screenTexts("C03-back-open")
                let tr = app.buttons["Try again"].firstMatch
                if tr.exists && tr.isHittable {
                    tr.tap()
                    let s3 = readerStates("C03-back-tryagain", from: Date(), timeout: 40)
                    note("C03-back-tryagain", "Try again: shown at \(s3) s")
                    shot("C03-back-tryagain")
                }
                if app.buttons["Back"].firstMatch.exists { readerBack() }
            }
        }
        app.terminate()

        // C-08 with the app's own switch for a site that does not answer.
        app.launchArguments = app.launchArguments.filter { $0 != "-uiTestingFirstLaunch" } + ["-uiTestingSiteDown"]
        launch()
        sleep(4)
        shot("C08-sitedown-home"); note("C08-sitedown-home-line", offlineLine())
        closeIntro()
        tab("Latest").tap(); sleep(2); shot("C08-sitedown-latest"); note("C08-sitedown-latest-line", offlineLine())
    }

    // MARK: Keys on a hardware keyboard (B-07, R2-B-03, B-24, B-26), on a phone

    func pictureId() -> String {
        let p = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'viewer-picture-'")).allElementsBoundByIndex
        return p.filter { $0.frame.minX >= 0 && $0.frame.minX < screenSize().width }.map { $0.identifier }.joined(separator: ",")
    }

    func testB1_Keys() {
        launch()
        closeIntro()
        if openToday() {
            sleep(2)
            let a = pictureId(); shot("B07-viewer")
            app.typeKey(XCUIKeyboardKey.rightArrow, modifierFlags: []); sleep(2)
            let b = pictureId(); shot("B07-after-right")
            app.typeKey(XCUIKeyboardKey.leftArrow, modifierFlags: []); sleep(2)
            let c = pictureId()
            note("B07-arrows", "before '\(a)' after Right '\(b)' after Left '\(c)'")
            app.typeKey(XCUIKeyboardKey.escape, modifierFlags: []); sleep(2)
            shot("B07-after-escape")
            note("B07-escape", "viewer-close still there: \(app.buttons["viewer-close"].firstMatch.exists)")
            let vc = app.buttons["viewer-close"].firstMatch
            if vc.exists && vc.isHittable { vc.tap(); sleep(1) }
        }
        if openFromLatest(lawTitle) {
            waitShown(30)
            let more = app.buttons["More"].firstMatch
            if !(more.exists && more.isHittable) { dragExact(from: 0.4, to: 0.55); sleep(1) }
            if more.exists && more.isHittable {
                more.tap(); sleep(1); shot("R2B03-more-open")
                note("R2B03-open", "Larger shown \(app.buttons["Larger"].firstMatch.exists); keyboard \(keyboardUp())")
                app.typeKey(XCUIKeyboardKey.escape, modifierFlags: []); sleep(1); shot("R2B03-after-escape")
                note("R2B03-escape", "Larger still shown after Escape: \(app.buttons["Larger"].firstMatch.exists)")
                if app.buttons["Larger"].firstMatch.exists {
                    app.typeKey(XCUIKeyboardKey.space, modifierFlags: []); sleep(1); shot("R2B03-after-space")
                    note("R2B03-space", "Larger still shown after Space: \(app.buttons["Larger"].firstMatch.exists)")
                    pt(0.5, 0.92).tap(); sleep(1)
                }
            }
            readerBack()
        }
        openSheet("Search")
        let f = searchField()
        if f.waitForExistence(timeout: 5) {
            f.tap(); sleep(2); shot("B26-search-focused")
            let chips = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS[c] 'AutoFill' OR label CONTAINS[c] 'Passwords'")).allElementsBoundByIndex
            note("B26-autofill", "AutoFill items: " + chips.map { "'\($0.label)' \($0.frame)" }.joined(separator: "; ") + "\nkeyboard \(keyboardUp())")
            f.typeText("finch\n"); sleep(2); shot("B24-after-return")
            note("B24-return", "keyboard after Return: \(keyboardUp()); rows \(searchRows().count)")
        }
        let d = app.buttons["Done"].firstMatch
        if d.exists && d.isHittable { d.tap(); sleep(1) }
    }

    // MARK: The widget on the home screen and Spotlight (R2-C-12, R2-C-13; Spotlight a known limit)

    func spotlight(_ query: String, label: String) {
        app.terminate(); sleep(1)
        XCUIDevice.shared.press(.home); sleep(1)
        springboard.swipeDown(); sleep(2)
        let f = springboard.searchFields.firstMatch
        guard f.waitForExistence(timeout: 5) else { shot("\(label)-no-field"); note("\(label)-no-field", ""); return }
        f.tap(); f.typeText(query); sleep(4)
        shot("\(label)-results")
        let hit = springboard.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS[c] %@ AND elementType != %d", query, XCUIElement.ElementType.searchField.rawValue))
        var found: [String] = []
        var tapped = false
        for i in 0..<min(hit.count, 6) {
            let e = hit.element(boundBy: i)
            found.append("'\(e.label)' \(e.frame)")
            if !tapped && e.isHittable && e.frame.minY > 120 { e.tap(); tapped = true }
        }
        note("\(label)-hits", found.joined(separator: "\n") + "\ntapped \(tapped)")
        if tapped { sleep(3); shot("\(label)-opened-3s"); sleep(5); shot("\(label)-opened-8s"); state("\(label)-opened") }
    }

    func testW1_Widget() {
        launch()
        closeIntro()
        sleep(20)
        spotlight("Who Killed Aldous Finch", label: "spot-essay")
        app.terminate()
        XCUIDevice.shared.press(.home); sleep(2)
        springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6)).press(forDuration: 2.0); sleep(2)
        shot("w-jiggle")
        let edit = springboard.buttons.matching(NSPredicate(format: "label == 'Edit'")).firstMatch
        if edit.waitForExistence(timeout: 3) { edit.tap(); sleep(2) }
        let add = springboard.buttons.matching(NSPredicate(format: "label CONTAINS 'Add Widget' OR label == 'Widgets'")).firstMatch
        if add.waitForExistence(timeout: 3) { add.tap(); sleep(3) } else {
            let m = springboard.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Widget'")).firstMatch
            if m.exists { m.tap(); sleep(3) }
        }
        shot("w-gallery")
        let cell = springboard.cells["Artificial Minds"].firstMatch
        for _ in 0..<4 where !(cell.exists && cell.isHittable) { springboard.swipeUp(velocity: .slow); sleep(1) }
        if cell.exists { cell.tap(); sleep(3) } else { note("w-no-cell", "no Artificial Minds cell") }
        shot("w-sizes")
        let addB = springboard.buttons.matching(NSPredicate(format: "label CONTAINS 'Add Widget'")).firstMatch
        if addB.waitForExistence(timeout: 4) { addB.tap(); sleep(3) } else { note("w-no-add", "no Add Widget button") }
        shot("w-added")
        let done = springboard.buttons["Done"].firstMatch
        if done.waitForExistence(timeout: 3) { done.tap() } else { XCUIDevice.shared.press(.home) }
        sleep(15); shot("w-home-15s")
        sleep(20); shot("w-home-35s")
        let w = springboard.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS[c] 'Artificial Minds' OR label CONTAINS[c] 'picture' OR identifier CONTAINS[c] 'widget'"))
        var tapped = false
        var seen: [String] = []
        for i in 0..<min(w.count, 8) {
            let e = w.element(boundBy: i)
            seen.append("'\(e.label)' id '\(e.identifier)' \(e.frame)")
            if !tapped && e.isHittable && e.frame.width > 100 && e.frame.height > 100 { e.tap(); tapped = true }
        }
        note("w-elements", seen.joined(separator: "\n") + "\ntapped \(tapped)")
        guard tapped else { return }
        sleep(3); shot("w-opened-3s"); sleep(5); shot("w-opened-8s"); state("w-opened")
        note("w-opened-viewer", "viewer-close \(app.buttons["viewer-close"].firstMatch.exists); picture \(pictureId())")
    }
}
