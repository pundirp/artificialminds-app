import Foundation

/// How a file was obtained, so the reader and the nightly log can tell.
public enum Provenance: Sendable, Equatable {
    case store
    case network
    /// Fetched, but its hash did not match the index even after the cache-busting retry. Served
    /// and kept under its real hash; the next index settles it.
    case networkMismatch(real: String)
    /// An older kept copy (by address) was served: the network failed, or it is asked behind the copy.
    case staleStore
    /// The app's own bundled copy (Pages/).
    case bundle
}

public struct Fetched: Sendable {
    public var data: Data
    public var hash: String
    public var mimeType: String
    public var provenance: Provenance
}

/// A file the app carries in its own bundle (Pages/, tools/bundle-pages.py): where it is and its hash.
public struct BundledFile: Sendable, Equatable {
    public var file: URL
    public var hash: String
    public init(file: URL, hash: String) { self.file = file; self.hash = hash }

    /// Reads `manifest.json` in a bundled folder: {"pages": {"<address>": {"name": ..., "hash": ...}}}, by address key.
    public static func manifest(in folder: URL) -> [String: BundledFile] {
        guard let d = try? Data(contentsOf: folder.appendingPathComponent("manifest.json")),
              let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any],
              let pages = o["pages"] as? [String: [String: String]] else { return [:] }
        var out: [String: BundledFile] = [:]
        for (address, v) in pages {
            guard let u = URL(string: address), let name = v["name"], let h = v["hash"] else { continue }
            out[SiteURL.key(u)] = BundledFile(file: folder.appendingPathComponent(name), hash: h)
        }
        return out
    }
}

