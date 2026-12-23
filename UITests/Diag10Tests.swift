import XCTest

/// Temporary (walk3-1223-h10): when does WebKit keep a row as hovered? Never merged.
final class Diag10Tests: FingerCase {
    static let script = """
    (function () {
      if (!window.amLog) {
        window.amLog = []; window.amT = 0; var last = 'none', t0 = performance.now();
        var say = function (s) { amLog.push(Math.round(performance.now() - amT) + ' ' + s); };
        ['pointerdown','pointercancel','pointerup','touchstart','touchend','touchcancel','mousemove','mouseover','mousedown','click'].forEach(function (t) {
          addEventListener(t, function (e) {
            if (t === 'pointerdown' || t === 'touchstart') { if (t === 'pointerdown') { amLog = []; amT = performance.now(); } }
            say(t + (e.pointerType ? ':' + e.pointerType : '') + ' ' + (e.target.tagName || ''));
          }, { capture: true, passive: true });
        });
        (function look() {
          var a = Array.from(document.querySelectorAll('a')).filter(function (x) { return x.matches(':hover'); });
          var n = a.length ? a[0].textContent.trim().slice(0, 14) + '/' + getComputedStyle(a[0]).textDecorationLine : 'none';
          if (n !== last) { last = n; say('HOVER ' + n); }
          setTimeout(look, 30);
        })();
      }
      return 'LOG ' + amLog.join(' | ') + ' y' + Math.round(scrollY);
    })()
    """
    func testHover() {
        launch(.fresh, environment: ["AM_PROBE": Self.script])
        openEssay(.toddler)
        log("reader-trace-tail", "45 million words against")
        leaveTheReader()
        openExperiment("stitched-movie")
        log("experiment-trace-tail", "A change in plain sight")
    }
    private func log(_ trace: String, _ words: String) {
        let row = app.webViews.links.matching(NSPredicate(format: "label CONTAINS %@", words)).firstMatch
        for (n, speed, hold, dx, dy) in [("walk", 0.0, 0.0, 0.5, 0.5), ("walk text", 0.0, 0.0, 0.2, 0.2), ("mine", 400.0, 0.5, 0.2, 0.2), ("flick", 2400.0, 0.0, 0.2, 0.2), ("up", -1.0, 0.0, 0.2, 0.2)] {
            let f = bringToTheMiddle(row, "the row")
            let h = window.height, up = speed < 0
            drag((up ? 0.3 : -0.3) * h, from: CGPoint(x: f.minX + f.width * dx, y: f.minY + f.height * dy), rest: 0.02, speed: speed > 0 ? speed : 0.42 * h / 0.9, hold: hold)
            sleep(2)
            say("\(words.prefix(10)) \(n) from \(f): " + (any(trace).label.components(separatedBy: "\n").last { $0.contains("LOG ") } ?? "nothing"))
        }
    }
}
