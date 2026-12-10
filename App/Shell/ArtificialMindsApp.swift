import SwiftUI
import CoreSpotlight
import AMCore

/// The app's entry. Light only, everywhere: the app never claims Dark Interface (plan, section 1).
@main
struct ArtificialMindsApp: App {
    @State private var model = AppModel()
    @Environment(\.scenePhase) private var scenePhase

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
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { Task { await model.refresh(force: false) } }
            if phase == .background { model.saveState() }
        }
    }
}
