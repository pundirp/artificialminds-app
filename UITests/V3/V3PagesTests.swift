import XCTest

/// Every page of the site in the app: neither the site's bar nor its Continue reading, at the top, on the way and at the end. Share. Minutes.
@MainActor
final class V3PagesTests: V3Base {
    private static let others = ["about/about.html", "privacy/privacy.html"]
    private static let experiments = ["c01-mirror-search", "c03-two-reports", "c05-grammar-trap", "c08-where-light-begins", "c09-stitched-movie"].map { "can-artificial-minds-feel/\($0).html" }

    func testSiteBarEssaysA() { for a in v3Articles.prefix(6) { bar(a.path) } }
    func testSiteBarEssaysB() { for a in v3Articles.dropFirst(6) { bar(a.path) } }
    func testSiteBarOthers() { for p in Self.experiments + Self.others { bar(p) } }

    private func bar(_ path: String) {
        let name = path.split(separator: "/").last!.replacingOccurrences(of: ".html", with: "")
        open(path)
        func look(_ at: String) {
            let p = page()
            check(!p.isEmpty && num(p, "bar") == 0 && num(p, "cr") == 0 && num(p, "share") == 0, "\(name) \(at): site bar \(num(p, "bar")), site Continue reading \(num(p, "cr")), site share \(num(p, "share")), y \(num(p, "y")) of \(num(p, "h")), over \(num(p, "over"))")
            shot("page-\(name)-\(at)")
        }
        look("top")
        app.webViews.firstMatch.swipeUp(velocity: 2500); app.webViews.firstMatch.swipeUp(velocity: 2500)
        drag(W.midX, W.height * 0.35, W.midX, W.height * 0.6, hold: 0.3)      // the site's own bar comes on a scroll up
        look("mid")
        for _ in 0..<40 { let p = page(); if num(p, "y") + num(p, "vh") >= num(p, "h") - 40 || p.isEmpty { break }
            for _ in 0..<5 { app.webViews.firstMatch.swipeUp(velocity: 6000) } }
        look("end")
        app.terminate()
    }

    // MARK: Minutes

    func testMinutesOnTwelveCards() {
        open(nil)
        for n in 1...12 {
            openCard(n)
            let d = any("open-card-date"), r = any("open-card-read")
            let words = d.exists ? d.label : "none"
            say("card \(n): \(words) | \(r.exists ? r.label : "no Read") \(d.exists ? d.frame : .zero) \(r.exists ? r.frame : .zero)")
            if n == 1 { check(!words.contains("min") && r.label.contains("gallery"), "the gallery has no minutes") }
            else {
                let m = Int(words.replacingOccurrences(of: "\u{00A0}", with: " ").components(separatedBy: " · ").last?.components(separatedBy: " ").first ?? "") ?? 0
                check(words.contains("min") && (8...45).contains(m), "card \(n) says \(m) minutes")
                check(d.exists && r.exists && abs(d.frame.midY - r.frame.midY) < 8, "card \(n): Read is beside the date")
            }
            shot("card-\(n)")
        }
        homeLogo.tap(); sleep(2); shot("cards-closed")
    }

    // MARK: Share

    private let rows = ["Copy link", "Email", "WhatsApp", "LinkedIn", "X", "Bluesky", "More options"]
    private func tail() -> String {
        app.staticTexts.matching(NSPredicate(format: "identifier ENDSWITH 'trace-tail'")).allElementsBoundByIndex.map(\.label).joined(separator: "\n")
    }
    private func pasted() -> String {
        // The clipboard is pasted into the app's own search field.
        app.terminate(); open(nil)
        app.buttons["Search"].firstMatch.tap()
        let f = app.textFields["search-field"].firstMatch
        _ = f.waitForExistence(timeout: 10); sleep(2); f.tap(); sleep(1)
        f.press(forDuration: 1.3)
        let paste = app.descendants(matching: .any).matching(NSPredicate(format: "label == 'Paste'")).firstMatch
        if paste.waitForExistence(timeout: 5) { paste.tap() }
        sleep(1)
        let ok = app.descendants(matching: .any).matching(NSPredicate(format: "label == 'Allow Paste'")).firstMatch
        if ok.exists { ok.tap(); sleep(1) }
        return f.value as? String ?? ""
    }

