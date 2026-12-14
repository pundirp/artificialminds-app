import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

public struct HTTPRequest: Sendable, Equatable {
    public var url: URL
    public var method: String
    public var headers: [String: String]
    /// Seconds to wait for the first byte.
    public var timeout: TimeInterval

    public init(url: URL, method: String = "GET", headers: [String: String] = [:], timeout: TimeInterval = FetchPolicy.firstByteTimeout) {
        self.url = url; self.method = method; self.headers = headers; self.timeout = timeout
    }
}

public struct HTTPResponse: Sendable, Equatable {
    public var status: Int
    /// Header names in lower case.
    public var headers: [String: String]
    public var body: Data

    public init(status: Int, headers: [String: String] = [:], body: Data = Data()) {
        self.status = status
        self.headers = Dictionary(headers.map { ($0.key.lowercased(), $0.value) }, uniquingKeysWith: { a, _ in a })
        self.body = body
    }
}

public enum NetError: Error, Sendable, Equatable {
    /// The device has no connection (or Low Data Mode refused a prefetch).
    case offline
    case timeout
    case status(Int)
    case other(String)
}

/// The network as the core sees it. The app passes `URLSessionHTTPClient`; tests pass a fake.
public protocol HTTPClient: Sendable {
    func send(_ request: HTTPRequest) async throws -> HTTPResponse
}

/// URLSession with the app's rules: no cookies, no cache of its own (the store is the cache), the
/// system's user agent, and a constrained (Low Data Mode) network allowed only when asked.
public final class URLSessionHTTPClient: HTTPClient, @unchecked Sendable {
    let session: URLSession

    public init(allowsConstrainedNetwork: Bool = true) {
        let c = URLSessionConfiguration.ephemeral
        c.requestCachePolicy = .reloadIgnoringLocalCacheData
        c.urlCache = nil
        c.httpCookieStorage = nil
        c.httpShouldSetCookies = false
        #if canImport(Darwin)
        c.waitsForConnectivity = false
        c.allowsConstrainedNetworkAccess = allowsConstrainedNetwork
        #endif
        session = URLSession(configuration: c)
    }

    public func send(_ request: HTTPRequest) async throws -> HTTPResponse {
        var r = URLRequest(url: request.url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: request.timeout)
        r.httpMethod = request.method
        for (k, v) in request.headers { r.setValue(v, forHTTPHeaderField: k) }
        do {
            let (data, response) = try await session.data(for: r)
            guard let http = response as? HTTPURLResponse else { throw NetError.other("not http") }
            var headers: [String: String] = [:]
            for (k, v) in http.allHeaderFields { headers[String(describing: k).lowercased()] = String(describing: v) }
            return HTTPResponse(status: http.statusCode, headers: headers, body: data)
        } catch let e as URLError {
            switch e.code {
            // The site out of reach counts as no connection too (blind C-08: a cut site said nothing).
            case .notConnectedToInternet, .networkConnectionLost, .dataNotAllowed, .internationalRoamingOff,
                 .cannotConnectToHost, .cannotFindHost, .dnsLookupFailed:
                throw NetError.offline
            case .timedOut: throw NetError.timeout
            default:
                #if canImport(Darwin)
                if e.networkUnavailableReason != nil { throw NetError.offline }
                #endif
                throw NetError.other(e.localizedDescription)
            }
        }
    }
}
