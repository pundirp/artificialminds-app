import XCTest

/// Scratch, never merge: every numbered section of three essays by a finger, and pictures of their Contents.
final class FiveTests: FingerCase {
    private func keep(_ what: String) {
        let a = XCTAttachment(image: XCUIScreen.main.screenshot().image, quality: .original)
        a.name = what
        a.lifetime = .keepAlways
        add(a)
        say("PICTURE \(what)")
    }

    private func walk(_ essay: Essay, _ ids: [String], from: Int = 0) {
        continueAfterFailure = true
        launch(page: essay.path)
        _ = openContents()
        sleep(1)
        keep("contents \(essay.id)")
        if !isPad { tap(inFront(buttons("Close")), "Close") }
        var bad: [String] = []
        for id in ids {
            let row = openContents().buttons["contents-" + id].firstMatch
            bring(row, id, in: app.scrollViews["contents-list"].firstMatch.frame.intersection(window))
            let title = row.label
            tap(row, id)
            if !isPad { goes(app.scrollViews["contents-list"].firstMatch, "Contents") }
            settledLook(pagePart)
            sleep(1)
            let at = pageItems().filter { $0.type == .staticText && title.hasPrefix($0.label) && $0.label.count > 8 && $0.frame.height > 4 }.map { Int($0.frame.minY) }
            let near = at.contains { CGFloat($0) >= readable.minY - 4 && CGFloat($0) < window.midY }
            _ = openContents()
            var mark: [String] = []
            _ = comes(within: 3) { mark = marked; return mark == [id] }
            say("SECTION \(essay.id) \(id): its title at \(at) under \(Int(readable.minY)), the mark on \(mark)")
            if !near || mark != [id] { bad.append(id) }
            if id == ids.last { keep("marked \(essay.id)") }
            if !isPad { tap(inFront(buttons("Close")), "Close"); goes(app.scrollViews["contents-list"].firstMatch, "Contents") }
        }
        say("SECTIONS \(essay.id): \(ids.count) tried, wrong: \(bad)")
        XCTFail("the pictures are kept, wrong: \(bad)")
    }

    func testStory() { walk(.likelyStory, ["mimic", "catch", "detector-limits", "planted", "checker", "designs", "who-watermarks", "watermark-limits", "history-looks", "history-limits"]) }
    func testAttention() { walk(.attention, ["job", "vectors", "stack", "layer", "attention", "feedforward", "bank", "output"]) }
    func testCamera() { walk(.camera, ["s1-1", "s1-2", "s2-1", "s2-2", "s3-1", "s3-2", "s3-3", "s4-1", "s4-2"]) }

    func testLargest() {
        launch(textSize: "AccessibilityXXXL")
        openEssay(.attention)
        let list = openContents()
        sleep(1)
        for k in 0..<4 { keep("largest \(k)"); drag(-0.8 * list.frame.height, in: list.frame.intersection(window), speed: 500, hold: 0.4); sleep(1) }
        XCTFail("the pictures are kept")
    }
}
