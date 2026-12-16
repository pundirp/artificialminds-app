import XCTest

/// Step 6 duo, part B (second half): Share, the viewer's zoom, the Canon's pop-up, the experiments' end links and
/// companion lines, Contents at the largest sizes, and the Duo's POLISH rows of yesterday.
final class S6DPartB2: S6DBase {

    // F4 and F5 (4.6: the first sheet after a boot is the system's; judge the second): reader and experiment, twice each.
    func testB09ShareTwice() {
        launch(["-uiTesting", "-uiTestingForgetPlace"])
        if openFromLatest("Artificial Minds and the Law") {
            waitShown(); sleep(2); readerScroll(4); sleep(1)
            for k in 1...2 {
                let t = shareAndWatch("F4-reader-\(k)", button: app.buttons["Share"].firstMatch)
                say("F4 reader share \(k): sheet at \(t) s; trace: \(trace("reader-trace", chars: 260))")
            }
            shot("F4-reader-after-shares")
            back()
        }
        goTab("Experiments"); sleep(2)
        if tapIf(btn("The Stitched Movie")) {
            sleep(5)
            for k in 1...2 {
                let t = shareAndWatch("F5-experiment-\(k)", button: app.buttons["Share"].firstMatch)
                say("F5 experiment share \(k): sheet at \(t) s; trace: \(trace("experiment-trace", chars: 260))")
            }
            shot("F5-experiment-after-shares")
            closeTop()
        }
        if openPicture(2) {
            let more = app.buttons["More"].firstMatch
            if tapIf(more) { sleep(1); shot("viewer-more-menu"); controls("viewer-more")
                let t = shareAndWatch("viewer-share", button: app.buttons["Share"].firstMatch)
                say("viewer share: sheet at \(t) s")
            }
            closeTop()
        }
    }

    // F17: the viewer zooms by double tap and by a pinch at scale 6 on the picture itself (4.6).
    func testB10ViewerZoom() {
        launch(["-uiTesting", "-uiTestingForgetPlace"])
        guard openPicture(0) else { return }
        sleep(3)
        let p = viewerPicture()
        say("F17 open: \(p.exists ? "\(p.identifier) \(p.frame)" : "-")")
        shot("F17-open")
        p.doubleTap(); sleep(2)
        say("F17 after double tap: \(viewerPicture().frame)")
        shot("F17-double-tap")
        viewerPicture().doubleTap(); sleep(2)
        say("F17 after second double tap: \(viewerPicture().frame)")
        shot("F17-double-tap-out")
        viewerPicture().pinch(withScale: 6, velocity: 3); sleep(2)
        say("F17 after pinch 6: \(viewerPicture().frame)")
        shot("F17-pinch-6")
        viewerPicture().pinch(withScale: 0.2, velocity: -3); sleep(2)
        shot("F17-pinch-back")
        if tapIf(any("viewer-about")) { sleep(1); shot("viewer-about"); let n = any("viewer-note"); say("viewer note: \(n.exists ? n.label.prefix(200) : "-")"); tapIf(any("viewer-about"), wait: 1) }
        closeTop()
    }

    // F6, F7: the Canon's book pop-up at the default size (the largest sizes are in part D); Escape is a simulator limit.
    func testB11Canon() {
        launch(["-uiTesting", "-uiTestingForgetPlace"])
        canonPopup("default")
    }

    func canonPopup(_ tag: String) {
        guard openFromLatest("The AI-Future Canon") else { return }
        waitShown(); sleep(3)
        shot("canon-\(tag)-top")
        let web = app.webViews.firstMatch
        var card = web.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'Open details for Exhalation'")).firstMatch
        if !card.waitForExistence(timeout: 5) { card = web.staticTexts["Exhalation: Stories"].firstMatch }
        guard scrollTo(card) else { say("canon \(tag): card not reached"); shot("canon-\(tag)-no-card"); back(); return }
        shot("canon-\(tag)-card")
        card.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap(); sleep(2)
        shot("canon-\(tag)-popup")
        let close = web.buttons["Close"].firstMatch
        say("canon \(tag): popup close \(close.exists ? "\(close.frame)" : "-")")
        for i in 1...6 {
            web.swipeUp(velocity: .slow); sleep(1)
            let b = web.staticTexts["The Builder"].firstMatch
            if b.exists && b.frame.minY > 0 && b.frame.maxY < winFrame.maxY { shot("canon-\(tag)-verdicts"); say("canon \(tag): Builder \(b.frame), Historian \(web.staticTexts["The Historian"].firstMatch.frame), Sage \(web.staticTexts["The Sage"].firstMatch.frame)"); break }
            if i == 6 { shot("canon-\(tag)-popup-down") }
        }
        if close.exists { close.tap(); sleep(1) }
        shot("canon-\(tag)-closed")
        whereAmI("canon \(tag) closed")
        back()
    }

