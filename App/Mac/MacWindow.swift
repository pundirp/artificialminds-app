import SwiftUI
import UIKit
import AMCore

extension View {
    /// The Mac's window: its smallest size, its size on the first launch, and a title bar that leaves the title to the
    /// app's own bar. On the iPhone and the iPad, nothing.
    @ViewBuilder func macWindow() -> some View {
#if targetEnvironment(macCatalyst)
        self.background {
            MacWindowReader().frame(width: 0, height: 0).accessibilityHidden(true)
        }
#else
        self
#endif
    }
}

#if targetEnvironment(macCatalyst)
/// The window's size and title bar, set once its scene is known. A hidden view finds the scene from its window: UIKit's
/// `sizeRestrictions`, `titlebar` and `requestGeometryUpdate(.Mac)` are made for Mac Catalyst, while SwiftUI's
/// `defaultSize` and `windowResizability` are not known to act there.
enum MacWindow {
    /// The smallest window: Home's list beside its open card (600 points of content and more) with the sidebar, a
    /// picture viewer upright (its sideways layout starts under 600 points of height), and Settings' sheet whole.
    static let minimumSize = CGSize(width: 860, height: 620)
    /// The first window on a Mac: Home's columns (1000 points of content and more) beside the sidebar, on a 13-inch
    /// screen with room to spare. Later launches keep the size the reader left (the system restores the window).
    static let firstSize = CGSize(width: 1280, height: 860)
    private static let sizedKey = "macWindowSized"

    @MainActor private static var configured = Set<ObjectIdentifier>()

    @MainActor static func configure(_ scene: UIWindowScene) {
        guard configured.insert(ObjectIdentifier(scene)).inserted else { return }
        // The name the Window menu and Mission Control show.
        scene.title = Words.appName
        if let limits = scene.sizeRestrictions {
            limits.minimumSize = minimumSize
        }
        if let bar = scene.titlebar {
            // The app's own bar carries the title (the serif name on Home, the tab's name in small capitals), so the
            // title bar shows none, has no toolbar, and draws no line under itself: the app's hairline is the one line.
            bar.titleVisibility = .hidden
            bar.toolbar = nil
            bar.separatorStyle = .none
        }
        // Once per Mac: a window larger than Mac Catalyst's default, centred on the screen. Not every launch, since the
        // reader's own size should come back.
        let defaults = UserDefaults.standard
        guard !defaults.bool(forKey: sizedKey) else { return }
        defaults.set(true, forKey: sizedKey)
        // UNCHECKED (Mac): `screen.bounds` is the display in points, and `systemFrame` is in the same space with its
        // origin at the top left. If the window lands off centre, give only the size (origin .zero lets the system place it).
        let screen = scene.screen.bounds
        let width = min(firstSize.width, max(minimumSize.width, screen.width - 80))
        let height = min(firstSize.height, max(minimumSize.height, screen.height - 80))
        let frame = CGRect(x: ((screen.width - width) / 2).rounded(), y: ((screen.height - height) / 2).rounded(),
                           width: width, height: height)
        // After the window is up: a request made while the scene connects can be overridden by its first layout.
        DispatchQueue.main.async {
            scene.requestGeometryUpdate(UIWindowScene.GeometryPreferences.Mac(systemFrame: frame)) { _ in
                // Refused (the window is full screen, say): the system's size stands. Asked again on no later launch.
            }
        }
    }
}

/// A view of no size whose only work is to hand its window's scene to `MacWindow`.
struct MacWindowReader: UIViewRepresentable {
    func makeUIView(context: Context) -> SceneFinder {
        let v = SceneFinder()
        v.isUserInteractionEnabled = false
        v.isAccessibilityElement = false
        return v
    }

    func updateUIView(_ v: SceneFinder, context: Context) {}

    final class SceneFinder: UIView {
        override func didMoveToWindow() {
            super.didMoveToWindow()
            if let scene = window?.windowScene { MacWindow.configure(scene) }
        }
    }
}
#endif
