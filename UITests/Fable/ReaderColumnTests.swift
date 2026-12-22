import XCTest

/// Items 1, 5 and 7 of Duet's walk of 9dbb4ae (task fix-reader2-1222-f7, 22 December 2026). Lines starting "RL|" carry
/// what was measured.
final class ReaderColumnTests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = true
        XCUIDevice.shared.orientation = .portrait
    }

    private func open(_ path: String, probe: String? = nil) {
        app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-uiTestingOffline", "-uiTestingFreshFolder", "-uiTestingForgetPlace",
                               "-latestLastVisit", "", "-introDismissed", "YES", "-textStep", "1",
                               "-uiTestingLateAddress", "https://artificial-minds.org/" + path]
        if let probe { app.launchEnvironment["AM_PROBE"] = probe }
        app.launch()
    }

    private func shot(_ name: String) {
        let a = XCTAttachment(screenshot: app.screenshot())
        a.name = "rl-" + name
        a.lifetime = .keepAlways
        add(a)
    }

    private func words(_ text: String) -> XCUIElement { app.webViews.staticTexts[text].firstMatch }

    private func finger(from: CGPoint, by dy: CGFloat, hold: Double = 0.05) {
        let zero = app.coordinate(withNormalizedOffset: .zero)
        zero.withOffset(CGVector(dx: from.x, dy: from.y))
            .press(forDuration: hold, thenDragTo: zero.withOffset(CGVector(dx: from.x, dy: from.y + dy)), withVelocity: .default, thenHoldForDuration: 0.1)
        sleep(1)
    }

    /// Where the Light Begins: a swipe that starts on the column scrolls and answers nothing. The marker still follows a
    /// finger that takes hold of it, and a tap still places the line.
    func testSwipeOnTheColumnScrolls() {
        open("can-artificial-minds-feel/c08-where-light-begins.html")
        XCTAssertTrue(words("Adult").waitForExistence(timeout: 60))
        sleep(3)
        let window = app.windows.firstMatch.frame
        for _ in 0..<12 where words("Bee").frame.midY > window.height * 0.7 { finger(from: CGPoint(x: 8, y: window.height * 0.8), by: -window.height * 0.25) }
        let noLine = words("Drag the red line."), noMarker = words("Then drag the marker.")
        XCTAssertTrue(noLine.exists && noMarker.exists, "nothing is answered yet")
        let card = app.webViews.sliders.firstMatch
        print("RL|column window \(window) adult \(words("Adult").frame) stone \(words("Stone").frame) slider \(card.exists ? card.frame : .zero)")
        // The marker's band at the right, the line's band at the left, and the middle.
        // On the folded Duo the page ends where the bar's Share button does; beside it is the system's own strip.
        let shareButton = app.buttons["Share"].firstMatch
        let page = shareButton.exists ? min(window.width, shareButton.frame.maxX + 8) : window.width
        let marker = app.webViews.sliders.matching(NSPredicate(format: "label BEGINSWITH 'Marker for artificial minds'")).firstMatch
        for share in [0.78, 0.90, 0.13, 0.5] {
            for up in [true, false] {
                let row = words("Bee").frame
                let y = min(max(row.midY + (up ? 40 : -40), window.height * 0.3), window.height * 0.85)
                // A finger on the marker itself holds it, so the swipe starts under it.
                var from = CGPoint(x: page * share, y: y)
                if marker.exists, marker.frame.insetBy(dx: -12, dy: -12).contains(from) { from.y = marker.frame.maxY + 24 }
                finger(from: from, by: up ? -150 : 150)
                let moved = words("Bee").frame.midY - row.midY
                let unanswered = noLine.exists && noMarker.exists
                print("RL|swipe x \(share) up \(up) from \(Int(from.y)): page moved \(Int(moved)), unanswered \(unanswered)")
                XCTAssertGreaterThan(up ? -moved : moved, 60, "the page follows a swipe at \(share)")
                XCTAssertTrue(unanswered, "a swipe at \(share) answers nothing")
            }
        }
        shot("column-swiped")
        // The marker, held and carried up.
        let ask = app.webViews.sliders.matching(NSPredicate(format: "label BEGINSWITH 'Marker for artificial minds'")).firstMatch
        for _ in 0..<8 where !(ask.exists && ask.frame.maxY < window.height * 0.85) { finger(from: CGPoint(x: 8, y: window.height * 0.8), by: -120) }
        let held = ask.exists ? ask.frame : .zero
        print("RL|marker \(held)")
        XCTAssertGreaterThan(held.height, 4)
        finger(from: CGPoint(x: held.maxX - 40, y: held.midY), by: -200, hold: 0.2)
        shot("column-marker")
        XCTAssertFalse(noMarker.exists, "the marker carried up is placed")
        XCTAssertTrue(noLine.exists, "and the line is not")
        words("Dog").tap()
        sleep(1)
        XCTAssertFalse(noLine.exists, "a tap on the column places the line")
        shot("column-line")
    }

    /// A Likely Story's figure 3 and table heading, and the Attention essay's figure 7: every word inside its box.
    func testWordsStayInTheirBoxes() {
        for path in ["did-ai-write-this/a-likely-story.html", "A-Salon-of-Witnesses/how-attention-works-in-a-transformer.html"] {
            open(path, probe: Self.boxes)
            let trace = app.staticTexts.matching(NSPredicate(format: "identifier ENDSWITH '-trace' AND label CONTAINS 'PROBE {'")).firstMatch
            guard trace.waitForExistence(timeout: 60), let at = trace.label.range(of: "PROBE ", options: .backwards) else { XCTFail("no measurement: \(path)"); continue }
            let line = trace.label[at.upperBound...].prefix { $0 != "\n" }
            print("RL|boxes \(line)")
            let r = (try? JSONSerialization.jsonObject(with: Data(line.utf8))) as? [String: Any]
            XCTAssertGreaterThan(r?["checked"] as? Int ?? 0, 0)
            XCTAssertEqual(r?["out"] as? [String] ?? ["no answer"], [], path)
            shot("boxes-" + ((path as NSString).lastPathComponent as NSString).deletingPathExtension)
            app.terminate()
        }
    }

    private static let boxes = #"""
    (function () {
      if (!window.__t) window.__t = Date.now();
      if (Date.now() - window.__t < 3000) return '';
      var out = [], checked = 0;
      function check(name, by) { checked++; if (by > 1) out.push(name.trim().slice(0, 40) + ' by ' + Math.round(by)); }
      document.querySelectorAll('.tbox th').forEach(function (th) {
        var r = document.createRange(); r.selectNodeContents(th);
        var b = th.closest('.scroll').getBoundingClientRect();
        check(th.textContent, Math.max(r.getBoundingClientRect().right - b.right, th.scrollWidth - th.clientWidth));
      });
      document.querySelectorAll('figure.frame svg text').forEach(function (t) {
        if (!/upright line/.test(t.textContent) || !t.getClientRects().length) return;
        check(t.textContent, t.getBoundingClientRect().right - t.ownerSVGElement.getBoundingClientRect().right);
      });
      document.querySelectorAll('.fig.f6 svg').forEach(function (svg) {
        if (!svg.getClientRects().length) return;
        var rects = Array.prototype.map.call(svg.querySelectorAll('rect'), function (e) { return e.getBoundingClientRect(); });
        svg.querySelectorAll('text').forEach(function (t) {
          var r = t.getBoundingClientRect(), m = r.top + r.height / 2;
          rects.filter(function (b) { return b.left <= r.left + 1 && b.right > r.left + 4 && b.top <= m && b.bottom >= m; })
            .forEach(function (b) { check(t.textContent, r.right - b.right); });
        });
      });
      if (window.__shown !== 1) { window.__shown = 1; var e = document.querySelector('.tbox, .fig.f6 svg.f6-tall'); if (e) scrollTo(0, scrollY + e.getBoundingClientRect().top - 120); }
      return JSON.stringify({ checked: checked, out: out });
    })()
    """#
}
