import Foundation

/// What the first screen shows (mock README, round 7, "When something fails").
public enum LaunchState: Sendable, Equatable {
    /// The app's name alone, while a first launch is loading.
    case loadingName
    case ready
    /// "The first visit needs a connection." with Try again.
    case firstVisitNeedsConnection

    public static func resolve(hasIndex: Bool, online: Bool, loading: Bool) -> LaunchState {
        if hasIndex { return .ready }
        if loading && online { return .loadingName }
        return .firstVisitNeedsConnection
    }
}

/// The reader's states, from the tap to the page (mock README, rounds 7 and 9).
public enum ReaderState: Sendable, Equatable {
    /// Title and picture from the index, at once.
    case cover
    /// Still waiting after 2.5 s: the progress line shows under the cover.
    case slow
    case shown
    case failed(ReaderFailure)
    case withdrawn(title: String?)

    public var message: String? {
        switch self {
        case .failed(let f): return f.message
        case .withdrawn(let t): return t == nil ? Words.pageWithdrawn : Words.essayWithdrawn
        default: return nil
        }
    }
}

public enum ReaderFailure: Sendable, Equatable {
    case didNotLoad
    case needsConnection

    public var message: String {
        switch self {
        case .didNotLoad: return Words.didNotLoad
        case .needsConnection: return Words.needsConnection
        }
    }

    public static func from(_ error: Error, online: Bool) -> ReaderFailure {
        if !online { return .needsConnection }
        if let e = error as? NetError, e == .offline { return .needsConnection }
        return .didNotLoad
    }
}

/// Moves the reader from cover to page. Pure, so its timings are tested without a web view.
///
/// When the reader gives up. A load that fails says so itself: each file the page asks for fails within FetchPolicy's
/// two tries of 7 s to the first byte (FetchPolicy.giveUpAfter, the mock's 15 s), at once offline, and that error puts
/// up "This did not load." and stays until Try again. The timer is only the backstop for a load that neither fails nor
/// comes (tester C-03: never a cover for good): `giveUpWithNothingAfter` from the open if nothing of the page has come,
/// and `giveUpAfterArrival` from the last sign of life (a file of the page served by the app, or WebKit's commit) if the
/// page is still not shown.
/// Step 6, F2: the timer used to give up at 15 s with nothing come, while a slow page was still on its way; its bytes
/// then took the line down again by themselves, a failure that took itself back. A failure line the timer put up still
/// goes when bytes come after it, so a page that arrives is shown (R2-C-02).
public struct ReaderStateMachine: Sendable, Equatable {
    /// Seconds after the page's first bytes before a page still not shown counts as failed. Each file the page asks for
    /// fails by itself within FetchPolicy's two tries of 7 s to the first byte, so a living load is shown well before.
    public static let giveUpAfterArrival: TimeInterval = 45
    /// Seconds after the open with nothing of the page come before the timer counts the wait as failed: twice the time
    /// in which a load that fails reports its own error (step 6, F2; was FetchPolicy.giveUpAfter, 15 s).
    public static let giveUpWithNothingAfter: TimeInterval = 2 * FetchPolicy.giveUpAfter

    public private(set) var state: ReaderState = .cover
    public private(set) var openedAt: Date
    /// When the page last showed a sign of life (a file served, WebKit's commit), or nil.
    public private(set) var arrivedAt: Date?
    /// The failure on screen was put up by the timer while the load was still running, not by an error.
    public private(set) var timedOut = false

    public init(openedAt: Date) { self.openedAt = openedAt }

    public mutating func tick(now: Date) {
        if state == .cover, now.timeIntervalSince(openedAt) >= FetchPolicy.slowAfter { state = .slow }
    }
    /// The page arrived: shown, even after "This did not load." was up (blind C retest R2-C-02: a page that arrives is
    /// shown, whatever message is up). Only a withdrawn piece stays as it is.
    public mutating func pageReady() {
        switch state {
        case .cover, .slow, .failed: state = .shown; timedOut = false
        default: break
        }
    }
    public mutating func failed(_ f: ReaderFailure) {
        if state != .shown { state = .failed(f); timedOut = false }
    }
    /// The page's first bytes came: a failure the timer put up goes, and the progress line shows while the rest comes.
    public mutating func arrived(now: Date) {
        arrivedAt = now
        if timedOut, case .failed = state { state = .slow }
        timedOut = false
    }
    /// The timer's check: fails the wait, and returns true, when it has gone on too long (see the type's note).
    @discardableResult
    public mutating func giveUpIfDue(_ f: ReaderFailure, now: Date) -> Bool {
        guard state == .cover || state == .slow else { return false }
        let due: Bool
        if let arrivedAt { due = now.timeIntervalSince(arrivedAt) >= Self.giveUpAfterArrival }
        else { due = now.timeIntervalSince(openedAt) >= Self.giveUpWithNothingAfter }
        guard due else { return false }
        state = .failed(f)
        timedOut = true
        return true
    }
    public mutating func withdrawn(title: String?) { state = .withdrawn(title: title); timedOut = false }
    public mutating func retry(now: Date) { state = .cover; openedAt = now; arrivedAt = nil; timedOut = false }
}

/// Whether something can open now, and how a list draws it (mock: 42% opacity when set back).
public enum Availability: Sendable, Equatable {
    case available
    /// Offline and not kept: drawn set back; a tap says "This needs a connection."
    case setBack

    public static let setBackOpacity = 0.42

    public static func of(isKept: Bool, online: Bool) -> Availability { (online || isKept) ? .available : .setBack }
}
