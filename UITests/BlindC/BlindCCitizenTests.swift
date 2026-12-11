import XCTest

/// Blind tester C, half 2: the app as a citizen of the system, on one mid-size iPhone.
final class BlindCCitizenTests: BlindCBase {

    // MARK: No network, then the network back

    /// The test switch: a first launch with nothing kept and nothing bundled, and one with the bundle as shipped.
    func test01OfflineSwitch() {
        launch(["-uiTesting", "-uiTestingOffline", "-uiTestingFirstLaunch"], waitHome: false)
        for i in 1...3 { sleep(2); shot("switch-firstlaunch-\(i)") }
        tree("switch-firstlaunch"); audit("switch-firstlaunch")
        if tapIf(app.buttons["Try again"].firstMatch, wait: 3) { sleep(4); shot("switch-firstlaunch-tryagain") }
        app.terminate()

        launch(["-uiTesting", "-uiTestingOffline", "-uiTestingFreshFolder"])
        sleep(4); screen("switch-fresh-home")
        tab("Latest").tap(); sleep(2); screen("switch-fresh-latest")
        // A piece that is not bundled: what does a tap do?
        if tapIf(btn("Folding a Protein")) { sleep(6); shot("switch-fresh-tap-unkept"); tree("switch-fresh-tap-unkept", maxLines: 300); back() }
        tab("Gallery").tap(); sleep(4); screen("switch-fresh-gallery")
        if tapIf(app.buttons["gallery-today"].firstMatch) { sleep(5); shot("switch-fresh-viewer"); closeTop() }
        app.swipeUp(); sleep(1)
        let pics = app.scrollViews.firstMatch.buttons
        if pics.count > 8 { pics.element(boundBy: 8).tap(); sleep(5); shot("switch-fresh-viewer-collection"); closeTop() }
        tab("Experiments").tap(); sleep(2); shot("switch-fresh-experiments")
        if tapIf(btn("The Mirror Search")) { sleep(8); shot("switch-fresh-experiment"); closeTop() }
        if tapIf(app.buttons["Keep for offline"].firstMatch, wait: 3) { sleep(2); shot("switch-fresh-keep-tapped"); tapIf(app.buttons["Done"].firstMatch, wait: 2) }
        if tapIf(app.buttons["Search"].firstMatch) {
            let f = app.textFields["search-field"]; f.tap(); f.typeText("toddler\n"); sleep(2); shot("switch-fresh-search")
            tapIf(app.buttons["Done"].firstMatch, wait: 2)
        }
    }

    /// The network cut for real (the site's addresses blocked on the Mac), on a first launch, then given back
    /// without a relaunch.
    func test02RealCutFirstLaunch() {
        host("net-off")
        launch(["-uiTesting", "-uiTestingFreshFolder"], waitHome: false)
        for i in 1...5 { sleep(2); shot("cut-fresh-\(i)") }
        _ = tab("Home").waitForExistence(timeout: 30)
        screen("cut-fresh-home")
        tab("Latest").tap(); sleep(2); shot("cut-fresh-latest")
        if tapIf(btn("Folding a Protein")) {
            for i in 1...4 { sleep(5); shot("cut-fresh-unkept-essay-\(i * 5)s") }
            note("cut-fresh-unkept-state", readerState())
            tree("cut-fresh-unkept-essay", maxLines: 300)
            if tapIf(app.buttons["Try again"].firstMatch, wait: 2) { sleep(8); shot("cut-fresh-unkept-tryagain") }
            back()
        }
        tab("Gallery").tap(); sleep(4); shot("cut-fresh-gallery")
        app.swipeUp(); sleep(1)
        let pics = app.scrollViews.firstMatch.buttons
        if pics.count > 8 { pics.element(boundBy: 8).tap(); sleep(8); shot("cut-fresh-viewer"); closeTop() }
        if tapIf(app.buttons["Search"].firstMatch) {
            let f = app.textFields["search-field"]; f.tap(); f.typeText("toddler\n"); sleep(2); shot("cut-fresh-search")
            tapIf(app.buttons["Done"].firstMatch, wait: 2)
        }
        // The network back, no relaunch
        host("net-on")
        tab("Home").tap()
        var last = 0
        for s in [5, 15, 30] { sleep(UInt32(s - last)); last = s; shot("cut-back-home-\(s)s") }
        tab("Gallery").tap(); sleep(5); shot("cut-back-gallery")
        app.swipeUp(); sleep(1)
        if pics.count > 8 { pics.element(boundBy: 8).tap(); sleep(8); shot("cut-back-viewer"); closeTop() }
        tab("Latest").tap(); sleep(2); shot("cut-back-latest")
        if tapIf(btn("Folding a Protein")) {
            let t = waitShown(40); sleep(2)
            note("cut-back-essay", "shown after \(t) s; \(readerState())")
            shot("cut-back-essay")
            back()
        }
        app.terminate()

        // Nothing bundled, nothing kept, no network: then the network back and Try again.
        host("net-off")
        launch(["-uiTesting", "-uiTestingFirstLaunch"], waitHome: false)
        for i in 1...4 { sleep(3); shot("cut-first-\(i * 3)s") }
        tree("cut-first"); audit("cut-first")
        host("net-on")
        sleep(10); shot("cut-first-net-back-10s")
        if tapIf(app.buttons["Try again"].firstMatch, wait: 3) {
            for i in 1...4 { sleep(3); shot("cut-first-tryagain-\(i * 3)s") }
        }
        tree("cut-first-after")
    }