    // F19 and S4-duo-01: the experiments' end links and companion lines, timed; Back afterwards.
    func testB12ExperimentLinks() {
        launch(["-uiTesting", "-uiTestingForgetPlace"])
        for name in ["Human or Machine?", "The Mirror Search", "The Grammar Trap"] {
            goTab("Experiments"); sleep(2)
            guard tapIf(btn(name)) else { say("no experiment \(name)"); continue }
            let t0 = Date()
            for m in [0.5, 1.0, 2.0, 3.0, 5.0] {
                while Date().timeIntervalSince(t0) < m { usleep(50_000) }
                shot(String(format: "A14-%@-open-%.1fs", String(name.prefix(12)).replacingOccurrences(of: " ", with: "_"), m))
            }
            say("A14 \(name): \(trace("experiment-trace", chars: 200))")
            if name == "The Mirror Search" { controls("B14-experiment-bar") }
            // The companion line at the top: "From the essay ..."
            let comp = app.webViews.firstMatch.links.matching(NSPredicate(format: "label CONTAINS 'From the essay' OR label CONTAINS 'Can artificial minds feel'")).firstMatch
            say("F11 \(name) companion: \(comp.exists ? "\(comp.label.prefix(80)) \(comp.frame)" : "-")")
            shot("F11-\(name.prefix(8))-top")
            // The end link.
            let end = webText("Back to the essay")
            if scrollTo(end, steps: 90) {
                shot("F19-\(name.prefix(8))-end-link")
                let t1 = Date()
                end.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
                let backB = app.buttons["Back"].firstMatch
                let ok = backB.waitForExistence(timeout: 20)
                let shown = waitShown(20)
                say(String(format: "F19 %@ end link: Back %@ at %.1f s, shown %.1f", name, ok ? "yes" : "no", Date().timeIntervalSince(t1), shown))
                burst("F19-\(name.prefix(8))-after", from: t1, seconds: 1, every: 0.5)
                sleep(2); shot("F19-\(name.prefix(8))-landed")
                whereAmI("F19 \(name)")
                back(); sleep(1)
                shot("S4duo01-\(name.prefix(8))-after-back")
                whereAmI("S4-duo-01 after back \(name)")
            } else { say("F19 \(name): end link not reached"); shot("F19-\(name.prefix(8))-no-end") }
            leaveToTabs()
        }
    }

    // F16 on the Duo: Contents at AX3 and AX5; F10 and F12 at the largest text.
    func testB13ContentsLarge() {
        for size in ["AX3", "AX5"] {
            launch(["-uiTesting", "-uiTestingForgetPlace"] + sizeArgs(size))
            sleep(2); shot("F16-\(size)-home")
            if openFromLatest("Your Order Is on the Truck") {
                waitShown(); sleep(2)
                if tapIf(app.buttons["Contents"].firstMatch) { sleep(2); shot("F16-\(size)-truck-contents"); controls("F16-\(size)-contents"); app.swipeUp(velocity: .slow); sleep(1); shot("F16-\(size)-truck-contents-down"); closeTop() }
                back()
            }
            if size == "AX5", openFromLatest("How Attention Works") {
                waitShown(); sleep(2)
                let fig = webText("GPT-2 small, as downloaded")
                if scrollTo(fig, steps: 120) { sleep(1); shot("F12-AX5-gpt2-figure"); app.webViews.firstMatch.swipeUp(velocity: .slow); sleep(1); shot("F12-AX5-gpt2-figure-2") } else { say("F12 figure not reached") }
                back()
            }
            if openFromLatest("Who Killed Aldous Finch") { waitShown(); sleep(2); shot("F10-\(size)-6a-top"); back() }
            app.terminate()
        }
    }

    // The Duo's POLISH rows: B-26 (AutoFill chip), R2-C-09 (a long query), A12 (Home's audit), B-14 (bars).
    func testB14Polish() {
        launch(["-uiTesting", "-uiTestingForgetPlace"])
        sleep(2)
        audit("A12-home")
        let f = openSearch()
        if f.exists { f.tap(); sleep(2); shot("B26-empty-field-focused"); controls("B26-keyboard") }
        let long = String(repeating: "attention machine language model ", count: 8)
        let n = searchFor(String(long.prefix(256)))
        let v = (app.textFields["search-field"].firstMatch.value as? String) ?? ""
        say("R2-C-09 typed 256, field keeps \(v.count), results \(n); count line: \(text("result").exists ? text("result").label : "-")")
        shot("R2C09-long-query")
        clearSearchAndClose(); leaveToTabs()
        if openFromLatest("Artificial Minds and the Law") { waitShown(); sleep(2); controls("B14-reader-bar"); shot("B14-reader-bar"); back() }
        for t in ["Latest", "Gallery", "Experiments"] { goTab(t); sleep(2); audit("A12-\(t)") }
    }
}
