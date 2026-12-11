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
            case .ready:
                tabs
            case .loadingName:
                FirstLaunchView(needsConnection: false)
            case .firstVisitNeedsConnection:
                FirstLaunchView(needsConnection: true)
            }
        }
        .overlay(alignment: .topLeading) {
            if AppModel.uiTesting {
                // UI tests only: the app's trace (Spotlight's indexing, sitting 7), read by the tests.
                Text(model.readerTrace.joined(separator: "\n"))
                    .font(.system(size: 1)).opacity(0.01).allowsHitTesting(false)
                    .accessibilityIdentifier("app-trace")
            }
        }
        .fullScreenCover(isPresented: Binding(get: { !model.readerPath.isEmpty }, set: { if !$0 { model.readerPath = [] } })) {
            ReaderStack().environment(model)
        }
        .fullScreenCover(item: $model.presentedExperiment) { target in
            ExperimentScreen(pieceID: target.pieceID).environment(model)
        }
        .fullScreenCover(item: $model.presentedPicture) { target in
            PictureViewer(startID: target.pictureID).environment(model)
        }
        .sheet(isPresented: $model.showSearch) {
            SearchView().environment(model)
                // iPad: a full page, as the mock's search, not a small form sheet over the keyboard (sitting 8).
                .presentationSizing(.page)
        }
        .sheet(isPresented: $model.showSettings) {
            SettingsView().environment(model)
        }
    }

    private var tabs: some View {
        @Bindable var model = model
        // The mock's bar: outline symbols, the selected tab in the app's one red (README, "Labels the app owns").
        // Inside each tab the tint goes back to ink, so buttons and links stay black.
        return TabView(selection: $model.tab) {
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
        Label { Text(title) } icon: { Image(uiImage: InkIcon.uiImage(selected ? icon + "-current" : icon, size: 28)) }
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
                        Text(title).font(Theme.serif(28, relativeTo: .title2)).foregroundStyle(Theme.ink)
                            .accessibilityAddTraits(.isHeader)
                    } else {
                        SmallCapsLabel(text: title, color: Theme.ink)
                            .font(Theme.serif(17, relativeTo: .headline).lowercaseSmallCaps())
                            .accessibilityAddTraits(.isHeader)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { model.showSearch = true } label: { InkIcon("am-search", size: 26) }
                        .accessibilityLabel(Words.search)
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
                Button(Words.tryAgain) { Task { await model.start() } }.buttonStyle(PillButtonStyle())
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.paper)
    }
}
