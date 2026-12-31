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
    /// Over a heading: 24 in a list, whose rows have hair lines. In Settings space alone parts the sections: 40 after a row,
    /// which brings 12 of its own, and 56 after the preview box, which brings none, so that both look alike.
    static let heading: CGFloat = 24, section: CGFloat = 40, box: CGFloat = 56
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
    enum Over { case list, section, box }
    /// What it parts: the groups of a list, or the sections of a sheet with no hair lines, after a row or after a box.
    var over = Over.list
    var body: some View {
        SheetLabel(text: text)
            .padding(.top, first ? 0 : over == .box ? SheetGrid.box : over == .section ? SheetGrid.section : SheetGrid.heading).padding(.bottom, 8)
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

// MARK: The text size

/// Settings' slider: what it sets and the chosen stop's name in one row, and under it a small A, a line with its stops, a
/// large A and a black handle on the chosen stop. A tap takes the nearest stop, a tap on an A goes one stop its way, and a
/// drag that starts sideways moves the handle with the finger. VoiceOver has all of it as one element that can be adjusted.
struct SheetSlider: View {
    @Environment(\.dynamicTypeSize) private var size
    var words: String
    /// The stops' names, from the small A to the large one.
    var stops: [String]
    var chosen: Int
    var id: String
    /// A finger that scrolls the sheet sets nothing.
    var drag: DragGuard
    var choose: (Int) -> Void

    var body: some View {
        let large = size.isAccessibilitySize, name = Text(verbatim: stops[chosen]).sheetType(.small)
        VStack(spacing: 0) {
            SheetRow(words: words, rule: false) { if large { name } } trailing: { if !large { name.fixedSize() } }
                .padding(.bottom, -8)       // 4 under the words: the slider belongs to them
            SliderLine(count: stops.count, chosen: chosen, drag: drag, choose: take)
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        }
        .sensoryFeedback(.selection, trigger: chosen)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(words)).accessibilityValue(Text(verbatim: stops[chosen]))
        .accessibilityAdjustableAction { way in
            switch way {
            case .increment: take(chosen + 1)
            case .decrement: take(chosen - 1)
            @unknown default: break
            }
        }
        .accessibilityActivationPoint(UnitPoint(x: 0.5, y: 0.1))      // a double tap lands on the words and moves nothing
        .accessibilityIdentifier(id)
    }

    private func take(_ stop: Int) {
        let stop = min(stops.count - 1, max(0, stop))
        if stop != chosen { choose(stop) }
    }
}

/// The line itself, 56 high from margin to margin. A finger has the 44 in the middle of them.
private struct SliderLine: View {
    static let height: CGFloat = 56, band: CGFloat = 44, small: CGFloat = 15, large: CGFloat = 26, end: CGFloat = 26, line: CGFloat = 1.5, dot: CGFloat = 8
    /// The letters and the handle grow with the reader's text, up to the size at which the caller stops them.
    /// Taken of 100, since the system rounds what it scales to a pixel.
    @ScaledMetric(relativeTo: .body) private var percent: CGFloat = 100
    private var unit: CGFloat { percent / 100 }
    /// Where the finger has the handle, while it does.
    @State private var held: CGFloat?
    var count: Int
    var chosen: Int
    var drag: DragGuard
    var choose: (Int) -> Void

    private struct Place: Equatable { var chosen: Int; var held: CGFloat? }

