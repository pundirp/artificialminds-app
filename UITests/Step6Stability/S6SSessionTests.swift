import XCTest
import UIKit

/// Step 6 stability (Part F): one long session of forty pages with the app's memory every five pages, background and
/// foreground a hundred times, the viewer opened and closed fifty times, and rapid rotation during loads.
final class S6SSessionTests: S6SBase {

    private func openPage(_ k: Int) -> (String, Double) {
        let all = essays.map { ("essay", $0) } + experiments.map { ("experiment", $0) }
        let (kind, title) = all[(k - 1) % all.count]
        let t0 = Date()
        if kind == "essay" {
            guard openFromLatest(title) else { return (title, -3) }
            let s = secondsToShown(40)
            for _ in 0..<3 { flickUp(4000); usleep(500_000) }
            return (title, s < 0 ? s : Date().timeIntervalSince(t0))
        } else {
            guard openExperiment(title) else { return (title, -3) }
            let c = app.buttons["Close"].firstMatch
            let ok = c.waitForExistence(timeout: 20)
            sleep(3)
            return (title, ok ? Date().timeIntervalSince(t0) : -1)
        }
    }

    private func leavePage() {
        if app.buttons["Back"].firstMatch.exists { readerBack() } else { closeExperiment() }
        if app.buttons["Back"].firstMatch.exists { readerBack() }
    }

    /// Forty pages, one after another, without a quit: the ten essays and five experiments in turn, each read a few
    /// screens down and left. Memory (footprint, resident size, WebKit's page processes) at the start and every five.
    func testForty() {
        _ = launchApp(["-uiTesting", "-uiTestingForgetPlace"])
        _ = secondsToHome(60)
        sleep(3)
        memory("page-0")
        for k in 1...40 {
            let (title, s) = openPage(k)
            say("page k=\(k) '\(title)' open_s=\(String(format: "%.2f", s)) state=\(app.state.rawValue)")
            if s < 0 { shot("page-\(k)-not-shown") }
            if k % 5 == 0 { shot("page-\(k)"); memory("page-\(k)") }
            if !alive("page-\(k)") { _ = launchApp(["-uiTesting"]); _ = secondsToHome(60); continue }
            leavePage()
        }
        tab("Home").tap()
        sleep(10)
        memory("end-idle-10s")
        shot("forty-end-home")
    }

    private func bgfg(_ label: String) -> Double {
        XCUIDevice.shared.press(.home)
        usleep(1_200_000)
        let t0 = Date()
        app.activate()
        var ok = false
        for _ in 0..<40 { if app.state == .runningForeground { ok = true; break }; usleep(100_000) }
        let s = Date().timeIntervalSince(t0)
        if !ok { _ = alive(label) }
        return ok ? s : -1
    }

    /// A hundred trips to the background and back: 34 in the middle of an essay's load, 33 in the viewer just after a
    /// swipe to the next picture (its picture loading), 33 in an experiment (some just after it was asked for).
    func testBackground100() {
        _ = launchApp(["-uiTesting", "-uiTestingForgetPlace"])
        _ = secondsToHome(60)
        var n = 0, bad = 0
        for i in 1...34 {
            let title = essays[i % essays.count]
            guard openFromLatest(title) else { continue }
            usleep(300_000)
            let s = bgfg("bg-load-\(i)")
            n += 1
            let shown = secondsToShown(30)
            say("bg load i=\(i) '\(title)' fg_s=\(String(format: "%.2f", s)) shown_after_s=\(String(format: "%.2f", shown))")
            if shown < 0 || s < 0 { bad += 1; shot("bg-load-\(i)-not-shown") } else if i % 7 == 0 { shot("bg-load-\(i)") }
            if !alive("bg-load-\(i)") { _ = launchApp(["-uiTesting"]); _ = secondsToHome(60); continue }
            readerBack()
        }
        memory("bg-after-load-phase")
        if openToday() {
            for i in 1...33 {
                app.swipeLeft()
                usleep(300_000)
                let s = bgfg("bg-viewer-\(i)")
                n += 1
                let still = app.buttons["viewer-close"].firstMatch.waitForExistence(timeout: 5)
                say("bg viewer i=\(i) fg_s=\(String(format: "%.2f", s)) viewer_still=\(still)")
                if !still || s < 0 { bad += 1; shot("bg-viewer-\(i)-lost") } else if i % 8 == 0 { usleep(800_000); shot("bg-viewer-\(i)") }
                if !alive("bg-viewer-\(i)") { _ = launchApp(["-uiTesting"]); _ = secondsToHome(60); _ = openToday() }
            }
            closeViewer()
        } else { say("FAIL viewer did not open") }
        memory("bg-after-viewer-phase")
        var i = 0
        for e in experiments {
            guard openExperiment(e) else { continue }
            for j in 1...7 where i < 33 {
                i += 1
                usleep(j == 1 ? 400_000 : 1_500_000)
                let s = bgfg("bg-exp-\(i)")
                n += 1
                let still = app.buttons["Close"].firstMatch.waitForExistence(timeout: 8)
                say("bg experiment i=\(i) '\(e)' fg_s=\(String(format: "%.2f", s)) experiment_still=\(still)")
                if !still || s < 0 { bad += 1; shot("bg-exp-\(i)-lost") } else if j == 4 { sleep(1); shot("bg-exp-\(i)") }
                if !alive("bg-exp-\(i)") { _ = launchApp(["-uiTesting"]); _ = secondsToHome(60); break }
            }
            closeExperiment()
        }
        memory("bg-end")
        say("SUMMARY background trips=\(n) bad=\(bad)")
    }

