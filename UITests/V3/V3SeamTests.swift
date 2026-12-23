import XCTest

/// What happens where two of the six changes meet.
@MainActor
final class V3SeamTests: V3Base {
    private let law = "artificial-minds-and-the-law/artificial-minds-and-the-law.html"
    private let story = "did-ai-write-this/a-likely-story.html"

    private func away() { drag(W.midX, W.height * 0.8, W.midX, W.height * 0.3, hold: 0.3) }

    /// The bar against each thing that opens over the page.
    func test01BarUnderWhatOpens() {
        open(law)
        check(barShown, "the bar at the top")
        away(); away(); check(!barShown, "a scroll down hides it"); shot("bar-1-hidden")
        barBack(); check(barShown, "a small scroll up shows it"); shot("bar-2-back")
        // The menu: scroll its list, close it.
        let y0 = num(page(), "y")
        openMenu()
        let f = app.textFields.firstMatch.frame
        drag(f.midX, f.maxY + 330, f.midX, f.maxY + 60); shot("bar-3-menu")
        check(app.buttons["menu-settings"].firstMatch.isHittable, "the menu's Settings stands while its list scrolls")
        app.buttons["Close"].firstMatch.tap(); sleep(2)
        check(barShown, "the bar after the menu"); check(abs(num(page(), "y") - y0) < 8, "the page kept its place under the menu: \(y0), \(num(page(), "y"))")
        // Contents.
        app.buttons["Contents"].firstMatch.tap(); check(list.waitForExistence(timeout: 8), "Contents"); sleep(1)
        let l = list.frame
        drag(l.midX, l.minY + l.height * 0.7, l.midX, l.minY + l.height * 0.3); shot("bar-4-contents")
        if isPad { drag(W.width * 0.7, W.height * 0.8, W.width * 0.7, W.height * 0.4); check(barShown, "iPad: the bar stays beside the open column"); app.buttons["Contents"].firstMatch.tap() }
        else { check(app.buttons["Close"].firstMatch.exists, "Contents has Close"); app.buttons["Close"].firstMatch.tap() }
        sleep(2); check(barShown, "the bar after Contents")
        // Search from the menu, over the article, then back.
        openMenu()
        app.textFields.firstMatch.tap(); app.typeText("octopus\n"); sleep(3); shot("bar-5-search-over-article")
        let done = app.buttons["Done"].firstMatch
        check(done.exists && done.isHittable, "the search over the article has Done")
        done.tap(); sleep(2); check(barShown && !app.textFields["search-field"].exists, "the bar after the search"); shot("bar-6-after-search")
        // The share menu: a drag outside it.
        app.buttons["Share"].firstMatch.tap()
        check(app.buttons["More options"].firstMatch.waitForExistence(timeout: 6), "the share menu"); sleep(1); shot("bar-7-share")
        drag(W.width * 0.12, W.height * 0.85, W.width * 0.12, W.height * 0.35, hold: 0.2); sleep(1)
        shot("bar-8-share-after-drag")
        say("a drag under the share menu: menu \(app.buttons["More options"].firstMatch.exists), bar \(barShown)")
        if app.buttons["More options"].firstMatch.exists { pt(W.width * 0.05, W.height * 0.9).tap(); sleep(1) }
        check(!app.buttons["More options"].firstMatch.exists, "the share menu is gone")
        away(); check(!barShown, "the bar hides again after the share menu"); shot("bar-9-hidden-after-share")
        // Share pressed while the page still moves.
        barBack(); app.webViews.firstMatch.swipeDown(velocity: 2500)
        app.buttons["Share"].firstMatch.tap(); sleep(1); shot("bar-10-share-while-moving")
        check(app.buttons["More options"].firstMatch.exists, "Share works on a page that was moving")
        pt(W.width * 0.05, W.height * 0.9).tap(); sleep(1)
    }

    /// Back to top from the menu, in two articles, on their sides too.
    func test02BackToTop() {
        for (k, path) in [law, story].enumerated() {
            open(path, column: k == 1)
            let start = num(page(), "y")
            for _ in 0..<4 { app.webViews.firstMatch.swipeUp(velocity: .fast) }
            sleep(1); let deep = num(page(), "y")
            openMenu(); shot("top-\(k)-menu")
            let row = app.buttons["menu-top"].firstMatch
            check(row.isHittable, "Back to top is on the menu's first screen")
            row.tap(); sleep(3)
            let now = num(page(), "y")
            shot("top-\(k)-after")
            check(deep > 1500 && now <= max(0, start), "Back to top: \(start), \(deep), \(now)"); check(barShown, "with the bar")
        }
        XCUIDevice.shared.orientation = .landscapeLeft; sleep(3)
        for _ in 0..<3 { app.webViews.firstMatch.swipeUp(velocity: .fast) }
        sleep(1); shot("top-side-deep"); openMenu(); shot("top-side-menu")
        let row = app.buttons["menu-top"].firstMatch
        if row.isHittable { row.tap() } else { check(false, "Back to top on its side") }
        sleep(3); check(num(page(), "y") <= 0, "Back to top on its side: \(num(page(), "y"))"); shot("top-side-after")
        XCUIDevice.shared.orientation = .portrait; sleep(2)
        // The clock.
        for _ in 0..<3 { app.webViews.firstMatch.swipeUp(velocity: .fast) }
        sleep(1); pt(isPad ? 40 : W.midX, 8).tap(); sleep(3)
        check(num(page(), "y") <= 0, "the clock's tap: \(num(page(), "y"))")
    }

