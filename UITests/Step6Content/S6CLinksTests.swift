import XCTest

/// Step 6 content, Part H links: at least three links of each kind tapped in the app, where each led (the reader's
/// trace of the address, "decide ..."; the bar's title; a picture) and how one comes back. Links that leave for Safari
/// go to outside sites only; the four links to About's message form on the live site are never tapped (brief 4.7).
final class S6CLinksTests: S6CBase {

    /// Brings a link of the web page whose label contains `text` onto the screen, scrolling down from where the page
    /// is. The element, or nil.
    func bring(_ text: String, exact: Bool = false, maxScreens: Int = 60) -> XCUIElement? {
        let web = app.webViews.firstMatch
        // Never the links to About's message form ("About page"), which leave for the live site (brief 4.7).
        let q = web.links.matching(NSPredicate(format: exact ? "label == %@ AND NOT (label CONTAINS 'About page')" : "label CONTAINS %@ AND NOT (label CONTAINS 'About page')", text))
        let screen = app.windows.firstMatch.frame
        for i in 0...maxScreens {
            let all = q.allElementsBoundByIndex
            if let e = all.first(where: { $0.frame.minY > screen.minY + 90 && $0.frame.maxY < screen.maxY - 90 && $0.frame.width > 1 }) {
                return e
            }
            if i == 0 && all.isEmpty { say("LINK '\(text)' not in the tree"); return nil }
            pageDown(0.5)
            usleep(400_000)
        }
        return nil
    }

    func lastDecide() -> String {
        let lines = trace().components(separatedBy: "\n").filter { $0.contains("decide") }
        return lines.last ?? "(no decide line)"
    }

    /// Opens `path`, optionally jumps to a Contents row, taps the link and records where it led; then comes back.
    func follow(_ kind: String, _ path: String, chapter: String? = nil, link: String, exact: Bool = false, comeBack: String = "Back") {
        openAddress(path)
        _ = waitShown(40)
        sleep(2)
        let fromTitle = whereAmI()
        if let ch = chapter {
            let c = app.buttons["Contents"].firstMatch
            if c.waitForExistence(timeout: 5) { c.tap(); sleep(2)
                let row = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", ch)).allElementsBoundByIndex.last
                if let row, row.exists { if !row.isHittable { app.swipeUp(velocity: .slow); sleep(1) }; row.tap(); sleep(3) }
            }
        }
        guard let e = bring(link, exact: exact) else { say("LINK \(kind)\t\(path)\t'\(link)'\tNOT FOUND"); shot("\(kind)-notfound"); return }
        shot("\(kind)-before")
        e.tap()
        sleep(4)
        let state = app.state
        let inSafari = XCUIApplication(bundleIdentifier: "com.apple.mobilesafari").state == .runningForeground
        shot("\(kind)-after")
        let to = whereAmI()
        say("LINK \(kind)\tfrom '\(fromTitle)' (\(path))\tlink '\(link)'\tled to \(to)\tappState=\(state.rawValue)\tsafariFront=\(inSafari)\t\(lastDecide().prefix(220))")
        if inSafari || state != .runningForeground {
            app.activate()
            sleep(3)
            shot("\(kind)-came-back")
            say("LINK \(kind)\tback in the app by activate: \(whereAmI())")
            return
        }
        let b = app.buttons[comeBack].firstMatch
        if b.exists && b.isHittable {
            b.tap(); sleep(3)
            shot("\(kind)-came-back")
            say("LINK \(kind)\t\(comeBack) returns to \(whereAmI())")
        } else {
            say("LINK \(kind)\tno \(comeBack) button; buttons: \(app.buttons.allElementsBoundByIndex.prefix(12).map { $0.label }.joined(separator: ", "))")
        }
        // Leave the reader for the next link.
        for _ in 0..<3 {
            let back = app.buttons["Back"].firstMatch
            let close = app.buttons["Close"].firstMatch
            if back.exists && back.isHittable { back.tap(); sleep(2) } else if close.exists && close.isHittable { close.tap(); sleep(2) } else { break }
        }
    }

    func testL1InApp() {
        launch()
        sleep(3)
        let attention = "A-Salon-of-Witnesses/how-attention-works-in-a-transformer.html"
        // Essay to essay.
        let aldous = "A-Salon-of-Witnesses/who-killed-aldous-finch.html"
        follow("essay-1", attention, link: "Who Killed Aldous Finch?", exact: true)
        follow("essay-2", aldous, link: "How Attention Works in a Transformer", exact: true)
        follow("essay-3", aldous, link: "A Talking Machine of Your Own", exact: true)
        // Essay to a chapter of another essay (or of its own essay).
        follow("chapter-1", attention, chapter: "Further reading", link: "A Likely Story", exact: true)
        follow("chapter-2", "artificial-mind-of-your-own/a-talking-machine-of-your-own.html", chapter: "AlphaFold", link: "GraphCast", exact: true)
        follow("chapter-3", "can-artificial-minds-feel/c01-mirror-search.html", link: "Back to the essay")
        // To an experiment.
        follow("experiment-1", "can-artificial-minds-feel/can-artificial-minds-feel.html", chapter: "experiment", link: "Experiment 1", comeBack: "Close")
        follow("experiment-2", "can-artificial-minds-feel/c01-mirror-search.html", link: "Human or Machine?", comeBack: "Close")
        follow("experiment-3", "can-artificial-minds-feel/c05-grammar-trap.html", link: "The Stitched Movie", comeBack: "Close")
        // The gallery, About, Privacy, Home.
        follow("gallery-1", "AI-future-canon/ai-future-canon.html", link: "Still Point Gallery", exact: true)
        follow("about-1", "privacy/privacy.html", link: "About", exact: true, comeBack: "Back")
        follow("privacy-1", "about/about.html", link: "Privacy Policy", exact: true, comeBack: "Back")
        follow("home-1", "lora-fine-tuning/same-camera-new-lens.html", link: "Artificial Minds, the main site", exact: true)
        follow("home-2", "privacy/privacy.html", link: "Artificial Minds, the main site", exact: true)
        follow("home-3", "AI-future-canon/ai-future-canon.html", link: "Artificial Minds, the main site", exact: true)
    }

    func testL2Outside() {
        launch()
        sleep(3)
        follow("outside-1", "lora-fine-tuning/same-camera-new-lens.html", link: "a cheaper method called LoRA")
        follow("outside-2", "A-Salon-of-Witnesses/how-attention-works-in-a-transformer.html", link: "Attention Is All You Need")
        follow("outside-3", "A-Salon-of-Witnesses/how-attention-works-in-a-transformer.html", link: "Dzmitry Bahdanau")
        follow("mail-1", "A-Salon-of-Witnesses/how-attention-works-in-a-transformer.html", link: "Email this article")
        follow("mail-2", "lora-fine-tuning/same-camera-new-lens.html", link: "Email this article")
        follow("mail-3", "AI-future-canon/ai-future-canon.html", link: "Email this article")
    }
}
