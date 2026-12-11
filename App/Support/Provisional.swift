import Foundation

/// Two choices that were provisional and are now the owner's decisions (NOTES, sitting 7). Each stays one switch here.
enum Provisional {
    /// How "Send a message" works. DECIDED by the owner (sitting 7): `.safari`, the plan v2 route: the row opens the About page's
    /// form in Safari and the app sends nothing itself, so the privacy label stays "Data Not Collected".
    /// `.inApp` brings back the app's own form (MessageView), which still sends nothing while
    /// `MessageView.sendingEnabled` is false.
    enum MessageRoute { case safari, inApp }
    static let messageRoute: MessageRoute = .safari

    /// The About page's writing form, opened in Safari.
    static let messageFormURL = URL(string: "https://artificial-minds.org/about/about.html#write-h")!

    /// The Duo's (and a sideways phone's) tab column. DECIDED by the owner (sitting 7): option A, the system's rail
    /// (`.sidebarAdaptable`, what the app has always done). Option B, the mock's labelled column, is not built.
}
