import SwiftUI
import AMCore

/// Experiments: the essay they come from, then each experiment with its number, title, line and sketch.
/// One column of the website's cards at every width (blind B-28, B-30): five cards never fall into uneven rows (2 + 2 + 1,
/// 3 + 2) or into one row of five small cards over an empty iPad. Each card is the site's card look (white, 1-pt border,
/// 13-pt corners, the drawing on its pale tile), its drawing at the left, larger as the window grows; the essay's card
/// above them is drawn the same way, so its drawing is no thumbnail beside a full-width row.
struct ExperimentsView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let groups = model.index.map(ExperimentList.groups) ?? []
        GeometryReader { g in
            let column = min(760, max(100, g.size.width - 2 * CGFloat(Layout.side)))
            // The drawing's tile: 4:3, about a third of the card on a phone, up to 240 points on an iPad.
            let tile = min(240, max(112, column * 0.32))
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        Color.clear.frame(height: 0).id(BackToTop.anchor)
                        ForEach(Array(groups.enumerated()), id: \.offset) { _, grp in
                            if let essay = grp.essay {
                                SmallCapsLabel(text: Words.fromTheEssay).padding(.top, 18).padding(.bottom, 8)
                                Button { model.go(.reader(pieceID: essay.id, fragment: nil)) } label: {
                                    ExperimentRowCard(piece: essay, number: nil, tile: tile)
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel(Text("\(Words.fromTheEssay): \(essay.title)"))
                            }
                            SmallCapsLabel(text: grp.experiments.count == 5 ? Words.fiveExperiments : Words.Tab.experiments)
                                .padding(.top, 26).padding(.bottom, 8)
                            VStack(spacing: 12) {
                                ForEach(Array(grp.experiments.enumerated()), id: \.element.id) { i, e in
                                    Button { model.presentedExperiment = ExperimentTarget(pieceID: e.id) } label: {
                                        ExperimentRowCard(piece: e, number: i + 1, tile: tile)
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityLabel(Text("\(i + 1). \(e.title)" + (e.subtitle.map { ". \($0)" } ?? "")))   // the line too (S-19)
                                }
                            }
                        }
                    }
                    .frame(width: column, alignment: .leading)
                    .padding(.bottom, 24)
                    .frame(maxWidth: .infinity)
                }
                .onChange(of: model.backToTop) { _, r in
                    if r.tab == .experiments { withAnimation { proxy.scrollTo(BackToTop.anchor, anchor: .top) } }
                }
            }
        }
    }
}

/// An experiment (or the essay) as the website's card laid on its side: the drawing on its pale 4:3 tile at the left,
/// then the number, the title and the line in the grey of `.xc-o`. At the accessibility sizes the drawing goes above
/// the words, so the title keeps the card's width.
struct ExperimentRowCard: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    var piece: Piece
    var number: Int?
    var tile: CGFloat

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10)) : AnyLayout(HStackLayout(alignment: .center, spacing: 16))
        layout {
            ZStack {
                RoundedRectangle(cornerRadius: SiteCard.tileCorner).fill(SiteCard.tile)
                StoredImage(url: SiteCard.drawing(for: piece), tint: .clear, contentMode: .fit, alt: "", fallback: piece.card?.url)
                    .padding(tile * 0.12)
            }
            .frame(width: tile, height: tile * 0.75)
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                if let number {
                    Text("\(number)").font(Theme.serif(20)).foregroundStyle(Theme.ink)
                }
                Text(piece.title)
                    .font(Theme.serif(tile > 180 ? 22 : 18, relativeTo: .headline))
                    .foregroundStyle(Theme.ink)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                if number != nil, let line = piece.subtitle {
                    Text(line)
                        .font(Theme.serif(tile > 180 ? 16 : 14, relativeTo: .footnote))
                        .foregroundStyle(Theme.grey)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .siteCard()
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
