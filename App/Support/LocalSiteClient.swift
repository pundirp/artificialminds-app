#if DEBUG
import Foundation
import Network
import AMCore

/// UI tests only (`-uiTestingSiteAt <port>`, Debug builds; a Release build holds none of this). Every request for the
/// site (`https://artificial-minds.org/...`) goes to a test server on this machine's loopback address, 127.0.0.1, at
/// the given port, as one plain HTTP/1.1 GET with the same headers the app sends to the site. Any other host is
/// answered as with no connection. The connection is made with the Network framework, so App Transport Security, which
/// governs URLSession, needs no exception in the app's Info.plist. Used by FollowTheSiteUITests, which switch the
/// server from one version of a small site to the next and check what the app shows.
struct LocalSiteClient: HTTPClient {
    let port: UInt16

    func send(_ request: HTTPRequest) async throws -> HTTPResponse {
        guard request.url.host == ContentIndex.siteHost,
              let parts = URLComponents(url: request.url, resolvingAgainstBaseURL: false),
              let nwPort = NWEndpoint.Port(rawValue: port) else { throw NetError.offline }
        var target = parts.percentEncodedPath.isEmpty ? "/" : parts.percentEncodedPath
        if let q = parts.percentEncodedQuery { target += "?" + q }
        var head = "\(request.method) \(target) HTTP/1.1\r\nHost: \(ContentIndex.siteHost)\r\nConnection: close\r\n"
        for (k, v) in request.headers.sorted(by: { $0.key < $1.key }) { head += "\(k): \(v)\r\n" }
        head += "\r\n"
        let exchange = Exchange(connection: NWConnection(host: "127.0.0.1", port: nwPort, using: .tcp), request: Data(head.utf8))
        let raw = try await exchange.run(timeout: request.timeout)
        return try Self.parse(raw)
    }

    /// Status line, headers (names lower-cased, as URLSessionHTTPClient gives them) and the body (by Content-Length
    /// when the server gives one, else everything to the end).
    static func parse(_ raw: Data) throws -> HTTPResponse {
        guard let split = raw.range(of: Data("\r\n\r\n".utf8)),
              let head = String(data: raw[raw.startIndex..<split.lowerBound], encoding: .utf8) else { throw NetError.other("no HTTP head") }
        let lines = head.components(separatedBy: "\r\n")
        let words = (lines.first ?? "").split(separator: " ")
        guard words.count >= 2, let status = Int(words[1]) else { throw NetError.other("no HTTP status") }
        var headers: [String: String] = [:]
        for line in lines.dropFirst() {
            guard let colon = line.firstIndex(of: ":") else { continue }
            headers[line[..<colon].trimmingCharacters(in: .whitespaces).lowercased()] = line[line.index(after: colon)...].trimmingCharacters(in: .whitespaces)
        }
        var body = Data(raw[split.upperBound...])
        if let n = headers["content-length"].flatMap(Int.init), n <= body.count { body = body.prefix(n) }
        return HTTPResponse(status: status, headers: headers, body: body)
    }

    /// One request and its answer over one connection. Everything runs on the exchange's own serial queue.
    private final class Exchange: @unchecked Sendable {
        let connection: NWConnection
        let request: Data
        let queue = DispatchQueue(label: "am.local-site")
        var buffer = Data()
        var continuation: CheckedContinuation<Data, Error>?

        init(connection: NWConnection, request: Data) { self.connection = connection; self.request = request }

        func run(timeout: TimeInterval) async throws -> Data {
            try await withCheckedThrowingContinuation { (c: CheckedContinuation<Data, Error>) in
                queue.async {
                    self.continuation = c
                    self.connection.stateUpdateHandler = { [self] state in
                        switch state {
                        case .ready:
                            connection.send(content: request, completion: .contentProcessed { [self] error in
                                if error != nil { finish(.failure(NetError.offline)) }
                            })
                            receive()
                        case .waiting, .failed:
                            finish(.failure(NetError.offline))
                        default:
                            break
                        }
                    }
                    self.queue.asyncAfter(deadline: .now() + timeout) { [self] in finish(.failure(NetError.timeout)) }
                    self.connection.start(queue: self.queue)
                }
            }
        }

        func receive() {
            connection.receive(minimumIncompleteLength: 1, maximumLength: 1 << 20) { [self] data, _, complete, error in
                if let data { buffer.append(data) }
                if complete || error != nil {
                    finish(buffer.isEmpty ? .failure(NetError.offline) : .success(buffer))
                } else {
                    receive()
                }
            }
        }

        func finish(_ result: Result<Data, Error>) {
            guard let c = continuation else { return }
            continuation = nil
            connection.stateUpdateHandler = nil
            connection.cancel()
            c.resume(with: result)
        }
    }
}
#endif
