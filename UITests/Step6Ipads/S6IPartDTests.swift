import XCTest

/// Step 6 ipads, Part D: the hard conditions.
final class S6IPartDTests: S6IJourneys {

    // MARK: text sizes on every native screen and in Contents.

    func nativeScreens(_ tag: String) {
        for t in ["Home", "Latest", "Gallery", "Experiments"] { goTab(t); sleep(1); shot("\(tag)-\(t)") }
        goTab("Home"); sleep(1)
        if reachBand(3) { band(3).tap(); sleep(2); shot("\(tag)-home-card3") }
        if openSearch() { typeSearch("toddler"); shot("\(tag)-search"); clearSearch(); typeSearch("qqzxv"); shot("\(tag)-search-none"); closeSearch() }
        let s = app.buttons["Settings"].firstMatch
        if s.exists { s.tap(); sleep(2); shot("\(tag)-settings"); app.swipeUp(); sleep(1); shot("\(tag)-settings-bottom"); closeSearch() }
        if openTodaysPicture() { sleep(2); shot("\(tag)-viewer"); let a = any("viewer-about"); if a.exists { a.tap(); sleep(1); shot("\(tag)-viewer-i") }; closeTop() }
        if openFromLatest("Who Learns Faster") { waitShown(); tapContents(); shot("\(tag)-contents"); closeTop() }
    }

    func testD1TextSizes() {
        for (cat, tag) in [(xs, "xs"), ("", "default"), (xxxl, "xxxl"), (ax3, "ax3"), (ax5, "ax5")] {
            launch((cat.isEmpty ? [] : size(cat)) + ["-uiTestingForgetPlace"])
            nativeScreens(tag)
            app.terminate()
        }
    }

    /// The reader's own size at its largest with the system at AX3.
    func testD1ReaderLargestAtAX3() {
        launch(size(ax3) + ["-uiTestingForgetPlace"])
        if openFromLatest("Who Learns Faster") {
            waitShown()
            readerMore("Larger", times: 20)
            look("ax3-reader-largest-top")
            tapContents()
            let r = app.buttons.matching(NSPredicate(format: "label BEGINSWITH '4'")).firstMatch
            if r.exists && r.isHittable { r.tap(); sleep(3) }
            let f9 = pageText("FIGURE 9")
            if swipeTo(f9, max: 40) { look("ax3-reader-largest-fig9") } else { shot("ax3-reader-largest-ch4") }
            readerMore("Smaller", times: 20)
            closeTop()
        }
    }

    // MARK: accessibility settings, set in the Settings app, then the app's screens.

    func a11yScreens(_ tag: String) {
        launch(["-uiTestingForgetPlace"])
        sleep(2)
        look("\(tag)-home")
        if reachBand(2) { band(2).tap(); sleep(2); shot("\(tag)-card2") }
        if openFromLatest("Your Order Is on the Truck") { waitShown(); shot("\(tag)-reader"); tapContents(); shot("\(tag)-contents"); closeTop() }
        if openTodaysPicture() { sleep(2); shot("\(tag)-viewer"); closeTop() }
        if openExperiment("Human or Machine") { sleep(4); shot("\(tag)-experiment"); closeTop() }
        if openSearch() { typeSearch("toddler"); shot("\(tag)-search"); closeSearch() }
        let s = app.buttons["Settings"].firstMatch
        if s.exists { s.tap(); sleep(2); shot("\(tag)-settings"); closeSearch() }
        app.terminate()
    }

