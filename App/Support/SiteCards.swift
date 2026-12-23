import SwiftUI
import AMCore

/// The website's card look of 11 December 2026 (sitting 13), with its own values: a white card with a 1-point border
/// #d9d0cc and 13-point corners; the drawing on a pale tile #fdf5f3 with 8-point corners. From menu-short.css
/// (`#site-menu .m2-art`) and the experiment pages' `.expnav.xv .xc`. One CSS rem is taken as 16 points.
enum SiteCard {
    static let border = Color(hex: 0xD9D0CC)
    static let tile = Color(hex: 0xFDF5F3)
    /// The ground of the open article's drawing in the menu: the ink at 5 percent over the paper.
    static let here = Color(hex: 0xF3F3F3)
    static let corner: CGFloat = 13
    static let tileCorner: CGFloat = 8

    /// The drawing the website's cards use for a piece: the menu's drawing (img/menu/p<id>.webp) for an essay, the
    /// carved "-card" copy of the sketch for an experiment.
    static func drawing(for p: Piece) -> URL? {
        switch p.kind {
        case .experiment:
            guard let u = p.card?.url, u.pathExtension == "webp" else { return p.card?.url }
            return URL(string: u.absoluteString.replacingOccurrences(of: ".webp", with: "-card.webp"))
        default:
            return URL(string: "https://artificial-minds.org/img/menu/p\(p.id).webp")
        }
    }
}

extension View {
    func siteCard(here: Bool = false) -> some View {
        self
            .background(RoundedRectangle(cornerRadius: SiteCard.corner).fill(Color.white))
            .overlay(RoundedRectangle(cornerRadius: SiteCard.corner)
                .strokeBorder(here ? Color(hex: 0x8F8380) : SiteCard.border, lineWidth: here ? 1.5 : 1))
            .contentShape(RoundedRectangle(cornerRadius: SiteCard.corner))
    }
}

/// The menu's short card (Previous, Read next): the drawing on its tile at the left (4.4 × 3 rem, the drawing 3.7 rem
/// wide), the title at the right; padding .3 rem, gap .8 rem.
struct ArticleCard: View {
    var piece: Piece
    var label: String? = nil
    var body: some View {
        HStack(spacing: 13) {
            ZStack {
                RoundedRectangle(cornerRadius: SiteCard.tileCorner).fill(SiteCard.tile)
                StoredImage(url: SiteCard.drawing(for: piece), tint: .clear, contentMode: .fit, alt: "", fallback: piece.card?.url)
                    .frame(width: 59, height: 44)
            }
            .frame(width: 70, height: 48)
            .accessibilityHidden(true)
            Text(piece.title)
                .font(Theme.serif(18))
                .lineSpacing(2)
                .foregroundStyle(Theme.ink)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(5)
        .frame(minHeight: 58)
        .siteCard()
    }
}
