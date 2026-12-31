import SwiftUI
import AMCore

struct ContentsEntry: Identifiable, Hashable {
    var id: String
    var title: String
    var number: String?
}

/// Contents: the article's card, then its chapters, experiments and appendix.
struct ContentsSheet: View {
    @Environment(AppModel.self) private var model
    var piece: Piece?
    var current: String? = nil
    /// The page's own headings, for a piece the index lists no chapters of.
    var chapters: [ContentsEntry]
    var appendix: [ContentsEntry]
    /// The iPad's column closes itself; the sheet is dismissed.
    var onClose: (() -> Void)? = nil
    /// Opens another page: an experiment.
    var open: (URL) -> Void
    /// Goes to a place on this page: an element id, or nothing for its top.
    var go: (String) -> Void
    @Environment(\.dismiss) private var dismiss

    @State private var browsing = false
    @State private var manuallyScrolled = false
    /// A finger that scrolls the list, or slides over it, opens nothing in it.
    @State private var drag = DragGuard()

    private struct Row: Identifiable {
        var id: String
        var part: SiteOutline.Part
        var number: String
        var title: String
        /// It belongs to the row over it.
        var nested = false
        /// A numbered section, one step in.
        var stepped = false
    }

    /// The experiments of this article, as the site map has them.
    private var experiments: [SiteOutline.Row] {
        guard let piece, let index = model.index else { return [] }
        return SiteOutline.rows(of: piece, in: index).filter { $0.part == .experiments }
    }

    private var rows: [Row] {
        if let piece, let index = model.index, !(piece.chapters.isEmpty && piece.appendix.isEmpty) {
            return SiteOutline.rows(of: piece, in: index, sections: true).map {
                Row(id: $0.id, part: $0.part, number: $0.number, title: $0.title, nested: $0.nested, stepped: $0.section)
            }
        }
        return chapters.map { Row(id: $0.id, part: .chapters, number: $0.number ?? "", title: $0.title) }
            + appendix.map { Row(id: $0.id, part: .appendix, number: $0.number ?? "", title: $0.title) }
    }

    var body: some View {
        let rows = self.rows
        VStack(alignment: .leading, spacing: 0) {
            SheetHeader(close: Words.close, escape: false) { if let onClose { onClose() } else { dismiss() } } lead: {
                SheetTitle(text: Words.contents, id: "contents-heading")
            }
            .onSheetGrid()
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        if let piece {
                            Button { drag.tap { go("") } } label: {
                                ArticleCard(number: model.index.map { SiteOutline.number(of: piece, in: $0) } ?? "",
                                            title: SharedPage.title(of: piece) ?? piece.title, drawing: SiteCard.drawing(for: piece), fallback: piece.card?.url)
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("contents-card")
                        }
                        ForEach(SiteOutline.Part.allCases, id: \.rawValue) { part in
                            let own = rows.filter { $0.part == part }
                            if !own.isEmpty {
                                SheetHeading(text: part.label, first: piece == nil && own.first?.id == rows.first?.id)
                                if part == .experiments {
                                    ExperimentCards(rows: experiments, pieces: model.index?.pieces ?? [], most: onClose == nil ? 3 : 2, prefix: "contents-") { url in
                                        drag.tap { open(url) }
                                    }
                                } else { ForEach(own) { row($0, first: $0.id == own.first?.id) } }
                            }
                        }
                    }
                    .padding(.top, SheetGrid.first)
                    .padding(.bottom, SheetGrid.foot)
                    .onSheetGrid()
                    .watchesDrags(drag)
                }
                .accessibilityIdentifier("contents-list")
                .overlay(alignment: .top) { Theme.paper.frame(height: 40).allowsHitTesting(false).accessibilityHidden(true) }
                .onScrollPhaseChange { _, phase in
                    browsing = phase != .idle
                    if phase == .interacting || phase == .decelerating { manuallyScrolled = true }
                }
                // A turn can shrink the viewport and rewrap the rows in separate passes.
                // Follow both sizes, never the scroll offset. A deliberate scroll takes
                // priority until another selection or a new presentation of Contents.
                .onScrollGeometryChange(for: [CGSize].self) { geometry in
                    [geometry.containerSize, geometry.contentSize]
                } action: { _, _ in
                    guard !browsing, !manuallyScrolled, let current else { return }
                    proxy.scrollTo(current)
                }
                .onChange(of: current, initial: true) {
                    // The sheet opens with a selection. The sidebar can receive it
                    // later, when the reader restores its place. No anchor means
                    // only the minimum scroll needed to reveal the row.
                    guard !browsing, let current else { return }
                    manuallyScrolled = false
                    proxy.scrollTo(current)
                }
            }
        }
        .background(Theme.paper)
    }

    private func row(_ r: Row, first: Bool) -> some View {
        let here = r.id == current
        return Button { drag.tap { go(r.id) } } label: {
            SheetRow(mark: .numeral(r.number), words: r.title, rule: !first && !r.nested, stepped: r.stepped) { SheetDot(shown: here) }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(r.title)).accessibilityValue(Text(r.number))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("contents-" + r.id)
        .accessibilityAddTraits(here ? .isSelected : [])
        .id(r.id)
    }
}
