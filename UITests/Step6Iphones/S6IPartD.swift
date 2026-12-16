import XCTest
import UIKit

/// Step 6 iphones, part D: the hard conditions. Network gone from the first launch or lost midway, the site slow,
/// down or failing, the page's process killed, text sizes, accessibility settings, cold starts at addresses,
/// another day and time zone, a right-to-left language.
final class S6IPartD: S6IPartB {

    // MARK: Every native screen once, with pictures (used under each condition)

    func screensWalk(_ k: String, audits: Bool = false) {
        sleep(2); shot("\(k)-home")
        if audits { audit("\(k)-home") }
        let b2 = band(2)
        if b2.exists && b2.isHittable { b2.tap(); sleep(2); shot("\(k)-home-card2"); dragExact(from: 0.75, to: 0.4); sleep(1); shot("\(k)-home-card2-below") }
        tab("Latest").tap(); sleep(2); shot("\(k)-latest")
        tab("Gallery").tap(); sleep(3); shot("\(k)-gallery")
        tab("Experiments").tap(); sleep(2); shot("\(k)-experiments")
        dragExact(from: 0.8, to: 0.35); sleep(1); shot("\(k)-experiments-below")
        tab("Home").tap(); sleep(1)
        if searchFor("finch") {
            shot("\(k)-search-results")
            searchHeader("\(k)-search")
            if audits { audit("\(k)-search") }
        }
        closeSearch()
        openSheet("Settings"); sleep(1); shot("\(k)-settings")
        if audits { audit("\(k)-settings") }
        dragExact(from: 0.8, to: 0.35); sleep(1); shot("\(k)-settings-lower")
        dismissAnySheet()
        if openToday() {
            sleep(2); shot("\(k)-viewer")
            let about = app.buttons["viewer-about"].firstMatch
            if about.exists && about.isHittable { about.tap(); sleep(2); shot("\(k)-viewer-about"); about.tap(); sleep(1) }
            let vc = app.buttons["viewer-close"].firstMatch
            if vc.exists && vc.isHittable { vc.tap(); sleep(1) }
        }
        if openFromLatest(feelTitle) {
            waitShown(40); shot("\(k)-reader-top")
            dragExact(from: 0.8, to: 0.3); sleep(1); shot("\(k)-reader-below")
            if openContents() { shot("\(k)-contents"); if audits { audit("\(k)-contents") }; pullDown(fromY: 0.3) }
            readerBack()
        }
        if openExperiment("The Grammar Trap") { sleep(6); shot("\(k)-experiment-top"); closeExperiment() }
    }

    // MARK: Text sizes: the size comes from the plan (S6_SIZE)

    func testDSizes() {
        launch()
        closeIntro()
        let tag = clean(sizeArg ?? "default").replacingOccurrences(of: "UICTContentSizeCategory", with: "")
        screensWalk("size-\(tag)", audits: true)
        rotate(.landscapeLeft); sleep(1); shot("size-\(tag)-landscape"); rotate(.portrait)
    }

    // MARK: Accessibility settings on (the plan's setup a11y or invert)

    func testDA11y() {
        launch()
        closeIntro()
        let k = "a11y"
        screensWalk(k, audits: true)
        tab("Home").tap(); sleep(1)
        for b in [3, 6, 9] {
            let e = band(b)
            for _ in 0..<8 where !(e.exists && e.isHittable && e.frame.minY > 130 && e.frame.maxY < screenSize().height - 150) { dragExact(from: 0.72, to: 0.42) }
            if e.exists { mark("\(k)-band\(b)", window: 3, offsets: [0.3, 1.0], distinct: 3); e.tap(); sleep(2); shot("\(k)-band\(b)-open") }
        }
    }

    func testDInvert() {
        launch()
        closeIntro()
        shot("invert-home")
        if openToday() { sleep(2); shot("invert-viewer"); let vc = app.buttons["viewer-close"].firstMatch; if vc.exists { vc.tap(); sleep(1) } }
        tab("Gallery").tap(); sleep(3); shot("invert-gallery")
        if openFromLatest("A Talking Machine") { waitShown(40); dragExact(from: 0.8, to: 0.3); sleep(1); shot("invert-reader"); readerBack() }
    }

