import XCTest
import UIKit

/// The picture viewer, by finger and by measure.
@MainActor
final class V2ViewerTests: V2Base {
    private var arrows: [XCUIElement] {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Picture '")).allElementsBoundByIndex.sorted { $0.frame.midX < $1.frame.midX }
    }
    private var count: XCUIElement { app.descendants(matching: .any).matching(NSPredicate(format: "label MATCHES[c] %@", "^[0-9]+,? +of [0-9]+$")).firstMatch }
    private func pic(_ id: String) -> XCUIElement { any("viewer-picture-" + id) }

    private func open(_ id: String, _ size: String? = nil) {
        app.launchArguments = ["-uiTesting", "-uiTestingOffline", "-uiTestingForgetPlace", "-latestLastVisit", "", "-introDismissed", "YES"]
            + (size.map { ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategory" + $0] } ?? [])
        app.open(URL(string: "https://artificial-minds.org/stillpoint/collection.html#" + id)!)
        check(any("viewer-close").waitForExistence(timeout: 40), "viewer up at \(id)")
        sleep(3)
    }

    private func measure(_ tag: String, _ id: String, sideways: Bool = false) {
        let w = W, a = arrows, c = count.frame, t = any("viewer-title").frame, p = pic(id).frame, n = any("viewer-note")
        say("\(tag): window \(w.size) picture \(p) title \(t) note \(n.exists ? n.frame : .zero) arrows \(a.map(\.frame)) count \(c) '\(count.label)'")
        check(a.count == 2 && a.allSatisfy { $0.isHittable && abs($0.frame.midY - c.midY) < 6 }, "\(tag): arrows and count in one row")
        check(a.allSatisfy { $0.frame.maxY > w.height - 60 && $0.frame.maxY <= w.height + 0.5 }, "\(tag): that row is at the bottom")
        check(!a.contains { $0.frame.intersects(t) }, "\(tag): the row does not cover the title")
        if !sideways { check(t.minY >= p.maxY - 1, "\(tag): the title is under the picture") }
        if n.exists {
            check(n.frame.minY >= t.maxY - 1, "\(tag): the caption is under the title")
            let column = min(w.width - 24, 640)
            if !sideways { check(n.frame.width > column * 0.8, "\(tag): the caption has the full width, \(Int(n.frame.width)) of \(Int(column))") }
        }
        let inner = app.scrollViews.allElementsBoundByIndex.filter { $0.frame.contains(CGPoint(x: n.exists ? n.frame.midX : t.midX, y: n.exists ? n.frame.midY : t.midY)) }.map(\.frame)
        say("\(tag): scroll views over the caption \(inner), scroll bars \(app.scrollBars.allElementsBoundByIndex.filter { $0.isHittable }.map(\.frame))")
    }

    /// Reads the caption to its end with a finger and says if its last line can be brought over the row.
    private func toTheEnd(_ tag: String) {
        let n = any("viewer-note"), h = n.frame.height
        var k = 0
        while n.frame.maxY > (arrows.first?.frame.minY ?? W.height) - 2, k < 25 {
            drag(n.frame.midX, W.height * 0.68, n.frame.midX, W.height * 0.35); k += 1
        }
        check(n.frame.maxY <= (arrows.first?.frame.minY ?? 0) + 1, "\(tag): the caption's end is over the row after \(k) drags")
        check(abs(n.frame.height - h) < 1, "\(tag): the caption is whole, \(Int(n.frame.height)) pt high, \(n.label.count) letters")
        shot(tag + "-end")
    }

    /// The longest caption, and a wide picture with a two-line title.
    func test01Layout() {
        open("warm-room")
        shot("viewer-closed-note")
        measure("closed", "warm-room")
        buttons("viewer")
        any("viewer-about").tap(); sleep(1)
        shot("viewer-note")
        measure("caption open", "warm-room")
        toTheEnd("caption")
        open("the-stones-go-under-at-a-hands-depth")
        any("viewer-about").tap(); sleep(1)
        shot("viewer-long-title")
        measure("long title", "the-stones-go-under-at-a-hands-depth")
        open("a-few-carry-the-load")
        any("viewer-about").tap(); sleep(1)
        shot("viewer-wide-picture")
        measure("wide picture", "a-few-carry-the-load")
    }

    func test02LargestText() {
        for id in ["warm-room", "what-the-mirror-sees-when-you-leave"] {
            open(id, "AccessibilityXXXL")
            shot("ax5-viewer-\(id)")
            let i = any("viewer-about")
            if !i.isHittable { drag(W.midX, W.height * 0.68, W.midX, W.height * 0.35); say("the i needs a scroll at the largest text") }
            i.tap(); sleep(2)
            shot("ax5-note-\(id)")
            say("largest text: note \(any("viewer-note").frame) row \(arrows.map(\.frame)) count '\(count.label)' \(count.frame)")
            check(arrows.count == 2 && arrows.allSatisfy(\.isHittable), "largest text: arrows can be tapped")
            toTheEnd("ax5-\(id)")
        }
    }

    func test03Sideways() {
        open("warm-room")
        for (o, n) in [(UIDeviceOrientation.landscapeLeft, "left"), (.landscapeRight, "right")] {
            XCUIDevice.shared.orientation = o; sleep(3)
            shot("viewer-landscape-\(n)")
            measure("landscape \(n)", "warm-room", sideways: !isPad)
            if !any("viewer-note").exists { any("viewer-about").tap(); sleep(1) }
            shot("viewer-landscape-note-\(n)")
            toTheEnd("landscape-\(n)")
        }
        let before = count.label
        arrows.last?.tap(); sleep(2)
        check(count.label != before, "landscape: the arrow goes on, \(before) then \(count.label)")
        XCUIDevice.shared.orientation = .portrait; sleep(3)
        shot("viewer-turned-back")
    }

    func test04Hands() {
        open("warm-room")
        let p = pic("warm-room"), first = count.label, whole = p.frame
        p.pinch(withScale: isPad ? 6 : 2.5, velocity: 2); sleep(1)   // the iPad's recogniser wants a larger spread (ShellRetestTests)
        shot("viewer-zoomed")
        check(p.frame.width > whole.width * 1.3, "pinch enlarges: \(Int(whole.width)) to \(Int(p.frame.width))")
        check(arrows.allSatisfy(\.isHittable), "zoomed: the arrows can still be tapped")
        // While enlarged a drag moves the picture and does not change it.
        drag(W.midX + 60, whole.midY, W.midX - 60, whole.midY)
        check(count.label == first, "zoomed: a drag stays on this picture")
        for _ in 0..<3 where p.frame.width > whole.width * 1.02 { p.pinch(withScale: 0.3, velocity: -2); sleep(1) }
        check(abs(p.frame.width - whole.width) < 3, "pinch back gives the whole picture: \(Int(p.frame.width))")
        if p.frame.width > whole.width + 3 { p.doubleTap(); sleep(1); say("a double tap brought it back: \(Int(p.frame.width))") }
        p.doubleTap(); sleep(1)
        let big = p.frame.width; p.doubleTap(); sleep(1)
        check(big > whole.width * 1.3 && abs(p.frame.width - whole.width) < 3, "double tap in and out: \(Int(big)) and \(Int(p.frame.width))")
        // Swipes and arrows.
        drag(W.width * 0.85, whole.midY, W.width * 0.12, whole.midY, hold: 0); sleep(2)
        let second = count.label
        check(second != first, "a swipe goes on: \(first) then \(second)")
        shot("viewer-after-swipe")
        drag(W.width * 0.15, whole.midY, W.width * 0.88, whole.midY, hold: 0); sleep(2)
        check(count.label == first, "a swipe goes back: \(count.label)")
        arrows.last?.tap(); sleep(2); check(count.label == second, "the arrow goes on: \(count.label)")
        arrows.first?.tap(); sleep(2); check(count.label == first, "the arrow goes back: \(count.label)")
        // An open caption closes with the next picture and the page stands at its top.
        any("viewer-about").tap(); sleep(1); arrows.last?.tap(); sleep(2)
        check(!any("viewer-note").exists, "the next picture starts with its caption closed")
        // Ten quick taps on the arrow.
        for _ in 0..<10 { arrows.last?.tap() }
        sleep(3); shot("viewer-after-ten"); say("after ten quick taps: \(count.label), title \(any("viewer-title").label)")
        drag(W.midX, whole.midY - 60, W.midX, whole.midY + 260, hold: 0); sleep(2)
        check(!any("viewer-close").exists, "a pull down closes the viewer")
        // The first and the last picture.
        open("eight-hundred-years-on-one-stone"); shot("viewer-first"); say("first: arrows \(arrows.map(\.label)) \(count.label)")
        open("the-egret-listening"); shot("viewer-last"); say("last: arrows \(arrows.map(\.label)) \(count.label)")
        app.buttons["Close"].firstMatch.tap(); sleep(2)
        check(!any("viewer-close").exists, "the cross closes the viewer"); shot("gallery-after-viewer")
    }
}
