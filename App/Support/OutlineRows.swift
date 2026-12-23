import SwiftUI
import UIKit
import AMCore

/// The rows Search and an article's Contents share: one typeface, regular, in three sizes. The numbers stand in columns
/// of their own, so every title starts on one line down the page.
@MainActor
enum OutlineType {
    /// An article 20 points, a section 17, a sentence and every label 15.
    case article, section, sentence

    var size: CGFloat { switch self { case .article: 20; case .section: 17; case .sentence: 15 } }
    private var line: CGFloat { switch self { case .article: 26; case .section: 24; case .sentence: 22 } }
    private var row: CGFloat { switch self { case .article: 52; case .section, .sentence: 44 } }
    private var style: Font.TextStyle { switch self { case .article: .title3; case .section: .body; case .sentence: .subheadline } }
    private var uiStyle: UIFont.TextStyle { switch self { case .article: .title3; case .section: .body; case .sentence: .subheadline } }

    var font: Font { Theme.serif(size, relativeTo: style) }

    /// The height of one line of the house serif, for a size of 1.
    private static let height: CGFloat = (UIFont(name: "Iowan Old Style", size: 100)?.lineHeight ?? 120) / 100

    /// The space over and under a row's words, so that a one-line row is `row` high and a longer one keeps the same space.
    var pad: CGFloat { (row - size * Self.height) / 2 }

    func lineSpacing(_ text: DynamicTypeSize) -> CGFloat {
        let traits = UITraitCollection(preferredContentSizeCategory: PlainSearchField.category(text))
        return max(0, line - size * Self.height) * UIFontMetrics(forTextStyle: uiStyle).scaledValue(for: 100, compatibleWith: traits) / 100
    }
}

/// The left edges, from the list's own. They grow with the text up to the largest standard size. At the accessibility
/// sizes the numbers stand in the line, before the title, so that the words have the screen's width.
@MainActor
struct OutlineEdges {
    var inline: Bool
    var number, title, label, section, sentence, nested, nestedSentence: CGFloat

    /// `flush`: Contents, which has no column of article numbers.
    init(_ size: DynamicTypeSize, flush: Bool = false) {
        inline = size.isAccessibilitySize
        if inline {
            number = 0; title = 0
            section = flush ? 0 : 10
            label = section; sentence = section + 10; nested = section + 10; nestedSentence = section + 20
            return
        }
        let traits = UITraitCollection(preferredContentSizeCategory: PlainSearchField.category(size))
        let s = max(1, UIFontMetrics(forTextStyle: .body).scaledValue(for: 100, compatibleWith: traits) / 100)
        number = 28 * s; title = 38 * s
        section = (flush ? 32 : 62) * s
        label = section; sentence = section + 16 * s; nested = section + 30 * s; nestedSentence = section + 46 * s
    }
}

/// An article: its number in the first column, its title beside it.
struct OutlineArticleRow: View {
    @Environment(\.dynamicTypeSize) private var size
    var number: String
    var title: String
    var spans: [MatchSpan] = []

    var body: some View {
        let edges = OutlineEdges(size)
        HStack(alignment: .firstTextBaseline, spacing: 0) {
            if !edges.inline {
                Text(number).monospacedDigit().lineLimit(1).fixedSize()
                    .frame(width: edges.number, alignment: .trailing)
                    .padding(.trailing, edges.title - edges.number)
            }
            MarkedText(title, spans, before: edges.inline ? number : "")
                .lineSpacing(OutlineType.article.lineSpacing(size))
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .font(OutlineType.article.font).foregroundStyle(Theme.ink)
        .padding(.vertical, OutlineType.article.pad)
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(title)).accessibilityValue(Text(number))
    }
}

/// "Chapters", "Experiments", "Appendix": a plain grey word at the sections' edge, nearer its own rows than those above.
struct OutlineLabel: View {
    @Environment(\.dynamicTypeSize) private var size
    var text: String
    var spans: [MatchSpan] = []
    var flush = false