    /// The gallery's picture buttons on the screen now (not the bars).
    private func galleryPictures() -> [CGRect] {
        guard let root = try? app.snapshot() else { return [] }
        let h = app.windows.firstMatch.frame.height
        var out: [CGRect] = []
        func walk(_ s: XCUIElementSnapshot) {
            if s.elementType == .button, s.frame.width > 40, s.frame.height > 40, s.frame.minY > 140, s.frame.maxY < h - 90,
               !["Home", "Latest", "Gallery", "Experiments", "Settings", "Search"].contains(s.label) { out.append(s.frame) }
            for c in s.children { walk(c) }
        }
        walk(root)
        return out
    }

    /// The viewer opened and closed fifty times, from pictures across the grid.
    func testViewer50() {
        _ = launchApp(["-uiTesting", "-uiTestingForgetPlace"])
        _ = secondsToHome(60)
        tab("Gallery").tap(); sleep(2)
        var opened = 0
        for i in 1...50 {
            if i % 10 == 1 { for _ in 0..<5 { flickDown() }; usleep(500_000); for _ in 0..<(i / 10) { flickUp(3000) }; usleep(800_000) }
            let pics = galleryPictures()
            guard !pics.isEmpty else { say("note no gallery pictures on screen i=\(i)"); shot("viewer-\(i)-no-grid"); flickUp(2000); continue }
            let f = pics[(i * 7) % pics.count]
            let t0 = Date()
            app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: f.midX, dy: f.midY)).tap()
            let ok = app.buttons["viewer-close"].firstMatch.waitForExistence(timeout: 10)
            let to = Date().timeIntervalSince(t0)
            if ok { opened += 1 }
            if i % 10 == 0 || !ok { usleep(800_000); shot("viewer-\(i)-\(ok ? "open" : "not-open")") }
            let t1 = Date()
            closeViewer()
            let gone = !app.buttons["viewer-close"].firstMatch.exists
            say("viewer i=\(i) open=\(ok) open_s=\(String(format: "%.2f", to)) closed=\(gone) close_s=\(String(format: "%.2f", Date().timeIntervalSince(t1)))")
            if !alive("viewer-\(i)") { _ = launchApp(["-uiTesting"]); _ = secondsToHome(60); tab("Gallery").tap(); sleep(2) }
        }
        memory("viewer-50-end")
        shot("viewer-50-end-grid")
        say("SUMMARY viewer opened=\(opened)/50")
    }

    private func spin(_ n: Int, gap: UInt32 = 250_000) {
        let o: [UIDeviceOrientation] = [.landscapeLeft, .portrait, .landscapeRight, .portrait]
        for k in 0..<n { XCUIDevice.shared.orientation = o[k % 4]; usleep(gap) }
    }

    /// Rapid turns while things load: six essays (turned twelve times right after the tap), the viewer (after a swipe),
    /// Home at launch and the gallery's grid while it fills.
    func testRotateDuringLoad() {
        _ = launchApp(["-uiTesting", "-uiTestingForgetPlace"])
        spin(12)
        XCUIDevice.shared.orientation = .portrait
        _ = secondsToHome(60)
        sleep(1); shot("rot-home-after-launch-spin")
        for (i, title) in essays.prefix(6).enumerated() {
            guard openFromLatest(title) else { continue }
            spin(12)
            XCUIDevice.shared.orientation = .landscapeLeft
            let s = secondsToShown(40)
            sleep(1); shot("rot-essay-\(i + 1)-landscape")
            XCUIDevice.shared.orientation = .portrait
            sleep(2); shot("rot-essay-\(i + 1)-portrait")
            say("rotate essay '\(title)' shown_after_spin_s=\(String(format: "%.2f", s)) state=\(app.state.rawValue)")
            if !alive("rot-essay-\(i + 1)") { _ = launchApp(["-uiTesting"]); _ = secondsToHome(60); continue }
            readerBack()
        }
        if openToday() {
            for k in 1...3 {
                app.swipeLeft(); spin(12)
                XCUIDevice.shared.orientation = .portrait
                sleep(2); shot("rot-viewer-\(k)")
                say("rotate viewer k=\(k) still=\(app.buttons["viewer-close"].firstMatch.exists) state=\(app.state.rawValue)")
                _ = alive("rot-viewer-\(k)")
            }
            closeViewer()
        }
        tab("Gallery").tap(); spin(16)
        XCUIDevice.shared.orientation = .portrait
        sleep(2); shot("rot-gallery")
        tab("Home").tap(); spin(16)
        XCUIDevice.shared.orientation = .portrait
        sleep(2); shot("rot-home-end")
        say("rotate end state=\(app.state.rawValue)")
        memory("rotate-end")
    }
}
