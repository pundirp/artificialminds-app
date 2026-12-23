import XCTest

/// Temporary (walk3-1223-h10): drags that start under the clock while the bar is away. Never merged.
final class Diag10Tests: FingerCase {
    func testDragsFromTheTop() {
        launch()
        openEssay(.law)
        let words = app.webViews.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'A river cannot speak for itself'")).firstMatch
        appears(words, "the words")
        for round in ["a", "b"] {
            for y in [26.0, 34.0, 42.0, 50.0, 70.0, 100.0] {
                drag(-250, speed: 700); drag(-250, speed: 700)     // reading on sends the bar away
                let away = !isInReach(app.readerLogo), before = atRest(words).minY
                drag(200, from: CGPoint(x: 181, y: y), speed: 700, hold: 0.35)
                say("TOP \(round) from \(Int(y)): bar away \(away), moved \(Int(atRest(words).minY - before))")
            }
        }
    }
}