    // MARK: Slow and failing loads

    func test03SlowAndFailing() {
        // Slow (the test switch: 20 s for every file of the reader)
        launch(["-uiTesting", "-uiTestingNetSlow"])
        if openFromLatest("How Attention Works") {
            var last = 0
            for s in [1, 4, 10, 18, 26] { sleep(UInt32(s - last)); last = s; shot("slow-reader-\(s)s") }
            note("slow-reader-state", readerState()); audit("slow-reader")
            back()
        }
        tab("Experiments").tap(); sleep(1)
        if tapIf(btn("The Grammar Trap")) { sleep(5); shot("slow-experiment-5s"); sleep(10); shot("slow-experiment-15s"); closeTop() }
        app.terminate()

        // Failing (the test switch)
        launch(["-uiTesting", "-uiTestingNetFail"])
        if openFromLatest("How Attention Works") {
            _ = app.staticTexts["This did not load."].waitForExistence(timeout: 25)
            sleep(1); screen("fail-reader", tree: true)
            if tapIf(app.buttons["Try again"].firstMatch, wait: 2) { sleep(1); shot("fail-reader-tryagain-1s"); sleep(6); shot("fail-reader-tryagain-7s") }
            back()
        }
        tab("Experiments").tap(); sleep(1)
        if tapIf(btn("The Grammar Trap")) { sleep(8); shot("fail-experiment"); tree("fail-experiment", maxLines: 300); closeTop() }
        tab("Gallery").tap(); sleep(3); shot("fail-gallery")
        app.terminate()

        // Failing for real: the site blocked, an essay never opened, then the network back and Try again.
        launch(["-uiTesting"])
        host("net-off")
        if openFromLatest("A Talking Machine of Your Own") {
            for i in 1...4 { sleep(5); shot("realfail-reader-\(i * 5)s") }
            note("realfail-reader-state", readerState())
            screen("realfail-reader", tree: true)
            host("net-on")
            sleep(3)
            if tapIf(app.buttons["Try again"].firstMatch, wait: 3) {
                let t = waitShown(40); sleep(2)
                note("realfail-tryagain", "shown after \(t) s; \(readerState())")
                shot("realfail-tryagain")
            } else { shot("realfail-no-tryagain") }
            back()
        }
        host("net-on")
        // Search with the network cut: the index is on the phone
        host("net-off")
        if tapIf(app.buttons["Search"].firstMatch) {
            let f = app.textFields["search-field"]; f.tap(); f.typeText("attention\n"); sleep(2); shot("realfail-search")
            let rows = app.buttons.matching(identifier: "search-row")
            if rows.count > 0 { rows.element(boundBy: 0).coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap(); sleep(15); shot("realfail-search-opened"); note("realfail-search-opened", readerState()); back() }
            else { tapIf(app.buttons["Done"].firstMatch, wait: 2) }
        }
        // The gallery's large picture with the network cut
        tab("Gallery").tap(); sleep(2); app.swipeUp(); app.swipeUp(); sleep(1)
        let pics = app.scrollViews.firstMatch.buttons
        if pics.count > 20 { pics.element(boundBy: 20).tap(); for i in 1...3 { sleep(4); shot("realfail-viewer-\(i * 4)s") }; closeTop() }
        host("net-on")
    }

