import SwiftUI
import UIKit
import AMCore

/// The Menu's twelve articles as the website's menu shows them (its `#am-mini .amv-list`): the shared card, upright. The open
/// article's card is like the others but for its folded corner (the owner, 23 December 2026). Two cards in a row on a phone.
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
    @State private var pressing: InkRun?
    /// The new cards take no finger for 0.8 seconds. A second press on Load more opened the article that had come up under it (Duet, 31 December 2026).
    @State private var quiet = false
    @State private var probe = ""
    @State private var came: CFTimeInterval = 0

    var body: some View {
        let look = MenuCardLook(width: width, size: size, titles: pages.map(\.title))
        let first = MenuCardLook.firstView(of: pages.count, open: pages.firstIndex { $0.id == current }, columns: look.columns)
        let shown = all ? Array(pages.indices) : first
        VStack(spacing: 0) {
            VStack(spacing: MenuCardLook.gap) {
                ForEach(Array(stride(from: 0, to: shown.count, by: look.columns)), id: \.self) { start in
                    // Every card is as tall as the tallest of its row.
                    HStack(alignment: .top, spacing: MenuCardLook.gap) {
                        ForEach(start..<(start + look.columns), id: \.self) { slot in
                            if slot < shown.count {
                                card(pages[shown[slot]], shown[slot] + 1, look)
                                    .modifier(ComesIn(late: !first.contains(shown[slot])))
                                    .allowsHitTesting(!quiet || first.contains(shown[slot]))
                                    .accessibilityFocused($spoken, equals: pages[shown[slot]].id)
                                    .id(pages[shown[slot]].id)
                            } else { Color.clear.frame(maxWidth: .infinity, maxHeight: 0) }
                        }
                    }.fixedSize(horizontal: false, vertical: true)
                }
            }
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { if !all { foot = $0 } }
            if shown.count < pages.count {
                LoadMore {
                    drag.tap {
                        all = true
                        quiet = true
                        came = CACurrentMediaTime()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { quiet = false }
                        if !InkPlay.still {
                            let run = InkRun(InkMotion.down.rawValue, InkMotion.down.milliseconds)
                            pressing = run
                            run.atItsEnd { pressing = nil }
                        }
                        // VoiceOver goes on at the first new card, as the website's focus does.
                        let new = pages.indices.first { !first.contains($0) }.map { pages[$0].id }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { spoken = new }
                    }
                }
            }
        }
        .overlay(alignment: .top) { Text(verbatim: "P " + probe).font(.system(size: 6)).allowsHitTesting(false).accessibilityIdentifier("probe") }
        .simultaneousGesture(DragGesture(minimumDistance: 0, coordinateSpace: .global).onChanged { v in if v.translation == .zero { probe += String(format: "down %.2f; ", CACurrentMediaTime() - came) } })
        .overlay(alignment: .top) {
            if let pressing { LoadMore.Pressing(run: pressing).offset(y: foot) }
        }
    }

    private func card(_ page: Piece, _ number: Int, _ look: MenuCardLook) -> some View {
        let active = current == page.id
        return Button { probe += String(format: "lift %.2f quiet \(quiet) card \(number); ", CACurrentMediaTime() - came); drag.tap { probe += "opens; " } } label: {
            ArticleCard(number: String(number), title: name(page, look), drawing: SiteCard.drawing(for: page), fallback: page.listPicture?.url,
                        form: .upright, open: active)
        }
        .accessibilityLabel(Text("\(number), \(page.title)"))
        .accessibilityAddTraits(active ? .isSelected : []).accessibilityIdentifier("tile-" + page.id)
    }

    /// On a wide list the second part of titles 7 and 12 has a line of its own, on a phone it runs on, as on the website.
    private func name(_ page: Piece, _ look: MenuCardLook) -> String {
        guard look.wide, let lines = model.homeArt.card(for: page.url)?.closed, lines.count > 1,
              lines.joined(separator: " ") == page.title else { return page.title }
        return lines.joined(separator: "\n")
    }
}

/// "Load more" as under an article's Continue reading (Contract/reader.css, `.cr-load`): the sheets' small capitals in grey and
/// a chevron that opens downward, both black under the finger, which has 44 points.
private struct LoadMore: View {
    var action: () -> Void

    var body: some View {
        Button(action: action) { Self.words }
            .buttonStyle(Look())
            .frame(maxWidth: .infinity)
            .accessibilityIdentifier("menu-more")
    }

    private static var words: some View { Text(verbatim: Words.loadMore.lowercased()).accessibilityLabel(Text(Words.loadMore)) }

    /// The same line with its chevron alone, which presses down, flattens and springs back, and is gone by the end. The cards
    /// are there already, and take a finger a moment later.
    struct Pressing: View {
        var run: InkRun
        var body: some View {
            TimelineView(.animation) { now in
                Button {} label: { LoadMore.words }
                    .buttonStyle(Look(moment: run.part(now.date)))
            }
            .frame(maxWidth: .infinity)
            .allowsHitTesting(false).accessibilityHidden(true)
        }
    }

    private struct Look: ButtonStyle {
        /// Set after the tap: how far the chevron is in its motion, from 0 to 1.
        var moment: Double?
        @Environment(\.dynamicTypeSize) private var size

        func makeBody(configuration: Configuration) -> some View {
            let em = SheetType.label.uiFont(size).pointSize
            // It starts from where the finger held it.
            let held = moment.map { $0 < 0.38 ? 1 : max(0, Ease.press($0)) } ?? (configuration.isPressed && !InkPlay.still ? 1 : 0)
            let flat = moment.map { min(1, max(0, $0)) }.map(Ease.press) ?? 0
            let _ = moment.map { _ in InkPlay.drawn += 1 }
            HStack(spacing: 0.4 * em) {
                configuration.label.font(SheetType.label.font).tracking(SheetType.label.tracking(size)).opacity(moment == nil ? 1 : 0)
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

/// How many cards stand in a row: as many as fit at the website's width (three on an iPad's sheet), two on a phone, and fewer
/// where the longest word of a title would break.
@MainActor
struct MenuCardLook {
    static let gap: CGFloat = 12
    var wide: Bool
    var columns: Int

    /// The places of the cards in the first view, by the website's rule: full rows alone. One row where three or more stand in
    /// it, else four cards. The open article has the last place when it is not among them.
    static func firstView(of count: Int, open: Int?, columns: Int) -> [Int] {
        let n = min(count, columns >= 3 ? columns : 4)
        guard let open, open >= n else { return Array(0..<n) }
        return Array(0..<(n - 1)) + [open]
    }

    init(width: CGFloat, size: DynamicTypeSize, titles: [String]) {
        wide = width > 528
        let font = SheetType.card.uiFont(size)
        func long(_ word: String) -> CGFloat { (word as NSString).size(withAttributes: [.font: font]).width }
        let need = (titles.flatMap { $0.split(separator: " ") }.map { long(String($0)) }.max() ?? 0) * (UIAccessibility.isBoldTextEnabled ? 1.12 : 1.02)
        // At the accessibility sizes the number stands in the title's line.
        let number = size.isAccessibilitySize ? 0 : long(String(titles.count)) + ArticleCard.numberGap
        var n = wide ? max(2, Int((width + Self.gap) / (165 + Self.gap))) : 2
        func words(_ n: Int) -> CGFloat { (width - CGFloat(n - 1) * Self.gap) / CGFloat(n) - 2 * ArticleCard.padding - number }
        while n > 1, words(n) < need { n -= 1 }
        columns = n
    }
}