    var body: some View {
        GeometryReader { room in
            let from = 12 * unit + Self.end, to = max(from + 1, room.size.width - 20 * unit - Self.end)
            let stop = { (n: Int) in from + (to - from) * CGFloat(n) / CGFloat(count - 1) }
            let nearest = { (x: CGFloat) in min(count - 1, max(0, Int(((x - from) / (to - from) * CGFloat(count - 1)).rounded()))) }
            let x = held ?? stop(chosen), middle = Self.height / 2
            ZStack(alignment: .topLeading) {
                letter(Self.small).frame(width: 12 * unit, height: Self.height, alignment: .leading)
                letter(Self.large).frame(width: 20 * unit, height: Self.height, alignment: .trailing).offset(x: room.size.width - 20 * unit)
                bar(from, to, Theme.hair)
                bar(from, x, Theme.ink)
                ForEach(0..<count, id: \.self) { n in
                    Circle().fill(n <= chosen ? Theme.ink : Theme.hair).frame(width: Self.dot, height: Self.dot).position(x: stop(n), y: middle)
                }
                Circle().fill(Theme.ink).frame(width: 24 * unit, height: 24 * unit)
                    .padding(3).background(Circle().fill(Theme.paper))
                    .position(x: x, y: middle)
            }
            // The handle glides to its stop after a tap and when the finger lifts. Under the finger it is where the finger is.
            .animation(held == nil && !InkPlay.still ? .easeOut(duration: 0.2) : nil, value: Place(chosen: chosen, held: held))
            .contentShape(Rectangle())
            .onTapGesture(coordinateSpace: .local) { p in
                // The system hands over taps from some points around as well: the words over the line and the box under it are none.
                guard abs(p.y - middle) <= Self.band / 2 else { return }
                // Each A has the room up to halfway to its end stop.
                drag.tap { choose(p.x < from - Self.end / 2 ? chosen - 1 : p.x > to + Self.end / 2 ? chosen + 1 : nearest(p.x)) }
            }
            .gesture(SidewaysPan { slide in
                held = slide.isOver || abs(slide.start.y - middle) > Self.band / 2 ? nil : min(to, max(from, slide.now.x))
                if let held { choose(nearest(held)) }
            })
        }
        .frame(height: Self.height)
    }

    /// An A whose capital stands with its middle on the line.
    private func letter(_ size: CGFloat) -> some View {
        let capital = (UIFont(name: "Iowan Old Style", size: size * unit) ?? .systemFont(ofSize: size * unit)).capHeight
        return Text(verbatim: "A").font(Theme.serif(size)).foregroundStyle(Theme.ink).fixedSize()
            .alignmentGuide(VerticalAlignment.center) { $0[.firstTextBaseline] - capital / 2 }
    }

    private func bar(_ a: CGFloat, _ b: CGFloat, _ colour: Color) -> some View {
        Rectangle().fill(colour).frame(width: max(0, b - a), height: Self.line).offset(x: a, y: (Self.height - Self.line) / 2)
    }
}

/// A finger that slides sideways: where it came down, where it is, and how it ended.
private struct Slide {
    var start: CGPoint, now: CGPoint
    /// The finger lifted. When the system took it away, the slide is over and was not lifted.
    var lifted = false, isOver = false
}

/// A drag that starts sideways. One that starts up or down stays with the list.
private struct SidewaysPan: UIGestureRecognizerRepresentable {
    var moved: (Slide) -> Void

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        /// Where the finger came down, in the recogniser's own view. The recogniser begins some points further on.
        var down = CGPoint.zero

        func gestureRecognizer(_ g: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
            down = touch.location(in: g.view)
            return true
        }
        func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool {
            guard let p = g.view.map({ g.location(in: $0) }) else { return false }
            return abs(p.x - down.x) > abs(p.y - down.y)
        }
    }

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator { Coordinator() }

    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let pan = UIPanGestureRecognizer()
        pan.maximumNumberOfTouches = 1
        pan.delegate = context.coordinator
        return pan
    }

    func handleUIGestureRecognizerAction(_ pan: UIPanGestureRecognizer, context: Context) {
        let now = context.converter.localLocation, there = pan.location(in: pan.view), down = context.coordinator.down
        let start = CGPoint(x: now.x + down.x - there.x, y: now.y + down.y - there.y)
        let over = pan.state != .began && pan.state != .changed
        moved(Slide(start: start, now: now, lifted: pan.state == .ended, isOver: over))
    }
}

/// Settings' switch: a row whose words say what is on, a grey line under them, and the switch at the right margin. A finger
/// anywhere on the row turns it, and one that slides the knob does too. At the accessibility sizes it stands under the words.
struct SheetSwitch: View {
    @Environment(\.dynamicTypeSize) private var size
    var words: String
    var under: String
    /// Nil until it is known: drawn off, and it takes no tap.
    var on: Bool?
    var id: String
    /// A finger that scrolls the sheet turns nothing.
    var drag: DragGuard
    var turn: (Bool) -> Void
    @State private var turns = 0
    /// When a finger last turned it: one lift is not a slide and a tap besides.
    @State private var last = Date.distantPast

