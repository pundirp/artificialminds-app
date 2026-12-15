import Foundation

/// Whether the app counts as online, from two sources kept apart: the system's network path, and whether the site
/// itself answers. The app is online when the path is up and the site has not failed to answer.
///
/// Step 4, F3: the app kept one flag that both sources wrote. The site failed (the index request went unanswered, so
/// the offline line was due), and then the system repeated that the path was up, which wrote the flag back to online.
/// Which came last decided whether "No connection" showed: it did on the Duo cover, and on the iPhone SE and 17 it did
/// not. Here a repeated "path up" changes nothing; only a path that comes back after being down clears the site's
/// failure, because a new network deserves a new try.
public struct Connectivity: Sendable, Equatable {
    public private(set) var pathUp = true
    public private(set) var siteFailed = false

    public init() {}

    public var online: Bool { pathUp && !siteFailed }

    /// The system reported its path. Returns true when the path came back after being down: the caller asks the site
    /// again. A path that was up and is still up changes nothing.
    @discardableResult
    public mutating func path(_ up: Bool) -> Bool {
        let back = up && !pathUp
        pathUp = up
        if back { siteFailed = false }
        return back
    }

    /// A request to the site failed for want of a connection (not a 404, not a cancelled load).
    public mutating func siteDidNotAnswer() { siteFailed = true }

    /// The site answered (the probe got its icon, or the index came).
    public mutating func siteAnswered() { siteFailed = false }
}
