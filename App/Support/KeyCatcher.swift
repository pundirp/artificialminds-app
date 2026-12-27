import SwiftUI
import UIKit
import WebKit

/// Hardware keys for a screen that has no text field taking them: a hidden view that becomes first responder and
/// answers UIKit key commands (Escape, the arrow keys). SwiftUI's keyboard shortcuts on buttons did not fire inside a
/// full-screen cover on the iPad simulator (fix-shell CI run 48906633311), so the viewer and the sheets carry this too.
struct KeyCatcher: UIViewRepresentable {
    var escape: (() -> Void)?
    var left: (() -> Void)?
    var right: (() -> Void)?
    /// The reader's keys (B-19, sitting 14): a screen down or up (Space, Shift-Space, Page Down/Up), a line down or
    /// up (the down and up arrows), and Command-[ for Back.
    var page: ((_ down: Bool) -> Void)?
    var line: ((_ down: Bool) -> Void)?

    func makeUIView(context: Context) -> KeyView {
        let v = KeyView()
        v.isUserInteractionEnabled = false
        v.isAccessibilityElement = false
        return v
    }

    func updateUIView(_ v: KeyView, context: Context) {
        v.escape = escape; v.left = left; v.right = right; v.page = page; v.line = line
    }

    final class KeyView: UIView {
        var escape: (() -> Void)?
        var left: (() -> Void)?
        var right: (() -> Void)?
        var page: ((Bool) -> Void)?
        var line: ((Bool) -> Void)?

        override var canBecomeFirstResponder: Bool { true }

        /// No keyboard, ever, for this view (blind C retest R2-C-01: with this view holding the keys, a tap on "More"
        /// raised the software keyboard with no text field anywhere, and the viewer's picture shrank to make room).
        /// An empty input view of no height stands where the system would put its keyboard.
        private let noKeyboard: UIView = {
            let v = UIView(frame: .zero)
            v.autoresizingMask = []
            v.isUserInteractionEnabled = false
            return v
        }()
        override var inputView: UIView? { noKeyboard }
        override var inputAccessoryView: UIView? { nil }

        /// The timer that takes the keys back when nothing else should have them (see `reclaim`).
        private var keeper: Timer?

        override func didMoveToWindow() {
            super.didMoveToWindow()
            keeper?.invalidate(); keeper = nil
            guard window != nil else { resignIfHolding(); return }
            #if DEBUG
            KeyView.watchKeyboard()
            #endif
            // Take the keys once the screen is up, unless a text field has them.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in self?.reclaim() }
            // And take them back after a tap on a button, a menu or a note gave them to another view: the keys went to
            // whatever held them then, and the arrows and Escape did nothing (blind B-07, B-19, B retest: the right
            // arrow after "About this picture" left the picture as it was on both iPads).
            let t = Timer(timeInterval: 0.5, repeats: true) { [weak self] _ in
                MainActor.assumeIsolated { self?.reclaim() }
            }
            RunLoop.main.add(t, forMode: .common)
            keeper = t
        }

        private func resignIfHolding() { if isFirstResponder { _ = resignFirstResponder() } }

        /// Becomes first responder when the screen it sits on is the top one and no text is being edited.
        func reclaim() {
            guard let window, !isFirstResponder, !isHidden else { return }
            // Only on the screen at the top: never under a sheet, an alert, a share sheet or a menu presented over it.
            guard let topView = Self.topScreen(of: window)?.view, isDescendant(of: topView) else { return }
            // Only from nothing, or from a plain view or controller of this same screen (a button's tap, the hosting
            // view): never from a text being edited, nor from a menu or anything else outside this screen.
            if let r = UIResponder.am_current, !(r is UIWindow || r is UIApplication) {
                if r is UITextField || r is UITextView || r is UIKeyInput { return }
                // A page holds the keys (WebKit's own view, or the web view it passes the action up to): taken back only
                // once the page says no text is being edited in it. A text field in a page was never seen as one here:
                // on iOS 27 WebKit's view is not a UIKeyInput, so the keys were taken from The Mirror Search's
                // "One line" within half a second of its tap, and its keyboard went with them (owner, build 9, item 14).
                if let web = Self.webView(holding: r) {
                    guard web.window === window, web.isDescendant(of: topView) else { return }
                    takeFromPageUnlessEditing(web)
                    return
                }
                if let v = r as? UIView {
                    guard v.window === window, v.isDescendant(of: topView) else { return }
                } else if let c = r as? UIViewController {
                    guard let cv = c.viewIfLoaded, cv.window === window, cv.isDescendant(of: topView) else { return }
                } else { return }
            }
            becomeFirstResponder()
        }

        /// The web view that holds this responder: the responder itself, or the web view it sits in.
        static func webView(holding r: UIResponder) -> WKWebView? {
            var v = r as? UIView
            while let x = v {
                if let w = x as? WKWebView { return w }
                v = x.superview
            }
            return nil
        }