    // MARK: No network from the first launch

    func testDOfflineFirst() {
        launch(["-uiTestingOffline", "-uiTestingFirstLaunch", "-uiTestingFreshFolder"])
        sleep(4); shot("offfirst-start"); screenTexts("offfirst-start")
        let t = app.buttons["Try again"].firstMatch
        if t.exists { t.tap(); sleep(3); shot("offfirst-after-tryagain"); screenTexts("offfirst-after-tryagain") }
        if tab("Home").exists {
            tabsLine("offfirst")
            if openToday() { sleep(3); shot("offfirst-viewer"); let vc = app.buttons["viewer-close"].firstMatch; if vc.exists { vc.tap() } }
            if openFromLatest("A Likely Story") { sleep(8); shot("offfirst-essay"); readerBack() }
        }
        rotate(.landscapeLeft); shot("offfirst-landscape"); rotate(.portrait)
    }

    // MARK: The network lost midway: in an essay, in the gallery, in search, in a download

    func testDLostMid() {
        launch()
        closeIntro()
        if openFromLatest("Folding a Protein") {
            waitShown(40); dragExact(from: 0.8, to: 0.3); sleep(1); shot("lost-essay-before")
            note("lost-cut-1", host("net-off"))
            for _ in 0..<4 { flickUp(5000); usleep(800_000) }
            sleep(2); shot("lost-essay-scrolled")
            if openContents() { let r = contentsRows(); if r.count > 3 { _ = tapContentsRow(r[r.count - 2]); sleep(3); shot("lost-essay-jump") } else { pullDown(fromY: 0.3) } }
            readerBack()
            if openFromLatest("Same Camera, New Lens") { sleep(10); shot("lost-other-essay"); screenTexts("lost-other-essay"); readerBack() }
            if openExperiment("Where the Light Begins") { sleep(8); shot("lost-experiment"); closeExperiment() }
            tabsLine("lost")
            note("lost-back-1", host("net-on"))
        }
        // The gallery: pictures swiped while the site is cut.
        if openToday() {
            note("lost-cut-2", host("net-off"))
            var seen: [String] = []
            for i in 1...10 {
                app.swipeLeft(); usleep(1_500_000)
                seen.append("\(i): \(viewerStatus()) \(pictureId()) failed \(app.descendants(matching: .any)["picture-failed"].firstMatch.exists)")
                if i % 3 == 0 { shot("lost-viewer-\(i)") }
            }
            note("lost-viewer", seen.joined(separator: "\n"))
            note("lost-back-2", host("net-on"))
            sleep(5); shot("lost-viewer-after-back")
            let vc = app.buttons["viewer-close"].firstMatch
            if vc.exists && vc.isHittable { vc.tap(); sleep(1) }
        }
        // Search while cut.
        note("lost-cut-3", host("net-off"))
        if searchFor("lichen"), let r = searchRows().first {
            shot("lost-search-results")
            if tapRowMarked(r, "lost-search-open", offsets: [], distinct: 0) { sleep(8); shot("lost-search-landed"); screenTexts("lost-search-landed"); if app.buttons["Back"].firstMatch.exists { readerBack() } }
        }
        closeSearch()
        note("lost-back-3", host("net-on"))
        // A download cut midway.
        openSheet("Settings")
        let keeps = app.buttons.matching(NSPredicate(format: "label == 'Keep'"))
        if keeps.count > 0 {
            keeps.element(boundBy: keeps.count - 1).tap()
            sleep(4); shot("lost-keep-started"); note("lost-keep-started", describe(onScreen([.staticText, .button]).filter { $0.label.count > 1 }))
            note("lost-cut-4", host("net-off"))
            sleep(15); shot("lost-keep-cut-15s"); note("lost-keep-cut-15s", describe(onScreen([.staticText, .button]).filter { $0.label.count > 1 }))
            note("lost-back-4", host("net-on"))
            sleep(30); shot("lost-keep-back-30s"); note("lost-keep-back-30s", describe(onScreen([.staticText, .button]).filter { $0.label.count > 1 }))
            let stop = app.buttons["Stop"].firstMatch
            if stop.exists && stop.isHittable { stop.tap(); sleep(2); shot("lost-keep-stopped") }
        } else { note("lost-no-keep", describe(onScreen([.button]))) }
        dismissAnySheet()
        note("lost-final", host("net-on"))
    }

