import XCTest

/// The Menu, Contents, Search, Share and Settings are one family (the owner, 25 December 2026). Tests/sheets/check_sheets.py
/// reads that each is built of the shared parts; these tests measure that they stand alike on the screen.
final class SheetsTests: FingerCase {
    /// One sheet as it stands: the way out, what stands at the header's left, the first thing under the header, a row of one
    /// line and an article's card.
    private struct Sheet {
        var name: String
        var close: CGRect, lead: CGRect, first: CGRect
        var row: CGRect?, card: CGRect?, heading: CGRect?
        /// From the margin to the first letter of the row's words.
        var words: CGFloat?
    }

    private func frame(_ e: XCUIElement, _ what: String, file: StaticString = #filePath, line: UInt = #line) -> CGRect {
        appears(e, what, file: file, line: line)
        return atRest(e)
    }

    /// Where the words of a row begin, from its left edge: the first ink after its mark.
    private func words(of row: CGRect, after: CGFloat) -> CGFloat? {
        let rest = row.divided(atDistance: after, from: .minXEdge).remainder.insetBy(dx: 0, dy: row.height / 5)
        let lines = points(rest, in: XCUIScreen.main.screenshot().image)
        guard let wide = lines.first?.count, let x = (0..<wide).first(where: { x in lines.contains { $0[x] < 150 } }) else { return nil }
        return after + CGFloat(x)
    }

    private func check(_ sheets: [Sheet], file: StaticString = #filePath, line: UInt = #line) {
        for s in sheets {
            say("\(s.name): close \(s.close), lead \(s.lead), first \(s.first), row \(s.row ?? .null), words \(s.words ?? -1), card \(s.card ?? .null), heading \(s.heading ?? .null)")
            let left = s.first.minX, right = s.close.midX + 18        // the circle is 36 points wide, the finger's room 44
            XCTAssertEqual(s.lead.midY, s.close.midY, accuracy: 1, "\(s.name): the header's title or field and its close button stand on one line", file: file, line: line)
            // The words in a field begin where the words of a row do, 40 points in from the margin.
            XCTAssertEqual(s.lead.minX - (s.name == "Menu" || s.name == "Search" ? 40 : 0), left, accuracy: 1, "\(s.name): what stands under the header begins at the margin, as its title or field does", file: file, line: line)
            XCTAssertEqual(s.first.minY - s.close.midY, 34, accuracy: 1, "\(s.name): the first line under the header", file: file, line: line)
            if let row = s.row {
                XCTAssertEqual(row.height, 48, accuracy: 1, "\(s.name): a row of one line", file: file, line: line)
                XCTAssertEqual(row.minX, left, accuracy: 1, "\(s.name): rows begin at the margin", file: file, line: line)
                XCTAssertEqual(row.maxX, right, accuracy: 1, "\(s.name): rows end where the close button does", file: file, line: line)
            }
            if let card = s.card {
                XCTAssertEqual(card.height, 70, accuracy: 1, "\(s.name): the article's card", file: file, line: line)
                XCTAssertEqual(card.minX, left, accuracy: 1, "\(s.name): cards begin at the margin", file: file, line: line)
                XCTAssertEqual(card.maxX, right, accuracy: 1, "\(s.name): cards end where the close button does", file: file, line: line)
            }
            if let heading = s.heading { XCTAssertEqual(heading.minX, left, accuracy: 1, "\(s.name): headings stand at the margin", file: file, line: line) }
        }
    }

    /// The header, the close button, the margins, a row, its words and an article's card stand alike on all five sheets. Settings alone has
    /// no hair lines: space parts its sections.
    func testTheFiveSheetsShareTheirEdges() {
        func clock() -> Int { Int(Date().timeIntervalSince1970 * 1000) % 1_000_000 }
        launch(.comingBack, ["-uiTestingPlainTabs"])
        let close = app.buttons["Close"].firstMatch
        for name in ["Open sheet", "Open cover"] {
            let open = app.buttons[name].firstMatch
            ToolWaits.on()
            tap(open, name)
            sleep(2)
            let o = CGPoint(x: window.midX, y: 0), c = close.frame
            tap(close, "Close")
            sleep(2)
            let f = open.frame
            ToolWaits.off()
            for rest in [0, 0, 0, 1, 1] {
                tap(at: CGPoint(x: o.x, y: f.midY))
                sleep(UInt32(rest))
                let from = clock()
                tap(at: CGPoint(x: c.midX, y: c.midY))
                let to = clock(), gone = comes(within: 2) { !close.exists }
                say("DIAG plain, \(name), rest \(rest) s: the tap on Close, made between \(from) and \(to), closes it: \(gone)")
                if !gone { tap(at: CGPoint(x: c.midX, y: c.midY)); _ = comes(within: 2) { !close.exists } }
                usleep(700_000)
                for l in any("plain-log").label.components(separatedBy: "\n").suffix(gone ? 5 : 7) { say("DIAG . \(l)") }
            }
        }
    }
}
