import XCTest

/// Step 6 ipads, run 1: the smoke run (three labelled pictures, one screen recording) and probes of what the simulator
/// offers: windowed sizes, Stage Manager, Slide Over, a real network cut, a widget on the Home Screen.
final class S6ISmokeTests: S6IBase {
    func testSmoke() {
        recStart("smoke")
        mark("smoke-launch")
        let t0 = Date()
        app.launch()
        say("launched (no argument) in \(String(format: "%.2f", Date().timeIntervalSince(t0))) s")
        shot("launch-plus-0s", stats: true)
        sleep(3)
        shot("launch-plus-3s", stats: true)
        sleep(5)
        shot("launch-plus-8s", stats: true)
        recStop("smoke")
        say("evidence buttons=\(app.buttons.count) staticTexts=\(app.staticTexts.count) window=\(app.windows.firstMatch.frame)")
    }
}

final class S6IProbeTests: S6ISettingsBase {
    func windowNote(_ step: String) {
        let w = app.windows.firstMatch
        say("window \(step): \(w.exists ? "\(w.frame)" : "none") screen=\(XCUIScreen.main.screenshot().image.size)")
    }

    func springNote(_ step: String) {
        let sb = springboard
        var s: [String] = []
        for b in sb.buttons.allElementsBoundByIndex.prefix(60) where b.exists {
            s.append("button '\(b.label)' id='\(b.identifier)' \(b.frame)")
        }
        for b in sb.otherElements.allElementsBoundByIndex.prefix(40) where b.exists && (b.identifier.count > 0 || b.label.count > 0) {
            s.append("other '\(b.label)' id='\(b.identifier)' \(b.frame)")
        }
        say("springboard \(step)\n" + s.joined(separator: "\n"))
    }

    func testWindowing() {
        setMultitasking("Windowed Apps")
        launch()
        sleep(2)
        shot("windowed-launch")
        windowNote("windowed-launch")
        springNote("windowed")
        let w = app.windows.firstMatch.frame
        // Drag the window's bottom right corner to the left and up: a narrower window, as the old Split View widths.
        for (i, target) in [CGFloat(375), 507, 678].enumerated() {
            let f = app.windows.firstMatch.frame
            let sbc = springboard.coordinate(withNormalizedOffset: .zero)
            let from = sbc.withOffset(CGVector(dx: f.maxX - 6, dy: f.maxY - 6))
            let to = sbc.withOffset(CGVector(dx: f.minX + target, dy: f.maxY - 6))
            from.press(forDuration: 0.6, thenDragTo: to, withVelocity: .slow, thenHoldForDuration: 0.5)
            sleep(2)
            shot("windowed-resize-\(i)-to-\(Int(target))")
            windowNote("resize-\(i)")
        }
        _ = w
        // The window's controls at its top left: a long press, then what the system lists.
        let f = app.windows.firstMatch.frame
        springboard.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: f.minX + 22, dy: f.minY + 14)).press(forDuration: 1.2)
        sleep(2)
        shot("windowed-controls-pressed")
        springNote("controls")
        let slide = springboard.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS[c] 'Slide Over'")).firstMatch
        say("slide over item: \(slide.exists) \(slide.exists ? "\(slide.frame)" : "")")
        if slide.exists && slide.isHittable { slide.tap(); sleep(2); shot("slide-over"); windowNote("slide-over") }
        app.terminate()

        setMultitasking("Stage Manager")
        launch()
        sleep(2)
        shot("stage-manager-launch")
        windowNote("stage")
        springNote("stage")
        app.terminate()
        setMultitasking("Full Screen Apps")
    }

    func testNetCut() {
        launch()
        sleep(3)
        look("online-home")
        cutNetwork()
        sleep(6)
        look("cut-home-6s")
        goTab("Latest"); sleep(2); look("cut-latest")
        goTab("Gallery"); sleep(2); shot("cut-gallery")
        sleep(15)
        goTab("Home"); sleep(2); look("cut-home-25s")
        restoreNetwork()
        sleep(10)
        look("restored-home-10s")
        traceTail("net", "app-trace", lines: 20)
    }

    func testHomeWidget() {
        launch()
        sleep(15)
        app.terminate()
        XCUIDevice.shared.press(.home); sleep(2)
        let sb = springboard
        sb.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.55)).press(forDuration: 2.0); sleep(2)
        shot("w-jiggle")
        let edit = sb.buttons.matching(NSPredicate(format: "label == 'Edit'")).firstMatch
        if edit.waitForExistence(timeout: 3) { edit.tap(); sleep(2) }
        shot("w-edit-menu")
        let add = sb.buttons.matching(NSPredicate(format: "label CONTAINS 'Add Widget' OR label == 'Widgets'")).firstMatch
        if add.waitForExistence(timeout: 3) { add.tap(); sleep(3) } else {
            let m = sb.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Widget'")).firstMatch
            if m.exists { m.tap(); sleep(3) }
        }
        shot("w-gallery")
        let field = sb.searchFields.firstMatch
        if field.exists { field.tap(); field.typeText("Artificial"); sleep(2) }
        shot("w-searched")
        let cell = sb.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Artificial Minds'")).firstMatch
        if cell.exists { cell.tap(); sleep(3) } else { say("no Artificial Minds item"); springNote("gallery") }
        shot("w-sizes")
        let addB = sb.buttons.matching(NSPredicate(format: "label CONTAINS 'Add Widget'")).firstMatch
        if addB.waitForExistence(timeout: 4) { addB.tap(); sleep(3) } else { say("no Add Widget button") }
        shot("w-added")
        let done = sb.buttons["Done"].firstMatch
        if done.waitForExistence(timeout: 3) { done.tap() } else { XCUIDevice.shared.press(.home) }
        sleep(10)
        shot("w-home-10s")
        let w = sb.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS[c] 'Artificial Minds' OR label CONTAINS[c] 'picture' OR identifier CONTAINS[c] 'widget'"))
        var tapped = false
        for i in 0..<min(w.count, 10) where !tapped {
            let e = w.element(boundBy: i)
            say("widget candidate '\(e.label)' id='\(e.identifier)' \(e.frame)")
            if e.isHittable && e.frame.width > 100 && e.frame.height > 100 {
                recStart("widget")
                mark("widget-tap")
                e.tap(); tapped = true
                _ = burst("widget-tap", seconds: 4, saveAt: [0.2, 0.6, 1.2, 2.5, 3.8])
                recStop("widget")
            }
        }
        if !tapped { say("no widget found to tap"); springNote("home") }
        shot("w-after")
        say("viewer up: \(any("viewer-close").exists)")
    }
}