        /// True when the page's focused element takes typing: a text field of any kind, a text area, a menu, an editable
        /// region, or a frame (whose inside this cannot see). True too while words are selected: taken then, the selection and the
        /// system's menu with Copy went away within half a second (24 December 2026). Asked in the app's own script world, which the page cannot touch.
        static let editingScript = """
        (function () {
          var s = getSelection();
          if (s && !s.isCollapsed) return true;
          var e = document.activeElement;
          if (!e || e === document.body || e === document.documentElement) return false;
          if (e.isContentEditable) return true;
          var t = e.tagName;
          if (t === 'TEXTAREA' || t === 'SELECT' || t === 'IFRAME') return true;
          if (t !== 'INPUT') return false;
          var y = (e.getAttribute('type') || 'text').toLowerCase();
          return ['button', 'submit', 'reset', 'checkbox', 'radio', 'range', 'color', 'file', 'image', 'hidden'].indexOf(y) < 0;
        })()
        """

        /// One question to the page at a time.
        private var asking = false

        /// The keys come back from a page only when nothing in it is being edited or selected: Escape and the arrows then work
        /// again after a tap on a page's words or buttons, and a page's text field keeps its keyboard for as long as it
        /// has the focus. When the field loses the focus, WebKit puts its keyboard away and the keys come back here at
        /// the next turn, with no keyboard (this view's input view is empty).
        private func takeFromPageUnlessEditing(_ web: WKWebView) {
            guard !asking else { return }
            asking = true
            web.evaluateJavaScript(Self.editingScript, in: nil, in: .defaultClient) { [weak self] result in
                MainActor.assumeIsolated {
                    guard let self else { return }
                    self.asking = false
                    // No answer (a page still loading, a script error): a field may be in use, so the keys stay there.
                    guard case .success(let value) = result, let editing = value as? Bool else { return }
                    if editing { return }
                    // Still the same state: the page still holds the keys, and this screen is still the top one.
                    guard let window = self.window, !self.isFirstResponder, !self.isHidden,
                          let now = UIResponder.am_current, Self.webView(holding: now) === web else { return }
                    guard let topView = Self.topScreen(of: window)?.view, self.isDescendant(of: topView) else { return }
                    #if DEBUG
                    KeyView.report?("keys taken back from the page (nothing edited there)")
                    #endif
                    self.becomeFirstResponder()
                }
            }
        }

        // MARK: One Escape closes one thing
        //
        // A sheet or the share panel leaves the keys with the view that had them, in the screen under it. That screen took
        // Escape for its own and left, and the panel went with it (Duet's walk 8, 27 December 2026). So every way that Escape
        // comes in asks here first.

        /// The screen on top. One that is leaving does not count.
        private static func topScreen(of window: UIWindow) -> UIViewController? {
            var top = window.rootViewController
            while let p = top?.presentedViewController, !p.isBeingDismissed { top = p }
            return top
        }

        private static func holder(in view: UIView) -> KeyView? {
            if let v = view as? KeyView { return v }
            for v in view.subviews { if let found = holder(in: v) { return found } }
            return nil
        }

        private static var handedOver: CFTimeInterval = 0

        /// Escape came to `view`. When another screen stands over it, that one closes, and the answer is true: the key is used.
        static func closesWhatStandsOver(_ view: UIView) -> Bool {
            guard let window = view.window, let top = topScreen(of: window), let topView = top.viewIfLoaded else { return false }
            // One press can come by two ways, as to the reader.
            if view.isDescendant(of: topView) { return CACurrentMediaTime() - handedOver < 0.4 }
            handedOver = CACurrentMediaTime()
            #if DEBUG
            report?("key escape is for the screen on top")
            #endif
            if let catcher = holder(in: topView) { catcher.escape?() }
            else if !(top is UIAlertController) { top.dismiss(animated: true) }      // the system's own: its share sheet, a menu
            return true
        }

        /// Escape that came to no view: the screen on top has it.
        static func escapeOnTop() {
            let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
            guard let scene = scenes.first(where: { $0.activationState == .foregroundActive }) ?? scenes.first,
                  let window = scene.keyWindow ?? scene.windows.first, let view = topScreen(of: window)?.viewIfLoaded else { return }
            holder(in: view)?.closeOne()
        }

        private func closeOne() { if !Self.closesWhatStandsOver(self) { escape?() } }

        // MARK: Keys that arrive as presses
        //
        // A key command is matched by UIKit before the press reaches a view. Should one not be matched (the simulator's
        // synthesized keys, a key the system takes first), the press itself still comes here: the same action runs once.
        private var lastFired: [String: CFTimeInterval] = [:]
        private func fired(_ kind: String) { lastFired[kind] = CACurrentMediaTime() }