    var body: some View {
        let large = size.isAccessibilitySize
        Button { drag.tap(finger) } label: {
            SheetRow(words: words, rule: false) {
                Text(verbatim: under).sheetType(.small)
                if large { SwitchKnob(on: on == true, slideTurns: finger).padding(.top, SheetGrid.first) }
            } trailing: {
                if !large { Color.clear.frame(width: SwitchKnob.width + 4, height: 1) }      // 16 from the words
            }
            .overlay(alignment: .trailing) { if !large { SwitchKnob(on: on == true, slideTurns: finger) } }
        }
        .buttonStyle(Still())               // the plain style pales the words while the switch is not known
        .disabled(on == nil)
        .sensoryFeedback(.selection, trigger: turns)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: words)).accessibilityValue(Text(verbatim: (on == true ? "On, " : "Off, ") + under))
        .accessibilityRemoveTraits(.isButton).accessibilityAddTraits(.isToggle)
        .accessibilityAction { flip() }
        .accessibilityIdentifier(id)
    }

    private struct Still: ButtonStyle {
        func makeBody(configuration: Configuration) -> some View { configuration.label }
    }

    private func finger() {
        guard Date().timeIntervalSince(last) > 0.15 else { return }
        last = Date()
        flip()
    }

    private func flip() {
        guard let on else { return }
        turns += 1
        turn(!on)
    }
}

/// 51 by 31, at every text size.
private struct SwitchKnob: View {
    static let width: CGFloat = 51
    var on: Bool
    var slideTurns: () -> Void

    var body: some View {
        Capsule().fill(on ? Theme.ink : Theme.hair)
            .overlay(alignment: on ? .trailing : .leading) {
                Circle().fill(.white).shadow(color: .black.opacity(0.2), radius: 3, y: 1).padding(2)
            }
            .frame(width: Self.width, height: 31)
            .animation(InkPlay.still ? nil : .easeOut(duration: 0.2), value: on)
            .padding(.vertical, 6.5).contentShape(Rectangle())        // a finger's 44, which the row does not grow by
            // Any slide its way turns it, however short or quick, as the system's own switch does.
            .gesture(SidewaysPan { slide in
                if slide.lifted, (slide.now.x > slide.start.x) != on { slideTurns() }
            })
            .padding(.vertical, -6.5)
    }
}

/// An article's words as large as its page has them, on the cards' pink: under the slider, and as high at every stop. They
/// fade at its foot. VoiceOver leaves it out: the slider's value says the size.
struct SheetPreview: View {
    @Environment(\.dynamicTypeSize) private var size
    var text: String
    /// The words' size, as a multiple of a row's.
    var scale: CGFloat

    /// Three lines at the largest stop. The page's words do not grow with the system's text, so neither does the box.
    private static let height = 14 + 3 * SheetType.text.lineHeight(.large) * CGFloat(ReadingSize.largest) + 3
    private static let fade: CGFloat = 34

    var body: some View {
        SiteCard.tile.frame(height: Self.height)
            .overlay(alignment: .topLeading) {
                Text(verbatim: text).font(Theme.serif(17 * scale)).lineSpacing(SheetType.text.leading(size) * scale).foregroundStyle(SheetType.text.color)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 14).padding(.horizontal, 16)
            }
            .overlay(alignment: .bottom) {
                LinearGradient(colors: [SiteCard.tile.opacity(0), SiteCard.tile], startPoint: .top, endPoint: .bottom).frame(height: Self.fade)
            }
            .clipShape(RoundedRectangle(cornerRadius: SiteCard.tileCorner))
            .padding(.top, 4)
            .accessibilityHidden(true)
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
    /// Copy link's, which moves once the link has been copied.
    case copyLink(copies: Int)
}

