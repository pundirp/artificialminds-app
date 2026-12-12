import WebKit
import AMCore

/// Serves `amsite://artificial-minds.org/...` from the device's store, fetching only what is
/// missing (technical design, section 3). Offline and online are one path.
final class SiteSchemeHandler: NSObject, WKURLSchemeHandler {
    let fetcher: Fetcher
    /// Hashes the index gives, by address key, so a stored copy answers without the network.
    let hashes: [String: String]
    private var running: [ObjectIdentifier: Task<Void, Never>] = [:]
    /// UI tests only: one line per answer (see AppModel.trace).
    var log: (@MainActor (String) -> Void)?

    init(fetcher: Fetcher, index: ContentIndex?) {
        self.fetcher = fetcher
        var h: [String: String] = [:]
        for p in index?.pieces ?? [] {
            if let x = p.hash { h[SiteURL.key(p.url)] = x }
            for f in p.files { if let x = f.hash { h[SiteURL.key(f.url)] = x } }
            if let c = p.companion, let x = c.hash { h[SiteURL.key(c.url)] = x }
        }
        hashes = h
    }

    func webView(_ webView: WKWebView, start task: any WKURLSchemeTask) {
        guard let url = task.request.url, let web = SiteURL.toWeb(url) else {
            task.didFailWithError(URLError(.unsupportedURL)); return
        }
        let id = ObjectIdentifier(task)
        let expected = hashes[SiteURL.key(web)]
        let fetcher = self.fetcher
        let log = self.log
        // UNCHECKED: WKURLSchemeTask is not Sendable; it is only touched on the main actor below.
        nonisolated(unsafe) let unsafeTask = task
        let asked = Date()
        running[id] = Task { @MainActor in
            defer { self.running[id] = nil }
            do {
                // UI tests only: the mock's ?net=slow and ?net=fail, so the reader's slow and failed states can be
                // seen (launch arguments -uiTestingNetSlow, -uiTestingNetFail).
                if TestSwitch.netSlow { try await Task.sleep(for: .seconds(20)) }
                if TestSwitch.netFail {
                    try await Task.sleep(for: .milliseconds(700))
                    throw URLError(.cannotConnectToHost)
                }
                let f = try await fetcher.file(web, expected: expected)
                guard !Task.isCancelled else { return }
                let response = HTTPURLResponse(url: url, statusCode: 200, httpVersion: "HTTP/1.1", headerFields: [
                    "Content-Type": f.mimeType + (f.mimeType.hasPrefix("text/") ? "; charset=utf-8" : ""),
                    "Content-Length": String(f.data.count),
                    "Cache-Control": "no-store",
                    "Access-Control-Allow-Origin": "amsite://artificial-minds.org",
                ])!
                log?("served \(web.lastPathComponent) \(f.data.count) bytes from \(f.provenance.word) in \(Int(Date().timeIntervalSince(asked) * 1000)) ms")
                unsafeTask.didReceive(response)
                unsafeTask.didReceive(f.data)
                unsafeTask.didFinish()
            } catch {
                guard !Task.isCancelled else { return }
                log?("failed \(web.lastPathComponent): \(error)")
                unsafeTask.didFailWithError(error)
            }
        }
    }

    func webView(_ webView: WKWebView, stop task: any WKURLSchemeTask) {
        running.removeValue(forKey: ObjectIdentifier(task))?.cancel()
    }
}

private extension Provenance {
    /// For the trace: where a file came from.
    var word: String {
        switch self {
        case .store: return "store"
        case .bundle: return "app"
        case .network: return "network"
        case .networkMismatch: return "network (other hash)"
        case .staleStore: return "kept copy"
        }
    }
}
