import SwiftUI
import UIKit
import AMCore

/// The three type styles of Search, all in the house serif: an article's name, everything a reader reads under it, and the
/// small capitals that name a group or count.
@MainActor
enum SearchType {
    case title, text, label

    private var size: CGFloat { switch self { case .title: 20; case .text: 16; case .label: 14 } }
    private var line: CGFloat { switch self { case .title: 26; case .text: 23; case .label: 19 } }
    private var style: Font.TextStyle { switch self { case .title: .title3; case .text: .body; case .label: .subheadline } }
    private var uiStyle: UIFont.TextStyle { switch self { case .title: .title3; case .text: .body; case .label: .subheadline } }

    var font: Font {
        let serif = Theme.serif(size, relativeTo: style)
        return self == .label ? serif.lowercaseSmallCaps() : serif
    }

    /// The height of one line of the house serif, for a size of 1.
    private static let height: CGFloat = (UIFont(name: "Iowan Old Style", size: 100)?.lineHeight ?? 120) / 100

    private func scale(_ text: DynamicTypeSize) -> CGFloat {
        let traits = UITraitCollection(preferredContentSizeCategory: PlainSearchField.category(text))
        return UIFontMetrics(forTextStyle: uiStyle).scaledValue(for: 100, compatibleWith: traits) / 100
    }
    /// What a line of the design has over the font's own.
    func leading(_ text: DynamicTypeSize) -> CGFloat { max(0, line - size * Self.height) * scale(text) }
    func tracking(_ text: DynamicTypeSize) -> CGFloat { self == .label ? 0.06 * size * scale(text) : 0 }
}

private struct SetIn: ViewModifier {
    @Environment(\.dynamicTypeSize) private var size
    var type: SearchType
    func body(content: Content) -> some View {
        let leading = type.leading(size)
        content.font(type.font).tracking(type.tracking(size)).lineSpacing(leading).padding(.vertical, leading / 2)
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
    }
}

extension View {
    /// Words in one of Search's styles; one line stands exactly as high as the design's.
    func searchType(_ type: SearchType) -> some View { modifier(SetIn(type: type)) }
}

/// "33 results" in the label's style. The figures are the plain ones: among small capitals the house serif has figures that
/// hang under the line.
struct SearchCount: View {
    var text: String
    var body: some View {
        let figures = text.prefix { $0.isNumber || $0 == "," }
        Text("\(Text(verbatim: String(figures)).font(Theme.serif(14, relativeTo: .subheadline)))\(Text(verbatim: String(text.dropFirst(figures.count))))")
            .searchType(.label).foregroundStyle(Theme.grey)
            .accessibilityLabel(Text(verbatim: text))
    }
}

/// Where the words under a card begin, from the list's left edge. It grows with the text up to the largest standard size.
/// At the accessibility sizes the numbers stand in the line, so that the words have the screen's width.
@MainActor
private struct SearchEdges {
    var inline: Bool
    /// The space between a number and its title.
    static let gap: CGFloat = 10
    var title: CGFloat = 10, step: CGFloat = 10

    init(_ size: DynamicTypeSize) {
        inline = size.isAccessibilitySize
        if inline { return }
        let traits = UITraitCollection(preferredContentSizeCategory: PlainSearchField.category(size))
        let k = max(1, UIFontMetrics(forTextStyle: .body).scaledValue(for: 100, compatibleWith: traits) / 100)
        title = 40 * k; step = 30 * k
    }

    func start(nested: Bool) -> CGFloat { title + (nested ? step : 0) }
}

