import SwiftUI
import UIKit
import AMCore

// The parts that the app's five sheets are made of: Menu, Contents, Search, Share and Settings (the owner, 25 December 2026:
// "Try to make sure they all look the same"). Each part exists once, here, with every size, colour, space and corner it has.
// No sheet sets one of its own for these roles: Tests/sheets/check_sheets.py reads the sheets and fails when one does.

/// The lines everything stands on, from a sheet's own edges: 16 at both sides for the title, the field, headings, cards,
/// marks and rules, and 56 for the words of a row, the grey lines and the words typed in the field.
enum SheetGrid {
    static let margin: CGFloat = 16
    /// The column in which a row's icon, numeral or letter is centred, and the space after it.
    static let mark: CGFloat = 28, gap: CGFloat = 12
    static let top: CGFloat = 6, header: CGFloat = 52
    /// From the header to the first heading, card or row, and from a card to the rows under it.
    static let first: CGFloat = 8
    /// From a group's last line to the next card.
    static let between: CGFloat = 14
    /// Under a list's last row.
    static let foot: CGFloat = 44
    /// A readable measure on a wide screen (blind A23: 150 characters a line on a phone on its side).
    static let width: CGFloat = 720
    /// The corners of a sheet that the app draws itself, as the system's.
    static let corner: CGFloat = 38
}

/// The five text styles, all in the house serif, upright and regular.
@MainActor
enum SheetType {
    case title, text, card, small, label

    private var size: CGFloat { switch self { case .title: 20; case .text: 17; case .card, .small, .label: 15 } }
    private var line: CGFloat { switch self { case .title: 26; case .text: 24; case .small: 22; case .card, .label: 20 } }
    private var style: Font.TextStyle { switch self { case .title: .title3; case .text: .body; case .card, .small, .label: .subheadline } }
    private var uiStyle: UIFont.TextStyle { switch self { case .title: .title3; case .text: .body; case .card, .small, .label: .subheadline } }

    var color: Color { self == .small || self == .label ? Theme.grey : Theme.ink }

    var font: Font {
        let serif = Theme.serif(size, relativeTo: style)
        return self == .label ? serif.lowercaseSmallCaps() : serif
    }

    /// The same for UIKit, and to measure words with.
    func uiFont(_ text: DynamicTypeSize) -> UIFont {
        UIFontMetrics(forTextStyle: uiStyle).scaledFont(for: UIFont(name: "Iowan Old Style", size: size) ?? .systemFont(ofSize: size),
                                                        compatibleWith: UITraitCollection(preferredContentSizeCategory: PlainSearchField.category(text)))
    }

    /// The height of one line of the house serif, for a size of 1.
    private static let height: CGFloat = (UIFont(name: "Iowan Old Style", size: 100)?.lineHeight ?? 120) / 100

    private func scale(_ text: DynamicTypeSize) -> CGFloat {
        let traits = UITraitCollection(preferredContentSizeCategory: PlainSearchField.category(text))
        return UIFontMetrics(forTextStyle: uiStyle).scaledValue(for: 100, compatibleWith: traits) / 100
    }
    func lineHeight(_ text: DynamicTypeSize) -> CGFloat { line * scale(text) }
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
    /// Words in one of the sheets' styles and its colour; one line stands exactly as high as the design's.
    func sheetType(_ type: SheetType) -> some View { modifier(SetIn(type: type)).foregroundStyle(type.color) }

    /// Everything on a sheet stands between its margins.
    func onSheetGrid() -> some View {
        frame(maxWidth: SheetGrid.width).padding(.horizontal, SheetGrid.margin).frame(maxWidth: .infinity)
    }

    /// The cards' line round a sheet that stands free on the page, as Share does on the iPad: white on white has no edge.
    func sheetEdge(_ free: Bool) -> some View {
        overlay {
            if free { RoundedRectangle(cornerRadius: SheetGrid.corner).strokeBorder(SiteCard.border, lineWidth: 1).allowsHitTesting(false) }
        }
    }
}

// MARK: Words

/// Grey small capitals: a heading, a count, "Clear", "Keep". The figures are the plain ones: among small capitals the house
/// serif has figures that hang under the line.
struct SheetLabel: View {
    var text: String
    var body: some View {
        let figures = text.prefix { $0.isNumber || $0 == "," }
        Text("\(Text(verbatim: String(figures)).font(SheetType.small.font))\(Text(verbatim: text.dropFirst(figures.count).lowercased()))")
            .sheetType(.label)
            .accessibilityLabel(Text(verbatim: text))
    }
}

