import XCTest

/// Step 6 reviewer: the notes' steps that start outside the app.
/// "5. Widget: touch and hold the Home Screen, tap Edit > Add Widget, search "Artificial Minds", add Today's picture.
/// Open the app once first. Tapping the widget opens that picture."
/// "6. Spotlight: open the app once, then swipe down on the Home Screen and type "Aldous Finch"."
/// The simulator's Spotlight never lists an app's items (brief 4.6), so step 6 is tried and pictured only.
final class S6RSpringboardTests: S6RNav {

    func swipeDownSB() { springboard.swipeUp() }

    func goHomeScreen() {
        XCUIDevice.shared.press(.home); pause(2)
        XCUIDevice.shared.press(.home); pause(1.5)
    }

    func test5_Widget() {
        launchClean("open the app once first")
        pause(4)
        goHomeScreen()
        shot("n5-home-screen")
        // Touch and hold an empty place of the Home Screen.
        springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.62)).press(forDuration: 2.0)
        pause(1.5); shot("n5-after-hold")
        let edit = springboard.buttons.matching(NSPredicate(format: "label == 'Edit' OR label == 'Add Widget' OR identifier == 'edit-button'")).firstMatch
        say("n5: springboard buttons \(springboard.buttons.allElementsBoundByIndex.prefix(14).map { $0.label })")
        guard edit.waitForExistence(timeout: 5) else { say("n5: no Edit button"); goHomeScreen(); return }
        edit.tap(); pause(1.5); shot("n5-edit-menu")
        let add = springboard.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Add Widget'")).firstMatch
        if add.waitForExistence(timeout: 4) { add.tap(); pause(2.5) } else { say("n5: no Add Widget item; items \(springboard.buttons.allElementsBoundByIndex.prefix(10).map { $0.label })") }
        shot("n5-widget-gallery")
        let field = springboard.searchFields.firstMatch
        if field.waitForExistence(timeout: 5) {
            field.tap(); field.typeText("Artificial Minds"); pause(2.5); shot("n5-widget-search")
            let hit = springboard.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS[c] 'Artificial Minds' OR label CONTAINS[c] 'Today'")).allElementsBoundByIndex
            say("n5: widget search hits \(hit.prefix(6).map { "\($0.elementType.rawValue):\($0.label)" })")
            if let h = hit.first(where: { $0.isHittable && $0.elementType != .searchField }) {
                h.tap(); pause(2.5); shot("n5-widget-sizes-1")
                for i in 2...3 { springboard.swipeLeft(); pause(1.5); shot("n5-widget-sizes-\(i)") }
                springboard.swipeRight(); springboard.swipeRight(); pause(1)
                let addW = springboard.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Add Widget'")).firstMatch
                if addW.waitForExistence(timeout: 4) { addW.tap(); pause(3); shot("n5-widget-added") }
                let done = springboard.buttons["Done"].firstMatch
                if done.exists { done.tap(); pause(2) }
                shot("n5-home-screen-with-widget")
                // Tap the widget, found in one snapshot (live queries went stale in run 4): the app's name sits under it.
                let sb = nodes(springboard)
                let named = sb.filter { $0.label.contains("Artificial Minds") || $0.label.contains("Today") }
                say("n5: widget candidates \(named.prefix(8).map { "\($0.type):\($0.label):\($0.frame)" })")
                let big = named.first { $0.frame.width > 100 && $0.frame.height > 100 }
                let under = named.first { $0.frame.width < 200 && $0.frame.height < 40 }
                let point: CGPoint? = big.map { CGPoint(x: $0.frame.midX, y: $0.frame.midY) } ?? under.map { CGPoint(x: $0.frame.midX, y: $0.frame.minY - 70) }
                if let pt = point {
                    springboard.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: pt.x, dy: pt.y)).tap()
                    let inFront = app.wait(for: .runningForeground, timeout: 10)
                    pause(3); shot("n5-after-widget-tap")
                    let pics = nodes().filter { $0.id.hasPrefix("viewer-picture-") }.map { $0.id }
                    say("n5: after the widget tap at \(pt): app in front \(inFront), viewer open \(app.buttons["viewer-close"].exists), picture \(pics.first ?? "none")")
                } else { say("n5: no widget to tap") }
            }
        } else { say("n5: no search field in the widget gallery") }
        app.activate(); pause(1.5)
        if app.buttons["viewer-close"].exists { app.buttons["viewer-close"].tap() }
    }

    func test6_Spotlight() {
        launchClean("open the app once")
        pause(3)
        goHomeScreen()
        springboard.swipeDown(); pause(2)
        shot("n6-after-swipe")
        // The field shows with the keyboard up (run 4 picture), but not as a search field in the tree: type on SpringBoard.
        let field = springboard.descendants(matching: .any).matching(NSPredicate(format: "elementType == %d OR elementType == %d", XCUIElement.ElementType.searchField.rawValue, XCUIElement.ElementType.textField.rawValue)).firstMatch
        say("n6: field in the tree \(field.exists); keyboard \(springboard.keyboards.count)")
        if field.exists { field.tap(); pause(0.5) }
        springboard.typeText("Aldous Finch"); pause(5); shot("n6-spotlight-aldous-finch")
        let hits = nodes(springboard).filter { $0.label.contains("Aldous") || $0.label.contains("Artificial Minds") || $0.label.contains("Finch") }
        say("n6: Spotlight hits \(hits.prefix(10).map { "\($0.type):\($0.label)" })")
        swipeDownSB(); pause(1); shot("n6-spotlight-lower")
        goHomeScreen()
        app.activate()
    }
}

/// "The open card's illustration moves (Reduce Motion stops it)": run with Reduce Motion on (the workflow sets it).
final class S6RMotionTests: S6RNav {
    func testReduceMotionStopsTheCard() {
        launchClean("launch with Reduce Motion")
        closeIntro()
        shot("rm-home")
        var f = frameOf(id: "band-3")
        let h = app.windows.firstMatch.frame.height
        for _ in 0..<6 where f == nil || f!.minY < 120 || f!.minY > h - 200 { if let g = f, g.minY < 120 { swipeDown(1) } else { swipeUp(1) }; f = frameOf(id: "band-3") }
        guard let bf = f else { say("rm: band-3 NOT FOUND"); return }
        tapPoint(CGPoint(x: bf.midX, y: bf.minY + min(30, bf.height / 2))); pause(2.5)
        shot("rm-band-3-open")
        let target = band(3).exists ? band(3) : app.windows.firstMatch
        let m = motion(of: target, "rm open band-3")
        say("rm: with Reduce Motion the open card's illustration moves: \(m > 0.5) (max difference \(String(format: "%.2f", m)))")
        shot("rm-band-3-later")
    }
}
