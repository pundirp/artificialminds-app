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
public struct ReaderStateMachine: Sendable, Equatable {
    public private(set) var state: ReaderState = .cover
    public private(set) var openedAt: Date

    public init(openedAt: Date) { self.openedAt = openedAt }

    public mutating func tick(now: Date) {
        if state == .cover, now.timeIntervalSince(openedAt) >= FetchPolicy.slowAfter { state = .slow }
    }
    /// The page arrived: shown, even after "This did not load." was up (blind C retest R2-C-02: a page that arrives is
    /// shown, whatever message is up). Only a withdrawn piece stays as it is.
    public mutating func pageReady() {
        switch state {
        case .cover, .slow, .failed: state = .shown
        default: break
        }
    }
    public mutating func failed(_ f: ReaderFailure) { if state != .shown { state = .failed(f) } }
    public mutating func withdrawn(title: String?) { state = .withdrawn(title: title) }
    public mutating func retry(now: Date) { state = .cover; openedAt = now }
}

/// Whether something can open now, and how a list draws it (mock: 42% opacity when set back).
public enum Availability: Sendable, Equatable {
    case available
    /// Offline and not kept: drawn set back; a tap says "This needs a connection."
    case setBack

    public static let setBackOpacity = 0.42

    public static func of(isKept: Bool, online: Bool) -> Availability { (online || isKept) ? .available : .setBack }
}
