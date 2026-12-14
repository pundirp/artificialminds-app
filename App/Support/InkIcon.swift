import SwiftUI
import UIKit

/// Astra's ink icons (App/Resources/Assets.xcassets/Icons, template images from her 32, 64 and 128 px files),
/// drawn in a box of a set point size and tinted like text. They replace the system's symbols wherever the app draws
/// its own icon (sitting 13). Each drawing fills about 82 percent of its square, so a box of 24 points matches a
/// 17-point symbol.
struct InkIcon: View {
    var name: String
    var size: CGFloat = 24
    init(_ name: String, size: CGFloat = 24) { self.name = name; self.size = size }
    var body: some View {
        Image(name)
            .renderingMode(.template)
            .resizable()
            .interpolation(.high)
            .aspectRatio(contentMode: .fit)
            .frame(width: size, height: size)
            .accessibilityHidden(true)      // the control around it carries the name
    }

    /// For the places UIKit draws at the image's own size (the tab bar, menus): the icon drawn once at `size` points
    /// from its largest file, as a template, so the bar tints it.
    /// The icon drawn once in a fixed colour, as an original image the bars do not tint (the sidebar's unselected rows).
    static func uiImage(_ name: String, size: CGFloat, colour: UIColor) -> UIImage {
        let t = uiImage(name, size: size)
        let r = UIGraphicsImageRenderer(size: CGSize(width: size, height: size))
        return r.image { _ in t.withTintColor(colour).draw(in: CGRect(x: 0, y: 0, width: size, height: size)) }
            .withRenderingMode(.alwaysOriginal)
    }

    static func uiImage(_ name: String, size: CGFloat) -> UIImage {
        guard let src = UIImage(named: name) else { return UIImage() }
        let r = UIGraphicsImageRenderer(size: CGSize(width: size, height: size))
        return r.image { _ in src.draw(in: CGRect(x: 0, y: 0, width: size, height: size)) }.withRenderingMode(.alwaysTemplate)
    }
}

/// A menu row with an ink icon.
struct InkLabel: View {
    var title: String
    var icon: String
    var body: some View {
        // A Mac menu draws an item's image at its own size, and the Mac's menu icons are 16 points; iPhone menus take 24.
        Label { Text(title) } icon: { Image(uiImage: InkIcon.uiImage(icon, size: Platform.isMac ? 16 : 24)) }
    }
}