    // MARK: Quit and relaunch, background, memory warning

    private func relaunch(_ label: String) {
        XCUIDevice.shared.press(.home)
        sleep(2)
        app.terminate()
        sleep(1)
        app.launchArguments = ["-uiTesting"]
        app.launch()
        sleep(5)
        shot("relaunch-\(label)")
        if app.staticTexts.matching(identifier: "reader-trace").firstMatch.exists { sleep(4); shot("relaunch-\(label)-later") }
    }

    func test04Relaunch() {
        launch()
        // Home with card 6 open
        if tapIf(btn("Who Killed Aldous Finch")) { sleep(2) }
        shot("before-home-card6"); relaunch("home-card6")
        // Latest scrolled
        tab("Latest").tap(); sleep(1); app.swipeUp(); app.swipeUp(); sleep(1); shot("before-latest-scrolled"); relaunch("latest-scrolled")
        // Gallery scrolled
        tab("Gallery").tap(); sleep(2); app.swipeUp(); app.swipeUp(); app.swipeUp(); sleep(1); shot("before-gallery-scrolled"); relaunch("gallery-scrolled")
        // Viewer on a picture
        tab("Gallery").tap(); sleep(2)
        if tapIf(app.buttons["gallery-today"].firstMatch) {
            sleep(2); for _ in 0..<4 { app.swipeLeft(); usleep(800_000) }
            sleep(2); shot("before-viewer-5"); relaunch("viewer-5")
            if app.buttons["Close"].firstMatch.exists { closeTop() }
        }
        // Experiments tab and an experiment
        tab("Experiments").tap(); sleep(1); shot("before-experiments"); relaunch("experiments")
        if tapIf(btn("The Stitched Movie")) { sleep(8); shot("before-experiment"); relaunch("experiment"); if app.buttons["Close"].firstMatch.exists { closeTop() } }
        // Reader part-way down
        if openFromLatest("Artificial Minds and the Law") {
            waitShown(); sleep(2); readerScroll(10); sleep(2)
            shot("before-reader-mid"); relaunch("reader-mid")
            // Contents open
            app.swipeDown(velocity: .slow)
            if tapIf(app.buttons["Contents"].firstMatch, wait: 3) { sleep(1); shot("before-contents"); relaunch("contents") }
        }
        // Search with a query
        if app.buttons["Back"].firstMatch.exists { back() }
        if tapIf(app.buttons["Search"].firstMatch) {
            let f = app.textFields["search-field"]; f.tap(); f.typeText("toddler\n"); sleep(2)
            shot("before-search"); relaunch("search")
            if app.buttons["Done"].firstMatch.exists { app.buttons["Done"].firstMatch.tap() }
        }
        // Settings open
        if tapIf(app.buttons["Settings"].firstMatch) { sleep(1); shot("before-settings"); relaunch("settings"); if app.buttons["Done"].firstMatch.exists { app.buttons["Done"].firstMatch.tap() } }
        // Quit straight from the reader without going home first (as the system ending the app)
        if openFromLatest("A Likely Story") {
            waitShown(); sleep(2); readerScroll(6); sleep(2); shot("before-kill-reader")
            app.terminate(); app.launchArguments = ["-uiTesting"]; app.launch(); sleep(8); shot("relaunch-kill-reader")
        }
    }

    func test05BackgroundAndMemory() {
        launch()
        guard openFromLatest("Your Order Is on the Truck") else { return XCTFail("no essay 8") }
        waitShown(); sleep(2); readerScroll(7); sleep(2)
        shot("bg-before")
        XCUIDevice.shared.press(.home)
        sleep(60)
        app.activate()
        sleep(1); shot("bg-after-60s-1s"); sleep(3); shot("bg-after-60s-4s")
        note("bg-after-state", readerState())
        // A memory warning in the reader and in the viewer
        let r = host("memwarn")
        sleep(3); shot("memwarn-reader")
        note("memwarn-result", r)
        readerScroll(2); sleep(1); shot("memwarn-reader-scrolled")
        back()
        tab("Gallery").tap(); sleep(2)
        if tapIf(app.buttons["gallery-today"].firstMatch) {
            sleep(2); host("memwarn"); sleep(3); shot("memwarn-viewer")
            app.swipeLeft(); sleep(2); shot("memwarn-viewer-next"); closeTop()
        }
        tab("Home").tap(); sleep(1); host("memwarn"); sleep(3); shot("memwarn-home")
        host("applog 6m")
        XCTAssertEqual(app.state, .runningForeground)
    }

