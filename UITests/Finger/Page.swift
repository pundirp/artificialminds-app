import XCTest

extension XCUIApplication {
    /// The logo in the bar of the reader or an experiment: there while either is up, and never on the tabs.
    var readerLogo: XCUIElement { buttons["reader-home"].firstMatch }

    /// "Share this article" at the page's own end. The website marks it as one that opens a dialog, so it is not a plain
    /// button to the system.
    var pageShare: XCUIElement {
        webViews.descendants(matching: .any).matching(NSPredicate(format: "label ==[c] 'Share this article'")).firstMatch
    }
}

/// A page by its address, and what it says of itself. The app runs `probe` in its page twice a second and writes the answer
/// down (AM_PROBE, test builds alone).
extension FingerCase {
    /// The page's height, place and room at its top.
    static let place = "JSON.stringify({ y: Math.round(scrollY), h: document.documentElement.scrollHeight, pad: getComputedStyle(document.documentElement).paddingTop })"

    /// Starts the app and opens a page by its address, where the way to it is not what is tested.
    func launch(page path: String, _ more: [String] = [], textSize: String? = nil, step: Double = 1, probe: String? = nil,
                environment: [String: String] = [:], file: StaticString = #filePath, line: UInt = #line) {
        launch(.fresh, ["-uiTestingLateAddress", Self.site + path] + more, textSize: textSize, step: step,
               environment: environment.merging(probe.map { ["AM_PROBE": $0] } ?? [:]) { a, _ in a }, file: file, line: line)
        pageIsUp(path, within: Self.patienceAtStart, file: file, line: line)
    }

    /// An article or an experiment is drawn and its cover has gone.
    func pageIsUp(_ what: String, within seconds: Double = FingerCase.patience, file: StaticString = #filePath, line: UInt = #line) {
        let up = app.staticTexts.matching(NSPredicate(format: "identifier ENDSWITH '-trace' AND label CONTAINS 'cover lifted'")).firstMatch
        appears(up, "\(what), its page", within: seconds, file: file, line: line)
        usleep(600_000)                      // the cover fades over the page
    }

    /// The last lines of the open page's trace.
    var trace: String {
        let t = app.staticTexts.matching(NSPredicate(format: "identifier ENDSWITH '-trace-tail'")).firstMatch
        return t.exists ? t.label : ""
    }

    /// The page's newest answer to its probe, once two looks in a row agree.
    func pageSays(within seconds: Double = 20, file: StaticString = #filePath, line: UInt = #line) -> [String: Any] {
        var last = "", now = ""
        let there = comes(within: seconds) {
            last = now
            usleep(700_000)
            // The tail holds the newest lines. An answer that has not changed for a while stands in the whole trace alone.
            let whole = app.staticTexts.matching(NSPredicate(format: "identifier ENDSWITH '-trace' AND label CONTAINS 'PROBE {'")).firstMatch
            now = trace.components(separatedBy: "\n").last { $0.contains("PROBE {") }
                ?? (whole.exists ? whole.label.components(separatedBy: "\n").last { $0.contains("PROBE {") } : nil) ?? ""
            return !now.isEmpty && now == last
        }
        guard there, let at = now.range(of: "PROBE "),
              let said = (try? JSONSerialization.jsonObject(with: Data(now[at.upperBound...].utf8))) as? [String: Any] else {
            XCTFail("the page does not say where it stands", file: file, line: line)
            return [:]
        }
        return said
    }

