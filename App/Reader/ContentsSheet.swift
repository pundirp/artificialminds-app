import SwiftUI
import AMCore

struct ContentsEntry: Identifiable, Hashable {
    var id: String
    var title: String
    var number: String?
}

/// Contents: the article's card, then its chapters, experiments and appendix in the rows Search has.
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
        var nested = false
        var url: URL?
    }

    private var rows: [Row] {
        if let piece, let index = model.index, !(piece.chapters.isEmpty && piece.appendix.isEmpty) {
            return SiteOutline.rows(of: piece, in: index).map {
                Row(id: $0.id, part: $0.part, number: $0.number, title: $0.title, nested: $0.nested,
                    url: $0.part == .experiments ? $0.url : nil)
            }
        }
        return chapters.map { Row(id: $0.id, part: .chapters, number: $0.number ?? "", title: $0.title) }
            + appendix.map { Row(id: $0.id, part: .appendix, number: $0.number ?? "", title: $0.title) }
    }

    var body: some View {
        let rows = self.rows
        VStack(alignment: .leading, spacing: 0) {
            header
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        if let piece {
                            Button { drag.tap { go("") } } label: {
                                ContentsCard(piece: piece, number: model.index.map { SiteOutline.number(of: piece, in: $0) } ?? "")
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("contents-card")
                        }
                        ForEach(SiteOutline.Part.allCases, id: \.rawValue) { part in
                            let own = rows.filter { $0.part == part }
                            if !own.isEmpty {
                                OutlineLabel(text: part.label, flush: true)
                                ForEach(own) { row($0) }
                            }
                        }
                    }
                    .padding(.horizontal, CGFloat(Layout.side))
                    .padding(.bottom, 44)
                    .watchesDrags(drag)
                }
                .accessibilityIdentifier("contents-list")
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

    private var header: some View {
        ZStack {
            Text(Words.contents)
                .font(OutlineType.section.font).foregroundStyle(Theme.ink)
                .accessibilityIdentifier("contents-heading")
                .accessibilityAddTraits(.isHeader)
            HStack {
                Spacer()
                Button { if let onClose { onClose() } else { dismiss() } } label: {
                    InkIcon("am-close", size: 20).foregroundStyle(Theme.ink)
                        .frame(width: 36, height: 36)
                        .background(Circle().fill(Theme.tint))
                        .frame(width: 44, height: 44)      // a 44-point target round the 36-point circle
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Words.close)
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)       // as Search's
        .padding(.leading, CGFloat(Layout.side)).padding(.trailing, CGFloat(Layout.side) - 4)
        .padding(.vertical, 4)
    }

    private func row(_ r: Row) -> some View {
        let here = r.id == current
        return Button { drag.tap { if let url = r.url { open(url) } else { go(r.id) } } } label: {
            OutlineSectionRow(number: r.number, title: r.title, nested: r.nested, flush: true, current: here)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("contents-" + r.id)
        .accessibilityAddTraits(here ? .isSelected : [])
        .id(r.id)
    }
}

/// The share sheet's card, with the article's number before its title.
private struct ContentsCard: View {
    @Environment(\.dynamicTypeSize) private var size
    var piece: Piece
    var number: String

    var body: some View {
        // At the accessibility sizes the words have the sheet's width, under the drawing.
        let layout = size.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(alignment: .center, spacing: 14))
        layout {
            StoredImage(url: piece.listPicture?.url, tint: .clear, contentMode: .fit, alt: "")
                .blendMode(.multiply)
                .frame(width: 52, height: 37)
                .frame(width: 64, height: 46)
                .background(Theme.red.opacity(0.045))
                .compositingGroup()
                .clipShape(RoundedRectangle(cornerRadius: 6))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: number.isEmpty ? piece.title : number + "  " + piece.title)
                    .font(OutlineType.section.font).foregroundStyle(Theme.ink)
                    .lineSpacing(OutlineType.section.lineSpacing(size))
                Text(verbatim: ContentIndex.siteHost)
                    .font(OutlineType.sentence.font).foregroundStyle(Theme.grey)
            }
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.top, 4).padding(.bottom, 14)
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(piece.title)).accessibilityValue(Text(number))
    }
}
