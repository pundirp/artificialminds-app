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

/// What one request to the site says about the connection (step 6, F3 on the iPads): a cut that begins while the app
/// runs is told to the app by the first request that fails, whichever part of the app made it (a picture, a page's
/// file, the index, a keep pass), and its end by the first that the site answers.
public enum SiteSignal: Sendable, Equatable {
    /// No answer for want of a connection: the offline line is due.
    case noAnswer
    /// The site answered.
    case answered

    /// The signal of a request's outcome, or nil when it says nothing about the connection.
    public static func of(_ request: HTTPRequest, _ outcome: Result<HTTPResponse, Error>) -> SiteSignal? {
        switch outcome {
        case .failure(let e):
            if let n = e as? NetError, n == .offline || n == .timeout { return .noAnswer }
            return nil
        case .success(let r):
            // A server error, or a 200 page of HTML for a file that is not a page (a captive portal's login page answers
            // every address with one), is not the site's answer.
            guard r.status < 500 else { return nil }
            if r.status == 200 {
                let html = (r.headers["content-type"] ?? "").lowercased().contains("text/html")
                if html != (MIME.type(for: request.url) == "text/html") { return nil }
            }
            return .answered
        }
    }

    /// Whether this answer ends the asking for a file: anything but the page of a hotel's Wi-Fi, which stands in the file's place until the
    /// reader has signed in there. An error of the site's ends it too.
    static func ends(_ request: HTTPRequest, _ r: HTTPResponse) -> Bool { r.status != 200 || of(request, .success(r)) == .answered }
}

/// An HTTP client that tells `report` what each request said about the connection (SiteSignal), then gives the outcome
/// back unchanged.
public struct ReportingHTTPClient: HTTPClient {
    public let inner: any HTTPClient
    public let report: @Sendable (SiteSignal) -> Void

    public init(inner: any HTTPClient, report: @escaping @Sendable (SiteSignal) -> Void) {
        self.inner = inner
        self.report = report
    }

    public func send(_ request: HTTPRequest) async throws -> HTTPResponse {
        do {
            let r = try await inner.send(request)
            if let s = SiteSignal.of(request, .success(r)) { report(s) }
            return r
        } catch {
            if let s = SiteSignal.of(request, .failure(error)) { report(s) }
            throw error
        }
    }
}
