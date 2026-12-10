import SwiftUI
import AMCore

/// The reader, over the tabs. Links between essays push onto its own stack; Back pops, and Back at
/// the first essay returns to the screen it came from (Home with the same card open).
struct ReaderStack: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        NavigationStack(path: Binding(get: { Array(model.readerPath.dropFirst()) },
                                      set: { model.readerPath = Array(model.readerPath.prefix(1)) + $0 })) {
            Group {
                if let first = model.readerPath.first { ReaderView(target: first) }
            }
            .navigationDestination(for: ReaderTarget.self) { ReaderView(target: $0) }
        }
    }
}

/// The open essay as the user sees it, also offered to the system for search and prediction.
enum ReaderActivity {
    static let type = "org.artificial-minds.app.reading"
}

struct ReaderView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    var target: ReaderTarget

    @State private var machine = ReaderStateMachine(openedAt: Date())
    @State private var headings: [(id: String, text: String, level: Int)] = []
    @State private var barsShown = true
    @State private var progress: Double = 0
    @State private var note: String?
    @State private var showContents = false
    @State private var attempt = 0
    @State private var jump: ReaderJump?
    /// Short, wide windows (the Duo closed, a phone on its side): the controls stand on the side edge, never
    /// over the words, so they stay shown (mock README round 8, tester fault 3).
    @State private var sideBars = false
    /// The room the app's bars take at the top and bottom, measured once, so the page's padding does not move
    /// when the bars hide on scroll.
    @State private var topInset: CGFloat = 0
    @State private var bottomInset: CGFloat = 0
    @ScaledMetric(relativeTo: .body) private var bodySize: CGFloat = 17

    var piece: Piece? { target.pieceID.flatMap { model.piece($0) } }
    var pageURL: URL? { piece?.url ?? target.url }

    var body: some View {
        ZStack(alignment: .top) {
            Theme.paper.ignoresSafeArea()
                .onGeometryChange(for: EdgeInsets.self) { $0.safeAreaInsets } action: { e in
                    // Once only: the first measure with the bars shown. Never again, so nothing feeds back.
                    if topInset == 0 && e.top > 0 { topInset = e.top; bottomInset = e.bottom }
                }
                .onGeometryChange(for: Bool.self) { g in
                    // The mock's trailing column (README round 8): 440 to 999 wide and under 760 tall.
                    let w = g.size.width, h = g.size.height
                    return w >= 440 && w < 1000 && h < 760
                } action: { sideBars = $0; if $0 { barsShown = true } }
            if target.withdrawn {
                plainLine(target.withdrawnTitle == nil ? Words.pageWithdrawn : Words.essayWithdrawn, title: target.withdrawnTitle)
            } else if let url = pageURL {
                SiteWebView(model: model, url: url, piece: piece, bridge: true, fragment: target.fragment,
                            textFactor: model.textFactor(for: piece, dynamicTypeScale: Double(bodySize / 17)),
                            insets: EdgeInsets(top: topInset, leading: 0, bottom: bottomInset + 16, trailing: 0),
                            jump: jump, onEvent: handle)
                    .id(attempt)
                    // Only top and bottom: on the iPhone Duo closed, and any phone on its side, the status bar and
                    // the controls stand on a side edge, and no line of the essay may run under them (sitting 4).
                    .ignoresSafeArea(edges: .vertical)
                    .opacity(machine.state == .shown ? 1 : 0)
                if machine.state != .shown { cover }
            }
            if AppModel.uiTesting {
                Text(model.readerTrace.joined(separator: "\n") + "\nstate: \(String(describing: machine.state))")
                    .font(.system(size: 1)).opacity(0.01)
                    .accessibilityIdentifier("reader-trace")
            }
            if machine.state == .shown {
                // The progress line under the bar.
                GeometryReader { g in Rectangle().fill(Theme.ink).frame(width: g.size.width * progress, height: 2) }
                    .frame(height: 2)
                    .accessibilityHidden(true)
            }
        }
        .navigationBarBackButtonHidden(true)
        .toolbar(barsShown ? .visible : .hidden, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button { back() } label: { Image(systemName: "chevron.left") }
                    .accessibilityLabel(Words.back)
            }
            ToolbarItemGroup(placement: .topBarTrailing) {
                if !contents.chapters.isEmpty || !contents.appendix.isEmpty {
                    Button { showContents = true } label: { Image(systemName: "list.bullet") }.accessibilityLabel(Words.contents)
                }
                if let url = pageURL, !target.withdrawn {
                    ShareLink(item: url) { Image(systemName: "square.and.arrow.up") }.accessibilityLabel(Words.share)
                    Menu {
                        Section(Words.textSize) {
                            Button("Larger") { model.textStep = min(2.0, model.textStep + 0.05) }   // Draft words.
                                .disabled(model.textFactor(for: piece, dynamicTypeScale: Double(bodySize / 17)) >= (piece?.textCeiling ?? 1.35))
                            Button("Smaller") { model.textStep = max(1.0, model.textStep - 0.05) }  // Draft words.
                        }
                        Button(Words.copyLink) { UIPasteboard.general.url = url }
                    } label: { Image(systemName: "ellipsis") }
                }
            }
        }
        .sheet(isPresented: $showContents) {
            ContentsSheet(chapters: contents.chapters, appendix: contents.appendix) { id in
                showContents = false
                jump = ReaderJump(id: id, token: (jump?.token ?? 0) + 1)
            }
            .presentationDetents([.medium, .large])
        }
        .sheet(item: Binding(get: { note.map { NoteText(text: $0) } }, set: { note = $0?.text })) { n in
            ScrollView { Text(n.text).font(Theme.serif(17)).padding(Layout.side) }
                .presentationDetents([.fraction(0.4), .large])
        }
        .task(id: attempt) { await watchSlow() }
        .userActivity(ReaderActivity.type, isActive: piece != nil) { activity in
            guard let piece else { return }
            activity.title = piece.title
            activity.webpageURL = piece.url
            activity.isEligibleForSearch = true
            activity.isEligibleForPrediction = true
            activity.isEligibleForHandoff = false     // Handoff waits for 1.1 (plan, section 1)
        }
    }

    /// The piece's chapters from the index (the website's site map), or the page's own headings when the index
    /// has none.
    private var contents: (chapters: [ContentsEntry], appendix: [ContentsEntry]) {
        if let piece, !(piece.chapters.isEmpty && piece.appendix.isEmpty) {
            let entry = { (c: Chapter) in ContentsEntry(id: c.id, title: c.title, number: c.num.flatMap { $0.isEmpty ? nil : $0 }) }
            // The appendix's own heading is the small capitals over its entries, not an entry.
            let apx = piece.appendix.filter { $0.title.lowercased() != "appendix" }
            return (piece.chapters.map(entry), apx.map(entry))
        }
        return (headings.filter { $0.level >= 2 }.map { ContentsEntry(id: $0.id, title: $0.text, number: nil) }, [])
    }

    // MARK: The cover: title and picture from the index at once, then the page.
    private var cover: some View {
        VStack(alignment: .leading, spacing: 16) {
            if let pic = piece?.listPicture {
                StoredImage(url: pic.url, contentMode: .fit, alt: pic.alt).aspectRatio(pic.aspect ?? 1.5, contentMode: .fit)
            }
            if let piece {
                Text(piece.title).font(Theme.serif(34, relativeTo: .largeTitle)).foregroundStyle(Theme.ink)
            }
            switch machine.state {
            case .slow:
                ProgressView().progressViewStyle(.linear).tint(Theme.ink)
            case .failed(let f):
                // The mock: the line and Try again centred under the title.
                VStack(spacing: 16) {
                    Text(f.message).font(Theme.serif(19)).foregroundStyle(Theme.inkSoft)
                    Button(Words.tryAgain) { machine.retry(now: Date()); attempt += 1 }.buttonStyle(PillButtonStyle())
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 8)
            default:
                EmptyView()
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 72)
        .frame(maxWidth: 720, alignment: .leading)
    }

    private func plainLine(_ line: String, title: String?) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            if let title { Text(title).font(Theme.serif(28)).foregroundStyle(Theme.ink) }
            Text(line).font(Theme.serif(19)).foregroundStyle(Theme.inkSoft)
        }
        .padding(.horizontal, Layout.side)
        .padding(.top, 72)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func watchSlow() async {
        try? await Task.sleep(for: .seconds(FetchPolicy.slowAfter))
        machine.tick(now: Date())
    }

    private func handle(_ e: BridgeEvent) {
        switch e {
        case .ready(let h): headings = h
        case .loaded:
            withAnimation(.easeOut(duration: 0.22)) { machine.pageReady() }
            if let piece { model.markOpened(piece) }
        case .failed(let err): machine.failed(ReaderFailure.from(err, online: model.online))
        case .place(let p):
            progress = p.progress
            model.places.save(p)
        case .bars(let up):
            guard !sideBars else { return }
            withAnimation(.easeOut(duration: 0.2)) { barsShown = up }
        case .note(let t): note = t
        case .picture(let src):
            if let id = model.index?.pictures.first(where: { $0.file == SiteURL.toWeb(src) || $0.sizes.values.contains { $0 == SiteURL.toWeb(src) } })?.id {
                model.presentedPicture = PictureTarget(pictureID: id)
            }
        case .selection: break
        case .navigate(let route): model.go(route)
        }
    }

    private func back() {
        model.saveState()
        if model.readerPath.count > 1 { model.readerPath.removeLast() } else { model.readerPath = []; dismiss() }
    }
}

