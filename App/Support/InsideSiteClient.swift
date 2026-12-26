#if DEBUG
import Foundation
import AMCore

/// UI tests only (`-uiTestingSiteInside`, Debug builds): answers for the site from what the app carries, so that a test can watch
/// it download with no server and no network. A full-size picture of the gallery is answered with its small copy, which is a
/// whole picture too.
struct InsideSiteClient: HTTPClient {
    private final class Shelf: @unchecked Sendable {
        let files: [String: URL], originals: [String: Int]
        private let lock = NSLock()
        private var asked: [String: Int] = [:]
        init() {
            let bundle = Bundle.main.url(forResource: "Pages", withExtension: nil).map(BundledFile.manifest) ?? [:]
            var files = bundle.mapValues(\.file), originals: [String: Int] = [:]
            if let dir = Bundle.main.url(forResource: "files", withExtension: nil, subdirectory: "Starter"),
               let d = try? Data(contentsOf: dir.appendingPathComponent("manifest.json")),
               let names = (try? JSONSerialization.jsonObject(with: d) as? [String: Any])?["files"] as? [String: String] {
                for (address, name) in names { if let u = URL(string: address) { files[SiteURL.key(u)] = dir.appendingPathComponent(name) } }
            }
            if let d = AppPaths.starterIndex, let index = try? IndexDecoder.decode(d) {
                for (i, p) in index.pictures.enumerated() where files[SiteURL.key(p.file)] == nil {
                    files[SiteURL.key(p.file)] = files[SiteURL.key(p.smallFile)]
                    originals[SiteURL.key(p.file)] = i
                }
            }
            self.files = files; self.originals = originals
        }
        func times(_ key: String) -> Int { lock.withLock { asked[key, default: 0] += 1; return asked[key] ?? 0 } }
    }
    private let shelf = Shelf()

    func send(_ request: HTTPRequest) async throws -> HTTPResponse {
        let key = SiteURL.key(request.url), type = MIME.type(for: request.url)
        if request.url.lastPathComponent == "favicon-brain.ico" { return HTTPResponse(status: 200, headers: ["content-type": type], body: Data([0, 0, 1, 0])) }
        if let i = shelf.originals[key] {
            if TestSwitch.force("PICTURESLATE") { try await Task.sleep(for: .milliseconds(200)) }
            if TestSwitch.force("PICTURESMISS"), i % 4 == 0, shelf.times(key) <= FetchPolicy.retries + 1 { return HTTPResponse(status: 500, headers: [:], body: Data()) }
        }
        guard request.url.host == ContentIndex.siteHost, let file = shelf.files[key], let body = try? Data(contentsOf: file) else {
            return HTTPResponse(status: 404, headers: [:], body: Data())
        }
        return HTTPResponse(status: 200, headers: ["content-type": type], body: body)
    }
}
#endif