    var body: some View {
        MarkedText(text, spans)
            .font(OutlineType.sentence.font).foregroundStyle(Theme.grey)
            .padding(.top, 19).padding(.bottom, 3)
            .padding(.leading, OutlineEdges(size, flush: flush).label)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// A chapter, an experiment or a part of the appendix.
struct OutlineSectionRow: View {
    @Environment(\.dynamicTypeSize) private var size
    var number: String
    var title: String
    var spans: [MatchSpan] = []
    var nested = false
    var flush = false
    /// The place being read: its number in black and a dot at the right.
    var current = false

    var body: some View {
        let edges = OutlineEdges(size, flush: flush)
        let type: OutlineType = nested ? .sentence : .section
        let start = nested ? edges.nested : edges.section
        HStack(alignment: .firstTextBaseline, spacing: 0) {
            if !edges.inline {
                Text(number).monospacedDigit().lineLimit(1).fixedSize()
                    .font(OutlineType.sentence.font)
                    .foregroundStyle(current ? Theme.ink : Theme.grey)
                    .frame(width: start - 8, alignment: .trailing)
                    .padding(.trailing, 8)
            }
            MarkedText(title, spans, before: edges.inline ? number : "", beforeColor: current ? Theme.ink : Theme.grey)
                .lineSpacing(type.lineSpacing(size))
                .padding(.leading, edges.inline ? start : 0)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .font(type.font).foregroundStyle(Theme.ink)
        .padding(.vertical, type.pad)
        .padding(.trailing, current ? 17 : 0)
        .overlay(alignment: .trailing) {
            if current { Circle().fill(Theme.ink).frame(width: 9, height: 9) }
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(title)).accessibilityValue(Text(number))
    }
}

/// A sentence that has the word.
struct OutlineSentenceRow: View {
    @Environment(\.dynamicTypeSize) private var size
    var text: String
    var spans: [MatchSpan]
    var nested = false
    /// Straight under its section: it stands close to it.
    var close = false

    var body: some View {
        let edges = OutlineEdges(size)
        MarkedText(text, spans)
            .lineSpacing(OutlineType.sentence.lineSpacing(size))
            .font(OutlineType.sentence.font).foregroundStyle(Theme.inkSoft)
            .padding(.top, close ? 4 : OutlineType.sentence.pad)
            .padding(.bottom, OutlineType.sentence.pad)
            .padding(.leading, nested ? edges.nestedSentence : edges.sentence)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
            .accessibilityLabel(Text(verbatim: text))
    }
}

/// The whole site map in Search's rows, for a list that has no search of its own.
struct SiteMapList: View {
    @Environment(AppModel.self) private var model
    /// The list's drags: a finger that scrolls it opens nothing.
    var drag: DragGuard
    var select: (URL) -> Void

    var body: some View {
        LazyVStack(alignment: .leading, spacing: 0) {
            ForEach(model.index.map { OutlineLayout.map(SiteOutline(index: $0)) } ?? []) { item in
                switch item.kind {
                case .rule: OutlineRule()
                case .label: OutlineLabel(text: item.text)
                default:
                    Button { drag.tap { if let url = item.url { select(url) } } } label: {
                        if item.kind == .article { OutlineArticleRow(number: item.number, title: item.text) }
                        else { OutlineSectionRow(number: item.number, title: item.text, nested: item.nested) }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

/// The hair line between two articles.
struct OutlineRule: View {
    var body: some View {
        Rectangle().fill(Theme.hair).frame(height: 1).padding(.top, 8).padding(.bottom, 7).accessibilityHidden(true)
    }
}

/// A text with the typed words on a pale band in the pink of the cards. Nothing turns bold.
struct MarkedText: View {
    var text: String
    var spans: [MatchSpan]
    /// A number that stands in the line before the words, at the accessibility sizes.
    var before = ""
    var beforeColor = Theme.ink

    init(_ text: String, _ spans: [MatchSpan] = [], before: String = "", beforeColor: Color = Theme.ink) {
        self.text = text; self.spans = spans; self.before = before; self.beforeColor = beforeColor
    }

    var body: some View {
        if spans.isEmpty { whole.multilineTextAlignment(.leading) }
        else { whole.textRenderer(MatchBands()).multilineTextAlignment(.leading) }
    }

    private var whole: Text {
        guard !before.isEmpty else { return words }
        return Text("\(Text(verbatim: before + "  ").foregroundStyle(beforeColor))\(words)")
    }

    private var words: Text {
        guard !spans.isEmpty else { return Text(verbatim: text) }
        let scalars = Array(text.unicodeScalars)
        let piece = { (from: Int, to: Int) in Text(verbatim: String(String.UnicodeScalarView(scalars[from..<to]))) }
        var out = Text(verbatim: "")
        var at = 0
        for s in spans where s.start >= at && s.end <= scalars.count && s.end > s.start {
            out = Text("\(out)\(piece(at, s.start))\(piece(s.start, s.end).foregroundStyle(Theme.ink).customAttribute(MatchMark()))")
            at = s.end
        }
        return Text("\(out)\(piece(at, scalars.count))")
    }
}

private struct MatchMark: TextAttribute {}

private struct MatchBands: TextRenderer {
    var displayPadding: EdgeInsets { EdgeInsets(top: 2, leading: 3, bottom: 2, trailing: 3) }

    func draw(layout: Text.Layout, in context: inout GraphicsContext) {
        for line in layout {
            var bands: [CGRect] = []
            for run in line where run[MatchMark.self] != nil {
                let box = run.typographicBounds.rect
                // Two words of the query side by side share one band, with the space between them.
                if let last = bands.last, box.minX - last.maxX < box.height * 0.35 { bands[bands.count - 1] = last.union(box) }
                else { bands.append(box) }
            }
            for b in bands {
                context.fill(Path(roundedRect: b.insetBy(dx: -2, dy: -1), cornerRadius: 3), with: .color(Theme.red.opacity(0.11)))
            }
        }
        for line in layout { context.draw(line) }
    }
}
