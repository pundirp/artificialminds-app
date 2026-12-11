import SwiftUI
import AMCore

/// Experiments: the essay they come from, then each experiment with its number, title, line and sketch.
struct ExperimentsView: View {
    @Environment(AppModel.self) private var model
    @State private var columns = 2

    var body: some View {
        let groups = model.index.map(ExperimentList.groups) ?? []
        ScrollViewReader { proxy in
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Color.clear.frame(height: 0).id(BackToTop.anchor)
                ForEach(Array(groups.enumerated()), id: \.offset) { _, g in
                    // The essay as the website's short card (its "From the essay" link), then the experiments as its
                    // cards under "The five experiments" (sitting 13: the site's card look).
                    if let essay = g.essay {
                        SmallCapsLabel(text: Words.fromTheEssay).padding(.top, 18).padding(.bottom, 8)
                        Button { model.go(.reader(pieceID: essay.id, fragment: nil)) } label: { ArticleCard(piece: essay) }
                            .buttonStyle(.plain)
                            .frame(maxWidth: 560, alignment: .leading)   // a short card, not a bar across an iPad (B-12)
                            .accessibilityLabel(Text("\(Words.fromTheEssay): \(essay.title)"))
                    }
                    SmallCapsLabel(text: g.experiments.count == 5 ? Words.fiveExperiments : Words.Tab.experiments)
                        .padding(.top, 26).padding(.bottom, 8)
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10, alignment: .top), count: columns),
                              alignment: .leading, spacing: 10) {
                        ForEach(Array(g.experiments.enumerated()), id: \.element.id) { i, e in
                            Button { model.presentedExperiment = ExperimentTarget(pieceID: e.id) } label: {
                                ExperimentCard(piece: e, number: i + 1)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(Text("\(i + 1). \(e.title)"))
                        }
                    }
                }
            }
            .frame(maxWidth: 1100, alignment: .leading)
            .padding(.horizontal, Layout.side)
            .padding(.bottom, 24)
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { w in
                let c = w >= 900 ? 5 : w >= 600 ? 3 : 2
                if c != columns { columns = c }
            }
            .frame(maxWidth: .infinity)
        }
        .onChange(of: model.backToTop) { _, r in
            if r.tab == .experiments { withAnimation { proxy.scrollTo(BackToTop.anchor, anchor: .top) } }
        }
        }
    }
}

/// An experiment, full screen, under the app's own bar: Close, its name, Share (the address only).
/// The page gets no bridge at all (mock round 9, item 4; Guideline 4.7.2).
struct ExperimentScreen: View {
    @Environment(AppModel.self) private var model
    @ScaledMetric(relativeTo: .body) private var bodySize: CGFloat = 17
    @Environment(\.dismiss) private var dismiss
    var pieceID: String

    var body: some View {
        let piece = model.piece(pieceID)
        NavigationStack {
            Group {
                if let piece {
                    SiteWebView(model: model, url: piece.url, piece: piece, bridge: false,
                                textFactor: model.textFactor(for: piece, dynamicTypeScale: Double(bodySize / 17)), onEvent: { _ in })
                } else {
                    Text(Words.pageWithdrawn).font(Theme.serif(19))
                }
            }
            .navigationTitle(piece?.title ?? Words.experiment)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button(Words.close) { dismiss() } }
                ToolbarItem(placement: .topBarTrailing) {
                    if let piece { ShareLink(item: piece.url) { InkIcon("am-share", size: 26) }.accessibilityLabel(Words.share) }
                }
            }
        }
    }
}
