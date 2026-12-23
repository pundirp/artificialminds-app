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

    /// The app runs this in its page twice a second and writes each new answer in its trace: the row that WebKit still
    /// counts as under the finger, and the rows whose color or line is another than when the page came.
    private static let rowsScript = """
    (function () {
    var rows = Array.from(document.querySelectorAll('nav.contents a, .contents a'));
    if (!rows.length) return '';
    var looks = rows.map(function (a) {
      return [a].concat(Array.from(a.querySelectorAll('*'))).map(function (e) {
        var s = getComputedStyle(e); return s.color + s.textDecorationLine + s.borderBottomColor;
      }).join();
    });
    window.amRows = window.amRows || looks;
    var name = function (a) { return a.textContent.replace(/\\s+/g, ' ').trim().slice(0, 40); };
    var under = rows.filter(function (a) { return a.matches(':hover'); }).map(name);
    var changed = rows.filter(function (a, i) { return looks[i] !== window.amRows[i]; }).map(name);
    return 'ROWS under: ' + (under.join('; ') || 'none') + ', changed: ' + (changed.join('; ') || 'none');
    })()
    """

    /// A finger lands on the row and scrolls the page. Returns what the page then says of its rows.
    private func rowsAfterAFinger(over words: String, trace: String) -> String {
        let row = app.webViews.links.matching(NSPredicate(format: "label CONTAINS %@", words)).firstMatch, what = "the row '\(words)'"
        let stood = bringToTheMiddle(row, what)
        // The first of the row's lines: between two lines there may be nothing to touch.
        drag(-0.2 * readable.height, from: CGPoint(x: stood.minX + 30, y: stood.minY + 10), speed: 400, hold: 0.5)
        XCTAssertLessThan(atRest(row).minY, stood.minY - 20, "\(what): the finger on it scrolled the page")
        // Without this the test would prove nothing: the fault needs a row that WebKit still counts as touched.
        var said = ""
        until("\(what) is the last that the finger touched, the page says '\(said)'") {
            said = any(trace).label.components(separatedBy: "\n").last { $0.contains("ROWS under") }?.components(separatedBy: "PROBE ").last ?? ""
            return said.contains("under: ") && said.components(separatedBy: ", changed:")[0].contains(words.prefix(12))
        }
        sleep(1)                             // the styles change over a quarter of a second
        said = any(trace).label.components(separatedBy: "\n").last { $0.contains("ROWS under") }?.components(separatedBy: "PROBE ").last ?? ""
        say("\(what): \(said)")
        return said
    }
}
