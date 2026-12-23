import Foundation
#if canImport(ImageIO)
import ImageIO
#endif
#if canImport(FoundationXML)
import FoundationXML
#endif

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
    /// Set when the file came from the network but could not be kept on the device (say the device is full): the data
    /// is whole and is served all the same, but it is not in the store or the ledger. The app shows the store's problem
    /// (`.full`: "Not enough space on this device.") rather than a connection message, and the keep loop stops on
    /// `.full` as it did when this was thrown.
    public var notKept: StoreError? = nil
}

/// A moment in a fetcher's history, taken with the ledger a keep plan is made from (`ledgerForKeeping`), so that
/// `drop` can leave alone what was stored, served or chosen after the plan was made.
public struct KeepMark: Sendable, Equatable {
    let step: UInt64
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
    var ledger: Ledger { didSet { held.set(ledger) } }
    /// Which file the device holds for each address, readable without waiting for this actor (`imageOnDevice`).
    private nonisolated let held = HeldFiles()
    let ledgerURL: URL?
    /// Pages and their files carried in the app (read-only; never copied into the store, never dropped).
    let bundle: [String: BundledFile]
    /// When each address was last asked of the network behind a copy served at once, so it is asked at most every
    /// 10 minutes.
    var revalidated: [String: Date] = [:]
    private var lowData = false
    private(set) var revalidating: [String: Task<Void, Never>] = [:]
    /// Counts the fetcher's steps (fetches begun, files stored or served, ledger changes).
    var steps: UInt64 = 0
    /// The step at which each stored hash was last stored or served.
    var touched: [String: UInt64] = [:]
    /// The step at which an opened piece or a Keep choice was last added or changed.
    var choicesChanged: UInt64 = 0
    /// For each address key, the step at which the fetch whose answer is in the ledger began: an older fetch that
    /// answers after a newer one leaves the ledger to the newer one (SAN-3).
    var written: [String: UInt64] = [:]

    public init(client: HTTPClient, store: FileStore, ledger: Ledger = Ledger(), ledgerURL: URL? = nil,
                bundle: [String: BundledFile] = [:]) {
        self.client = client; self.store = store; self.ledger = ledger; self.ledgerURL = ledgerURL; self.bundle = bundle
        held.set(ledger)
    }

    /// True when the app carries this file as the index wants it (the keep loop need not fetch it).
    public nonisolated func carries(_ url: URL, hash: String?) -> Bool {
        guard let b = bundle[SiteURL.key(url)] else { return false }
        return hash == nil || b.hash == hash
    }

    public func currentLedger() -> Ledger {
        checkLegacyImages()
        return ledger
    }

    /// Previous versions accepted a portal's HTML as a successful gallery download. Check the
    /// saved image mappings once per fetcher, before reporting availability or planning a Keep.
    /// Drop only the bad address. The same hash may legitimately serve an HTML page.
    private var checkedImages = false
    private func checkLegacyImages() {
        guard !checkedImages else { return }
        checkedImages = true
        var byHash = [String: Bool]()
        let invalid = ledger.files.compactMap { key, hash -> String? in
            guard let url = URL(string: key), Self.isImage(url) else { return nil }
            if let valid = byHash[hash] { return valid ? nil : key }
            // A missing blob must lose its image alias too. A later page download can
            // recreate that hash and make the old mapping appear usable again.
            let valid = store.has(hash) && (ledger.verifiedImages.contains(hash) ||
                (try? Data(contentsOf: store.path(for: hash), options: .mappedIfSafe)).map(Self.validImage) == true)
            byHash[hash] = valid
            return valid ? nil : key
        }
        let verified = Set(byHash.compactMap { $0.value ? $0.key : nil })
        if !invalid.isEmpty || verified != ledger.verifiedImages {
            updateLedger { ledger in
                ledger.verifiedImages = verified
                for key in invalid { ledger.files.removeValue(forKey: key) }
            }
        }
    }

    private static func isImage(_ url: URL) -> Bool {
        MIME.type(for: url).hasPrefix("image/") ||
            ["ico", "bmp", "tif", "tiff", "heic", "heif", "jxl", "apng"].contains(url.pathExtension.lowercased())
    }

