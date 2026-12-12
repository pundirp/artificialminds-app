import SwiftUI
import AMCore

/// Experiments: the essay they come from, then each experiment with its number, title, line and sketch.
struct ExperimentsView: View {
    @Environment(AppModel.self) private var model
    @State private var columns = 2

    var body: some View {
        let groups = model.index.map(ExperimentList.groups) ?? []
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(groups.enumerated()), id: \.offset) { _, g in
                    // The essay as the website's short card (its "From the essay" link), then the experiments as its
                    // cards under "The five experiments" (sitting 13: the site's card look).
                    if let essay = g.essay {
                        SmallCapsLabel(text: Words.fromTheEssay).padding(.top, 18).padding(.bottom, 8)
                        Button { model.go(.reader(pieceID: essay.id, fragment: nil)) } label: { ArticleCard(piece: essay) }
                            .buttonStyle(.plain)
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
            .padding(.horizontal, Layout.side)
            .padding(.bottom, 24)
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { w in
                let c = w >= 900 ? 5 : w >= 600 ? 3 : 2
                if c != columns { columns = c }
            }
        }
    }
}

/// An experiment, full screen, under the app's own bar: Close, its name, Share (the address only).
/// The page gets no bridge at all (mock round 9, item 4; Guideline 4.7.2).
struct ExperimentScreen: View {
    enum LoadState { case waiting, slow, shown, failed }
    @State private var state = LoadState.waiting
    @State private var attempt = 0
    @State private var shareTarget: ShareTarget?
    @Environment(AppModel.self) private var model
    @ScaledMetric(relativeTo: .body) private var bodySize: CGFloat = 17
    @Environment(\.dismiss) private var dismiss
    var pieceID: String

    var body: some View {
        let piece = model.piece(pieceID)
        NavigationStack {
            Group {
                if let piece {
                    // The reader's states (tester C-02, B-23): a spinner after 2.5 s, "This did not load." with Try
                    // again on a failure or after 15 s; never a blank page for good.
                    ZStack {
                        SiteWebView(model: model, url: piece.url, piece: piece, bridge: false,
                                    textFactor: model.textFactor(for: piece, dynamicTypeScale: Double(bodySize / 17)),
                                    onEvent: { e in
                                        switch e {
                                        case .loaded:
                                            if state != .shown { model.trace("state: shown") }
                                            state = .shown
                                        case .failed(let err):
                                            // A load stopped by Close is not a failure (review R-04).
                                            if (err as NSError).domain == NSURLErrorDomain && (err as NSError).code == NSURLErrorCancelled { break }
                                            state = .failed; model.noteNetworkFailure(err)
                                        case .processGone: state = .failed   // never a white page (review R-01)
                                        case .needsNewView: attempt += 1
                                        default: break
                                        }
                                    })
                            .id(attempt)
                            // Never hidden, not even nearly: WebKit may not draw a view it thinks cannot be seen, and
                            // the experiment then stayed white after it loaded (run 48909812020, iPad, 8 s; testers
                            // A14, B-23, C-02). The page is white until its text comes; the spinner shows over it.
                        switch state {
                        case .slow: ProgressView().progressViewStyle(.circular).tint(Theme.ink)
                        case .failed:
                            VStack(spacing: 16) {
                                Text(Words.didNotLoad).font(Theme.serif(19)).foregroundStyle(Theme.inkSoft)
                                Button(Words.tryAgain) { attempt += 1; state = .waiting }.buttonStyle(PillButtonStyle())
                            }
                        default: EmptyView()
                        }
                        if AppModel.tracing {
                            Text(model.readerTrace.joined(separator: "\n")).font(.system(size: 1)).opacity(0.01)
                                .allowsHitTesting(false).accessibilityIdentifier("experiment-trace")
                        }
                    }
                    .onAppear { model.traceOpen("experiment \(piece.id)") }
                    .task(id: attempt) {
                        try? await Task.sleep(for: .seconds(FetchPolicy.slowAfter))
                        guard !Task.isCancelled else { return }   // Try again or Close (review R-04)
                        if state == .waiting { state = .slow }
                        try? await Task.sleep(for: .seconds(FetchPolicy.giveUpAfter - FetchPolicy.slowAfter))
                        guard !Task.isCancelled else { return }
                        if state != .shown { state = .failed; model.noteNetworkFailure(URLError(.timedOut)) }
                    }
                } else {
                    Text(Words.pageWithdrawn).font(Theme.serif(19))
                }
            }
            .sheet(item: $shareTarget) { t in
                ShareSheet(url: t.url, title: t.title, image: t.image, onDone: { shareTarget = nil }).presentationDetents([.medium, .large])
            }
            .navigationTitle(piece?.title ?? Words.experiment)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                // Escape closes, as in the reader (review R-22, tester B-19).
                ToolbarItem(placement: .topBarLeading) { Button(Words.close) { dismiss() }.keyboardShortcut(.cancelAction) }
                ToolbarItem(placement: .topBarTrailing) {
                    if let piece {
                        Button { Task { shareTarget = await ShareTarget.make(model, url: piece.url, title: piece.title, picture: piece.listPicture?.url) } }
                            label: { InkIcon("am-share", size: 26) }.accessibilityLabel(Words.share)
                    }
                }
            }
        }
    }
}
