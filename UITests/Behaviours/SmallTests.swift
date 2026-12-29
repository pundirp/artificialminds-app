import XCTest

/// Scratch, never merge: the ways to give the mark in Contents its room, the address, the cursor.
final class SmallTests: FingerCase {
    private func keep(_ what: String) {
        let a = XCTAttachment(image: XCUIScreen.main.screenshot().image, quality: .original)
        a.name = what
        a.lifetime = .keepAlways
        add(a)
        say("PICTURE \(what)")
    }

    /// How many rows wrap in another way with so much room kept, at each text size and width.
    func testMeasure() {
        let widths: [(String, CGFloat)] = [("ipad column", 288), ("se", 343), ("402", 370), ("440", 408)]
        let sizes: [(String, UIContentSizeCategory)] = [("small", .small), ("large", .large), ("xxxl", .extraExtraExtraLarge), ("ax1", .accessibilityMedium), ("ax5", .accessibilityExtraExtraExtraLarge)]
        for (wn, w) in widths { for (sn, size) in sizes {
            let traits = UITraitCollection(preferredContentSizeCategory: size), big = size.isAccessibilityCategory
            let font = UIFontMetrics(forTextStyle: .body).scaledFont(for: UIFont(name: "Iowan Old Style", size: 17)!, compatibleWith: traits)
            func lines(_ t: String, _ room: CGFloat) -> Int {
                Int((NSAttributedString(string: t, attributes: [.font: font]).boundingRect(with: CGSize(width: room, height: 9999), options: [.usesLineFragmentOrigin, .usesFontLeading], context: nil).height / font.lineHeight).rounded())
            }
            var out: [String] = []
            for keep in [9, 15, 21] as [CGFloat] {
                let hit = Self.rows.filter { let room = w - (big ? 0 : $0.2 ? 80 : 40); return lines($0.3, room) != lines($0.3, room - keep) }
                out.append("\(Int(keep)): \(hit.count) \(sn == "large" ? hit.map { $0.0 + "/" + $0.1 }.joined(separator: " ") : "")")
            }
            say("MEASURE \(wn) \(sn) of \(Self.rows.count): " + out.joined(separator: " | "))
        } }
    }

    func testDots() {
        for way in isPad ? ["old", "room", "less", "margin"] : ["old", "room"] {
            launch(page: Essay.law.path, environment: ["AM_DOT": way])
            let list = openContents(), part = list.frame.intersection(window)
            func rows() -> [String: CGFloat] {
                Dictionary(everything().filter { $0.type == .button && $0.id.hasPrefix("contents-") }.map { (String($0.id.dropFirst(9)), $0.frame.height) }, uniquingKeysWith: { a, _ in a })
            }
            let rest = rows()
            bring(list.buttons["contents-ch6b"].firstMatch, "2.5", in: part)
            sleep(1)
            keep("law \(way) rest")
            say("ROWS \(way) rest: " + rest.sorted { $0.key < $1.key }.map { "\($0.key) \(Int($0.value))" }.joined(separator: ", "))
            for id in isPad ? ["ch6b", "ch8"] : ["ch6b", "ch5", "ch7"] {
                goToChapter(id)
                _ = openContents()
                sleep(1)
                let now = rows()
                say("ROWS \(way) \(id) marked \(marked), changed: \(now.filter { rest[$0.key] != $0.value }.map { "\($0.key) \(rest[$0.key] ?? 0) to \($0.value)" })")
                keep("law \(way) \(id)")
                if !isPad { tap(inFront(buttons("Close")), "Close"); goes(app.scrollViews["contents-list"].firstMatch, "Contents") }
            }
        }
        XCTFail("the pictures are kept")
    }

