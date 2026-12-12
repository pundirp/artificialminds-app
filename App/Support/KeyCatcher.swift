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

        override func didMoveToWindow() {
            super.didMoveToWindow()
            guard window != nil else { return }
            #if DEBUG
            KeyView.watchKeyboard()
            #endif
            // Take the keys once the screen is up, unless a text field has them.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
                guard let self, self.window != nil else { return }
                if !(UIResponder.am_current is UITextField) { self.becomeFirstResponder() }
            }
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

        @objc private func onEscape() { escape?() }
        @objc private func onLeft() { left?() }
        @objc private func onRight() { right?() }
        @objc private func onPageDown() { page?(true) }
        @objc private func onPageUp() { page?(false) }
        @objc private func onLineDown() { line?(true) }
        @objc private func onLineUp() { line?(false) }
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