/// One line of Search or of the site map: an article's card, a group's name, a chapter, a sentence, or "Show 9 more".
struct SearchItemRow: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dynamicTypeSize) private var size
    var item: OutlineItem
    /// The row was found by the typed words; else it belongs to the whole site map.
    var found = false
    var tap: () -> Void

    var body: some View {
        switch item.kind {
        case .rule:
            Color.clear.frame(height: 22).accessibilityHidden(true)
        case .label:
            Text(item.text).searchType(.label).foregroundStyle(Theme.grey)
                .padding(.top, 14)
                .padding(.leading, SearchEdges(size).title)
                .frame(maxWidth: .infinity, alignment: .leading)
        case .article:
            let piece = model.index?.pieces.first { $0.id == item.articleID }
            Button(action: tap) {
                SearchCard(number: item.number, title: item.text, count: item.count > 0 ? SearchWords.counted(item.count) : "",
                           drawing: piece.flatMap(SiteCard.drawing), fallback: piece?.card?.url)
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(.isHeader)
        case .section:
            Button(action: tap) { section }.buttonStyle(.plain)
        case .sentence:
            Button(action: tap) {
                sentence.searchType(.text).foregroundStyle(Theme.grey)
                    .padding(.vertical, 6)
                    .padding(.leading, SearchEdges(size).start(nested: item.nested) + (size.isAccessibilitySize ? 10 : 0))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(FingerRoom())
                    .accessibilityLabel(Text(verbatim: item.text))
            }
            .buttonStyle(.plain)
        case .more:
            Button(action: tap) {
                Text(item.text).underline(color: Theme.hair).searchType(.text).foregroundStyle(Theme.grey)
                    .padding(.top, 8)
                    .contentShape(FingerRoom())
            }
            .buttonStyle(.plain)
            .padding(.leading, SearchEdges(size).title)
        }
    }

    private var section: some View {
        let edges = SearchEdges(size), start = edges.start(nested: item.nested)
        let color = found ? Theme.ink : Theme.grey
        return HStack(alignment: .firstTextBaseline, spacing: 0) {
            if !edges.inline {
                Text(item.number).monospacedDigit().lineLimit(1).fixedSize()
                    .foregroundStyle(color)
                    .frame(width: start - SearchEdges.gap, alignment: .trailing)
                    .padding(.trailing, SearchEdges.gap)
            }
            (edges.inline && !item.number.isEmpty
                ? Text("\(Text(verbatim: item.number + "  ").foregroundStyle(color))\(Text(verbatim: item.text))") : Text(verbatim: item.text))
                .padding(.leading, edges.inline ? start : 0)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .searchType(.text).foregroundStyle(Theme.ink)
        .padding(.top, found ? 10 : 7).padding(.bottom, found ? 2 : 7)
        .contentShape(FingerRoom())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(item.text)).accessibilityValue(Text(item.number))
    }

    /// The sentence, with the typed words in it bold and in ink.
    private var sentence: Text {
        let scalars = Array(item.text.unicodeScalars)
        let piece = { (from: Int, to: Int) in Text(verbatim: String(String.UnicodeScalarView(scalars[from..<to]))) }
        var out = Text(verbatim: ""), at = 0
        for s in item.spans where s.start >= at && s.end <= scalars.count && s.end > s.start {
            out = Text("\(out)\(piece(at, s.start))\(piece(s.start, s.end).bold().foregroundStyle(Theme.ink))")
            at = s.end
        }
        return Text("\(out)\(piece(at, scalars.count))")
    }
}

/// A row lower than a finger needs takes the touch in the space over and under it too.
private struct FingerRoom: Shape {
    func path(in rect: CGRect) -> Path { Path(rect.insetBy(dx: 0, dy: min(0, (rect.height - 44) / 2))) }
}

/// An article: its drawing on the pale pink ground, its number and its title, and how many results it has.
private struct SearchCard: View {
    @Environment(\.dynamicTypeSize) private var size
    var number: String
    var title: String
    var count: String
    var drawing: URL?
    var fallback: URL?

    private static let tile = UIDevice.current.userInterfaceIdiom == .pad ? CGSize(width: 96, height: 72) : CGSize(width: 84, height: 64)

    var body: some View {
        // At the accessibility sizes the words have the card's width, under the drawing, and the number stands in the line.
        let large = size.isAccessibilitySize
        let layout = large ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8)) : AnyLayout(HStackLayout(alignment: .center, spacing: 14))
        layout {
            if drawing != nil {
                StoredImage(url: drawing, tint: .clear, contentMode: .fit, alt: "", fallback: fallback)
                    .frame(width: Self.tile.width - 4, height: Self.tile.height - 4)
                    .frame(width: Self.tile.width, height: Self.tile.height)
                    .background(RoundedRectangle(cornerRadius: SiteCard.tileCorner).fill(SiteCard.tile))
                    .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 1) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    if !large && !number.isEmpty { Text(number).lineLimit(1).fixedSize() }
                    Text(verbatim: large && !number.isEmpty ? number + "  " + title : title)
                }
                .searchType(.title).foregroundStyle(Theme.ink)
                if !count.isEmpty { SearchCount(text: count) }
            }
            .padding(.leading, drawing == nil ? 5 : 0)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(9)          // 8 inside the border
        .frame(minHeight: 44)
        .background(RoundedRectangle(cornerRadius: 14).fill(Theme.paper))
        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Theme.hair, lineWidth: 1))
        .contentShape(RoundedRectangle(cornerRadius: 14))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(title))
        .accessibilityValue(Text([number, count].filter { !$0.isEmpty }.joined(separator: ", ")))
    }
}

/// The whole site map in Search's rows, for a list that has no search of its own.
struct SiteMapList: View {
    @Environment(AppModel.self) private var model
    /// The list's drags: a finger that scrolls it opens nothing.
    var drag: DragGuard
    var select: (URL) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(model.index.map { OutlineLayout.map(SiteOutline(index: $0)) } ?? []) { item in
                SearchItemRow(item: item) { drag.tap { if let url = item.url { select(url) } } }
            }
        }
    }
}