    /// ImageIO can decode a thumbnail from a partial JPEG. Follow the outer stream to its
    /// end marker, skipping length-prefixed segments (including any embedded thumbnail).
    private static func completeJPEG(_ data: Data) -> Bool {
        data.withUnsafeBytes { (bytes: UnsafeRawBufferPointer) -> Bool in
            guard let base = bytes.baseAddress else { return false }
            var i = 2  // after SOI
            var sawScan = false
            while i < bytes.count {
                guard let marker = memchr(base + i, 0xff, bytes.count - i) else { return false }
                i = base.distance(to: marker)
                while i < bytes.count && bytes[i] == 0xff { i += 1 }
                guard i < bytes.count else { return false }
                let code = bytes[i]
                i += 1
                switch code {
                case 0x00, 0x01, 0xd0...0xd7: continue  // stuffed byte, TEM or restart
                case 0xd8: return false  // new image before the outer image ended
                case 0xd9: return sawScan  // allow trailing bytes
                default:
                    guard bytes.count - i >= 2 else { return false }
                    let length = Int(bytes[i]) * 256 + Int(bytes[i + 1])
                    guard length >= 2, length <= bytes.count - i else { return false }
                    if code == 0xda { sawScan = true }
                    i += length
                }
            }
            return false
        }
    }

    /// ImageIO can render a preview even when an AVIF download ends inside the media
    /// data. Check each outer ISO BMFF box without copying or decoding the full image.
    private static func completeBoxes(_ data: Data) -> Bool {
        data.withUnsafeBytes { (bytes: UnsafeRawBufferPointer) -> Bool in
            // Item bytes can be in a top-level mdat or an idat inside the meta box.
            func hasPayload(from start: Int, to end: Int, inMeta: Bool) -> Bool {
                var offset = start
                var found = false
                while offset < end {
                    let remaining = end - offset
                    guard remaining >= 8 else { return false }
                    let size = UInt32(bigEndian: bytes.loadUnaligned(fromByteOffset: offset, as: UInt32.self))
                    let type = UInt32(bigEndian: bytes.loadUnaligned(fromByteOffset: offset + 4, as: UInt32.self))
                    let header = size == 1 ? 16 : 8
                    guard remaining >= header else { return false }
                    let length: UInt64
                    switch size {
                    case 0: length = UInt64(remaining)
                    case 1:
                        length = UInt64(bigEndian: bytes.loadUnaligned(fromByteOffset: offset + 8, as: UInt64.self))
                    default: length = UInt64(size)
                    }
                    guard length >= header, length <= remaining else { return false }
                    let next = offset + Int(length)
                    if type == (inMeta ? 0x69646174 : 0x6d646174), length > header {
                        found = true
                    } else if !inMeta && type == 0x6d657461 && length >= header + 4 { // meta version and flags
                        if hasPayload(from: offset + header + 4, to: next, inMeta: true) { found = true }
                    }
                    offset = next
                }
                return found
            }
            return hasPayload(from: 0, to: bytes.count, inMeta: false)
        }
    }

    private static func validImage(_ data: Data) -> Bool {
        guard !data.isEmpty else { return false }
        let boxed = data.dropFirst(4).starts(with: "ftyp".utf8)
        if boxed && !completeBoxes(data) { return false }
        let jpeg = data.starts(with: [255,216])
        if jpeg && !completeJPEG(data) { return false }
        // ImageIO can accept the beginning of a PNG before it has a complete last chunk.
        let png = data.starts(with: [137,80,78,71,13,10,26,10])
        if png && data.range(of: Data([0,0,0,0,73,69,78,68,174,66,96,130]), options: .backwards) == nil {
            return false
        }
        #if canImport(ImageIO)
        if let source = CGImageSourceCreateWithData(data as CFData, nil),
           CGImageSourceGetCount(source) > 0 {
            // Require a decodable frame. Status and metadata alone accept truncated images.
            // A one-pixel request can fail for valid AVIF artwork, including Privacy.
            let options = [kCGImageSourceCreateThumbnailFromImageAlways: true,
                           kCGImageSourceThumbnailMaxPixelSize: boxed ? 32 : 1] as CFDictionary
            if CGImageSourceCreateThumbnailAtIndex(source, 0, options) != nil,
               CGImageSourceGetStatusAtIndex(source, 0) == .statusComplete { return true }
        }
        #else
        // The Linux index tool has no system image decoder. Recognize common binary containers.
        if png { return data.count >= 57 && data.dropFirst(12).starts(with: "IHDR".utf8) }
        if jpeg { return data.count > 16 }
        if data.starts(with: "GIF8".utf8) { return data.count > 13 && data.last == 59 }
        if data.starts(with: "RIFF".utf8) { return data.count >= 20 && data.dropFirst(8).starts(with: "WEBP".utf8) }
        if data.count >= 24 && (boxed ||
            data.starts(with: [73,73,42,0]) || data.starts(with: [77,77,0,42]) ||
            data.starts(with: [0,0,1,0]) || data.starts(with: [255,10]) ||
            data.starts(with: "BM".utf8)) { return true }
        #endif
        // SVG is XML. Only accept a complete document with an SVG root, never nested SVG in HTML.
        guard let first = data.first, first <= 32 || [60,239,254,255].contains(first) else { return false }
        let parser = XMLParser(data: data)
        let root = VectorRoot()
        parser.shouldProcessNamespaces = true
        parser.delegate = root
        parser.shouldResolveExternalEntities = false
        return parser.parse() && root.name == "svg"
    }

