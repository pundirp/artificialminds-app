import UIKit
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
      // The button to take it again, which shows with the last screen.
      var end = document.getElementById('over');
      if (end) o.again = name(end);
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

    /// Of several links with this name the lowest on the page. In the essay of the experiments that is the one in its chapter.
    func lowestLink(_ name: String) -> XCUIElement? { links(name).max { $0.frame.minY < $1.frame.minY } }

    /// The highest of them: in that essay the card in the row under its Contents.
    func highestLink(_ name: String) -> XCUIElement? { links(name).min { $0.frame.minY < $1.frame.minY } }

    private func links(_ name: String) -> [XCUIElement] { app.webViews.links.matching(NSPredicate(format: "label CONTAINS %@", name)).allElementsBoundByIndex }

    /// Presses a button of the experiment by its part: "start", "on" for the one that leads on, and so on (`experiment`). `atOnce`: it has to be in
    /// reach within 3 seconds as the page stands, with no scroll.
    func press(part: String, atOnce: Bool = false, file: StaticString = #filePath, line: UInt = #line) {
        var name = ""
        until("the experiment has its part '\(part)'", within: 12, file: file, line: line) {
            name = pageSays(file: file, line: line)[part] as? String ?? ""
            return !name.isEmpty
        }
        if atOnce {
            let b = pressable(name)
            XCTAssertTrue(comes(within: 3) { isClear(b) }, "the experiment's part '\(part)' is in reach with no scroll: it is at \(b.frame) in \(window)", file: file, line: line)
        }
        press(named: name, "the experiment's part '\(part)'", file: file, line: line)
    }

    func press(named name: String, _ what: String, file: StaticString = #filePath, line: UInt = #line) {
        let b = pressable(name)
        if !(comes(within: 3) { isInReach(b) } && isClear(b)) { bring(b, what, file: file, line: line) }
        tap(b, what, file: file, line: line)
        usleep(1_200_000)                    // an experiment lets a second press go that comes too soon after the first
    }

    /// In reach, and clear of the home indicator. The pages fit themselves into the window, and on an iPhone SE their last row reaches into its lowest
    /// 30 points, which `bring` leaves free. Where there is a home indicator the button has to stand clear of it, and `bring` says when it cannot.
    private func isClear(_ b: XCUIElement) -> Bool {
        isInReach(b) && window.divided(atDistance: window.height > 800 ? 20 : 0, from: .maxYEdge).remainder.contains(atRest(b))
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

    /// Two words that stand together in one sentence of an experiment and in no other of the website's index, and that sentence. The index is asked, so that
    /// the website may write its experiments anew.
    static func wordsOfAnExperiment() throws -> (words: String, sentence: String) {
        let file = try JSONSerialization.jsonObject(with: Data(contentsOf: repository.appendingPathComponent("Starter/search-index.json"))) as? [String: Any]
        let pieces = file?["pieces"] as? [[String: Any]] ?? []
        func lines(_ p: [String: Any]) -> [String] { ["s", "h"].flatMap { p[$0] as? [[Any]] ?? [] }.compactMap { $0.first as? String } + ["t", "b", "l"].compactMap { p[$0] as? String } }
        let all = pieces.flatMap(lines).map { $0.lowercased() }
        for sentence in pieces.filter({ $0["k"] as? String == "experiment" }).flatMap({ ($0["s"] as? [[Any]] ?? []).compactMap { $0.first as? String } }) {
            // As they stand, in small letters: the finger types them so, and the page is asked for the first of them.
            let words = sentence.split(separator: " ").map(String.init).filter { $0.count > 4 && $0.allSatisfy { ("a"..."z").contains($0) } }
            for (i, a) in words.enumerated() {
                for b in words[(i + 1)...] where a != b && all.filter({ $0.contains(a.prefix(5)) && $0.contains(b.prefix(5)) }).count == 1 { return (a + " " + b, sentence) }
            }
        }
        throw XCTSkip("no such words")
    }

    // MARK: The cards in Contents and in the Menu

    static let experimentIDs = ["mirror-search", "human-or-machine", "grammar-trap", "stitched-movie", "where-the-light-begins"]

    /// The five cards, open, in their order and `n` in a row, each with its number, its drawing on the pale pink ground and its name, which
    /// VoiceOver says. A tap on each opens its own experiment. `again` shows the cards once more after Close. With the size of its
    /// `letters` each name is looked at too: it is whole. `opens`: the numbers of the cards that are opened.
    func experimentCards(_ prefix: String, inARow n: Int, in list: CGRect, margins: ClosedRange<CGFloat>, letters: UIFont? = nil, opens: [Int] = [1, 2, 3, 4, 5], again: () -> Void = {}, file: StaticString = #filePath, line: UInt = #line) {
        bring(app.buttons[prefix + (Self.experimentIDs.last ?? "")].firstMatch, "the last card of an experiment", in: list, file: file, line: line)
        let cards = Self.experimentIDs.map { app.buttons[prefix + $0].firstMatch }, places = cards.map { atRest($0) }
        say("the cards stand at \(places) in \(list)")
        XCTAssertEqual(cards.map { $0.value as? String ?? "" }, ["1", "2", "3", "4", "5"], "the numbers of the experiments", file: file, line: line)
        let index = (try? JSONSerialization.jsonObject(with: Data(contentsOf: Self.repository.appendingPathComponent("Starter/app.json")))) as? [String: Any]
        let pieces = index?["pieces"] as? [[String: Any]] ?? []
        XCTAssertEqual(cards.map(\.label), Self.experimentIDs.map { id in pieces.first { $0["id"] as? String == id }?["title"] as? String ?? "?" }, "VoiceOver says the names", file: file, line: line)
        XCTAssertEqual(places[0].minX, margins.lowerBound, accuracy: 1, "the cards start on the left margin", file: file, line: line)
        XCTAssertEqual(places[n - 1].maxX, margins.upperBound, accuracy: 1, "and a row of them ends on the right one", file: file, line: line)
        for (k, f) in places.enumerated() {
            let name = cards[k].label, over = k >= n ? places[k - n] : f, left = k % n > 0 ? places[k - 1] : f
            XCTAssertEqual(f.minX, places[k % n].minX, accuracy: 1, "\(name): \(n) in a row", file: file, line: line)
            XCTAssertEqual(f.size.width, places[0].size.width, accuracy: 1, "\(name) is as wide as the others", file: file, line: line)
            if k >= n { XCTAssertGreaterThan(f.minY, over.maxY + 4, "\(name) stands clear of the card over it", file: file, line: line) }
            if k % n > 0 {
                XCTAssertGreaterThan(f.minX, left.maxX + 4, "\(name) stands clear of the card beside it", file: file, line: line)
                XCTAssertEqual(f.minY, left.minY, accuracy: 1, "\(name) stands level with the card beside it", file: file, line: line)
                XCTAssertEqual(f.height, left.height, accuracy: 1, "\(name) is as tall as its row", file: file, line: line)
            }
            // 6 points round the drawing, which is four to three, 2 more at the sides of the words, and the number over the name.
            if let letters { wholeWords(name, letters, room: f.width - 16, height: f.height - 16 - (f.width - 12) * 0.75 - letters.lineHeight, name, file: file, line: line) }
            guard list.contains(f) else { continue }
            let part = f.insetBy(dx: 7, dy: 7).divided(atDistance: (f.width - 14) * 0.75, from: .minYEdge)
            XCTAssertGreaterThan(look(part.slice).ink, 0.005, "\(name): its drawing", file: file, line: line)
            XCTAssertGreaterThan(share(of: part.slice) { r, g, b in r > 249 && (241...249).contains(g) && (239...247).contains(b) }, 0.3, "\(name): the pale pink ground", file: file, line: line)
            XCTAssertGreaterThan(look(part.remainder).ink, 0.02, "\(name): its number and name", file: file, line: line)
        }
        XCTAssertTrue(places.last.map { list.contains($0) } == true, "the last card is in sight", file: file, line: line)
        eachOpens(opens, prefix, in: list, again: again, file: file, line: line)
    }

    /// The same at an accessibility size: a plain row for each, over the whole width and under each other, with its number and no drawing. The first and
    /// the last are opened. `letters` is the size of a row's words.
    func experimentRows(_ prefix: String, in list: CGRect, letters: UIFont, again: () -> Void, file: StaticString = #filePath, line: UInt = #line) {
        bring(app.buttons[prefix + (Self.experimentIDs.last ?? "")].firstMatch, "the last row of an experiment", in: list, file: file, line: line)
        let rows = Self.experimentIDs.map { app.buttons[prefix + $0].firstMatch }, places = rows.map { atRest($0) }
        say("the rows stand at \(places) in \(list)")
        XCTAssertEqual(rows.map { $0.value as? String ?? "" }, ["1", "2", "3", "4", "5"], "the numbers of the experiments", file: file, line: line)
        for (k, f) in places.enumerated() {
            let name = rows[k].label
            XCTAssertEqual(f.minX, list.minX, accuracy: 1, "\(name) starts on the margin", file: file, line: line)
            XCTAssertEqual(f.width, list.width, accuracy: 1, "\(name) has the whole width", file: file, line: line)
            if k > 0 { XCTAssertGreaterThanOrEqual(f.minY, places[k - 1].maxY - 1, "\(name) stands under the row before it", file: file, line: line) }
            wholeWords("\(k + 1)  \(name)", letters, room: f.width, height: f.height, name, file: file, line: line)
            if list.contains(f) {
                XCTAssertLessThan(share(of: f) { r, g, b in r > 249 && (241...249).contains(g) && (239...247).contains(b) }, 0.01, "\(name): a plain row", file: file, line: line)
            }
        }
        eachOpens([1, 5], prefix, in: list, again: again, file: file, line: line)
    }

    /// No word is wider than its room, and there is room for all the lines.
    func wholeWords(_ words: String, _ font: UIFont, room: CGFloat, height: CGFloat, _ what: String, file: StaticString = #filePath, line: UInt = #line) {
        let widest = words.split(separator: " ").map { (String($0) as NSString).size(withAttributes: [.font: font]).width }.max() ?? .infinity
        let high = (words as NSString).boundingRect(with: CGSize(width: room, height: 9_000), options: .usesLineFragmentOrigin, attributes: [.font: font], context: nil).height
        XCTAssertLessThanOrEqual(widest, room, "\(what): no word is broken", file: file, line: line)
        XCTAssertGreaterThanOrEqual(height, high, "\(what): there is room for all its lines", file: file, line: line)
    }

    private func eachOpens(_ numbers: [Int], _ prefix: String, in list: CGRect, again: () -> Void, file: StaticString, line: UInt) {
        for (k, n) in numbers.enumerated() {
            if k > 0 { again() }
            let card = app.buttons[prefix + Self.experimentIDs[n - 1]].firstMatch, name = card.label, titles = app.webViews.staticTexts.matching(NSPredicate(format: "label == %@", name))
            bring(card, name, in: list, file: file, line: line)
            tap(card, name, file: file, line: line)
            // An essay under it can have the name too, in a link. Only the page in front can be reached.
            until("the card opens \(name)", within: Self.patience, file: file, line: line) { any("experiment-trace").exists && isInReach(inFront(titles)) }
            tap(inFront(buttons("Close")), "Close in \(name)", file: file, line: line)
            goes(any("experiment-trace"), "\(name), after Close", file: file, line: line)
        }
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
