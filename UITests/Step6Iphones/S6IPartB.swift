import XCTest
import UIKit

/// Step 6 iphones, part B: yesterday's defects F1 to F22 and the iPhone rows, as a user's steps with labelled pictures.
/// Tests named "owner" run without any test argument (the plan sets S6_ANIM=1): the app as the owner sees it.
class S6IPartB: S6IBase3 {

    // MARK: Small tools

    /// Mean brightness (0 to 255) and the shares of near-black and near-white pixels of a screenshot.
    func lumaOf(_ png: Data) -> (luma: Double, dark: Double, white: Double) {
        guard let img = UIImage(data: png)?.cgImage else { return (0, 0, 0) }
        let w = 60, h = 120
        var buf = [UInt8](repeating: 0, count: w * h * 4)
        let ctx = CGContext(data: &buf, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        ctx?.draw(img, in: CGRect(x: 0, y: 0, width: w, height: h))
        var sum = 0.0, dk = 0.0, wh = 0.0
        for i in stride(from: 0, to: buf.count, by: 4) {
            let l = 0.299 * Double(buf[i]) + 0.587 * Double(buf[i + 1]) + 0.114 * Double(buf[i + 2])
            sum += l
            if l < 40 { dk += 1 }
            if l > 235 { wh += 1 }
        }
        let n = Double(w * h)
        return (sum / n, dk / n, wh / n)
    }

    func lumaText(_ png: Data) -> String {
        let l = lumaOf(png)
        return String(format: "brightness %.0f, black %.0f%%, white %.0f%%", l.luma, l.dark * 100, l.white * 100)
    }

    /// Waits until the time since `t0` reaches `t`.
    func waitUntil(_ t0: Date, _ t: Double) {
        let w = t - Date().timeIntervalSince(t0)
        if w > 0 { usleep(UInt32(w * 1_000_000)) }
    }

    /// Shots at these seconds after `t0`.
    func shotsAfter(_ name: String, _ t0: Date, _ times: [Double]) {
        for t in times {
            waitUntil(t0, t)
            shot(name + "-" + String(format: "%.1f", t) + "s")
        }
    }

    func offlineLine() -> String {
        let l = app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] 'connection'")).allElementsBoundByIndex
        return l.isEmpty ? "no connection line" : l.map { "'\($0.label)' \($0.frame)" }.joined(separator: "; ")
    }

    func readerTraceTail(_ filter: [String] = []) -> String {
        let all = app.staticTexts.matching(identifier: "reader-trace").allElementsBoundByIndex
        guard let t = all.last else { return "(no reader-trace)" }
        let lines = t.label.components(separatedBy: "\n")
        let keep = filter.isEmpty ? lines : lines.filter { l in filter.contains { l.localizedCaseInsensitiveContains($0) } }
        return keep.suffix(14).joined(separator: " / ")
    }

    func appTrace() -> String {
        let t = app.staticTexts["app-trace"].firstMatch
        return t.exists ? String(t.label.suffix(1500)) : "(no app-trace)"
    }

    func viewerStatus() -> String {
        guard app.state == .runningForeground else { return "no status (app not in front)" }
        let s = app.staticTexts["viewer-status"].firstMatch
        return s.exists ? "status '\(s.label)'" : "no status"
    }

    func pictureId() -> String {
        guard app.state == .runningForeground else { return "(app not in front, state \(app.state.rawValue))" }
        let p = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'viewer-picture-'")).allElementsBoundByIndex
        return p.filter { $0.frame.minX >= -1 && $0.frame.minX < screenSize().width - 2 }.map { $0.identifier }.joined(separator: ",")
    }

    /// The search sheet open, the field cleared and the query typed; Return so the keyboard goes.
    @discardableResult
    func searchFor(_ q: String, submit: Bool = true) -> Bool {
        guard typeSearch(q) else { return false }
        if submit { searchField().typeText("\n"); sleep(1) }
        return true
    }

