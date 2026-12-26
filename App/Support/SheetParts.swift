import SwiftUI
import UIKit
import AMCore

/// The parts that the app's sheets share, by one set of rules (25 December 2026). Search and the Menu's site map are built
/// of them.
///
/// The grid, from a sheet's own edges: 16 at both sides for the field, headings, cards, marks and rules, and 56 for the
/// words of every row, every grey line and the words typed in the field.
enum SheetGrid {
    static let margin: CGFloat = 16
    /// The column in which a row's icon, numeral or letter is centred, and the space after it.
    static let mark: CGFloat = 28, gap: CGFloat = 12
    static let header: CGFloat = 52
    /// A readable measure on a wide screen (blind A23: 150 characters a line on a phone on its side).
    static let width: CGFloat = 720
}

/// The text styles, all in the house serif: a row's words, the same on a card, grey lines and numerals, and the small capitals of headings.
@MainActor
enum SheetType {
    case text, card, small, label

    private var size: CGFloat { switch self { case .text, .card: 17; case .small, .label: 15 } }
    private var line: CGFloat { switch self { case .text: 24; case .card, .small: 22; case .label: 20 } }
    private var style: Font.TextStyle { switch self { case .text, .card: .body; case .small, .label: .subheadline } }
    private var uiStyle: UIFont.TextStyle { switch self { case .text, .card: .body; case .small, .label: .subheadline } }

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
    func tracking(_ text: DynamicTypeSize) -> CGFloat { self == .label ? 0.9 * scale(text) : 0 }
}

private struct SetIn: ViewModifier {
    @Environment(\.dynamicTypeSize) private var size
    var type: SheetType
    func body(content: Content) -> some View {
        let leading = type.leading(size)
        content.font(type.font).tracking(type.tracking(size)).lineSpacing(leading).padding(.vertical, leading / 2)
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
    }
}

extension View {
    /// Words in one of the sheets' styles; one line stands exactly as high as the design's.
    func sheetType(_ type: SheetType) -> some View { modifier(SetIn(type: type)) }
}

/// Grey small capitals: a heading, a count, "Clear". The figures are the plain ones: among small capitals the house serif
/// has figures that hang under the line.
struct SheetLabel: View {
    var text: String
    var body: some View {
        let figures = text.prefix { $0.isNumber || $0 == "," }
        Text("\(Text(verbatim: String(figures)).font(SheetType.small.font))\(Text(verbatim: text.dropFirst(figures.count).lowercased()))")
            .sheetType(.label).foregroundStyle(Theme.grey)
            .accessibilityLabel(Text(verbatim: text))
    }
}

/// The one way out of a sheet: the cross in a grey circle of 36 points, which takes a finger's 44.
struct SheetClose: View {
    var label: String
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            InkIcon("am-close", size: 16).foregroundStyle(Theme.ink)
                .frame(width: 36, height: 36)
                .background(Circle().fill(Theme.tint))
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(label))
        .padding(-4)      // the circle stands on the grid, and the finger's room around it
    }
}

/// An article's card, lying: its drawing on the pale pink ground, its number and its title.
struct ArticleCard: View {
    @Environment(\.dynamicTypeSize) private var size
    var number: String
    var title: String
    var drawing: URL?
    var fallback: URL?

    var body: some View {
        // At the accessibility sizes the words have the card's width, under the drawing, and the number stands in the line.
        let large = size.isAccessibilitySize
        let layout = large ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8)) : AnyLayout(HStackLayout(alignment: .center, spacing: 14))
        layout {
            if drawing != nil {
                StoredImage(url: drawing, tint: .clear, contentMode: .fit, alt: "", fallback: fallback)
                    .frame(width: 68, height: 50)
                    .frame(width: 72, height: 54)
                    .background(RoundedRectangle(cornerRadius: SiteCard.tileCorner).fill(SiteCard.tile))
                    .accessibilityHidden(true)
            }
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                if !large && !number.isEmpty { Text(number).lineLimit(1).fixedSize() }
                Text(verbatim: large && !number.isEmpty ? number + "  " + title : title)
            }
            .sheetType(.card).foregroundStyle(Theme.ink)
            .padding(.leading, drawing == nil ? 6 : 0)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(8)
        .frame(minHeight: 44)
        .siteCard()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(title)).accessibilityValue(Text(number))
    }
}
