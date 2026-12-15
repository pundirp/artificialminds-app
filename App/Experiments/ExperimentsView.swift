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
                .remembersScroll(LastPlace.experimentsOffset)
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
    enum LoadState { case waiting, slow, shown, failed }
    @State private var state = LoadState.waiting
    @State private var attempt = 0
    @State private var shareAnchor: CGRect = .zero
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
                                    onKey: { k in if k == "escape" { dismiss() } },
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
                                        // A link in the experiment ("From the essay", "Back to the essay", another page):
                                        // the route it names (tester A retest R2-a-01: every such tap did nothing, the
                                        // event was dropped here).
                                        case .navigate(let route):
                                            model.nextReaderAtTop = true; model.go(route); model.nextReaderAtTop = false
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
                            CountTraceLabel()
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
            .navigationTitle(piece?.title ?? Words.experiment)
#if targetEnvironment(macCatalyst)
            // The Mac: the app's own bar (App/Mac/MacBar.swift), as the tab screens'.
            .macBar { closeButton } title: { titleView(piece) } trailing: { shareButton(piece) }
#else
            .navigationBarTitleDisplayMode(.inline)
            // The tab screens' bar (B-14): bare items, the title in Iowan small capitals 17.
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { closeButton }
                .sharedBackgroundVisibility(.hidden)
                ToolbarItem(placement: .principal) { titleView(piece) }
                ToolbarItem(placement: .topBarTrailing) { shareButton(piece) }
                .sharedBackgroundVisibility(.hidden)
            }
#endif
            .background { KeyCatcher(escape: { dismiss() }).frame(width: 1, height: 1).accessibilityHidden(true) }   // Escape (B-19)
            .accessibilityAction(.escape) { dismiss() }   // VoiceOver's two-finger scrub closes (hunt app-review-3)
        }
    }

    /// Escape closes, as in the reader (review R-22, tester B-19).
    private var closeButton: some View {
        Button { dismiss() } label: { Text(Words.close).font(Theme.serif(17, relativeTo: .body)).foregroundStyle(Theme.ink) }
            .keyboardShortcut(.cancelAction)
    }

    private func titleView(_ piece: Piece?) -> some View {
        SmallCapsLabel(text: piece?.title ?? Words.experiment, color: Theme.ink)
            .font(Theme.serif(17, relativeTo: .headline).lowercaseSmallCaps())
            .lineLimit(1).minimumScaleFactor(0.6)
            .accessibilityAddTraits(.isHeader)
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }

    @ViewBuilder private func shareButton(_ piece: Piece?) -> some View {
        if let piece {
            #if targetEnvironment(macCatalyst)
            // The Mac: the system's share menu, anchored to this button (a share sheet inside a sheet has
            // no popover anchor on the Mac). UNCHECKED (Mac): ShareLink in a toolbar on Catalyst.
            ShareLink(item: piece.url, subject: Text(piece.title), preview: SharePreview(piece.title)) { InkIcon("am-share", size: 26) }
                .accessibilityLabel(Words.share)
            #else
            Button { ShareSheet.present(ShareTarget.make(model, url: piece.url, title: piece.title, picture: piece.listPicture?.url), anchor: shareAnchor) }
                label: {
                    InkIcon("am-share", size: 26)
                        .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { shareAnchor = $0 }
                }.accessibilityLabel(Words.share)
            #endif
        }
    }
}
