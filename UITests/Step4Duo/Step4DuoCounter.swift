import XCTest

/// Step 4 tester "duo": the visit counter (NEW-counter). The dry run only: `-flag.countVisits YES` in a simulator build
/// builds each count and drops it in the app. Nothing here turns the dry run off, and Send a message is tapped only in
/// the default launch, where counting is off.
extension Step4DuoBase {

    var countArgs: [String] { plainArgs + ["-textStep", "1", "-flag.countVisits", "YES"] }

    /// One count per page view, the path and the label; what a chapter jump, Close, Back, a reload and Try again do.
    func counterJourney(_ tag: String, full: Bool) {
        launch(countArgs)
        sleep(8)
        shot("\(tag)-c01-home"); countNote("\(tag)-c01-home-8s")

        // 1. The law essay from Latest
        if openFromLatest("Artificial Minds and the Law") {
            waitCounts(1); sleep(4)
            shot("\(tag)-c02-law"); countNote("\(tag)-c02-law")
            // 2. The companion line: the next essay is pushed
            let (companion, lawPage) = webLink("A companion to")
            if scrollIntoView(companion, in: lawPage) {
                tapCentre(companion)
                waitCounts(2); sleep(4)
            } else { note("\(tag)-c03", "no companion link in view") }
            shot("\(tag)-c03-feel"); countNote("\(tag)-c03-feel")
            // 3. An experiment's card in that essay, then Close
            let (card, feelPage) = webLink("Mirror Search")
            if scrollIntoView(card, in: feelPage) {
                tapCentre(card)
                waitCounts(3); sleep(4)
                shot("\(tag)-c04-mirror"); countNote("\(tag)-c04-mirror")
                if tapIf(app.buttons["Close"].firstMatch, wait: 5) { sleep(5) }
                shot("\(tag)-c05-after-close"); countNote("\(tag)-c05-after-close")
            } else { note("\(tag)-c04", "no Mirror Search card in view") }
            // 4. Back to the law essay
            if app.buttons["Back"].firstMatch.exists { app.buttons["Back"].firstMatch.tap(); sleep(5) }
            shot("\(tag)-c06-after-back"); countNote("\(tag)-c06-after-back")
            // 5. A chapter jump through Contents
            app.swipeDown(velocity: .slow); sleep(1)
            if tapIf(app.buttons["Contents"].firstMatch, wait: 4) {
                sleep(1)
                let ch = app.buttons["The arguments"].firstMatch
                if ch.waitForExistence(timeout: 4) { ch.tap() } else { let b = btn("2. "); if b.exists { b.tap() } else { closeTop() } }
                sleep(5)
            }
            shot("\(tag)-c07-after-jump"); countNote("\(tag)-c07-after-jump")
            // 6. Leaving the reader; the count read on Home
            back(); sleep(2)
            tab("Home").tap(); sleep(3)
            shot("\(tag)-c08-home-after-leaving"); countNote("\(tag)-c08-home-after-leaving")
        } else { note("\(tag)-c02", "no law essay row") }

        // 7. An experiment from the Experiments tab, then Close
        tab("Experiments").tap(); sleep(1)
        if tapIf(btn("Human or Machine")) {
            waitCounts(5, timeout: 20); sleep(4)
            shot("\(tag)-c09-experiment"); countNote("\(tag)-c09-experiment")
            closeTop(); sleep(3)
            tab("Home").tap(); sleep(2); countNote("\(tag)-c10-after-experiment-closed")
        }
        // 8. The same essay opened again from Latest
        if openFromLatest("Artificial Minds and the Law") {
            sleep(8); shot("\(tag)-c11-law-again"); countNote("\(tag)-c11-law-again")
            back(); sleep(1)
        }
        // 9. A search result's landing
        if tapIf(app.buttons["Search"].firstMatch) {
            let f = app.textFields["search-field"]
            if f.waitForExistence(timeout: 4) {
                f.tap(); f.typeText("Kalamang\n"); sleep(2)
                let row = app.buttons.matching(identifier: "search-row").firstMatch
                if row.waitForExistence(timeout: 5) {
                    note("\(tag)-c12-row", row.label)
                    row.tap(); sleep(8)
                    shot("\(tag)-c12-search-landing"); countNote("\(tag)-c12-search-landing")
                    back(); sleep(2)
                }
            }
            tapIf(app.buttons["Done"].firstMatch, wait: 2); sleep(1)
        }
        // 10. About, from Settings
        if tapIf(app.buttons["Settings"].firstMatch) {
            sleep(2)
            if tapIf(app.buttons["About Artificial Minds"].firstMatch, wait: 4) {
                sleep(8); shot("\(tag)-c13-about"); countNote("\(tag)-c13-about")
                back(); sleep(2)
            }
            tapIf(app.buttons["Done"].firstMatch, wait: 2)
        }
        tab("Home").tap(); sleep(2)
        shot("\(tag)-c14-home-end"); countNote("\(tag)-c14-home-end")
        app.terminate()
        if full { counterMore(tag) }
    }