    func testD2BoldText() { setAccessibility("Display & Text Size", "Bold Text", on: true); a11yScreens("bold"); setAccessibility("Display & Text Size", "Bold Text", on: false) }
    func testD2IncreaseContrast() { setAccessibility("Display & Text Size", "Increase Contrast", on: true); a11yScreens("contrast"); setAccessibility("Display & Text Size", "Increase Contrast", on: false) }
    func testD2ReduceTransparency() { setAccessibility("Display & Text Size", "Reduce Transparency", on: true); a11yScreens("transparency"); setAccessibility("Display & Text Size", "Reduce Transparency", on: false) }
    func testD2ButtonShapes() { setAccessibility("Display & Text Size", "Button Shapes", on: true); a11yScreens("shapes"); setAccessibility("Display & Text Size", "Button Shapes", on: false) }
    func testD2SmartInvert() { setAccessibility("Display & Text Size", "Smart Invert", on: true); a11yScreens("invert"); setAccessibility("Display & Text Size", "Smart Invert", on: false) }
    func testD2ReduceMotion() {
        setAccessibility("Motion", "Reduce Motion", on: true)
        launch(mode: .trace)
        recStart("reduce-motion")
        for n in [2, 5, 8] { if reachBand(n) { mark("rm-band\(n)"); band(n).tap(); _ = burst("rm-band\(n)", seconds: 1.2, saveAt: [0.2, 1.1]) } }
        if openSearch() { typeSearch("toddler"); let r = firstRow; if r.exists { mark("rm-land"); r.tap(); _ = burst("rm-land", seconds: 2, saveAt: [0.2, 0.6, 1.9]) } }
        recStop("reduce-motion")
        app.terminate()
        setAccessibility("Motion", "Reduce Motion", on: false)
    }

    // MARK: the accessibility audit on every screen.

    func testD3Audits() {
        launch(["-uiTestingForgetPlace"])
        sleep(2)
        for t in ["Home", "Latest", "Gallery", "Experiments"] { goTab(t); sleep(2); audit(t) }
        goTab("Home")
        if reachBand(3) { band(3).tap(); sleep(2); audit("home-card-open") }
        if openSearch() { typeSearch("toddler"); audit("search-results"); closeSearch() }
        let s = app.buttons["Settings"].firstMatch
        if s.exists { s.tap(); sleep(2); audit("settings"); closeSearch() }
        if openTodaysPicture() { sleep(2); audit("viewer"); closeTop() }
        if openExperiment("The Grammar Trap") { sleep(4); audit("experiment"); closeTop() }
        if openFromLatest("Who Killed Aldous Finch") { waitShown(); audit("reader"); tapContents(); audit("reader-contents"); closeTop() }
    }

    // MARK: network: the page process killed once; a gallery download cut halfway.

    func testD4KillWeb() {
        launch(["-uiTestingKillWebOnce", "-uiTestingForgetPlace"])
        if openFromLatest("Folding a Protein") {
            for t in [2, 5, 10, 20] { sleep(t == 2 ? 2 : (t == 5 ? 3 : (t == 10 ? 5 : 10))); shot("killweb-\(t)s") }
            look("killweb-20s")
            traceTail("killweb", lines: 14)
            for _ in 0..<5 { web.swipeUp() }
            shot("killweb-scrolled")
            closeTop()
        }
        if openExperiment("The Stitched Movie") { sleep(6); look("killweb-experiment"); closeTop() }
    }