    func testShareAddresses() {
        for path in ["feeding-an-ai-agent-the-facts/your-order-is-on-the-truck.html", "lora-fine-tuning/same-camera-new-lens.html"] {
            let link = "https://artificial-minds.org/" + path
            open(path)
            for row in rows.dropFirst().dropLast() {
                app.buttons["Share"].firstMatch.tap()
                let r = app.buttons[row].firstMatch
                check(r.waitForExistence(timeout: 6), "\(row) in the menu"); if row == "Email" { sleep(1); shot("share-article") }
                r.tap(); sleep(1)
                let line = tail().components(separatedBy: "\n").last { $0.contains("share opens") } ?? "none"
                say("\(row): \(line)")
                check((line.removingPercentEncoding ?? line).contains(link), "\(row) carries the article's address")
            }
            app.buttons["Share"].firstMatch.tap(); _ = app.buttons["Copy link"].firstMatch.waitForExistence(timeout: 6); app.buttons["Copy link"].firstMatch.tap()
            check(app.buttons["Link copied"].firstMatch.waitForExistence(timeout: 2), "it says Link copied")
            let p = pasted(); check(p == link, "Copy link gave \(p)")
        }
        // An experiment.
        let e = Self.experiments[0]
        open(e); app.buttons["Share"].firstMatch.tap(); sleep(3); shot("share-experiment")
        let menu = app.buttons["Bluesky"].firstMatch.exists && app.buttons["More options"].firstMatch.exists
        say("an experiment's Share: \(menu ? "the site's menu" : "the system's sheet")")
        copyInSheet()
        let x = pasted(); check(x == "https://artificial-minds.org/" + e, "the experiment's Copy gave \(x)")
    }
    private func copyInSheet() {
        let c = app.descendants(matching: .any).matching(NSPredicate(format: "label IN {'Copy','Copy link'}")).firstMatch
        if c.waitForExistence(timeout: 20) { c.tap(); sleep(2) } else { check(false, "Copy in the sheet") }
    }

    func testSharePicture() {
        app = XCUIApplication(); app.launchArguments = Self.quiet; app.launch(); _ = tab("Gallery").waitForExistence(timeout: 60); sleep(2)
        app.open(URL(string: "https://artificial-minds.org/stillpoint/collection.html#what-lay-here")!)
        check(any("viewer-title").waitForExistence(timeout: 30), "the picture"); sleep(2)
        app.buttons["More"].firstMatch.tap(); sleep(1); shot("share-picture-more")
        app.buttons["Copy link"].firstMatch.tap(); sleep(1); shot("share-picture-copied")
        let p = pasted(); check(p.hasSuffix("#what-lay-here") && p.contains("artificial-minds.org/stillpoint/"), "the picture's link: \(p)")
        app.terminate(); app.launch(); _ = tab("Gallery").waitForExistence(timeout: 60); sleep(2)
        app.open(URL(string: "https://artificial-minds.org/stillpoint/collection.html#what-lay-here")!); _ = any("viewer-title").waitForExistence(timeout: 30); sleep(2)
        app.buttons["More"].firstMatch.tap(); sleep(1); app.buttons["Share"].firstMatch.tap(); sleep(4); shot("share-picture-sheet")
        copyInSheet(); let q = pasted(); check(q.hasSuffix("#what-lay-here"), "the picture's Share, Copy: \(q)")
    }

    /// Share this article, at the end.
    func testShareAtTheEnd() {
        open("why-so-much-data/who-learns-faster-a-toddler-or-a-chatbot.html")
        let end = app.webViews.buttons["Share this article"].firstMatch
        for _ in 0..<45 where !(end.exists && end.isHittable && end.frame.maxY < W.height - 20) { app.webViews.firstMatch.swipeUp(velocity: 5000) }
        sleep(1); shot("end-1"); check(end.exists && end.isHittable, "Share this article at the end")
        end.tap(); check(app.buttons["More options"].firstMatch.waitForExistence(timeout: 6), "its menu"); sleep(1); shot("end-2-menu")
        app.buttons["LinkedIn"].firstMatch.tap(); sleep(1)
        let line = tail().components(separatedBy: "\n").last { $0.contains("share opens") } ?? "none"
        check((line.removingPercentEncoding ?? line).contains("who-learns-faster-a-toddler-or-a-chatbot.html"), "LinkedIn from the end: \(line)")
    }
}