    /// The counter on a reload, a page process killed, and Try again (in the reader and in an experiment).
    func counterMore(_ tag: String) {
        // 11. A reload: the page process killed once in the reader (the app's own test switch)
        launch(countArgs + ["-uiTestingKillWebOnce"])
        if openFromLatest("Artificial Minds and the Law") {
            sleep(15); shot("\(tag)-r01-killweb"); countNote("\(tag)-r01-killweb")
            readerScroll(2); sleep(3); countNote("\(tag)-r02-killweb-later")
            back()
        }
        app.terminate()

        // 12. A page process killed from the Mac, in the foreground
        launch(countArgs)
        if openFromLatest("Who Killed Aldous Finch") {
            waitCounts(1); sleep(4); countNote("\(tag)-k01-before")
            note("\(tag)-k02-killweb", host("killweb"))
            sleep(12); shot("\(tag)-k03-after-kill"); countNote("\(tag)-k03-after-kill")
            back()
        }
        app.terminate()

        // 13. Try again: the slow switch makes the reader give up, then Try again
        launch(countArgs + ["-uiTestingNetSlow"])
        if openFromLatest("How Attention Works") {
            watchLoad("\(tag)-t01-slow", max: 30, shotsAt: [5, 16, 25])
            countNote("\(tag)-t02-before-tryagain")
            if tapIf(app.buttons["Try again"].firstMatch, wait: 2) {
                watchLoad("\(tag)-t03-tryagain", max: 60, shotsAt: [2, 20, 40], stopOn: ["shown"])
                sleep(4); countNote("\(tag)-t04-after-tryagain")
            } else { note("\(tag)-t03", "no Try again on screen") }
            back()
        }
        app.terminate()

        // 14. Try again in an experiment: the site cut from the Mac, then given back
        host("net-off")
        launch(countArgs)
        tab("Experiments").tap(); sleep(1)
        if tapIf(btn("The Grammar Trap")) {
            watchLoad("\(tag)-x01-cut", max: 25, traceID: "experiment-trace")
            countNote("\(tag)-x02-cut")
            host("net-on"); sleep(3)
            if tapIf(app.buttons["Try again"].firstMatch, wait: 2) {
                watchLoad("\(tag)-x03-tryagain", max: 30, traceID: "experiment-trace", stopOn: ["shown", "webtext"])
                sleep(3); countNote("\(tag)-x04-after-tryagain")
            } else { note("\(tag)-x03", "no Try again (the experiment opened from the app's copy?)") }
            closeTop()
        }
        host("net-on")
        app.terminate()
    }

    /// The default simulator launch: counting off, nothing built, and Send a message does not open Safari.
    func counterOff(_ tag: String) {
        launch(plainArgs)
        sleep(6); countNote("\(tag)-off-home")
        if openFromLatest("Artificial Minds and the Law") {
            waitShown(); sleep(5); countNote("\(tag)-off-law")
            note("\(tag)-off-law-trace", traceTail("reader-trace", chars: 900))
            back()
        }
        tab("Home").tap(); sleep(1); countNote("\(tag)-off-home-after")
        guard tapIf(app.buttons["Settings"].firstMatch) else { return }
        sleep(2)
        let send = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Send a message'")).firstMatch
        for _ in 0..<5 where !(send.exists && send.isHittable) { app.swipeUp(velocity: .slow); sleep(1) }
        shot("\(tag)-off-settings-send")
        guard send.exists else { note("\(tag)-off-send", "no Send a message row"); return }
        note("\(tag)-off-send-row", "\(send.label) \(send.frame)")
        send.tap()
        sleep(1); shot("\(tag)-off-send-1s")
        sleep(4); shot("\(tag)-off-send-5s")
        let st = app.staticTexts["settings-trace"].firstMatch
        note("\(tag)-off-send", "app state \(app.state.rawValue) (4 = foreground); Safari state \(safari.state.rawValue)\nsettings-trace: \(st.exists ? st.label : "-")")
        whereAmI("\(tag)-off-send")
        if safari.state == .runningForeground { app.activate(); sleep(1) }
        tapIf(app.buttons["Done"].firstMatch, wait: 2)
    }
}
