import XCTest

final class ProbeTests: FingerCase {
    func testWhereAPullTakesHold() {
        launch()
        openEssay(.law)
        let w = window
        let words = app.webViews.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'A river cannot speak for itself'")).firstMatch
        bring(words, "the words")
        for y in [34, 50, 80, 34, 50, 80] as [CGFloat] {
            drag(-200, from: CGPoint(x: w.midX, y: w.height * 0.75), speed: 500)
            let before = atRest(words), bar = isInReach(app.readerLogo)
            drag(150, from: CGPoint(x: w.midX, y: y), speed: 700, hold: 0.35)
            let after = atRest(words)
            say("PROBE from \(Int(y)), bar \(bar ? "there" : "away"): moved \(Int(after.minY - before.minY)), logo at \(app.readerLogo.frame)")
        }
    }
}
