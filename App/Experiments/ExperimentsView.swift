import SwiftUI
import AMCore

/// Experiments: the essay they come from, then each experiment with its number, title, line and sketch.
struct ExperimentsView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let groups = model.index.map(ExperimentList.groups) ?? []
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                ForEach(Array(groups.enumerated()), id: \.offset) { _, g in
                    if let essay = g.essay {
                        Button { model.go(.reader(pieceID: essay.id, fragment: nil)) } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    SmallCapsLabel(text: Words.fromTheEssay)
                                    Text(essay.title).font(Theme.serif(19).italic()).foregroundStyle(Theme.ink)
                                }
                                Spacer()
                                Image(systemName: "chevron.right").foregroundStyle(Theme.grey)
                            }
                            .padding(.vertical, 14)
                            .overlay(alignment: .bottom) { Rectangle().fill(Theme.ink).frame(height: 1) }
                        }
                        .buttonStyle(.plain)
                    }
                    ForEach(Array(g.experiments.enumerated()), id: \.element.id) { i, e in
                        if i > 0 { Rectangle().fill(Theme.hair).frame(height: 1) }
                        Button { model.presentedExperiment = ExperimentTarget(pieceID: e.id) } label: {
                            HStack(alignment: .top, spacing: 14) {
                                Text("\(i + 1)").font(Theme.serif(21)).foregroundStyle(Theme.grey).frame(width: 22, alignment: .leading)
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(e.title).font(Theme.serif(21, relativeTo: .title3)).foregroundStyle(Theme.ink)
                                    if let line = e.subtitle { Text(line).font(Theme.serif(17)).foregroundStyle(Theme.inkSoft) }
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                if let sketch = e.card {
                                    StoredImage(url: sketch.url, tint: Theme.paper, contentMode: .fit, alt: "")
                                        .frame(width: 112, height: 84).accessibilityHidden(true)
                                }
                            }
                            .padding(.vertical, 18)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.horizontal, Layout.side)
        }
    }
}

/// An experiment, full screen, under the app's own bar: Close, its name, Share (the address only).
/// The page gets no bridge at all (mock round 9, item 4; Guideline 4.7.2).
struct ExperimentScreen: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    var pieceID: String

    var body: some View {
        let piece = model.piece(pieceID)
        NavigationStack {
            Group {
                if let piece {
                    SiteWebView(model: model, url: piece.url, piece: piece, bridge: false, onEvent: { _ in })
                } else {
                    Text(Words.pageWithdrawn).font(Theme.serif(19))
                }
            }
            .navigationTitle(piece?.title ?? Words.experiment)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button(Words.close) { dismiss() } }
                ToolbarItem(placement: .topBarTrailing) {
                    if let piece { ShareLink(item: piece.url) { Image(systemName: "square.and.arrow.up") }.accessibilityLabel(Words.share) }
                }
            }
        }
    }
}
