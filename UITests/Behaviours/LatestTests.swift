import XCTest

final class LatestTests: FingerCase {
    /// Latest holds every piece, each under the month it came in, the newest month first, and no month stands empty. An iPad's cards fill their line, also
    /// where a month has one piece alone.
    func testEveryPieceStandsUnderItsMonth() {
        launch()
        goTo("Latest")
        let months = ["December", "November", "October", "September", "August", "July", "June", "May"].map { ($0 + " 2026").lowercased() }
        // The list makes all its rows at once, so one look has them in their order, also those further down.
        let order = everything().filter { $0.inList && $0.frame.height > 1 }.sorted { ($0.frame.minY, $0.frame.minX) < ($1.frame.minY, $1.frame.minX) }.compactMap { i -> String? in
            let low = i.label.lowercased()
            return i.type == .staticText && low.range(of: "^[a-z]+ 20[0-9]{2}$", options: .regularExpression) != nil ? "month " + low : i.id.hasPrefix("latest-") ? "piece " + i.id : nil
        }
        say("\(order)")
        for id in Essay.all.map(\.id) + ["1"] { XCTAssertTrue(order.contains("piece latest-" + id), "Latest lists piece \(id)") }
        XCTAssertEqual(order.filter { $0.hasPrefix("month ") }.map { String($0.dropFirst(6)) }.filter(months.contains), months, "the months, the newest first")
        for (k, what) in order.enumerated() where what.hasPrefix("month ") {
            XCTAssertTrue(k + 1 < order.count && order[k + 1].hasPrefix("piece "), "\(what) has a piece under it")
        }
        let first = app.buttons["latest-1"].firstMatch
        XCTAssertGreaterThan(look(bring(first, "the oldest piece, at the list's end")).ink, 0.01, "and it is drawn there")
        guard isPad else { return say("a phone has rows, as wide as the screen") }
        let alone = app.buttons["latest-" + Essay.canon.id].firstMatch
        bring(alone, "\(Essay.canon.title), alone in its month")
        let f = atRest(alone)
        XCTAssertGreaterThan(f.width, min(window.width, 1100) * 0.8, "\(Essay.canon.title) fills its line")
        // Its drawing stands whole on a pale tile at the left, 8 points clear of the tile's edges.
        let edge = f.insetBy(dx: 12, dy: 10).divided(atDistance: 4, from: .minYEdge).slice.divided(atDistance: 120, from: .minXEdge).slice
        XCTAssertLessThan(look(edge).ink, 0.02, "the drawing is not cut at its tile's edge")
    }

    /// Back from an essay Latest stands where it was left. At the largest text, and with a turn of the device while the essay
    /// is open or right after Back, its row is still in sight. Turned there and back over the essay, Latest stands where it was left.
    func testRow2() { testBackReturnsToTheSameRow() }
    func testRow3() { testBackReturnsToTheSameRow() }
    func testRow4() { testBackReturnsToTheSameRow() }
    func testBackReturnsToTheSameRow() {
        launch(textSize: "AccessibilityXXXL")
        goTo("Latest")
        let row = app.buttons["latest-" + Essay.toddler.id].firstMatch, what = Essay.toddler.title + " in Latest"
        for turned in ["not at all", "there and back while the essay is open", "while the essay is open", "right after Back"] {
            let stood = bring(row, what)
            tap(row, what)
            pageShown(.toddler)
            if turned.hasSuffix("while the essay is open") { turn(.landscapeLeft) }
            if turned.hasPrefix("there and back") { turn(.portrait) }
            leaveTheReader()
            if turned == "right after Back" { turn(.landscapeLeft) }
            appears(row, what + ", after Back")
            let now = atRest(row)
            say("turned \(turned): the row stood at \(Int(stood.minY)) and stands at \(Int(now.minY)) in \(window)")
            if turned == "not at all" || turned.hasPrefix("there and back") { XCTAssertEqual(now.minY, stood.minY, accuracy: 3, "Latest stands where it was left") } else {
                XCTAssertTrue(isInReach(row), "turned \(turned): the row is in reach")
                XCTAssertGreaterThanOrEqual(now.minY, readable.minY - 3, "turned \(turned): the row's title is clear of the bar")
                turn(.portrait)
            }
        }
    }

    /// A piece that came since the reader's last visit says New. At the next visit nothing does.
    func testAPieceThatCameSinceTheLastVisitSaysNewOnce() {
        launch(lastVisit: "2026-11-30")      // the day of Same Camera, New Lens. The Law came two days later
        func isNew(_ essay: Essay) -> Bool {
            let row = app.buttons["latest-" + essay.id].firstMatch
            bring(row, "\(essay.title) in Latest")
            return row.label.lowercased().hasPrefix("new")
        }
        goTo("Latest")
        XCTAssertTrue(isNew(.law), "the Law, which came since the last visit, says New")
        XCTAssertFalse(isNew(.camera), "an essay that was there at the last visit does not")
        goTo("Home")
        launch(.keeping)
        goTo("Latest")
        XCTAssertFalse(isNew(.law), "the Law says New no more at the next visit")
    }
}
