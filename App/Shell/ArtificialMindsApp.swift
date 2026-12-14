import SwiftUI
import CoreSpotlight
import AMCore

/// The app's entry. Light only, everywhere: the app never claims Dark Interface (plan, section 1).
@main
struct ArtificialMindsApp: App {
    @State private var model = AppModel()
    @Environment(\.scenePhase) private var scenePhase
#if targetEnvironment(macCatalyst)
    // Mac: the menu bar items that SwiftUI's commands cannot remove (App/Mac/MacAppDelegate.swift).
    @UIApplicationDelegateAdaptor(MacAppDelegate.self) private var macDelegate
#endif

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model)
                .preferredColorScheme(.light)
                .tint(Theme.ink)
                .onOpenURL { model.open($0) }
                // A Spotlight result: its identifier is the item's lasting address.
                .onContinueUserActivity(CSSearchableItemActionType) { activity in
                    if let id = activity.userInfo?[CSSearchableItemActivityIdentifier] as? String, let url = URL(string: id) {
                        model.open(url)
                    }
                }
                // A universal link from Safari, Messages or Mail.
                .onContinueUserActivity(NSUserActivityTypeBrowsingWeb) { activity in
                    if let url = activity.webpageURL { model.open(url) }
                }
                // An essay the system suggested from the reader's own activity.
                .onContinueUserActivity(ReaderActivity.type) { activity in
                    if let url = activity.webpageURL { model.open(url) }
                }
                .task { await model.start() }
                // Mac: the window's size and title bar (App/Mac/MacWindow.swift); nothing on the iPhone and iPad.
                .macWindow()
#if targetEnvironment(macCatalyst)
                // Mac: Command-Q ends the app without the scene going to the background first, so the text size and
                // the reading places are written here too.
                .onReceive(NotificationCenter.default.publisher(for: UIApplication.willTerminateNotification)) { _ in
                    model.saveState()
                }
#endif
        }
#if targetEnvironment(macCatalyst)
        // Mac: the menu bar (App/Mac/MacCommands.swift). The iPhone and iPad keep their shortcuts as they were.
        .commands { MacCommands(model: model) }
#endif
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { Task { await model.refresh(force: false) } }
            if phase == .background { model.saveState() }
        }
    }
}
