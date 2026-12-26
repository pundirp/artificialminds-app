import SwiftUI
import AMCore

/// One line of Search or of the site map: an article's card, a group's name, a chapter, a sentence, or "Show 9 more".
struct SearchItemRow: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dynamicTypeSize) private var size
    /// The mark's column grows with the text up to the largest standard size. At the accessibility sizes the numbers stand
    /// in the line, so that the words have the screen's width.
    @ScaledMetric(relativeTo: .body) private var scaled: CGFloat = SheetGrid.mark
    var item: OutlineItem
    var tap: () -> Void

    private var inline: Bool { size.isAccessibilitySize }
    private var mark: CGFloat { max(SheetGrid.mark, scaled) }
    /// Where a row's words and the grey lines begin, from the margin.
    private var edge: CGFloat { inline ? 0 : mark + SheetGrid.gap }

    var body: some View {
        switch item.kind {
        case .rule:
            Color.clear.frame(height: 14).accessibilityHidden(true)
        case .label:
            SheetLabel(text: item.text)
                .padding(.top, 24).padding(.bottom, 8)
                .frame(maxWidth: .infinity, alignment: .leading)
        case .article:
            let piece = model.index?.pieces.first { $0.id == item.articleID }
            Button(action: tap) {
                ArticleCard(number: item.number, title: item.text, drawing: piece.flatMap(SiteCard.drawing), fallback: piece?.card?.url)
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(.isHeader)
        case .section:
            Button(action: tap) { section }.buttonStyle(.plain)
                .padding(.top, item.underCard ? 8 : 0)
        case .sentence:
            Button(action: tap) {
                sentence.sheetType(.small).foregroundStyle(Theme.grey)
                    .padding(.bottom, 10)
                    .padding(.leading, edge)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(FingerRoom())
                    .accessibilityLabel(Text(verbatim: item.text))
            }
            .buttonStyle(.plain)
            .padding(.top, item.underCard ? 8 : 0)
        case .more:
            Button(action: tap) {
                Text(item.text).underline(color: Theme.hair).sheetType(.small).foregroundStyle(Theme.grey)
                    .padding(.bottom, 10)
                    .contentShape(FingerRoom())
            }
            .buttonStyle(.plain)
            .padding(.leading, edge)
        }
    }

    private var section: some View {
        HStack(alignment: .firstTextBaseline, spacing: SheetGrid.gap) {
            if !inline {
                Text(item.number).monospacedDigit().lineLimit(1).fixedSize()
                    .font(SheetType.small.font).foregroundStyle(Theme.grey)
                    .frame(width: mark)
            }
            (inline && !item.number.isEmpty
                ? Text("\(Text(verbatim: item.number + "  ").foregroundStyle(Theme.grey))\(Text(verbatim: item.text))") : Text(verbatim: item.text))
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .sheetType(.text).foregroundStyle(Theme.ink)
        .padding(.vertical, 12)
        .overlay(alignment: .top) { if !item.first { Rectangle().fill(Theme.hair).frame(height: 1) } }
        .contentShape(Rectangle())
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

/// A line lower than a finger needs takes the touch in the space over and under it too.
private struct FingerRoom: Shape {
    func path(in rect: CGRect) -> Path { Path(rect.insetBy(dx: 0, dy: min(0, (rect.height - 44) / 2))) }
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
