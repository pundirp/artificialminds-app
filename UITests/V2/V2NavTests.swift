import XCTest
import UIKit

/// Logo and ways back, as a finger does them.
@MainActor
final class V2NavTests: V2Base {
    private func menuTile(_ id: String) {
        app.buttons["Menu"].firstMatch.tap()
        let t = app.buttons["tile-" + id].firstMatch
        check(t.waitForExistence(timeout: 10) && reach(t), "menu tile \(id)")
        t.tap()
        _ = t.waitForNonExistence(timeout: 10)
        sleep(4)
    }

    /// Three articles deep, then an experiment over them, then one tap.
    func test01LogoFromDepth() {
        start(Self.quiet)
        openCard(3)
        shot("card3-open")
        any("open-card-line").tap()
        guard pageUp("card text") else { return }
        shot("article-bar")
        buttons("article")
        check(!app.buttons["Back"].exists, "no Back button in the article")
        check(logo.label == "Home", "VoiceOver says Home for the logo: \(logo.label)")
        menuTile("4"); menuTile("5")
        shot("third-article")
        logo.tap()
        homeNow("home-from-three-deep")
        // An experiment over an article: close cross first, then the logo.
        openCard(2)
        if any("open-card-date").exists, reach(any("open-card-date"), x: isPad ? 0.75 : 0.5, 6) { any("open-card-date").tap() }
        guard pageUp("card date line") else { return }
        for way in ["cross", "logo"] {
            app.buttons["Menu"].firstMatch.tap()
            app.buttons["Full site map"].firstMatch.tap()
            let row = app.buttons["The Mirror Search"].firstMatch
            check(row.waitForExistence(timeout: 8) && reach(row), "experiment row in the site map")
            row.tap()
            check(any("experiment-trace").waitForExistence(timeout: 15), "experiment up over the article")
            sleep(4)
            shot("experiment-\(way)")
            buttons("experiment")
            let close = app.buttons["Close"].firstMatch
            check(close.isHittable && close.frame.minX > W.width - 70, "close cross at the right: \(close.frame)")
            if way == "cross" {
                close.tap(); sleep(2)
                check(!any("experiment-trace").exists && logo.exists, "the cross goes back to the article")
            } else {
                logo.tap()
                homeNow("home-from-experiment-over-article")
            }
        }
    }

    func test02HomeCards() {
        start(Self.quiet)
        for n in [1, 6, 12] {
            openCard(n)
            check(!cardsClosed || (isPad && n == 1), "card \(n) is open")
            shot("card\(n)-before-logo")
            homeLogo.tap(); sleep(2)
            check(cardsClosed && any("band-1").isHittable, "the logo closed card \(n) and Home is at its top")
            shot("card\(n)-after-logo")
        }
        // Two quick taps, and a tap while the card is still opening.
        any("band-1").tap(); homeLogo.tap(); homeLogo.tap(); sleep(3)
        check(cardsClosed, "quick taps leave Home closed")
        buttons("home")
        for t in ["Latest", "Gallery", "Experiments"] {
            tab(t).tap(); sleep(1); scroll(0.4)
            homeLogo.tap(); sleep(2)
            check(tab("Home").isSelected && cardsClosed, "the logo on \(t) goes Home")
        }
    }

