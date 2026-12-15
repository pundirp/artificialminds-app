import SwiftUI
import UIKit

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
    /// The picture viewer's zoom on the Mac (Command-+, Command-- and Command-0 for the whole picture, as Preview and
    /// Photos have them): +1 in, -1 out, 0 back. Nil everywhere else, so the iPad's keys are unchanged.
    var zoom: ((_ step: Int) -> Void)? = nil

    func makeUIView(context: Context) -> KeyView {
        let v = KeyView()
        v.isUserInteractionEnabled = false
        v.isAccessibilityElement = false
        return v
    }

    func updateUIView(_ v: KeyView, context: Context) {
        v.escape = escape; v.left = left; v.right = right; v.page = page; v.line = line; v.zoom = zoom
    }

    final class KeyView: UIView {
        var escape: (() -> Void)?
        var left: (() -> Void)?
        var right: (() -> Void)?
        var page: ((Bool) -> Void)?
        var line: ((Bool) -> Void)?
        var zoom: ((Int) -> Void)?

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
            var top = window.rootViewController
            while let p = top?.presentedViewController, !p.isBeingDismissed { top = p }
            guard let topView = top?.view, isDescendant(of: topView) else { return }
            // Only from nothing, or from a plain view or controller of this same screen (a button's tap, the hosting
            // view): never from a text being edited, nor from a menu or anything else outside this screen.
            if let r = UIResponder.am_current, !(r is UIWindow || r is UIApplication) {
                if r is UITextField || r is UITextView || r is UIKeyInput { return }
                if let v = r as? UIView {
                    guard v.window === window, v.isDescendant(of: topView) else { return }
                } else if let c = r as? UIViewController {
                    guard let cv = c.viewIfLoaded, cv.window === window, cv.isDescendant(of: topView) else { return }
                } else { return }
            }
            becomeFirstResponder()
        }

        // MARK: Keys that arrive as presses
        //
        // A key command is matched by UIKit before the press reaches a view. Should one not be matched (the simulator's
        // synthesized keys, a key the system takes first), the press itself still comes here: the same action runs once.
        private var lastFired: [String: CFTimeInterval] = [:]
        private func fired(_ kind: String) { lastFired[kind] = CACurrentMediaTime() }

        override func pressesBegan(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
            var handled = false
            for press in presses {
                guard let key = press.key else { continue }
                #if DEBUG
                KeyView.report?("key arrived: code \(key.keyCode.rawValue) \"\(key.charactersIgnoringModifiers.unicodeScalars.map { String($0.value, radix: 16) }.joined(separator: " "))\" modifiers \(key.modifierFlags.rawValue)")
                #endif
                let kind: String?
                let action: (() -> Void)?
                let mods = key.modifierFlags.intersection([.command, .alternate, .control])
                switch key.keyCode {
                case .keyboardEscape: kind = "escape"; action = escape
                case .keyboardLeftArrow: kind = "left"; action = left
                case .keyboardRightArrow: kind = "right"; action = right
                // Command-[ is the reader's other Back (its key command, matched only for real keys).
                case .keyboardOpenBracket where mods == .command && page != nil: kind = "escape"; action = escape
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
            if zoom != nil {
                // "=" is the key that carries "+"; both are offered, as Mac apps do.
                out.append(command("+", #selector(onZoomIn), .command))
                out.append(command("=", #selector(onZoomIn), .command))
                out.append(command("-", #selector(onZoomOut), .command))
                out.append(command("0", #selector(onZoomReset), .command))
            }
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
            escape?()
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
        @objc private func onZoomIn() { zoom?(1) }
        @objc private func onZoomOut() { zoom?(-1) }
        @objc private func onZoomReset() { zoom?(0) }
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
