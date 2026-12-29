import XCTest

/// Scratch, never merge: the same questions to the code of build 64 and to the branch.
final class TryM12OldTests: FingerCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = true
    }

    /// What the screen tells of the page behind the open Menu, over an essay whose Contents stand beside it on an iPad.
    func testBehindTheMenu() {
        launch()
        openFromItsCard(.searchMe)
        sleep(1)
        tell("before the Menu")
        openMenu()
        sleep(1)
        tell("with the Menu open")
        tap(app.buttons["menu-map"].firstMatch, "Full site map")
        sleep(1)
        tell("with its site map")
        tap(inFront(buttons("Close")), "Close in the Menu")
        sleep(1)
        openSettings()
        tell("with Settings open")
    }

    private func tell(_ when: String) {
        let all = app.buttons.matching(NSPredicate(format: "label == 'The Mirror Search'")).allElementsBoundByIndex
        var rows: [String] = []
        for e in all { rows.append("\(e.identifier) \(Int(e.frame.minX)),\(Int(e.frame.minY)) hit \(e.isHittable)") }
        let shown = everything()
        let behind = shown.filter { $0.id.hasPrefix("contents-") }.count, page = shown.filter { $0.inPage && $0.type == .staticText }.count
        say("BEHIND \(when): \(rows); rows of Contents \(behind), words of the page \(page)")
    }

    /// Top of page in the Gallery, asked for while the list still glides.
    func testTopGliding() {
        launch()
        goTo("Gallery")
        settledLook(readable)
        ToolWaits.off()
        let line = app.descendants(matching: .any).matching(NSPredicate(format: "label == 'About Still Point' AND identifier != 'menu-still-point'")).firstMatch
        for k in 1...5 {
            for _ in 0..<3 { flick() }
            openMenu()
            tap(app.buttons["menu-top"].firstMatch, "Top of page")
            sleep(3)
            let y = line.exists ? Int(line.frame.minY) : -99999
            say("GLIDE menu-top, time \(k): its line at \(y), \(y > 0 ? "right" : "WRONG")")
            sleep(2)
        }
    }
}
