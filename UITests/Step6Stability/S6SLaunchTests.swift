import XCTest

/// Step 6 stability (Part F): launch and quit fifty times, and the iPad idle-crash hunt.
final class S6SLaunchTests: S6SBase {

    /// Fifty launches and quits. Launches 1 to 25 as the owner has the app (no argument, animations on, the app comes
    /// back where it was: Home), 26 to 50 under -uiTesting. Each line: the seconds launch() took, then the seconds until
    /// Home's first band is on the screen and hittable ("first screen complete"), measured from before launch().
    func testLaunchQuit50() {
        var times: [Double] = []
        for i in 1...50 {
            if Date().timeIntervalSince(S6SBase.started) > 11 * 60 { say("STOP launches at i=\(i): the pass's time is nearly out"); break }
            let args: [String] = i <= 25 ? [] : ["-uiTesting"]
            let t0 = Date()
            let tl = launchApp(args)
            let th = secondsToHome(60)
            let total = th < 0 ? th : Date().timeIntervalSince(t0)
            if th >= 0 { times.append(total) }
            say("launch i=\(i) args=\(args.isEmpty ? "none" : args.joined(separator: ",")) launch_s=\(String(format: "%.2f", tl)) home_complete_s=\(String(format: "%.2f", total)) state=\(app.state.rawValue)")
            if th < 0 { say("FAIL launch i=\(i) no Home (code \(th))"); shot("launch-\(i)-no-home"); host("crashes") }
            if i == 1 || i == 2 || i == 25 || i == 26 || i % 10 == 0 { usleep(500_000); shot("launch-\(i)-home") }
            if i % 10 == 0 { memory("launch-\(i)") }
            app.terminate()
            usleep(300_000)
        }
        let s = times.sorted()
        if !s.isEmpty {
            say("SUMMARY launches ok=\(s.count)/50 min=\(String(format: "%.2f", s.first!)) median=\(String(format: "%.2f", s[s.count / 2])) p90=\(String(format: "%.2f", s[min(s.count - 1, s.count * 9 / 10)])) max=\(String(format: "%.2f", s.last!))")
        }
    }

    /// The iPad idle-crash hunt: fifty launches, each left untouched on Home for 30 s while the app refreshes its
    /// index online, checked every 5 s. Launches 1 to 10 with -uiTesting -uiTestingFreshFolder (an empty data folder,
    /// so every launch fetches and refreshes), 11 to 30 with -uiTesting, 31 to 50 with no argument (the owner's app).
    func testIdleHunt50() {
        var crashes = 0
        for i in 1...50 {
            if Date().timeIntervalSince(S6SBase.started) > 46 * 60 { say("STOP idle hunt at i=\(i): the job's time is nearly out"); break }
            let args: [String] = i <= 10 ? ["-uiTesting", "-uiTestingFreshFolder"] : (i <= 30 ? ["-uiTesting"] : [])
            let t0 = Date()
            let tl = launchApp(args)
            let th = secondsToHome(60)
            say("idle i=\(i) args=\(args.isEmpty ? "none" : args.joined(separator: ",")) launch_s=\(String(format: "%.2f", tl)) home_s=\(String(format: "%.2f", th < 0 ? th : Date().timeIntervalSince(t0)))")
            var died = false
            for k in 1...6 {
                sleep(5)
                if app.state != .runningForeground {
                    crashes += 1; died = true
                    say("CRASH idle i=\(i) after \(k * 5) s on Home, state \(app.state.rawValue)")
                    shot("idle-\(i)-crash-\(k * 5)s")
                    host("crashes")
                    break
                }
            }
            if !died {
                let tr = app.staticTexts["app-trace"].firstMatch
                if tr.exists { say("idle i=\(i) trace-tail " + String(tr.label.suffix(300)).replacingOccurrences(of: "\n", with: " / ")) }
                if i <= 3 || i % 5 == 0 { shot("idle-\(i)-after-30s") }
                if i % 10 == 0 { memory("idle-\(i)") }
            }
            app.terminate()
            usleep(500_000)
        }
        say("SUMMARY idle-hunt crashes=\(crashes)/50")
        host("crashes")
    }
}
