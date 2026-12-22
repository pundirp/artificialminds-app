import SwiftUI
import UIKit

/// Keeps a list in a sheet from opening the row under a finger that was scrolling it. A finger that rested a tenth of a
/// second on a row of Search and then scrolled still opened that row as it lifted (iPhone SE, run 51003513664).
/// A plain box: noting a drag draws nothing.
@MainActor
final class DragGuard {
    fileprivate var held = false
    fileprivate var moved: CFTimeInterval = 0
    fileprivate var ended: CFTimeInterval = 0

    /// Runs a row's tap, unless the finger was scrolling the list.
    func tap(_ action: () -> Void) {
        // `-uiTestingOld DRAG`: as before the guard, so one run compares the two (Debug builds only).
        if TestSwitch.old("DRAG") { action(); return }
        // VoiceOver and Switch Control press a row with no finger on it, also just after they scrolled the list.
        if !UIAccessibility.isVoiceOverRunning && !UIAccessibility.isSwitchControlRunning {
            let now = CACurrentMediaTime()
            if (held && now - moved < 2) || now - ended < 0.15 { return }
        }
        action()
    }
}

extension View {
    /// On the ScrollView whose rows run their taps through `drag`.
    func notesDrags(_ drag: DragGuard) -> some View {
        onScrollGeometryChange(for: CGFloat.self, of: { $0.contentOffset.y }) { _, _ in drag.moved = CACurrentMediaTime() }
            .onScrollPhaseChange { old, new in
                drag.held = new == .interacting
                if old == .interacting { drag.ended = CACurrentMediaTime() }
            }
    }
}
