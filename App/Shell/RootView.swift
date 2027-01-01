import SwiftUI
import AMCore

/// The four tabs (Home, Latest, Gallery, Experiments), Settings and Search in the top bar, and the
/// reader, the picture viewer and an experiment over them. Under 1000 points a tab bar; from 1000
/// the system's sidebar-adaptable tab view gives the rail and the sidebar (mock round 8).
struct RootView: View {
    @Environment(AppModel.self) private var model
    /// The system's text size, read outside the tabs (TabBarTextCap).
    @Environment(\.dynamicTypeSize) private var typeSize
    // Only Back from the reader reuses the last link. A tab notice supplies its own destination.
    @State private var settingsLink: SettingsView.Page?
    @State private var settingsReturn: SettingsView.Page?

    var body: some View {
        @Bindable var model = model
        Group {
            switch model.launch {
            case .ready where TestSwitch.widgets:
                WidgetPreview()
            case .ready where TestSwitch.plainTabs:
                PlainTabsProbe()
            case .ready:
                tabs.environment(\.settingsDestination, $settingsReturn)
            case .loadingName:
                FirstLaunchView(needsConnection: false)
            case .firstVisitNeedsConnection:
                FirstLaunchView(needsConnection: true)
            }
        }
        .overlay { OpeningOverlay() }
        .overlay {
            if model.curtain {
                ZStack(alignment: .top) {
                    Theme.paper.ignoresSafeArea()
                    // The reader's spinner from the curtain's first frame, where the cover of a page with no title of its
                    // own (About) shows it: under the bar, 44 points down. Plain paper read as a blank page for 0.5 to 1 s
                    // as the Settings sheet went (step 7b, S7-firstrun-08). `-uiTestingOld SPIN` keeps plain paper.
                    if !TestSwitch.old("SPIN") {
                        ProgressView().progressViewStyle(.circular).tint(Theme.ink)
                            .padding(.top, 54 + 44)
                            .onAppear { model.trace("curtain up, with the spinner") }
                    }
                }
                .allowsHitTesting(false).accessibilityHidden(true)
            }
        }
        .overlay(alignment: .topLeading) {
            if AppModel.uiTesting {
                // UI tests only: the app's trace (Spotlight's indexing, sitting 7), read by the tests.
                Text(model.readerTrace.joined(separator: "\n"))
                    .font(.system(size: 1)).opacity(0.01).allowsHitTesting(false)
                    .accessibilityIdentifier("app-trace")
                // The keys alone, newest last (the whole trace's label is cut at its start's 2,200 characters).
                Text(model.readerTrace.filter { $0.contains("key") }.suffix(8).joined(separator: "\n"))
                    .font(.system(size: 1)).opacity(0.01).allowsHitTesting(false)
                    .accessibilityIdentifier("app-trace-keys")
                // What came back at launch and the addresses from outside (fix/f18-address).
                Text(model.returnTrace.joined(separator: "\n"))
                    .font(.system(size: 1)).opacity(0.01).allowsHitTesting(false)
                    .accessibilityIdentifier("app-trace-return")
                CountTraceLabel()
                Text(InkRecord.shared.played.joined(separator: ", ")).font(.system(size: 1)).opacity(0.01).allowsHitTesting(false)
                    .accessibilityIdentifier("app-trace-icons")
                Text(OpeningRecord.shared.words).font(.system(size: 1)).opacity(0.01).allowsHitTesting(false)
                    .accessibilityIdentifier("app-trace-opening")
#if DEBUG
                if TestSwitch.openingAt != nil { OpeningFrameTrace() }
#endif
            }
        }
        // The reader, an experiment and a picture over the tabs; over Search, the search sheet presents them (SearchView,
        // step 6, F1).
        .fullScreenCover(isPresented: Binding(get: { !model.readerPath.isEmpty && !model.coversOverSearch },
                                              set: { if !$0 { model.readerPath = [] } }),
                         onDismiss: {
                             model.dismissed(.reader)
                             settingsReturn = settingsLink
                             settingsLink = nil
                             ReaderDismissal.run()
                             if !model.showSettings { settingsReturn = nil }
                         }) {
            ReaderStack().environment(model)
        }
        .fullScreenCover(item: Binding(get: { model.coversOverSearch ? nil : model.presentedExperiment },
                                       set: { model.presentedExperiment = $0 }),
                         onDismiss: { model.backToTheResults(); model.dismissed(.experiment) }) { target in
            ExperimentScreen(pieceID: target.pieceID).environment(model)
        }
        .fullScreenCover(item: Binding(get: { model.coversOverSearch ? nil : model.presentedPicture },
                                       set: { model.presentedPicture = $0 }),
                         onDismiss: { model.backToTheResults(); model.dismissed(.picture) }) { target in
            PictureViewer(startID: target.pictureID).environment(model)
        }
        .sheet(isPresented: $model.showSearch, onDismiss: { model.searchGone() }) {
            SearchView().environment(model)
                // iPad: a full page, as the mock's search, not a small form sheet over the keyboard (sitting 8).
                .presentationSizing(.page)
        }
        .sheet(isPresented: $model.showSettings, onDismiss: {
            settingsReturn = nil
            model.dismissed(.settings)
        }) {
            SettingsView(returningTo: $settingsReturn) { model.readerReturn = .settings; settingsLink = $0 }.environment(model)
        }
        // Back where the reader left the app (C-21): the tab, Home's place and open card; the gallery keeps its row.
        .onAppear {
            model.trace("root view appeared")
            _ = Keyboard.shared                // it listens from the start
            if let t = LastPlace.read(LastPlace.tab).flatMap(AppTab.init(rawValue:)) { model.tab = t }
            if model.openHomeCard == nil { model.openHomeCard = LastPlace.read(LastPlace.homeOpen) }
            if model.homeTopCard == nil { model.homeTopCard = LastPlace.read(LastPlace.homeTop) }
        }
        .onChange(of: model.tab) { _, t in LastPlace.save(t.rawValue, LastPlace.tab) }
        .onChange(of: model.openHomeCard) { _, c in LastPlace.save(c, LastPlace.homeOpen) }
        .onChange(of: model.openScreenKey) { _, k in
            LastPlace.save(k, LastPlace.openScreen)   // step 4, F18
            model.trace("screen saved for a quit: \(k ?? "none")")
        }
    }

