import XCTest

/// Corner tests: each article is read from its top to its end by drags of about half a screen. On the way every kind of
/// link to another article is tapped once and Back must return to the same place, the appendix must stand open, and the
/// links under "Read next" are followed. (Still Point, the first of the twelve, is the Gallery tab.)
final class CornerArticleTests: CornerCase {
    /// A link's words, the page it must open, and the words that must stand near the top when it names a place.
    private struct Way { let words: String; let file: String; var lands: String? = nil; var experiment = false }

    private let ways: [Way] = [
        Way(words: "AlphaFold", file: "folding-a-protein-folding-a-shirt.html", lands: "Predict how a protein folds"),
        Way(words: "GraphCast", file: "folding-a-protein-folding-a-shirt.html", lands: "Forecast the weather"),
        Way(words: "writes new text one word at a time", file: "how-attention-works-in-a-transformer.html", lands: "The model predicts the next word"),
        Way(words: "Can Artificial Minds Feel", file: "can-artificial-minds-feel.html"),
        Way(words: "Who Learns Faster", file: "who-learns-faster-a-toddler-or-a-chatbot.html"),
        Way(words: "A Likely Story", file: "a-likely-story.html"),
        Way(words: "A Talking Machine of Your Own", file: "a-talking-machine-of-your-own.html"),
        Way(words: "Who Killed Aldous Finch", file: "who-killed-aldous-finch.html"),
        Way(words: "How Attention Works", file: "how-attention-works-in-a-transformer.html"),
        Way(words: "Your Order Is on the Truck", file: "your-order-is-on-the-truck.html"),
        Way(words: "Folding a Protein", file: "folding-a-protein-folding-a-shirt.html"),
        Way(words: "Same Camera", file: "same-camera-new-lens.html"),
        Way(words: "Artificial Minds and the Law", file: "artificial-minds-and-the-law.html"),
        Way(words: "The Mirror Search", file: "c01-mirror-search.html", experiment: true),
        Way(words: "Where the Light Begins", file: "c08-where-light-begins.html", experiment: true),
    ]

    /// The link with these words that stands nearest `y` on the screen now (an article may name another twice).
    private func link(_ label: String, near y: CGFloat) -> XCUIElement {
        let all = app.webViews.links.matching(NSPredicate(format: "label == %@", label))
        let n = min(all.count, 6)
        guard n > 1 else { return all.firstMatch }
        let at = (0..<n).map { (i: $0, off: abs(all.element(boundBy: $0).frame.midY - y)) }.min { $0.off < $1.off }!
        return all.element(boundBy: at.i)
    }

    /// Taps a link on screen, checks what opened, comes back and compares the link's place.
    private func follow(_ e: XCUIElement, _ way: Way, from what: String) {
        guard bring(e, most: 40) else { return fault("\(what): the link '\(way.words)' cannot be brought on screen (frame \(e.exists ? e.frame : .zero))") }
        sleep(1)
        let before = e.frame, wasLook = look(), old = finished
        // A link that runs over two lines has nothing under the middle of its frame: the end of its first line is tapped.
        if before.height > 30 { tapPoint(CGPoint(x: before.maxX - 16, y: before.minY + 10)) } else { tapPoint(CGPoint(x: before.midX, y: before.midY)) }
        if way.experiment {
            let c = app.buttons["Close"].firstMatch
            guard c.waitForExistence(timeout: 30) else { shot("\(what)-no-experiment"); return fault("\(what): '\(way.words)' does not open the experiment") }
            sleep(3)
            c.tap()
        } else {
            guard waitShown(way.file, 30, after: old) else {
                shot("\(what)-link-\(way.file)")
                say("tail: \(tail.suffix(600))")
                fault("\(what): '\(way.words)' does not open \(way.file)")
                if app.state != .runningForeground { app.activate() } else if !e.exists { back() }
                return
            }
            sleep(3)
            if let lands = way.lands {
                let at = pageItems().filter { $0.label.contains(lands) && $0.frame.intersects(readable) }.map(\.frame)
                if at.isEmpty { shot("\(what)-landing"); fault("\(what): '\(way.words)' does not land at '\(lands)'") }
                else { say("'\(way.words)' lands at \(at[0])") }
            }
            back()
        }
        sleep(2)
        let after = e.exists ? e.frame : .zero
        let same = abs(after.midY - before.midY) <= 12
        say("link '\(way.words)' to \(way.file): stood at \(Int(before.midY)), after Back at \(Int(after.midY)); \(Int(wasLook.differs(from: look()) * 100)) percent of the screen differs")
        if !same { shot("\(what)-back-moved"); fault("\(what): Back from '\(way.words)' does not return to the same place: \(Int(before.midY)) to \(Int(after.midY))") }
    }

    /// The links to other pages among these items: the first of each destination, from the top down.
    private func plan(_ items: [Seen], above limit: CGFloat, skip: Set<String>, own: String) -> [(label: String, y: CGFloat, way: Way)] {
        var seen = skip, out: [(String, CGFloat, Way)] = []
        for i in items.sorted(by: { $0.frame.minY < $1.frame.minY }) where i.type == .link && i.frame.height > 4 && i.frame.midY < limit {
            guard let w = ways.first(where: { i.label.contains($0.words) && $0.file != own }), !seen.contains(w.words) else { continue }
            seen.insert(w.words)
            out.append((i.label, i.frame.midY, w))
        }
        return out
    }