    func testAddresses() {
        var bad = 0
        for n in 0..<9 {
            launch(page: Essay.searchMe.path + "#ch2")
            _ = openContents()
            let ok = comes(within: 5) { marked == ["ch2"] }
            if !ok { bad += 1 }
            let lines = any("reader-trace").label.components(separatedBy: "\n").filter { l in ["passing", "chapter", "cover lifted", "nudg", "ready", "painted", "blank", "layout", "place"].contains { l.contains($0) } }
            say("ADDRESS \(n) \(ok ? "right" : "WRONG \(marked)"): " + lines.suffix(25).joined(separator: " / "))
        }
        say("ADDRESSES wrong \(bad) of 9")
    }

    func testCaretCursor() {
        launch(environment: ["AM_CARET": "cursor"])
        let began = Date()
        let field = search(for: "wa")
        say("CARET cursor: \(field.value ?? "") after \(Int(Date().timeIntervalSince(began))) s")
        searchAgain(for: "to")
        say("CARET cursor: again after \(Int(Date().timeIntervalSince(began))) s")
    }

    func testCaretBox() {
        launch(environment: ["AM_CARET": "box"])
        tap(inFront(buttons("Search")), "the Search button")
        let began = Date()
        tap(app.textFields["search-field"].firstMatch, "the field")
        say("CARET box: one tap took \(Int(Date().timeIntervalSince(began))) s")
    }

    /// Clear with the keyboard away, as in the four tests that stood still.
    func testClear() {
        launch()
        _ = searchInFull(for: "me")
        let began = Date()
        var n = 0, longest = 0.0
        while Date().timeIntervalSince(began) < 125 {
            let t = Date()
            drag(-0.6 * searchList.height, in: searchList)
            searchAgain(for: "me")
            pressSearchKey()
            goes(app.keyboards.firstMatch, "the keyboard")
            n += 1
            longest = max(longest, Date().timeIntervalSince(t))
        }
        say("CLEAR \(n) times, the longest \(Int(longest)) s")
    }
    func testClearAgain() { testClear() }
    func testClearThird() { testClear() }

