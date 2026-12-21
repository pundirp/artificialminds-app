import WebKit
import AMCore

/// Serves `amsite://artificial-minds.org/...` from the device's store, fetching only what is
/// missing (technical design, section 3). Offline and online are one path. One other address is answered: the page's
/// visit counter script, `amsite://gc.zgo.at/count.js`, from the app's own copy, when the counter's mode runs it
/// (AMCore's VisitCounter). Every other host is refused.
final class SiteSchemeHandler: NSObject, WKURLSchemeHandler {
    let fetcher: Fetcher
    /// The index as it is now, read on every request: the warm web views live as long as the app, and the hashes copied
    /// at launch went stale after an index update (hunt app-review-8).
    private let currentIndex: @MainActor () -> ContentIndex?
    /// The index's hashes by address key, so a stored copy answers without the network; built again when the index
    /// changes.
    private var hashes = IndexHashes()
    private var running: [ObjectIdentifier: Task<Void, Never>] = [:]
    /// UI tests only: one line per answer (see AppModel.trace).
    var log: (@MainActor (String) -> Void)?
    /// A file of the page was served: the reader's wait counts it as the load alive (step 6, F2). Set by the web view's
    /// current owner (SiteWebView); a warm web view moves between owners.
    var onServed: (@MainActor () -> Void)?
    /// UI tests only: the app's copy of count.js was served.
    var onCounterScript: (@MainActor () -> Void)?

    let counterMode: VisitCounter.Mode
    /// The app's copy of count.js (checked against its hash), nil when the mode does not run it.
    let counterScript: Data?

    init(fetcher: Fetcher, index: @escaping @MainActor () -> ContentIndex?, counterMode: VisitCounter.Mode = .off, counterScript: Data? = nil) {
        self.fetcher = fetcher
        self.currentIndex = index
        self.counterMode = counterMode
        self.counterScript = counterScript
    }

    func webView(_ webView: WKWebView, start task: any WKURLSchemeTask) {
        // WebKit asks on the main thread.
        let log = self.log
        if let url = task.request.url, VisitCounter.servesScript(url, mode: counterMode) {
            guard let data = counterScript else {
                MainActor.assumeIsolated { log?("refused count.js: the app's copy is missing or does not match its hash") }
                task.didFailWithError(URLError(.resourceUnavailable)); return
            }
            let response = HTTPURLResponse(url: url, statusCode: 200, httpVersion: "HTTP/1.1", headerFields: [
                "Content-Type": "text/javascript; charset=utf-8",
                "Content-Length": String(data.count),
                "Cache-Control": "no-store",
            ])!
            let served = onCounterScript
            MainActor.assumeIsolated { log?("served count.js \(data.count) bytes from the app's copy"); served?() }
            task.didReceive(response)
            task.didReceive(data)
            task.didFinish()
            return
        }
        guard let url = task.request.url, let web = SiteURL.toWeb(url) else {
            let what = task.request.url.map { "\($0.scheme ?? "")://\($0.host ?? "")\($0.path)" } ?? "no address"
            MainActor.assumeIsolated { log?("refused \(what)") }
            task.didFailWithError(URLError(.unsupportedURL)); return
        }
        let id = ObjectIdentifier(task)
        let expected = MainActor.assumeIsolated { hashes.expected(for: web, in: currentIndex()) }
        let fetcher = self.fetcher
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
                #if AM_ISOLATED_REGRESSION
                let response = HTTPURLResponse(url: url, statusCode: 200, httpVersion: "HTTP/1.1", headerFields: [
                    "Content-Type": f.mimeType + (f.mimeType.hasPrefix("text/") ? "; charset=utf-8" : ""),
                    "Content-Length": String(f.data.count),
                    "Cache-Control": "no-store",
                    "Access-Control-Allow-Origin": "amsite://artificial-minds.org",
                    "X-DNS-Prefetch-Control": "off",
                    "Content-Security-Policy": "default-src amsite: data: blob:; script-src amsite: 'unsafe-inline' 'unsafe-eval' blob:; style-src amsite: 'unsafe-inline'; connect-src amsite:; form-action 'none'; object-src 'none'; base-uri amsite:"
                ])!
                #else
                let response = HTTPURLResponse(url: url, statusCode: 200, httpVersion: "HTTP/1.1", headerFields: [
                    "Content-Type": f.mimeType + (f.mimeType.hasPrefix("text/") ? "; charset=utf-8" : ""),
                    "Content-Length": String(f.data.count),
                    "Cache-Control": "no-store",
                    "Access-Control-Allow-Origin": "amsite://artificial-minds.org",
                ])!
                #endif
                log?("served \(web.lastPathComponent) \(f.data.count) bytes from \(f.provenance.word) in \(Int(Date().timeIntervalSince(asked) * 1000)) ms")
                unsafeTask.didReceive(response)
                unsafeTask.didReceive(f.data)
                unsafeTask.didFinish()
                self.onServed?()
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
