import XCTest

/// Step 6 reviewer: "sharing a selected passage with a link to it" (the notes' reader bullet). Runs 2 to 6 reached the
/// selection menu but never its Share; this test only selects a passage and follows Share, the edit menu's arrow first
/// if Share is not shown.
final class S6RSelectionTests: S6RNav {
    func testShareSelectedPassage() {
        launchClean()
        closeIntro()
        _ = tab("Latest")
        guard openFromLatest("Artificial Minds and the Law") else { say("sel: law NOT FOUND"); return }
        waitReader("sel law")
        swipeUp(3); pause(1)
        let hgt = app.windows.firstMatch.frame.height
        guard let l = nodes(webView).first(where: { $0.type == "\(XCUIElement.ElementType.staticText.rawValue)" && $0.label.count > 60 && $0.frame.minY > hgt * 0.3 && $0.frame.maxY < hgt * 0.8 }) else { say("sel: no line of text"); return }
        say("sel: pressing on '\(l.label.prefix(40))' at \(l.frame)")
        // A double tap selects a word; a long press then shows the menu over the selection.
        let p = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: l.frame.minX + 40, dy: l.frame.minY + 10))
        p.doubleTap(); pause(1.2)
        shot("sel-after-double-tap")
        func menu() -> [Node] {
            nodes().filter { ($0.type == "\(XCUIElement.ElementType.menuItem.rawValue)" || $0.type == "\(XCUIElement.ElementType.button.rawValue)") && $0.frame.minY > 150 && $0.frame.maxY < hgt - 60 && !$0.label.isEmpty }
        }
        var items = menu()
        say("sel: menu after double tap \(items.map { "\($0.label)@\(Int($0.frame.minY))" })")
        if items.isEmpty { p.press(forDuration: 1.2); pause(1.2); items = menu(); say("sel: menu after press \(items.map { "\($0.label)@\(Int($0.frame.minY))" })"); shot("sel-after-press") }
        var share = items.first { $0.label.hasPrefix("Share") }
        var tries = 0
        while share == nil && tries < 3 {
            guard let arrow = items.first(where: { $0.label == "Forward" || $0.label.contains("more") || $0.label.contains("Show") }) ?? items.last else { break }
            say("sel: tapping '\(arrow.label)' for more items")
            tapPoint(CGPoint(x: arrow.frame.midX, y: arrow.frame.midY)); pause(1.2)
            items = menu(); say("sel: menu now \(items.map { "\($0.label)@\(Int($0.frame.minY))" })")
            share = items.first { $0.label.hasPrefix("Share") }
            tries += 1
        }
        shot("sel-menu")
        guard let s = share else { say("sel: no Share in the selection menu"); return }
        tapPoint(CGPoint(x: s.frame.midX, y: s.frame.midY)); pause(5)
        shot("sel-share-sheet")
        screenTexts("sel-share-sheet", limit: 30)
        // What the share sheet carries: its header shows the title and the address it will send.
        let head = nodes().filter { $0.label.contains("artificial-minds") || $0.label.contains("#") || $0.label.contains("Artificial Minds and the Law") }.map { $0.label }
        say("sel: share sheet header texts \(head.prefix(8))")
        dismissShare()
        readerBack("sel")
    }
}