    /// With no Back button: from an article to the list it came from.
    func test03WaysBack() {
        start(Self.quiet)
        // Search.
        app.buttons["Search"].firstMatch.tap()
        let field = app.textFields["search-field"].firstMatch
        check(field.waitForExistence(timeout: 10), "search is up")
        if !field.isHittable { sleep(2) }
        field.tap(); field.typeText("attention\n")
        sleep(3)
        shot("search-results")
        let row = app.buttons.matching(identifier: "search-row").element(boundBy: 0)
        check(row.waitForExistence(timeout: 10) && reach(row), "a result")
        let where0 = row.frame.minY
        row.tap()
        if pageUp("from search") {
            shot("article-from-search")
            // How near the edge must a finger begin? The strip is 16 points wide.
            for x in [44, 30, 22] as [CGFloat] {
                edgeBack(from: x)
                say("a swipe from \(Int(x)) pt: " + (logo.exists ? "nothing" : "went back"))
                if !logo.exists { break }
            }
            if logo.exists { edgeBack(from: 6) }
            check(field.waitForExistence(timeout: 6) && !logo.exists, "the edge swipe shows the results again")
            check((field.value as? String ?? "").contains("attention"), "the query is kept: \(String(describing: field.value))")
            check(row.exists && abs(row.frame.minY - where0) < 30, "the results stand where they were")
            shot("back-to-results")
            // The logo from a result, then no sheet comes back.
            row.tap()
            if pageUp("from search, second") { logo.tap(); homeNow("home-from-search") }
        }
        // Latest.
        tab("Latest").tap(); sleep(1); scroll(0.4)
        let latest = app.buttons.matching(NSPredicate(format: "label CONTAINS 'A Likely Story'")).firstMatch
        check(reach(latest), "a row in Latest")
        let y = latest.frame.minY
        latest.tap()
        if pageUp("from Latest") {
            edgeBack()
            check(!logo.exists && tab("Latest").isSelected, "the edge swipe goes back to Latest")
            check(abs(latest.frame.minY - y) < 30, "Latest at its place: \(y) then \(latest.frame.minY)")
            shot("back-to-latest")
        }
        // Settings and About.
        app.buttons["Menu"].firstMatch.tap(); sleep(1)
        app.buttons["Settings"].firstMatch.tap()
        check(any("settings-title").waitForExistence(timeout: 10), "Settings")
        let about = app.buttons["About Artificial Minds"].firstMatch
        check(reach(about), "About in Settings")
        about.tap()
        check(logo.waitForExistence(timeout: 20), "About is up"); sleep(4)
        shot("about-from-settings")
        edgeBack()
        check(any("settings-title").waitForExistence(timeout: 6) || about.waitForExistence(timeout: 3), "the edge swipe goes back to Settings")
        shot("back-to-settings")
    }

    /// An experiment opened from its tab: its cross, and whether an edge swipe also leaves it.
    func test04ExperimentWays() {
        start(Self.quiet)
        tab("Experiments").tap(); sleep(2)
        shot("experiments-tab")
        let row = button("The Mirror Search")
        check(reach(row), "an experiment's row")
        row.tap()
        check(any("experiment-trace").waitForExistence(timeout: 15), "experiment up"); sleep(4)
        shot("experiment-from-tab")
        edgeBack()
        say("an edge swipe in an experiment: " + (any("experiment-trace").exists ? "nothing" : "went back"))
        if any("experiment-trace").exists { app.buttons["Close"].firstMatch.tap(); sleep(2) }
        check(!any("experiment-trace").exists && tab("Experiments").isSelected, "back on the Experiments tab")
        row.tap(); _ = any("experiment-trace").waitForExistence(timeout: 15); sleep(3)
        logo.tap(); homeNow("home-from-experiment-tab")
    }

    /// The reading place and Continue Reading after a tap on the logo.
    func test05PlaceSurvivesTheLogo() {
        start(Self.quiet)
        openCard(3)
        any("open-card-read").tap()
        guard pageUp("open") else { return }
        for _ in 0..<7 { scroll(0.5) }
        sleep(24)   // the strip asks for 20 seconds of reading
        guard let before = topWords() else { return check(false, "no words read from the page") }
        shot("place-before")
        logo.tap()
        homeNow("home-after-reading")
        let strip = any("continue-reading")
        check(strip.exists, "Continue Reading shows after the logo")
        say("strip: \(strip.exists ? strip.label : "none") hint \(strip.exists ? String(describing: strip.value) : "")")
        openCard(3)
        any("open-card-read").tap()
        guard pageUp("again") else { return }
        sleep(3)
        shot("place-after-card")
        let after = topWords()
        check(after?.0 == before.0 && abs((after?.1 ?? 0) - before.1) < 12, "same place by the card: '\(before.0)' \(before.1) then '\(after?.0 ?? "-")' \(after?.1 ?? 0)")
        logo.tap(); sleep(3)
        if strip.exists {
            _ = reach(strip, x: isPad ? 0.2 : 0.5, 4)
            strip.tap()
            if pageUp("Continue Reading") {
                sleep(3); shot("place-after-strip")
                let s = topWords()
                check(s?.0 == before.0 && abs((s?.1 ?? 0) - before.1) < 12, "same place by Continue Reading: '\(s?.0 ?? "-")' \(s?.1 ?? 0)")
                edgeBack()
                say("after a swipe out of Continue Reading Home's cards are " + (cardsClosed ? "closed" : "open"))
            }
        }
    }

