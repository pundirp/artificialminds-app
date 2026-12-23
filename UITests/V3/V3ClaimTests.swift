import XCTest

/// Claims of the walk-2 and polish fixes, and the reading place, by my own finger.
@MainActor
final class V3ClaimTests: V3Base {
    /// The strip that offers the last article, and the place it comes back to.
    func test01PlaceAndContinue() {
        open(nil)
        for n in [5, 9] {
            openCard(n); any("open-card-line").tap()
            guard pageUp("article \(n)") else { continue }
            closeColumn()
            for _ in 0..<6 { scroll(0.5) }
            sleep(23)
            let was = num(page(), "y"), w = topWords(); shot("place-\(n)-1")
            edgeBack(from: 22); sleep(1); check(!logo.exists, "back on Home from article \(n)")
            homeLogo.tap(); sleep(2); shot("place-\(n)-2-home")
            let strip = any("continue-reading")
            check(strip.exists, "Continue Reading"); say("strip: \(strip.exists ? strip.label : "")")
            strip.tap()
            guard pageUp("article \(n) again") else { continue }
            closeColumn()
            let now = num(page(), "y"); shot("place-\(n)-3")
            check(abs(now - was) < 12, "article \(n) comes back: \(was) then \(now), \(String(describing: w)) then \(String(describing: topWords()))")
            logo.tap(); sleep(3)
        }
    }
    /// A look at a source for less than 20 seconds does not become the place.
    func test02NotInTheSources() {
        open(nil); openCard(4); any("open-card-line").tap()
        guard pageUp("article 4") else { return }
        if !list.exists { app.buttons["Contents"].firstMatch.tap(); sleep(1) }
        let r = app.buttons["contents-sources"].firstMatch, l = list.frame
        check(bring(r, x: l.midX, top: l.minY, foot: min(l.maxY, W.height - 20)), "Sources"); r.tap(); sleep(24); shot("sources-1")
        barBack(); logo.tap(); sleep(3); shot("sources-2-home")
        openCard(4); any("open-card-line").tap()
        if pageUp("article 4 again") { let y = num(page(), "y"); shot("sources-3"); check(y < 200, "it opens at its start: \(y)") }
    }
    /// The timeline's drawings, visited twice; the Canon's titles and its table.
    func test03TimelineAndCanon() {
        let pictures = "[].slice.call(document.querySelectorAll('img[src*=\"w10/\"],img[data-src*=\"w10/\"]')).map(function(i){return i.naturalWidth>0?1:0})"
        open("did-ai-write-this/a-likely-story.html#timeline", more: pictures)
        for k in 1...9 { shot("timeline-\(k)"); scroll(0.5) }
        say("timeline drawings loaded: \(String(describing: page()["more"]))")
        open("AI-future-canon/ai-future-canon.html#the-top-shelf"); shot("canon-1")
        for k in 2...4 { scroll(0.5); shot("canon-\(k)") }
        open("AI-future-canon/ai-future-canon.html#full-table"); shot("canon-table")
        // Back a second time: the closed table stays closed.
        logo.exists ? () : barBack()
    }
    /// Contents marks the chapter on the screen while the page moves.
    func test04ContentsFollows() {
        open("why-so-much-data/who-learns-faster-a-toddler-or-a-chatbot.html", section: "ch3", column: true)
        for step in 1...4 {
            for _ in 0..<5 { drag(W.width * 0.7, W.height * 0.8, W.width * 0.7, W.height * 0.25) }
            if !isPad { barBack(); app.buttons["Contents"].firstMatch.tap(); sleep(1) }
            let marked = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'contents-'")).allElementsBoundByIndex.filter(\.isSelected).map(\.label)
            shot("follow-\(step)"); say("marked \(marked)")
            check(marked.count == 1, "one row is marked: \(marked)")
            if !isPad { app.buttons["Close"].firstMatch.tap(); sleep(1) }
        }
    }
    /// Captions of twelve pictures, the first look at each.
    func test05Captions() {
        app = XCUIApplication(); app.launchArguments = Self.quiet; app.launch(); _ = tab("Gallery").waitForExistence(timeout: 60); sleep(2)
        tab("Gallery").tap(); sleep(2); shot("gallery")
        app.buttons["gallery-today"].firstMatch.tap(); check(any("viewer-close").waitForExistence(timeout: 20), "a picture"); sleep(2)
        for k in 1...12 {
            let about = any("viewer-about")
            if about.exists {
                about.tap(); sleep(1); shot("caption-\(k)")
                let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Picture '")).firstMatch
                let note = any("viewer-note")
                say("caption \(k): \(any("viewer-title").label): note \(note.exists ? note.frame : .zero), row \(row.exists ? row.frame.minY : -1)")
                about.tap(); sleep(1)
            }
            let next = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Picture '")).allElementsBoundByIndex.max { $0.frame.minX < $1.frame.minX }
            next?.tap(); sleep(1)
        }
        any("viewer-close").tap(); sleep(1); shot("gallery-after")
    }
    /// The app over an older one: before on main cb65cb7 (testUpgradeBefore, built from it), then this build over it.
    private var kept: [String] { ["-uiTesting", "-uiTestingOffline", "-latestLastVisit", "", "-introDismissed", "YES"] }
    func testUpgradeBefore() {
        app = XCUIApplication(); app.launchArguments = kept + ["-uiTestingForgetPlace"]; app.launch(); _ = tab("Home").waitForExistence(timeout: 60); sleep(2)
        for n in [10, 5, 4] {
            openCard(n); any("open-card-line").tap(); guard pageUp("old \(n)") else { continue }
            closeColumn()
            for _ in 0..<8 { scroll(0.5) }
            sleep(24); say("old \(n): \(String(describing: topWords()))"); shot("upgrade-old-\(n)")
            logo.exists && logo.isHittable ? () : barBack()
            logo.tap(); sleep(3)
        }
        shot("upgrade-old-home")
    }
    func testUpgradeAfter() {
        app = XCUIApplication(); app.launchArguments = kept; app.launch(); _ = tab("Home").waitForExistence(timeout: 60); sleep(3)
        shot("upgrade-new-home"); let strip = any("continue-reading")
        check(strip.exists, "Continue Reading after the update: \(strip.exists ? strip.label : "none")")
        for n in [4, 5, 10] {
            openCard(n); any("open-card-line").tap(); guard pageUp("new \(n)") else { continue }
            closeColumn(); say("new \(n): \(String(describing: topWords()))"); shot("upgrade-new-\(n)")
            barBack(); logo.tap(); sleep(3)
        }
    }
}
