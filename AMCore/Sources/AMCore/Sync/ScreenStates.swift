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
/// Step 7d: a page that has loaded and not yet drawn (the reader keeps its cover, step 7c) waits by the same rule, and
/// also at least `giveUpUndrawnAfterLoad` from the load. So a slow page still receiving its pictures after the load is
/// never told it did not load, and a loaded page that never draws still ends on "This did not load." with Try again.
public struct ReaderStateMachine: Sendable, Equatable {
    /// Seconds after the page's first bytes before a page still not shown counts as failed. Each file the page asks for
    /// fails by itself within FetchPolicy's two tries of 7 s to the first byte, so a living load is shown well before.
    public static let giveUpAfterArrival: TimeInterval = 45
    /// Seconds after the open with nothing of the page come before the timer counts the wait as failed: twice the time
    /// in which a load that fails reports its own error (step 6, F2; was FetchPolicy.giveUpAfter, 15 s).
    public static let giveUpWithNothingAfter: TimeInterval = 2 * FetchPolicy.giveUpAfter
    /// Seconds after the load that a loaded page not yet drawn waits before the timer may count it as failed (step 7d;
    /// step 7c counted the reader's 30 s from the open, which a page that loads after 30 s had already used up).
    public static let giveUpUndrawnAfterLoad: TimeInterval = giveUpWithNothingAfter

    public private(set) var state: ReaderState = .cover
    public private(set) var openedAt: Date
    /// When the page last showed a sign of life (a file served, WebKit's commit), or nil.
    public private(set) var arrivedAt: Date?
    /// When the page loaded (its text is there), or nil. The cover may still wait for it to be drawn.
    public private(set) var loadedAt: Date?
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
    /// The page loaded (the first time counts): from now the cover waits only for the page to be drawn.
    public mutating func loaded(now: Date) {
        if loadedAt == nil { loadedAt = now }
    }
    /// The timer's check: fails the wait, and returns true, when it has gone on too long (see the type's note).
    @discardableResult
    public mutating func giveUpIfDue(_ f: ReaderFailure, now: Date) -> Bool {
        guard state == .cover || state == .slow else { return false }
        var due: Bool
        if let arrivedAt { due = now.timeIntervalSince(arrivedAt) >= Self.giveUpAfterArrival }
        else { due = now.timeIntervalSince(openedAt) >= Self.giveUpWithNothingAfter }
        if let loadedAt { due = due && now.timeIntervalSince(loadedAt) >= Self.giveUpUndrawnAfterLoad }
        guard due else { return false }
        state = .failed(f)
        timedOut = true
        return true
    }
    public mutating func withdrawn(title: String?) { state = .withdrawn(title: title); timedOut = false }
    public mutating func retry(now: Date) { state = .cover; openedAt = now; arrivedAt = nil; loadedAt = nil; timedOut = false }
}

/// A load that WebKit does not start (step 7e, S7-firstrun-03e). The app asks a web view to load a page; WebKit starts
/// it by asking the app's navigation delegate ("decide") or its scheme handler for the page. In the step 7b tester's
/// 511 loads that came at a median of 0.31 s and within 3.95 s for 99 in 100. The slow ones waited for the web view's
/// page process to come up, and twice it never did: About stayed under its cover until the reader's 30 s limit.
/// So when nothing has started `limit` seconds after the load was asked for, the load is asked for again on the same
/// web view; when that has not started `limit` seconds later, the reader gets another web view and loads the page there.
/// The reader's own limits (ReaderStateMachine) still end every wait. Time while the app is not active does not count:
/// WebKit holds a page process in the background. Pure, so its timings are tested without a web view.
public struct LoadStartWatch: Sendable, Equatable {
    /// Seconds with no sign of the load before the next step: above the 99th percentile of the tester's loads.
    public static let limit: TimeInterval = 4

    public enum Step: Sendable, Equatable {
        /// Ask the same web view to load the page again.
        case askAgain
        /// Give the page another web view.
        case otherView
        /// Nothing more to try here: the reader's limit ends the wait.
        case leave
    }