    private final class VectorRoot: NSObject, XMLParserDelegate {
        var name: String?
        func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?,
                    qualifiedName qName: String?, attributes attributeDict: [String: String] = [:]) {
            if name == nil { name = elementName }
        }
    }

    public func updateLedger(_ change: @Sendable (inout Ledger) -> Void) {
        let before = ledger
        change(&ledger)
        steps += 1
        if !ledger.keep.isSubset(of: before.keep) || ledger.opened.contains(where: { before.opened[$0.key] != $0.value }) {
            choicesChanged = steps
        }
        for (k, h) in ledger.files where before.files[k] != h { touched[h] = steps }
        if let ledgerURL { try? ledger.save(to: ledgerURL) }
    }

    func touch(_ hash: String) {
        steps += 1
        touched[hash] = steps
    }

    /// The ledger to plan keeping from (`OfflinePolicy.plan`), and a mark of this moment to give `drop`.
    public func ledgerForKeeping() -> (ledger: Ledger, mark: KeepMark) {
        checkLegacyImages()
        return (ledger, KeepMark(step: steps))
    }

    /// Removes from the store the hashes a keep plan drops, safely against the reader (SAN-1, SAN-5). Skipped are:
    /// every hash this fetcher stored or served after `mark` (a page the reader is opening, a fetch that just landed),
    /// every hash the ledger came to name after `mark`, and everything when an opened piece or a Keep choice was added
    /// since `mark` (a newer plan decides then; markOpened starts one). Runs on the fetcher's actor, so a drop never
    /// lands between a fetch's store and its ledger entry. Returns the hashes removed.
    @discardableResult
    public func drop(_ hashes: Set<String>, plannedAt mark: KeepMark) -> Set<String> {
        guard choicesChanged <= mark.step else { return [] }
        var removed = Set<String>()
        for h in hashes where (touched[h] ?? 0) <= mark.step {
            store.remove(h)
            touched[h] = nil
            removed.insert(h)
        }
        return removed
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
            touch(h)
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
        checkLegacyImages()
        let key = SiteURL.key(url)
        let mime = MIME.type(for: url)
        if let h = expected, let d = store.data(h),
           !Self.isImage(url) || ledger.verifiedImages.contains(h) || Self.validImage(d) {
            touch(h)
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
            touch(h)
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
                touch(h)
                revalidate(url, expected: expected)
                return Fetched(data: d, hash: h, mimeType: mime, provenance: .staleStore)
            }
        }
        do {
            return try await fetchAndKeep(url, expected: expected)
        } catch let e as NetError {
            if let h = ledger.files[key], let d = store.data(h) {
                touch(h)
                return Fetched(data: d, hash: h, mimeType: mime, provenance: .staleStore)
            }
            throw e
        }
    }

    /// A copy of `url` already on the device, carried in the app or kept by address, with no network; nil when there
    /// is none. For a stand-in shown at once while a larger file comes (step 4, F21: the viewer opened from the widget
    /// stayed blank while the 1200-pixel picture was fetched, though the gallery's small copy was on the device).
    public func localFile(_ url: URL) -> Fetched? {
        checkLegacyImages()
        let key = SiteURL.key(url)
        let mime = MIME.type(for: url)
        if let b = bundle[key], let d = try? Data(contentsOf: b.file) {
            return Fetched(data: d, hash: b.hash, mimeType: mime, provenance: .bundle)
        }
        if let h = ledger.files[key], let d = store.data(h) {
            touch(h)
            return Fetched(data: d, hash: h, mimeType: mime, provenance: .store)
        }
        return nil
    }

    /// The picture `file(_:expected:)` would answer with from the device, read at once and without waiting for this
    /// actor, so a view can draw it in its first frame; nil when the device holds no whole copy. Marks nothing as
    /// used and asks no network: the caller still calls `file`.
    public nonisolated func imageOnDevice(_ url: URL, expected: String?) -> (data: Data, hash: String)? {
        let key = SiteURL.key(url)
        // Under the hash the index lists, a stored file is whole.
        if let h = expected, let d = store.data(h) { return (d, h) }
        if let b = bundle[key], expected == nil || expected == b.hash, let d = try? Data(contentsOf: b.file) { return (d, b.hash) }
        if let (h, checked) = held.file(key), let d = store.data(h), checked || Self.validImage(d) { return (d, h) }
        if let b = bundle[key], let d = try? Data(contentsOf: b.file) { return (d, b.hash) }
        return nil
    }

    /// The network's copy, checked against the index's hash (one cache-busting retry), kept under its real hash.
    func fetchAndKeep(_ url: URL, expected: String?) async throws -> Fetched {
        let key = SiteURL.key(url)
        let mime = MIME.type(for: url)
        steps += 1
        let began = steps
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
            // Bytes that do not match the index, for an address the device already has a copy of (kept or carried in
            // the app): refused. The good copy stays in the ledger and in front of the reader, and the address is asked
            // again at the next check (at most every 10 minutes). Only a file the device has never had is served and
            // kept under its real hash, because the alternative is "This did not load." (follow the site, 1d).
            if case .networkMismatch = provenance, hasCopy(key) { throw NetError.other(Self.mismatch) }
            // Remove can finish its drop while this task waits for the network. A late 200 from
            // the cancelled pass must not put the file back. No actor suspension until ledger commit.
            try Task.checkCancellation()
            // A store that cannot keep the file (the device is full) must not cost the reader the bytes that arrived
            // (app-review-4): they are served, marked as not kept, and left out of the ledger.
            do {
                try store.put(data)
            } catch let e as StoreError {
                return Fetched(data: data, hash: real, mimeType: mime, provenance: provenance, notKept: e)
            }
            touch(real)
            // An older fetch of this address answering after a newer one has written the ledger: the file is served
            // (and stays in the store until a keep pass drops it), but the ledger keeps the newer answer (SAN-3).
            if let w = written[key], w > began, ledger.files[key] != nil {
                return Fetched(data: data, hash: real, mimeType: mime, provenance: provenance)
            }
            written[key] = began
            let kept = real
            let found: [URL]? = {
                if mime == "text/html" { return String(data: data, encoding: .utf8).map { PageAssets.fromHTML($0, page: url) } }
                if mime == "text/css" { return String(data: data, encoding: .utf8).map { PageAssets.fromCSS($0, sheet: url) } }
                return nil
            }()
            updateLedger { l in
                l.files[key] = kept
                if Self.isImage(url) { l.verifiedImages.insert(kept) }
                if let found { l.assets[key] = found }
            }
            return Fetched(data: data, hash: real, mimeType: mime, provenance: provenance)
        }
    }

    /// The error of a download refused because it does not match the index while a good copy is on the device.
    public static let mismatch = "the file does not match the index; the copy on the device stays"

    /// True when the device has a copy of this address: kept in the store, or carried in the app.
    func hasCopy(_ key: String) -> Bool {
        if let h = ledger.files[key], store.has(h) { return true }
        return bundle[key] != nil
    }

    /// A refresh started behind a stale copy can outlive the keep pass that asked for it.
    /// Cancel only those background requests. A reader can still fetch a missing page.
    public func setLowDataMode(_ constrained: Bool) {
        lowData = constrained
        guard constrained else { return }
        for (key, task) in revalidating {
            task.cancel()
            revalidated.removeValue(forKey: key) // eligible again as soon as the constraint lifts
        }
        revalidating.removeAll()
    }

    /// Fetches the file behind a copy already served, at most every 10 minutes per address; failures are quiet.
    func revalidate(_ url: URL, expected: String?) {
        let key = SiteURL.key(url)
        guard !lowData, !Task.isCancelled, revalidating[key] == nil else { return }
        if let t = revalidated[key], Date().timeIntervalSince(t) < FetchPolicy.indexInterval { return }
        revalidated[key] = Date()
        revalidating[key] = Task {
            _ = try? await self.fetchAndKeep(url, expected: expected)
            // A cancelled task may finish after a replacement started for the same key.
            if !Task.isCancelled { self.revalidating.removeValue(forKey: key) }
        }
    }

    /// One GET with one retry. A 404 or 410 is not retried.
    func get(_ url: URL) async throws -> Data {
        var last: Error = NetError.other("no attempt")
        for attempt in 0...FetchPolicy.retries {
            try Task.checkCancellation()   // no retry after cancellation, including a cache-busting GET
            do {
                let r = try await client.send(HTTPRequest(url: url))
                try Task.checkCancellation()
                if r.status == 200 {
                    if Self.isImage(url) {
                        let type = (r.headers["content-type"] ?? "").lowercased()
                        if type.contains("text/html") || type.contains("application/xhtml+xml") || !Self.validImage(r.body) {
                            throw NetError.other("Invalid image response")
                        }
                    }
                    return r.body
                }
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

/// The ledger's addresses, hashes and checked pictures behind a lock, for `Fetcher.imageOnDevice`.
private final class HeldFiles: @unchecked Sendable {
    private let lock = NSLock()
    private var files: [String: String] = [:]
    private var checked: Set<String> = []
    func set(_ ledger: Ledger) { lock.withLock { files = ledger.files; checked = ledger.verifiedImages } }
    func file(_ key: String) -> (hash: String, checked: Bool)? {
        lock.withLock { files[key].map { ($0, checked.contains($0)) } }
    }
}
