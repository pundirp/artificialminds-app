import XCTest
import UIKit

/// Step 7 firstrun, row S7-firstrun-03: Settings > Privacy policy and About Artificial Minds after a fresh install,
/// opened again and again, online and then offline. A page counts as blank when the reader shows no word of the page
/// after 20 s. No launch argument except -uiTestingOffline on the offline launch. Runs on a freshly erased simulator.
final class S7FPagesTests: S7FBase {

    /// Words of the page inside the web view (the reader's own bar is native and is not counted).
    func pageWords() -> Int {
        app.webViews.firstMatch.exists ? app.webViews.firstMatch.staticTexts.count : -1
    }

    func openSettings() {
        let done = app.buttons["Done"].firstMatch
        if done.exists && done.isHittable { return }
        tapIt(app.buttons["Settings"].firstMatch, "Settings")
        sleep(2)
    }

    /// Opens one Settings row, samples the page at 1, 2, 3, 5, 8, 12 and 20 s, logs a verdict line, goes back.
    func tryRow(_ row: String, _ label: String) {
        openSettings()
        let r = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", row)).firstMatch
        guard r.waitForExistence(timeout: 4) else { say("PAGES \(label) row '\(row)' not found"); shot(label + "-no-row"); return }
        mark(label, 21, cap: 10)
        let t0 = Date()
        if r.isHittable { r.tap() } else { tapAt(r.frame) }
        let tapped = Date().timeIntervalSince(t0)
        var firstWords = -1.0
        var samples: [String] = []
        for at in [1.0, 2.0, 3.0, 5.0, 8.0, 12.0, 20.0] {
            let wait = at - Date().timeIntervalSince(t0)
            if wait > 0 { usleep(UInt32(wait * 1_000_000)) }
            let n = pageWords()
            samples.append("\(Int(at))s:\(n)")
            if n > 0 && firstWords < 0 { firstWords = Date().timeIntervalSince(t0) }
            if at == 2 || at == 8 || at == 20 { shot(label + "-at-\(Int(at))s") }
        }
        let spin = app.activityIndicators.firstMatch.exists
        say("PAGES \(label) row='\(row)' tapReturned=\(String(format: "%.2f", tapped)) firstWordsBy=\(String(format: "%.1f", firstWords)) blankAt20=\(firstWords < 0 ? "YES" : "no") spinner=\(spin) samples=\(samples.joined(separator: ","))")
        texts(label + "-at-20s")
        readerBack(label + "-back", 4)
        sleep(1)
    }

    func cycle(_ tag: String) {
        tryRow("Privacy policy", "\(tag)-privacy-1")
        tryRow("About Artificial Minds", "\(tag)-about-1")
        tryRow("Privacy policy", "\(tag)-privacy-2")
        tryRow("About Artificial Minds", "\(tag)-about-2")
    }

    func quitAndLaunch(_ args: [String], _ label: String) {
        XCUIDevice.shared.press(.home)
        sleep(3)
        app.terminate()
        sleep(2)
        app.launchArguments = args
        mark(label, 30, cap: 6)
        app.launch()
        sleep(28)
        shot(label)
    }

    func test_p01_FreshInstall() {
        executionTimeAllowance = 900
        mark("p-launch", 30, cap: 6)
        app.launch()
        // Home first, as the owner would see it, then straight to Settings: the first page opened by the app.
        sleep(28)
        shot("p-home")
        say("PAGES fresh install: Home shown, Settings next (no essay opened before)")
        cycle("online-fresh")
        quitAndLaunch([], "p-relaunch")
        cycle("online-relaunch")
        quitAndLaunch(["-uiTestingOffline"], "p-offline-launch")
        cycle("offline")
    }
}
