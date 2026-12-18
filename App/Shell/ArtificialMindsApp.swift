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
                .onOpenURL { model.trace("address in by onOpenURL: \($0.absoluteString)"); model.open($0) }
                // A Spotlight result: its identifier is the item's lasting address.
                .onContinueUserActivity(CSSearchableItemActionType) { activity in
                    if let id = activity.userInfo?[CSSearchableItemActivityIdentifier] as? String, let url = URL(string: id) {
                        model.open(url)
                    }
                }
                // A universal link from Safari, Messages or Mail.
                .onContinueUserActivity(NSUserActivityTypeBrowsingWeb) { activity in
                    if let url = activity.webpageURL {
                        model.trace("address in by a browsing activity: \(url.absoluteString)")
                        model.open(url)
                    }
                }
                // An essay the system suggested from the reader's own activity.
                .onContinueUserActivity(ReaderActivity.type) { activity in
                    if let url = activity.webpageURL { model.open(url) }
                }
                .task { model.trace("launch: the scene's task, pid \(ProcessInfo.processInfo.processIdentifier)"); await model.start() }
        }
        .onChange(of: scenePhase) { _, phase in
            model.trace("scene phase: \(phase == .active ? "active" : phase == .background ? "background" : "inactive")")
            if phase == .active { Task { await model.refresh(force: false) } }
            if phase == .background { model.saveState() }
        }
    }
}