    func testD4DownloadCut() {
        launch(["-uiTestingForgetPlace", "-uiTestingFreshFolder"])
        let s = app.buttons["Settings"].firstMatch
        guard s.waitForExistence(timeout: 5) else { return }
        s.tap(); sleep(2)
        func figures(_ step: String) {
            let t = app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'MB' OR label CONTAINS 'Kept' OR label CONTAINS 'On this device' OR label CONTAINS 'files'")).allElementsBoundByIndex.map { $0.label }
            say("figures \(step): " + t.joined(separator: " | "))
        }
        figures("start")
        let keeps = app.buttons.matching(NSPredicate(format: "label == 'Keep'"))
        guard keeps.count > 0 else { say("no Keep"); return }
        keeps.element(boundBy: keeps.count - 1).tap()
        sleep(4); figures("keeping-4s"); shot("download-keeping")
        cutNetwork()
        for t in [5, 20, 40] { sleep(t == 5 ? 5 : (t == 20 ? 15 : 20)); figures("cut-\(t)s"); if t != 20 { look("download-cut-\(t)s") } }
        restoreNetwork()
        for t in [10, 40, 80] { sleep(t == 10 ? 10 : (t == 40 ? 30 : 40)); figures("restored-\(t)s") }
        look("download-restored")
        closeSearch()
        // The app killed during a download, and the figures after the next launch.
        app.buttons["Settings"].firstMatch.tap(); sleep(2)
        let rem = app.buttons.matching(NSPredicate(format: "label == 'Remove'"))
        if rem.count > 0 { rem.element(boundBy: rem.count - 1).tap(); sleep(3) }
        let k2 = app.buttons.matching(NSPredicate(format: "label == 'Keep'"))
        if k2.count > 0 { k2.element(boundBy: k2.count - 1).tap(); sleep(5); figures("keeping-before-kill") }
        app.terminate()
        launch(["-uiTestingForgetPlace"])
        app.buttons["Settings"].firstMatch.tap(); sleep(3)
        figures("after-kill-relaunch")
        look("download-after-kill")
        sleep(30); figures("after-kill-30s")
        closeSearch()
    }

    // MARK: the widget: the system's widget gallery with its three sizes, and the app's own preview.

