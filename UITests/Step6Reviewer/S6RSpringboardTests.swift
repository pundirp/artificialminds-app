import XCTest

/// Step 6 reviewer: the notes' steps that start outside the app.
/// "5. Widget: touch and hold the Home Screen, tap Edit > Add Widget, search "Artificial Minds", add Today's picture.
/// Open the app once first. Tapping the widget opens that picture."
/// "6. Spotlight: open the app once, then swipe down on the Home Screen and type "Aldous Finch"."
/// The simulator's Spotlight never lists an app's items (brief 4.6), so step 6 is tried and pictured only.
final class S6RSpringboardTests: S6RNav {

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
                // Tap the widget.
                let w = springboard.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS[c] 'Today' OR label CONTAINS[c] 'picture' OR label CONTAINS[c] 'Artificial Minds'")).allElementsBoundByIndex
                say("n5: widget candidates \(w.prefix(8).map { "\($0.elementType.rawValue):\($0.label):\($0.frame)" })")
                if let target = w.first(where: { $0.isHittable && $0.frame.width > 100 }) {
                    target.tap()
                    let inFront = app.wait(for: .runningForeground, timeout: 10)
                    pause(2.5); shot("n5-after-widget-tap")
                    let pic = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'viewer-picture-'")).firstMatch
                    say("n5: after the widget tap: app in front \(inFront), viewer open \(app.buttons["viewer-close"].exists), picture \(pic.exists ? pic.identifier : "none")")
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
        springboard.swipeDown(); pause(1.5)
        let field = springboard.searchFields.firstMatch
        if field.waitForExistence(timeout: 5) {
            field.tap(); field.typeText("Aldous Finch"); pause(4); shot("n6-spotlight-aldous-finch")
            let hits = springboard.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS[c] 'Aldous' OR label CONTAINS[c] 'Artificial Minds'")).allElementsBoundByIndex
            say("n6: Spotlight hits \(hits.prefix(8).map { "\($0.elementType.rawValue):\($0.label)" })")
        } else { say("n6: no Spotlight field after the swipe"); shot("n6-no-spotlight") }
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
        let b = band(3)
        for _ in 0..<6 where !(b.exists && b.isHittable) { swipeUp(1) }
        say("rm: closed band-1 motion \(motion(of: band(1), "rm band-1"))")
        guard b.exists else { return }
        b.tap(); pause(2.5); shot("rm-band-3-open")
        let m = motion(of: band(3).exists ? band(3) : app.windows.firstMatch, "rm open band-3")
        say("rm: with Reduce Motion the open card's illustration moves: \(m > 0.5) (max difference \(String(format: "%.2f", m)))")
    }
}
