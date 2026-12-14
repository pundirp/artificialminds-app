#if targetEnvironment(macCatalyst)
import UIKit

/// The Mac's menu bar, where SwiftUI's `Commands` cannot reach it: the system's Find group goes from Edit, since the
/// app's Search (Go menu, App/Mac/MacCommands.swift) takes Command-F, and Find would only search inside a page.
///
/// UNCHECKED (Mac): that UIKit asks this delegate to build the menu when SwiftUI owns the app's lifecycle. If it does
/// not, Edit keeps Find, whose Command-F is enabled only while a page's text has the focus.
final class MacAppDelegate: UIResponder, UIApplicationDelegate {
    override func buildMenu(with builder: UIMenuBuilder) {
        super.buildMenu(with: builder)
        guard builder.system == .main else { return }
        builder.remove(menu: .find)
    }
}
#endif