/// The device's copy first; the network only for what is missing (technical design, section 3).
public actor Fetcher {
    let client: HTTPClient
    let store: FileStore
    var ledger: Ledger
    let ledgerURL: URL?
    /// Pages and their files carried in the app (read-only; never copied into the store, never dropped).
    let bundle: [String: BundledFile]
    /// When each address was last asked of the network behind a copy served at once, so it is asked at most every
    /// 10 minutes.
    var revalidated: [String: Date] = [:]

    public init(client: HTTPClient, store: FileStore, ledger: Ledger = Ledger(), ledgerURL: URL? = nil,
                bundle: [String: BundledFile] = [:]) {
        self.client = client; self.store = store; self.ledger = ledger; self.ledgerURL = ledgerURL; self.bundle = bundle
    }

    /// True when the app carries this file as the index wants it (the keep loop need not fetch it).
    public nonisolated func carries(_ url: URL, hash: String?) -> Bool {
        guard let b = bundle[SiteURL.key(url)] else { return false }
        return hash == nil || b.hash == hash
    }

    public func currentLedger() -> Ledger { ledger }

    public func updateLedger(_ change: @Sendable (inout Ledger) -> Void) {
        change(&ledger)
        if let ledgerURL { try? ledger.save(to: ledgerURL) }
    }

    /// Puts files the app bundles (Starter/files) into the store under their addresses, unless the store already
    /// holds a copy for that address: a first launch with no connection then shows Home's pictures, the gallery and
    /// one essay. A page's files are learnt as for a fetched page. Returns how many were added.
    @discardableResult
    public func seed(_ files: [(url: URL, data: Data)]) -> Int {
        var added = 0
        var learnt: [String: [URL]] = [:], kept: [String: String] = [:]
        for f in files {
            let key = SiteURL.key(f.url)
            if let h = ledger.files[key], store.has(h) { continue }
            guard let h = try? store.put(f.data) else { continue }
            kept[key] = h
            let mime = MIME.type(for: f.url)
            if mime == "text/html", let t = String(data: f.data, encoding: .utf8) { learnt[key] = PageAssets.fromHTML(t, page: f.url) }
            if mime == "text/css", let t = String(data: f.data, encoding: .utf8) { learnt[key] = PageAssets.fromCSS(t, sheet: f.url) }
            added += 1
        }
        if added > 0 {
            let kept = kept, learnt = learnt
            updateLedger { l in
                for (k, h) in kept { l.files[k] = h }
                for (k, a) in learnt { l.assets[k] = a }
            }
        }
        return added
    }

    /// The file at `url` (an https address on the site). `expected` is the hash the index gives.
    public func file(_ url: URL, expected: String?) async throws -> Fetched {
        let key = SiteURL.key(url)
        let mime = MIME.type(for: url)
        if let h = expected, let d = store.data(h) {
            return Fetched(data: d, hash: h, mimeType: mime, provenance: .store)
        }
        // The app's own copy, when it is the one the index wants (or the index names no hash): at once, with no
        // network (sitting 14: a first open waited 8 to 9 s on the network).
        if let b = bundle[key], expected == nil || expected == b.hash, let d = try? Data(contentsOf: b.file) {
            return Fetched(data: d, hash: b.hash, mimeType: mime, provenance: .bundle)
        }
        // Not listed with a hash: a copy kept by address answers at once; it is refreshed when the
        // index lists the file or the page that loads it changes.
        if expected == nil, let h = ledger.files[key], let d = store.data(h) {
            return Fetched(data: d, hash: h, mimeType: mime, provenance: .store)
        }
        // Listed with a hash the device lacks, but an earlier copy is kept (or carried): that copy answers at once,
        // and the network is asked behind it, so the next open has the newer one (sitting 14: never a blank page
        // for seconds while a page that is already here is fetched again).
        if expected != nil {
            let kept: (Data, String)? = {
                if let h = ledger.files[key], let d = store.data(h) { return (d, h) }
                if let b = bundle[key], let d = try? Data(contentsOf: b.file) { return (d, b.hash) }
                return nil
            }()
            if let (d, h) = kept {
                revalidate(url, expected: expected)
                return Fetched(data: d, hash: h, mimeType: mime, provenance: .staleStore)
            }
        }
        do {
            return try await fetchAndKeep(url, expected: expected)
        } catch let e as NetError {
            if let h = ledger.files[key], let d = store.data(h) {
                return Fetched(data: d, hash: h, mimeType: mime, provenance: .staleStore)
            }
            throw e
        }
    }

    /// The network's copy, checked against the index's hash (one cache-busting retry), kept under its real hash.
    func fetchAndKeep(_ url: URL, expected: String?) async throws -> Fetched {
        let key = SiteURL.key(url)
        let mime = MIME.type(for: url)
        do {
            var data = try await get(url)
            var real = SHA256Hex.hash(data)
            var provenance = Provenance.network
            if let h = expected, h != real {
                do {
                    let retried = try await get(FetchPolicy.cacheBusting(url, hash: h))
                    guard !retried.isEmpty else { throw NetError.other("empty answer") }
                    data = retried
                    real = SHA256Hex.hash(data)
                    if real != h { provenance = .networkMismatch(real: real) }
                } catch let e as NetError {
                    // The retry failed, but the first answer arrived whole (say the page was edited after the index
                    // was built): serve and keep it, marked as a mismatch, rather than lose it. An empty first answer
                    // is still a failed fetch (the guard below never keeps one).
                    guard !data.isEmpty else { throw e }
                    provenance = .networkMismatch(real: real)
                }
            }
            // An empty 200 (a dropped connection, a captive portal) is a failed fetch: never kept, never in the
            // ledger; the catch below serves the kept copy instead, as for a network error.
            guard !data.isEmpty else { throw NetError.other("empty answer") }
            try store.put(data)
            let kept = real
            let found: [URL]? = {
                if mime == "text/html" { return String(data: data, encoding: .utf8).map { PageAssets.fromHTML($0, page: url) } }
                if mime == "text/css" { return String(data: data, encoding: .utf8).map { PageAssets.fromCSS($0, sheet: url) } }
                return nil
            }()
            updateLedger { l in
                l.files[key] = kept
                if let found { l.assets[key] = found }
            }
            return Fetched(data: data, hash: real, mimeType: mime, provenance: provenance)
        }
    }

    /// Fetches the file behind a copy already served, at most every 10 minutes per address; failures are quiet.
    func revalidate(_ url: URL, expected: String?) {
        let key = SiteURL.key(url)
        if let t = revalidated[key], Date().timeIntervalSince(t) < FetchPolicy.indexInterval { return }
        revalidated[key] = Date()
        Task { _ = try? await self.fetchAndKeep(url, expected: expected) }
    }

    /// One GET with one retry. A 404 or 410 is not retried.
    func get(_ url: URL) async throws -> Data {
        var last: Error = NetError.other("no attempt")
        for attempt in 0...FetchPolicy.retries {
            do {
                let r = try await client.send(HTTPRequest(url: url))
                if r.status == 200 { return r.body }
                if r.status == 404 || r.status == 410 { throw NetError.status(r.status) }
                last = NetError.status(r.status)
            } catch NetError.offline {
                throw NetError.offline
            } catch let e as NetError {
                if case .status(let s) = e, s == 404 || s == 410 { throw e }
                last = e
            }
            _ = attempt
        }
        throw last
    }
}

public enum MIME {
    public static func type(for url: URL) -> String {
        switch url.pathExtension.lowercased() {
        case "html", "htm", "": return "text/html"
        case "css": return "text/css"
        case "js", "mjs": return "text/javascript"
        case "json": return "application/json"
        case "svg": return "image/svg+xml"
        case "webp": return "image/webp"
        case "jpg", "jpeg": return "image/jpeg"
        case "png": return "image/png"
        case "gif": return "image/gif"
        case "avif": return "image/avif"
        case "woff2": return "font/woff2"
        case "woff": return "font/woff"
        case "mp4", "m4v": return "video/mp4"
        case "webm": return "video/webm"
        case "mp3": return "audio/mpeg"
        case "txt": return "text/plain"
        case "xml": return "application/xml"
        case "pdf": return "application/pdf"
        case "ico": return "image/x-icon"
        default: return "application/octet-stream"
        }
    }
}
