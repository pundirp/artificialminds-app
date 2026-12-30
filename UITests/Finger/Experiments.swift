import XCTest

/// The five experiments by the parts of their pages, and never by their words: the website may change those with any publish. The page itself says
/// what stands on its buttons, and the finger goes to the button of that name.
extension FingerCase {
    /// What an experiment shows now. A part that is not on the screen's page is left out.
    static let experiment = """
    (function () {
      if (!document.querySelector('main.frame')) return '';
      var seen = function (q) { return Array.from(document.querySelectorAll(q)).filter(function (e) { return e.checkVisibility({ visibilityProperty: true }); })[0]; };
      var flat = function (s) { return (s || '').replace(/\\s+/g, ' ').trim(); }, name = function (e) { return flat(e.getAttribute('aria-label') || e.textContent); }, o = {};
      var parts = { start: '#first .am-soft, #start', answer: '.step.on [data-a], #pair .am-soft:not([aria-disabled]), #rows .row:not(.out) .tile',
        on: '#on:not([aria-disabled]), #next:not([aria-disabled]), #go:not([aria-disabled])', hold: '#hold', hint: '#acts .hint', show: '#acts .show', gaps: '#gaps', essay: '.end a[href*="can-artificial"]' };
      Object.keys(parts).forEach(function (k) { var e = seen(parts[k]); if (e) o[k] = name(e); });
      // The Mirror Search: the first answer to each question, in their order.
      var steps = Array.from(document.querySelectorAll('.step')).map(function (s) { return s.querySelector('[data-a]'); });
      if (steps.length) o.answers = steps.map(name);
      // The button to take it again, which shows with the last screen, and the last button of a screen that runs.
      var end = document.getElementById('over'), low = Array.from(document.querySelectorAll('main .ways .am-soft')).filter(function (e) { return e.checkVisibility(); }).pop();
      if (end) o.again = name(end);
      if (low) o.lowest = name(low);
      if (seen('#line')) o.box = true;
      if (seen('#after')) o.last = true;
      if (seen('#yours')) o.pair = [flat(document.getElementById('yours').textContent), flat(seen('.qbox.mind p').textContent)];
      if (seen('#rh')) o.heading = flat(document.getElementById('rh').textContent);
      if (seen('#mh')) o.heading = flat(document.getElementById('mh').textContent);
      if (seen('#black')) {
        o.step = document.getElementById('full').getBoundingClientRect().height / 10; o.down = Math.round(scrollY);
        ['black', 'red'].forEach(function (n) {
          var e = document.getElementById(n), k = e.querySelector('.knob').getBoundingClientRect();
          o[n] = { x: Math.round(k.x + k.width / 2), y: Math.round(k.y + k.height / 2), at: +e.getAttribute('aria-valuenow'), waits: e.classList.contains('wait') };
        });
      }
      var grey = document.getElementById('blank'), miss = document.getElementById('miss'), pic = seen('#pic');
      if (grey && !window.amGrey) {
        window.amGrey = []; window.amLeast = 1e6;
        new MutationObserver(function () {
          if (grey.hidden) return;
          var now = performance.now(); if (amGrey.length) amLeast = Math.min(amLeast, now - amGrey[amGrey.length - 1]); amGrey.push(now);
        }).observe(grey, { attributes: true, attributeFilter: ['hidden'] });
        new MutationObserver(function () { if (!miss.hidden) window.amMiss = true; }).observe(miss, { attributes: true, attributeFilter: ['hidden'] });
      }
      if (pic) {
        // How far the change, and a place in the picture far from it, are from the middle of the page. Whether the picture blinks, and whether two grey
        // moments came within half a second.
        var ring = document.getElementById('ring'), box = ring.getAttribute('viewBox').split(' ').map(Number), n = ring.lastElementChild.getAttribute('d').match(/[0-9.]+/g), p = pic.getBoundingClientRect();
        var mid = function (i) { var a = n.filter(function (_, k) { return k % 2 === i; }).map(Number); return (Math.min.apply(0, a) + Math.max.apply(0, a)) / 2; };
        var fx = (mid(0) - box[0]) / box[2], fy = (mid(1) - box[1]) / box[3];
        var from = function (x, y) { return { left: Math.round(innerWidth / 2 - p.x - x * p.width), up: Math.round(innerHeight / 2 - p.y - y * p.height) }; };
        o.change = from(fx, fy); o.beside = from(fx < .5 ? .92 : .08, fy < .5 ? .9 : .1); o.blinks = amGrey.length > 1 && performance.now() - amGrey[amGrey.length - 1] < 900;
        o.found = !ring.hasAttribute('hidden'); o.missed = !!window.amMiss; o.paused = !document.getElementById('paused').hidden;
      }
      if (grey) o.fast = amLeast < 500;
      return JSON.stringify(o);
    })()
    """

    /// A button or a link of the page. An answer that can stay chosen is a switch to the system, so any kind but plain words will do.
    func pressable(_ name: String) -> XCUIElement {
        app.webViews.descendants(matching: .any).matching(NSPredicate(format: "label == %@ AND elementType != %d", name, XCUIElement.ElementType.staticText.rawValue)).firstMatch
    }

