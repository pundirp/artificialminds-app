import SwiftUI
import UIKit
import AMCore

/// The Menu's twelve articles as the website's menu shows them (its `#am-mini .amv-list`): white cards with a thin border,
/// the drawing on a pink ground, the number and the title under it. The open article's drawing stands on grey, and its
/// number is black like the others (the owner, 23 December 2026). Two cards in a row on a phone, as on the website's.
/// At first full rows alone, and "Load more" under them, which shows all twelve and goes.
struct MenuCards: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dynamicTypeSize) private var size
    var pages: [Piece]
    var current: String?
    /// The width the cards share.
    var width: CGFloat
    var drag: DragGuard
    /// After Load more: all the articles, in order.
    @Binding var all: Bool
    var select: (URL) -> Void

    @AccessibilityFocusState private var spoken: String?
    /// Where Load more stood: its point still presses down there for a moment while the new cards come in.
    @State private var foot: CGFloat = 0
    @State private var pressing: Date?

    var body: some View {
        let look = MenuCardLook(width: width, size: size, titles: pages.map(\.title))
        let first = MenuCardLook.firstView(of: pages.count, open: pages.firstIndex { $0.id == current }, columns: look.columns)
        let shown = all ? Array(pages.indices) : first
        VStack(spacing: 0) {
            VStack(spacing: look.gap) {
                ForEach(Array(stride(from: 0, to: shown.count, by: look.columns)), id: \.self) { start in
                    // Every card is as tall as the tallest of its row.
                    HStack(alignment: .top, spacing: look.gap) {
                        ForEach(start..<(start + look.columns), id: \.self) { slot in
                            if slot < shown.count {
                                card(pages[shown[slot]], shown[slot] + 1, look)
                                    .modifier(ComesIn(late: !first.contains(shown[slot])))
                                    .accessibilityFocused($spoken, equals: pages[shown[slot]].id)
                                    .id(pages[shown[slot]].id)
                            } else { Color.clear.frame(maxWidth: .infinity, maxHeight: 0) }
                        }
                    }.fixedSize(horizontal: false, vertical: true)
                }
            }
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { if !all { foot = $0 } }
            if shown.count < pages.count {
                LoadMore(rem: look.rem) {
                    drag.tap {
                        all = true
                        if !InkPlay.still {
                            pressing = Date()
                            InkPlay.note(InkMotion.down.rawValue, InkMotion.down.milliseconds)
                            DispatchQueue.main.asyncAfter(deadline: .now() + .milliseconds(InkMotion.down.milliseconds)) { pressing = nil }
                        }
                        // VoiceOver goes on at the first new card, as the website's focus does.
                        let new = pages.indices.first { !first.contains($0) }.map { pages[$0].id }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { spoken = new }
                    }
                }
            }
        }
        .overlay(alignment: .top) {
            if let pressing { LoadMore.Pressing(rem: look.rem, began: pressing).offset(y: foot) }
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
            .overlay(alignment: .topTrailing) { if active { FoldedCorner() } }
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

/// "Load more" as under an article's Continue reading (Contract/reader.css, `.cr-load`): the dates' small capitals in grey and
/// a chevron that opens downward, both black under the finger, which has 44 points.
private struct LoadMore: View {
    var rem: CGFloat
    var action: () -> Void

    var body: some View {
        Button(action: action) { Text(Words.loadMore) }
            .buttonStyle(Look(letter: rem * 0.82))
            .frame(maxWidth: .infinity)
            .accessibilityIdentifier("menu-more")
    }

    /// The same line with its chevron alone, which presses down, flattens and springs back, and is gone by the end. The cards
    /// are there already and take every tap.
    struct Pressing: View {
        var rem: CGFloat
        var began: Date
        var body: some View {
            TimelineView(.animation) { now in
                Button {} label: { Text(Words.loadMore) }
                    .buttonStyle(Look(letter: rem * 0.82, moment: now.date.timeIntervalSince(began) * 1000 / Double(InkMotion.down.milliseconds)))
            }
            .frame(maxWidth: .infinity)
            .allowsHitTesting(false).accessibilityHidden(true)
        }
    }

    private struct Look: ButtonStyle {
        var letter: CGFloat
        /// Set after the tap: how far the chevron is in its motion, from 0 to 1.
        var moment: Double?
        /// How much larger than usual the reader's text is.
        @ScaledMetric(relativeTo: .body) private var scale: CGFloat = 1

        func makeBody(configuration: Configuration) -> some View {
            let em = letter * scale
            // It starts from where the finger held it.
            let held = moment.map { $0 < 0.38 ? 1 : max(0, Ease.press($0)) } ?? (configuration.isPressed && !InkPlay.still ? 1 : 0)
            let flat = moment.map { min(1, max(0, $0)) }.map(Ease.press) ?? 0
            let _ = moment.map { _ in InkPlay.drawn += 1 }
            HStack(spacing: 0.4 * em) {
                configuration.label.font(Theme.serif(letter).lowercaseSmallCaps()).tracking(0.06 * em).opacity(moment == nil ? 1 : 0)
                Chevron().stroke(style: StrokeStyle(lineWidth: 0.75 * em * 1.8 / 24, lineCap: .round, lineJoin: .round))
                    .frame(width: 0.75 * em, height: 0.75 * em)
                    .scaleEffect(x: 1 + 0.1 * flat, y: 1 - 0.22 * flat)
                    .offset(y: 1 + 2 * held)
            }
            .opacity(1 - Ease.rise(moment ?? 0, 0.7, 1))
            .foregroundStyle(configuration.isPressed || moment != nil ? Theme.ink : Theme.grey)
            .padding(.horizontal, 12)
            .frame(minHeight: 44).contentShape(Rectangle())
        }
    }

    /// The website's path, in its box of 24.
    private struct Chevron: Shape {
        func path(in r: CGRect) -> Path {
            func at(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: r.minX + r.width * x / 24, y: r.minY + r.height * y / 24) }
            return Path { p in p.addLines([at(5.5, 9), at(12, 15.5), at(18.5, 9)]) }
        }
    }
}

/// A card that Load more brings fades in, as on the website.
private struct ComesIn: ViewModifier {
    var late: Bool
    @State private var here = false
    func body(content: Content) -> some View {
        content.opacity(!late || here || UIAccessibility.isReduceMotionEnabled ? 1 : 0)
            .onAppear { withAnimation(.easeOut(duration: 0.3)) { here = true } }
    }
}

/// The website's measures for these cards, on a phone (its page up to 560 points wide) and on a wide list, and how many
/// cards stand in a row: as many as fit at the website's width (three on an iPad's sheet), and fewer where the longest word of a title would break.
@MainActor
struct MenuCardLook {
    var wide: Bool
    var columns: Int
    /// The number over the title: even one card in a row is too narrow for both in one line.
    var stacked: Bool
    var rem, gap, side, top, bottom, under, inset, numberSize, titleSize, numberWidth, columnGap, lineSpacing: CGFloat

    /// The website's own letter height at these widths: on a phone, on a page as wide as an iPad's sheet, and wider.
    static func rem(_ width: CGFloat) -> CGFloat { width > 730 ? 19 : width > 528 ? 17.5 : 17 }

    /// The places of the cards in the first view, by the website's rule: full rows alone. One row where three or more stand in
    /// it, else four cards. The open article has the last place when it is not among them.
    static func firstView(of count: Int, open: Int?, columns: Int) -> [Int] {
        let n = min(count, columns >= 3 ? columns : 4)
        guard let open, open >= n else { return Array(0..<n) }
        return Array(0..<(n - 1)) + [open]
    }

    init(width: CGFloat, size: DynamicTypeSize, titles: [String]) {
        wide = width > 528
        let rem = Self.rem(width)
        self.rem = rem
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
