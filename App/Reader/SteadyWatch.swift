import UIKit
import WebKit

#if DEBUG
/// UI tests only (AM_STEADY in the environment holds the seconds): is an open page still? Every frame from the moment
/// the page is ready, what could move it is read on both sides: the web view's place, scroll offset and insets here,
/// and the page's own scroll, height, visual viewport and first heading in the page. A still page has one value for
/// each. The answer is one trace line, "STEADY {...}": for each value [least, greatest, changes, [ms, value, ...]]
/// counted from the first paint (after a kept place or a jump: from the landing), and under "all" the same from the start.
@MainActor
final class SteadyWatch: NSObject {
    static let seconds: Double = TestSwitch.uiTesting ? Double(ProcessInfo.processInfo.environment["AM_STEADY"] ?? "") ?? 0 : 0
    private weak var web: WKWebView?
    private let say: (String) -> Void
    private var link: CADisplayLink?
    private let start = CACurrentMediaTime()
    private var paintedAt: Double?
    private var frames = 0
    private var series: [String: [(Double, Double)]] = [:]

    init(_ web: WKWebView, say: @escaping (String) -> Void) {
        self.web = web
        self.say = say
        super.init()
        web.evaluateJavaScript(Self.page, in: nil, in: SiteWebView.world) { _ in }
        link = CADisplayLink(target: self, selector: #selector(tick))
        link?.add(to: .main, forMode: .common)
    }

    func painted() { if paintedAt == nil { paintedAt = CACurrentMediaTime() - start } }
    /// A kept place is put back behind the reader's cover, which cannot lift before this moment: the count starts here.
    func settled() { paintedAt = CACurrentMediaTime() - start }

    @objc private func tick() {
        guard let web else { link?.invalidate(); return }
        let t = CACurrentMediaTime() - start
        guard t < Self.seconds else { link?.invalidate(); finish(web); return }
        frames += 1
        let sv = web.scrollView
        note("offset", sv.contentOffset.y, t)
        note("drawn", sv.layer.presentation()?.bounds.origin.y ?? sv.contentOffset.y, t)
        note("insetTop", sv.contentInset.top, t)
        note("adjTop", sv.adjustedContentInset.top, t)
        note("adjBottom", sv.adjustedContentInset.bottom, t)
        note("content", sv.contentSize.height, t)
        note("webTop", web.layer.presentation().map { _ in web.convert(CGPoint.zero, to: nil).y } ?? -1, t)
        note("webHeight", web.bounds.height, t)
    }

    private func note(_ key: String, _ value: CGFloat, _ t: Double) {
        let v = Double(value)
        if let last = series[key]?.last, abs(last.1 - v) < 0.01 { return }
        series[key, default: []].append((t * 1000, v))
    }

    private func finish(_ web: WKWebView) {
        web.evaluateJavaScript("window.__amSteady ? JSON.stringify(window.__amSteady) : '{}'", in: nil, in: SiteWebView.world) { [self] result in
            MainActor.assumeIsolated {
                var page: [String: Any] = [:]
                if case .success(let v) = result, let s = v as? String,
                   let o = try? JSONSerialization.jsonObject(with: Data(s.utf8)) as? [String: Any] { page = o }
                // The page's clock starts a moment after this one; both count milliseconds from about the same time.
                for (k, v) in page["series"] as? [String: [[Double]]] ?? [:] { series["page." + k] = v.map { ($0[0], $0[1]) } }
                let from = (paintedAt ?? 0) * 1000
                var after: [String: Any] = [:], all: [String: Any] = [:]
                for (k, s) in series {
                    all[k] = Self.sum(s)
                    // The value standing at the first paint, then every later one.
                    let before = s.last { $0.0 <= from }
                    after[k] = Self.sum((before.map { [$0] } ?? []) + s.filter { $0.0 > from })
                }
                let out: [String: Any] = ["painted": Int(from), "frames": frames, "pageFrames": page["frames"] ?? 0,
                                          "globe": page["globe"] ?? 0, "after": after]
                let more: [String: Any] = ["url": web.url?.lastPathComponent ?? "", "all": all]
                for (name, o) in [("STEADYALL", more), ("STEADY", out)] {
                    if let d = try? JSONSerialization.data(withJSONObject: o, options: [.sortedKeys]), let s = String(data: d, encoding: .utf8) {
                        if name == "STEADY" { say(name + " " + s) } else { TraceFile.write(name + " " + s) }
                    }
                }
            }
        }
    }

    private static func sum(_ s: [(Double, Double)]) -> [Any] {
        let v = s.map(\.1)
        func r(_ x: Double) -> Double { (x * 100).rounded() / 100 }
        if v.count < 2 { return [r(v.first ?? 0)] }
        return [r(v.min()!), r(v.max()!), v.count - 1, s.prefix(9).flatMap { [Double(Int($0.0)), r($0.1)] }]
    }

    /// The same in the page, on its own frames.
    private static let page = """
    (function () {
      var t0 = performance.now(), out = window.__amSteady = { frames: 0, globe: 0, series: {} }, last = {}, globe = '';
      var heads = Array.prototype.filter.call(document.querySelectorAll('h1, h2'), function (h) { return h.getClientRects().length; });
      var text = Array.prototype.filter.call(document.querySelectorAll('p'), function (p) { return p.getClientRects().length && p.textContent.trim().length > 40; })[0];
      var here = document.getElementById('g-here');
      function note(k, v, t) {
        if (last[k] !== undefined && Math.abs(last[k] - v) < 0.01) return;
        last[k] = v; (out.series[k] = out.series[k] || []).push([Math.round(t), v]);
      }
      function tick() {
        var t = performance.now() - t0;
        if (t > 15000) return;
        requestAnimationFrame(tick);
        out.frames++;
        note('scrollY', scrollY, t);
        note('height', document.documentElement.scrollHeight, t);
        note('vvHeight', visualViewport.height, t);
        note('vvTop', visualViewport.offsetTop, t);
        if (heads[0]) note('head', heads[0].getBoundingClientRect().top, t);
        if (text) note('text', text.getBoundingClientRect().top, t);
        var g = here ? here.getAttribute('transform') : '';
        if (g !== globe) { globe = g; out.globe++; }
      }
      tick();
    })();
    """
}
#endif
