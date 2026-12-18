import SwiftUI
import AMCore

/// The four tabs (Home, Latest, Gallery, Experiments), Settings and Search in the top bar, and the
/// reader, the picture viewer and an experiment over them. Under 1000 points a tab bar; from 1000
/// the system's sidebar-adaptable tab view gives the rail and the sidebar (mock round 8).
struct RootView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        Group {
            switch model.launch {
            case .ready where TestSwitch.widgets:
                WidgetPreview()
            case .ready where TestSwitch.plainTabs:
                PlainTabsProbe()
            case .ready:
                tabs
            case .loadingName:
                FirstLaunchView(needsConnection: false)
            case .firstVisitNeedsConnection:
                FirstLaunchView(needsConnection: true)
            }
        }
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
            }
        }
        // The reader, an experiment and a picture over the tabs; over Search, the search sheet presents them (SearchView,
        // step 6, F1).
        .fullScreenCover(isPresented: Binding(get: { !model.readerPath.isEmpty && !model.coversOverSearch },
                                              set: { if !$0 { model.readerPath = [] } }),
                         onDismiss: { model.dismissed(.reader); ReaderDismissal.run() }) {
            ReaderStack().environment(model)
        }
        .fullScreenCover(item: Binding(get: { model.coversOverSearch ? nil : model.presentedExperiment },
                                       set: { model.presentedExperiment = $0 }),
                         onDismiss: { model.dismissed(.experiment) }) { target in
            ExperimentScreen(pieceID: target.pieceID).environment(model)
        }
        .fullScreenCover(item: Binding(get: { model.coversOverSearch ? nil : model.presentedPicture },
                                       set: { model.presentedPicture = $0 }),
                         onDismiss: { model.dismissed(.picture) }) { target in
            PictureViewer(startID: target.pictureID).environment(model)
        }
        .sheet(isPresented: $model.showSearch, onDismiss: { model.searchGone() }) {
            SearchView().environment(model)
                // iPad: a full page, as the mock's search, not a small form sheet over the keyboard (sitting 8).
                .presentationSizing(.page)
        }
        .sheet(isPresented: $model.showSettings, onDismiss: { model.dismissed(.settings) }) {
            SettingsView().environment(model)
        }
        // Back where the reader left the app (C-21): the tab, Home's place and open card; the gallery keeps its row.
        .onAppear {
            model.trace("root view appeared")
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
            if new == model.tab { model.backToTop = BackToTop(tab: new, count: model.backToTop.count + 1) }
            else { model.tab = new }
        })
        return TabView(selection: selection) {
            Tab(value: AppTab.home) {
                TabScreen(title: Words.appName, serifTitle: true) { HomeView() }.tint(Theme.ink)
            } label: { AppTabLabel(title: Words.Tab.home, icon: "am-home", selected: model.tab == .home) }
            Tab(value: AppTab.latest) {
                TabScreen(title: Words.Tab.latest) { LatestView() }.tint(Theme.ink)
            } label: { AppTabLabel(title: Words.Tab.latest, icon: "am-latest", selected: model.tab == .latest) }
            Tab(value: AppTab.gallery) {
                TabScreen(title: Words.galleryName) { GalleryView() }.tint(Theme.ink)
            } label: { AppTabLabel(title: Words.Tab.gallery, icon: "am-gallery", selected: model.tab == .gallery) }
            Tab(value: AppTab.experiments) {
                TabScreen(title: Words.Tab.experiments) { ExperimentsView() }.tint(Theme.ink)
            } label: { AppTabLabel(title: Words.Tab.experiments, icon: "am-experiments", selected: model.tab == .experiments) }
        }
        .tabViewStyle(.sidebarAdaptable)
        .tint(Theme.red)
    }
}

/// A tab's label with Astra's ink icon: the outline drawing, and its filled "current" drawing for the selected tab,
/// which the bar tints in the app's red (sitting 13).
struct AppTabLabel: View {
    var title: String
    var icon: String
    var selected: Bool
    var body: some View {
        // The selected tab's drawing is a template, so the bar tints it in the one red (and the sidebar draws it white on
        // its red row); the others are drawn in ink, not tinted, so the sidebar no longer shows four red icons (B-11).
        Label { Text(title) } icon: {
            Image(uiImage: selected ? InkIcon.uiImage(icon + "-current", size: 28) : InkIcon.uiImage(icon, size: 28, colour: UIColor(Theme.ink)))
        }
    }
}

/// One tab's screen: the app's top bar (Settings at the left, the title, Search at the right) and
/// the offline line under it.
struct TabScreen<Content: View>: View {
    @Environment(AppModel.self) private var model
    var title: String
    var serifTitle = false
    @ViewBuilder var content: () -> Content

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // The mock's hairline under the bar.
                Rectangle().fill(Theme.hair).frame(height: 1).accessibilityHidden(true)
                if !model.online { OfflineLine() }
                content()
            }
            .background(Theme.paper)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { model.showSettings = true } label: { InkIcon("am-settings", size: 26) }
                        .accessibilityLabel(Words.settings)
                }
                // The mock's bare icons, not glass circles (as the reader's bar since sitting 5).
                .sharedBackgroundVisibility(.hidden)
                ToolbarItem(placement: .principal) {
                    if serifTitle {
                        // The whole name in a narrow window (B-22: "Artificial Mi…" at 375 points): it shrinks a little
                        // before it would ever be cut.
                        Text(title).font(Theme.serif(28, relativeTo: .title2)).foregroundStyle(Theme.ink)
                            .lineLimit(1).minimumScaleFactor(0.6)
                            .accessibilityAddTraits(.isHeader)
                            .accessibilityIdentifier("bar-title")
                            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)   // as the system caps its bar titles (A28)
                    } else {
                        SmallCapsLabel(text: title, color: Theme.ink)
                            .font(Theme.serif(17, relativeTo: .headline).lowercaseSmallCaps())
                            .lineLimit(1).minimumScaleFactor(0.6)
                            .accessibilityAddTraits(.isHeader)
                            .accessibilityIdentifier("bar-title")
                            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)   // as the system caps its bar titles (A28)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { model.showSearch = true } label: { InkIcon("am-search", size: 26) }
                        .accessibilityLabel(Words.search)
                        .keyboardShortcut("f", modifiers: .command)   // B-19: Command-F opens search
                }
                .sharedBackgroundVisibility(.hidden)
            }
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
                    Button(Words.tryAgain) { Task { await model.retryFirstVisit() } }.buttonStyle(PillButtonStyle())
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