    /// When the load was last asked for (or the app last came back to the front).
    public private(set) var since: Date
    /// How often the load has been asked for on this web view.
    public private(set) var asked = 1
    public private(set) var started = false
    /// The last step has been given (or the load started): nothing more comes.
    public private(set) var finished = false
    /// This web view may ask again once.
    public let askAgain: Bool
    /// The page may move to another web view (the reader's first web view of an opening only).
    public let changeView: Bool

    public init(askedAt: Date, askAgain: Bool, changeView: Bool) {
        self.since = askedAt
        self.askAgain = askAgain
        self.changeView = changeView
    }

    /// WebKit started the load (it asked to decide on it, or asked the app for the page).
    public mutating func start() { started = true; finished = true }

    /// The watch's check: the step due now, once each, or nil while there is nothing to do.
    public mutating func check(now: Date, active: Bool) -> Step? {
        guard !finished else { return nil }
        if !active { since = now; return nil }
        guard now.timeIntervalSince(since) >= Self.limit else { return nil }
        if asked == 1 && askAgain {
            asked = 2
            since = now
            return .askAgain
        }
        finished = true
        return changeView ? .otherView : .leave
    }
}

/// Whether something can open now, and how a list draws it (mock: 42% opacity when set back).
public enum Availability: Sendable, Equatable {
    case available
    /// Offline and not kept: drawn set back; a tap says "This needs a connection."
    case setBack

    public static let setBackOpacity = 0.42

    public static func of(isKept: Bool, online: Bool) -> Availability { (online || isKept) ? .available : .setBack }
}

/// What comes back over the tabs on a launch: the screen left open at the last quit (step 4, F18), or an address from
/// outside the app (a link in Messages or Safari, the widget, Spotlight). The address always wins, in whatever order
/// the two arrive. iOS hands a launch's address to the app when it chooses: before the tabs are ready, in the short
/// pause before the kept screen comes back, or after it has come back. On the owner's Mac (iOS 27.3) it came in that
/// pause, and the old essay opened over Home (fix/f18-address). Pure, so every order is tested without the UI.
public struct ScreenReturn: Sendable, Equatable {
    public enum Phase: Sendable, Equatable {
        /// The tabs are not ready yet.
        case waiting
        /// The kept screen comes back after the pause.
        case due(String)
        /// The kept screen came back and may still be up.
        case shown(String)
        /// Nothing more comes back in this launch.
        case done
    }

    public enum AddressStep: Sendable, Equatable {
        /// Open the address as usual.
        case open
        /// The screen brought back is still up: close it, then open the address.
        case closeKeptThenOpen
    }

    public private(set) var phase: Phase = .waiting
    /// An address from outside came in during this launch.
    public private(set) var addressCame = false

    public init() {}

    /// The tabs are ready. `kept`: the screen left open at the last quit. Gives the screen to bring back after the
    /// pause, or nil when nothing comes back (nothing kept, an address came first, or this ran before).
    public mutating func ready(kept: String?) -> String? {
        guard phase == .waiting else { return nil }
        guard !addressCame, let kept else { phase = .done; return nil }
        phase = .due(kept)
        return kept
    }

    /// The pause is over and nothing else is up: true if the kept screen comes back now.
    public mutating func reopenNow(_ key: String, restoring route: Route? = nil) -> Bool {
        guard phase == .due(key), !addressCame else {
            if case .due = phase { phase = .done }
            return false
        }
        // A swipe before quitting can change the restored picture. Validate the original
        // pending key above, then track the presenter that openScreenKey will report.
        if case .picture(let id) = route { phase = .shown("picture:" + id) }
        else { phase = .shown(key) }
        return true
    }

    /// The pause is over but something else is up: the kept screen does not come back.
    public mutating func reopenSkipped() {
        if case .due = phase { phase = .done }
    }

    /// An address came in from outside. `onScreen`: the screen over the tabs now, in the kept screen's form.
    public mutating func address(onScreen: String?) -> AddressStep {
        addressCame = true
        switch phase {
        case .waiting:
            return .open
        case .due:
            phase = .done
            return .open
        case .shown(let k):
            phase = .done
            return k == onScreen ? .closeKeptThenOpen : .open
        case .done:
            return .open
        }
    }
}
