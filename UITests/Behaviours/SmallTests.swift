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

    func test1aLaw() { launch(); openEssay(.law); goToChapter("sec3"); let row = openContents().buttons["contents-sec3"].firstMatch; until("marked") { row.isSelected } }
    func test1bAddress() { address(1) }
    func test2aLaw() { launch(); openEssay(.law); goToChapter("sec3"); let row = openContents().buttons["contents-sec3"].firstMatch; until("marked") { row.isSelected } }
    func test2bAddress() { address(2) }
    func test3aLaw() { launch(); openEssay(.law); goToChapter("sec3"); let row = openContents().buttons["contents-sec3"].firstMatch; until("marked") { row.isSelected } }
    func test3bAddress() { address(3) }
    func test4aLaw() { launch(); openEssay(.law); goToChapter("sec3"); let row = openContents().buttons["contents-sec3"].firstMatch; until("marked") { row.isSelected } }
    func test4bAddress() { address(4) }
    func test5aLaw() { launch(); openEssay(.law); goToChapter("sec3"); let row = openContents().buttons["contents-sec3"].firstMatch; until("marked") { row.isSelected } }
    func test5bAddress() { address(5) }
    func test6aLaw() { launch(); openEssay(.law); goToChapter("sec3"); let row = openContents().buttons["contents-sec3"].firstMatch; until("marked") { row.isSelected } }
    func test6bAddress() { address(6) }

    private func address(_ n: Int) {
        launch(page: Essay.searchMe.path + "#ch2")
        let early = any("reader-trace").label
        _ = openContents()
        let ok = comes(within: 5) { marked == ["ch2"] }
        let late = any("reader-trace").exists ? any("reader-trace").label : "no trace"
        if !isPad { tap(inFront(buttons("Close")), "Close"); goes(app.scrollViews["contents-list"].firstMatch, "Contents") }
        let after = any("reader-trace").label
        say("ADDRESS \(n) \(ok ? "right" : "WRONG \(marked)") at \(Date().timeIntervalSince1970)")
        for (w, t) in ok && !after.contains("chapter set none") ? [] : [("early", early), ("late", late), ("after", after)] { for l in t.components(separatedBy: "\n") { say("T \(n) \(w) \(l.prefix(200))") } }
        let words = pageWordsInSight().prefix(3).map { $0.label.prefix(50) }
        say("ADDRESS \(n) the page shows \(words)")
    }
}