        override func pressesBegan(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
            var handled = false
            let close: (() -> Void)? = escape == nil ? nil : { [weak self] in self?.closeOne() }
            for press in presses {
                guard let key = press.key else { continue }
                #if DEBUG
                KeyView.report?("key arrived: code \(key.keyCode.rawValue) \"\(key.charactersIgnoringModifiers.unicodeScalars.map { String($0.value, radix: 16) }.joined(separator: " "))\" modifiers \(key.modifierFlags.rawValue)")
                #endif
                let kind: String?
                let action: (() -> Void)?
                let mods = key.modifierFlags.intersection([.command, .alternate, .control])
                switch key.keyCode {
                case .keyboardEscape: kind = "escape"; action = close
                case .keyboardLeftArrow: kind = "left"; action = left
                case .keyboardRightArrow: kind = "right"; action = right
                // Command-[ is the reader's other Back (its key command, matched only for real keys).
                case .keyboardOpenBracket where mods == .command && page != nil: kind = "escape"; action = close
                default: kind = nil; action = nil
                }
                if let kind, let action, mods.isEmpty || key.keyCode == .keyboardOpenBracket {
                    handled = true
                    DispatchQueue.main.async { [weak self] in
                        guard let self else { return }
                        // Run only if the key command did not already run for this press.
                        if CACurrentMediaTime() - (self.lastFired[kind] ?? 0) > 0.25 {
                            #if DEBUG
                            KeyView.report?("key \(kind) handled from the press")
                            #endif
                            self.fired(kind); action()
                        }
                    }
                }
            }
            if !handled { super.pressesBegan(presses, with: event) }
        }

        #if DEBUG
        /// UI tests only: what holds the keys when a keyboard is about to show (R2-C-01's cause), read by the tests
        /// through the app's trace.
        static var watching = false
        static var report: ((String) -> Void)?
        static func watchKeyboard() {
            guard TestSwitch.uiTesting, !watching else { return }
            watching = true
            NotificationCenter.default.addObserver(forName: UIResponder.keyboardWillShowNotification, object: nil, queue: .main) { n in
                let h = (n.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect)?.height ?? -1
                MainActor.assumeIsolated {
                    let r = UIResponder.am_current.map { String(describing: type(of: $0)) } ?? "none"
                    report?("keyboard will show, height \(Int(h)), first responder \(r)")
                }
            }
        }
        #endif

        override var keyCommands: [UIKeyCommand]? {
            var out: [UIKeyCommand] = []
            if escape != nil { out.append(command(UIKeyCommand.inputEscape, #selector(onEscape))) }
            if left != nil { out.append(command(UIKeyCommand.inputLeftArrow, #selector(onLeft))) }
            if right != nil { out.append(command(UIKeyCommand.inputRightArrow, #selector(onRight))) }
            if page != nil {
                out.append(command(" ", #selector(onPageDown)))
                out.append(command(" ", #selector(onPageUp), .shift))
                out.append(command(UIKeyCommand.inputPageDown, #selector(onPageDown)))
                out.append(command(UIKeyCommand.inputPageUp, #selector(onPageUp)))
            }
            if line != nil {
                out.append(command(UIKeyCommand.inputDownArrow, #selector(onLineDown)))
                out.append(command(UIKeyCommand.inputUpArrow, #selector(onLineUp)))
            }
            if escape != nil && page != nil { out.append(command("[", #selector(onEscape), .command)) }
            return out
        }

        private func command(_ input: String, _ action: Selector, _ flags: UIKeyModifierFlags = []) -> UIKeyCommand {
            let c = UIKeyCommand(input: input, modifierFlags: flags, action: action)
            c.wantsPriorityOverSystemBehavior = true
            return c
        }

        @objc private func onEscape() {
            fired("escape")
            #if DEBUG
            KeyView.report?("key escape handled by its key command")
            #endif
            closeOne()
        }
        @objc private func onLeft() { fired("left"); left?() }
        @objc private func onRight() {
            fired("right")
            #if DEBUG
            KeyView.report?("key right handled by its key command")
            #endif
            right?()
        }
        @objc private func onPageDown() { page?(true) }
        @objc private func onPageUp() { page?(false) }
        @objc private func onLineDown() { line?(true) }
        @objc private func onLineUp() { line?(false) }
    }
}

extension View {
    /// Escape closes this sheet or panel, and nothing under it.
    func closesOnEscape(_ close: @escaping () -> Void) -> some View {
        background { KeyCatcher(escape: close).frame(width: 1, height: 1).accessibilityHidden(true) }
    }
}

extension UIResponder {
    private static weak var found: UIResponder?
    /// The current first responder, found by sending an action to nil.
    static var am_current: UIResponder? {
        found = nil
        UIApplication.shared.sendAction(#selector(am_find), to: nil, from: nil, for: nil)
        return found
    }
    @objc private func am_find() { UIResponder.found = self }
}