    private static let rows: [(String, String, Bool, String)] = [
        ("2a", "ch1", false, "Is there anyone in there to feel? First, the artificial mind"),
        ("2a", "ch2", false, "Is there anyone in there to feel? Now, humans"),
        ("2a", "ch3", false, "Artificial minds try to survive. What does that prove?"),
        ("2a", "ch4", false, "The answer points back at humans"),
        ("2b", "sec1", false, "Legal person"),
        ("2b", "ch1", true, "What a legal person is"),
        ("2b", "ch2", true, "New Zealand made a river a legal person"),
        ("2b", "sec2", false, "In the United States"),
        ("2b", "ch3", true, "State-by-state overview"),
        ("2b", "ch4", true, "Four states say no to AI personhood"),
        ("2b", "ch5", true, "Nonsentient, by law"),
        ("2b", "ch6", true, "What a chatbot may call itself"),
        ("2b", "ch6b", true, "Can an AI be an inventor?"),
        ("2b", "sec3", false, "Outside the United States"),
        ("2b", "ch7", true, "Europe’s brush with robot personhood"),
        ("2b", "ch8", true, "AI inventors outside the United States"),
        ("2b", "ch9", true, "Argentina’s sociedad automatizada"),
        ("2b", "ch10", true, "Mandating “I am an AI”"),
        ("2b", "sec4", false, "The arguments"),
        ("2b", "ch11", true, "Who pays when an AI messes up"),
        ("2b", "ch12", true, "Ban now, or wait"),
        ("2b", "ch13", true, "Nonsentient, for how long?"),
        ("2b", "sec5", false, "What comes next"),
        ("2b", "ch14", true, "State bills for 2027"),
        ("2b", "ch15", true, "Artificial Minds and Congress"),
        ("2b", "conclusion", false, "Conclusion"),
        ("2b", "appendix", false, "Appendix"),
        ("2b", "appx-a", false, "A. Key bills and laws, with their status"),
        ("2b", "appx-b", false, "B. Sources"),
        ("3", "ch1", false, "The baby’s brain comes ready to learn"),
        ("3", "ch2", false, "45 million words against 11.7 trillion"),
        ("3", "ch3", false, "Four Harry Potter books, taken in at once"),
        ("3", "ch4", false, "Monday’s lesson is still there on Friday"),
        ("3", "ch5", false, "Four abilities models still lack"),
        ("3", "ending", false, "Slow to learn, quick to catch on"),
        ("3", "sources", false, "Appendix"),
        ("3", "sources", false, "Sources"),
        ("4", "clues", false, "AI detectors"),
        ("4", "mimic", true, "An AI trained to mimic another AI"),
        ("4", "catch", true, "An AI trained to catch another AI"),
        ("4", "detector-limits", true, "What an AI detector cannot do"),
        ("4", "watermark", false, "Watermarks"),
        ("4", "planted", true, "How the watermark is planted"),
        ("4", "checker", true, "How a checker finds watermarks"),
        ("4", "designs", true, "Two real designs"),
        ("4", "who-watermarks", true, "Who watermarks text today"),
        ("4", "watermark-limits", true, "What a watermark cannot do"),
        ("4", "record", false, "Editing history"),
        ("4", "history-looks", true, "What an editing history looks like"),
        ("4", "history-limits", true, "What an editing history cannot do"),
        ("4", "both", false, "What if a person and a machine both wrote it?"),
        ("4", "humanizers", false, "Humanizers: tools that rewrite AI text to get it past detectors"),
        ("4", "summary", false, "In summary"),
        ("4", "appendix", false, "Appendix"),
        ("4", "visits", false, "A. Most-visited tools"),
        ("4", "sources", false, "B. Sources"),
        ("4", "timeline", false, "C. Timeline"),
        ("5", "ch1", false, "Is it a brain? What's really going on inside"),
        ("5", "ch2", false, "How does it learn?"),
        ("5", "ch3", false, "Why are some AIs free to download?"),
        ("5", "ch4", false, "How do you run one yourself?"),
        ("5", "ch5", false, "What else can this trick do?"),
        ("5", "ch6", false, "Where do you start?"),
        ("5", "glossary", false, "Appendix"),
        ("5", "glossary", false, "Small glossary"),
        ("6a", "the-people-in-this-story", false, "The people in this story"),
        ("6a", "a-clockmaker-is-dead-and-his-own-clock-stopped-at-twenty-past-eight", false, "A clockmaker is dead, and his own clock stopped at twenty past eight"),
        ("6a", "plodd-had-every-fact-in-the-case-and-no-case-at-all", false, "Plodd had every fact in the case and no case at all"),
        ("6a", "veritys-rule-read-the-room-before-you-write-then-say-nothing-more", false, "Verity's rule: read the room before you write, then say nothing more"),
        ("6a", "the-first-read-told-the-footman-what-to-look-for-the-second-read-found-it", false, "The first read told the footman what to look for. The second read found it."),
        ("6a", "the-last-witness-to-sit-down-was-the-only-one-who-had-read-everything", false, "The last witness to sit down was the only one who had read everything"),
        ("6a", "the-story-was-a-transformer-acted-out-in-a-country-house", false, "The story was a transformer, acted out in a country house"),
        ("6b", "big-picture", false, "The big picture"),
        ("6b", "job", true, "The model predicts the next word"),
        ("6b", "vectors", true, "Words become tokens, and tokens become numbers"),
        ("6b", "stack", true, "The numbers pass through twelve layers"),
        ("6b", "inside-one-layer", false, "Inside each layer"),
        ("6b", "layer", true, "Every layer has two steps"),
        ("6b", "attention", true, "Step one: attention looks back at earlier words"),
        ("6b", "feedforward", true, "Step two: feed-forward checks each word against learned patterns"),
        ("6b", "putting-it-together", false, "Putting it together"),
        ("6b", "bank", true, "How “Golden” changes what comes after “Gate”"),
        ("6b", "output", true, "Picking the next word"),
        ("6b", "conclusion", false, "Conclusion"),
        ("6b", "appendix", false, "Appendix"),
        ("6b", "simplified", false, "A. What we simplified"),
        ("6b", "glossary", false, "B. Glossary"),
        ("6b", "advanced", false, "C. More advanced topics"),
        ("6b", "sources", false, "D. Sources"),
        ("7", "the-top-shelf", false, "The Top Shelf"),
        ("7", "the-next-50", false, "The Next 50"),
        ("7", "advice-from-the-elders", false, "Advice From the Elders"),
        ("8", "s1", false, "Context window: the model writes from the text it is given"),
        ("8", "s2", false, "Ontology: write down what each table and code stands for"),
        ("8", "s3", false, "Semantic layer: define each of the company’s numbers once"),
        ("8", "s4", false, "RAG: search documents and copy the best chunks into the context"),
        ("8", "s5", false, "Knowledge graph: link related records so an agent can follow the connections"),
        ("8", "s6", false, "Agents and MCP: fetch one piece at a time through tools"),
        ("8", "s7", false, "Guardrails: limit what the agent can read and change"),
        ("8", "s8", false, "Evaluation: test the agent on past requests with known answers"),
        ("8", "ending", false, "The final reply"),
        ("8", "appendices", false, "Appendix"),
        ("8", "appx-a", false, "A. Twelve RAG methods"),
        ("8", "appx-b", false, "B. Words to know"),
        ("8", "sources", false, "C. Sources"),
        ("9", "s-how-every-deep-learning-network-works", false, "How every deep learning network works"),
        ("9", "s-the-dozen-networks", false, "The dozen networks"),
        ("9", "n1", false, "Recognise a song"),
        ("9", "n2", false, "Rank the posts in a feed"),
        ("9", "n3", false, "Cool a data centre"),
        ("9", "n4", false, "Check eyes for disease"),
        ("9", "n5", false, "Make a picture from text"),
        ("9", "n6", false, "Forecast the weather"),
        ("9", "n7", false, "Decipher a burnt scroll"),
        ("9", "n8", false, "Predict how a protein folds"),
        ("9", "n9", false, "Shrink video"),
        ("9", "n10", false, "Describe photographs"),
        ("9", "n11", false, "Fold a shirt"),
        ("9", "n12", false, "Make a quick decision"),
        ("9", "s-putting-it-all-together", false, "Putting it all together"),
        ("9", "s-why-protein-folding-was-solved-before-shirt-folding", false, "Why protein folding was solved before shirt folding"),
        ("9", "s-appendix", false, "Appendix"),
        ("9", "technical-names", false, "A. The technical names"),
        ("9", "sources", false, "B. Sources"),
        ("10", "s1", false, "LoRA and other ways to change an AI model"),
        ("10", "s1-1", true, "Three ways to change an AI model’s answers"),
        ("10", "s1-2", true, "Full fine-tuning and LoRA"),
        ("10", "s2", false, "How LoRA works"),
        ("10", "s2-1", true, "The two strips beside each table"),
        ("10", "s2-2", true, "Changing adapters on one AI model"),
        ("10", "s3", false, "Three adapters trained for this article"),
        ("10", "s3-1", true, "The three dictionaries"),
        ("10", "s3-2", true, "A prompt compared with an adapter"),
        ("10", "s3-3", true, "Five words with no adapter and with each adapter"),
        ("10", "s4", false, "Using LoRA"),
        ("10", "s4-1", true, "Jobs that suit an adapter"),
        ("10", "s4-2", true, "Three things to know before using an adapter"),
        ("10", "conclusion", false, "Conclusion"),
        ("10", "appendix", false, "Appendix"),
        ("10", "apx-a", false, "A. How the adapters were trained"),
        ("10", "apx-b", false, "B. Where the strips sit inside a transformer"),
        ("10", "apx-c", false, "C. Glossary"),
        ("10", "apx-d", false, "D. Sources")
    ]
}