    /// Continue: a menu row opens another article; Back to top then belongs to that one.
    func test03BackToTopSecondArticle() {
        open(law)
        app.webViews.firstMatch.swipeUp(velocity: .fast)
        openMenu(); let t = app.buttons["tile-3"].firstMatch, f = app.textFields.firstMatch.frame
        check(bring(t, x: f.midX, top: f.maxY, foot: isPad ? f.maxY + 480 : W.height - 10), "article 4's row"); t.tap(); sleep(6); closeColumn()
        for _ in 0..<3 { app.webViews.firstMatch.swipeUp(velocity: .fast) }
        openMenu(); app.buttons["menu-top"].firstMatch.tap(); sleep(3)
        shot("second-top"); check(num(page(), "y") <= 0, "the second article is at its top: \(num(page(), "y"))")
        edgeBack(from: 22); check(logo.exists, "the swipe shows the first article again"); sleep(1); shot("second-back")
        for _ in 0..<2 { app.webViews.firstMatch.swipeUp(velocity: .fast) }
        openMenu(); app.buttons["menu-top"].firstMatch.tap(); sleep(3)
        shot("first-top-again"); check(topWords() != nil, "words: \(String(describing: topWords()))")
        let title = app.webViews.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] 'and the Law' OR label CONTAINS[c] 'Can an AI'")).firstMatch
        check(title.exists && title.frame.minY > 40 && title.frame.minY < W.height, "Back to top in the first article, after the way back")
    }

    /// The strip with the bar away, at several heights, one of them in the bar's own room.
    func test04StripAndHiddenBar() {
        for (x, share) in [(5, 0.5), (22, 0.5), (28, 0.85), (22, 0.0)] as [(CGFloat, CGFloat)] {
            open(law); away(); away()
            check(!barShown, "the bar is away")
            let y = share == 0 ? (isPad ? 50 : 40) : W.height * share
            pt(x, y).press(forDuration: 0.05, thenDragTo: pt(W.width * 0.7, y)); sleep(2)
            check(!logo.exists && any("band-1").exists, "hidden bar, a swipe from \(Int(x)) at height \(Int(y)) goes back"); shot("strip-\(Int(x))-\(Int(y))")
        }
        open(law); away(); away()
        pt(44, W.height * 0.5).press(forDuration: 0.05, thenDragTo: pt(W.width * 0.8, W.height * 0.5)); sleep(1)
        check(app.webViews.firstMatch.exists, "a swipe from 44 leaves the article")
    }

    /// Things that scroll sideways: every wide box of three articles; a drag from the margin on a moved box moves the box.
    func test05StripAndSidewaysScrolls() {
        let boxes = """
        [].filter.call(document.querySelectorAll('*'),function(e){ var c=getComputedStyle(e).overflowX; return (c==='auto'||c==='scroll')&&e.scrollWidth>e.clientWidth+20&&e.getBoundingClientRect().height>20; }).slice(0,8).map(function(e){ var b=e.getBoundingClientRect(); return [Math.round(b.top),Math.round(b.height),Math.round(e.scrollLeft),Math.round(b.left),e.scrollWidth-e.clientWidth]; })
        """
        for (path, name) in [("AI-future-canon/ai-future-canon.html#full-table", "canon"), ("A-Salon-of-Witnesses/how-attention-works-in-a-transformer.html#stack", "attention"),
                             ("lora-fine-tuning/same-camera-new-lens.html#apx-a", "lora"), ("did-ai-write-this/a-likely-story.html#visits", "story")] {
            open(path, more: boxes)
            func all() -> [[Int]] { (page()["more"] as? [[NSNumber]] ?? []).map { $0.map(\.intValue) } }
            var found = all(); say("\(name): wide boxes \(found)")
            guard !found.isEmpty else { continue }
            // To the nearest box.
            guard let k = found.indices.min(by: { abs(found[$0][0]) < abs(found[$1][0]) }) else { continue }
            for _ in 0..<24 {
                let gap = CGFloat(found[k][0]) - W.height * 0.35
                if abs(gap) < 60 { break }
                let by = max(-W.height * 0.5, min(W.height * 0.5, gap)), from = gap > 0 ? W.height * 0.85 : W.height * 0.3
                drag(W.midX, from, W.midX, from - by, hold: 0.25); found = all(); if found.count <= k { break }
            }
            guard found.count > k else { check(false, "\(name): the box went away"); continue }
            let y = min(W.height - 60, CGFloat(found[k][0]) + min(CGFloat(found[k][1]) / 2, 90))
            shot("side-\(name)-1")
            drag(W.width * 0.8, y, W.width * 0.25, y); let moved = all()
            check(moved.count > k && moved[k][2] > 30, "\(name): the box scrolls: \(moved.count > k ? moved[k] : [])"); shot("side-\(name)-2")
            let was = moved.count > k ? moved[k][2] : 0
            drag(24, y, 150, y); let back = all()
            check(logo.exists || app.webViews.count > 0, "\(name): the article stays")
            say("\(name): moved to \(was), after a drag from 24 \(back.count > k ? back[k][2] : -1)")
            check(back.count > k && back[k][2] < was, "\(name): the drag from 24 moved the box back")
            // From its far side a finger well inside never leaves the article.
            drag(W.width * 0.3, y, W.width * 0.95, y); drag(W.width * 0.3, y, W.width * 0.95, y); drag(60, y, W.width * 0.95, y)
            check(app.webViews.count > 0, "\(name): drags from 60 points and more stay in the article"); shot("side-\(name)-3")
        }
    }

    /// The strip while something stands over the page.
    func test06StripUnderSheets() {
        open(law)
        app.buttons["Contents"].firstMatch.tap(); sleep(2)
        pt(8, W.height * 0.6).press(forDuration: 0.05, thenDragTo: pt(W.width * 0.7, W.height * 0.6)); sleep(2)
        shot("sheet-contents-swipe"); say("a swipe over Contents: Contents \(list.exists), article \(app.webViews.count > 0)")
        if !isPad { check(app.webViews.count > 0, "the article is still there under Contents"); if list.exists { app.buttons["Close"].firstMatch.tap(); sleep(1) } }
        if app.webViews.count == 0 { open(law) }
        closeColumn()
        app.buttons["Share"].firstMatch.tap(); sleep(1)
        pt(8, W.height * 0.7).press(forDuration: 0.05, thenDragTo: pt(W.width * 0.6, W.height * 0.7)); sleep(2)
        shot("sheet-share-swipe"); say("a swipe with the share menu open: menu \(app.buttons["More options"].firstMatch.exists), article \(app.webViews.count > 0)")
    }

    /// Back to top where the open article stands low in the menu's list: is the row on the screen when the menu opens?
    func test07BackToTopLowInTheList() {
        for (n, path) in [(8, "A-Salon-of-Witnesses/how-attention-works-in-a-transformer.html"), (10, "feeding-an-ai-agent-the-facts/your-order-is-on-the-truck.html"), (12, "lora-fine-tuning/same-camera-new-lens.html")] {
            open(path)
            for _ in 0..<3 { app.webViews.firstMatch.swipeUp(velocity: .fast) }
            openMenu(); shot("low-\(n)")
            let row = app.buttons["menu-top"].firstMatch, f = app.textFields.firstMatch.frame
            check(row.exists && row.frame.minY >= f.maxY - 4, "article \(n): Back to top is in view as the menu opens: \(row.exists ? row.frame : .zero), field \(f)")
        }
    }

    /// A finger that moves sideways over Contents, the menu and Search opens nothing.
    func test08SidewaysDragsOpenNothing() {
        open(law); let y0 = num(page(), "y")
        if !list.exists { app.buttons["Contents"].firstMatch.tap(); sleep(2) }
        let r = app.buttons["contents-sec5"].firstMatch.frame
        for (a, b) in [(8.0, 0.7), (60.0, 0.75)] {
            guard list.exists else { break }
            pt(r.minX + CGFloat(a) - 8, r.midY).press(forDuration: 0.05, thenDragTo: pt(r.minX + r.width * CGFloat(b), r.midY)); sleep(2)
            shot("sideways-contents-\(Int(a))"); let y = num(page(), "y")
            check(list.exists && abs(y - y0) < 10, "a sideways drag from \(Int(a)) over Contents opens nothing: Contents \(list.exists), page \(y0) then \(y)")
        }
        if !isPad, list.exists { app.buttons["Close"].firstMatch.tap(); sleep(1) }
        openMenu(); let t = app.buttons["tile-3"].firstMatch.frame
        pt(t.minX + 10, t.midY).press(forDuration: 0.05, thenDragTo: pt(t.minX + t.width * 0.7, t.midY)); sleep(2)
        check(app.buttons["menu-settings"].firstMatch.exists, "a sideways drag over the menu opens nothing"); shot("sideways-menu")
    }

    /// The menu's Full site map beside Search's.
    func test09SiteMapInTheMenu() {
        open(nil); openMenu()
        let f = app.textFields.firstMatch.frame, map = app.buttons["menu-map"].firstMatch
        check(bring(map, x: f.midX, top: f.maxY, foot: isPad ? f.maxY + 460 : W.height - 10), "the row"); map.tap(); sleep(2); shot("map-in-menu")
        app.buttons["Close"].firstMatch.tap(); sleep(2); app.buttons["Search"].firstMatch.tap(); sleep(3); shot("map-in-search")
    }
}
