import SwiftUI
import UIKit

/// Room for the keyboard on a screen where the reader types, and none when there is no keyboard.
///
/// An iPad that is turned after its keyboard went away tells the app that a keyboard shows, with no height, at the foot
/// of the turned window. From then on SwiftUI keeps a third of every screen that opens free for a keyboard that is not
/// there, until one comes up again (344 points on an iPad 1376 by 1032: it seems to measure against the height from before
/// the turn). The lower part of Search and of the Menu was grey (Duet's third walk; iOS 27.3). While a keyboard is up SwiftUI's room is right, so these screens
/// take it then and at no other time. A screen with no field of its own never takes it: `.ignoresSafeArea(.keyboard)`.
private struct KeyboardRoom: ViewModifier {
    func body(content: Content) -> some View {
        content.ignoresSafeArea(Keyboard.shared.shown ? [] : .keyboard, edges: .bottom)
    }
}

extension View {
    /// The screen ends at the keyboard's top edge, and at its own foot when there is no keyboard.
    func roomForKeyboard() -> some View { modifier(KeyboardRoom()) }

    /// Tells how many points of the view's foot lie under the keyboard, for a screen that makes that room itself.
    func coveredByKeyboard(_ points: Binding<CGFloat>) -> some View { background { KeyboardCover(points: points) } }
}

/// Whether a keyboard stands at the foot of the app's window, by its own frame.
@Observable @MainActor final class Keyboard {
    static let shared = Keyboard()
    private(set) var shown = false
    /// Where the keyboard stands or is going, on the screen.
    @ObservationIgnored private(set) var frame = CGRect.null

    private init() {
        NotificationCenter.default.addObserver(forName: UIResponder.keyboardWillChangeFrameNotification, object: nil, queue: .main) { note in
            guard let frame = note.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else { return }
            MainActor.assumeIsolated { Keyboard.shared.goes(to: frame) }
        }
    }

    /// `frame`: where the keyboard will stand, on the screen. A keyboard that floats takes no room.
    private func goes(to frame: CGRect) {
        self.frame = frame
        let window = UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.keyWindow }.first
        let now: Bool
        if let window {
            let there = window.convert(frame, from: window.screen.coordinateSpace), seen = there.intersection(window.bounds)
            now = !seen.isNull && seen.height > 1 && there.maxY >= window.bounds.maxY - 1
        } else {
            now = frame.height > 1
        }
        if now != shown { withAnimation(.easeOut(duration: 0.25)) { shown = now } }
    }
}

/// Lies behind a view and measures the keyboard's cover in UIKit's own places: a sheet that the system lifts for the
/// keyboard is not laid out again, so it is also measured once the keyboard has come to rest.
private struct KeyboardCover: UIViewRepresentable {
    @Binding var points: CGFloat

    func makeUIView(context: Context) -> Probe {
        let v = Probe()
        v.isUserInteractionEnabled = false
        v.told = { new in
            guard abs(new - points) > 0.5 else { return }
            withAnimation(.easeOut(duration: 0.25)) { points = new }
        }
        return v
    }
    func updateUIView(_ v: Probe, context: Context) {}

    final class Probe: UIView {
        var told: (CGFloat) -> Void = { _ in }

        override init(frame: CGRect) {
            super.init(frame: frame)
            _ = Keyboard.shared
            for name in [UIResponder.keyboardWillChangeFrameNotification, UIResponder.keyboardDidChangeFrameNotification,
                         UIResponder.keyboardDidHideNotification] {
                NotificationCenter.default.addObserver(self, selector: #selector(measureSoon), name: name, object: nil)
            }
        }
        required init?(coder: NSCoder) { nil }

        override func layoutSubviews() { super.layoutSubviews(); measureSoon() }

        /// After `Keyboard` has heard the same news.
        @objc private func measureSoon() { DispatchQueue.main.async { [weak self] in self?.measure() } }

        private func measure() {
            guard let window else { return }
            isAccessibilityElement = true; accessibilityIdentifier = "h21-probe"; accessibilityTraits = .staticText
            accessibilityLabel = "shown \(Keyboard.shared.shown) keys \(Keyboard.shared.frame) window \(window.bounds) bounds \(bounds) here \(convert(bounds, to: nil)) keys here \(convert(Keyboard.shared.frame, from: window.screen.coordinateSpace))"
            let keys = Keyboard.shared
            guard keys.shown, !keys.frame.isNull else { return told(0) }
            let there = convert(keys.frame, from: window.screen.coordinateSpace)
            told(max(0, min(bounds.height, bounds.maxY - there.minY)))
        }
    }
}
