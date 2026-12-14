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

        override func didMoveToWindow() {
            super.didMoveToWindow()
            guard window != nil else { return }
            // Take the keys once the screen is up, unless a text field has them.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
                guard let self, self.window != nil else { return }
                if !(UIResponder.am_current is UITextField) { self.becomeFirstResponder() }
            }
        }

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

        @objc private func onEscape() { escape?() }
        @objc private func onLeft() { left?() }
        @objc private func onRight() { right?() }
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