    /// Folding on the SE, the link "Who Learns Faster" above the sources: Back came 46 points off once (stage 2 of run
    /// 51005317087), and in run 51083741528 a tap on it opened nothing. Does the page move by itself there?
    func testFoldingTheLinkAboveTheSources() {
        launch()
        guard openArticle("Folding a Protein") else { return fault("Folding does not open") }
        func contents(_ words: String) {
            app.buttons["Contents"].firstMatch.tap()
            sleep(1)
            let row = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", words)).allElementsBoundByIndex.last
            guard let row else { return fault("no '\(words)' in Contents") }
            for _ in 0..<8 where !row.isHittable { app.swipeUp(velocity: .slow) }
            row.tap()
            sleep(2)
        }
        let link = app.webViews.links.matching(NSPredicate(format: "label CONTAINS 'Who Learns Faster'")).firstMatch
        var lost = 0, off = 0
        for k in 0..<6 {
            contents("Sources")
            // Odd tries go past it first and come back from below, as the reading test did.
            if k % 2 == 1 { drag(-0.6); drag(-0.6) }
            guard bring(link, most: 20) else { fault("the link is not reached"); continue }
            var stood: [Int] = []
            for _ in 0..<5 { stood.append(Int(link.frame.midY)); usleep(700_000) }
            let f = link.frame, old = finished
            shot("above-sources-\(k + 1)-before")
            tapPoint(CGPoint(x: f.midX, y: f.midY))
            let up = waitShown("who-learns-faster-a-toddler-or-a-chatbot.html", 20, after: old)
            if !up { lost += 1; shot("above-sources-\(k + 1)-lost"); say("try \(k + 1): stood at \(stood), then \(Int(f.midY)) and \(Int(f.height)) high, readable from \(Int(readable.minY)); NOT opened"); continue }
            sleep(2)
            back()
            sleep(2)
            let after = Int(link.frame.midY)
            if abs(after - Int(f.midY)) > 12 { off += 1; shot("above-sources-\(k + 1)-off") }
            say("try \(k + 1): stood at \(stood), then \(Int(f.midY)); opened; after Back at \(after)")
        }
        say("the link above the sources: 6 tries, \(lost) opened nothing, \(off) came back elsewhere")
        if lost + off > 0 { fault("the link above the sources: \(lost) lost, \(off) off, of 6") }
    }

    private func read(_ article: (id: String, latest: String, file: String)) {
        launch()
        guard openArticle(article.latest) else { shot("\(article.id)-not-open"); return fault("\(article.id): it does not open") }
        freeze()
        besideContents = isPad
        shot("\(article.id)-top")
        let first = pageItems()
        let end = first.last { $0.label == "Read next" }?.frame.midY ?? 0
        let r = readable
        say("\(article.id): \(first.count) items, Read next at \(Int(end)), about \(Int(end / max(1, r.height))) screens")
        if end == 0 { fault("\(article.id): no Read next") }
        // The owner, 22 December: the appendix stands open, with no button to unfold it.
        if let name = Self.appendices[article.id], end > 0 {
            let heads = first.filter { $0.type == .staticText && $0.label.contains(name) && $0.frame.midY < end }.map(\.frame.midY)
            let room = heads.max().map { end - $0 } ?? 0
            say("\(article.id): '\(name)' stands \(Int(room)) above Read next, without a tap")
            if room < 500 { shot("\(article.id)-appendix"); fault("\(article.id): the appendix '\(name)' does not stand open: \(Int(room)) points between it and Read next") }
        }
        let unnamed = first.filter { [.button, .link].contains($0.type) && $0.label.trimmingCharacters(in: .whitespaces).isEmpty && $0.frame.width > 1 }
        if !unnamed.isEmpty { fault("\(article.id): \(unnamed.count) buttons or links with no VoiceOver label, first at \(unnamed[0].frame)") }

        // Down the page to its end, looking at every screen.
        var pending = plan(first, above: end > 0 ? end : .greatestFiniteMagnitude, skip: [], own: article.file)
        say("\(article.id): links to follow: \(pending.map { "\($0.way.words) at \(Int($0.y))" })")
        var last = look(), gone: CGFloat = 0, still = 0, blank = 0, slow = 0, drags = 0
        let step: CGFloat = 0.6
        while drags < 320 {
            if let next = pending.first, next.y - gone < r.maxY {
                follow(link(next.label, near: next.y - gone), next.way, from: article.id)
                pending.removeFirst()
                gone = max(gone, next.y - r.midY)
                last = look()
                continue
            }
            drag(-step)
            drags += 1
            gone += window.height * step
            var now = look()
            if now.ink < Self.blankInk {
                usleep(1_200_000)
                now = look()
                if now.ink >= Self.blankInk { slow += 1 }
            }
            if now.ink < Self.blankInk {
                blank += 1
                if blank == 2 { shot("\(article.id)-blank-\(drags)"); fault("\(article.id): more than a whole screen of blank page at drag \(drags)") }
            } else { blank = 0 }
            if now.differs(from: last) < 0.002 {
                // Something on the page may have taken the finger: once more from the margin.
                drag(-step, x: 0.96)
                now = look()
                still = now.differs(from: last) < 0.002 ? still + 1 : 0
                if still == 0 { say("\(article.id): drag \(drags) was taken by something on the page; the margin scrolls") }
            } else { still = 0 }
            last = now
            if still >= 2 { break }
        }
        say("\(article.id): the end after \(drags) drags, \(slow) screens drawn late")
        shot("\(article.id)-end")
        for p in pending { follow(link(p.label, near: p.y - gone), p.way, from: article.id) }
        ending(article)
    }

