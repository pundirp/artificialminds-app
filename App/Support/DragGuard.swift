import SwiftUI
import UIKit

/// Keeps a list in a sheet from opening the row under a finger that was scrolling it. A finger that rested a tenth of a
/// second on a row of Search and then scrolled still opened that row as it lifted (iPhone SE, run 51003513664).
///
/// It asks the list's own pan recogniser, so only a finger's drag counts. SwiftUI's scroll phase was asked before: after a
/// scroll that no finger made (Voice Control, a test's scroll to a row) it could go on saying that a finger holds the list,
/// and a tap in the next two seconds opened nothing. A tap on a list at rest always runs.
@MainActor
final class DragGuard {
    fileprivate weak var pan: UIPanGestureRecognizer?
    fileprivate var ended: CFTimeInterval = 0

    /// Runs a row's tap, unless the finger that lifts was scrolling the list.
    func tap(_ action: () -> Void) {
        // `-uiTestingOld DRAG`: as before the guard, so one run compares the two (Debug builds only).
        if !TestSwitch.old("DRAG") {
            if let pan, pan.state == .began || pan.state == .changed { return }
            // The same lift, told to the recogniser just before the row. No finger comes down and up again so soon.
            if CACurrentMediaTime() - ended < 0.15 { return }
        }
        action()
    }
}

extension View {
    /// On what stands inside the ScrollView whose rows run their taps through `drag`.
    func watchesDrags(_ drag: DragGuard) -> some View {
        background { PanWatch(drag: drag).frame(width: 1, height: 1).accessibilityHidden(true) }
    }
}

/// An empty view in the list's content that finds the scroll view around it.
private struct PanWatch: UIViewRepresentable {
    var drag: DragGuard

    func makeUIView(context: Context) -> Finder {
        let v = Finder()
        v.isUserInteractionEnabled = false
        v.isAccessibilityElement = false
        v.drag = drag
        return v
    }
    func updateUIView(_ v: Finder, context: Context) { v.drag = drag }
    static func dismantleUIView(_ v: Finder, coordinator: ()) { v.letGo() }

    final class Finder: UIView {
        weak var drag: DragGuard?
        private weak var pan: UIPanGestureRecognizer?

        override func didMoveToWindow() {
            super.didMoveToWindow()
            letGo()
            guard window != nil else { return }
            var up = superview
            while let v = up, !(v is UIScrollView) { up = v.superview }
            guard let list = up as? UIScrollView else { return }
            pan = list.panGestureRecognizer
            list.panGestureRecognizer.addTarget(self, action: #selector(panned(_:)))
            drag?.pan = list.panGestureRecognizer
        }

        func letGo() {
            pan?.removeTarget(self, action: #selector(panned(_:)))
            pan = nil
        }

        @objc private func panned(_ g: UIPanGestureRecognizer) {
            if g.state == .ended || g.state == .cancelled { drag?.ended = CACurrentMediaTime() }
        }
    }
}
