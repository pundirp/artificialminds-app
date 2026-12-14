import SwiftUI

#if targetEnvironment(macCatalyst)
/// The Mac's top bar, drawn by the app inside the window in place of the navigation bar.
///
/// With the Mac idiom, UIKit moves a navigation bar's items into the window's own toolbar. The CI accessibility dump
/// (run 49235745828) showed what that does to this app's bar: the title (a `.principal` item) is gone, Settings and
/// Search stand as two buttons with no names, and on Home neither shows. So on the Mac each screen hides its
/// navigation bar and draws this bar at its top: the leading items, the title in the middle of the window, and the
/// trailing items, all plain SwiftUI views that keep their names and identifiers.
struct MacBar<Leading: View, Title: View, Trailing: View>: View {
    @ViewBuilder var leading: () -> Leading
    @ViewBuilder var title: () -> Title
    @ViewBuilder var trailing: () -> Trailing

    /// The height of a Mac window's toolbar with its controls (a unified toolbar is about 52 points).
    static var height: CGFloat { 52 }

    var body: some View {
        ZStack {
            // The title keeps clear of the buttons at either side (three icons and their gaps at most).
            title().padding(.horizontal, 140)
            HStack(spacing: 18) {
                leading()
                Spacer(minLength: 0)
                trailing()
            }
        }
        .padding(.horizontal, 18)
        .frame(height: Self.height)
        .frame(maxWidth: .infinity)
        .background(Theme.paper)
        .buttonStyle(.plain)
        .foregroundStyle(Theme.ink)
    }
}

extension View {
    /// On the Mac: hides the navigation bar (whose items the Mac idiom would move into the window's toolbar) and
    /// puts `MacBar` at the top of the screen.
    func macBar<Leading: View, Title: View, Trailing: View>(
        @ViewBuilder leading: @escaping () -> Leading,
        @ViewBuilder title: @escaping () -> Title,
        @ViewBuilder trailing: @escaping () -> Trailing
    ) -> some View {
        self
            .toolbar(.hidden, for: .navigationBar)
            .safeAreaInset(edge: .top, spacing: 0) {
                MacBar(leading: leading, title: title, trailing: trailing)
            }
    }
}
#endif
