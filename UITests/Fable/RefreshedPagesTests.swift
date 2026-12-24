import XCTest

/// The pages of 22 December 2026 in the app (task refresh-pages-1223-h5). The site then put its own bar over every
/// page, folded its appendix into rows and closed each essay with its own Continue reading. The app shows the last of the
/// three (the owner, 23 December); it has its own bar, and the appendix stands open. Every launch is offline, so
/// a page and all it loads come from the app's bundle. Lines starting "RP|" carry the numbers.
final class RefreshedPagesTests: XCTestCase {
    private var app: XCUIApplication!
    private let site = "https://artificial-minds.org/"

    override func setUp() {
        continueAfterFailure = true
        XCUIDevice.shared.orientation = .portrait
    }

    private func say(_ text: String) { print("RP|\(text)") }

    private func shot(_ name: String) {
        let a = XCTAttachment(screenshot: app.screenshot())
        a.name = "rp-" + name
        a.lifetime = .keepAlways
        add(a)
    }

    private func open(_ path: String) {
        app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-uiTestingOffline", "-uiTestingFreshFolder", "-uiTestingForgetPlace",
                               "-latestLastVisit", "", "-introDismissed", "YES", "-textStep", "1",
                               "-uiTestingLateAddress", site + path]
        app.launchEnvironment["AM_PROBE"] = Self.probe
        app.launch()
    }

    private func answer(timeout: TimeInterval = 60) -> [String: Any]? {
        let trace = app.staticTexts.matching(NSPredicate(format: "identifier ENDSWITH '-trace' AND label CONTAINS 'PROBE {'")).firstMatch
        guard trace.waitForExistence(timeout: timeout),
              let line = trace.label.components(separatedBy: "\n").last(where: { $0.contains("PROBE {") }),
              let at = line.range(of: "PROBE ") else { return nil }
        return (try? JSONSerialization.jsonObject(with: Data(line[at.upperBound...].utf8))) as? [String: Any]
    }

    /// What the page shows of the site's own controls: Continue reading alone. And every picture that has come has its pixels.
    private func check(_ path: String) {
        let name = (path as NSString).lastPathComponent
        guard let r = answer() else { shot("none-" + name); return XCTFail("\(name): no measurement") }
        say("\(name) \(r)")
        XCTAssertEqual(r["reading"] as? Int, path.contains("/c0") ? 0 : 1, "\(name): Continue reading")
        for part in ["band", "menu", "rows", "folded"] { XCTAssertEqual(r[part] as? Int, 0, "\(name): \(part)") }
        XCTAssertEqual(r["broken"] as? [String], [], "\(name): pictures that did not come")
    }

    /// Three essays by finger: the top, then Contents to the last part of the appendix, which stands open where it lands.
    func testRefreshedEssays() {
        for (path, part, words) in [
            ("artificial-minds-and-the-law/artificial-minds-and-the-law.html", "appx-b", "Laws, bills and official"),
            ("lora-fine-tuning/same-camera-new-lens.html", "apx-d", "Optimizing LLM Accuracy"),
            ("why-so-much-data/who-learns-faster-a-toddler-or-a-chatbot.html", "sources", "Milestones by 2 years"),
        ] {
            let name = (path as NSString).lastPathComponent.replacingOccurrences(of: ".html", with: "")
            open(path)
            let contents = app.buttons["Contents"].firstMatch
            XCTAssertTrue(contents.wait(for: \.isHittable, toEqual: true, timeout: 45))
            check(path)
            sleep(2)
            shot(name + "-1-top")
            let list = app.scrollViews["contents-list"].firstMatch
            if !list.exists { contents.tap() }
            XCTAssertTrue(list.waitForExistence(timeout: 8))
            let row = app.buttons["contents-" + part].firstMatch
            for _ in 0..<8 where !(row.exists && row.isHittable) { list.swipeUp(velocity: .slow) }
            shot(name + "-2-contents")
            row.tap()
            sleep(3)
            shot(name + "-3-sources")
            let window = app.windows.firstMatch.frame
            let line = app.webViews.firstMatch.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", words)).allElementsBoundByIndex
                .first { $0.frame.height > 4 && window.contains(CGPoint(x: $0.frame.midX, y: $0.frame.midY)) }
            say("\(name) \(part) lands at \(line?.frame ?? .zero) of \(window)")
            XCTAssertNotNil(line, "\(name): \(part) stands open where Contents lands")
            app.terminate()
        }
    }

    func testRefreshedExperimentsShowNoSiteBar() {
        for page in ["c01-mirror-search.html", "c03-two-reports.html", "c05-grammar-trap.html", "c08-where-light-begins.html", "c09-stitched-movie.html"] {
            open("can-artificial-minds-feel/" + page)
            check("can-artificial-minds-feel/" + page)
            shot(page.replacingOccurrences(of: ".html", with: ""))
            app.terminate()
        }
    }

    /// The Stitched Movie of 22 December 2026: a tap on the room looks for the change, and the blank goes and comes back.
    func testStitchedMovieByFinger() {
        open("can-artificial-minds-feel/c09-stitched-movie.html")
        let web = app.webViews.firstMatch, window = app.windows.firstMatch.frame
        let start = web.buttons["Start the flicker"].firstMatch
        XCTAssertTrue(start.waitForExistence(timeout: 45), "the start button")
        for _ in 0..<30 where !(start.isHittable && start.frame.maxY < window.maxY - 90) {
            let from = app.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.7))
            from.press(forDuration: 0.05, thenDragTo: from.withOffset(CGVector(dx: 0, dy: -0.2 * window.height)), withVelocity: .default, thenHoldForDuration: 0.2)
        }
        let room = web.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'A room at night'")).firstMatch
        XCTAssertTrue(room.exists, "the picture of the room")
        start.tap()
        XCTAssertTrue(web.buttons["Remove the blank"].firstMatch.waitForExistence(timeout: 6))
        shot("movie-1-started")
        // The picture is 640 by 409 units; the shelf that changes is its part from 22 to 250 and from 63 to 152.
        room.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.7)).tap()
        XCTAssertTrue(web.staticTexts["That part stays put. Try another spot."].firstMatch.waitForExistence(timeout: 6), "a tap beside the change")
        room.coordinate(withNormalizedOffset: CGVector(dx: 136.0 / 640, dy: 107.0 / 409)).tap()
        XCTAssertTrue(web.staticTexts["Yes, there."].firstMatch.waitForExistence(timeout: 6), "a tap on the shelf")
        let back = web.buttons["Put the blank back"].firstMatch
        XCTAssertTrue(back.waitForExistence(timeout: 6))
        shot("movie-2-found")
        back.tap()
        XCTAssertTrue(web.buttons["Remove the blank"].firstMatch.waitForExistence(timeout: 6), "the blank is back")
    }

    private static let probe = #"""
    (function () {
      if (document.readyState !== 'complete') return '';
      if (!window.__rp) { window.__rp = Date.now(); }
      if (Date.now() - window.__rp < 1500) return '';
      function n(s) { return Array.prototype.filter.call(document.querySelectorAll(s), function (e) { return e.getClientRects().length > 0; }).length; }
      var broken = Array.prototype.filter.call(document.images, function (i) { return i.getClientRects().length && i.complete && !i.naturalWidth; })
        .map(function (i) { return (i.currentSrc || i.src).split('/').pop(); });
      return JSON.stringify({ band: n('.am-band'), menu: n('#am-mini, #share-panel'), reading: n('nav.cr'), rows: n('.apx2-row, .apx2-bar'),
        folded: document.querySelectorAll('.apx2-off, .apx2-gone, .apx2-js').length, broken: broken });
    })()
    """#
}
