import XCTest
import UIKit

/// Step 6 stability (Part F): the app killed during a download of the gallery's pictures, and the system's text size,
/// appearance and orientation lock changed while the app is open.
final class S6SConditionsTests: S6SBase {

    private func openSettings() -> Bool {
        let done = app.buttons["Done"].firstMatch
        for _ in 0..<3 {
            if let b = app.buttons.matching(NSPredicate(format: "identifier == 'Settings' OR label == 'Settings'")).allElementsBoundByIndex.first(where: { $0.isHittable }) { b.tap() }
            if done.waitForExistence(timeout: 5) { sleep(1); return true }
        }
        say("note settings did not open")
        return false
    }

    /// The words of the Settings sheet's keep rows and the "On this device now" line, one log line.
    private func keepWords(_ label: String) {
        var parts: [String] = []
        if let root = try? app.snapshot() {
            func walk(_ s: XCUIElementSnapshot) {
                if s.elementType == .staticText || s.elementType == .button {
                    let l = s.label
                    if l.contains("MB") || l.contains("KB") || l.contains("GB") || l.contains("Keep") || l.contains("Kept") || l.contains("Remove")
                        || l.contains("gallery") || l.contains("files") || l.contains("On this device") { parts.append("'\(l)'") }
                }
                for c in s.children { walk(c) }
            }
            walk(root)
        }
        say("keep \(label): " + parts.joined(separator: " | "))
    }

    private func pill(_ word: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label == %@", word)).allElementsBoundByIndex.first(where: { $0.isHittable }) ?? app.buttons[word].firstMatch
    }

    /// Settings > The gallery's pictures > Keep, killed (SIGKILL, as the system or the app switcher does) four seconds
    /// into the download; launched again: the numbers in Settings at once, after 20 s, after Keep finishes, and after
    /// Remove.
    func testKillDuringGalleryDownload() {
        _ = launchApp(["-uiTesting", "-uiTestingFreshFolder", "-uiTestingForgetPlace"])
        _ = secondsToHome(60)
        sleep(3)
        guard openSettings() else { return }
        keepWords("before")
        shot("dl-settings-before")
        let keep = pill("Keep")
        guard keep.exists else { say("FAIL no Keep pill"); shot("dl-no-keep"); return }
        keep.tap()
        for s in [1, 2, 4] {
            sleep(s == 1 ? 1 : UInt32(s / 2))
            let p = app.staticTexts["keep-progress"].firstMatch
            say("dl progress at ~\(s)s: \(p.exists ? p.label : "(no progress line)")")
        }
        keepWords("just-before-kill")
        shot("dl-just-before-kill")
        host("kill9")
        sleep(3)
        say("dl after kill state=\(app.state.rawValue)")
        _ = launchApp(["-uiTesting"])
        _ = secondsToHome(60)
        sleep(2)
        guard openSettings() else { return }
        keepWords("after-relaunch")
        shot("dl-after-relaunch")
        sleep(20)
        keepWords("after-relaunch-20s")
        shot("dl-after-relaunch-20s")
        // Keep again (if offered), up to four minutes for the row to say Kept.
        let again = pill("Keep")
        if again.exists {
            again.tap()
            let t0 = Date()
            var kept = false
            while Date().timeIntervalSince(t0) < 240 {
                sleep(10)
                let p = app.staticTexts["keep-progress"].firstMatch
                if !p.exists && pill("Remove").exists { kept = true; break }
                say("dl keep again at \(Int(Date().timeIntervalSince(t0))) s: \(p.exists ? p.label : "(no progress line)")")
                if !alive("dl-keep-again") { return }
            }
            say("dl keep again finished=\(kept) in \(Int(Date().timeIntervalSince(t0))) s")
        } else { say("dl no Keep offered after the relaunch") }
        keepWords("after-keep-again")
        shot("dl-after-keep-again")
        let remove = pill("Remove")
        if remove.exists {
            remove.tap(); sleep(2)
            // A confirmation, if the app asks one.
            for w in ["Remove", "Delete"] { let b = app.alerts.buttons[w].firstMatch; if b.exists { b.tap(); sleep(2) } }
            sleep(3)
            keepWords("after-remove")
            shot("dl-after-remove")
        }
        memory("dl-end")
    }

