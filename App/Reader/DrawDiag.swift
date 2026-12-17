import UIKit
import WebKit

/// Step 7c, S7-firstrun-03d: a page WebKit loaded and did not draw for 20 to 35 s. Traced Debug runs with
/// `-uiTestingDrawTrace` only: the state of the web view and of its page when the page is loaded, when the cover lifts,
/// and every 3 s while the page has not said it is drawn. A Release build holds none of this.
@MainActor
enum DrawDiag {
#if DEBUG
    /// When each web view was made and when it last loaded its blank page (the spares).
    static var made: [ObjectIdentifier: Date] = [:]
    static var blanked: [ObjectIdentifier: Date] = [:]
    /// The reader's page that is open now (for the reader's own lines: the backstop, the cover lifted).
    static weak var current: SiteWebView.Coordinator?
    /// Openings this launch whose page did not say it was drawn 3 s after asking.
    static var stuckCount = 0
    /// On in traced runs with `-uiTestingDrawTrace` only.
    static var on: Bool { AppModel.tracing && TestSwitch.drawTrace }

    static func ages(_ web: WKWebView) -> String {
        let id = ObjectIdentifier(web)
        func s(_ d: Date?) -> String { d.map { String(format: "%.1f s", Date().timeIntervalSince($0)) } ?? "-" }
        return "made \(s(made[id])) ago, blank loaded \(s(blanked[id])) ago"
    }

    /// The web view as UIKit and WebKit's own view see it.
    static func ui(_ web: WKWebView) -> String {
        var hidden = false, minAlpha: CGFloat = 1, depth = 0
        var v: UIView? = web
        while let x = v {
            if x.isHidden || x.layer.isHidden { hidden = true }
            minAlpha = min(minAlpha, x.alpha, CGFloat(x.layer.opacity))
            v = x.superview; depth += 1
        }
        var onScreen = "-"
        if let w = web.window {
            let r = web.convert(web.bounds, to: w).intersection(w.bounds)
            onScreen = r.isNull ? "0x0" : "\(Int(r.width))x\(Int(r.height))"
        }
        let content = web.scrollView.subviews.first { NSStringFromClass(type(of: $0)).contains("WKContentView") }
        var bg = "?"
        if let c = content, c.responds(to: NSSelectorFromString("isBackground")) {
            bg = "\((c.value(forKey: "isBackground") as? NSNumber)?.boolValue ?? false)"
        }
        var pid = "?"
        if web.responds(to: NSSelectorFromString("_webProcessIdentifier")) {
            pid = "\((web.value(forKey: "_webProcessIdentifier") as? NSNumber)?.intValue ?? -1)"
        }
        let scene = web.window?.windowScene.map { "\($0.activationState.rawValue)" } ?? "-"
        let f = web.frame, cs = web.scrollView.contentSize, o = web.scrollView.contentOffset
        return "window=\(web.window != nil) frame=\(Int(f.minX)),\(Int(f.minY)) \(Int(f.width))x\(Int(f.height)) on-screen=\(onScreen)"
            + " hidden-in-chain=\(hidden) min-alpha=\(String(format: "%.2f", Double(minAlpha))) depth=\(depth)"
            + " content=\(Int(cs.width))x\(Int(cs.height)) offset=\(Int(o.y)) loading=\(web.isLoading)"
            + " wk-background=\(bg) pid=\(pid) scene=\(scene) app=\(UIApplication.shared.applicationState.rawValue)"
    }

    static let probeJS = """
    var t0 = performance.now();
    var tm = await new Promise(function (r) { setTimeout(function () { r(Math.round(performance.now() - t0)); }, 0); });
    var raf = await Promise.race([
      new Promise(function (r) { requestAnimationFrame(function () { r('raf ' + Math.round(performance.now() - t0) + ' ms'); }); }),
      new Promise(function (r) { setTimeout(function () { r('NO raf in 700 ms'); }, 700); })
    ]);
    return [document.visibilityState, 'hidden=' + document.hidden, document.readyState, 'timer ' + tm + ' ms', raf,
            'fonts ' + (document.fonts ? document.fonts.status : '-'), innerWidth + 'x' + innerHeight,
            'focus=' + document.hasFocus()].join(' | ');
    """

    final class Box { var answered = false }

    /// The page's own view of itself: visible or hidden, whether a timer and an animation frame run. A page whose process
    /// does not run answers late or never; both are written.
    static func probe(_ web: WKWebView, _ tag: String, model: AppModel) {
        guard on else { return }
        let asked = Date()
        let box = Box()
        web.callAsyncJavaScript(probeJS, arguments: [:], in: nil, in: .defaultClient) { result in
            MainActor.assumeIsolated {
                box.answered = true
                let ms = Int(Date().timeIntervalSince(asked) * 1000)
                switch result {
                case .success(let v): model.trace("draw: probe \(tag) answered in \(ms) ms: \(v)")
                case .failure(let e): model.trace("draw: probe \(tag) failed in \(ms) ms: \(e.localizedDescription)")
                }
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
            if !box.answered { model.trace("draw: probe \(tag) no answer in 3 s") }
        }
    }

    /// The reader's own moments (the backstop, the cover lifted): the open page's state.
    static func now(_ tag: String) {
        guard on, let c = current, let web = c.web else { return }
        c.parent.model.trace("draw: \(tag): " + ui(web))
        probe(web, tag, model: c.parent.model)
    }
#else
    static func now(_ tag: String) {}
#endif
}