    /// An address from outside opens an article; the logo then shows Home. A quit after the logo comes back to Home.
    func test06DeepLinkThenLogo() {
        app.launchArguments = ["-uiTesting", "-uiTestingOffline", "-uiTestingForgetPlace", "-latestLastVisit", "", "-introDismissed", "YES"]
        app.open(URL(string: "https://artificial-minds.org/did-ai-write-this/a-likely-story.html")!)
        if pageUp("deep link, cold") { shot("deep-link"); logo.tap(); homeNow("home-from-deep-link") }
        // While running, on Latest, with an article already open under it.
        start(Self.quiet + ["-uiTestingLateAddress", "https://artificial-minds.org/can-artificial-minds-feel/c05-grammar-trap.html"])
        check(any("experiment-trace").waitForExistence(timeout: 25), "late address: the experiment is up"); sleep(3)
        logo.tap(); homeNow("home-from-late-experiment")
        // Quit after the logo.
        let keep = ["-uiTesting", "-uiTestingOffline", "-uiTestingRestore", "-latestLastVisit", "", "-introDismissed", "YES"]
        start(keep + ["-uiTestingForgetPlace"])
        openCard(4); any("open-card-read").tap()
        if pageUp("before the quit") {
            sleep(3); logo.tap(); sleep(2)
            app.terminate()
            start(keep); sleep(4)
            check(!logo.exists && cardsClosed, "after the logo and a quit the app opens on Home, cards closed")
            shot("relaunch-after-logo")
        }
    }

    func test07SpotlightThenLogo() {
        app.launchArguments = ["-uiTesting", "-uiTestingOffline", "-uiTestingForgetPlace", "-latestLastVisit", "", "-introDismissed", "YES"]
        app.launch()
        let trace = app.staticTexts.matching(NSPredicate(format: "identifier == 'app-trace' AND label CONTAINS 'spotlight query'")).firstMatch
        say("the app's own index query answered: \(trace.waitForExistence(timeout: 40))")
        sleep(20)
        XCUIDevice.shared.press(.home); sleep(2)
        let board = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let spot = XCUIApplication(bundleIdentifier: "com.apple.Spotlight")
        let pill = board.descendants(matching: .any)["spotlight-pill"].firstMatch
        if pill.waitForExistence(timeout: 3) { pill.tap() } else { board.swipeDown(velocity: .slow) }
        guard spot.wait(for: .runningForeground, timeout: 8) || spot.state == .runningBackground else { say("OPEN Spotlight did not open"); shot("spotlight-none"); return }
        let f = spot.searchFields.firstMatch.waitForExistence(timeout: 4) ? spot.searchFields.firstMatch : spot.textFields.firstMatch
        guard f.waitForExistence(timeout: 4) else { say("OPEN no search field"); shot("spotlight-none"); return }
        for (k, words) in ["Your Order Is on the Truck", "Folding a Protein, Folding a Shirt"].enumerated() {
            if k > 0, spot.buttons["Clear text"].firstMatch.exists { spot.buttons["Clear text"].firstMatch.tap() }
            f.typeText(words); sleep(10)
            shot("spotlight-\(k)")
            let hit = spot.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS[c] %@ AND elementType != 49 AND elementType != 45", words)).allElementsBoundByIndex
            say("Spotlight for '\(words)': \(hit.prefix(6).map { "\($0.elementType.rawValue) '\($0.label.prefix(60))' \($0.isHittable)" })")
            for h in hit where h.exists && h.isHittable {
                h.tap()
                if app.wait(for: .runningForeground, timeout: 6) { break }
                break
            }
            if app.state == .runningForeground {
                if pageUp("from Spotlight") { shot("spotlight-article"); logo.tap(); homeNow("home-from-spotlight") }
                return
            }
            say("OPEN no item of the app for these words"); spot.activate(); sleep(2)
        }
    }