private struct NoteText: Identifiable { var text: String; var id: String { text } }

struct ContentsEntry: Identifiable, Hashable {
    var id: String
    var title: String
    var number: String?
}

/// Contents, as the mock's sheet: the chapters in the page's order, then the appendix under its small capitals.
struct ContentsSheet: View {
    var chapters: [ContentsEntry]
    var appendix: [ContentsEntry]
    var go: (String) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(Words.contents).font(Theme.serif(24, relativeTo: .title2)).foregroundStyle(Theme.ink)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Button { dismiss() } label: {
                    Image(systemName: "xmark").font(.system(size: 15, weight: .semibold)).foregroundStyle(Theme.ink)
                        .frame(width: 36, height: 36)
                        .background(Circle().fill(Theme.tint))
                }
                .accessibilityLabel(Words.close)
            }
            .padding(.horizontal, CGFloat(Layout.side))
            .padding(.top, 22)
            .padding(.bottom, 8)
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(chapters) { c in row(c) }
                    if !appendix.isEmpty {
                        SmallCapsLabel(text: "Appendix").padding(.top, 22).padding(.bottom, 4)   // Draft word, from the mock.
                        ForEach(appendix) { c in row(c, rule: false) }
                    }
                }
                .padding(.horizontal, CGFloat(Layout.side))
                .padding(.bottom, 24)
            }
        }
        .background(Theme.paper)
    }

    private func row(_ c: ContentsEntry, rule: Bool = true) -> some View {
        Button { go(c.id) } label: {
            Text(c.number.map { "\($0). \(c.title)" } ?? c.title)
                .font(Theme.serif(17))
                .foregroundStyle(Theme.ink)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .overlay(alignment: .bottom) { if rule { Rectangle().fill(Theme.hair).frame(height: 1) } }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