    /// A tap at a place of the page that the page itself has named (`change`, `beside`).
    func tapInThePage(_ key: String, _ what: String, file: StaticString = #filePath, line: UInt = #line) {
        let said = pageSays(file: file, line: line), place = said[key] as? [String: Any] ?? [:]
        guard let left = place["left"] as? CGFloat, let up = place["up"] as? CGFloat, let name = said["show"] as? String else { return XCTFail("the page names no place for \(what)", file: file, line: line) }
        tapOver(app.webViews.containing(NSPredicate(format: "label == %@", name)).firstMatch, up: up, left: left, what, file: file, line: line)
    }

    /// Of several links with this name the lowest on the page.
    func lowestLink(_ name: String) -> XCUIElement? {
        app.webViews.links.matching(NSPredicate(format: "label CONTAINS %@", name)).allElementsBoundByIndex.max { $0.frame.minY < $1.frame.minY }
    }

    /// Presses a button of the experiment by its part: "start", "on" for the one that leads on, and so on (`experiment`).
    func press(part: String, file: StaticString = #filePath, line: UInt = #line) {
        var name = ""
        until("the experiment has its part '\(part)'", within: 12, file: file, line: line) {
            name = pageSays(file: file, line: line)[part] as? String ?? ""
            return !name.isEmpty
        }
        press(named: name, "the experiment's part '\(part)'", file: file, line: line)
    }

    func press(named name: String, _ what: String, file: StaticString = #filePath, line: UInt = #line) {
        let b = pressable(name)
        // The pages fit themselves into the window, and on an iPhone SE their last row reaches into its lowest 30 points, which `bring` leaves free.
        if !(comes(within: 3) { isInReach(b) } && window.contains(atRest(b))) { bring(b, what, file: file, line: line) }
        tap(b, what, file: file, line: line)
        usleep(1_200_000)                    // an experiment lets a second press go that comes too soon after the first
    }

    /// The Mirror Search from its first screen to the box that takes a line. Start and the first answer to each question.
    func answerTheQuestions(file: StaticString = #filePath, line: UInt = #line) {
        let said = pageSays(file: file, line: line), names = said["answers"] as? [String] ?? [], start = app.webViews.buttons[said["start"] as? String ?? ""].firstMatch
        XCTAssertTrue(isInReach(start) && names.count > 1, "the first screen has its button, which can be pressed without a scroll", file: file, line: line)
        press(part: "start", file: file, line: line)
        for (n, name) in names.dropLast().enumerated() { press(named: name, "the first answer to question \(n + 1)", file: file, line: line) }
        appears(app.webViews.textViews.firstMatch, "the box for one line, after \(names.count - 1) questions", file: file, line: line)
        say("\(names.count - 1) questions are answered")
    }

    // MARK: Where the Light Begins

    struct Line { var knob: CGPoint, at: Int, waits: Bool }

    /// The two lines, how far apart two places in the list are, and how far down the page the reader is.
    func lines(file: StaticString = #filePath, line: UInt = #line) -> (black: Line, red: Line, step: CGFloat, down: CGFloat, page: CGRect) {
        let said = pageSays(file: file, line: line)
        // The page with the lines, also when the essay it was opened from stands under it.
        let web = app.webViews.containing(.slider, identifier: nil).firstMatch.frame
        func one(_ name: String) -> Line {
            let l = said[name] as? [String: Any] ?? [:]
            func n(_ k: String) -> CGFloat { l[k] as? CGFloat ?? -1 }
            return Line(knob: CGPoint(x: web.minX + n("x"), y: web.minY + n("y")), at: l["at"] as? Int ?? -1, waits: l["waits"] as? Bool ?? false)
        }
        return (one("black"), one("red"), said["step"] as? CGFloat ?? 0, said["down"] as? CGFloat ?? 0, web)
    }

    /// A finger takes the line's knob and carries it to a place in the list, 0 over the first thing and 10 under the last. In a low window the page
    /// moves up once by itself, after the first line has moved, to show what stands under the list: by 45 points at 375 by 560, and by nothing in
    /// the five higher windows that were tried, from 375 by 603 on (measured in WebKit, 30 December 2026). After the second line it stays where it is.
    func carry(_ name: String, to place: Int, file: StaticString = #filePath, line: UInt = #line) {
        let all = lines(file: file, line: line), was = name == "black" ? all.black : all.red
        let goal = CGPoint(x: was.knob.x, y: was.knob.y + CGFloat(place - was.at) * all.step)
        move(from: was.knob, to: goal, speed: 500, hold: 0.4)
        let after = lines(file: file, line: line), now = name == "black" ? after.black : after.red
        let up = after.down - all.down, most: CGFloat = all.black.waits && all.red.waits ? 48 : 1
        say("the \(name) line went from \(was.at) to \(now.at), its knob to \(now.knob), the page up by \(up)")
        XCTAssertEqual(now.at, place, "the \(name) line is where the finger brought it", file: file, line: line)
        XCTAssertFalse(now.waits, "the \(name) line has been moved", file: file, line: line)
        XCTAssertTrue((-1...most).contains(up), "the page moves up once at most, and by no more than 48 points: after the \(name) line it moved by \(up)", file: file, line: line)
        XCTAssertEqual(now.knob.y, goal.y - up, accuracy: 8, "the \(name) line's knob is under the finger", file: file, line: line)
    }
}
