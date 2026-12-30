import Foundation
import Network
import XCTest

/// The test's own talk with the made-up site on this machine (Testing/follow-site/site-server.py): which version it serves, what was
/// asked of it, and what belongs in each version. A plain GET on 127.0.0.1.
struct MadeUpSite {
    let port: UInt16
    let expect: [String: Any]

    init(port text: String) throws {
        port = try XCTUnwrap(UInt16(text), "a port")
        let told = try XCTUnwrap(Self.get("/__am/expect", port), "the made-up site does not answer")
        expect = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(told.utf8)) as? [String: Any], "what the site says of its versions")
    }

    func says(_ key: String) -> String { expect[key].map { "\($0)" } ?? "?" }
    func serve(_ version: String) { XCTAssertEqual(Self.get("/__am/use?v=\(version)", port), "ok \(version)", "the made-up site serves \(version)") }
    /// The site answers for its list only after so many seconds.
    func holdItsList(for seconds: Double) { XCTAssertEqual(Self.get("/__am/hold?s=\(seconds)", port), "ok", "the made-up site takes its time") }
    func holdItsWords(for seconds: Double) { XCTAssertEqual(Self.get("/__am/holdsearch?s=\(seconds)", port), "ok", "the made-up site takes its time") }
    func timesAsked(_ path: String) -> Int { Int(Self.get("/__am/count?path=\(path)", port) ?? "") ?? -1 }

    private final class Answer: @unchecked Sendable { var data = Data() }

    private static func get(_ target: String, _ port: UInt16) -> String? {
        guard let p = NWEndpoint.Port(rawValue: port) else { return nil }
        let line = NWConnection(host: "127.0.0.1", port: p, using: .tcp), queue = DispatchQueue(label: "made-up-site"), done = DispatchSemaphore(value: 0), answer = Answer()
        @Sendable func receive() {
            line.receive(minimumIncompleteLength: 1, maximumLength: 1 << 20) { data, _, complete, error in
                if let data { answer.data.append(data) }
                if complete || error != nil { done.signal() } else { receive() }
            }
        }
        line.stateUpdateHandler = { state in
            switch state {
            case .ready:
                line.send(content: Data("GET \(target) HTTP/1.1\r\nHost: 127.0.0.1\r\nConnection: close\r\n\r\n".utf8), completion: .contentProcessed { _ in })
                receive()
            case .failed, .waiting: done.signal()
            default: break
            }
        }
        line.start(queue: queue)
        _ = done.wait(timeout: .now() + 10)
        line.cancel()
        let text = queue.sync { String(decoding: answer.data, as: UTF8.self) }
        guard let body = text.range(of: "\r\n\r\n"), text.contains(" 200 ") else { return nil }
        return String(text[body.upperBound...])
    }
}