    // MARK: Links from outside

    func test06LinksFromOutside() {
        let urls: [(String, String)] = [
            ("law", "https://artificial-minds.org/artificial-minds-and-the-law/artificial-minds-and-the-law.html"),
            ("chapter", "https://artificial-minds.org/artificial-mind-of-your-own/a-talking-machine-of-your-own.html#ch2"),
            ("gallery", "https://artificial-minds.org/stillpoint/stillpoint.html"),
            ("picture", "https://artificial-minds.org/stillpoint/collection.html#nearer-now"),
            ("experiment", "https://artificial-minds.org/can-artificial-minds-feel/c03-two-reports.html"),
            ("moved", "https://artificial-minds.org/did-ai-write-this/did-ai-write-this.html"),
            ("unknown", "https://artificial-minds.org/no-such-page.html"),
            ("root", "https://artificial-minds.org/"),
            ("search", "https://artificial-minds.org/site-map/site-map.html#q=toddler"),
            ("www", "https://www.artificial-minds.org/A-Salon-of-Witnesses/who-killed-aldous-finch.html"),
        ]
        launch()
        for (i, u) in urls.enumerated() {
            if i == 5 { app.terminate(); sleep(1) }   // from here on, the app is not running when the link comes
            if i < 5 { app.activate(); sleep(1); XCUIDevice.shared.press(.home); sleep(1) }
            let r = host("openurl \(u.1)")
            sleep(6)
            let who = "app=\(app.state.rawValue) safari=\(safari.state.rawValue)"
            note("url-\(u.0)", "\(u.1)\n\(r)\n\(who)")
            shot("url-\(u.0)")
            if safari.state == .runningForeground {
                sleep(4); shot("url-\(u.0)-safari")
                // Safari may offer the app in a banner: record it.
                tree("url-\(u.0)-safari", root: safari, maxLines: 120)
            }
            if app.state != .runningForeground && app.state != .runningBackground && app.state != .runningBackgroundSuspended {
                launch()
            }
        }
    }

    // MARK: Links to the outside

