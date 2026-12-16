import XCTest

/// Step 6 duo, part D: hard conditions on the Duo's cover display.
final class S6DPartD: S6DBase {

    // The network lost in the middle of an essay, of the gallery, of a search and of a download of the gallery's pictures.
    func testD01NetworkLost() {
        launch(["-uiTesting", "-uiTestingFreshFolder"])
        sleep(5)
        if openFromLatest("Folding a Protein") {
            waitShown(); readerScroll(3)
            host("net-off"); sleep(2)
            readerScroll(6); sleep(2); shot("D01-essay-cut")
            if tapIf(app.buttons["Contents"].firstMatch, wait: 3) { sleep(1); let r = app.buttons.matching(NSPredicate(format: "label BEGINSWITH '5'")).firstMatch; if r.exists { r.tap() } else { closeTop() }; sleep(3); shot("D01-essay-cut-chapter") }
            whereAmI("D01 essay cut")
            back()
        }
        goTab("Gallery"); sleep(2); for _ in 0..<6 { app.swipeUp(velocity: .fast) }; sleep(3); shot("D01-gallery-cut")
        if openPicture(60) { sleep(4); shot("D01-viewer-cut"); viewerState("D01 viewer cut"); app.swipeLeft(); sleep(3); shot("D01-viewer-cut-next"); viewerState("D01 viewer cut next"); closeTop() }
        let n = searchFor("transformer")
        say("D01 search cut: \(n) rows"); shot("D01-search-cut")
        if firstResult().exists { firstResult().tap(); waitShown(20); sleep(2); shot("D01-search-cut-landed"); back() }
        clearSearchAndClose(); leaveToTabs()
        host("net-on"); sleep(3)
        // The gallery's pictures: Keep, then the network cut in the middle of the download.
        if tapIf(app.buttons["Settings"].firstMatch) {
            sleep(2)
            let keeps = app.buttons.matching(NSPredicate(format: "label == 'Keep'"))
            if keeps.count > 0 {
                keeps.element(boundBy: keeps.count - 1).tap(); sleep(4)
                say("D01 keeping before cut: \(any("keep-progress").exists ? any("keep-progress").label : "-")")
                host("net-off")
                for s in [5, 20, 40] { sleep(UInt32(s == 5 ? 5 : (s == 20 ? 15 : 20))); shot("D01-keep-cut-\(s)s"); say("D01 keep cut +\(s) s: progress=\(any("keep-progress").exists ? any("keep-progress").label : "-") texts=\(app.staticTexts.allElementsBoundByIndex.filter { $0.label.contains("MB") || $0.label.contains("connection") || $0.label.contains("files") }.map(\.label))") }
                host("net-on")
                for s in [10, 40] { sleep(UInt32(s == 10 ? 10 : 30)); shot("D01-keep-back-\(s)s"); say("D01 keep back +\(s) s: progress=\(any("keep-progress").exists ? any("keep-progress").label : "-") texts=\(app.staticTexts.allElementsBoundByIndex.filter { $0.label.contains("MB") || $0.label.contains("files") }.map(\.label))") }
            }
            leaveToTabs()
        }
    }

    // The site down, failing loads, and the web process killed once.
    func testD02SiteDownFailKill() {
        for (tag, sw) in [("sitedown", "-uiTestingSiteDown"), ("netfail", "-uiTestingNetFail")] {
            launch(["-uiTesting", "-uiTestingFreshFolder", sw])
            sleep(6)
            for t in ["Home", "Latest"] { goTab(t); sleep(2); shot("D02-\(tag)-\(t)"); say("D02 \(tag) \(t): offline line \(text("No connection").exists)") }
            if openFromLatest("A Likely Story") {
                let t0 = Date()
                for m in [3.0, 10, 25] { while Date().timeIntervalSince(t0) < m { usleep(200_000) }; shot(String(format: "D02-%@-essay-%02.0fs", tag, m)) }
                say("D02 \(tag) essay: \(trace("reader-trace", chars: 200)) tryagain \(app.buttons["Try again"].exists)")
                back()
            }
            goTab("Gallery"); sleep(3); shot("D02-\(tag)-gallery")
            if openPicture(40) { sleep(4); shot("D02-\(tag)-viewer"); viewerState("D02 \(tag)"); closeTop() }
            app.terminate()
        }
        launch(["-uiTesting", "-uiTestingForgetPlace", "-uiTestingKillWebOnce"])
        if openFromLatest("Who Learns Faster") {
            let t0 = Date()
            for m in [2.0, 5, 10, 20] { while Date().timeIntervalSince(t0) < m { usleep(200_000) }; shot(String(format: "D02-killweb-%02.0fs", m)) }
            say("D02 killweb: \(trace("reader-trace", chars: 300))")
            readerScroll(3); sleep(1); shot("D02-killweb-scrolled")
            back()
        }
    }