    private var tabs: some View {
        @Bindable var model = model
        // The mock's bar: outline symbols, the selected tab in the app's one red (README, "Labels the app owns").
        // Inside each tab the tint goes back to ink, so buttons and links stay black.
        // A tap on the tab already shown asks that tab to go back to its top (blind A09): the system's own scroll to
        // top stopped short in the gallery, whose list sits inside a GeometryReader.
        let selection = Binding<AppTab>(get: { model.tab }, set: { new in
            defer { TabInk.shared.play(new.motion) }      // after the tab is chosen, which waits for nothing
            if new == model.tab { model.backToTop = BackToTop(tab: new, count: model.backToTop.count + 1) }
            else { model.tab = new }
        })
        return TabView(selection: selection) {
            Tab(value: AppTab.home) {
                TabScreen { HomeView() }
                    .environment(\.isHomeTab, true)
                    .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { Opening.shared.place(home: $0) }
                    .tint(Theme.ink).modifier(TabText(size: typeSize))
            } label: { AppTabLabel(title: Words.Tab.home, icon: "am-home", selected: model.tab == .home) }
            Tab(value: AppTab.latest) {
                TabScreen { LatestView() }.tint(Theme.ink).modifier(TabText(size: typeSize))
            } label: { AppTabLabel(title: Words.Tab.latest, icon: "am-latest", selected: model.tab == .latest) }
            Tab(value: AppTab.gallery) {
                TabScreen { GalleryView() }.tint(Theme.ink).modifier(TabText(size: typeSize))
            } label: { AppTabLabel(title: Words.Tab.gallery, icon: "am-gallery", selected: model.tab == .gallery) }
            Tab(value: AppTab.experiments) {
                TabScreen { ExperimentsView() }.tint(Theme.ink).modifier(TabText(size: typeSize))
            } label: { AppTabLabel(title: Words.Tab.experiments, icon: "am-experiments", selected: model.tab == .experiments) }
        }
        .tabViewStyle(.sidebarAdaptable)
        .tint(Theme.red)
    }
}

/// The iPad's floating bar grows its names with the system's text until the last tab, Experiments, goes behind an arrow
/// (Duet's item 13, on the iPad mini). The names stay at the usual size there; everything in the tab keeps the reader's.
private struct TabText: ViewModifier {
    var size: DynamicTypeSize
    func body(content: Content) -> some View {
        if UIDevice.current.userInterfaceIdiom == .pad {
            content.background(TabBarTextCap(size: size).frame(width: 0, height: 0).accessibilityHidden(true))
                .environment(\.dynamicTypeSize, size)
        } else {
            content
        }
    }
}

/// Holds the text size of the tab view controller above it, which draws the bar, at the usual size or under.
private struct TabBarTextCap: UIViewControllerRepresentable {
    var size: DynamicTypeSize

    final class Finder: UIViewController {
        var large = false { didSet { apply() } }
        override func didMove(toParent parent: UIViewController?) { super.didMove(toParent: parent); apply() }
        override func viewIsAppearing(_ animated: Bool) { super.viewIsAppearing(animated); apply() }
        private func apply() {
            guard let tabs = tabBarController else { return }
            if large { tabs.traitOverrides.preferredContentSizeCategory = .large }
            else if tabs.traitOverrides.contains(UITraitPreferredContentSizeCategory.self) {
                tabs.traitOverrides.remove(UITraitPreferredContentSizeCategory.self)
            }
        }
    }

