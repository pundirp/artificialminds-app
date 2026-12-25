import XCTest

final class LatestTests: FingerCase {
    /// Latest holds every piece, each under the month it came in, and no month stands empty. An iPad's cards fill their line, also
    /// where a month has one piece alone.
    func testEveryPieceStandsUnderItsMonth() {
        launch()
        goTo("Latest")
        let months = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
        var order: [String] = [], quiet = false, over = false
        let end = Date().addingTimeInterval(110)
        while !over, Date() < end {
            let room = readable, before = order.count
            for i in everything().filter({ $0.inList && $0.frame.height > 1 && room.intersects($0.frame) }).sorted(by: { ($0.frame.minY, $0.frame.minX) < ($1.frame.minY, $1.frame.minX) }) {
                let month = i.type == .staticText && months.contains { i.label.lowercased().hasPrefix($0.lowercased() + " 20") }
                let said = month ? "month " + i.label.capitalized : i.id.hasPrefix("latest-") ? "piece " + i.id : ""
                if !said.isEmpty, !order.contains(said) { order.append(said) }
            }
            over = quiet && order.count == before        // twice nothing new: this is the end
            quiet = order.count == before
            drag(-0.4 * room.height)
        }
        say("\(order)")
        for id in Essay.all.map(\.id) + ["1"] { XCTAssertTrue(order.contains("piece latest-" + id), "Latest lists piece \(id)") }
        XCTAssertGreaterThanOrEqual(order.filter { $0.hasPrefix("month ") }.count, 8, "the months")
        for (k, what) in order.enumerated() where what.hasPrefix("month ") {
            XCTAssertTrue(k + 1 < order.count && order[k + 1].hasPrefix("piece "), "\(what) has a piece under it")
        }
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
    /// is open or right after Back, its row is still in sight.
    func testBackReturnsToTheSameRow() {
        launch(textSize: "AccessibilityXXXL")
        goTo("Latest")
        let row = app.buttons["latest-" + Essay.toddler.id].firstMatch, what = Essay.toddler.title + " in Latest"
        for turned in ["not at all", "while the essay is open", "right after Back"] {
            let stood = bring(row, what)
            tap(row, what)
            pageShown(.toddler)
            if turned == "while the essay is open" { turn(.landscapeLeft) }
            leaveTheReader()
            if turned == "right after Back" { turn(.landscapeLeft) }
            appears(row, what + ", after Back")
            let now = atRest(row)
            say("turned \(turned): the row stood at \(Int(stood.minY)) and stands at \(Int(now.minY)) in \(window)")
            if turned == "not at all" { XCTAssertEqual(now.minY, stood.minY, accuracy: 3, "Latest stands where it was left") } else {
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