    func test07LinksToOutside() {
        launch()
        // Settings: About, Send a message, Privacy policy
        if tapIf(app.buttons["Settings"].firstMatch) {
            sleep(1)
            if tapIf(btn("About Artificial Minds")) { let t = waitShown(30); sleep(2); note("about", "\(t) s"); shot("settings-about"); readerScroll(4); shot("settings-about-down"); back() }
        }
        if tapIf(app.buttons["Settings"].firstMatch) {
            sleep(1)
            if tapIf(btn("Send a message")) {
                _ = safari.wait(for: .runningForeground, timeout: 20)
                _ = safari.webViews.firstMatch.waitForExistence(timeout: 40)
                sleep(6); shot("settings-message-safari")
                tree("settings-message-safari", root: safari, maxLines: 200)
                app.activate(); sleep(2); shot("settings-message-back")
            }
            if app.buttons["Done"].firstMatch.exists { app.buttons["Done"].firstMatch.tap(); sleep(1) }
        }
        if tapIf(app.buttons["Settings"].firstMatch) {
            sleep(1)
            if tapIf(btn("Privacy policy")) { let t = waitShown(30); sleep(2); note("privacy", "\(t) s"); shot("settings-privacy"); back() }
        }
        // Links inside an essay: one outside, one to another essay's chapter
        if openFromLatest("Who Learns Faster") {
            waitShown(); sleep(2)
            for (label, name) in [("Llama 3.1", "outside-llama"), ("Kalamang", "outside-kalamang")] {
                let link = app.webViews.links[label].firstMatch
                var n = 0
                while n < 25 && !(link.exists && link.isHittable) { readerScroll(1); n += 1 }
                if link.exists && link.isHittable {
                    shot("\(name)-before"); link.tap(); sleep(8)
                    note(name, "app=\(app.state.rawValue) safari=\(safari.state.rawValue)")
                    shot(name)
                    if safari.state == .runningForeground { app.activate(); sleep(2) }
                    shot("\(name)-back")
                } else { note(name, "link not found after \(n) scrolls") }
            }
            let inner = app.webViews.links["A Talking Machine of Your Own"].firstMatch
            var n = 0
            while n < 25 && !(inner.exists && inner.isHittable) { readerScroll(1); n += 1 }
            if inner.exists && inner.isHittable {
                inner.tap(); let t = waitShown(30); sleep(3)
                note("inner-link", "\(t) s; \(readerState())")
                shot("inner-link-landed"); back(); sleep(2); shot("inner-link-back")
            } else { note("inner-link", "not found") }
            back()
        }
        // The share links at the foot of an essay (Email, WhatsApp, LinkedIn, X, Bluesky), as on the website
        if openFromLatest("A Likely Story") {
            waitShown(); sleep(2)
            for _ in 0..<40 { readerScroll(1, velocity: .fast) }
            sleep(2); shot("foot-of-essay"); tree("foot-of-essay", root: app.webViews.firstMatch, maxLines: 400)
            for label in ["LinkedIn", "Bluesky", "X", "WhatsApp", "Email"] {
                let l = app.webViews.links[label].firstMatch
                if l.exists && l.isHittable {
                    l.tap(); sleep(8)
                    note("foot-\(label)", "app=\(app.state.rawValue) safari=\(safari.state.rawValue)")
                    shot("foot-\(label)")
                    if springboard.alerts.firstMatch.exists { shot("foot-\(label)-alert"); tree("foot-\(label)-alert", root: springboard, maxLines: 80); springboard.alerts.firstMatch.buttons.firstMatch.tap() }
                    if app.state != .runningForeground { app.activate(); sleep(2) }
                } else { note("foot-\(label)", "no such link on screen") }
            }
            back()
        }
    }

    // MARK: Share sheets and copied links

    func test08Share() {
        launch()
        // Reader
        if openFromLatest("Artificial Minds and the Law") {
            waitShown(); sleep(2)
            if tapIf(app.buttons["Share"].firstMatch) { _ = shareSheet("reader-law") }
            if tapIf(app.buttons["More"].firstMatch) { sleep(1); host("pbclear"); tapIf(app.buttons["Copy link"].firstMatch, wait: 2); sleep(1); note("reader-law-copylink", host("pbpaste")) }
            // Share part-way down, after a chapter jump
            app.swipeDown(velocity: .slow)
            if tapIf(app.buttons["Contents"].firstMatch, wait: 3) { sleep(1); tapIf(btn("3. "), wait: 2); sleep(3) }
            app.swipeDown(velocity: .slow)
            if tapIf(app.buttons["Share"].firstMatch) { _ = shareSheet("reader-law-ch3") }
            back()
        }
        if openFromLatest("Same Camera") {
            waitShown(); sleep(2)
            if tapIf(app.buttons["Share"].firstMatch) { _ = shareSheet("reader-lora") }
            back()
        }
        // Experiment
        tab("Experiments").tap(); sleep(1)
        if tapIf(btn("Where the Light Begins")) {
            sleep(6)
            if tapIf(app.buttons["Share"].firstMatch) { _ = shareSheet("experiment-light") }
            closeTop()
        }
        // Picture
        tab("Gallery").tap(); sleep(2)
        if tapIf(app.buttons["gallery-today"].firstMatch) {
            sleep(3)
            let title = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH '\u{201C}'")).firstMatch
            note("picture-title", title.exists ? title.label : "?")
            if tapIf(app.buttons["More"].firstMatch) { sleep(1); if tapIf(app.buttons["Share"].firstMatch, wait: 2) { _ = shareSheet("picture-today") } }
            if tapIf(app.buttons["More"].firstMatch) { sleep(1); host("pbclear"); tapIf(app.buttons["Copy link"].firstMatch, wait: 2); sleep(1); note("picture-copylink", host("pbpaste")) }
            app.swipeLeft(); app.swipeLeft(); sleep(2)
            note("picture2-title", title.exists ? title.label : "?")
            if tapIf(app.buttons["More"].firstMatch) { sleep(1); if tapIf(app.buttons["Share"].firstMatch, wait: 2) { _ = shareSheet("picture-plus2") } }
            closeTop()
        }
        // The gallery's own page and Home: do they offer Share at all?
        tree("gallery-buttons", maxLines: 120)
    }