    /// The links under Read next, Copy link and Share.
    private func ending(_ article: (id: String, latest: String, file: String)) {
        let head = app.webViews.staticTexts["Read next"].firstMatch
        guard bring(head, most: 60) else { return fault("\(article.id): Read next cannot be reached at the end") }
        guard bring(head, most: 60) else { return fault("\(article.id): Read next cannot be reached again") }
        let headY = head.frame.minY
        let below = pageItems().filter { $0.type == .link && $0.frame.minY > headY - 2 && $0.frame.height > 4 }
        let onward = below.filter { l in ways.contains { l.label.contains($0.words) } }
        say("\(article.id): Read next offers \(onward.map(\.label))")
        if Set(onward.map(\.label)).count != 2 { fault("\(article.id): Read next offers \(onward.count) articles, not 2") }
        for l in onward.prefix(2) {
            guard let w = ways.first(where: { l.label.contains($0.words) }) else { continue }
            follow(link(l.label, near: l.frame.midY), w, from: article.id + " end")
        }
        // Copy link: a reader must see that it did something.
        let copy = app.webViews.buttons["Copy link"].firstMatch
        if bring(copy, most: 20) {
            sleep(1)
            let before = look()
            copy.tap()
            var most = 0.0
            for _ in 0..<6 { usleep(250_000); most = max(most, before.differs(from: look())) }
            let told = app.webViews.buttons["Link copied"].firstMatch.exists
            say("\(article.id): Copy link changes \(String(format: "%.2f", most * 100)) percent of the screen; says Link copied \(told)")
            if most < 0.0003 { fault("\(article.id): Copy link shows nothing when tapped") }
        } else { fault("\(article.id): Copy link cannot be reached") }
        let share = app.webViews.descendants(matching: .any).matching(NSPredicate(format: "label == 'Share'")).allElementsBoundByIndex.last(where: { $0.frame.minY > headY })
        if let share, share.exists {
            share.tap()
            sleep(1)
            let mail = app.webViews.buttons["Bluesky"].firstMatch
            if !mail.exists { fault("\(article.id): Share at the end opens no list") }
            else if !bring(mail) { fault("\(article.id): the last way to share cannot be reached above the screen's foot") }
            shot("\(article.id)-share")
        }
        back()
        thaw()
        besideContents = false
        if !tab("Latest").isHittable { fault("\(article.id): Back at the end does not return to Latest") }
    }

    /// The first heading of each article's appendix.
    private static let appendices = [
        "2a": "Sources", "2b": "Key bills and laws", "3": "Where to read more", "4": "Most-visited tools", "5": "Small glossary",
        "6b": "What we simplified", "8": "Twelve RAG methods", "9": "The technical names", "10": "How the adapters were trained",
    ]

    private func read(_ id: String) { read(Self.titles.first { $0.id == id }!) }
    func test02Feel() { read("2a") }
    func test03Law() { read("2b") }
    func test04Toddler() { read("3") }
    func test05Likely() { read("4") }
    func test06Talking() { read("5") }
    func test07Finch() { read("6a") }
    func test08Attention() { read("6b") }
    func test09Canon() { read("7") }
    func test10Truck() { read("8") }
    func test11Folding() { read("9") }
    func test12Lora() { read("10") }

    /// The first article is the Gallery: its row opens the tab, the tab scrolls to its end, and its introduction opens.
    func test01StillPoint() {
        launch()
        tab("Latest").tap()
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Still Point'")).firstMatch
        guard bring(row) else { return fault("no Still Point row in Latest") }
        row.tap()
        guard any("gallery-today").waitForExistence(timeout: 10) else { return fault("the row does not open the Gallery") }
        var last = look(), still = 0, blank = 0, n = 0
        while n < 120 {
            drag(-0.6); n += 1
            var now = look()
            if now.ink < 0.01 { usleep(1_500_000); now = look() }
            if now.ink < 0.01 { blank += 1; if blank == 2 { shot("gallery-blank-\(n)"); fault("more than a whole screen of blank gallery at drag \(n)") } } else { blank = 0 }
            still = now.differs(from: last) < 0.002 ? still + 1 : 0
            last = now
            if still == 2 { break }
        }
        say("the gallery's end after \(n) drags")
        shot("gallery-end")
        if still < 2 { fault("the gallery has no end in 120 drags") }
    }
}
