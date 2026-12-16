import XCTest

/// Step 6 visual (Part E): every screen of the app at the default text size, each picture labelled, each screen's
/// element frames printed in points. One test per area, each from a known state, so a stall in one loses nothing else.
final class S6VWalkTests: S6VBase {

    func launch(intro: Bool = false, _ extra: [String] = []) {
        app.launchArguments = ["-uiTesting", "-uiTestingForgetPlace", "-latestLastVisit", "", "-introDismissed", intro ? "NO" : "YES"] + extra
        let t0 = Date()
        app.launch()
        let up = tab("Home").waitForExistence(timeout: 60)
        say("launch \(extra.joined(separator: " ")) Home tab \(up) after \(String(format: "%.1f", Date().timeIntervalSince(t0))) s window \(screenSize())")
        sleep(3)
    }

    /// Band n brought into view and tapped (a phone opens the card in place; a wide iPad shows it beside the list).
    @discardableResult
    func openBand(_ n: Int) -> Bool {
        let b = any("band-\(n)")
        for _ in 0..<14 where !(b.exists && b.isHittable) {
            if isPad && screenSize().width >= 600, any("band-1").exists { any("band-1").swipeUp(velocity: .slow) } else { dragExact(from: 0.75, to: 0.45) }
        }
        guard b.exists && b.isHittable else { say("band-\(n) not hittable"); return false }
        b.tap(); sleep(2)
        return true
    }

    func homeTop() {
        let h = tab("Home")
        if h.exists { h.tap(); usleep(700_000); h.tap(); sleep(2) }
    }

    /// Screens down a list until the picture stops changing (or `max`), a picture of each.
    func screensDown(_ name: String, max: Int, from: CGFloat = 0.8, to: CGFloat = 0.3) {
        var last = screenPNG()
        for i in 1...max {
            dragExact(from: from, to: to); sleep(1)
            let now = screenPNG()
            if now == last { say("\(name) end after \(i - 1) screens"); return }
            last = now
            look("\(name)-screen-\(i)", measureToo: i <= 3 || i == max)
        }
    }

    func toEnd(_ max: Int = 30) {
        var last = Data()
        for i in 0..<max {
            pt(0.5, 0.8).press(forDuration: 0.02, thenDragTo: pt(0.5, 0.2), withVelocity: XCUIGestureVelocity(rawValue: 6000), thenHoldForDuration: 0)
            if i % 2 == 1 { sleep(1); let d = screenPNG(); if d == last { return }; last = d }
        }
    }

    func closeSheet() {
        for n in ["Done", "Close", "Cancel"] {
            let b = app.buttons[n].firstMatch
            if b.exists && b.isHittable { b.tap(); sleep(2); return }
        }
        dragExact(from: 0.12, to: 0.95); sleep(1)
    }

    func readerBack() {
        let b = app.buttons["Back"].firstMatch
        if !(b.exists && b.isHittable) { dragExact(from: 0.35, to: 0.6); sleep(1) }
        if b.exists && b.isHittable { b.tap() } else {
            say("Back not hittable; edge swipe")
            pt(0, 0.5).withOffset(CGVector(dx: 3, dy: 0)).press(forDuration: 0.05, thenDragTo: pt(0.9, 0.5))
        }
        sleep(2)
    }

    /// The Read (or Open the gallery) button of the open card, brought clear of the tab bar first.
    func tapRead() -> Bool {
        let h = screenSize().height
        for _ in 0..<5 {
            if let b = snapButtons().first(where: { ($0.label == "Read" || $0.label == "Open the gallery") && $0.frame.minY > 60 && $0.frame.maxY < h - 100 }) {
                tapAt(b.frame); return true
            }
            dragExact(from: 0.7, to: 0.5); sleep(1)
        }
        say("no Read button")
        return false
    }

    /// The system share sheet closed: its Close button, else a pull down from its top.
    func closeShare() {
        let c = app.buttons["Close"].firstMatch
        if c.exists && c.isHittable { c.tap(); sleep(2) } else { dragExact(from: 0.45, to: 0.98); sleep(2) }
        if app.otherElements["ActivityListView"].firstMatch.exists { dragExact(from: 0.4, to: 0.98); sleep(2) }
        say("share sheet still up: \(app.otherElements["ActivityListView"].firstMatch.exists)")
    }