/// The name of a group, at the margin.
struct SheetHeading: View {
    var text: String
    /// On the first content line: nothing stands over it.
    var first = false
    var body: some View {
        SheetLabel(text: text)
            .padding(.top, first ? 0 : 24).padding(.bottom, 8)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// A grey line of its own, on the edge of the words over it. `marks`: the sheet's rows have marks, so the words stand on 56.
struct SecondaryText: View {
    @Environment(\.dynamicTypeSize) private var size
    var text: Text
    var marks = true
    var body: some View {
        text.sheetType(.small)
            .padding(.leading, marks && !size.isAccessibilitySize ? SheetGrid.mark + SheetGrid.gap : 0)
            .padding(.bottom, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Settings' sample of an article's text: a row's words, `scale` times as large, as the page's own letters are at the chosen size.
struct PageSample: View {
    @Environment(\.dynamicTypeSize) private var size
    var text: String
    var scale: CGFloat
    var body: some View {
        let leading = SheetType.text.leading(size) * scale
        Text(text).font(Theme.serif(17 * scale)).lineSpacing(leading).foregroundStyle(SheetType.text.color)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.top, SheetGrid.first - SheetGrid.gap)      // 8 under the row that names it, which has 12 of its own
    }
}

// MARK: The header

/// The one way out of a sheet: the cross in a grey circle of 36 points, which takes a finger's 44.
struct SheetClose: View {
    var label: String
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            InkIcon("am-close", size: 18).foregroundStyle(Theme.ink)
                .frame(width: 36, height: 36)
                .background(Circle().fill(Theme.tint))
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(label))
        .padding(-4)      // the circle stands on the grid, with the finger's room round it
    }
}

/// The top of every sheet: its title or the search field, and the way out, over the list and never on it.
struct SheetHeader<Lead: View>: View {
    var close: String
    var closeID = ""
    /// Escape on a keyboard closes the sheet.
    var escape = true
    var action: () -> Void
    @ViewBuilder var lead: Lead

    var body: some View {
        HStack(spacing: 10) {
            lead.frame(maxWidth: .infinity, alignment: .leading)
            SheetClose(label: close, action: action)
                .keyboardShortcut(escape ? .cancelAction : nil)
                .accessibilityIdentifier(closeID)
        }
        .frame(minHeight: SheetGrid.header)
        .padding(.top, SheetGrid.top)
        .background(Theme.paper)
    }
}

struct SheetTitle: View {
    var text: String
    var id: String
    var body: some View {
        Text(text).sheetType(.title)
            .accessibilityAddTraits(.isHeader)
            .accessibilityIdentifier(id)
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)   // as the tab screens' titles (review S-24)
            .offset(y: -1)      // its letters stand on the line of the words in the search field
    }
}

/// The search field of the Menu and of Search: a card to type in. Its border is the cards' in every state (the owner:
/// "the search box is much darker"). The reader sees the focus in the lens, which goes from grey to ink, and in the red caret.
struct SearchField: View {
    /// The largest text size of the field (hunt ui-matrix-5: at AX5 on the SE the first result began under the screen).
    static let cap = DynamicTypeSize.accessibility1

    @Binding var text: String
    @Binding var focused: Bool
    /// Goes up when the lens is to look round.
    var plays = 0
    var label: String
    var id: String
    var onSubmit: () -> Void
    var onEscape: () -> Void
    @ScaledMetric(relativeTo: .body) private var height: CGFloat = 42

