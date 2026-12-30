import Foundation

/// While the site does not answer, somebody asks it again: at once, then after 5 seconds, and then after ever longer pauses, up to a minute, for as
/// long as it takes. It ends when the site is there and owes the app nothing: a list that did not come in the meantime is asked for as well, and
/// one that does not come this time either is asked for again after the next pause. One watch runs at a time, so a connection that comes and goes
/// brings no second one, and between two askings for the list there is always a pause.
@MainActor
public final class SiteWatch {
    public struct Site {
        /// Asks for a small file of the site's, and says whether the site itself has answered.
        public var answers: @MainActor () async -> Bool
        /// The site has answered: the app is online.
        public var isThere: @MainActor () -> Void
        /// Asks for the list. `inAnyCase`: also when it was asked for a short while ago.
        public var askForTheList: @MainActor (_ inAnyCase: Bool) async -> Void
        /// Something that was asked for last did not come, for want of a connection.
        public var owes: @MainActor () async -> Bool
        /// A request has failed since the site answered last.
        public var isGone: @MainActor () -> Bool
        public var pause: @MainActor (_ seconds: Double) async -> Void

        public init(answers: @escaping @MainActor () async -> Bool, isThere: @escaping @MainActor () -> Void,
                    askForTheList: @escaping @MainActor (Bool) async -> Void, owes: @escaping @MainActor () async -> Bool,
                    isGone: @escaping @MainActor () -> Bool, pause: @escaping @MainActor (Double) async -> Void) {
            self.answers = answers; self.isThere = isThere; self.askForTheList = askForTheList
            self.owes = owes; self.isGone = isGone; self.pause = pause
        }
    }

    public static let firstPause = 5.0, longestPause = 60.0
    public private(set) var runs = false

    public init() {}

    /// Begins, unless it runs already.
    public func begin(_ site: Site) {
        guard !runs else { return }
        runs = true
        Task { await watch(site) }
    }

    private func watch(_ site: Site) async {
        var pause = Self.firstPause, asked = false
        while true {
            if await site.answers() {
                site.isThere()
                if !asked {
                    asked = true
                    await site.askForTheList(await site.owes())
                }
                let owes = await site.owes()
                // Nothing may come between these looks and the end: a request that fails after it begins a new watch.
                if !site.isGone() {
                    if !owes { runs = false; return }
                } else {
                    continue        // the list did not come: whether the site is still there is asked at once
                }
            }
            await site.pause(pause)
            pause = min(Self.longestPause, pause * 1.5)
            asked = false
        }
    }
}
