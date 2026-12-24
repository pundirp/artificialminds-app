import XCTest

final class ContentsTests: FingerCase {
    /// A tap on a chapter in Contents sets the chapter's heading under the bar, and Contents marks that chapter.
    func testAChapterLandsUnderTheBarAndIsMarked() {
        launch()
        openEssay(.law)
        let chapter = "Outside the United States"
        goToChapter("sec3")
        let bar = readable.minY, middle = window.midY
        var at: [CGRect] = []
        until("the heading '\(chapter)' stands between the bar and the middle of the screen, seen at \(at)") {
            at = pageItems().filter { $0.type == .staticText && $0.label == chapter && $0.frame.height > 4 }.map(\.frame)
            return at.contains { $0.minY >= bar - 2 && $0.midY < middle }
        }
        let row = openContents().buttons["contents-sec3"].firstMatch
        until("Contents marks the chapter '\(chapter)'") { row.exists && row.isSelected }
    }

    /// Duet's third walk, N4: a row of an article's own list of contents stayed underlined after a finger had scrolled over
    /// it, as if it had been chosen. In an experiment it stayed red as well.
    func testAFingerThatScrollsOverARowLeavesNoMark() {
        launch(.fresh, environment: ["AM_PROBE": Self.rowsScript])
        openEssay(.toddler)
        let article = rowsAfterAFinger(over: "45 million words against", trace: "reader-trace-tail")
        XCTAssertTrue(article.hasSuffix("changed: none"), "a row of the article looks other than before the finger scrolled over it: \(article)")
        leaveTheReader()
        openExperiment("stitched-movie")
        let experiment = rowsAfterAFinger(over: "A change in plain sight", trace: "experiment-trace-tail")
        XCTAssertTrue(experiment.hasSuffix("changed: none"), "a row of the experiment looks other than before the finger scrolled over it: \(experiment)")
    }

    /// The app runs this in its page. From then on the page looks at its rows thirty times a second: which row WebKit counts
    /// as pointed at, and which row has another color or line than when the page came. WebKit points at a row while a finger
    /// is on it, and when the finger lifts the mark goes, stays or jumps to the row that has come to that place. So both are
    /// kept from the first touch on.
    private static let rowsScript = """
    (function () {
    if (!window.amRows) {
      var rows = Array.from(document.querySelectorAll('nav.contents a, .contents a'));
      if (!rows.length) return '';
      var look = function (a) {
        return [a].concat(Array.from(a.querySelectorAll('*'))).map(function (e) {
          var s = getComputedStyle(e); return s.color + s.textDecorationLine + s.borderBottomColor;
        }).join();
      };
      var first = rows.map(look), name = function (a) { return a.textContent.replace(/\\s+/g, ' ').trim().slice(0, 40); };
      window.amRows = { touched: [], changed: [] };
      setInterval(function () {
        rows.forEach(function (a, i) {
          if (a.matches(':hover') && amRows.touched.indexOf(name(a)) < 0) amRows.touched.push(name(a));
          if (look(a) !== first[i] && amRows.changed.indexOf(name(a)) < 0) amRows.changed.push(name(a));
        });
      }, 30);
    }
    return 'ROWS touched: ' + (amRows.touched.join('; ') || 'none') + ', changed: ' + (amRows.changed.join('; ') || 'none');
    })()
    """

    /// A finger lands on the row, scrolls the page and rests before it lifts. Returns what the page then says of its rows.
    private func rowsAfterAFinger(over words: String, trace: String) -> String {
        let row = app.webViews.links.matching(NSPredicate(format: "label CONTAINS %@", words)).firstMatch, what = "the row '\(words)'"
        let stood = bringToTheMiddle(row, what)
        // The first of the row's lines: between two lines there may be nothing to touch.
        drag(-0.2 * readable.height, from: CGPoint(x: stood.minX + 30, y: stood.minY + 10), speed: 400, hold: 0.5)
        XCTAssertLessThan(atRest(row).minY, stood.minY - 20, "\(what): the finger on it scrolled the page")
        func says() -> String {
            any(trace).label.components(separatedBy: "\n").last { $0.contains("ROWS touched") }?.components(separatedBy: "PROBE ").last ?? "nothing"
        }
        // Without this the test would prove nothing: the fault needs a row that WebKit counts as pointed at.
        until("WebKit points at \(what), the page says '\(says())'") {
            says().components(separatedBy: ", changed:")[0].contains(words.prefix(12))
        }
        sleep(1)                             // a style may change over a quarter of a second
        say("\(what): \(says())")
        return says()
    }
}