    // MARK: Save to Photos

    func test09SaveToPhotos() {
        host("privacy reset photos-add")
        host("privacy reset photos")
        launch()
        tab("Gallery").tap(); sleep(2)
        guard tapIf(app.buttons["gallery-today"].firstMatch) else { return XCTFail("no today picture") }
        sleep(3)
        // First attempt: the prompt, then Don't Allow
        if tapIf(app.buttons["More"].firstMatch) { sleep(1); shot("photos-menu"); tapIf(app.buttons["Save to Photos"].firstMatch, wait: 2) }
        _ = systemAlert(tap: "Don", label: "photos-first")
        sleep(2); shot("photos-after-deny"); tree("photos-after-deny", maxLines: 200)
        // Second attempt after the denial
        if tapIf(app.buttons["More"].firstMatch) { sleep(1); tapIf(app.buttons["Save to Photos"].firstMatch, wait: 2) }
        _ = systemAlert(tap: nil, label: "photos-second", wait: 6)
        sleep(2); shot("photos-second-after-deny"); tree("photos-second-after-deny", maxLines: 200)
        closeTop()
        app.terminate()
        // Allow path
        host("privacy reset photos-add")
        launch()
        tab("Gallery").tap(); sleep(2)
        if tapIf(app.buttons["gallery-today"].firstMatch) {
            sleep(3)
            if tapIf(app.buttons["More"].firstMatch) { sleep(1); tapIf(app.buttons["Save to Photos"].firstMatch, wait: 2) }
            _ = systemAlert(tap: "Allow", label: "photos-allow")
            sleep(3); shot("photos-after-allow"); tree("photos-after-allow", maxLines: 200)
            // A second save
            if tapIf(app.buttons["More"].firstMatch) { sleep(1); tapIf(app.buttons["Save to Photos"].firstMatch, wait: 2) }
            sleep(3); shot("photos-second-save")
            closeTop()
        }
        let photos = XCUIApplication(bundleIdentifier: "com.apple.mobileslideshow")
        photos.launch(); sleep(6); shot("photos-app")
        let cont = photos.buttons["Continue"].firstMatch
        if cont.exists { cont.tap(); sleep(3); shot("photos-app-2") }
        app.activate(); sleep(1)
        // Revoked in Settings, then a save
        host("privacy revoke photos-add")
        app.terminate(); launch()
        tab("Gallery").tap(); sleep(2)
        if tapIf(app.buttons["gallery-today"].firstMatch) {
            sleep(3)
            if tapIf(app.buttons["More"].firstMatch) { sleep(1); tapIf(app.buttons["Save to Photos"].firstMatch, wait: 2) }
            _ = systemAlert(tap: nil, label: "photos-revoked", wait: 5)
            sleep(2); shot("photos-revoked-after")
        }
    }

    // MARK: The widget

