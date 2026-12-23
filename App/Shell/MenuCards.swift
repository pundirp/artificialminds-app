import SwiftUI
import UIKit
import AMCore

/// The Menu's twelve articles as the website's menu shows them (its `#am-mini .amv-list`): white cards with a thin border,
/// the drawing on a pink ground, the number and the title under it. The open article's drawing stands on grey, and its
/// number is black like the others (the owner, 23 December 2026). Two cards in a row on a phone, as on the website's.
struct MenuCards: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dynamicTypeSize) private var size
    var pages: [Piece]
    var current: String?
    /// The width the cards share.
    var width: CGFloat
    var drag: DragGuard
    /// Where the open article's card ends, in the space "menu-list".
    var currentFoot: (CGFloat) -> Void
    var select: (URL) -> Void

    var body: some View {
        let look = MenuCardLook(width: width, size: size, titles: pages.map(\.title))
        VStack(spacing: look.gap) {
            ForEach(Array(stride(from: 0, to: pages.count, by: look.columns)), id: \.self) { first in
                // Every card is as tall as the tallest of its row.
                HStack(alignment: .top, spacing: look.gap) {
                    ForEach(first..<(first + look.columns), id: \.self) { index in
                        if index < pages.count { card(pages[index], index + 1, look).id(pages[index].id) }
                        else { Color.clear.frame(maxWidth: .infinity, maxHeight: 0) }
                    }
                }.fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func card(_ page: Piece, _ number: Int, _ look: MenuCardLook) -> some View {
        let active = current == page.id
        let count = Text(String(number)).font(Theme.serif(look.numberSize).monospacedDigit()).lineLimit(1).fixedSize()
        let title = Text(name(page, look)).font(Theme.serif(look.titleSize)).lineSpacing(look.lineSpacing)
            .multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
        return Button { drag.tap { select(page.url) } } label: {
            VStack(alignment: .leading, spacing: look.under) {
                drawing(page, active, look)
                if look.stacked {
                    VStack(alignment: .leading, spacing: 0) { count; title }.padding(.horizontal, look.columnGap)
                } else {
                    HStack(alignment: .firstTextBaseline, spacing: look.columnGap) {
                        count.frame(width: look.numberWidth, alignment: .trailing)
                        title
                    }
                }
            }
            .foregroundStyle(Theme.ink)
            .padding(.horizontal, look.side).padding(.top, look.top).padding(.bottom, look.bottom)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .siteCard()
        }
        .accessibilityLabel(Text("\(number), \(page.title)"))
        .accessibilityAddTraits(active ? .isSelected : []).accessibilityIdentifier("tile-" + page.id)
        .onGeometryChange(for: CGFloat.self) { $0.frame(in: .named("menu-list")).maxY } action: { if active { currentFoot($0) } }
    }

    /// The website's drawing with its white parts filled in, as its menu has it. An article that has none here shows the
    /// index's picture, whose white sheet takes the ground's color.
    private func drawing(_ page: Piece, _ active: Bool, _ look: MenuCardLook) -> some View {
        let filled = Self.filled[page.id].flatMap { URL(string: "https://artificial-minds.org/img/carved/\($0)-carved.webp") }
        return (active ? SiteCard.here : SiteCard.tile)
            .aspectRatio(3 / 2, contentMode: .fit)
            .overlay {
                StoredImage(url: filled ?? page.listPicture?.url, tint: .clear, contentMode: .fit, alt: "", fallback: page.listPicture?.url)
                    .blendMode(filled == nil ? .multiply : .normal)
                    .padding(.horizontal, look.inset).padding(.top, look.inset).padding(.bottom, look.inset * 0.78)
            }
            .compositingGroup()
            .clipShape(RoundedRectangle(cornerRadius: SiteCard.tileCorner))
            .accessibilityHidden(true)
    }

    /// On a wide list the second part of titles 7 and 12 has a line of its own, on a phone it runs on, as on the website.
    private func name(_ page: Piece, _ look: MenuCardLook) -> String {
        guard look.wide, let lines = model.homeArt.card(for: page.url)?.closed, lines.count > 1,
              lines.joined(separator: " ") == page.title else { return page.title }
        return lines.joined(separator: "\n")
    }

    private static let filled = [
        "1": "01-stillpoint-knot-trimmed-700", "2a": "10-feel-search-me-g20-700", "2b": "hero-cutter-white-trimmed-740",
        "3": "24-toddler-boy-and-robot-700", "4": "11-writing-ink-hands-700", "5": "14-mind-brain-ink-700",
        "6a": "16-aldous-finch-manor-700", "6b": "f3d0c8c8af4f9039", "7": "17-canon-reader-trimmed-700",
        "8": "25-truck-drawing-700", "9": "26-folding-arm-shirt-700", "10": "27-lora-camera-700",
    ]
}

/// The website's measures for these cards, on a phone (its page up to 560 points wide) and on a wide list, and how many
/// cards stand in a row: as many as fit at the website's width (three on an iPad's sheet), and fewer where the longest word of a title would break.
@MainActor
struct MenuCardLook {
    var wide: Bool
    var columns: Int
    /// The number over the title: even one card in a row is too narrow for both in one line.
    var stacked: Bool
    var gap, side, top, bottom, under, inset, numberSize, titleSize, numberWidth, columnGap, lineSpacing: CGFloat

    init(width: CGFloat, size: DynamicTypeSize, titles: [String]) {
        wide = width > 528
        // The website's own letter height at these widths: on a phone, on a page as wide as an iPad's sheet, and wider.
        let rem: CGFloat = width > 730 ? 19 : wide ? 17.5 : 17
        let gap: CGFloat = rem * (wide ? 0.9 : 0.7), side: CGFloat = rem * (wide ? 0.4 : 0.3), columnGap = rem * (wide ? 0.35 : 0.3)
        top = rem * 0.4; bottom = rem * 0.5; under = rem * 0.5; inset = rem * 0.45
        numberSize = rem; titleSize = rem * 0.82
        let traits = UITraitCollection(preferredContentSizeCategory: PlainSearchField.category(size))
        let scale = UIFontMetrics(forTextStyle: .body).scaledValue(for: 100, compatibleWith: traits) / 100
        let numberWidth = rem * (wide ? 1.2 : 1.1) * scale
        let font = UIFont(name: "Iowan Old Style", size: titleSize * scale) ?? .systemFont(ofSize: titleSize * scale)
        lineSpacing = max(0, titleSize * scale * 1.3 - font.lineHeight)
        let longest = titles.flatMap { $0.split(separator: " ") }
            .map { (String($0) as NSString).size(withAttributes: [.font: font]).width }.max() ?? 0
        let need = longest * (UIAccessibility.isBoldTextEnabled ? 1.12 : 1.02)
        var n = wide ? max(2, Int((width + gap) / (165 + gap))) : 2
        func words(_ n: Int) -> CGFloat { (width - CGFloat(n - 1) * gap) / CGFloat(n) - 2 * side - numberWidth - columnGap }
        while n > 1, words(n) < need { n -= 1 }
        columns = n
        stacked = n == 1 && words(1) < need
        self.gap = gap; self.side = side; self.columnGap = columnGap; self.numberWidth = numberWidth
    }
}