    var body: some View {
        HStack(spacing: SheetGrid.gap) {
            LensIcon(size: 20, plays: plays, lit: focused).frame(width: SheetGrid.mark)
            // The app's own UIKit field: SwiftUI's TextField cannot turn off the keyboard's shortcuts bar, whose
            // AutoFill chip showed under the empty field on the iPad (blind B-26). Return runs the full search and puts
            // the keyboard away, so the results have the screen (B-24, a phone or an iPad on its side).
            PlainSearchField(text: $text, focused: $focused, placeholder: SearchWords.placeholder, label: label, id: id,
                             onSubmit: onSubmit, onEscape: onEscape)
                // A UIKit view takes all the height it is offered: the field is one line high, growing with the text size
                // (fix-shell run 1: the grey box stood 120 points tall on the Duo), up to the cap (body: 28 points at
                // accessibility1 against 17 at the standard size).
                .frame(height: max(42, min(height, 42 * 28 / 17)))
            if !text.isEmpty {
                Button { text = ""; focused = true } label: {
                    SheetLabel(text: SearchWords.clear)
                        .fixedSize()
                        .padding(.horizontal, 12)
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.trailing, text.isEmpty ? 12 : 0)
        .frame(minHeight: 44)
        .siteCardLook()
        .dynamicTypeSize(...Self.cap)
    }
}

// MARK: The row

/// What stands in the column before a row's words.
enum SheetMark {
    /// The sheet's rows have none, and no column for them.
    case none
    /// A numeral or a letter; empty where the row has none.
    case numeral(String)
    case icon(String, plays: Int = 0, turned: Double = 0)
}

/// A row: its mark, its words with a grey line or more under them, and something at the right margin. One line is 48 high.
/// It is a picture of a row: the sheet puts a button round it.
struct SheetRow<Under: View, Trailing: View>: View {
    @Environment(\.dynamicTypeSize) private var size
    var mark: SheetMark = .none
    var words: String
    /// A hair line stands over every row but the first of its group and one that belongs to the row over it.
    var rule = true
    @ViewBuilder var under: Under
    @ViewBuilder var trailing: Trailing

    var body: some View {
        let line = SheetType.text.lineHeight(size), large = size.isAccessibilitySize
        HStack(alignment: .top, spacing: SheetGrid.gap) {
            switch mark {
            case .none: EmptyView()
            case .numeral(let n):
                if !large {      // at the accessibility sizes it stands in the line, so that the words have the screen's width
                    Text(n).monospacedDigit().lineLimit(1).fixedSize().sheetType(.small)
                        .frame(width: SheetGrid.mark, height: line)
                }
            case .icon(let name, let plays, let turned):
                MovingInk(name, size: 24, plays: plays).rotationEffect(.degrees(turned)).foregroundStyle(Theme.ink)
                    .frame(width: SheetGrid.mark, height: line)
                    .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 0) {
                name(inline: large)
                under
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            trailing.frame(minHeight: line)
        }
        .padding(.vertical, 12)
        .overlay(alignment: .top) { if rule { SheetRule() } }
        .contentShape(Rectangle())
    }

    @ViewBuilder private func name(inline: Bool) -> some View {
        if inline, case .numeral(let n) = mark, !n.isEmpty {
            Text("\(Text(verbatim: n + "  ").foregroundStyle(Theme.grey))\(Text(verbatim: words))").sheetType(.text)
        } else {
            Text(verbatim: words).sheetType(.text)
        }
    }
}

extension SheetRow where Under == EmptyView {
    init(mark: SheetMark = .none, words: String, rule: Bool = true, @ViewBuilder trailing: () -> Trailing) {
        self.init(mark: mark, words: words, rule: rule, under: { EmptyView() }, trailing: trailing)
    }
}

extension SheetRow where Under == EmptyView, Trailing == EmptyView {
    init(mark: SheetMark = .none, words: String, rule: Bool = true) {
        self.init(mark: mark, words: words, rule: rule, under: { EmptyView() }, trailing: { EmptyView() })
    }
}

/// The hair line from margin to margin.
struct SheetRule: View {
    var body: some View { Rectangle().fill(Theme.hair).frame(height: 1).accessibilityHidden(true) }
}

/// At a row's right end: the black dot of the one that is chosen or being read.
struct SheetDot: View {
    var body: some View { Circle().fill(Theme.ink).frame(width: 9, height: 9).accessibilityHidden(true) }
}

/// At a row's right end: a chevron, or the drawing for what opens outside the app.
struct SheetArrow: View {
    var icon = "am-chevron-right"
    var plays = 0
    /// The drawings have air round them, and it is the ink that ends on the margin.
    private var air: CGFloat { icon == "am-open-external" ? 2 : 5.5 }
    var body: some View { MovingInk(icon, size: 18, plays: plays).foregroundStyle(Theme.grey).offset(x: air).accessibilityHidden(true) }
}

/// A row under a finger.
struct SheetPress: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.opacity(configuration.isPressed ? 0.55 : 1)
    }
}

// MARK: The card

/// An article's card: its drawing on the pale pink ground, its number and its title. Lying in Contents, Search and Share,
/// upright in the Menu's grid.
struct ArticleCard: View {
    enum Form { case lying, upright }
    static let padding: CGFloat = 8, numberGap: CGFloat = 7

    @Environment(\.dynamicTypeSize) private var size
    var number: String
    var title: String
    var drawing: URL?
    var fallback: URL?
    var form = Form.lying
    /// The article that is open: its corner is folded.
    var open = false

    var body: some View {
        // At the accessibility sizes the words have the card's width, under the drawing, and the number stands in the line.
        let large = size.isAccessibilitySize
        let layout = form == .lying && !large ? AnyLayout(HStackLayout(alignment: .center, spacing: 14))
            : AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
        layout {
            if drawing != nil { tile }
            HStack(alignment: .firstTextBaseline, spacing: Self.numberGap) {
                if !large && !number.isEmpty { Text(number).lineLimit(1).fixedSize() }
                Text(verbatim: large && !number.isEmpty ? number + "  " + title : title)
            }
            .sheetType(.card)
            .padding(.leading, drawing == nil ? 6 : 0)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(Self.padding)
        .frame(maxWidth: .infinity, minHeight: 44, maxHeight: form == .upright ? .infinity : nil, alignment: form == .upright ? .top : .leading)
        .siteCard()
        .accessibilityElement(children: .ignore)
        // The Menu's label has the number in it already, and VoiceOver says it once.
        .accessibilityLabel(Text(title)).accessibilityValue(Text(form == .upright ? "" : number))
    }

    @ViewBuilder private var tile: some View {
        let picture = StoredImage(url: drawing, tint: .clear, contentMode: .fit, alt: "", fallback: fallback)
        Group {
            if form == .lying { SiteCard.tile.frame(width: 72, height: 54).overlay { picture.padding(4) } }
            else { SiteCard.tile.aspectRatio(3 / 2, contentMode: .fit).overlay { picture.padding(8) } }
        }
        .clipShape(RoundedRectangle(cornerRadius: SiteCard.tileCorner))
        .overlay(alignment: .topTrailing) { if open { FoldedCorner() } }
        .accessibilityHidden(true)
    }
}