    /// A row of the results tapped where it shows, with a mark for the video just before the tap.
    @discardableResult
    func tapRowMarked(_ r: XCUIElement, _ label: String, offsets: [Double], distinct: Int) -> Bool {
        guard r.waitForExistence(timeout: 6) else { note(label + "-no-row", ""); return false }
        let s = screenSize()
        for _ in 0..<10 {
            let f = r.frame
            var bottom = s.height - 90
            let kb = app.keyboards.firstMatch
            if kb.exists { bottom = min(bottom, kb.frame.minY - 4) }
            let sf = searchField()
            let topBound: CGFloat = sf.exists ? max(110, sf.frame.maxY + 40) : 110
            let top = max(f.minY, topBound), low = min(f.maxY, bottom)
            if low - top >= 40 {
                note(label + "-row", "'\(r.label.prefix(200))' \(f)")
                mark(label, window: 9, offsets: offsets, distinct: distinct)
                app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: max(12, min(s.width - 12, f.midX)), dy: (top + low) / 2)).tap()
                return true
            }
            if f.minY > bottom - 40 { dragExact(from: 0.75, to: 0.45) } else { dragExact(from: 0.35, to: 0.65) }
            usleep(600_000)
        }
        note(label + "-row-not-shown", "\(r.frame)")
        return false
    }

    /// At the accessibility sizes the Latest list is many screens long: an essay is opened from the search instead.
    override func openFromLatest(_ title: String) -> Bool {
        let big = (ProcessInfo.processInfo.environment["S6_SIZE"] ?? "").contains("Accessibility")
        guard big else { return super.openFromLatest(title) }
        guard searchFor(title) else { closeSearch(); return super.openFromLatest(title) }
        sleep(2)
        let key = String(title.prefix(14))
        let rows = searchRows()
        let s = screenSize()
        let r = rows.first(where: { $0.label.localizedCaseInsensitiveContains(key) }) ?? rows.first
        guard let row = r else { note("open-by-search-\(clean(key))", "no rows"); closeSearch(); return false }
        let f = row.frame
        let y = min(max(f.minY + 24, 130), s.height - 110)
        note("open-by-search-\(clean(key))", "row '\(String(row.label.prefix(80)))' \(f), tapped at y \(Int(y))")
        guard f.maxY > 120 && f.minY < s.height - 110 else { closeSearch(); return false }
        tapPoint(f.midX, y); sleep(3)
        return true
    }

    func closeSearch() {
        let d = app.buttons["Done"].firstMatch
        if d.exists && d.isHittable { d.tap(); sleep(1) }
    }

    /// The app sent to the background and ended, as a swipe up in the app switcher does.
    func quitFromSwitcher() {
        quitByKill()
    }

    /// A cold start of the app at an address, handed to the app as RetestCTests does. The site is cut on the Mac
    /// for the moment of the hand-over, so that nothing can reach the live site even if the system chose Safari.
    func coldOpen(_ url: String, _ label: String, offsets: [Double] = [0.5, 1, 2, 4], distinct: Int = 6) {
        note(label + "-cut", host("net-off"))
        mark(label, window: 8, offsets: offsets, distinct: distinct)
        app.open(URL(string: url)!)
        sleep(1)
        if safari.state == .runningForeground { safari.terminate(); note(label + "-safari", "Safari came to the front and was ended at once (the site was cut)") }
        note(label + "-who", "app state \(app.state.rawValue), safari state \(safari.state.rawValue)")
        // The site back at once: the hand-over went to the app, and what follows may need the network.
        note(label + "-restored", host("net-on"))
        shotsOver(label, [2, 6])
    }

    // MARK: F22: a Home band opened 30 times with animations on, every frame read from the screen video

    func testOwnerF22Bands() {
        recStart("f22-\(dev)")
        app.launch()
        sleep(10); shot("f22-home-start")
        closeIntroFast()
        sleep(2); shot("f22-home-intro-closed")
        let order = [2, 6, 10, 3, 4, 5, 7, 8, 9, 1]
        var n = 0
        var log: [String] = []
        let t00 = Date()
        var lost = Set<Int>()
        for _ in 0..<5 {
            for b in order where !lost.contains(b) {
                if n >= 36 || Date().timeIntervalSince(t00) > 400 { break }
                guard let p = bandPoint(b) else { lost.insert(b); log.append("band \(b): not brought into view"); say("f22 band \(b) not brought into view"); continue }
                n += 1
                sleep(1)
                let sample = (n % 5 == 1)
                mark("open\(n)-band\(b)", window: 3.0, offsets: sample ? [0.2, 0.6, 1.2] : [], distinct: 0)
                let t0 = Date()
                tapPoint(p.x, p.y)
                waitUntil(t0, 0.6)
                let p06 = screenPNG()
                waitUntil(t0, 1.8)
                let p18 = screenPNG()
                let l06 = lumaOf(p06), l18 = lumaOf(p18)
                let line = String(format: "%d band %d at y %.0f: at 0.6 s brightness %.0f black %.0f%%; at 1.8 s brightness %.0f black %.0f%%", n, b, p.y, l06.luma, l06.dark * 100, l18.luma, l18.dark * 100)
                log.append(line)
                say("f22 " + line)
                if sample { shot("open\(n)-band\(b)-1.8s") }
                if l06.dark > 0.4 || l18.dark > 0.4 {
                    if let d = outDir {
                        try? p06.write(to: d.appendingPathComponent(seq() + "__" + testTag + "__DARK-open\(n)-band\(b)-0.6s.png"))
                        try? p18.write(to: d.appendingPathComponent(seq() + "__" + testTag + "__DARK-open\(n)-band\(b)-1.8s.png"))
                    }
                    shotsAfter("DARK-open\(n)-band\(b)", t0, [3.5, 6])
                    dragExact(from: 0.75, to: 0.35); dragExact(from: 0.75, to: 0.35)
                    shot("DARK-open\(n)-after-two-swipes")
                    note("DARK-open\(n)-after-swipes", lumaText(screenPNG()))
                } else {
                    usleep(500_000)
                }
            }
        }
        note("f22-summary", "\(n) openings in \(Int(Date().timeIntervalSince(t00))) s\n" + log.joined(separator: "\n"))
        shot("f22-home-end")
        recStop("f22-\(dev)")
    }

    // MARK: F1: a search result opens the reader with no flash of the screen under the search

    func searchLandings(_ queries: [String], under tabs: [String], offsets: [Double], distinct: Int) {
        for (i, q) in queries.enumerated() {
            let under = tabs[i % tabs.count]
            tab(under).tap(); sleep(2)
            shot("f1-\(i)-under-\(under)")
            guard searchFor(q) else { continue }
            shot("f1-\(i)-results-\(clean(q))")
            let rows = searchRows()
            guard let r = rows.first else { note("f1-\(i)-no-rows", q); closeSearch(); continue }
            let t0 = Date()
            if tapRowMarked(r, "f1-\(i)-landing-\(clean(q))", offsets: offsets, distinct: distinct) {
                shotsAfter("f1-\(i)-landed", t0, [3, 8])
                if !animated { note("f1-\(i)-trace", readerTraceTail(["open", "landing", "mark", "scroll", "fragment", "shown", "cover"])) }
                screenTexts("f1-\(i)-landed")
                readerBack()
                shotsOver("f1-\(i)-after-back", [0.5, 2])
                state("f1-\(i)-after-back")
            }
            closeSearch()
            sleep(1)
        }
    }

    func testOwnerF1Search() {
        recStart("f1-\(dev)")
        app.launch()
        sleep(10); closeIntroFast()
        searchLandings(["toddler", "personhood", "slow outer loop", "lichen"], under: ["Home", "Latest", "Experiments", "Home"], offsets: [0.2, 0.5, 0.8, 1.1, 1.4, 1.7, 2.0, 2.5, 3.0, 4.0, 5.0, 6.5, 8.0], distinct: 8)
        recStop("f1-\(dev)")
    }

    func testF1SearchTraced() {
        recStart("f1t-\(dev)")
        launch()
        closeIntro()
        searchLandings(["toddler", "personhood", "slow outer loop"], under: ["Home", "Experiments", "Latest"], offsets: [0.2, 0.5], distinct: 4)
        recStop("f1t-\(dev)")
    }

    // MARK: F18: what comes back after a quit (as the owner sees it, no test argument)

    func relaunchMarked(_ label: String) {
        // Pictures taken by the Mac at fixed times, whatever the test is waiting for, and every change in the video.
        note(label + "-snaps", host("snaps \(clean(label)) 2,4,6,8,12,16,20,25"))
        mark(label, window: 26, offsets: [1, 2, 4, 6, 8, 10, 13, 16, 20, 25], distinct: 6)
        let t0 = Date()
        app.launch()
        shotsAfter(label, t0, [3, 7])
        state(label)
        screenTexts(label)
        note(label + "-viewer", "viewer-close \(app.buttons["viewer-close"].firstMatch.exists) \(viewerStatus()) \(pictureId())")
    }

    func testOwnerF18Return() {
        recStart("f18-\(dev)")
        // Control: how long this simulator takes to bring a system app to the screen.
        let control = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
        note("control-snaps", host("snaps control-settings 1,2,4,6,8"))
        mark("control-settings-launch", window: 10, offsets: [0.5, 1, 2, 3, 4, 6, 8], distinct: 6)
        let c0 = Date()
        control.launch()
        note("control-settings", String(format: "launch returned after %.1f s", Date().timeIntervalSince(c0)))
        sleep(8); control.terminate(); sleep(2)
        app.launch()
        sleep(10); closeIntroFast()
        // A: an essay at its place.
        if openFromLatest("A Likely Story") {
            sleep(8)
            for _ in 0..<4 { dragExact(from: 0.8, to: 0.3) }
            sleep(2); shot("A-essay-before-quit"); screenTexts("A-essay-before-quit")
            quitFromSwitcher()
            relaunchMarked("A-essay-relaunch")
            if app.buttons["Back"].firstMatch.exists { readerBack() }
        }
        // B: an experiment open.
        if openExperiment("The Grammar Trap") {
            sleep(8); dragExact(from: 0.8, to: 0.35); sleep(1)
            shot("B-experiment-before-quit"); screenTexts("B-experiment-before-quit")
            quitFromSwitcher()
            relaunchMarked("B-experiment-relaunch")
            closeExperiment()
        }
        // C: a picture in the viewer.
        if openToday() {
            app.swipeLeft(); sleep(2); app.swipeLeft(); sleep(2)
            shot("C-viewer-before-quit"); note("C-viewer-before-quit", "\(viewerStatus()) \(pictureId())")
            quitFromSwitcher()
            relaunchMarked("C-viewer-relaunch")
            let vc = app.buttons["viewer-close"].firstMatch
            if vc.exists && vc.isHittable { vc.tap(); sleep(2) }
        }
        // D: the Latest list scrolled.
        tab("Latest").tap(); sleep(2)
        for _ in 0..<2 { dragExact(from: 0.8, to: 0.3) }
        sleep(1); shot("D-latest-before-quit"); screenTexts("D-latest-before-quit")
        quitFromSwitcher()
        relaunchMarked("D-latest-relaunch")
        // E runs in its own pass (testF18Link): the hand-over of an address waits for the app to be still, which
        // with the Home animations running it never is.
        recStop("f18-\(dev)")
    }

    func testF18Link() {
        recStart("f18e-\(dev)")
        launch()
        // E: an essay open, then the app opened from a link to a picture: the old essay must not come first,
        // and must not come back after the next quit.
        if openFromLatest("Your Order Is on the Truck") {
            sleep(8); for _ in 0..<3 { dragExact(from: 0.8, to: 0.3) }
            sleep(1); shot("E-essay-before-link")
            quitFromSwitcher()
            coldOpen("https://artificial-minds.org/stillpoint/collection.html#nearer-now", "E-link-picture")
            state("E-link-picture"); note("E-link-picture-viewer", "\(viewerStatus()) \(pictureId())")
            let vc = app.buttons["viewer-close"].firstMatch
            if vc.exists && vc.isHittable { vc.tap(); sleep(2); shot("E-viewer-closed"); state("E-viewer-closed") }
            quitFromSwitcher()
            relaunchMarked("E-relaunch-after-link")
        }
        recStop("f18e-\(dev)")
    }

    // MARK: F21: the widget on the home screen and its tap; the widget's address with slow pictures

    func testF21Widget() {
        launch()
        closeIntro()
        sleep(15)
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
        shot("w-sizes-1")
        // The three sizes in the gallery's preview: swipe through them.
        springboard.swipeLeft(); sleep(2); shot("w-sizes-2")
        springboard.swipeLeft(); sleep(2); shot("w-sizes-3")
        springboard.swipeRight(); sleep(1); springboard.swipeRight(); sleep(2)
        let addB = springboard.buttons.matching(NSPredicate(format: "label CONTAINS 'Add Widget'")).firstMatch
        if addB.waitForExistence(timeout: 4) { addB.tap(); sleep(3) } else { note("w-no-add", "no Add Widget button") }
        shot("w-added")
        let done = springboard.buttons["Done"].firstMatch
        if done.waitForExistence(timeout: 3) { done.tap() } else { XCUIDevice.shared.press(.home) }
        sleep(15); shot("w-home-15s")
        sleep(15); shot("w-home-30s")
        let sb = nodes(of: springboard)
        let cands = sb.all.filter { n in
            let hit = n.label.localizedCaseInsensitiveContains("Artificial Minds") || n.label.localizedCaseInsensitiveContains("picture") || n.id.localizedCaseInsensitiveContains("widget")
            return hit && n.frame.width > 100 && n.frame.height > 100 && n.frame.minY >= 0
        }
        note("w-elements", cands.prefix(10).map { "'\($0.label)' id '\($0.id)' \($0.frame)" }.joined(separator: "\n"))
        // The app's own widget: named for the app, in the screen's frame (not a stack of other widgets, not a frame inside one).
        let own = cands.filter { $0.label.localizedCaseInsensitiveContains("Artificial Minds") && !$0.id.hasPrefix("widget-stack") && $0.frame.minY > 20 }
        let target: CGRect? = own.first?.frame
        note("w-target", target.map { "\($0)" } ?? "none")
        if let t = target {
            recStart("f21-\(dev)")
            mark("widget-tap", window: 8, offsets: [0.3, 0.6, 1.0, 2.0, 4.0], distinct: 8)
            let t0 = Date()
            tapPoint(t.midX, t.midY, in: springboard)
            shotsAfter("w-opened", t0, [1, 3, 6])
            state("w-opened")
            note("w-opened-viewer", "viewer-close \(app.buttons["viewer-close"].firstMatch.exists); picture \(pictureId()); \(viewerStatus()); failed \(app.descendants(matching: .any)["picture-failed"].firstMatch.exists)")
            recStop("f21-\(dev)")
            let vc = app.buttons["viewer-close"].firstMatch
            if vc.exists && vc.isHittable { vc.tap(); sleep(2) }
        } else { note("w-no-target", "no widget found to tap") }
        // The widget's address on a cold start, with pictures from the network answering only after 20 s: the
        // picture must come from the copy on the device at once.
        app.terminate()
        app.launchArguments += ["-uiTestingPicturesSlow"]
        recStart("f21addr-\(dev)")
        coldOpen("https://artificial-minds.org/stillpoint/collection.html#nearer-now", "w-address-slow-pictures", offsets: [0.5, 1, 2, 4], distinct: 6)
        note("w-address-viewer", "viewer-close \(app.buttons["viewer-close"].firstMatch.exists); picture \(pictureId()); \(viewerStatus()); failed \(app.descendants(matching: .any)["picture-failed"].firstMatch.exists)")
        recStop("f21addr-\(dev)")
        // The app's own widget previews.
        app.terminate()
        app.launchArguments = app.launchArguments.filter { $0 != "-uiTestingPicturesSlow" } + ["-uiTestingWidgets"]
        launch()
        sleep(5); shot("w-previews"); screenTexts("w-previews")
        dragExact(from: 0.8, to: 0.3); sleep(2); shot("w-previews-2")
        dragExact(from: 0.8, to: 0.3); sleep(2); shot("w-previews-3")
    }

    // MARK: F20 and C-04: the first visit's Try again

    func testF20FirstVisit() {
        recStart("f20-\(dev)")
        // Control: a first visit with the network on.
        app.launchArguments += ["-uiTestingFirstLaunch", "-uiTestingFreshFolder"]
        mark("first-online", window: 10, offsets: [1, 3, 8], distinct: 6)
        let t0 = Date()
        app.launch()
        let home = tab("Home").waitForExistence(timeout: 45)
        note("C04-control", "first visit online: Home \(home) after \(String(format: "%.1f", Date().timeIntervalSince(t0))) s; needs-connection \(app.staticTexts["The first visit needs a connection."].exists)")
        shot("first-online-end")
        app.terminate()
        // F20: offline, Try again shows that it tries.
        app.launchArguments += ["-uiTestingOffline"]
        app.launch()
        sleep(6); shot("first-offline"); screenTexts("first-offline")
        let t = app.buttons["Try again"].firstMatch
        if t.waitForExistence(timeout: 10) {
            mark("tryagain-offline", window: 6, offsets: [0.1, 0.3, 0.6, 1.0, 2.0, 4.0], distinct: 8)
            let t1 = Date()
            t.tap()
            var seen: [String] = []
            var last = ""
            while Date().timeIntervalSince(t1) < 6 {
                let tr = app.descendants(matching: .any)["first-visit-trying"].firstMatch
                let now = "trying \(tr.exists) tryagain \(app.buttons["Try again"].firstMatch.exists)"
                if now != last { seen.append(String(format: "%.2f ", Date().timeIntervalSince(t1)) + now); last = now }
                usleep(100_000)
            }
            note("F20-tryagain-offline", seen.joined(separator: "\n"))
            shot("first-offline-after-tryagain")
        } else { note("F20-no-tryagain", "") }
        app.terminate()
        // C-04: the site cut on the Mac, Try again, then the site back and Try again.
        app.launchArguments = app.launchArguments.filter { $0 != "-uiTestingOffline" }
        note("C04-cut", host("net-off"))
        app.launch()
        sleep(8); shot("C04-first-cut"); screenTexts("C04-first-cut")
        let t2 = app.buttons["Try again"].firstMatch
        if t2.waitForExistence(timeout: 10) {
            mark("tryagain-cut", window: 6, offsets: [0.3, 1.0, 3.0], distinct: 6)
            let t3 = Date(); t2.tap()
            shotsAfter("C04-tryagain-cut", t3, [0.4, 2])
            note("C04-cut-back", host("net-on"))
            sleep(5)
            let t4 = app.buttons["Try again"].firstMatch
            if t4.waitForExistence(timeout: 20) {
                mark("tryagain-back", window: 10, offsets: [0.5, 2, 5, 9], distinct: 6)
                let t5 = Date(); t4.tap()
                let h2 = tab("Home").waitForExistence(timeout: 40)
                note("C04-back", "Home after Try again with the site back: \(h2) after \(String(format: "%.1f", Date().timeIntervalSince(t5))) s")
                shot("C04-after-tryagain-back")
            }
        } else { note("C04-no-tryagain", "Home \(tab("Home").exists)"); note("C04-cut-back", host("net-on")) }
        recStop("f20-\(dev)")
    }

    // MARK: F2: a slow page is shown when it arrives; Try again starts a real second load

    func pollReader(_ name: String, seconds: Double, shotsAt: [Double]) -> String {
        let t0 = Date()
        var log: [String] = []
        var last = ""
        var next = shotsAt
        while Date().timeIntervalSince(t0) < seconds {
            let tr = app.staticTexts.matching(identifier: "reader-trace").allElementsBoundByIndex.last
            let first = tr?.label.components(separatedBy: "\n").first ?? "(no trace)"
            let fail = app.buttons["Try again"].firstMatch.exists
            let now = "\(first) | Try again \(fail)"
            if now != last { log.append(String(format: "%.1f ", Date().timeIntervalSince(t0)) + now); last = now }
            if let s = next.first, Date().timeIntervalSince(t0) >= s { next.removeFirst(); shot(name + "-" + String(format: "%.0f", s) + "s") }
            sleep(1)
        }
        let out = log.joined(separator: "\n")
        note(name + "-states", out)
        return out
    }

    func testF2Slow() {
        launch(["-uiTestingNetSlow"])
        closeIntro()
        if openFromLatest("How Attention Works") {
            _ = pollReader("F2-slow-attention", seconds: 70, shotsAt: [3, 10, 18, 25, 35, 45, 60, 69])
            note("F2-slow-trace", readerTraceTail(["open", "served", "fail", "shown", "cover", "load", "slow"]))
            let tr = app.buttons["Try again"].firstMatch
            if tr.exists && tr.isHittable {
                tr.tap()
                _ = pollReader("F2-slow-tryagain", seconds: 65, shotsAt: [3, 20, 40, 60])
            }
            readerBack()
        }
        app.terminate()
        // Try again on a failing network: the second load must be a real one (the trace shows it).
        app.launchArguments = app.launchArguments.filter { $0 != "-uiTestingNetSlow" } + ["-uiTestingNetFail"]
        launch()
        closeIntro()
        if openFromLatest("How Attention Works") {
            _ = pollReader("F2-fail", seconds: 25, shotsAt: [3, 12, 24])
            let tr = app.buttons["Try again"].firstMatch
            if tr.exists && tr.isHittable {
                let before = readerTraceTail()
                tr.tap()
                _ = pollReader("F2-fail-tryagain", seconds: 25, shotsAt: [1, 5, 24])
                note("F2-fail-trace-before", before)
                note("F2-fail-trace-after", readerTraceTail())
            } else { note("F2-fail-no-tryagain", readerTraceTail()) }
            readerBack()
        }
    }

    // MARK: F3: the "No connection" line, with the app's switch, with the site cut on the Mac, and with the site down

    func tabsLine(_ name: String) {
        for t in ["Home", "Latest", "Gallery", "Experiments"] {
            tab(t).tap(); sleep(2)
            shot("\(name)-\(t)")
            note("\(name)-\(t)-line", offlineLine())
        }
        tab("Home").tap(); sleep(1)
    }

    func testF3Offline() {
        launch(["-uiTestingOffline"])
        closeIntro()
        sleep(3)
        tabsLine("F3-offline")
        if openFromLatest("A Likely Story") { sleep(8); shot("F3-offline-essay"); readerBack() }
        if openToday() { sleep(3); shot("F3-offline-viewer"); let vc = app.buttons["viewer-close"].firstMatch; if vc.exists { vc.tap(); sleep(1) } }
        sleep(20)
        tabsLine("F3-offline-after-30s")
        app.terminate()
        // The site cut on the Mac (the system still says the network is there).
        app.launchArguments = app.launchArguments.filter { $0 != "-uiTestingOffline" }
        note("F3-cut", host("net-off"))
        launch()
        closeIntro()
        sleep(15)
        tabsLine("F3-cut")
        if openFromLatest("Your Order Is on the Truck") { sleep(8); shot("F3-cut-essay"); readerBack() }
        sleep(10)
        tabsLine("F3-cut-later")
        note("F3-cut-back", host("net-on"))
        sleep(20)
        tabsLine("F3-site-back")
        app.terminate()
        app.launchArguments += ["-uiTestingSiteDown"]
        launch()
        closeIntro()
        sleep(5)
        tabsLine("F3-sitedown")
    }

    // MARK: F4, F5: Share in the reader and in an experiment, twice each in one session; R2-C-08 in the viewer

    func shareTwice(_ name: String) {
        for i in 1...2 {
            let s = app.buttons["Share"].firstMatch
            if !(s.exists && s.isHittable) { dragExact(from: 0.4, to: 0.55); sleep(1) }
            guard s.exists && s.isHittable else { note("\(name)-\(i)-no-share", ""); return }
            mark("\(name)-share\(i)", window: 6, offsets: i == 2 ? [0.3, 0.6, 1.0, 2.0] : [1.0], distinct: i == 2 ? 3 : 2)
            let t0 = Date()
            s.tap()
            shotsAfter("\(name)-share\(i)", t0, i == 2 ? [0.4, 0.8, 1.5, 3] : [1, 3, 6])
            note("\(name)-share\(i)-sheet", "ActivityListView \(app.otherElements["ActivityListView"].firstMatch.exists); trace: " + readerTraceTail(["share", "present"]) + " | exp: " + (app.staticTexts["experiment-trace"].firstMatch.exists ? String(app.staticTexts["experiment-trace"].firstMatch.label.components(separatedBy: "\n").filter { $0.localizedCaseInsensitiveContains("share") }.suffix(4).joined(separator: " / ")) : "-"))
            dismissShareSheet(); sleep(2)
        }
    }

    func testF4F5Share() {
        recStart("share-\(dev)")
        launch()
        closeIntro()
        if openFromLatest(lawTitle) {
            waitShown(30)
            for _ in 0..<3 { dragExact(from: 0.8, to: 0.3) }
            shareTwice("F4-reader")
            readerBack()
        }
        if openExperiment("The Stitched Movie") {
            sleep(6)
            shareTwice("F5-experiment")
            closeExperiment()
        }
        if openExperiment("The Mirror Search") {
            sleep(6)
            shareTwice("F5-mirror")
            closeExperiment()
        }
        // R2-C-08: the viewer's Share and Copy link.
        if openToday() {
            let more = app.buttons["More"].firstMatch
            if more.exists {
                more.tap(); sleep(1); shot("R2C08-viewer-more")
                let c = app.buttons["Copy link"].firstMatch
                if c.exists { c.tap(); sleep(1); shot("R2C08-copied"); note("R2C08-clipboard", host("pbpaste")) } else { pt(0.5, 0.9).tap(); sleep(1) }
            }
            if more.exists {
                more.tap(); sleep(1)
                let s = app.buttons["Share"].firstMatch
                if s.exists { mark("viewer-share", window: 4, offsets: [0.5, 1.5, 3]); s.tap(); sleep(3); shot("R2C08-viewer-share"); dismissShareSheet() }
            }
            let vc = app.buttons["viewer-close"].firstMatch
            if vc.exists && vc.isHittable { vc.tap(); sleep(1) }
        }
        recStop("share-\(dev)")
    }

    // MARK: F14, F15: where a search lands, and the mark on the line

    func testF14F15Landings() {
        launch()
        closeIntro()
        for (i, q) in ["slow outer loop", "personhood", "toddler wins", "Aeronautical", "as downloaded"].enumerated() {
            guard searchFor(q) else { continue }
            let rows = searchRows()
            guard let r = rows.first else { note("land-\(i)-no-rows", q); closeSearch(); continue }
            note("land-\(i)-row", r.label)
            if tapRowMarked(r, "land-\(i)-\(clean(q))", offsets: [], distinct: 0) {
                waitShown(30)
                shot("land-\(i)-\(clean(q))-landed")
                sleep(5)
                shot("land-\(i)-\(clean(q))-landed-later")
                note("land-\(i)-trace", readerTraceTail(["land", "mark", "scroll", "fragment", "line"]))
                screenTexts("land-\(i)")
                if q == "slow outer loop" { fig9Look("land-fig9") }
                readerBack()
            }
            closeSearch()
        }
    }

    // MARK: F17: the viewer's zoom by double tap and by pinch at scale 6 (the picture itself addressed)

    func testF17Zoom() {
        launch()
        closeIntro()
        guard openToday() else { note("no-today", ""); return }
        sleep(2); shot("F17-viewer")
        let id = pictureId().components(separatedBy: ",").first ?? ""
        let pic = app.descendants(matching: .any)[id].firstMatch
        note("F17-picture", "id '\(id)' exists \(pic.exists) frame \(pic.exists ? "\(pic.frame)" : "-")")
        let target = pic.exists ? pic : app.windows.firstMatch
        let before = screenPNG()
        target.doubleTap(); sleep(2); shot("F17-double-tap")
        note("F17-double-tap", "screen change \(diff(before, screenPNG()))")
        target.doubleTap(); sleep(2); shot("F17-double-tap-again")
        let b2 = screenPNG()
        target.pinch(withScale: 6, velocity: 4); sleep(2); shot("F17-pinch-6")
        note("F17-pinch", "screen change \(diff(b2, screenPNG()))")
        target.pinch(withScale: 0.2, velocity: -4); sleep(2); shot("F17-pinch-out")
        let vc = app.buttons["viewer-close"].firstMatch
        if vc.exists && vc.isHittable { vc.tap(); sleep(1) }
    }

    // MARK: F19: Human or Machine?'s end link back to the essay, and F11's companion line at an experiment's top

    func testF19F11Experiments() {
        launch()
        closeIntro()
        for title in ["The Mirror Search", "Human or Machine?", "The Grammar Trap", "Where the Light Begins", "The Stitched Movie"] {
            if openExperiment(title) {
                sleep(6); shot("F11-top-\(clean(title))")
                closeExperiment()
            }
        }
        for round in 0..<2 {
            guard openExperiment("Human or Machine?") else { break }
            sleep(6)
            toEnd(40)
            sleep(1); shot("F19-\(round)-end")
            let l = pageLink("Back to the essay")
            if l.waitForExistence(timeout: 8) && scrollIntoView(l, steps: 10) {
                recStart("f19-\(round)-\(dev)")
                mark("f19-\(round)-tap", window: 12, offsets: [1, 3, 6, 10], distinct: 6)
                let t0 = Date()
                tapAt(l.frame)
                let shown = readerStates("F19-\(round)", from: t0, timeout: 30)
                note("F19-\(round)-time", "reader shown \(String(format: "%.1f", shown)) s after the tap; Back at \(app.buttons["Back"].firstMatch.exists)")
                shot("F19-\(round)-arrived")
                recStop("f19-\(round)-\(dev)")
                screenTexts("F19-\(round)-arrived")
                readerBack()
            } else { note("F19-\(round)-no-link", "") }
            closeExperiment()
        }
    }

    // MARK: Large text on the SE: F16, F7, F10, F12, F8, A28, A26

    func canonClose() -> XCUIElement { pageLink("Close", type: .button) }

    func openCanonCard(_ name: String) -> Bool {
        guard let r = tapPage("Open details for Exhalation", type: .button, name: name + "-card") else { return false }
        say("\(name) card tapped at \(r)")
        shotsOver(name + "-open", [0.5, 2])
        let close = canonClose()
        let ok = close.waitForExistence(timeout: 4)
        note(name + "-open-state", "Close in the page: " + (ok ? "\(close.frame) hittable \(close.isHittable)" : "none"))
        return ok
    }

    func readerLargest(_ name: String) {
        let more = app.buttons["More"].firstMatch
        if !(more.exists && more.isHittable) { dragExact(from: 0.4, to: 0.55); sleep(1) }
        var n = 0
        for _ in 0..<8 {
            guard more.exists && more.isHittable else { break }
            more.tap(); sleep(1)
            let larger = app.buttons["Larger"].firstMatch
            if larger.exists && larger.isEnabled { larger.tap(); n += 1; sleep(2) } else { pt(0.5, 0.92).tap(); sleep(1); break }
        }
        note(name + "-larger", "Larger pressed \(n) times")
    }

    func testLargeText() {
        launch()
        closeIntro()
        let tag = clean(sizeArg ?? "default")
        sleep(2); shot("\(tag)-home")
        let b1 = band(1)
        note("A28-\(tag)", b1.exists ? "first card \(b1.frame) on a screen \(screenSize()): " + String(format: "%.2f screens down", b1.frame.minY / screenSize().height) : "band 1 not in the tree")
        dragExact(from: 0.8, to: 0.3); sleep(1); shot("\(tag)-home-2")
        // F16, A26, R2-C-04: Contents of the truck essay and the toddler essay.
        for t in ["Your Order Is on the Truck", "Who Learns Faster"] {
            if openFromLatest(t) {
                waitShown(30)
                if openContents() {
                    shot("F16-\(tag)-contents-\(clean(String(t.prefix(12))))")
                    note("F16-\(tag)-rows-\(clean(String(t.prefix(12))))", contentsRows().joined(separator: "\n"))
                    audit("A26-\(tag)-contents-\(clean(String(t.prefix(12))))")
                    dragExact(from: 0.8, to: 0.4); sleep(1)
                    shot("F16-\(tag)-contents-\(clean(String(t.prefix(12))))-2")
                    pullDown(fromY: 0.3)
                    if app.staticTexts["Contents"].firstMatch.exists { dismissAnySheet() }
                }
                readerBack()
            }
        }
        // F10: Who Killed Aldous Finch? at its top, portrait and landscape.
        if openFromLatest("Who Killed Aldous Finch") {
            waitShown(30); sleep(1); shot("F10-\(tag)-6a-top")
            rotate(.landscapeLeft); sleep(2); shot("F10-\(tag)-6a-top-landscape"); rotate(.portrait); sleep(2)
            readerBack()
        }
        // F7: a Canon book card, its verdict cards, at this size and with the reader's largest text.
        if openFromLatest("The AI-Future Canon") {
            waitShown(30)
            if openCanonCard("F7-\(tag)") {
                for i in 0..<3 { dragExact(from: 0.8, to: 0.35); sleep(1); shot("F7-\(tag)-card-scroll-\(i)") }
                let c = canonClose(); if c.exists { tapAt(c.frame); sleep(1) }
            }
            // F6: Escape with the pop-up open closes the pop-up only.
            if openCanonCard("F6-\(tag)") {
                pressEscape("F6-\(tag)-escape")
                note("F6-\(tag)-after-escape", "pop-up Close still there \(canonClose().exists); reader Back \(app.buttons["Back"].firstMatch.exists); bar '\(barTitle)'")
            }
            readerLargest("F7-\(tag)")
            if openCanonCard("F7-\(tag)-largest") {
                for i in 0..<3 { dragExact(from: 0.8, to: 0.35); sleep(1); shot("F7-\(tag)-largest-card-scroll-\(i)") }
                let c = canonClose(); if c.exists { tapAt(c.frame); sleep(1) }
            }
            readerBack()
        }
        // F12: 6b's figure "GPT-2 small, as downloaded", at this size and with the reader's largest text.
        if openFromLatest("How Attention Works") {
            waitShown(40)
            let fig = pageLink("as downloaded", type: .staticText)
            if fig.waitForExistence(timeout: 8) && scrollIntoView(fig, steps: 60) {
                sleep(1); shot("F12-\(tag)-gpt2-figure"); dragExact(from: 0.7, to: 0.45); sleep(1); shot("F12-\(tag)-gpt2-figure-below")
                note("F12-\(tag)-figure", "\(fig.frame) on \(screenSize())")
                readerLargest("F12-\(tag)-gpt2")
                sleep(2); shot("F12-\(tag)-gpt2-largest")
                if fig.exists && scrollIntoView(fig, steps: 20) { sleep(1); shot("F12-\(tag)-gpt2-largest-figure"); dragExact(from: 0.7, to: 0.45); sleep(1); shot("F12-\(tag)-gpt2-largest-figure-below") }
            } else { note("F12-\(tag)-no-figure", "") }
            readerBack()
        }
        // F8 (the clipping sheet on 5) by its search landing.
        for q in ["Aeronautical"] {
            guard searchFor(q), let r = searchRows().first else { closeSearch(); continue }
            if tapRowMarked(r, "F12-\(tag)-\(clean(q))", offsets: [], distinct: 0) {
                waitShown(30); sleep(2); shot("F12-\(tag)-\(clean(q))-landed")
                dragExact(from: 0.7, to: 0.4); sleep(1); shot("F12-\(tag)-\(clean(q))-below")
                readerLargest("F12-\(tag)-\(clean(q))")
                shot("F12-\(tag)-\(clean(q))-largest")
                dragExact(from: 0.7, to: 0.4); sleep(1); shot("F12-\(tag)-\(clean(q))-largest-below")
                readerBack()
            }
            closeSearch()
        }
        // The reader's text back to its default for later passes: Smaller as often as it goes.
        if openFromLatest("A Likely Story") {
            waitShown(30)
            let more = app.buttons["More"].firstMatch
            for _ in 0..<10 {
                if !(more.exists && more.isHittable) { dragExact(from: 0.4, to: 0.55); sleep(1) }
                guard more.exists && more.isHittable else { break }
                more.tap(); sleep(1)
                let s = app.buttons["Smaller"].firstMatch
                if s.exists && s.isEnabled { s.tap(); sleep(1) } else { pt(0.5, 0.92).tap(); sleep(1); break }
            }
            readerBack()
        }
    }

    // MARK: F9: 2a keeps the reading place on a turn

    func testF9Turn() {
        launch()
        closeIntro()
        for t in [feelTitle, "A Likely Story"] {
            guard openFromLatest(t) else { continue }
            waitShown(40)
            for _ in 0..<6 { flickUp(5000); usleep(700_000) }
            sleep(2)
            let k = clean(String(t.prefix(10)))
            shot("F9-\(k)-before"); screenTexts("F9-\(k)-before")
            rotate(.landscapeLeft); sleep(3); shot("F9-\(k)-landscape"); screenTexts("F9-\(k)-landscape")
            rotate(.portrait); sleep(3); shot("F9-\(k)-portrait-again"); screenTexts("F9-\(k)-portrait-again")
            if openContents() { sleep(1); pullDown(fromY: 0.3); sleep(2); shot("F9-\(k)-after-contents"); screenTexts("F9-\(k)-after-contents") }
            readerBack()
        }
    }

    // MARK: F13: the accessibility audit on every screen

    func testF13Audits() {
        launch()
        closeIntro()
        sleep(2); audit("home")
        band(3).tap(); sleep(3); audit("home-card-open")
        tab("Latest").tap(); sleep(2); audit("latest")
        tab("Gallery").tap(); sleep(3); audit("gallery")
        tab("Experiments").tap(); sleep(2); audit("experiments")
        openSheet("Search"); audit("search-empty")
        if searchFor("finch") { audit("search-results") }
        closeSearch()
        openSheet("Settings"); audit("settings"); dismissAnySheet()
        if openToday() { sleep(2); audit("viewer"); let vc = app.buttons["viewer-close"].firstMatch; if vc.exists { vc.tap(); sleep(1) } }
        if openFromLatest("A Likely Story") { waitShown(30); audit("reader-likely-story"); if openContents() { audit("contents"); pullDown(fromY: 0.3) }; readerBack() }
        if openExperiment("The Grammar Trap") { sleep(6); audit("experiment-grammar-trap"); closeExperiment() }
    }
}
