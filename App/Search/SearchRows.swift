import SwiftUI
import AMCore

/// One line of Search or of the site map: an article's card, a group's name, a chapter, a sentence, or "Show 9 more".
struct SearchItemRow: View {
    @Environment(AppModel.self) private var model
    var item: OutlineItem
    var tap: () -> Void

    var body: some View {
        switch item.kind {
        case .rule:
            Color.clear.frame(height: SheetGrid.between).accessibilityHidden(true)
        case .label:
            SheetHeading(text: item.text)
        case .article:
            let piece = model.index?.pieces.first { $0.id == item.articleID }
            Button(action: tap) {
                ArticleCard(number: item.number, title: item.text, drawing: piece.flatMap(SiteCard.drawing), fallback: piece?.card?.url)
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(.isHeader)
        case .section:
            Button(action: tap) {
                SheetRow(mark: .numeral(item.number), words: item.text, rule: !item.first && !item.nested)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Text(item.text)).accessibilityValue(Text(item.number))
            }
            .buttonStyle(.plain)
            .padding(.top, item.underCard ? SheetGrid.first : 0)
        case .sentence:
            Button(action: tap) {
                SecondaryText(text: sentence).contentShape(FingerRoom()).accessibilityLabel(Text(verbatim: item.text))
            }
            .buttonStyle(.plain)
            .padding(.top, item.underCard ? SheetGrid.first : 0)
        case .more:
            Button(action: tap) {
                SecondaryText(text: Text(item.text).underline(color: Theme.hair)).fixedSize().contentShape(FingerRoom())
            }
            .buttonStyle(.plain)
        }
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