    // MARK: The site failing or down, and the page's process killed once

    func testDFailDown() {
        for (arg, k) in [("-uiTestingNetFail", "netfail"), ("-uiTestingSiteDown", "sitedown")] {
            app.launchArguments = app.launchArguments.filter { !$0.hasPrefix("-uiTestingNetFail") && !$0.hasPrefix("-uiTestingSiteDown") }
            launch([arg])
            closeIntro()
            sleep(3); shot("\(k)-home")
            if openFromLatest("Same Camera, New Lens") { sleep(12); shot("\(k)-essay"); screenTexts("\(k)-essay"); readerBack() }
            if openExperiment("The Mirror Search") { sleep(10); shot("\(k)-experiment"); closeExperiment() }
            if openToday() { app.swipeLeft(); sleep(3); shot("\(k)-viewer"); note("\(k)-viewer", "\(viewerStatus()) \(pictureId())"); let vc = app.buttons["viewer-close"].firstMatch; if vc.exists { vc.tap() } }
            if searchFor("protein") { shot("\(k)-search") }
            closeSearch()
            app.terminate()
        }
    }

    func testDKillWeb() {
        launch(["-uiTestingKillWebOnce"])
        closeIntro()
        if openFromLatest("Who Killed Aldous Finch") {
            let t0 = Date()
            shotsAfter("kill-essay", t0, [3, 10, 20])
            note("kill-trace", readerTraceTail(["kill", "terminat", "reload", "shown", "fail", "open"]))
            dragExact(from: 0.8, to: 0.3); sleep(1); shot("kill-essay-scrolled")
            readerBack()
        }
        if openFromLatest("How Attention Works") { sleep(10); shot("kill-second-essay"); readerBack() }
        if openExperiment("Human or Machine?") { sleep(8); shot("kill-experiment"); closeExperiment() }
    }

    // MARK: Cold starts at an essay, a chapter, an experiment and a picture

    func testDColdStarts() {
        launch()
        closeIntro()
        let cases: [(String, String)] = [
            ("cold-essay", "https://artificial-minds.org/did-ai-write-this/a-likely-story.html"),
            ("cold-chapter", "https://artificial-minds.org/artificial-mind-of-your-own/a-talking-machine-of-your-own.html#ch2"),
            ("cold-experiment", "https://artificial-minds.org/can-artificial-minds-feel/c05-grammar-trap.html"),
            ("cold-picture-first", "https://artificial-minds.org/stillpoint/collection.html#eight-hundred-years-on-one-stone"),
            ("cold-picture-99th", "https://artificial-minds.org/stillpoint/collection.html#the-egret-listening"),
        ]
        for (k, u) in cases {
            app.terminate(); sleep(2)
            coldOpen(u, k)
            sleep(4)
            shot("\(k)-settled"); state(k); screenTexts(k)
            note("\(k)-viewer", "viewer-close \(app.buttons["viewer-close"].firstMatch.exists) \(viewerStatus()) \(pictureId())")
        }
        // A warm start at an address: the app open on Gallery, a chapter address handed over.
        app.terminate(); launch(); closeIntro()
        tab("Gallery").tap(); sleep(2)
        XCUIDevice.shared.press(.home); sleep(2)
        coldOpen("https://artificial-minds.org/folding-a-protein-folding-a-shirt/folding-a-protein-folding-a-shirt.html", "warm-essay")
        sleep(4); shot("warm-essay-settled"); state("warm-essay")
    }

    // MARK: Another day and another time zone (the app's own clock zone), and region formats

