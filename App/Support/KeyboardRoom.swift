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
}

/// For a sheet that has no field and is as tall as what it holds: its host leaves the keyboard out of its room altogether. With
/// `.ignoresSafeArea(.keyboard)` alone the words stand right, and the sheet's height still counts the keyboard that is not there: on an
/// iPad turned after a search, Settings had 165 to 210 points of empty paper under its last row.
struct NoKeyboardInSheet: UIViewControllerRepresentable {
    final class Finder: UIViewController {
        override func didMove(toParent parent: UIViewController?) {
            super.didMove(toParent: parent)
            (parent as? UIHostingController<AnyView>)?.safeAreaRegions = .container
        }
    }
    func makeUIViewController(context: Context) -> Finder { Finder() }
    func updateUIViewController(_ finder: Finder, context: Context) {}
}

/// Whether a keyboard stands at the foot of the app's window, by its own frame.
@Observable @MainActor final class Keyboard {
    static let shared = Keyboard()
    private(set) var shown = false

    private init() {
        NotificationCenter.default.addObserver(forName: UIResponder.keyboardWillChangeFrameNotification, object: nil, queue: .main) { note in
            guard let frame = note.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else { return }
            MainActor.assumeIsolated { Keyboard.shared.goes(to: frame) }
        }
    }

    /// `frame`: where the keyboard will stand, on the screen. A keyboard that floats takes no room.
    private func goes(to frame: CGRect) {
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