    func clearField(_ f: XCUIElement) {
        let v = (f.value as? String) ?? ""
        if !v.isEmpty { f.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: v.count + 2)); usleep(500_000) }
    }

    // MARK: 1. Home

    func test01Home() {
        launch(intro: true)
        look("home-top-with-intro")
        screensDown("home-intro", max: 12)
        homeTop()
        look("home-top-again")
        let close = app.buttons["intro-close"].firstMatch
        if close.exists { close.tap(); sleep(2) } else { say("no intro-close") }
        look("home-top-no-intro")
        for n in 1...10 {
            if openBand(n) { look(String(format: "home-card-%02d-open", n)) }
        }
        toEnd(12)
        look("home-bottom")
        // The card opened from the bottom of the list, and Home's top after a tap on the shown tab.
        homeTop()
        look("home-top-after-tab-tap")
        // "Continue reading": an essay opened and left, then Home.
        if openBand(2), tapRead() {
            sleep(6); readerBack(); sleep(1)
            homeTop()
            look("home-top-continue-reading")
        }
    }

    // MARK: 2. Latest, Gallery, Experiments

    func test02Tabs() {
        launch()
        look("tabbar-home-selected")
        for name in ["Latest", "Gallery", "Experiments"] {
            let t = tab(name)
            guard t.waitForExistence(timeout: 5) else { say("no tab \(name)"); continue }
            t.tap(); sleep(3)
            let key = name.lowercased()
            look("\(key)-top")
            screensDown(key, max: name == "Gallery" ? 5 : 8)
            toEnd(40)
            look("\(key)-end")
        }
    }

    // MARK: 3. Settings

    func test03Settings() {
        launch()
        let s = app.buttons["Settings"].firstMatch
        guard s.waitForExistence(timeout: 5) else { say("no Settings"); return }
        s.tap(); sleep(2)
        look("settings-top")
        // The sheet is short: a drag down would close it (run 2), so no scrolling here.
        // Every row once: each opens something; a picture after, then back to Settings.
        for row in ["About Artificial Minds", "Privacy policy", "Send a message"] {
            let b = button(containing: row)
            for _ in 0..<4 where !(b.exists && b.isHittable) { dragExact(from: 0.75, to: 0.45) }
            guard b.exists && b.isHittable else { say("no row \(row)"); continue }
            let key = row.lowercased().replacingOccurrences(of: " ", with: "-")
            b.tap()
            usleep(800_000); shot("settings-\(key)-0.8s")
            if row == "Send a message" { usleep(1_500_000); say("send a message: app state \(app.state.rawValue) (4 = in front)") }
            sleep(4); look("settings-\(key)-5s")
            if app.buttons["Back"].firstMatch.exists {
                dragExact(from: 0.8, to: 0.3); dragExact(from: 0.8, to: 0.3); sleep(1)
                look("settings-\(key)-scrolled")
                readerBack()
            }
            say("after \(row): app state \(app.state.rawValue), Done shown \(app.buttons["Done"].firstMatch.exists)")
            look("settings-after-\(key)")
            if !app.buttons["Done"].firstMatch.exists {
                if app.state != .runningForeground { app.activate(); sleep(2) }
                s.tap(); sleep(2)
            }
        }
        // The text size row's two buttons: one step each way and back.
        let larger = app.buttons["Larger"].firstMatch
        if larger.exists && larger.isHittable {
            larger.tap(); sleep(1); look("settings-larger-once")
            let smaller = app.buttons["Smaller"].firstMatch
            if smaller.exists { smaller.tap(); sleep(1); look("settings-smaller-back") }
        }
        closeSheet()
        look("settings-closed")
    }

    // MARK: 4. Search

    func test04Search() {
        launch()
        let s = app.buttons["Search"].firstMatch
        guard s.waitForExistence(timeout: 5) else { say("no Search"); return }
        s.tap(); sleep(2)
        look("search-open")
        let f = app.textFields["search-field"].firstMatch
        guard f.waitForExistence(timeout: 5) else { say("no search-field"); return }
        f.tap(); sleep(2)
        let tip = app.buttons["Continue"].firstMatch
        if tip.exists && tip.isHittable { tip.tap(); sleep(1) }
        look("search-keyboard-up")
        f.typeText("t"); sleep(2)
        look("search-typed-one-letter")
        f.typeText("oddler"); sleep(2)
        look("search-toddler")
        f.typeText("\n"); sleep(1)
        look("search-toddler-keyboard-down")
        dragExact(from: 0.8, to: 0.35); sleep(1)
        look("search-toddler-scrolled")
        let clear = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'clear'")).firstMatch
        if clear.exists && clear.isHittable { clear.tap(); sleep(1); look("search-cleared") }
        f.tap(); clearField(f); f.typeText("zzqxvj"); sleep(2)
        look("search-no-result")
        clearField(f); f.typeText("Aldous Finch"); sleep(2)
        look("search-aldous")
        let rows = app.buttons.matching(identifier: "search-row").allElementsBoundByIndex
        say("search rows \(rows.count)")
        if let r = rows.first(where: { $0.isHittable }) {
            r.tap()
            usleep(500_000); shot("search-landing-0.5s")
            sleep(2); shot("search-landing-2.5s")
            sleep(4); look("search-landing-6.5s")
            readerBack()
            look("search-after-back")
        }
    }

    // MARK: 5. Reader and an experiment

    func test05Reader() {
        launch()
        guard openBand(2), tapRead() else { return }
        usleep(800_000); shot("reader-0.8s")
        sleep(5); look("reader-top")
        let contents = app.buttons["Contents"].firstMatch
        if contents.exists {
            contents.tap(); sleep(2); look("reader-contents")
            dragExact(from: 0.8, to: 0.4); sleep(1); look("reader-contents-scrolled")
            // A chapter: the second row of Contents.
            let head = app.staticTexts["Contents"].firstMatch
            let minY = head.exists ? head.frame.maxY : 0
            if let row = snapButtons().filter({ onScreen($0.frame) && $0.frame.minY > minY && $0.frame.width > 150 && !["Close", "Back", "Contents", "Share", "More"].contains($0.label) }).dropFirst().first {
                say("chapter \(row.label)"); tapAt(row.frame); sleep(3); look("reader-after-chapter-jump")
            } else { closeSheet() }
        }
        let more = app.buttons["More"].firstMatch
        if !(more.exists && more.isHittable) { dragExact(from: 0.35, to: 0.6); sleep(1) }
        if more.exists && more.isHittable {
            look("reader-before-more")
            more.tap(); sleep(1); look("reader-more-menu")
            let larger = app.buttons["Larger"].firstMatch
            if larger.exists { larger.tap(); sleep(2); look("reader-larger-once") }
            if more.isHittable { more.tap(); sleep(1); let sm = app.buttons["Smaller"].firstMatch; if sm.exists { sm.tap(); sleep(2) } }
        }
        let share = app.buttons["Share"].firstMatch
        if !(share.exists && share.isHittable) { dragExact(from: 0.35, to: 0.6); sleep(1) }
        if share.exists && share.isHittable {
            share.tap(); sleep(8); look("reader-share-first"); closeShare()
            share.tap(); sleep(3); look("reader-share-second"); closeShare()
        }
        dragExact(from: 0.8, to: 0.3); dragExact(from: 0.8, to: 0.3); sleep(1)
        look("reader-scrolled-down")
        dragExact(from: 0.35, to: 0.55); sleep(1)
        look("reader-scrolled-up-a-little")
        toEnd(60)
        look("reader-end")
        readerBack()
        look("reader-back-on-home")

        // An experiment, from the Experiments tab.
        let t = tab("Experiments")
        guard t.exists else { return }
        t.tap(); sleep(2)
        guard let first = snapButtons().first(where: { onScreen($0.frame) && $0.label.hasPrefix("1. ") }) else { say("no experiment row"); return }
        say("experiment \(first.label)")
        tapAt(first.frame)
        usleep(800_000); shot("experiment-0.8s")
        sleep(6); look("experiment-top")
        dragExact(from: 0.8, to: 0.3); sleep(1); look("experiment-scrolled")
        let es = app.buttons["Share"].firstMatch
        if es.exists && es.isHittable { es.tap(); sleep(6); look("experiment-share"); closeShare() }
        let c = app.buttons["Close"].firstMatch
        if c.exists { c.tap(); sleep(2) }
        look("experiment-closed")
        // An essay's own experiment list ("From the essay") row.
        let fromEssay = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'From the essay'")).firstMatch
        if fromEssay.exists && fromEssay.isHittable { fromEssay.tap(); sleep(6); look("experiments-from-the-essay-opened"); readerBack() }
    }

    // MARK: 6. Gallery and the viewer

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

    func nextArrow() -> XCUIElement? {
        let arrows = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Picture '"))
        var best: (Int, XCUIElement)?
        for k in 0..<min(arrows.count, 4) {
            let e = arrows.element(boundBy: k)
            if let n = Int(e.label.dropFirst("Picture ".count)), n > (best?.0 ?? -1) { best = (n, e) }
        }
        return best?.1
    }

    func pictureFrame(_ tag: String) {
        if let p = shownPicture() { say("picture \(tag) \(p.identifier) frame \(p.frame)") } else { say("picture \(tag) none") }
    }

    func test06Viewer() {
        launch()
        tab("Gallery").tap(); sleep(3)
        let today = app.buttons["gallery-today"].firstMatch
        guard today.waitForExistence(timeout: 10) else { say("no gallery-today"); return }
        today.tap()
        usleep(600_000); shot("viewer-0.6s")
        sleep(3); look("viewer-today"); pictureFrame("today")
        for _ in 0..<8 where !any("viewer-about").exists { nextArrow()?.tap(); sleep(2) }
        let about = any("viewer-about")
        if about.exists {
            pictureFrame("before-about"); look("viewer-before-about")
            about.tap(); sleep(1); look("viewer-about-open"); pictureFrame("about-open")
            about.tap(); sleep(1)
        }
        let more = app.buttons["More"].firstMatch
        if more.exists {
            pictureFrame("before-more")
            more.tap(); sleep(1); look("viewer-more-menu"); pictureFrame("more-open")
            let share = app.buttons["Share"].firstMatch
            if share.exists {
                share.tap(); sleep(8); look("viewer-share-first"); closeShare()
                if more.waitForExistence(timeout: 5) { more.tap(); sleep(1) }
                if app.buttons["Share"].firstMatch.exists { app.buttons["Share"].firstMatch.tap(); sleep(3); look("viewer-share-second"); closeShare() }
            } else { pt(0.5, 0.05).tap(); sleep(1) }
        }
        for k in 1...3 {
            guard let n = nextArrow() else { break }
            n.tap(); sleep(2); look("viewer-next-\(k)"); pictureFrame("next-\(k)")
        }
        if let p = shownPicture() {
            p.doubleTap(); sleep(2); look("viewer-zoomed"); p.doubleTap(); sleep(2); look("viewer-zoom-back")
        }
        if any("viewer-close").exists { any("viewer-close").tap(); sleep(2) }
        look("gallery-after-viewer")
        // The first picture of the collection and the last one.
        let header = app.staticTexts["The Collection"].firstMatch
        for _ in 0..<6 where !(header.exists && header.isHittable && header.frame.minY < screenSize().height * 0.5) { dragExact(from: 0.8, to: 0.45) }
        let hy = header.exists ? header.frame.maxY : 0
        let pics = snapButtons().filter { onScreen($0.frame) && $0.frame.minY > hy && $0.frame.width > 40 && $0.frame.height > 40 }
        if let p = pics.first {
            say("first collection picture \(p.label) \(p.frame)")
            tapAt(p.frame); sleep(3); look("viewer-collection-first"); pictureFrame("collection-first")
            any("viewer-close").tap(); sleep(2)
        }
        toEnd(60)
        look("gallery-end")
        let tabTop = app.tabBars.firstMatch.exists ? app.tabBars.firstMatch.frame.minY : screenSize().height
        let lastPics = snapButtons().filter { onScreen($0.frame) && $0.frame.width > 40 && $0.frame.height > 40 && $0.frame.minY > 60 && $0.frame.maxY < tabTop && !["Home", "Latest", "Gallery", "Experiments"].contains($0.label) }
        if let p = lastPics.last {
            say("last collection picture \(p.label) \(p.frame)")
            tapAt(p.frame); sleep(3); look("viewer-collection-last"); pictureFrame("collection-last")
            any("viewer-close").tap(); sleep(2)
        }
    }

    // MARK: 7. No connection

    func test07Offline() {
        launch(["-uiTestingOffline"])
        look("offline-home")
        for name in ["Latest", "Gallery", "Experiments"] {
            tab(name).tap(); sleep(2); look("offline-\(name.lowercased())")
        }
        app.buttons["Settings"].firstMatch.tap(); sleep(2); look("offline-settings"); closeSheet()
        app.buttons["Search"].firstMatch.tap(); sleep(2); look("offline-search"); closeSheet()
        tab("Home").tap(); sleep(1)
        if openBand(3), tapRead() { sleep(6); look("offline-reader"); readerBack() }
    }

    // MARK: 8. First launch

    func test08FirstLaunch() {
        app.launchArguments = ["-uiTesting", "-uiTestingFreshFolder", "-uiTestingFirstLaunch", "-uiTestingOffline", "-latestLastVisit", ""]
        app.launch()
        usleep(300_000); shot("first-launch-offline-0.3s")
        sleep(3); look("first-launch-offline-3s")
        let again = app.buttons["Try again"].firstMatch
        if again.waitForExistence(timeout: 10) {
            again.tap()
            usleep(150_000); shot("first-launch-try-again-0.15s")
            usleep(400_000); look("first-launch-try-again-0.55s")
            sleep(3); look("first-launch-try-again-3.5s")
        } else { say("no Try again") }
        app.terminate()
        app.launchArguments = ["-uiTesting", "-uiTestingFreshFolder", "-uiTestingFirstLaunch", "-latestLastVisit", ""]
        app.launch()
        usleep(300_000); shot("first-launch-online-0.3s")
        sleep(1); shot("first-launch-online-1.3s")
        sleep(3); look("first-launch-online-4.3s")
        sleep(5); look("first-launch-online-9.3s")
    }

    // MARK: 9. The widget's preview

    func test09Widget() {
        app.launchArguments = ["-uiTesting", "-uiTestingWidgets"]
        app.launch()
        _ = app.staticTexts["Today's picture"].waitForExistence(timeout: 30)
        sleep(3)
        look("widget-preview")
        screensDown("widget", max: 4)
    }

    // MARK: 10. Landscape: Home, a card, Gallery, the viewer, an essay

    func test10Landscape() {
        launch()
        XCUIDevice.shared.orientation = .landscapeLeft; sleep(3)
        look("landscape-home")
        if openBand(4) { look("landscape-home-card-4") } else { look("landscape-home-scrolled") }
        tab("Gallery").tap(); sleep(2); look("landscape-gallery")
        let today = app.buttons["gallery-today"].firstMatch
        if today.exists { today.tap(); sleep(3); look("landscape-viewer"); pictureFrame("landscape"); any("viewer-close").tap(); sleep(2) }
        tab("Latest").tap(); sleep(2); look("landscape-latest")
        tab("Experiments").tap(); sleep(2); look("landscape-experiments")
        // An essay from Latest (a band's Read sits under the tab bar in a phone's landscape).
        tab("Latest").tap(); sleep(2)
        let h = screenSize().height
        if let row = snapButtons().first(where: { onScreen($0.frame) && $0.frame.minY > 60 && $0.frame.maxY < h - 60 && $0.frame.width > 200 }) {
            say("landscape reader from \(row.label)"); tapAt(row.frame); sleep(6); look("landscape-reader")
            if app.buttons["Contents"].firstMatch.exists { app.buttons["Contents"].firstMatch.tap(); sleep(2); look("landscape-contents"); closeSheet() }
            readerBack()
        }
        XCUIDevice.shared.orientation = .portrait; sleep(2)
    }
}