/// A row: its mark, its words with a grey line or more under them, and something at the right margin. One line is 48 high.
/// It is a picture of a row: the sheet puts a button round it.
struct SheetRow<Under: View, Trailing: View>: View {
    @Environment(\.dynamicTypeSize) private var size
    var mark: SheetMark = .none
    var words: String
    /// A hair line stands over every row but the first of its group and one that belongs to the row over it.
    var rule = true
    /// It stands one step in: its number under the first letter of the words over it. At the accessibility sizes it has the screen's width.
    var stepped = false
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
                        .frame(width: SheetGrid.mark, height: line, alignment: stepped ? .leading : .center)
                }
            case .icon(let name, let plays, let turned):
                MovingInk(name, size: 24, plays: plays).rotationEffect(.degrees(turned)).foregroundStyle(Theme.ink)
                    .frame(width: SheetGrid.mark, height: line)
                    .accessibilityHidden(true)
            case .copyLink(let copies):
                CopyLinkInk(copies: copies).frame(width: SheetGrid.mark, height: line)
            }
            VStack(alignment: .leading, spacing: 0) {
                name(inline: large)
                under
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            trailing.frame(minHeight: line)
        }
        .padding(.vertical, 12)
        .padding(.leading, stepped && !large ? SheetGrid.mark + SheetGrid.gap : 0)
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
    init(mark: SheetMark = .none, words: String, rule: Bool = true, stepped: Bool = false, @ViewBuilder trailing: () -> Trailing) {
        self.init(mark: mark, words: words, rule: rule, stepped: stepped, under: { EmptyView() }, trailing: trailing)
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

/// At a row's right end: the black dot of the one that is being read. Every row keeps its room, so no words wrap anew when it comes.
/// It stands 6 points from the longest words, half a row's gap: with the whole gap twice as many rows would take one line more.
struct SheetDot: View {
    var shown: Bool
    var body: some View {
        Circle().fill(Theme.ink).frame(width: 9, height: 9).opacity(shown ? 1 : 0)
            .padding(.leading, 6 - SheetGrid.gap).accessibilityHidden(true)
    }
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

/// The five experiments as the website's small cards (its `.five`): the drawing on the pale pink ground, the number on a line of its own, and the
/// name. In Contents and in the Menu, and always open. Three stand in a row and two under them, two in a row in the iPad's column, and
/// fewer where the longest word of a name would break. At the accessibility sizes they are rows, as the chapters are.
struct ExperimentCards: View {
    static let gap: CGFloat = 8
    private static let padding: CGFloat = 6, inner: CGFloat = 2

    @Environment(\.dynamicTypeSize) private var size
    var rows: [SiteOutline.Row]
    /// The index's pieces, whose cards have the drawings.
    var pieces: [Piece]
    /// As many as stand in a row at the usual text.
    var most: Int
    /// What a card's identifier begins with.
    var prefix: String
    var open: (URL) -> Void
    @State private var width: CGFloat?

    var body: some View {
        if size.isAccessibilitySize {
            ForEach(rows) { r in
                button(r) { SheetRow(mark: .numeral(r.number), words: r.title, rule: r.id != rows.first?.id) }
            }
        } else {
            let n = columns
            VStack(spacing: Self.gap) {
                ForEach(Array(stride(from: 0, to: rows.count, by: n)), id: \.self) { start in
                    HStack(alignment: .top, spacing: Self.gap) {
                        ForEach(start..<(start + n), id: \.self) { slot in
                            if slot < rows.count { button(rows[slot]) { card(rows[slot]) } }
                            else { Color.clear.frame(maxWidth: .infinity, maxHeight: 0) }
                        }
                    }.fixedSize(horizontal: false, vertical: true)       // every card is as tall as the tallest of its row
                }
            }
            .frame(maxWidth: .infinity)
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
        }
    }

    private var columns: Int {
        guard let width else { return most }
        let font = SheetType.card.uiFont(size)
        let long = rows.flatMap { $0.title.split(separator: " ") }.map { (String($0) as NSString).size(withAttributes: [.font: font]).width }.max() ?? 0
        let need = long * (UIAccessibility.isBoldTextEnabled ? 1.12 : 1.02) + 2 * (Self.padding + Self.inner)
        return max(1, min(most, Int((width + Self.gap) / (need + Self.gap))))
    }

    private func button(_ r: SiteOutline.Row, @ViewBuilder _ label: () -> some View) -> some View {
        Button { open(r.url) } label: {
            label().accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(r.title)).accessibilityValue(Text(r.number))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(prefix + r.id)
    }

    private func card(_ r: SiteOutline.Row) -> some View {
        let piece = pieces.first { $0.id == r.id }
        return VStack(alignment: .leading, spacing: 0) {
            SiteCard.tile.aspectRatio(4 / 3, contentMode: .fit)
                .overlay {
                    GeometryReader { g in
                        StoredImage(url: piece.flatMap { SiteCard.drawing(for: $0) }, tint: .clear, contentMode: .fit, alt: "", fallback: piece?.card?.url)
                            .padding(.horizontal, g.size.width * 0.16).padding(.vertical, g.size.height * 0.16)
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: SiteCard.tileCorner))
                .accessibilityHidden(true)
            Text(verbatim: r.number).sheetType(.title).padding(.top, 4).padding(.horizontal, Self.inner)
            Text(verbatim: r.title).sheetType(.card).lineLimit(1).padding(.horizontal, Self.inner)
        }
        .padding(Self.padding)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .siteCard()
    }
}