    func makeUIViewController(context: Context) -> Finder { Finder() }
    func updateUIViewController(_ finder: Finder, context: Context) { finder.large = size > .large }
}

extension EnvironmentValues {
    /// In the first tab: its bar has the name that the app's opening ends on.
    @Entry var isHomeTab = false
}

private extension AppTab {
    var motion: InkMotion {
        switch self {
        case .home: .home
        case .latest: .latest
        case .gallery: .gallery
        case .experiments: .experiments
        }
    }
}

/// A tab's label with Astra's ink icon: the outline drawing, and its filled "current" drawing for the selected tab,
/// which the bar tints in the app's red (sitting 13).
struct AppTabLabel: View {
    var title: String
    var icon: String
    var selected: Bool
    static let size: CGFloat = 28
    /// This tab's picture of the moment, while it moves.
    private var moving: UIImage? { selected && TabInk.shared.motion?.rawValue == icon + "-current" ? TabInk.shared.picture : nil }
    var body: some View {
        // The selected tab's drawing is a template, so the bar tints it in the one red (and the sidebar draws it white on
        // its red row); the others are drawn in ink, not tinted, so the sidebar no longer shows four red icons (B-11).
        Label { Text(title) } icon: {
            Image(uiImage: selected ? moving ?? InkIcon.uiImage(icon + "-current", size: Self.size)
                : InkIcon.uiImage(icon, size: Self.size, colour: UIColor(Theme.ink)))
        }
    }
}

/// Keep the full notice and Settings action. In short windows and at accessibility
/// sizes, let them scroll away with the list instead of shrinking the reading area.
struct TabOfflineNotice: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.verticalSizeClass) private var heightClass
    var inList = true
    var listInset: CGFloat = 0

    var body: some View {
        let scrolls = typeSize.isAccessibilitySize || heightClass == .compact
        if !model.online && inList == scrolls {
            // The notice has its own side margins. Match its usual full width.
            OfflineLine().padding(.horizontal, -listInset)
        }
    }
}

/// Root tabs share a masthead and an offline notice.
struct TabScreen<Content: View>: View {
    @ViewBuilder var content: () -> Content

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ReadingBar()
                TabOfflineNotice(inList: false)
                content()
            }
            .background(Theme.paper)
            .ignoresSafeArea(.keyboard)        // no tab has a field (KeyboardRoom)
            .toolbar(.hidden, for: .navigationBar)
        }
    }
}

/// While a first launch loads: the app's name alone. With no connection and nothing bundled:
/// "The first visit needs a connection." and Try again.
struct FirstLaunchView: View {
    @Environment(AppModel.self) private var model
    var needsConnection: Bool

    var body: some View {
        VStack(spacing: 24) {
            Text(Words.appName).font(Theme.serif(34, relativeTo: .largeTitle)).foregroundStyle(Theme.ink)
            if needsConnection {
                Text(Words.firstVisitNeedsConnection).font(Theme.serif(19)).foregroundStyle(Theme.inkSoft)
                // While it tries, a spinner in the button's place, so nothing else moves (step 4, F20).
                if model.retrying {
                    ProgressView().frame(minWidth: 96, minHeight: 44).accessibilityIdentifier("first-visit-trying")
                } else {
                    Button(Words.tryAgain) { Task { await model.retryFirstVisit() } }.buttonStyle(SoftPressStyle())
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.paper)
    }
}

/// UI tests only (`-uiTestingPlainTabs`): the system's sidebar-adaptable tab view with the app's four tab names, plain
/// text labels, no icons, no tint and no screens of the app: whatever its bar does at a large text size is the
/// system's own doing (B-16).
struct PlainTabsProbe: View {
    var body: some View {
        TabView {
            Tab(Words.Tab.home, systemImage: "house") { Text(Words.Tab.home) }
            Tab(Words.Tab.latest, systemImage: "clock") { Text(Words.Tab.latest) }
            Tab(Words.Tab.gallery, systemImage: "photo") { Text(Words.Tab.gallery) }
            Tab(Words.Tab.experiments, systemImage: "flask") { Text(Words.Tab.experiments) }
        }
        .tabViewStyle(.sidebarAdaptable)
        .accessibilityIdentifier("plain-tabs")
    }
}

#if DEBUG
/// Observe the clock only for a deliberately frozen frame, outside the rest of the tab view.
private struct OpeningFrameTrace: View {
    var body: some View {
        // Verbatim: a number in a localized text gets its thousands comma.
        Text(verbatim: Opening.shared.lifts ? "lifting" : "arrival \(Int(Opening.shared.arrival))")
            .font(.system(size: 1)).opacity(0.01).allowsHitTesting(false)
            .accessibilityIdentifier("app-trace-arrival")
    }
}
#endif