    // The system text size on every native screen and in Contents, and the reader's largest size with AX3.
    func testD03TextSizes() {
        for size in ["XS", "XXXL", "AX3", "AX5"] {
            launch(["-uiTesting", "-uiTestingForgetPlace"] + sizeArgs(size))
            sleep(2)
            shot("D03-\(size)-home")
            if bringBand(3) { band(3).tap(); sleep(2); shot("D03-\(size)-card3"); closeCard() }
            for t in ["Latest", "Gallery", "Experiments"] { goTab(t); sleep(2); shot("D03-\(size)-\(t)") }
            if openFromLatest("Who Learns Faster") {
                waitShown(); sleep(1)
                if tapIf(app.buttons["Contents"].firstMatch, wait: 3) { sleep(2); shot("D03-\(size)-contents"); closeTop() }
                if size == "AX3" { for _ in 0..<12 { if tapIf(app.buttons["More"].firstMatch, wait: 2) { usleep(500_000); if app.buttons["Larger"].exists && app.buttons["Larger"].isEnabled { app.buttons["Larger"].tap() } else { tapAway(); break } } }; sleep(1); readerScroll(3); shot("D03-AX3-reader-largest") }
                back()
            }
            if openPicture(1) { sleep(2); shot("D03-\(size)-viewer"); tapIf(any("viewer-about")); sleep(1); shot("D03-\(size)-viewer-about"); closeTop() }
            let n = searchFor("toddler"); say("D03 \(size) search \(n)"); shot("D03-\(size)-search"); clearSearchAndClose(); leaveToTabs()
            if tapIf(app.buttons["Settings"].firstMatch) { sleep(2); shot("D03-\(size)-settings"); app.swipeUp(velocity: .slow); sleep(1); shot("D03-\(size)-settings-down"); leaveToTabs() }
            if size == "AX5" { canonLarge() }
            app.terminate()
        }
    }

    func canonLarge() {
        guard openFromLatest("The AI-Future Canon") else { return }
        waitShown(); sleep(2)
        let web = app.webViews.firstMatch
        var card = web.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'Open details for Exhalation'")).firstMatch
        if !card.waitForExistence(timeout: 5) { card = web.staticTexts["Exhalation: Stories"].firstMatch }
        if scrollTo(card, steps: 80) {
            card.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap(); sleep(2); shot("D03-AX5-canon-popup")
            for i in 1...8 { web.swipeUp(velocity: .slow); sleep(1); if i % 2 == 0 { shot("D03-AX5-canon-popup-\(i)") } }
            let c = web.buttons["Close"].firstMatch; if c.exists { c.tap() }
        }
        back()
    }

