import XCTest

/// Every screen of the app in one pass, with a screenshot, an accessibility audit and a tree at each.
extension Step4DuoBase {
    func tour(_ tag: String, audits doAudit: Bool = true) {
        // Home
        tab("Home").tap(); sleep(3)
        screen("\(tag)-home", audit: doAudit)
        let band = btn("Can Artificial Minds Feel")
        if band.waitForExistence(timeout: 5) { band.tap(); sleep(3); screen("\(tag)-home-card2", audit: doAudit) }
        app.swipeUp(velocity: .slow); sleep(1); shot("\(tag)-home-down1")
        app.swipeUp(velocity: .slow); app.swipeUp(velocity: .slow); sleep(1); shot("\(tag)-home-down3")
        app.swipeUp(velocity: .fast); app.swipeUp(velocity: .fast); sleep(2); shot("\(tag)-home-end")

        // Latest
        tab("Latest").tap(); sleep(2)
        screen("\(tag)-latest", audit: doAudit)
        app.swipeUp(velocity: .slow); sleep(1); shot("\(tag)-latest-down1")
        app.swipeUp(velocity: .fast); app.swipeUp(velocity: .fast); sleep(1); shot("\(tag)-latest-end")

        // Gallery and the viewer
        tab("Gallery").tap(); sleep(4)
        screen("\(tag)-gallery", audit: doAudit)
        app.swipeUp(velocity: .slow); sleep(2); shot("\(tag)-gallery-down1")
        app.swipeUp(velocity: .fast); app.swipeUp(velocity: .fast); app.swipeUp(velocity: .fast); sleep(2); shot("\(tag)-gallery-down4")
        app.swipeDown(velocity: .fast); app.swipeDown(velocity: .fast); app.swipeDown(velocity: .fast); app.swipeDown(velocity: .fast); sleep(1)
        if tapIf(app.buttons["gallery-today"].firstMatch) {
            sleep(4)
            screen("\(tag)-viewer", audit: doAudit)
            if tapIf(app.buttons["About this picture"].firstMatch, wait: 2) { sleep(1); shot("\(tag)-viewer-note"); app.buttons["About this picture"].firstMatch.tap(); sleep(1) }
            if tapIf(app.buttons["More"].firstMatch, wait: 2) { sleep(1); shot("\(tag)-viewer-more"); tree("\(tag)-viewer-more", maxLines: 300); tapAway() }
            let next = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Picture '"))
            if next.count > 0 { next.element(boundBy: next.count - 1).tap(); sleep(2); shot("\(tag)-viewer-next") }
            app.swipeLeft(); sleep(2); shot("\(tag)-viewer-swiped")
            app.swipeRight(); app.swipeRight(); sleep(2); shot("\(tag)-viewer-swiped-back")
            app.swipeDown(velocity: .fast); sleep(2); shot("\(tag)-viewer-pulled-down")
            if app.buttons["Close"].firstMatch.exists && app.buttons["Close"].firstMatch.isHittable { closeTop() }
        }

        // Experiments and one experiment
        tab("Experiments").tap(); sleep(2)
        screen("\(tag)-experiments", audit: doAudit)
        app.swipeUp(velocity: .slow); sleep(1); shot("\(tag)-experiments-down1")
        app.swipeDown(velocity: .fast); sleep(1)
        if tapIf(btn("Human or Machine")) {
            sleep(10)
            screen("\(tag)-experiment", audit: doAudit, tree: false)
            closeTop()
        }

        // The reader, Contents, the menus and Share
        if openFromLatest("Who Learns Faster") {
            usleep(500_000); shot("\(tag)-reader-cover")
            let s = waitShown()
            sleep(2)
            note("\(tag)-reader-shown-after", "\(s) s; \(readerState())")
            screen("\(tag)-reader", audit: doAudit, tree: false)
            readerScroll(3); sleep(2); shot("\(tag)-reader-scrolled")
            app.swipeDown(velocity: .slow); sleep(1); shot("\(tag)-reader-bars-back")
            if tapIf(app.buttons["Contents"].firstMatch, wait: 3) {
                sleep(2); screen("\(tag)-contents", audit: doAudit, tree: true)
                let ch = btn("2. ")
                if ch.waitForExistence(timeout: 2) { ch.tap(); sleep(3); shot("\(tag)-reader-chapter2") } else { closeTop() }
            }
            app.swipeDown(velocity: .slow); sleep(1)
            if tapIf(app.buttons["More"].firstMatch, wait: 3) { sleep(1); shot("\(tag)-reader-more"); tree("\(tag)-reader-more", maxLines: 200); tapAway() }
            if tapIf(app.buttons["Share"].firstMatch, wait: 3) { _ = shareSheet("\(tag)-reader") }
            back()
        }

        // Search
        if tapIf(app.buttons["Search"].firstMatch) {
            sleep(2); screen("\(tag)-search-empty", audit: doAudit)
            let f = app.textFields["search-field"]
            if f.waitForExistence(timeout: 3) {
                f.tap(); f.typeText("toddler"); sleep(2); shot("\(tag)-search-typed")
                f.typeText("\n"); sleep(2); screen("\(tag)-search-results", audit: doAudit)
            }
            tapIf(app.buttons["Done"].firstMatch, wait: 2); sleep(1)
        }

        // Settings
        if tapIf(app.buttons["Settings"].firstMatch) {
            sleep(2); screen("\(tag)-settings", audit: doAudit)
            app.swipeUp(velocity: .slow); sleep(1); shot("\(tag)-settings-down")
            tapIf(app.buttons["Done"].firstMatch, wait: 2); sleep(1)
        }
        tab("Home").tap(); sleep(1)
    }
}
