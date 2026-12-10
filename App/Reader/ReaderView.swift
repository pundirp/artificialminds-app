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
    @ScaledMetric(relativeTo: .body) private var bodySize: CGFloat = 17

    var piece: Piece? { target.pieceID.flatMap { model.piece($0) } }
    var pageURL: URL? { piece?.url ?? target.url }

    var body: some View {
        ZStack(alignment: .top) {
            Theme.paper.ignoresSafeArea()
            if target.withdrawn {
                plainLine(target.withdrawnTitle == nil ? Words.pageWithdrawn : Words.essayWithdrawn, title: target.withdrawnTitle)
            } else if let url = pageURL {
                SiteWebView(model: model, url: url, piece: piece, bridge: true, fragment: target.fragment,
                            textFactor: model.textFactor(for: piece, dynamicTypeScale: Double(bodySize / 17)),
                            insets: EdgeInsets(top: 60, leading: 0, bottom: 40, trailing: 0), onEvent: handle)
                    .id(attempt)
                    .ignoresSafeArea(edges: .bottom)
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
                if !headings.isEmpty {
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
            NavigationStack {
                List(headings, id: \.id) { h in
                    Button(h.text) { showContents = false; model.go(.reader(pieceID: piece?.id ?? "", fragment: h.id)) }
                        .padding(.leading, CGFloat(max(0, h.level - 2)) * 16)
                }
                .navigationTitle(Words.contents)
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
                Text(f.message).font(Theme.serif(19)).foregroundStyle(Theme.inkSoft)
                Button(Words.tryAgain) { machine.retry(now: Date()); attempt += 1 }.buttonStyle(PillButtonStyle())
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
        case .loaded: withAnimation(.easeOut(duration: 0.22)) { machine.pageReady() }
        case .failed(let err): machine.failed(ReaderFailure.from(err, online: model.online))
        case .place(let p):
            progress = p.progress
            model.places.save(p)
        case .bars(let up): withAnimation(.easeOut(duration: 0.2)) { barsShown = up }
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
