import SwiftUI
import UIKit
import UIKit.UIGestureRecognizerSubclass

/// Keeps a list in a sheet from opening the row under a finger that was scrolling it. A finger that rested a tenth of a
/// second on a row of Search and then scrolled still opened that row as it lifted (iPhone SE, run 51003513664).
///
/// It asks the list's own pan recogniser, so only a finger's drag counts. SwiftUI's scroll phase was asked before: after a
/// scroll that no finger made (Voice Control, a test's scroll to a row) it could go on saying that a finger holds the list,
/// and a tap in the next two seconds opened nothing. A tap on a list at rest always runs.
///
/// A list that scrolls up and down has no pan for a finger that moves sideways, and the row under it opened as it lifted
/// (iPhone SE, run 51282167500). So each finger on the list is followed too, and one that has moved is no tap.
@MainActor
final class DragGuard {
    fileprivate weak var pan: UIPanGestureRecognizer?
    fileprivate var ended: CFTimeInterval = 0
    /// The finger on the list now has left the place it came down on.
    fileprivate var moved = false
    /// How many times a finger has come down on the list.
    fileprivate(set) var touches = 0

    /// A list that still glides after a flick stands still where it is. Asked to go somewhere while it glides, it glides on from where it was.
    func stopTheGlide() {
        guard let list = pan?.view as? UIScrollView, list.isDecelerating else { return }
        list.setContentOffset(list.contentOffset, animated: false)
    }

    /// Runs a row's tap, unless the finger that lifts was scrolling the list.
    func tap(_ action: () -> Void) {
        // `-uiTestingOld DRAG`: as before the guard, so one run compares the two (Debug builds only).
        if !TestSwitch.old("DRAG") {
            if let pan, pan.state == .began || pan.state == .changed { return }
            if moved { return }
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
        private lazy var ear = FingerEar()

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
            ear.drag = drag
            list.addGestureRecognizer(ear)
        }

        func letGo() {
            pan?.removeTarget(self, action: #selector(panned(_:)))
            pan = nil
            ear.view?.removeGestureRecognizer(ear)
        }

        @objc private func panned(_ g: UIPanGestureRecognizer) {
            if g.state == .ended || g.state == .cancelled { drag?.ended = CACurrentMediaTime() }
        }
    }
}

/// Follows the finger on a list and takes nothing from it: it never recognises, and stops no other recogniser.
private final class FingerEar: UIGestureRecognizer {
    /// How far a finger may slip and still tap.
    private static let slip: CGFloat = 12
    weak var drag: DragGuard?
    private var start = CGPoint.zero

    init() {
        super.init(target: nil, action: nil)
        cancelsTouchesInView = false
        delaysTouchesEnded = false
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
        guard let t = touches.first, numberOfTouches == touches.count else { return }
        start = t.location(in: nil)
        drag?.moved = false
        drag?.touches += 1
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) {
        guard let p = touches.first?.location(in: nil) else { return }
        if hypot(p.x - start.x, p.y - start.y) > Self.slip { drag?.moved = true }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) { lifted() }
    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) { lifted() }

    /// The row hears of the same lift just before or just after this.
    private func lifted() {
        if drag?.moved == true { drag?.ended = CACurrentMediaTime() }
        drag?.moved = false
        state = .failed
    }

    override func canPrevent(_ other: UIGestureRecognizer) -> Bool { false }
    override func canBePrevented(by other: UIGestureRecognizer) -> Bool { false }
}
