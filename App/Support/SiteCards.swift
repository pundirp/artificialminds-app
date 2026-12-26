import SwiftUI
import AMCore

/// The website's card look of 11 December 2026 (sitting 13), with its own values: a white card with a 1-point border
/// #d9d0cc and 13-point corners; the drawing on a pale tile #fdf5f3 with 8-point corners. From menu-short.css
/// (`#site-menu .m2-art`) and the experiment pages' `.expnav.xv .xc`. One CSS rem is taken as 16 points.
enum SiteCard {
    static let border = Color(hex: 0xD9D0CC)
    static let tile = Color(hex: 0xFDF5F3)
    static let corner: CGFloat = 13
    static let tileCorner: CGFloat = 8

    /// The drawing the website's cards use for a piece: the one of its menu, with its white parts filled in, for an article
    /// and everywhere, and the carved "-card" copy of the sketch for an experiment.
    static func drawing(for p: Piece) -> URL? {
        switch p.kind {
        case .experiment:
            guard let u = p.card?.url, u.pathExtension == "webp" else { return p.card?.url }
            return URL(string: u.absoluteString.replacingOccurrences(of: ".webp", with: "-card.webp"))
        default:
            return URL(string: "https://artificial-minds.org/img/" + (filled[p.id].map { "carved/\($0)-carved.webp" } ?? "menu/p\(p.id).webp"))
        }
    }

    private static let filled = [
        "1": "01-stillpoint-knot-trimmed-700", "2a": "10-feel-search-me-g20-700", "2b": "hero-cutter-white-trimmed-740",
        "3": "24-toddler-boy-and-robot-700", "4": "11-writing-ink-hands-700", "5": "14-mind-brain-ink-700",
        "6a": "16-aldous-finch-manor-700", "6b": "f3d0c8c8af4f9039", "7": "17-canon-reader-trimmed-700",
        "8": "25-truck-drawing-700", "9": "26-folding-arm-shirt-700", "10": "27-lora-camera-700",
    ]
}

extension View {
    /// The look of a card, which takes a finger anywhere in it.
    func siteCard() -> some View { siteCardLook().contentShape(RoundedRectangle(cornerRadius: SiteCard.corner)) }

    /// The look alone, for a card that holds things to touch, such as the search field.
    func siteCardLook() -> some View {
        self
            .background(RoundedRectangle(cornerRadius: SiteCard.corner).fill(Color.white))
            .overlay(RoundedRectangle(cornerRadius: SiteCard.corner).strokeBorder(SiteCard.border, lineWidth: 1).allowsHitTesting(false))
    }
}
