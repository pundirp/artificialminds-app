import XCTest
import UIKit

/// The eight faults of the independent test of build 24 (23 December 2026), each as a finger meets it: Back to top out of
/// sight, rows that opened under a finger that scrolled or slid, the Menu's site map, Home's low cards, an experiment's
/// Share, the edge swipe with the share menu up, the covers, and the Menu at the largest text. Every launch is offline.
/// Lines that begin "SF|" carry the numbers.
@MainActor
final class SeamFixTests: XCTestCase {
    private var app: XCUIApplication!
    private var isPad: Bool { UIDevice.current.userInterfaceIdiom == .pad }
    private var W: CGRect { app.windows.firstMatch.frame }
    private let law = "artificial-minds-and-the-law/artificial-minds-and-the-law.html"
    private let attention = "A-Salon-of-Witnesses/how-attention-works-in-a-transformer.html"
    private let truck = "feeding-an-ai-agent-the-facts/your-order-is-on-the-truck.html"
    private let lens = "lora-fine-tuning/same-camera-new-lens.html"
    private let mirror = "can-artificial-minds-feel/c01-mirror-search.html"

    override func setUp() async throws {
        continueAfterFailure = true
        XCUIDevice.shared.orientation = .portrait
    }

    // MARK: Helpers

    private func say(_ s: String) { print("SF|\(isPad ? "ipad" : "phone")|\(s)") }
    private func shot(_ label: String, _ picture: XCUIScreenshot? = nil) {
        let a = XCTAttachment(screenshot: picture ?? XCUIScreen.main.screenshot())
        a.name = "h7-\(isPad ? "ipad" : "phone")-\(label)"
        a.lifetime = .keepAlways
        add(a)
    }
    private func any(_ id: String) -> XCUIElement { app.descendants(matching: .any).matching(identifier: id).firstMatch }
    private func pt(_ x: CGFloat, _ y: CGFloat) -> XCUICoordinate { app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: x, dy: y)) }
    private func drag(_ x0: CGFloat, _ y0: CGFloat, _ x1: CGFloat, _ y1: CGFloat, rest: Double = 0.05, hold: Double = 0.15) {
        pt(x0, y0).press(forDuration: rest, thenDragTo: pt(x1, y1), withVelocity: .default, thenHoldForDuration: hold)
        usleep(600_000)
    }

    private static let probe = """
    (function(){ var h=[].slice.call(document.querySelectorAll('h1')).filter(function(e){return e.getBoundingClientRect().height>0})[0], b=h?h.getBoundingClientRect():{bottom:0,top:0};
      return JSON.stringify({ y:Math.round(scrollY), foot:Math.round(b.bottom), top:Math.round(b.top) }); })()
    """

    private func open(_ path: String?, _ extra: [String] = []) {
        app = XCUIApplication()
        app.launchEnvironment["AM_PROBE"] = Self.probe
        app.launchArguments = ["-uiTesting", "-uiTestingOffline", "-uiTestingFreshFolder", "-uiTestingForgetPlace", "-latestLastVisit", "",
                               "-introDismissed", "YES"] + extra + (path.map { ["-uiTestingLateAddress", "https://artificial-minds.org/" + $0] } ?? [])
        app.launch()
        guard path != nil else { XCTAssertTrue(any("band-1").waitForExistence(timeout: 60), "Home is up"); sleep(2); return }
        let up = app.staticTexts.matching(NSPredicate(format: "identifier ENDSWITH '-trace' AND label CONTAINS 'cover lifted'")).firstMatch
        XCTAssertTrue(up.waitForExistence(timeout: 60), "\(path!) is up")
        sleep(2)
    }

    /// The page's numbers once they rest.
    private func page() -> [String: Int] {
        var last = "", same = 0
        for _ in 0..<16 {
            usleep(500_000)
            let t = app.staticTexts.matching(NSPredicate(format: "identifier ENDSWITH '-trace-tail'")).firstMatch
            let line = (t.exists ? t.label : "").components(separatedBy: "\n").last { $0.contains("PROBE {") } ?? ""
            same = !line.isEmpty && line == last ? same + 1 : 0
            last = line
            if same == 1 { break }
        }
        guard let at = last.range(of: "PROBE "),
              let d = try? JSONSerialization.jsonObject(with: Data(last[at.upperBound...].utf8)) as? [String: Any] else { return [:] }
        return d.compactMapValues { ($0 as? NSNumber)?.intValue }
    }
    private func y() -> Int { page()["y"] ?? -9999 }

    /// The Menu's search field, which never scrolls: the Menu is up.
    private var field: XCUIElement { app.textFields.firstMatch }
    private func menu() {
        if app.webViews.count > 0 { app.readerBarBack() }
        app.buttons["Menu"].firstMatch.tap()
        XCTAssertTrue(field.waitForExistence(timeout: 10), "the Menu is up")
        sleep(1)
    }
    /// The part of the screen the Menu's list has.
    private var menuList: CGRect {
        let f = app.textFields.firstMatch.frame
        let top = f.maxY, foot = isPad ? W.maxY - (f.minY - 12) : W.maxY
        return CGRect(x: f.minX - 56, y: top, width: f.maxX + 78 - f.minX + 56, height: foot - top)      // the field's words stand 56 in, and end before Close
    }
    private var contents: XCUIElement { app.scrollViews["contents-list"].firstMatch }
    private func openContents() {
        if contents.exists { return }
        app.readerBarBack()
        app.buttons["Contents"].firstMatch.tap()
        XCTAssertTrue(contents.waitForExistence(timeout: 8))
        sleep(1)
    }

    private struct Ink {
        var d: [UInt8], w: Int, h: Int, k: CGFloat
        @MainActor init(_ s: XCUIScreenshot, width: CGFloat) {
            let c = s.image.cgImage!
            w = c.width; h = c.height; k = CGFloat(c.width) / width
            d = [UInt8](repeating: 0, count: w * h)
            CGContext(data: &d, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w, space: CGColorSpaceCreateDeviceGray(),
                      bitmapInfo: CGImageAlphaInfo.none.rawValue)!.draw(c, in: CGRect(x: 0, y: 0, width: w, height: h))
        }
        /// The first column with ink in the box, in points.
        func left(_ box: CGRect) -> CGFloat? {
            for x in Int(box.minX * k)..<min(w, Int(box.maxX * k)) {
                for y in Int(box.minY * k)..<min(h, Int(box.maxY * k)) where d[y * w + x] < 120 { return CGFloat(x) / k }
            }
            return nil
        }
        /// The mean darkness of a box, 0 to 1.
        func dark(_ box: CGRect) -> Double {
            var sum = 0, n = 0
            for y in max(0, Int(box.minY * k))..<min(h, Int(box.maxY * k)) {
                for x in max(0, Int(box.minX * k))..<min(w, Int(box.maxX * k)) { sum += 255 - Int(d[y * w + x]); n += 1 }
            }
            return n == 0 ? 0 : Double(sum) / Double(n) / 255
        }
    }
    private var ink: Ink { Ink(XCUIScreen.main.screenshot(), width: W.width) }

    // MARK: 1. Top of page, which was Back to top until the evening of 23 December 2026

    /// The Menu opens at its top, with Top of page right under the search field. After the list has scrolled it still works.
    func test1BackToTopIsInView() {
        for (n, path) in [(8, attention), (10, truck), (12, lens)] {
            open(path)
            for _ in 0..<3 { drag(W.width * 0.7, W.height * 0.8, W.width * 0.7, W.height * 0.2, hold: 0) }
            let deep = y()
            menu()
            let row = app.buttons["menu-top"].firstMatch, field = app.textFields.firstMatch.frame
            shot("1-menu-\(n)")
            say("article \(n): Top of page \(row.exists ? row.frame : .zero), field \(field), page \(deep)")
            let inView = row.exists && row.frame.minY >= field.maxY - 6 && row.frame.maxY < field.maxY + 90
            XCTAssertTrue(inView, "article \(n): in view, right under the search field")
            guard inView else { continue }
            let mine = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'tile-' AND selected == true")).firstMatch
            XCTAssertTrue(mine.exists, "the open article is in the first view too")
            app.bringMenuRow(mine)
            XCTAssertTrue(mine.isHittable, "and a finger reaches it")
            let l = menuList
            drag(l.midX, l.minY + l.height * 0.8, l.midX, l.minY + l.height * 0.3)
            app.bringMenuRow(row)
            row.tap()
            sleep(3)
            let now = y()
            say("article \(n): the page from \(deep) to \(now)")
            XCTAssertGreaterThan(deep, 500)
            XCTAssertLessThanOrEqual(now, 0)
        }
    }

    // MARK: 2. A finger that moves opens nothing

    func test2ContentsUnderAMovingFinger() {
        open(truck)
        openContents()
        let y0 = y()
        let l = contents.frame, foot = min(l.maxY, W.maxY) - 20
        func check(_ what: String) {
            let ok = contents.exists && app.webViews.count > 0 && abs(y() - y0) < 10
            say("Contents, \(what): \(ok ? "nothing opened" : "OPENED, page \(y0) then \(y())")")
            XCTAssertTrue(ok, "Contents: \(what) opens nothing")
            if !contents.exists { shot("2-contents-\(what)"); open(truck); openContents() }
        }
        // A rest on a row, then a short scroll and longer ones.
        for (rest, by) in [(0.15, 30.0), (0.3, 30), (0.15, 90), (0.6, 60), (0.05, 200)] {
            drag(l.midX, foot - 60, l.midX, foot - 60 - CGFloat(by), rest: rest); check("\(rest) s of rest, \(Int(by)) points up")
        }
        // Sideways, from the middle of a row; on the sheet of a phone from the screen's left edge too.
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'contents-' AND identifier != 'contents-card'"))
            .allElementsBoundByIndex.first { $0.isHittable && $0.frame.minY > l.minY + 60 && $0.frame.maxY < foot }
        guard let r = row?.frame else { return XCTFail("no row") }
        for (from, to) in (isPad ? [(60.0, 0.9)] : [(3, 0.7), (60, 0.8), (200, 0.3)]) as [(CGFloat, CGFloat)] {
            drag(r.minX + from, r.midY, r.minX + r.width * to, r.midY); check("sideways from \(Int(from))")
        }
        shot("2-contents-after")
        // A tap still goes there.
        let wanted = app.buttons["contents-sources"].firstMatch
        let hit = wanted.exists ? wanted : app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'contents-'")).element(boundBy: 3)
        for _ in 0..<12 where !(hit.isHittable && hit.frame.maxY < foot) { drag(l.midX, foot - 40, l.midX, foot - 240) }
        hit.tap()
        sleep(3)
        say("a tap on \(hit.exists ? hit.identifier : "the row") moved the page from \(y0) to \(y())")
        XCTAssertGreaterThan(y(), y0 + 300, "a tap still opens the chapter")
    }

    func test2MenuAndSearchUnderASidewaysFinger() {
        open(law)
        menu()
        for id in ["tile-3", "tile-4"] {
            app.bringMenuRow(app.buttons[id].firstMatch)
            let r = app.buttons[id].firstMatch.frame
            // From the card's left, middle and right part, 140 points towards the side that has room.
            for part in [0.08, 0.5, 0.92] as [CGFloat] {
                let from = r.minX + r.width * part
                drag(from, r.midY, from + (from + 150 < menuList.maxX ? 140 : -140), r.midY)
                let ok = field.exists
                say("Menu, \(id) sideways from \(Int(from)): \(ok ? "nothing opened" : "OPENED")")
                XCTAssertTrue(ok, "Menu: a sideways finger opens nothing")
                if !ok { shot("2-menu-opened"); open(law); menu() }
            }
        }
        shot("2-menu-after")
        app.buttons["Close"].firstMatch.tap()
        sleep(1)
        open(nil)
        app.buttons["Search"].firstMatch.tap()
        let row = app.buttons.matching(identifier: "search-group").element(boundBy: 1)
        XCTAssertTrue(row.waitForExistence(timeout: 20))
        sleep(2)
        let r = row.frame
        for (from, to) in [(3.0, 0.7), (60, 0.8), (200, 0.2)] as [(CGFloat, CGFloat)] {
            drag(r.minX + from, r.midY, r.minX + r.width * to, r.midY)
            let ok = !app.readerLogo.exists
            say("Search, sideways from \(Int(from)): \(ok ? "nothing opened" : "OPENED")")
            XCTAssertTrue(ok, "Search: a sideways finger opens nothing")
            if !ok { app.readerSwipeBack(); sleep(1) }
        }
        shot("2-search-after")
        row.tap()
        XCTAssertTrue(app.readerLogo.waitForExistence(timeout: 20), "a tap still opens")
    }

    // MARK: 3. The Menu's site map

    private struct Row: Equatable { var label: String, number: String, height: Int, x: Int }
    /// The rows in the box, from the top down, with the left edge of their words' ink.
    private func rows(_ box: CGRect) throws -> [Row] {
        var out: [(CGRect, Row)] = []
        let p = ink
        func walk(_ e: XCUIElementSnapshot) {
            let f = e.frame
            if e.elementType == .button, f.minY >= box.minY, f.maxY <= box.maxY, f.minX >= box.minX - 1, f.maxX <= box.maxX + 1, f.height > 40,
               e.identifier != "menu-articles", e.identifier != "menu-top" {
                let x = p.left(CGRect(x: f.minX, y: f.minY + 6, width: f.width, height: 30)).map { Int(($0 - f.minX).rounded()) } ?? -1
                out.append((f, Row(label: e.label, number: (e.value as? String) ?? "", height: Int(f.height.rounded()), x: x)))
            }
            e.children.forEach(walk)
        }
        walk(try app.snapshot())
        return out.sorted { $0.0.minY < $1.0.minY }.map(\.1)
    }

    func test3MenuSiteMapIsSearchsMap() throws {
        open(nil)
        menu()
        app.openMenuSiteMap()
        sleep(1)
        shot("3-map-in-menu")
        let mine = try rows(menuList)
        let l = menuList
        drag(l.midX, l.minY + l.height * 0.85, l.midX, l.minY + l.height * 0.15)
        shot("3-map-in-menu-2")
        XCTAssertTrue(field.exists, "a scroll opens nothing")
        app.buttons["Close"].firstMatch.tap()
        XCTAssertTrue(field.waitForNonExistence(timeout: 8))
        sleep(1)
        app.buttons["Search"].firstMatch.tap()
        XCTAssertTrue(app.buttons["search-group"].firstMatch.waitForExistence(timeout: 20))
        sleep(2)
        shot("3-map-in-search")
        let field = app.textFields["search-field"].firstMatch.frame, keys = app.keyboards.firstMatch
        let theirs = try rows(CGRect(x: 0, y: field.maxY, width: W.width, height: (keys.exists ? keys.frame.minY : W.maxY) - field.maxY))
        say("Menu \(mine)")
        say("Search \(theirs)")
        let n = min(mine.count, theirs.count)
        XCTAssertGreaterThanOrEqual(n, 4)
        // A narrower sheet can break a title into more lines; the names, the numbers and the edges are the same.
        XCTAssertEqual(mine.prefix(n).map(\.label), theirs.prefix(n).map(\.label))
        XCTAssertEqual(mine.prefix(n).map(\.number), theirs.prefix(n).map(\.number))
        for (a, b) in zip(mine, theirs) { XCTAssertEqual(CGFloat(a.x), CGFloat(b.x), accuracy: 2, a.label) }
        if !isPad { for (a, b) in zip(mine, theirs) { XCTAssertEqual(Double(a.height), Double(b.height), accuracy: 1, a.label) } }
        // A chapter in the Menu's map opens its place.
        app.buttons["Close"].firstMatch.tap()
        sleep(2)
        menu()
        app.openMenuSiteMap()
        let row = app.buttons["The answer points back at humans"].firstMatch
        app.bringMenuRow(row)
        row.tap()
        XCTAssertTrue(app.readerLogo.waitForExistence(timeout: 20))
        sleep(5)
        shot("3-map-opened")
        XCTAssertGreaterThan(y(), 1000, "the chapter, not the article's top")
        // The map's last rows: About once, then Privacy Policy, and nothing after them.
        open(nil)
        menu()
        app.openMenuSiteMap()
        let last = app.buttons["Privacy Policy"].firstMatch
        for _ in 0..<40 where !(last.exists && last.isHittable && last.frame.maxY < menuList.maxY) { drag(l.midX, l.minY + l.height * 0.9, l.midX, l.minY + l.height * 0.1, hold: 0) }
        shot("3-map-end")
        XCTAssertTrue(last.isHittable)
        XCTAssertFalse(app.buttons["menu-full-search"].exists || app.buttons["menu-about"].exists)
    }

    // MARK: 4. Home's low cards

    func test4LowCardsOpenInView() throws {
        try XCTSkipIf(isPad, "the iPad's cards open beside the list")
        // With the offline notice over the list, and without it: then the site is a server on this machine.
        let port = ProcessInfo.processInfo.environment["AM_SITE_PORT"]
        for (name, extra) in [("notice", ["-uiTestingOffline"])] + (port.map { [("plain", ["-uiTestingSiteAt", $0])] } ?? []) {
            app = XCUIApplication()
            app.launchArguments = ["-uiTesting", "-uiTestingFreshFolder", "-uiTestingForgetPlace", "-latestLastVisit", "", "-introDismissed", "YES"] + extra
            app.launch()
            XCTAssertTrue(any("band-1").waitForExistence(timeout: 60))
            sleep(2)
            let bar = app.tabBars.firstMatch.frame
            for n in [8, 9, 10, 11, 12, 6, 3] {
                app.buttons["bar-title"].firstMatch.tap()
                sleep(2)
                let band = any("band-\(n)")
                // Low on the screen: just over the tab bar.
                for _ in 0..<16 where !(band.exists && band.frame.maxY < bar.minY - 4 && band.frame.minY > 150) {
                    drag(W.width * 0.3, W.height * 0.6, W.width * 0.3, W.height * 0.6 - 60, hold: 0.3)
                }
                let from = band.frame.minY
                let film = Pictures()
                if n == 12 { for k in 1...8 { DispatchQueue.global().asyncAfter(deadline: .now() + 0.15 * Double(k)) { film.add(XCUIScreen.main.screenshot()) } } }
                pt(W.width * 0.3, band.frame.midY).tap()
                let read = app.buttons["open-card-read"].firstMatch
                XCTAssertTrue(read.waitForExistence(timeout: 5), "card \(n)")
                sleep(2)
                for (k, s) in film.all.enumerated() { shot("4-\(name)-card-\(n)-film-\(k)", s) }
                shot("4-\(name)-card-\(n)")
                let title = app.buttons["Read"].firstMatch.frame
                let head = any("band-\(n - 1)").frame.maxY, top = app.buttons["bar-title"].firstMatch.frame.maxY
                say("\(name), card \(n) tapped at \(Int(from)): card from \(Int(head)), title \(Int(title.minY)) to \(Int(title.maxY)), Read to \(Int(read.frame.maxY)), tab bar \(Int(bar.minY)), bar \(Int(top))")
                XCTAssertLessThanOrEqual(read.frame.maxY, bar.minY + 1, "\(name), card \(n): Read is over the tab bar")
                XCTAssertGreaterThanOrEqual(head, top - 1, "\(name), card \(n): the card's top is on the screen")
                XCTAssertGreaterThan(title.minY, head + 90, "\(name), card \(n): with its drawing")
                // The title is whole: long ones take two lines on every phone.
                if [3, 8, 11, 12].contains(n), W.width < 400 { XCTAssertGreaterThan(title.height, 90, "\(name), card \(n): the title is not cut") }
            }
            app.terminate()
        }
    }

    // MARK: 5 and 6. Share

    private var more: XCUIElement { app.buttons["More options"].firstMatch }

    func test5ExperimentShareIsTheSharedPanel() {
        open(mirror)
        let share = app.buttons["Share"].firstMatch
        share.tap()
        sleep(2)
        shot("5-experiment-share")
        for name in ["Copy link", "Email", "WhatsApp", "LinkedIn", "X", "Bluesky", "More options"] {
            XCTAssertTrue(app.buttons[name].firstMatch.exists, name)
        }
        guard more.exists else { return }
        app.buttons["LinkedIn"].firstMatch.tap()
        sleep(1)
        let told = app.staticTexts["experiment-trace-tail"].firstMatch.label.components(separatedBy: "\n").last { $0.contains("share opens") } ?? ""
        say("LinkedIn: \(told)")
        XCTAssertTrue(told.hasSuffix("share-offsite/?url=https://artificial-minds.org/" + mirror), told)
        app.buttons["Copy link"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Link copied"].firstMatch.waitForExistence(timeout: 1.9), "it says so and stays")
        XCTAssertTrue(app.staticTexts["Link copied"].firstMatch.waitForNonExistence(timeout: 7))
        more.tap()
        let sheet = app.descendants(matching: .any).matching(NSPredicate(format: "identifier == 'ActivityListView' OR label == 'Add to Reading List' OR label == 'Reminders'")).firstMatch
        XCTAssertTrue(sheet.waitForExistence(timeout: 40), "More options is the system's sheet")
        shot("5-experiment-more")
    }

    func test6EdgeSwipeWithTheSharePanelUp() {
        for path in [law, mirror] {
            open(path)
            for x in [4, 22] as [CGFloat] {
                guard app.readerLogo.exists else { break }
                app.buttons["Share"].firstMatch.tap()
                sleep(2)
                drag(x, W.height * 0.7, W.width * 0.7, W.height * 0.7)
                sleep(1)
                shot("6-after-swipe-\(path == law ? "article" : "experiment")-\(Int(x))")
                let stays = app.readerLogo.exists && app.webViews.count > 0
                say("\(path) from \(Int(x)): the page \(stays ? "stays" : "LEFT"), menu \(more.exists)")
                XCTAssertTrue(stays, "\(path): the swipe leaves the page")
                if more.exists { pt(W.width * 0.04, 60).tap(); sleep(1) }
                XCTAssertFalse(more.exists)
            }
            guard app.readerLogo.exists else { continue }
            app.readerSwipeBack()
            XCTAssertTrue(app.readerLogo.waitForNonExistence(timeout: 6), "\(path): the next swipe goes back")
        }
    }

    // MARK: 7. The covers

    /// The cover, held on the screen, beside the page it gives way to: the drawings and the title stand in the same place.
    func test7CoversMatchTheirPages() {
        let pages = [(2, "can-artificial-minds-feel/can-artificial-minds-feel.html"), (3, law), (4, "why-so-much-data/who-learns-faster-a-toddler-or-a-chatbot.html"),
                     (5, "did-ai-write-this/a-likely-story.html"), (6, "artificial-mind-of-your-own/a-talking-machine-of-your-own.html"),
                     (7, "A-Salon-of-Witnesses/who-killed-aldous-finch.html"), (8, attention), (9, "AI-future-canon/ai-future-canon.html"), (10, truck),
                     (11, "folding-a-protein-folding-a-shirt/folding-a-protein-folding-a-shirt.html"), (12, lens)]
        for (n, path) in pages {
            // The page never says it is drawn, so its cover stays (the reader's own rule, step 7c).
            app = XCUIApplication()
            app.launchArguments = ["-uiTesting", "-uiTestingOffline", "-uiTestingFreshFolder", "-uiTestingForgetPlace", "-latestLastVisit", "", "-introDismissed", "YES",
                                   "-uiTestingForce", "NOPAINT", "-uiTestingLateAddress", "https://artificial-minds.org/" + path]
            app.launch()
            XCTAssertTrue(app.readerLogo.waitForExistence(timeout: 60))
            sleep(2)
            let cover = XCUIScreen.main.screenshot()
            app.terminate()
            open(path)
            let p = page(), real = XCUIScreen.main.screenshot()
            shot("7-\(n)-a-cover", cover); shot("7-\(n)-b-page", real)
            let left = contents.exists ? contents.frame.maxX + 2 : 0, top = app.readerLogo.frame.maxY + 8
            let foot = CGFloat(p["foot"] ?? 0)
            guard foot > top + 20 else { XCTFail("article \(n): no title, \(p)"); continue }
            let a = Ink(cover, width: W.width), b = Ink(real, width: W.width)
            // Cells of 12 points: a drawing that is missing, or a word on another line, changes many of them.
            var differ = 0, drawn = 0
            for cy in stride(from: top, to: foot - 6, by: 12) {
                for cx in stride(from: left, to: W.width - 12, by: 12) {
                    let box = CGRect(x: cx, y: cy, width: 12, height: 12), i = a.dark(box), j = b.dark(box)
                    if max(i, j) > 0.02 { drawn += 1; if abs(i - j) > 0.08 { differ += 1 } }
                }
            }
            let share = Double(differ) / Double(max(1, drawn))
            say(String(format: "cover %d: %d of %d cells differ, %.1f percent; title %d to %d", n, differ, drawn, share * 100, p["top"] ?? 0, p["foot"] ?? 0))
            // A Likely Story's mechanical hand writes on the page and rests on the cover: before the fix 33 and 40 percent.
            XCTAssertLessThan(share, n == 5 ? 0.25 : 0.12, "article \(n): the cover is the page's own top")
        }
    }

    // MARK: 8. The Menu at the largest text

    func test8MenuAtTheLargestText() {
        open(attention, ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        menu()
        shot("8-menu-largest")
        let row = app.buttons["tile-6b"].firstMatch
        XCTAssertTrue(app.buttons["menu-contents"].firstMatch.isHittable)
        app.bringMenuRow(row)
        let l = menuList
        // The card's drawing stands over its title: the title is brought to the middle of the list.
        let title = { row.frame.minY + 16 + (row.frame.width - 12) / 1.5 }
        for _ in 0..<14 where !(title() > l.minY + 10 && title() < l.minY + l.height * 0.4) {
            drag(l.midX, l.midY + 40, l.midX, l.midY + 40 + max(-200, min(200, l.minY + l.height * 0.2 - title())), hold: 0.3)
        }
        shot("8-menu-largest-row-8")
        let f = row.frame, p = ink
        // From the title's second line on, the left edge of its ink; its longest word fits from there to the card's edge.
        let rem: CGFloat = isPad ? 17.5 : 17
        let from = title() + rem * 0.82 * 53 / 17 * 1.5
        let x = p.left(CGRect(x: f.minX + 4, y: from, width: f.width - 8, height: min(f.maxY, l.maxY) - from - 8)) ?? 999
        let word = ("Transformer" as NSString).size(withAttributes: [.font: UIFont(name: "Iowan Old Style", size: rem * 0.82 * 53 / 17)!]).width
        say("card 8 \(f), the title begins at \(x), 'Transformer' is \(word) wide")
        XCTAssertLessThan(x + word, f.maxX - 4, "the longest word of the title is whole")
        drag(l.midX, l.minY + l.height * 0.9, l.midX, l.minY + l.height * 0.2)
        shot("8-menu-largest-more")
    }
}

/// Pictures taken from another thread while the test's own waits for the app.
private final class Pictures: @unchecked Sendable {
    private let lock = NSLock()
    private var kept: [XCUIScreenshot] = []
    func add(_ s: XCUIScreenshot) { lock.lock(); kept.append(s); lock.unlock() }
    var all: [XCUIScreenshot] { lock.lock(); defer { lock.unlock() }; return kept }
}