    func testD5WidgetGallery() {
        launch()
        sleep(10)
        app.terminate()
        XCUIDevice.shared.press(.home); sleep(2)
        let sb = springboard
        sb.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.55)).press(forDuration: 2.0); sleep(2)
        let edit = sb.buttons.matching(NSPredicate(format: "label == 'Edit'")).firstMatch
        if edit.waitForExistence(timeout: 3) { edit.tap(); sleep(2) }
        let add = sb.buttons.matching(NSPredicate(format: "label CONTAINS 'Add Widget' OR label == 'Widgets'")).firstMatch
        if add.waitForExistence(timeout: 3) { add.tap(); sleep(3) }
        let field = sb.searchFields.firstMatch
        if field.exists { field.tap(); field.typeText("Artificial"); sleep(2) }
        let cell = sb.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Artificial Minds'")).firstMatch
        if cell.exists { cell.tap(); sleep(3) }
        for i in 0..<3 { look("widget-size-\(i)"); sb.swipeLeft(); sleep(2) }
        XCUIDevice.shared.press(.home); sleep(1)
        XCUIDevice.shared.press(.home); sleep(1)
        launch(["-uiTestingWidgets"], waitHome: false)
        sleep(5)
        look("widget-preview")
        for _ in 0..<2 { app.swipeUp(); sleep(1); shot("widget-preview-more") }
    }

    // MARK: a cold start at an address (the app's own route, never Safari).

    func testD6ColdAddresses() {
        launch()
        app.terminate()
        let urls = ["https://artificial-minds.org/lora-fine-tuning/same-camera-new-lens.html",
                    "https://artificial-minds.org/artificial-mind-of-your-own/a-talking-machine-of-your-own.html#ch2",
                    "https://artificial-minds.org/stillpoint/collection.html#nearer-now",
                    "https://artificial-minds.org/can-artificial-minds-feel/c05-grammar-trap.html"]
        for (i, u) in urls.enumerated() {
            app.launchArguments = ["-uiTesting", "-introDismissed", "YES"]
            mark("cold\(i)")
            app.open(URL(string: u)!)
            _ = burst("cold\(i)", seconds: 3, saveAt: [0.5, 2.9])
            sleep(5)
            look("cold\(i)-8s")
            barState("cold\(i)")
            closeTop()
            shot("cold\(i)-closed")
            app.terminate(); sleep(2)
        }
    }

    // MARK: time zone, region, a right-to-left system language.

    func testD7Locale() {
        app.launchEnvironment["TZ"] = "Pacific/Kiritimati"
        launch(["-uiTestingForgetPlace"])
        goTab("Gallery"); sleep(2); look("tz-kiritimati-gallery")
        app.terminate()
        app.launchEnvironment["TZ"] = "Pacific/Pago_Pago"
        launch(["-uiTestingForgetPlace"])
        goTab("Gallery"); sleep(2); look("tz-pago-gallery")
        app.terminate()
        app.launchEnvironment.removeValue(forKey: "TZ")
        launch(["-AppleLanguages", "(ar)", "-AppleLocale", "ar_SA", "-uiTestingForgetPlace"])
        sleep(2)
        nativeScreensShort("rtl")
        app.terminate()
        launch(["-AppleLanguages", "(de)", "-AppleLocale", "de_DE", "-uiTestingForgetPlace"])
        nativeScreensShort("de")
    }

    func nativeScreensShort(_ tag: String) {
        look("\(tag)-home")
        for t in ["Latest", "Gallery", "Experiments"] { goTab(t); sleep(1); shot("\(tag)-\(t)") }
        if openFromLatest("Who Killed Aldous Finch") { waitShown(); look("\(tag)-reader"); tapContents(); shot("\(tag)-contents"); closeTop() }
        if openTodaysPicture() { sleep(2); shot("\(tag)-viewer"); closeTop() }
        let s = app.buttons["Settings"].firstMatch
        if s.exists { s.tap(); sleep(2); shot("\(tag)-settings"); closeSearch() }
    }

    // MARK: D8: windows. iPadOS 27 has no Split View or Slide Over in the old sense; windowed apps and Stage Manager
    // give every width from 375 pt up. The window is resized by its corner, as a person drags it.

    func winNote(_ step: String) {
        let w = app.windows.firstMatch
        say("window \(step): \(w.exists ? "\(w.frame)" : "none") screen=\(XCUIScreen.main.screenshot().image.size)")
    }

    func resizeWindow(to width: CGFloat, height: CGFloat? = nil) {
        let f = app.windows.firstMatch.frame
        let sbc = springboard.coordinate(withNormalizedOffset: .zero)
        let from = sbc.withOffset(CGVector(dx: f.maxX - 6, dy: f.maxY - 6))
        let to = sbc.withOffset(CGVector(dx: f.minX + width, dy: height.map { f.minY + $0 } ?? (f.maxY - 6)))
        from.press(forDuration: 0.6, thenDragTo: to, withVelocity: .slow, thenHoldForDuration: 0.5)
        sleep(2)
    }

    func windowJourney(_ tag: String) {
        winNote(tag)
        goTab("Home"); sleep(1); shot("\(tag)-home")
        if reachBand(6) { band(6).tap(); sleep(2); shot("\(tag)-card6") }
        goTab("Latest"); sleep(1); shot("\(tag)-latest")
        if openFromLatest("Who Killed Aldous Finch") {
            waitShown(); look("\(tag)-essay")
            tapContents(); shot("\(tag)-contents"); closeTop()
        }
        goTab("Gallery"); sleep(1); shot("\(tag)-gallery")
        if openTodaysPicture() { sleep(2); shot("\(tag)-viewer"); closeTop() }
        goTab("Experiments"); sleep(1); shot("\(tag)-experiments")
        if openSearch() { typeSearch("toddler"); shot("\(tag)-search"); closeSearch() }
    }

    func testD8Windows() {
        setMultitasking("Windowed Apps")
        launch()
        sleep(2)
        windowJourney("win-start")
        for w in [CGFloat(375), 500, 640, 760] {
            resizeWindow(to: w)
            windowJourney("win-\(Int(w))")
        }
        // Short and wide: a landscape-like window in portrait.
        resizeWindow(to: 700, height: 520)
        windowJourney("win-short")
        app.terminate()
        setMultitasking("Stage Manager")
        launch()
        sleep(2)
        windowJourney("stage-start")
        resizeWindow(to: 420)
        windowJourney("stage-420")
        app.terminate()
        setMultitasking("Full Screen Apps")
    }
}
