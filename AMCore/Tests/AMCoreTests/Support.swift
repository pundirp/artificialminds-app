import Foundation
import XCTest
@testable import AMCore

enum Fixture {
    static func url(_ name: String) -> URL {
        Bundle.module.url(forResource: "Fixtures/" + name, withExtension: nil)!
    }
    static func data(_ name: String) -> Data { try! Data(contentsOf: url(name)) }
    static var appJSON: Data { data("app.json") }
    static var index: ContentIndex { try! IndexDecoder.decode(appJSON) }

    /// The real app.json with a change made to it, for the cases the website has not published yet.
    static func appJSON(_ change: (inout [String: Any]) -> Void) -> Data {
        var top = try! JSONSerialization.jsonObject(with: appJSON) as! [String: Any]
        change(&top)
        return try! JSONSerialization.data(withJSONObject: top)
    }

    static func piece(_ top: inout [String: Any], _ id: String, _ change: (inout [String: Any]) -> Void) {
        var pieces = top["pieces"] as! [[String: Any]]
        let i = pieces.firstIndex { $0["id"] as? String == id }!
        change(&pieces[i])
        top["pieces"] = pieces
    }

    static func json<T: Decodable>(_ name: String, as: T.Type) -> T {
        try! JSONDecoder().decode(T.self, from: data(name))
    }
}

func tempDir() -> URL {
    let u = FileManager.default.temporaryDirectory.appendingPathComponent("amcore-tests-" + UUID().uuidString)
    try! FileManager.default.createDirectory(at: u, withIntermediateDirectories: true)
    return u
}

/// A network that answers from a table and records what it was asked.
actor FakeNetwork: HTTPClient {
    var routes: [String: [Result<HTTPResponse, NetError>]] = [:]
    var log: [HTTPRequest] = []

    /// Sets the answers for an address, in order; the last one repeats.
    func on(_ url: String, _ answers: Result<HTTPResponse, NetError>...) { routes[url] = answers }

    nonisolated func send(_ request: HTTPRequest) async throws -> HTTPResponse {
        try await answer(request)
    }

    func answer(_ request: HTTPRequest) throws -> HTTPResponse {
        log.append(request)
        let key = request.url.absoluteString
        guard var list = routes[key], !list.isEmpty else { throw NetError.offline }
        let first = list.count > 1 ? list.removeFirst() : list[0]
        routes[key] = list
        return try first.get()
    }

    func requests() -> [HTTPRequest] { log }
}
