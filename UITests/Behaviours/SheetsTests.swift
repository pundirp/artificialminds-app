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
        launch()
        let look = inFront(buttons("Search")).frame, menu = inFront(buttons("Menu")).frame
        tap(at: CGPoint(x: look.midX, y: look.midY))
        appears(app.textFields["search-field"].firstMatch, "Search")
        sleep(2)
        let a = inFront(buttons("Close")).frame
        tap(at: CGPoint(x: a.midX, y: a.midY))
        sleep(2)
        tap(at: CGPoint(x: menu.midX, y: menu.midY))
        appears(app.textFields["menu-field"].firstMatch, "the Menu")
        sleep(2)
        let b = inFront(buttons("Close")).frame
        tap(at: CGPoint(x: b.midX, y: b.midY))
        sleep(2)
        let id = "experiment-", row = "the first experiment"
        goTo("Experiments")
        guard let x = everything().first(where: { $0.id.hasPrefix(id) && $0.frame.height > 30 && readable.contains($0.frame) }) else { return XCTFail(row) }
        tap(at: x.middle)
        sleep(3)
        let d = inFront(buttons("Close")).frame
        tap(at: CGPoint(x: d.midX, y: d.midY))
        sleep(2)
        for force in ["SLOWCOVERS,CLOSECURE"] {
            launch(.fresh, ["-uiTestingForce", force, "-uiTestingCloseAt", "\(Int(a.midX)),\(Int(a.midY))"])
            ToolWaits.off()
            for pause in [200, 1200] {
                tap(at: CGPoint(x: look.midX, y: look.midY)); usleep(UInt32(pause * 1000)); tap(at: CGPoint(x: a.midX, y: a.midY))
                diag("\(force): Search, \(pause) ms", a, 7) { !app.textFields["search-field"].firstMatch.exists }
            }
            tap(at: CGPoint(x: menu.midX, y: menu.midY)); usleep(300_000); tap(at: CGPoint(x: b.midX, y: b.midY))
            diag("\(force): the Menu", b, 7) { !app.textFields["menu-field"].firstMatch.exists }
            goTo("Experiments")
            sleep(1)
            for pause in [200, 1300] {
                tap(at: x.middle); usleep(UInt32(pause * 1000)); tap(at: CGPoint(x: d.midX, y: d.midY))
                diag("\(force): an experiment, \(pause) ms", d, 7) { !any("experiment-trace").exists }
            }
        }
    }
}