    func todayLook(_ k: String) {
        sleep(3); shot("\(k)-home")
        tab("Gallery").tap(); sleep(3); shot("\(k)-gallery")
        let today = app.descendants(matching: .any)["gallery-today"].firstMatch
        note("\(k)-today", today.exists ? "'\(today.label)'" : "no gallery-today")
        if openToday() { sleep(2); note("\(k)-today-picture", "\(viewerStatus()) \(pictureId())"); shot("\(k)-today-viewer"); let vc = app.buttons["viewer-close"].firstMatch; if vc.exists { vc.tap(); sleep(1) } }
        tab("Latest").tap(); sleep(2); shot("\(k)-latest")
    }

    func testDDates() {
        for (zone, k) in [("Pacific/Pago_Pago", "tz-minus11"), ("Pacific/Kiritimati", "tz-plus14"), ("Asia/Kolkata", "tz-kolkata")] {
            app.launchEnvironment["TZ"] = zone
            launch()
            closeIntro()
            let f = DateFormatter()
            f.timeZone = TimeZone(identifier: zone)
            f.dateFormat = "yyyy-MM-dd HH:mm"
            note("\(k)-clock", "zone \(zone); now there " + f.string(from: Date()))
            todayLook(k)
            app.terminate()
        }
        app.launchEnvironment["TZ"] = nil
        app.launchArguments += ["-uiTestingWidgets"]
        for (zone, k) in [("Pacific/Pago_Pago", "wtz-minus11"), ("Pacific/Kiritimati", "wtz-plus14")] {
            app.launchEnvironment["TZ"] = zone
            launch(); sleep(5); shot("\(k)-widget-previews"); screenTexts("\(k)-widget-previews")
            app.terminate()
        }
        app.launchEnvironment["TZ"] = nil
        app.launchArguments = app.launchArguments.filter { $0 != "-uiTestingWidgets" }
        // The device's date moved by one day and by one month (the Mac's clock, which the simulator follows), each
        // for about a minute only, then put back.
        for (secs, k) in [(86400, "date-plus1day"), (2678400, "date-plus1month")] {
            note("\(k)-shift", host("date-shift \(secs)"))
            launch(); closeIntro()
            todayLook(k)
            app.terminate()
            note("\(k)-restore", host("date-restore"))
        }
        // Region formats: German numbers in the Keep sizes, a 24-hour clock.
        app.launchArguments += ["-AppleLocale", "de_DE"]
        launch(); closeIntro()
        openSheet("Settings"); sleep(1); shot("region-de-settings"); keepLines("region-de-settings"); dismissAnySheet()
        tab("Latest").tap(); sleep(2); shot("region-de-latest")
    }

    func keepLines(_ name: String) {
        note(name, describe(onScreen([.staticText, .button]).filter { $0.label.count > 1 }))
    }

    // MARK: A right-to-left language

    func testDRTL() {
        app.launchArguments += ["-AppleLanguages", "(ar)", "-AppleLocale", "ar_SA"]
        launch()
        closeIntro()
        note("rtl-direction", "layout direction from the tab bar order: " + ["Home", "Latest", "Gallery", "Experiments"].map { "\($0) x=\(Int(tab($0).frame.minX))" }.joined(separator: ", "))
        screensWalk("rtl")
        if openFromLatest("Who Killed Aldous Finch") { waitShown(40); edgeSwipeBack(); shotsOver("rtl-edge-swipe-left", [0.5, 2]); state("rtl-edge-swipe-left")
            if app.buttons["Back"].firstMatch.exists {
                let s = app.coordinate(withNormalizedOffset: CGVector(dx: 0.99, dy: 0.5)), e = app.coordinate(withNormalizedOffset: CGVector(dx: 0.4, dy: 0.5))
                s.press(forDuration: 0.05, thenDragTo: e); sleep(2); shot("rtl-edge-swipe-right"); state("rtl-edge-swipe-right")
            }
            if app.buttons["Back"].firstMatch.exists { readerBack() }
        }
        if openToday() { app.swipeLeft(); sleep(2); note("rtl-swipe-left", "\(viewerStatus()) \(pictureId())"); app.swipeRight(); sleep(2); note("rtl-swipe-right", "\(viewerStatus()) \(pictureId())"); shot("rtl-viewer-swiped") }
        rotate(.landscapeLeft); shot("rtl-landscape"); rotate(.portrait)
    }
}
