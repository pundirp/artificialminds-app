import XCTest

/// Step 6 content, Part H words: what the app draws natively for each piece (Home's ten cards, Latest, Experiments,
/// Contents of every essay), as pictures and as the labels the accessibility tree gives, to compare with
/// Starter/app.json. Contents jumps to every chapter of the two essays whose headings carry no id in the page.
final class S6CWordsTests: S6CBase {

    let essays: [(String, String)] = [
        ("2a", "can-artificial-minds-feel/can-artificial-minds-feel.html"),
        ("2b", "artificial-minds-and-the-law/artificial-minds-and-the-law.html"),
        ("03", "why-so-much-data/who-learns-faster-a-toddler-or-a-chatbot.html"),
        ("04", "did-ai-write-this/a-likely-story.html"),
        ("05", "artificial-mind-of-your-own/a-talking-machine-of-your-own.html"),
        ("6a", "A-Salon-of-Witnesses/who-killed-aldous-finch.html"),
        ("6b", "A-Salon-of-Witnesses/how-attention-works-in-a-transformer.html"),
        ("07", "AI-future-canon/ai-future-canon.html"),
        ("08", "feeding-an-ai-agent-the-facts/your-order-is-on-the-truck.html"),
        ("09", "folding-a-protein-folding-a-shirt/folding-a-protein-folding-a-shirt.html"),
        ("10", "lora-fine-tuning/same-camera-new-lens.html"),
    ]

    /// Every button or text the tree has, from one snapshot (one round trip, so a moving screen cannot break it).
    func labels(_ name: String, _ type: XCUIElement.ElementType) {
        let screen = app.windows.firstMatch.frame
        for e in nodes() where e.type == type && !e.label.isEmpty && e.frame.width > 1 && e.frame.minY < screen.maxY * 4 {
            say("WORDS \(name)\t\(e.id)\t\(e.label.replacingOccurrences(of: "\n", with: " / "))\t\(e.frame)")
        }
    }

    func testW1Home() {
        launch()
        sleep(4)
        shot("home-top")
        labels("home-buttons", .button)
        labels("home-texts", .staticText)
        scrollThrough("home", maxScreens: 40)
        for _ in 0..<6 { app.swipeDown(velocity: .fast) }
        sleep(1)
        for n in 1...10 {
            let band = any("band-\(n)")
            if !band.exists || !band.isHittable {
                for _ in 0..<6 where !(band.exists && band.isHittable) { pageDown(0.4); usleep(500_000) }
            }
            guard band.exists else { say("WORDS band-\(n) missing"); continue }
            band.tap()
            sleep(2)
            shot(String(format: "card-%02d-open", n))
            labels(String(format: "card-%02d", n), .staticText)
        }
    }

    func testW2LatestAndExperiments() {
        launch()
        sleep(3)
        for t in ["Latest", "Experiments"] {
            tab(t).tap()
            sleep(3)
            labels(t.lowercased() + "-buttons", .button)
            labels(t.lowercased() + "-texts", .staticText)
            scrollThrough(t.lowercased(), maxScreens: 40)
        }
    }

    func openContents() -> Bool {
        let c = app.buttons["Contents"].firstMatch
        guard c.waitForExistence(timeout: 8), c.isHittable else { return false }
        c.tap()
        sleep(2)
        return true
    }

    func closeContents() {
        let close = app.buttons.matching(NSPredicate(format: "label IN {'Close', 'Done'}")).allElementsBoundByIndex.last
        if let c = close, c.exists, c.isHittable { c.tap() } else { app.swipeDown(velocity: .fast) }
        sleep(1)
    }

    func testW3Contents() {
        launch()
        sleep(3)
        for (key, path) in essays {
            openAddress(path)
            _ = waitShown(40)
            sleep(2)
            guard openContents() else { say("WORDS contents-\(key) no Contents button"); shot("contents-\(key)-none"); continue }
            shot("contents-\(key)")
            labels("contents-\(key)", .button)
            // The rest of a long list.
            app.swipeUp(velocity: .slow)
            sleep(1)
            shot("contents-\(key)-lower")
            closeContents()
            let back = app.buttons["Back"].firstMatch
            if back.exists && back.isHittable { back.tap(); sleep(2) }
        }
    }

    /// Every Contents row of "Who Killed Aldous Finch?" and "The AI-Future Canon", whose headings carry no id in the
    /// page: each jump, its picture and the reader's trace.
    func testW4ContentsJumps() {
        launch()
        sleep(3)
        let sets: [(String, String, [String])] = [
            ("6a", "A-Salon-of-Witnesses/who-killed-aldous-finch.html",
             ["The people in this story", "A clockmaker is dead", "Plodd had every fact", "Verity", "The first read told",
              "The last witness", "The story was a transformer"]),
            ("07", "AI-future-canon/ai-future-canon.html", ["The Top Shelf", "The Next 50", "Advice From the Elders"]),
        ]
        for (key, path, rows) in sets {
            openAddress(path)
            _ = waitShown(40)
            sleep(2)
            for (i, r) in rows.enumerated() {
                guard openContents() else { say("JUMP \(key) no Contents"); break }
                let row = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", r)).allElementsBoundByIndex.last
                guard let row, row.exists else { say("JUMP \(key) \(i + 1) row '\(r)' missing"); shot("jump-\(key)-\(i + 1)-missing"); closeContents(); continue }
                if !row.isHittable { app.swipeUp(velocity: .slow); sleep(1) }
                row.tap()
                sleep(3)
                let heading = app.webViews.firstMatch.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", r)).firstMatch
                say("JUMP \(key) \(i + 1)\t'\(r)'\theading-frame=\(heading.exists ? "\(heading.frame)" : "none")\tscreen=\(app.windows.firstMatch.frame)\ttrace=\(readerTrace().components(separatedBy: "\n").suffix(3).joined(separator: " | "))")
                shot(String(format: "jump-%@-%02d", key, i + 1))
            }
            let back = app.buttons["Back"].firstMatch
            if back.exists && back.isHittable { back.tap(); sleep(2) }
        }
    }
}