    /// How far down the page the reader is, by the page's own word (`probe: Self.place`).
    func pagePlace(file: StaticString = #filePath, line: UInt = #line) -> Int { pageSays(file: file, line: line)["y"] as? Int ?? -1 }

    /// The folder these tests were built from: some compare the screen with the files that the app was made with.
    static var repository: URL {
        var root = URL(fileURLWithPath: "\(#filePath)")
        while root.lastPathComponent != "UITests" { root.deleteLastPathComponent() }
        return root.deletingLastPathComponent()
    }

    /// The script of Tests/pages, which measures a page's words and boxes on Linux on every push, run in the app's own page with
    /// the system's own fonts: at 100 and at 135 percent. It also looks for the website's own bars, for pictures that did not come, for
    /// the Canon's years outside their cards and for parts of an experiment that belong on one left edge. Each part of an appendix is opened by
    /// its row and measured too, at both sizes.
    static func layoutScript() throws -> String {
        let measure = try String(contentsOf: repository.appendingPathComponent("Tests/pages/lib/measure.js"), encoding: .utf8)
        return #"""
        (function () {
          // Said anew every four seconds: the app's trace shows its newest lines alone, and a long page fills it.
          if (window.amCheck) return window.amCheck.said.replace('{', '{"at":' + Math.floor(Date.now() / 4000) + ',');
          var P = window.amCheck = { said: '' }, faults = [], words = 0, longest = 0, late = 0;
          function size(f) { if (window.__amReceive) window.__amReceive({ v: 1, type: 'text', factor: f }); else window.__amExperimentType(f); }
          function seen(s) { return Array.from(document.querySelectorAll(s)).filter(function (e) { return e.getClientRects().length > 0; }); }
          function left(s) { return seen(s)[0] ? Math.round(seen(s)[0].getBoundingClientRect().left) : -1; }
          function look(at) {
            var r =
        """# + "\n" + measure + #"""
            ;
            words += r.texts;
            r.faults.forEach(function (f) { faults.push(at + ' ' + f.kind + ' ' + f.where + ' "' + f.words.slice(0, 30) + '" by ' + f.by); });
          }
          // As on Linux: every fold open, and once down the page, so that what waits for the reader is there.
          var folds = Array.from(document.querySelectorAll('details')).filter(function (d) { return !d.open; });
          // The backs of cards that lie on their faces are not for the eye.
          var backs = document.createElement('style');
          backs.textContent = 'body:not(.revealed) .face.back { opacity: 0 !important; }';
          document.head.append(backs);
          function open(yes) { folds.forEach(function (d) { d.open = yes; }); }
          // The parts of the appendix, each open while it is measured, by itself. The site moves a part for a third of a second as it opens.
          function inside(row) {
            var next = Array.from(document.querySelectorAll('.apx2-row, [data-apx2-end]')).filter(function (e) { return row.compareDocumentPosition(e) & 4; })[0];
            var all = Array.from(document.body.querySelectorAll('*')).filter(function (e) { return row.compareDocumentPosition(e) & 4 && next.compareDocumentPosition(e) & 2 && !e.contains(next); });
            var set = new Set(all);
            return [row].concat(all.filter(function (e) { return !set.has(e.parentElement) && !row.contains(e); }));
          }
          // A part is measured once it stands: one part alone is open, its frame has a size, its words are drawn, and all is in one place in two looks,
          // a tenth of a second apart. A busy Mac needed more than half a second for that. After 3 seconds it is measured as it is, and an empty one is a
          // fault. After two parts that drew nothing in that time the page is at fault, and the others get half a second each. `longest`: the longest of these waits, in milliseconds.
          function still(i, then) {
            var began = Date.now(), last = '';
            (function ask() {
              var box = seen('.apx2-box')[0], b = box && box.getBoundingClientRect(), row = document.querySelectorAll('.apx2-open'), now = '';
              if (row.length === 1 && row[0].contains(seen('.apx2-rowbtn')[i]) && b && b.width > 0 && b.height > 0) {
                var drawn = inside(row[0]).slice(1).filter(function (e) { return e.textContent.trim() && e.getClientRects().length; });
                // The site fades a part in, from nothing. Until that has ended its words count as not drawn.
                var ended = drawn.every(function (e) { return e.getAnimations().every(function (a) { return a.playState === 'finished' || a.effect.getTiming().iterations === Infinity; }); });
                if (drawn.length && ended) now = [b, drawn[0].getBoundingClientRect(), drawn[drawn.length - 1].getBoundingClientRect()].map(function (r) { return [r.top + scrollY, r.left, r.width, r.height].map(Math.round).join(' '); }).join('|');
              }
              var took = Date.now() - began;
              if ((now && now === last) || took >= (late < 2 ? 3000 : 500)) { if (took >= 3000 && !now) late++; longest = Math.max(longest, took); then(); return; }
              last = now;
              setTimeout(ask, 100);
            })();
          }
          function parts(at, then) {
            var rows = seen('.apx2-rowbtn'), before = words;       // an experiment has them on its last screen
            if (!rows.length) { then(false); return; }
            (function next(i) {
              if (i === rows.length) { if (rows[i - 1].getAttribute('aria-expanded') === 'true') rows[i - 1].click(); setTimeout(function () { then(true); }, 100); return; }
              rows[i].click();
              still(i, function () {
                var frame = seen('.apx2-box')[0], b = frame && frame.getBoundingClientRect();
                if (seen('.apx2-open').length !== 1 || !b || b.left < 0 || b.right > document.documentElement.clientWidth) faults.push(at + ' part ' + (i + 1) + ' of the appendix does not stand open in its frame');
                window.__measureOnly = inside(rows[i].closest('.apx2-row'));
                before = words; look(at); delete window.__measureOnly; if (words < before + 20) faults.push(at + ' part ' + (i + 1) + ' of the appendix draws no words');
                next(i + 1);
              });
            })(0);
          }
          setTimeout(function () {
            open(true);
            var was = scrollY;
            for (var y = 0; y < document.documentElement.scrollHeight; y += innerHeight * 2) scrollTo(0, y);
            scrollTo(0, was);
          }, 1200);
          setTimeout(function () {
            look('100');
            seen('.am-band, #am-mini, #share-panel').forEach(function (e) { faults.push('the website\'s own ' + (e.id || e.className)); });
            seen('img').forEach(function (i) { if (i.complete && !i.naturalWidth) faults.push('no picture ' + (i.currentSrc || i.src).split('/').pop()); });
            seen('.mini-top .year').forEach(function (y) { if (y.getBoundingClientRect().right > y.closest('.mini-card, .shelf-card').getBoundingClientRect().right - 6) faults.push('a year outside its card'); });
            [['.am-belongs', '.exphead'], ['.am-belongs', '#first, .open']].forEach(function (x) {
              if (document.querySelector('main.frame') && seen(x[0])[0] && seen(x[1])[0] && left(x[0]) !== left(x[1])) faults.push(x[0] + ' starts at ' + left(x[0]) + ', ' + x[1] + ' at ' + left(x[1])); });
            parts('100', function () {
              size(1.35);
              setTimeout(function () {
                look('135');
                parts('135', function (any) {
                  size(1); open(false);
                  function done() { var low = seen('main.frame .ways .am-soft').filter(function (e) { return e.checkVisibility({ visibilityProperty: true }); }).pop(); P.said = JSON.stringify({ path: location.pathname, lowest: low ? low.textContent.replace(/\s+/g, ' ').trim() : '', words: words, longest: longest, faults: faults.slice(0, 12) }); }
                  if (!any) { done(); return; }
                  // The rows were tapped far down, and there the app keeps the reader through a new size. A finger's scroll ends that.
                  setTimeout(function () { dispatchEvent(new WheelEvent('wheel')); scrollTo(0, 0); done(); }, 300);
                });
              }, 1300);
            });
          }, 2400);
          return '';
        })()
        """#
    }

    /// What `layoutScript` found on the page now open: nothing off the screen, cut, broken, printed over or missing.
    func pageHolds(_ path: String, _ name: String, file: StaticString = #filePath, line: UInt = #line) {
        var said: [String: Any] = [:]
        until("the measure of \(name)", within: 40, file: file, line: line) {
            said = pageSays(file: file, line: line)
            return (said["path"] as? String)?.hasSuffix(path) == true
        }
        say("\(name): \(said["words"] ?? "no") pieces of text, the longest wait for a part of the appendix \(said["longest"] ?? "?") ms")
        XCTAssertGreaterThan(said["words"] as? Int ?? 0, 10, "\(name): its words were measured", file: file, line: line)
        XCTAssertEqual(said["faults"] as? [String] ?? ["no answer"], [], "\(name): faults at 100 and 135 percent", file: file, line: line)
        usleep(500_000)                      // the page has its first size again
    }

    /// The cover shown while a page loads has the title where the page sets it, by the app's own measure of both.
    func coverStoodRight(_ name: String, file: StaticString = #filePath, line: UInt = #line) {
        let word = "seam: title predicted "
        let told = app.staticTexts.matching(NSPredicate(format: "identifier BEGINSWITH 'reader-trace' AND label CONTAINS %@", word)).firstMatch
        appears(told, "\(name): the places of the title on its cover and on its page", file: file, line: line)
        let n = (told.label.components(separatedBy: word).last?.components(separatedBy: "\n").first ?? "")
            .components(separatedBy: CharacterSet(charactersIn: "0123456789.-").inverted).compactMap(Double.init)
        guard n.count == 4 else { return XCTFail("\(name): the places cannot be read: \(n)", file: file, line: line) }
        XCTAssertEqual(n[0], n[2], accuracy: 2, "\(name): the title's left edge on the cover and on the page", file: file, line: line)
        XCTAssertEqual(n[1], n[3], accuracy: 6, "\(name): the title's top on the cover and on the page", file: file, line: line)
    }

    /// The row of a part of the appendix, by its title: a button that opens the part in place and closes it.
    func partRow(_ title: String) -> XCUIElement {
        app.webViews.buttons.matching(NSPredicate(format: "label CONTAINS %@", title)).firstMatch
    }

    /// Whether the page draws these words anywhere, in sight or not. What a closed part holds is not there, for VoiceOver neither.
    func pageHas(_ words: String) -> Bool {
        pageItems().contains { $0.type == .staticText && $0.frame.height > 4 && $0.label.contains(words) }
    }

    /// The link to an essay in Continue reading: the last one of its name on the page.
    func cardAtTheEnd(_ essay: Essay) -> XCUIElement {
        let all = app.webViews.links.matching(NSPredicate(format: "label BEGINSWITH %@", essay.title)).allElementsBoundByIndex
        return all.max { $0.frame.minY < $1.frame.minY } ?? app.webViews.links[essay.title].firstMatch
    }

    /// The iPad's column of contents is closed, so that the page has the window and its bar comes and goes.
    func closeTheColumn(file: StaticString = #filePath, line: UInt = #line) {
        let list = app.scrollViews["contents-list"].firstMatch
        if list.exists {
            tap(inFront(buttons("Contents")), "Contents in the bar", file: file, line: line)
            goes(list, "the column of contents", file: file, line: line)
        }
    }

    /// The chapters that Contents marks.
    var marked: [String] {
        app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'contents-' AND selected == true")).allElementsBoundByIndex
            .map { String($0.identifier.dropFirst("contents-".count)) }
    }

    /// The app watches its own page on every frame for some seconds (AM_STEADY). `seen`: the last measurement, so that the next
    /// page of the same start is waited for. `withHeading`: the page has a heading and first words that the app can find.
    @discardableResult
    func holdsStill(_ what: String, seen: String = "", withHeading: Bool = false, file: StaticString = #filePath, line: UInt = #line) -> (offset: Double, line: String) {
        var told = ""
        until("the app has watched \(what)", within: 45, file: file, line: line) {
            told = trace.components(separatedBy: "\n").last { $0.contains("STEADY {") } ?? ""
            return !told.isEmpty && told != seen
        }
        let said = (try? JSONSerialization.jsonObject(with: Data((told.components(separatedBy: "STEADY ").last ?? "").utf8))) as? [String: Any] ?? [:]
        XCTAssertGreaterThan(said["frames"] as? Int ?? 0, 120, "\(what): enough frames were read", file: file, line: line)
        let after = said["after"] as? [String: Any] ?? [:]
        for (key, name) in [("offset", "the page's place"), ("drawn", "the page as drawn"), ("webTop", "the page's top edge"),
                            ("page.head", "the page's heading"), ("page.text", "the page's first words")] {
            guard let v = after[key] as? [Any], let least = v.first as? Double else {
                if withHeading || !key.hasPrefix("page.") { XCTFail("\(what): \(name) was not measured", file: file, line: line) }
                continue
            }
            let moved = (v.count > 1 ? v[1] as? Double ?? .infinity : least) - least
            XCTAssertLessThanOrEqual(moved, 0.5, "\(what): \(name) moved by \(moved) points with no finger on it", file: file, line: line)
        }
        return ((after["offset"] as? [Any])?.first as? Double ?? -1, told)
    }

    // MARK: Keys

    /// A key of a keyboard that is attached to this simulator: Escape, or an arrow to the side (AMTestKeyboard.m).
    enum Key: Int { case escape = 41, right = 79, left = 80 }

    func press(_ key: Key, file: StaticString = #filePath, line: UInt = #line) {
        guard let keyboard = NSClassFromString("AMTestKeyboard") as? NSObject.Type else { return XCTFail("no test keyboard", file: file, line: line) }
        _ = keyboard.perform(NSSelectorFromString("press:"), with: NSNumber(value: key.rawValue))
    }

    /// The test keyboard answers only on a simulator that a job made for itself.
    func needsTheTestKeyboard() throws {
        try XCTSkipUnless(ProcessInfo.processInfo.environment["SIMULATOR_DEVICE_NAME"]?.hasPrefix("am-ci-") == true, "the test keyboard answers only on a simulator named am-ci-")
    }
}