    func test10Widget() {
        // The app's own drawing of the widget at its sizes (a test switch)
        launch(["-uiTesting", "-uiTestingWidgets"], waitHome: false)
        _ = app.staticTexts["Today's picture"].waitForExistence(timeout: 30)
        sleep(8); shot("widget-preview"); app.swipeUp(); sleep(2); shot("widget-preview-down")
        app.terminate()
        launch()
        sleep(5)
        XCUIDevice.shared.press(.home); sleep(2)
        shot("springboard")
        // Long press on the home screen, then Edit, then Add Widget
        springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.45)).press(forDuration: 2.0)
        sleep(2); shot("widget-jiggle"); tree("widget-jiggle", root: springboard, maxLines: 150)
        let edit = springboard.buttons.matching(NSPredicate(format: "label == 'Edit' OR label CONTAINS 'Add Widget'")).firstMatch
        if edit.waitForExistence(timeout: 3) { edit.tap(); sleep(2) }
        let add = springboard.buttons.matching(NSPredicate(format: "label CONTAINS 'Add Widget' OR label CONTAINS 'Widget'")).firstMatch
        if add.waitForExistence(timeout: 3) { add.tap(); sleep(3) }
        shot("widget-gallery"); tree("widget-gallery", root: springboard, maxLines: 200)
        let search = springboard.searchFields.firstMatch
        if search.waitForExistence(timeout: 3) { search.tap(); search.typeText("Artificial"); sleep(3); shot("widget-search") }
        let ours = springboard.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Artificial Minds' OR label CONTAINS \"Today's picture\"")).firstMatch
        if ours.waitForExistence(timeout: 4) {
            ours.tap(); sleep(3); shot("widget-sizes-1"); tree("widget-sizes", root: springboard, maxLines: 200)
            for i in 2...3 { springboard.swipeLeft(); sleep(2); shot("widget-sizes-\(i)") }
            springboard.swipeRight(); springboard.swipeRight(); sleep(1)
            for i in 1...3 {
                let addB = springboard.buttons.matching(NSPredicate(format: "label CONTAINS 'Add Widget'")).firstMatch
                if addB.waitForExistence(timeout: 3) { addB.tap(); sleep(4); shot("widget-added-\(i)") }
                if i < 3 {
                    let edit2 = springboard.buttons.matching(NSPredicate(format: "label == 'Edit' OR label CONTAINS 'Add Widget'")).firstMatch
                    if edit2.waitForExistence(timeout: 3) { edit2.tap(); sleep(2) }
                    let add2 = springboard.buttons.matching(NSPredicate(format: "label CONTAINS 'Add Widget' OR label CONTAINS 'Widget'")).firstMatch
                    if add2.waitForExistence(timeout: 3) { add2.tap(); sleep(3) }
                    if search.waitForExistence(timeout: 3) { search.tap(); search.typeText("Artificial"); sleep(2) }
                    if ours.waitForExistence(timeout: 3) { ours.tap(); sleep(2) }
                    for _ in 0..<i { springboard.swipeLeft(); sleep(1) }
                }
            }
        } else { note("widget", "the app's widget was not found in the widget gallery") }
        let done = springboard.buttons["Done"].firstMatch
        if done.waitForExistence(timeout: 3) { done.tap() }
        sleep(3); shot("widget-home-final")
        // Tap the widget: where does it lead?
        let w = springboard.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS \"Today's picture\" OR label CONTAINS 'Still Point'")).firstMatch
        if w.waitForExistence(timeout: 3) { w.tap(); sleep(5); shot("widget-tapped") }
        tree("widget-home-final", root: springboard, maxLines: 200)
    }

    // MARK: The owner's view: no test switch, the animations running

    func test11WithoutTestSwitch() {
        launch([], waitHome: false)
        _ = app.buttons["Home"].firstMatch.waitForExistence(timeout: 40)
        for i in 1...6 { shot(String(format: "live-home-%02d", i)); usleep(500_000) }
        let band = btn("A Likely Story")
        if band.waitForExistence(timeout: 5) { band.tap(); for i in 1...6 { shot(String(format: "live-card4-%02d", i)); usleep(400_000) } }
        tab("Latest").tap(); sleep(2); shot("live-latest")
        if tapIf(btn("How Attention Works")) {
            for i in 1...8 { shot(String(format: "live-reader-%02d", i)); usleep(400_000) }
            sleep(5); shot("live-reader-later")
            back()
        }
        tab("Gallery").tap(); sleep(3); shot("live-gallery")
        if tapIf(app.buttons["gallery-today"].firstMatch) { sleep(3); shot("live-viewer"); closeTop() }
        tab("Experiments").tap(); sleep(2); shot("live-experiments")
        XCUIDevice.shared.orientation = .landscapeLeft; sleep(3); tab("Home").tap(); sleep(2); shot("live-home-landscape")
        XCUIDevice.shared.orientation = .portrait; sleep(2)
    }

    // MARK: Every screen, audited

    func test12TourAudited() {
        launch(["-uiTesting", "-latestLastVisit", "", "-introDismissed", "NO"])
        tour("iphone")
        XCUIDevice.shared.orientation = .landscapeLeft; sleep(3)
        tour("iphone-landscape", audits: false)
        XCUIDevice.shared.orientation = .portrait
    }
}
