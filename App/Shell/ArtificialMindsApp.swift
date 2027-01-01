import SwiftUI
import CoreSpotlight
import AMCore

/// The app's entry. Light only, everywhere: the app never claims Dark Interface (plan, section 1).
@main
struct ArtificialMindsApp: App {
    @UIApplicationDelegateAdaptor(AppStart.self) private var start
    @State private var model = AppModel()
    @Environment(\.scenePhase) private var scenePhase

    init() { SharedFolder.support = AppPaths.support }       // the same as the widget's, but for a build without the group

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model)
                .preferredColorScheme(.light)
                .tint(Theme.ink)
                .onOpenURL { model.openFromOutside($0, via: "onOpenURL") }
                // A Spotlight result: its identifier is the item's lasting address.
                .onContinueUserActivity(CSSearchableItemActionType) { activity in
                    if let id = activity.userInfo?[CSSearchableItemActivityIdentifier] as? String, let url = URL(string: id) {
                        model.openFromOutside(url, via: "Spotlight")
                    }
                }
                // A universal link from Safari, Messages or Mail.
                .onContinueUserActivity(NSUserActivityTypeBrowsingWeb) { activity in
                    if let url = activity.webpageURL { model.openFromOutside(url, via: "a browsing activity") }
                }
                // An essay the system suggested from the reader's own activity.
                .onContinueUserActivity(ReaderActivity.type) { activity in
                    if let url = activity.webpageURL { model.openFromOutside(url, via: "a reader activity") }
                }
                .task { model.trace("launch: the scene's task, pid \(ProcessInfo.processInfo.processIdentifier)"); await model.start() }
        }
        .onChange(of: scenePhase) { _, phase in
            model.trace("scene phase: \(phase == .active ? "active" : phase == .background ? "background" : "inactive")")
            if phase == .active { model.cameBackFromAway(); model.readingResumed(); Task { await model.refresh(force: false) } }
            if phase == .inactive { model.saveState() }          // the app leaves the front: it can end before the next line comes
            if phase == .background { model.wasAway = true; model.readingPaused(); model.saveState() }
        }
    }
}
