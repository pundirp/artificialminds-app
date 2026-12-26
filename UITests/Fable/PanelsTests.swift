import XCTest
import UIKit

/// Search and Contents as one design (23 December 2026): the site map that shrinks as a word is typed, and the article's
/// card over the same rows. Each test taps, types and scrolls as a finger does, then measures the rows' ink on the screen.
/// Lines that begin "PN|" carry the numbers. Every launch is offline.
@MainActor
final class PanelsTests: XCTestCase {
    private var app: XCUIApplication!
    private let site = "https://artificial-minds.org/"
    private static let titles = ["Still Point Gallery", "Can Artificial Minds Feel? Search Me.", "Artificial Minds and the Law",
                                 "Who Learns Faster, a Toddler or a Chatbot?", "A Likely Story", "A Talking Machine of Your Own",
                                 "Who Killed Aldous Finch? A Transformer Explainer", "How Attention Works in a Transformer",
                                 "The AI-Future Canon", "Your Order Is on the Truck", "Folding a Protein, Folding a Shirt",
                                 "Same Camera, New Lens LoRA Fine\u{2011}Tuning"]

    override func setUp() async throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication()
    }

    // MARK: Helpers

    private var device: String { (ProcessInfo.processInfo.environment["AM_DEVICE"] ?? "device") + (UIScreen.main.bounds.width > 430 && UIDevice.current.userInterfaceIdiom == .phone ? "-max" : "") }
    private func say(_ text: String) { print("PN|\(device)|\(text)") }
    private var window: CGRect { app.windows.firstMatch.frame }

    private func shot(_ name: String) {
        let a = XCTAttachment(screenshot: app.screenshot())
        a.name = "PN-\(name)"
        a.lifetime = .keepAlways
        add(a)
        if let folder = ProcessInfo.processInfo.environment["PN_OUT"] {
            try? app.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: folder).appendingPathComponent("\(device)-\(name).png"))
        }
    }

    private func launch(_ path: String? = nil, size: String? = nil) {
        app.launchArguments = ["-uiTesting", "-uiTestingOffline", "-uiTestingFreshFolder", "-uiTestingForgetPlace",
                               "-latestLastVisit", "", "-introDismissed", "YES"]
        if let path { app.launchArguments += ["-uiTestingLateAddress", site + path] }
        if let size { app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategory" + size] }
        app.launch()
    }

    @discardableResult
    private func openSearch() -> XCUIElement {
        let button = app.buttons["Search"].firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 40))
        sleep(2)
        button.tap()
        let field = app.textFields["search-field"].firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        XCTAssertTrue(articles.firstMatch.waitForExistence(timeout: 30))
        return field
    }

    private func enter(_ words: String) {
        let field = app.textFields["search-field"].firstMatch
        field.tap()
        let tip = app.buttons["Continue"]
        if tip.exists { tip.tap() }
        field.typeText(words)
        sleep(2)
    }

    private var articles: XCUIElementQuery { app.buttons.matching(identifier: "search-group") }
    private var sections: XCUIElementQuery { app.buttons.matching(identifier: "search-section") }
    private var sentences: XCUIElementQuery { app.buttons.matching(identifier: "search-row") }

    /// The part of the screen the list has: under the field, over the keyboard.
    private var view: CGRect {
        let top = app.textFields["search-field"].firstMatch.frame.maxY + 8
        let keys = app.keyboards.firstMatch
        return CGRect(x: 0, y: top, width: window.width, height: (keys.exists ? keys.frame.minY : window.maxY) - top)
    }

    private func drag(_ points: CGFloat) {
        let v = view
        let start = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: window.midX, dy: v.midY + points / 2))
        start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: -points)), withVelocity: .slow, thenHoldForDuration: 0.2)
        usleep(400_000)
    }

    private func bring(_ e: XCUIElement, _ name: String) {
        for _ in 0..<60 {
            if e.exists, e.isHittable, e.frame.minY >= view.minY, min(e.frame.maxY, e.frame.minY + 40) <= view.maxY { return }
            drag(min(240, view.height * 0.7))
        }
        XCTFail("never on the screen: \(name)")
    }

    private struct Pixels {
        var data: [UInt8], w: Int, h: Int, scale: CGFloat
        @MainActor init(_ shot: XCUIScreenshot, width: CGFloat) {
            let cg = shot.image.cgImage!
            w = cg.width; h = cg.height; scale = CGFloat(cg.width) / width
            data = [UInt8](repeating: 0, count: w * h * 4)
            let c = CGContext(data: &data, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                              space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
            c.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))
        }
        func at(_ x: Int, _ y: Int) -> (Int, Int, Int) {
            let i = (y * w + x) * 4
            return (Int(data[i]), Int(data[i + 1]), Int(data[i + 2]))
        }
        /// Runs of ink (darker than `dark`) from left to right in the box, parted by at least `gap` points of paper.
        func runs(_ box: CGRect, gap: CGFloat, dark: Int = 170) -> [(CGFloat, CGFloat)] {
            var out: [(CGFloat, CGFloat)] = []
            for x in Int(box.minX * scale)..<min(w, Int(box.maxX * scale)) {
                var ink = false
                for y in Int(box.minY * scale)..<min(h, Int(box.maxY * scale)) where !ink { let p = at(x, y); ink = max(p.0, p.1, p.2) < dark }
                guard ink else { continue }
                let v = CGFloat(x) / scale
                if let last = out.last, v - last.1 < gap { out[out.count - 1].1 = v } else { out.append((v, v)) }
            }
            return out
        }
        /// How many points in the box are ink: darker than the grey of a sentence, which is 102.
        func ink(_ box: CGRect) -> Int {
            var n = 0
            for x in Int(box.minX * scale)..<min(w, Int(box.maxX * scale)) {
                for y in Int(box.minY * scale)..<min(h, Int(box.maxY * scale)) where at(x, y).0 < 80 { n += 1 }
            }
            return n
        }
    }
    private var pixels: Pixels { Pixels(app.screenshot(), width: window.width) }

    /// The left edge of the title in the first line of a row, and the right edge of its number when it has one.
    private func edges(_ row: XCUIElement, _ p: Pixels) -> (number: CGFloat?, title: CGFloat) {
        edges(row.frame, (row.value as? String) ?? "", p)
    }
    private func edges(_ f: CGRect, _ number: String, _ p: Pixels) -> (number: CGFloat?, title: CGFloat) {
        let runs = p.runs(CGRect(x: f.minX, y: f.minY + 8, width: f.width, height: 26), gap: 8)
        return !number.isEmpty ? (runs[0].1, runs[1].0) : (nil, runs[0].0)
    }

    /// The left edges of the number and the title on an article's card, right of its picture.
    private func cardEdges(_ f: CGRect, _ number: String, _ p: Pixels) -> (number: CGFloat?, title: CGFloat) {
        let words = f.minX + 8 + 72 + 7
        let runs = p.runs(CGRect(x: number.isEmpty ? f.minX + 4 : words, y: f.minY + 9, width: f.maxX - words - 6, height: f.height - 18), gap: 6)
        return !number.isEmpty ? (runs[0].0, runs[1].0) : (nil, runs[0].0)
    }

    /// Whether a hair line stands along a row's top, from its left end to its right.
    private func ruled(_ f: CGRect, _ p: Pixels) -> Bool {
        stride(from: f.minY - 1, through: f.minY + 2, by: 0.5).contains { y in
            [f.minX + 4, f.midX, f.maxX - 4].allSatisfy { x in (205...228).contains(p.at(Int(x * p.scale), Int(y * p.scale)).0) }
        }
    }

    /// The rows of the list as they stand now, read in one go.
    private func rowsNow() throws -> [(id: String, label: String, value: String, frame: CGRect)] {
        var out: [(String, String, String, CGRect)] = []
        func walk(_ e: XCUIElementSnapshot) {
            if e.elementType == .button, e.identifier == "search-group" || e.identifier == "search-section" {
                out.append((e.identifier, e.label, (e.value as? String) ?? "", e.frame))
            }
            e.children.forEach(walk)
        }
        walk(try app.snapshot())
        return out
    }

    private func webText(_ words: String) -> XCUIElement {
        app.webViews.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", words)).firstMatch
    }

    /// The words are on the screen in the reader.
    private func landed(_ words: String, _ name: String) {
        XCTAssertTrue(app.readerLogo.waitForExistence(timeout: 20), name)
        let text = webText(words)
        XCTAssertTrue(text.waitForExistence(timeout: 30), "\(name): no '\(words)'")
        var ok = false
        for _ in 0..<20 where !ok {
            let f = text.frame
            ok = f.height > 0 && f.minY > 40 && f.minY < window.maxY - 40
            if !ok { usleep(500_000) }
        }
        say("\(name): '\(words)' at \(text.frame) in \(window)")
        shot(name)
        XCTAssertTrue(ok, "\(name): \(text.frame)")
    }

    private func experimentIsUp(_ name: String) {
        let trace = app.descendants(matching: .any)["experiment-trace"].firstMatch
        XCTAssertTrue(trace.waitForExistence(timeout: 20), name)
        sleep(4)
        shot(name)
    }

    // MARK: Search

    func testTheWholeSiteMapBeforeTyping() throws {
        launch()
        openSearch()
        sleep(1)
        shot("search-1-empty")
        var seen: [String] = [], parts: [String: [String]] = [:], current = "", ends = 0
        var numbers: [CGFloat] = [], titles: [CGFloat] = [], rows: [CGFloat] = []
        var last = ""
        let v = view
        for _ in 0..<90 {
            let p = pixels
            // The rows wholly on the screen, from the top down.
            let shown = try rowsNow().filter { $0.frame.minY >= v.minY && $0.frame.maxY <= v.maxY }.sorted { $0.frame.minY < $1.frame.minY }
            let now = shown.map(\.label).joined()
            if now == last { ends += 1; if ends == 2 { break }; drag(min(260, v.height * 0.6)); continue }
            ends = 0; last = now
            // Rows over the first article on the screen belong to the one before it.
            let names = Self.titles + ["About Artificial Minds", "Privacy Policy"]
            if let first = shown.first(where: { $0.id == "search-group" }), let k = names.firstIndex(of: first.label), k > 0 { current = names[k - 1] }
            for e in shown {
                XCTAssertGreaterThanOrEqual(e.frame.height, 43.5, e.label)
                let x = e.id == "search-group" ? cardEdges(e.frame, e.value, p) : edges(e.frame, e.value, p)
                if e.id == "search-group" {
                    current = e.label
                    if !seen.contains(current) {
                        seen.append(current)
                        if let n = x.number { numbers.append(n) }
                        if !e.value.isEmpty { titles.append(x.title) }
                    }
                } else if !current.isEmpty, !(parts[current] ?? []).contains(e.label) {
                    parts[current, default: []].append(e.label)
                    rows.append(x.title)
                }
            }
            drag(min(260, v.height * 0.6))
        }
        shot("search-1-empty-end")
        say("articles \(seen)")
        say("rows \(parts.mapValues(\.count)); number left edges \(numbers); article edges \(titles); section edges \(Set(rows.map { ($0 * 2).rounded() / 2 }))")
        XCTAssertEqual(seen, Self.titles + ["About Artificial Minds", "Privacy Policy"])
        XCTAssertEqual(numbers.count, 12)
        XCTAssertEqual(parts["Can Artificial Minds Feel? Search Me."]?.count, 9)
        XCTAssertEqual(parts["Folding a Protein, Folding a Shirt"]?.count, 18)
        XCTAssertEqual(parts["A Likely Story"]?.suffix(3), ["Most-visited tools", "Sources", "Timeline"])
        XCTAssertLessThan(numbers.max()! - numbers.min()!, 3, "the numbers start on one line")
        // A title stands 8 points after its number, so those of 1 to 9 share a line and those of 10 to 12 another.
        for some in [titles.prefix(9), titles.suffix(3)] { XCTAssertLessThan(some.max()! - some.min()!, 3, "the articles start on one line") }
        XCTAssertLessThan(rows.max()! - rows.min()!, 3, "the sections start on one line")
    }

    func testTypingShrinksTheSameRows() {
        launch()
        openSearch()
        let two = articles.matching(NSPredicate(format: "label == %@", Self.titles[1])).firstMatch
        let chapter = sections.matching(NSPredicate(format: "label BEGINSWITH 'Is there anyone in there to feel? First'")).firstMatch
        bring(two, "article 2")
        let card = cardEdges(two.frame.intersection(view), "2", pixels)
        bring(chapter, "chapter I")
        let p = pixels
        let before = (two.frame, edges(chapter, p))
        enter("memory")
        XCTAssertTrue(app.staticTexts["33 results"].firstMatch.waitForExistence(timeout: 8))
        shot("search-2-memory")
        XCTAssertEqual(articles.firstMatch.label, Self.titles[1], "the list is at its top")
        let q = pixels
        let after = (two.frame, edges(chapter, q))
        let found = cardEdges(two.frame.intersection(view), "2", q)
        say("before \(before) \(card) after \(after) \(found)")
        XCTAssertEqual(card.title, found.title, accuracy: 0.6); XCTAssertEqual(card.number!, found.number!, accuracy: 0.6)
        XCTAssertEqual(before.0.minX, after.0.minX, accuracy: 0.6); XCTAssertEqual(before.0.width, after.0.width, accuracy: 0.6)
        XCTAssertEqual(before.1.title, after.1.title, accuracy: 0.6)
        XCTAssertEqual(before.1.number!, after.1.number!, accuracy: 0.6)
        let line = sentences.firstMatch
        XCTAssertTrue(line.label.localizedCaseInsensitiveContains("memory"))
        XCTAssertGreaterThan(q.ink(line.frame), 60, "the word stands in ink in the grey sentence")
        // Down the list: the articles that have the word, in order.
        var seen: [String] = []
        for _ in 0..<60 {
            for e in articles.allElementsBoundByIndex where !seen.contains(e.label) { seen.append(e.label) }
            if seen.count == 7 { break }
            drag(min(260, view.height * 0.6))
        }
        XCTAssertEqual(seen, [1, 3, 5, 6, 8, 9, 11].map { Self.titles[$0] })
    }

    func testShowMoreOpensTheRest() {
        launch()
        openSearch()
        enter("memory")
        app.typeText("\n")
        sleep(1)
        let more = app.buttons["Show 11 more"].firstMatch
        bring(more, "Show 11 more")
        shot("search-3-more-before")
        let first = more.frame.minY
        more.tap()
        XCTAssertTrue(more.waitForNonExistence(timeout: 5))
        shot("search-3-more-after")
        var labels = Set<String>()
        let next = articles.matching(NSPredicate(format: "label == %@", Self.titles[5])).firstMatch
        let four = articles.matching(NSPredicate(format: "label == %@", Self.titles[3])).firstMatch
        for _ in 0..<10 where !(four.exists && four.frame.minY > view.minY) { drag(-240) }
        XCTAssertTrue(four.exists)
        for _ in 0..<40 {
            let from = four.exists ? four.frame.maxY : -10_000, to = next.exists ? next.frame.minY : 10_000
            for r in sentences.allElementsBoundByIndex where r.frame.minY > from && r.frame.minY < to { labels.insert(r.label) }
            if next.exists && next.frame.minY < view.maxY { break }
            drag(200)
        }
        say("Show 11 more at \(first); sentences under article 4: \(labels.count)")
        XCTAssertEqual(labels.count, 14)
    }

    func testClearBringsTheWholeMapBack() {
        launch()
        let field = openSearch()
        enter("zebra")
        XCTAssertTrue(app.staticTexts["Nothing on Artificial Minds has this word."].firstMatch.waitForExistence(timeout: 8))
        XCTAssertEqual(articles.firstMatch.label, Self.titles[0])
        XCTAssertFalse(sentences.firstMatch.exists)
        shot("search-4-none")
        app.buttons["Clear"].firstMatch.tap()
        enter("light")
        shot("search-5-light")
        let begins = sections.matching(NSPredicate(format: "label == 'Where the Light Begins'"))
        bring(begins.firstMatch, "the experiment")
        shot("search-5-light-experiment")
        XCTAssertEqual(begins.count, 1)
        XCTAssertNotEqual(begins.firstMatch.value as? String ?? "", "", "the experiment has its number")
        app.buttons["Clear"].firstMatch.tap()
        sleep(1)
        XCTAssertFalse(app.buttons["Clear"].firstMatch.exists)
        XCTAssertFalse(sentences.firstMatch.exists)
        XCTAssertEqual(articles.firstMatch.label, Self.titles[0])
        XCTAssertGreaterThanOrEqual(articles.firstMatch.frame.minY, field.frame.maxY)
        shot("search-6-cleared")
    }

    func testTheNetworksStandUnderTheirChapter() {
        launch()
        openSearch()
        enter("burnt scroll")
        app.typeText("\n")
        sleep(1)
        let network = sections.matching(NSPredicate(format: "label == 'Decipher a burnt scroll'")).firstMatch
        let chapter = sections.matching(NSPredicate(format: "label == 'The dozen networks'")).firstMatch
        bring(network, "the network")
        shot("search-7-networks")
        XCTAssertTrue(chapter.exists)
        XCTAssertLessThan(chapter.frame.minY, network.frame.minY)
        let p = pixels
        let a = edges(chapter, p), b = edges(network, p)
        say("chapter \(a) network \(b)")
        XCTAssertEqual(b.title, a.title, accuracy: 3, "every row's words stand on one line")
        XCTAssertEqual(network.value as? String, "7")
    }

    func testEachRowOpensItsPlace() {
        launch()
        openSearch()
        // An article.
        let story = articles.matching(NSPredicate(format: "label == %@", Self.titles[1])).firstMatch
        bring(story, "article 2")
        story.tap()
        XCTAssertTrue(app.readerLogo.waitForExistence(timeout: 20))
        sleep(3)
        shot("open-1-article")
        app.readerSwipeBack()
        XCTAssertTrue(articles.firstMatch.waitForExistence(timeout: 10))
        // A chapter.
        let chapter = sections.matching(NSPredicate(format: "label == 'The answer points back at humans'")).firstMatch
        bring(chapter, "chapter IV")
        chapter.tap()
        landed("The answer points back at humans", "open-2-section")
        app.readerSwipeBack()
        // An experiment.
        let mirror = sections.matching(NSPredicate(format: "label == 'The Mirror Search'")).firstMatch
        XCTAssertTrue(articles.firstMatch.waitForExistence(timeout: 10))
        bring(mirror, "the experiment")
        mirror.tap()
        experimentIsUp("open-3-experiment")
        app.terminate()
        // A sentence.
        launch()
        openSearch()
        enter("memory")
        app.typeText("\n")
        sleep(1)
        let line = sentences.matching(NSPredicate(format: "label CONTAINS 'What looks like memory'")).firstMatch
        bring(line, "the sentence")
        line.tap()
        landed("What looks like memory", "open-4-sentence")
        app.readerSwipeBack()
        XCTAssertTrue(app.staticTexts["33 results"].firstMatch.waitForExistence(timeout: 10))
        XCTAssertTrue(line.waitForExistence(timeout: 5), "the list is where it was")
    }

    func testTheGalleryRowsOpenTheGallery() {
        launch()
        openSearch()
        sections.firstMatch.tap()
        XCTAssertTrue(app.textFields["search-field"].firstMatch.waitForNonExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] 'Ninety-Nine Works'")).firstMatch.waitForExistence(timeout: 10))
        sleep(1)
        shot("open-5-gallery-story")
    }

    func testLargeText() {
        for size in ["XXXL", "AccessibilityXXXL"] {
            launch(size: size)
            openSearch()
            sleep(1)
            shot("large-\(size)-1")
            drag(min(240, view.height * 0.7)); drag(min(240, view.height * 0.7))
            shot("large-\(size)-2")
            enter("memory")
            app.typeText("\n")
            sleep(1)
            shot("large-\(size)-3")
            drag(min(300, view.height * 0.7))
            shot("large-\(size)-4")
            for e in articles.allElementsBoundByIndex + sections.allElementsBoundByIndex + sentences.allElementsBoundByIndex {
                XCTAssertGreaterThanOrEqual(e.frame.minX, 0)
                XCTAssertLessThanOrEqual(e.frame.maxX, window.maxX + 0.5, e.label)
            }
            app.terminate()
            launch("did-ai-write-this/a-likely-story.html", size: size)
            openContents()
            shot("large-\(size)-5-contents")
            app.scrollViews["contents-list"].firstMatch.swipeUp(velocity: .slow)
            sleep(1)
            shot("large-\(size)-6-contents")
            app.terminate()
        }
    }

    // MARK: Contents

    private func openContents() {
        XCTAssertTrue(app.readerLogo.waitForExistence(timeout: 45))
        sleep(1)
        app.readerBarBack()
        let contents = app.buttons["Contents"].firstMatch
        XCTAssertTrue(contents.wait(for: \.isHittable, toEqual: true, timeout: 45))
        sleep(2)
        let list = app.scrollViews["contents-list"].firstMatch
        if !list.exists { contents.tap() }
        XCTAssertTrue(list.waitForExistence(timeout: 8))
        sleep(1)
    }

    private var contentsRows: XCUIElementQuery {
        app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'contents-' AND identifier != 'contents-card'"))
    }
    private func marked() -> [String] { contentsRows.allElementsBoundByIndex.filter(\.isSelected).map(\.identifier) }

    func testContentsShowsTheCardAndTheRows() {
        launch("did-ai-write-this/a-likely-story.html")
        openContents()
        shot("contents-1-top")
        let card = app.buttons["contents-card"].firstMatch
        XCTAssertEqual(card.label, "A Likely Story")
        XCTAssertEqual(card.value as? String, "5", "the article's number")
        let rows = contentsRows.allElementsBoundByIndex
        XCTAssertEqual(rows.map(\.identifier), ["contents-clues", "contents-watermark", "contents-record", "contents-both", "contents-humanizers",
                                                "contents-summary", "contents-visits", "contents-sources", "contents-timeline"])
        XCTAssertEqual(rows.map { ($0.value as? String) ?? "" }, ["1", "2", "3", "", "", "", "A", "B", "C"])
        for word in ["Chapters", "Appendix"] { XCTAssertTrue(app.staticTexts[word].firstMatch.exists, word) }
        let list = app.scrollViews["contents-list"].firstMatch.frame
        let p = pixels
        let lefts = rows.filter { $0.frame.maxY <= min(list.maxY, window.maxY) }.map { edges($0, p).title }
        say("contents title edges \(lefts)")
        XCTAssertLessThan(lefts.max()! - lefts.min()!, 3)
        // A finger scrolls the page into a chapter: Contents marks it.
        let column = window.width >= 700
        if !column { app.buttons["Close"].firstMatch.tap(); XCTAssertTrue(card.waitForNonExistence(timeout: 6)) }
        let x = column ? 0.75 : 0.5
        let two = app.webViews.staticTexts.matching(NSPredicate(format: "label == 'Watermarks'")).firstMatch
        for _ in 0..<40 {
            if two.exists && two.frame.height > 0 && two.frame.minY < -80 { break }
            let from = app.coordinate(withNormalizedOffset: CGVector(dx: x, dy: 0.85))
            from.press(forDuration: 0.03, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: x, dy: 0.2)), withVelocity: .fast, thenHoldForDuration: 0.1)
            usleep(600_000)
        }
        sleep(2)
        shot("contents-2-scrolled-page")
        if !column { openContents() }
        shot("contents-3-marked")
        let now = marked()
        say("marked after the scroll \(now)")
        XCTAssertEqual(now.count, 1)
        XCTAssertNotEqual(now, ["contents-clues"])
        // The dot, at the right of the marked row alone.
        let q = pixels
        for r in contentsRows.allElementsBoundByIndex where r.frame.maxY < min(list.maxY, window.maxY) && r.frame.minY > list.minY {
            let f = r.frame
            let dot = !q.runs(CGRect(x: f.maxX - 9, y: f.midY - 3, width: 9, height: 6), gap: 5).isEmpty
            if f.height < 50 || r.isSelected { XCTAssertEqual(dot, r.isSelected, r.label) }
        }
        // A tap jumps.
        app.buttons["contents-record"].firstMatch.tap()
        landed("Editing history", "contents-4-jumped")
        if !column { openContents() }
        XCTAssertEqual(marked(), ["contents-record"])
        shot("contents-5-marked-after-jump")
        // The card goes to the top.
        for _ in 0..<4 where !card.isHittable { app.scrollViews["contents-list"].firstMatch.swipeDown() }
        card.tap()
        sleep(2)
        shot("contents-6-top-of-page")
        if !column { openContents() }
        XCTAssertEqual(marked(), [])
    }

    func testContentsOpensAnExperiment() {
        launch("can-artificial-minds-feel/can-artificial-minds-feel.html#ch2")
        openContents()
        shot("contents-7-feel")
        XCTAssertEqual(marked(), ["contents-ch2"])
        let mirror = app.buttons["contents-mirror-search"].firstMatch
        for _ in 0..<6 where !mirror.isHittable { app.scrollViews["contents-list"].firstMatch.swipeUp(velocity: .slow) }
        mirror.tap()
        experimentIsUp("contents-8-experiment")
    }

    func testContentsOfTheTwelveNetworks() {
        launch("folding-a-protein-folding-a-shirt/folding-a-protein-folding-a-shirt.html")
        openContents()
        shot("contents-9-networks")
        let two = app.buttons["contents-s-the-dozen-networks"].firstMatch, one = app.buttons["contents-n1"].firstMatch
        let p = pixels
        XCTAssertEqual(edges(one, p).title, edges(two, p).title, accuracy: 3, "every row's words stand on one line")
        XCTAssertTrue(ruled(two.frame, p), "a hair line stands over the chapter")
        XCTAssertFalse(ruled(one.frame, p), "none stands over a network, which belongs to the chapter over it")
        one.tap()
        sleep(2)
        if window.width < 700 { openContents() }
        XCTAssertEqual(marked(), ["contents-n1"])
    }
}
