import XCTest

/// Scratch, never merge.
final class ProbeTests: FingerCase {
    func testThrow() {
        launch()
        let strip = app.buttons["continue-reading"].firstMatch
        openEssay(.toddler)
        read(for: 22)
        goToChapter("sources")
        until("the sources stand open") { pageHas("Milestones by 2 years") }
        flick(down: false)
        flick(down: false)
        flick(down: false)
        sleep(1)
        let up = pageWordsInSight().map { $0.label }.prefix(4)
        say("THROW up in the essay: \(up)")
        for _ in 0..<7 { flick() }
        sleep(1)
        say("THROW after the throw: \(pageWordsInSight().map { $0.label }.prefix(4))")
        sleep(3)
        leaveTheReader()
        goTo("Home")
        sleep(1)
        say("THROW Home offers \(strip.label)")
        XCTAssertFalse(strip.label.contains(Essay.toddler.title), "the essay was read to its end")
    }
}
