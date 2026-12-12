import SwiftUI
import UIKit

/// Hardware keys for a screen that has no text field taking them: a hidden view that becomes first responder and
/// answers UIKit key commands (Escape, the arrow keys). SwiftUI's keyboard shortcuts on buttons did not fire inside a
/// full-screen cover on the iPad simulator (fix-shell CI run 48906633311), so the viewer and the sheets carry this too.
struct KeyCatcher: UIViewRepresentable {
    var escape: (() -> Void)?
    var left: (() -> Void)?
    var right: (() -> Void)?

    func makeUIView(context: Context) -> KeyView {
        let v = KeyView()
        v.isUserInteractionEnabled = false
        v.isAccessibilityElement = false
        return v
    }

    func updateUIView(_ v: KeyView, context: Context) {
        v.escape = escape; v.left = left; v.right = right
    }

    final class KeyView: UIView {
        var escape: (() -> Void)?
        var left: (() -> Void)?
        var right: (() -> Void)?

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
            return out
        }

        private func command(_ input: String, _ action: Selector) -> UIKeyCommand {
            let c = UIKeyCommand(input: input, modifierFlags: [], action: action)
            c.wantsPriorityOverSystemBehavior = true
            return c
        }

        @objc private func onEscape() { escape?() }
        @objc private func onLeft() { left?() }
        @objc private func onRight() { right?() }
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