    // Bold Text, Reduce Motion, Increase Contrast, Reduce Transparency, Button Shapes, Smart Invert: set on the Mac,
    // the app launched again, Home, a card, Latest, an essay and the viewer looked at; the audit on each screen.
    func testD04Accessibility() {
        let settings: [(String, String)] = [("bold", "a11y EnhancedTextLegibilityEnabled true"), ("contrast", "ui increase_contrast enabled"),
                                            ("transparency", "a11y EnhancedBackgroundContrastEnabled true"), ("shapes", "a11y ButtonShapesEnabled true"),
                                            ("invert", "a11y InvertColorsEnabled true"), ("motion", "a11y ReduceMotionEnabled true")]
        for (tag, cmd) in settings {
            host("a11y-reset")
            host(cmd)
            launch(["-uiTesting", "-uiTestingForgetPlace"])
            sleep(2); shot("D04-\(tag)-home")
            if bringBand(2) { let t0 = Date(); band(2).tap(); burst("D04-\(tag)-card", from: t0, seconds: 1.2, every: 0.4); closeCard() }
            goTab("Latest"); sleep(1); shot("D04-\(tag)-latest")
            if openFromLatest("A Likely Story") { waitShown(); sleep(1); shot("D04-\(tag)-reader"); back() }
            if openPicture(3) { sleep(2); shot("D04-\(tag)-viewer"); closeTop() }
            app.terminate()
        }
        host("a11y-reset")
        launch(["-uiTesting", "-uiTestingForgetPlace"])
        audit("D04-audit-home")
        if bringBand(6) { band(6).tap(); sleep(2); audit("D04-audit-card"); closeCard() }
        for t in ["Latest", "Gallery", "Experiments"] { goTab(t); sleep(2); audit("D04-audit-\(t)") }
        if openFromLatest("A Likely Story") { waitShown(); sleep(1); audit("D04-audit-reader"); if tapIf(app.buttons["Contents"].firstMatch, wait: 3) { sleep(1); audit("D04-audit-contents"); closeTop() }; back() }
        goTab("Experiments"); sleep(1); if tapIf(btn("The Mirror Search")) { sleep(5); audit("D04-audit-experiment"); closeTop() }
        if openPicture(2) { sleep(2); audit("D04-audit-viewer"); closeTop() }
        _ = searchFor("toddler"); audit("D04-audit-search"); clearSearchAndClose(); leaveToTabs()
        if tapIf(app.buttons["Settings"].firstMatch) { sleep(2); audit("D04-audit-settings"); leaveToTabs() }
    }

    // A cold start at an address: an essay, a chapter of an essay, a gallery picture (the app's own launch, 4.7).
    func testD05ColdAddresses() {
        let base = "https://artificial-minds.org/"
        for (tag, path) in [("essay", "did-ai-write-this/a-likely-story.html"), ("chapter", "artificial-mind-of-your-own/a-talking-machine-of-your-own.html#ch2"), ("picture", "stillpoint/collection.html#nearer-now"), ("gallery", "stillpoint/stillpoint.html")] {
            launch(["-uiTesting", "-uiTestingForgetPlace"])
            app.terminate(); sleep(2)
            let t0 = Date()
            app.open(URL(string: base + path)!)
            burst("D05-\(tag)", from: t0, seconds: 3, every: 0.6)
            sleep(5); shot("D05-\(tag)-8s")
            whereAmI("D05 \(tag)")
            if tag == "chapter" { let h = app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'How does it learn'")).firstMatch; say("D05 chapter heading \(h.exists ? "\(h.frame)" : "-")") }
            app.terminate()
        }
    }

    // A different time zone, a right-to-left system language and region: nothing breaks.
    func testD06Region() {
        launch(["-uiTesting", "-uiTestingForgetPlace"], env: ["TZ": "Pacific/Kiritimati"])
        goTab("Gallery"); sleep(2); shot("D06-tz-gallery"); say("D06 tz today: \(app.buttons["gallery-today"].firstMatch.exists ? app.buttons["gallery-today"].firstMatch.label : "-")")
        app.terminate()
        launch(["-uiTesting", "-uiTestingForgetPlace"], env: ["TZ": "Pacific/Pago_Pago"])
        goTab("Gallery"); sleep(2); say("D06 tz2 today: \(app.buttons["gallery-today"].firstMatch.exists ? app.buttons["gallery-today"].firstMatch.label : "-")")
        app.terminate()
        launch(["-uiTesting", "-uiTestingForgetPlace", "-AppleLanguages", "(ar)", "-AppleLocale", "ar_SA"])
        sleep(2); shot("D06-rtl-home")
        if bringBand(4) { band(4).tap(); sleep(2); shot("D06-rtl-card"); closeCard() }
        goTab("Latest"); sleep(1); shot("D06-rtl-latest")
        if openFromLatest("A Likely Story") { waitShown(); sleep(1); shot("D06-rtl-reader"); edgeSwipe(); shot("D06-rtl-after-edge"); leaveToTabs() }
        goTab("Gallery"); sleep(2); shot("D06-rtl-gallery")
        if openPicture(4) { sleep(2); shot("D06-rtl-viewer"); app.swipeLeft(); sleep(2); viewerState("D06 rtl after swipe left"); closeTop() }
        if tapIf(app.buttons["Settings"].firstMatch) { sleep(2); shot("D06-rtl-settings"); leaveToTabs() }
    }
}
