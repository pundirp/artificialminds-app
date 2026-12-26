import SwiftUI
import WebKit

/// A swipe in from the left edge goes back, on an article and on an experiment, as the system's own back swipe does. The
/// reader is a layer over the tabs, so the system's swipe is not there.
///
/// It only listens: a tap, a scroll up or down and everything else that begins at the edge goes to the page. A finger that
/// lands in the first 30 points counts. From 16 points on, where the page's own things begin, the page is asked first what
/// lies under the finger: a table scrolled away from its start, a slider or a drawing moved by hand keeps the drag.
/// While the share menu or a sheet is up, the swipe is that one's: it closes the menu and leaves the page where it is.
struct EdgeBack: UIViewRepresentable {
    static let strip: CGFloat = 30
    /// The page's margin: nothing of the page begins before it.
    static let margin: CGFloat = 16
    var back: () -> Void

    func makeUIView(context: Context) -> Ear { Ear() }
    func updateUIView(_ v: Ear, context: Context) { v.back = back }
    static func dismantleUIView(_ v: Ear, coordinator: ()) { v.leave() }

    final class Ear: UIView, UIGestureRecognizerDelegate {
        var back: () -> Void = {}
        private lazy var pan: UIPanGestureRecognizer = {
            let p = UIPanGestureRecognizer(target: self, action: #selector(moved(_:)))
            p.maximumNumberOfTouches = 1
            p.delegate = self
            return p
        }()
        /// What the page said of the place under the finger; nil while its answer is on the way.
        private var pageKeeps: Bool?
        /// The finger has left after a swipe back, before the page's answer.
        private var waiting = false
        private var touch = 0

        override init(frame: CGRect) { super.init(frame: frame); isUserInteractionEnabled = false }
        required init?(coder: NSCoder) { nil }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            leave()
            guard window != nil else { return }
            // The view of the screen this one lies in: the page, its bar and the iPad's Contents column.
            var next: UIResponder? = self
            while let n = next, !(n is UIViewController) { next = n.next }
            (next as? UIViewController)?.view.addGestureRecognizer(pan)
        }

        func leave() { pan.view?.removeGestureRecognizer(pan) }

        func gestureRecognizer(_ g: UIGestureRecognizer, shouldReceive t: UITouch) -> Bool {
            guard let screen = g.view, TestSwitch.duet("edge") || (!SharePanel.isOpen && !hasSheet) else { return false }
            let x = t.location(in: screen).x
            guard x >= 0, x <= EdgeBack.strip else { return false }
            touch += 1
            waiting = false
            pageKeeps = false
            guard x > EdgeBack.margin, let web = page(over: t.view) else { return true }
            pageKeeps = nil
            let p = t.location(in: web), mine = touch
            web.evaluateJavaScript(Self.question(p), in: nil, in: .defaultClient) { [weak self] answer in
                guard let self, self.touch == mine else { return }
                self.pageKeeps = (try? answer.get()) as? Bool ?? false
                if self.waiting { self.waiting = false; if self.pageKeeps == false { self.back() } }
            }
            return true
        }

        /// Something stands over this screen.
        private var hasSheet: Bool {
            var next: UIResponder? = self
            while let n = next, !(n is UIViewController) { next = n.next }
            guard let up = (next as? UIViewController)?.presentedViewController else { return false }
            return !up.isBeingDismissed
        }

        override func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool {
            guard g === pan, let screen = g.view else { return true }
            let v = pan.velocity(in: screen)
            return v.x > 0 && v.x > abs(v.y)
        }

        /// Beside the page's own gestures, never beside the app's: a press on the logo stays a press.
        func gestureRecognizer(_ g: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool {
            page(over: other.view) != nil
        }

        @objc private func moved(_ g: UIPanGestureRecognizer) {
            guard g.state == .ended, let screen = g.view else { return }
            let t = g.translation(in: screen)
            guard t.x > 60, abs(t.y) < t.x else { return }
            switch pageKeeps {
            case .some(true): break
            case .some(false): back()
            case .none: waiting = true
            }
        }

        private func page(over view: UIView?) -> WKWebView? {
            var v = view
            while let here = v { if let web = here as? WKWebView { return web }; v = here.superview }
            return nil
        }

        /// Does something under this point move with a drag to the right?
        private static func question(_ p: CGPoint) -> String {
            """
            (function () {
              for (var e = document.elementFromPoint(\(Double(p.x)), \(Double(p.y))); e && e !== document.body; e = e.parentElement) {
                var s = getComputedStyle(e), t = s.touchAction || '';
                if (e.matches('input[type=range], [role=slider], [draggable=true]')) return true;
                if (t === 'none' || (t.indexOf('pan-y') >= 0 && t.indexOf('pan-x') < 0)) return true;
                if (e.scrollLeft > 0 && /auto|scroll/.test(s.overflowX)) return true;
              }
              return false;
            })()
            """
        }
    }
}