    /// One screen through the system's changes made from the Mac while the app is open: the largest accessibility text
    /// size, the smallest, back to the default; dark appearance (the app must stay light), back to light.
    private func systemChanges(_ screen: String) {
        let steps: [(String, String)] = [("content_size accessibility-extra-extra-extra-large", "ax5"),
                                         ("content_size extra-small", "xs"),
                                         ("content_size large", "default"),
                                         ("appearance dark", "dark"),
                                         ("appearance light", "light")]
        for (cmd, tag) in steps {
            host("ui \(cmd)")
            sleep(3)
            shot("sys-\(screen)-\(tag)")
            say("sys \(screen) \(tag) state=\(app.state.rawValue)")
            if !alive("sys-\(screen)-\(tag)") { app.activate(); sleep(2) }
        }
    }

    func testSystemChangesWhileOpen() {
        _ = launchApp(["-uiTesting", "-uiTestingForgetPlace"])
        _ = secondsToHome(60)
        sleep(2)
        systemChanges("home")
        if openFromLatest("Who Killed Aldous Finch") {
            _ = secondsToShown(40)
            for _ in 0..<4 { flickUp(3000); usleep(500_000) }
            sleep(1)
            systemChanges("essay")
            readerBack()
        }
        if openToday() { sleep(2); systemChanges("viewer"); closeViewer() }
        if openSettings() { systemChanges("settings"); app.buttons["Done"].firstMatch.tap(); sleep(1) }
        if openExperiment("The Grammar Trap") { sleep(5); systemChanges("experiment"); closeExperiment() }
        memory("sys-end")
        orientationLock()
    }

    /// The orientation lock from Control Center, while the app is open: locked, the device turned (the app should stay
    /// upright), unlocked again.
    private func orientationLock() {
        let sb = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let cc = XCUIApplication(bundleIdentifier: "com.apple.controlcenter")
        func openCC() {
            let w = app.windows.firstMatch.frame
            let s = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: w.width - 30, dy: 2))
            s.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: w.width - 30, dy: w.height * 0.6)))
            sleep(2)
        }
        func lockButton() -> XCUIElement? {
            for a in [cc, sb] {
                let q = a.descendants(matching: .any).matching(NSPredicate(format: "identifier CONTAINS[c] 'orientation' OR label CONTAINS[c] 'orientation'"))
                if q.firstMatch.exists { return q.firstMatch }
            }
            return nil
        }
        tab("Home").tap(); sleep(1)
        openCC()
        shot("lock-control-center")
        guard let b = lockButton() else {
            say("NOTE orientation lock: no Control Center button found (cc state \(cc.state.rawValue)); not testable here")
            XCUIDevice.shared.press(.home); sleep(1); app.activate(); sleep(2)
            return
        }
        say("lock button '\(b.label)' value '\(String(describing: b.value))'")
        b.tap(); sleep(1)
        shot("lock-on")
        say("lock after tap value '\(String(describing: b.value))'")
        app.activate(); sleep(1)
        if app.state != .runningForeground { XCUIDevice.shared.press(.home); sleep(1); app.activate(); sleep(2) }
        XCUIDevice.shared.orientation = .landscapeLeft; sleep(2)
        shot("lock-on-turned")
        say("lock on, turned: window \(app.windows.firstMatch.frame) state=\(app.state.rawValue)")
        XCUIDevice.shared.orientation = .portrait; sleep(1)
        openCC()
        if let b2 = lockButton() { b2.tap(); sleep(1); say("lock off value '\(String(describing: b2.value))'") }
        app.activate(); sleep(1)
        if app.state != .runningForeground { XCUIDevice.shared.press(.home); sleep(1); app.activate(); sleep(2) }
        XCUIDevice.shared.orientation = .landscapeLeft; sleep(2)
        shot("lock-off-turned")
        say("lock off, turned: window \(app.windows.firstMatch.frame)")
        XCUIDevice.shared.orientation = .portrait; sleep(1)
    }
}
