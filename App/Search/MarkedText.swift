import SwiftUI
import AMCore

/// Home's introduction, opened from Search: a text with the found line on a pale band in the pink of the cards. Nothing turns bold.
struct MarkedText: View {
    var text: String
    var spans: [MatchSpan]

    init(_ text: String, _ spans: [MatchSpan]) { self.text = text; self.spans = spans }

    var body: some View {
        if spans.isEmpty { words.multilineTextAlignment(.leading) }
        else { words.textRenderer(MatchBands()).multilineTextAlignment(.leading) }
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