    /// The logo during the opening of an article, twice in a row, and with the largest text and on its side.
    func test08LogoCorners() {
        start(Self.quiet)
        openCard(5)
        any("open-card-read").tap()
        if logo.waitForExistence(timeout: 10) { logo.tap() }
        homeNow("logo-while-opening")
        openCard(5); any("open-card-read").tap(); pageUp("double tap")
        logo.doubleTap()
        homeNow("logo-double-tap")
        openCard(5); any("open-card-read").tap(); pageUp("on its side")
        XCUIDevice.shared.orientation = .landscapeLeft; sleep(3)
        shot("article-landscape")
        if logo.isHittable { logo.tap() } else { check(false, "the logo can be tapped on its side") }
        sleep(3); shot("home-landscape")
        check(!logo.exists && !any("open-card-line").isHittable || isPad, "Home on its side, card closed")
        XCUIDevice.shared.orientation = .portrait; sleep(2)
        app.terminate()
        start(Self.quiet + ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        shot("ax5-home")
        openCard(2); shot("ax5-card")
        homeLogo.tap(); sleep(2)
        check(!any("open-card-line").exists || isPad, "largest text: the logo closes the card")
        openCard(2)
        if reach(any("open-card-line"), x: isPad ? 0.75 : 0.5, 4) { any("open-card-line").tap() }
        if pageUp("largest text") { shot("ax5-article"); buttons("ax5 article"); logo.tap(); sleep(2); shot("ax5-home-after") }
    }

    /// The words' place in the page before leaving and after coming back, by the logo and by the edge swipe, at three depths.
    func test09PlaceByLogoAndBySwipe() {
        func place(of words: String) -> CGFloat? {
            guard let web = try? app.webViews.firstMatch.snapshot() else { return nil }
            var y: CGFloat?
            func walk(_ s: XCUIElementSnapshot) {
                if y == nil, s.elementType == .staticText, s.label.hasPrefix(words) { y = s.frame.minY }
                s.children.forEach(walk)
            }
            walk(web)
            return y
        }
        start(Self.quiet)
        for depth in 1...3 {
            for way in ["logo", "swipe"] {
                openCard(3); any("open-card-read").tap()
                guard pageUp("depth \(depth), \(way)") else { return }
                sleep(2)
                if way == "logo" { for _ in 0..<4 { scroll(0.5) } } else { scroll(0.2) }
                sleep(6)
                guard let w = topWords(), let y0 = place(of: w.0) else { say("OPEN no words"); continue }
                shot("place-\(depth)-\(way)-a")
                if way == "logo" { logo.tap() } else { edgeBack() }
                sleep(3)
                if any("open-card-read").exists { any("open-card-read").tap() } else { openCard(3); any("open-card-read").tap() }
                pageUp("back, depth \(depth), \(way)"); sleep(3)
                shot("place-\(depth)-\(way)-b")
                let y1 = place(of: w.0)
                say("PLACE depth \(depth) \(way): '\(w.0.prefix(30))' \(y0) then \(y1.map { "\($0)" } ?? "gone"), moved \(y1.map { "\($0 - y0)" } ?? "?")")
                logo.tap(); sleep(2)
            }
        }
    }
}
