import XCTest
import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
@testable import AMCore

// The app's own logic run against the published website, end to end (hunt "live-site", tests/hunt-live-site).
// Runs only with AM_LIVE=1 (workflow .github/workflows/live-site.yml); everywhere else it is skipped, so no other run
// touches the network. Every finding is printed as a line starting "LIVE " for the job log; the test fails on nothing,
// because the point is the list. Network: at most 4 requests at a time, 120 ms apart, HEAD for pictures.

struct LiveGot: Sendable {
    var status: Int
    var body: Data
    var type: String?
    var length: Int?
    var error: String?
    var ok: Bool { status == 200 }
    var text: String { String(decoding: body, as: UTF8.self) }
}

actor LiveGate {
    var free: Int
    var waiters: [CheckedContinuation<Void, Never>] = []
    init(_ n: Int) { free = n }
    func enter() async {
        if free > 0 { free -= 1; return }
        await withCheckedContinuation { waiters.append($0) }
    }
    func leave() {
        if waiters.isEmpty { free += 1 } else { waiters.removeFirst().resume() }
    }
}

actor LiveNet {
    let client = URLSessionHTTPClient()
    let gate = LiveGate(4)
    var done: [String: LiveGot] = [:]
    var flying: [String: Task<LiveGot, Never>] = [:]
    var requests = 0
    var bytes = 0

    func get(_ u: URL) async -> LiveGot { await once("GET " + u.absoluteString) { await self.send(u, "GET") } }

    func head(_ u: URL) async -> LiveGot {
        if let g = done["GET " + u.absoluteString] { return g }
        return await once("HEAD " + u.absoluteString) { await self.send(u, "HEAD") }
    }

    func stats() -> (Int, Int) { (requests, bytes) }

    private func once(_ key: String, _ make: @escaping @Sendable () async -> LiveGot) async -> LiveGot {
        if let g = done[key] { return g }
        if let t = flying[key] { return await t.value }
        let t = Task { await make() }
        flying[key] = t
        let g = await t.value
        done[key] = g
        flying[key] = nil
        return g
    }

    private func count(_ n: Int) { requests += 1; bytes += n }

    func send(_ u: URL, _ method: String) async -> LiveGot {
        var last = LiveGot(status: -1, body: Data(), type: nil, length: nil, error: "not tried")
        for attempt in 0..<3 {
            await gate.enter()
            try? await Task.sleep(nanoseconds: 120_000_000)
            do {
                let r = try await client.send(HTTPRequest(url: u, method: method,
                                                          headers: ["User-Agent": "AMCore-live-check/1.0"], timeout: 30))
                await gate.leave()
                count(r.body.count)
                let len = method == "GET" ? r.body.count : r.headers["content-length"].flatMap { Int($0) }
                let g = LiveGot(status: r.status, body: r.body, type: r.headers["content-type"], length: len, error: nil)
                if method == "HEAD", r.status == 405 || r.status == 403 || r.status == 501 { return await send(u, "GET") }
                if r.status >= 500 || r.status == 429 {
                    last = g
                    try? await Task.sleep(nanoseconds: UInt64(attempt + 1) * 2_000_000_000)
                    continue
                }
                return g
            } catch {
                await gate.leave()
                last = LiveGot(status: -1, body: Data(), type: nil, length: nil, error: String(describing: error))
                try? await Task.sleep(nanoseconds: UInt64(attempt + 1) * 2_000_000_000)
            }
        }
        return last
    }
}

/// Small HTML readers for the checks (the app's own readers are used wherever the app has one).
enum LiveHTML {
    static func all(_ pattern: String, in text: String) -> [String] {
        guard let re = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else { return [] }
        let ns = text as NSString
        return re.matches(in: text, range: NSRange(location: 0, length: ns.length)).compactMap { m in
            for g in 1..<max(m.numberOfRanges, 2) where g < m.numberOfRanges {
                let r = m.range(at: g)
                if r.location != NSNotFound { return ns.substring(with: r) }
            }
            return m.numberOfRanges == 1 ? ns.substring(with: m.range) : nil
        }
    }

    static func unescape(_ s: String) -> String {
        s.replacingOccurrences(of: "&amp;", with: "&").replacingOccurrences(of: "&#38;", with: "&")
            .replacingOccurrences(of: "&#39;", with: "'").replacingOccurrences(of: "&quot;", with: "\"")
    }

    /// Element ids and names in the markup (ids made by scripts are not seen).
    static func ids(_ html: String) -> Set<String> {
        Set(all(#"[\s"'](?:id|name)\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s>"']+))"#, in: html).map(unescape))
    }

    /// Every link a reader can tap: a and area hrefs.
    static func links(_ html: String) -> [String] {
        all(#"<(?:a|area)\b[^>]*?\shref\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s>"']+))"#, in: html).map(unescape)
    }

    /// Every address-looking value a page could load: attribute values and string literals with a file extension.
    static func broadRefs(_ html: String) -> [String] {
        let ext = "webp|jpe?g|png|gif|svg|avif|mp4|webm|m4v|mp3|wav|ogg|json|js|mjs|css|woff2?|ttf|otf|txt|csv|glb|gltf|bin|pdf|vtt|ico|wasm"
        var out = all(#"\s(?:src|href|poster|data|data-[a-z0-9-]+|xlink:href)\s*=\s*(?:"([^"]+)"|'([^']+)')"#, in: html)
        out += all(#"["'`(]((?:\.{0,2}/)?[A-Za-z0-9_./%\- ]+\.(?:"# + ext + #"))(?:[?#][^"'`)]*)?["'`)]"#, in: html)
        for set in all(#"\ssrcset\s*=\s*(?:"([^"]+)"|'([^']+)')"#, in: html) {
            for c in set.split(separator: ",") { if let f = c.split(whereSeparator: { $0.isWhitespace }).first { out.append(String(f)) } }
        }
        return out.map(unescape)
    }

    static func resolve(_ s: String, _ base: URL) -> URL? {
        let t = s.trimmingCharacters(in: .whitespacesAndNewlines)
        if t.isEmpty { return nil }
        return URL(string: t, relativeTo: base)?.absoluteURL
            ?? URL(string: t.replacingOccurrences(of: " ", with: "%20"), relativeTo: base)?.absoluteURL
    }
}

final class LiveSiteTests: XCTestCase {
    static let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

    func say(_ tag: String, _ line: String) { print("LIVE \(tag) \(line)") }

    func list<S: Sequence>(_ tag: String, _ title: String, _ items: S, max: Int = 40) where S.Element == String {
        let a = Array(items)
        say(tag, "\(title): \(a.count)")
        for x in a.prefix(max) { say(tag, "  - \(x)") }
        if a.count > max { say(tag, "  ... and \(a.count - max) more") }
    }

    func bare(_ u: URL) -> URL {
        var c = URLComponents(url: u, resolvingAgainstBaseURL: true)
        c?.fragment = nil
        c?.query = nil
        return c?.url ?? u
    }

    func path(_ u: URL) -> String { SiteURL.relativePath(u) }

    func testLiveSite() async throws {
        guard ProcessInfo.processInfo.environment["AM_LIVE"] == "1" else { throw XCTSkip("AM_LIVE is not set") }
        let net = LiveNet()
        let site = URL(string: "https://artificial-minds.org/")!
        let started = Date()

        // MARK: 1. The index, live and bundled.
        let starterData = try Data(contentsOf: Self.root.appendingPathComponent("Starter/app.json"))
        let starter = try IndexDecoder.decode(starterData)
        say("INDEX", "starter app.json: generated \(starter.generated ?? "-"), \(starter.pieces.count) pieces, \(starter.pictures.count) pictures, warnings \(starter.warnings)")
        let liveIndexGot = await net.get(site.appendingPathComponent("app.json"))
        say("INDEX", "live app.json: status \(liveIndexGot.status) type \(liveIndexGot.type ?? "-") bytes \(liveIndexGot.body.count) \(liveIndexGot.error ?? "")")
        var live: ContentIndex?
        if liveIndexGot.ok {
            do {
                live = try IndexDecoder.decode(liveIndexGot.body)
                say("INDEX", "live app.json decodes: \(live!.pieces.count) pieces, \(live!.pictures.count) pictures, warnings \(live!.warnings)")
            } catch { say("INDEX", "live app.json REFUSED by IndexDecoder: \(error)") }
        }
        let index = live ?? starter
        say("INDEX", "checking against: \(live == nil ? "the bundled Starter/app.json (what every install uses while the site has none)" : "the live app.json")")
        let router = LinkRouter(index: index)
        let shown = index.pieces.filter { $0.status.isShown }

        // MARK: 2. Bundles: Pages/ and Starter/files.
        func manifest(_ rel: String) -> [String: Any] {
            guard let d = try? Data(contentsOf: Self.root.appendingPathComponent(rel)),
                  let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any] else { return [:] }
            return o
        }
        let pagesDir = Self.root.appendingPathComponent("Pages")
        var bundled: [String: (url: URL, file: URL, hash: String)] = [:]
        for (addr, v) in (manifest("Pages/manifest.json")["pages"] as? [String: [String: String]] ?? [:]) {
            guard let u = URL(string: addr), let n = v["name"], let h = v["hash"] else { continue }
            bundled[SiteURL.key(u)] = (u, pagesDir.appendingPathComponent(n), h)
        }
        var integrity: [String] = []
        for (_, b) in bundled {
            guard let d = try? Data(contentsOf: b.file) else { integrity.append("missing file for \(path(b.url))"); continue }
            if SHA256Hex.hash(d) != b.hash { integrity.append("hash in manifest is not the file's: \(path(b.url))") }
        }
        say("BUNDLE", "Pages/: \(bundled.count) files")
        list("BUNDLE", "Pages/ manifest entries whose file is missing or differs from its listed hash", integrity.sorted())
        let starterFilesDir = Self.root.appendingPathComponent("Starter/files")
        var starterFiles: [String: (url: URL, file: URL)] = [:]
        for (addr, n) in (manifest("Starter/files/manifest.json")["files"] as? [String: String] ?? [:]) {
            if let u = URL(string: addr) { starterFiles[SiteURL.key(u)] = (u, starterFilesDir.appendingPathComponent(n)) }
        }
        say("BUNDLE", "Starter/files: \(starterFiles.count) files")
        func bundledHTML(_ u: URL) -> String? {
            guard let b = bundled[SiteURL.key(u)], let d = try? Data(contentsOf: b.file) else { return nil }
            return String(decoding: d, as: UTF8.self)
        }

        // MARK: 3. Every page the index names: status, hash, bytes; against the bundle.
        var pageURLs: [URL] = []
        for p in index.pieces {
            pageURLs.append(p.url)
            if let c = p.companion { pageURLs.append(c.url) }
            pageURLs += p.was
        }
        if let g = index.gallery { pageURLs.append(g.url); if let d = g.data { pageURLs.append(d) } }
        for m in index.moved { pageURLs += [m.old, m.new] }
        for r in router.readerPages { pageURLs.append(site.appendingPathComponent(r)) }
        pageURLs.append(site)
        var seenKeys = Set<String>()
        pageURLs = pageURLs.filter { seenKeys.insert(SiteURL.key($0)).inserted }
        let pageGot = await withTaskGroup(of: (String, LiveGot).self) { g in
            for u in pageURLs { g.addTask { (SiteURL.key(u), await net.get(u)) } }
            var out: [String: LiveGot] = [:]
            for await (k, r) in g { out[k] = r }
            return out
        }
        func liveHTML(_ u: URL) -> String? { pageGot[SiteURL.key(u)].flatMap { $0.ok ? $0.text : nil } }
        var pageNotes: [String] = []
        var pages: [URL: Data] = [:]
        for p in index.pieces {
            guard let g = pageGot[SiteURL.key(p.url)] else { continue }
            if !g.ok { pageNotes.append("\(p.id) [\(p.status)] \(path(p.url)): status \(g.status) \(g.error ?? "")"); continue }
            pages[p.url] = g.body
            let h = SHA256Hex.hash(g.body)
            let b = bundled[SiteURL.key(p.url)]
            let line = "\(p.id) \(path(p.url)): index hash \(p.hash?.prefix(8) ?? "none") bytes \(p.bytes.map(String.init) ?? "none"); live \(h.prefix(8)) \(g.body.count); bundled \(b?.hash.prefix(8) ?? "NOT BUNDLED"); type \(g.type ?? "-")"
            say("PAGE", line)
            if p.status.isShown, let ph = p.hash, b == nil || b!.hash != ph {
                pageNotes.append("\(p.id): index hash \(ph.prefix(8)) is not the bundled copy's (\(b?.hash.prefix(8) ?? "none")): every open serves an older copy and refetches")
            }
            if let c = p.companion, let cg = pageGot[SiteURL.key(c.url)] {
                say("PAGE", "\(p.id) companion \(path(c.url)): status \(cg.status) index hash \(c.hash?.prefix(8) ?? "none") live \(SHA256Hex.hash(cg.body).prefix(8)) bytes \(c.bytes.map(String.init) ?? "-")/\(cg.body.count) bundled \(bundled[SiteURL.key(c.url)]?.hash.prefix(8) ?? "NOT BUNDLED")")
            }
        }
        if let g = index.gallery, let d = g.data, let dg = pageGot[SiteURL.key(d)] {
            say("PAGE", "gallery data.js: status \(dg.status) index hash \(g.hash?.prefix(8) ?? "none") live \(SHA256Hex.hash(dg.body).prefix(8)) bytes \(g.bytes.map(String.init) ?? "-")/\(dg.body.count)")
        }
        for m in index.moved {
            say("PAGE", "moved \(path(m.old)) -> \(path(m.new)): old status \(pageGot[SiteURL.key(m.old)]?.status ?? 0), new status \(pageGot[SiteURL.key(m.new)]?.status ?? 0)")
        }
        list("SITE-DATA", "pages the index names that do not load", pageNotes)
        let audit = IndexAudit.check(index, pages: pages)
        list("SITE-DATA", "IndexAudit findings (index vs live pages)", audit.map(\.description))
        if live != nil {
            list("APP", "IndexAudit, bundled Starter/app.json vs live pages", IndexAudit.check(starter, pages: pages).map(\.description))
        }

        // Live page vs bundled page: what an install shows (the bundle) against what the site shows now.
        var stale: [String] = []
        for p in shown {
            for u in [p.url] + (p.companion.map { [$0.url] } ?? []) {
                guard let g = pageGot[SiteURL.key(u)], g.ok else { continue }
                guard let b = bundled[SiteURL.key(u)] else { stale.append("\(p.id) \(path(u)): live page not bundled"); continue }
                if SHA256Hex.hash(g.body) != b.hash {
                    let old = (try? Data(contentsOf: b.file))?.count ?? 0
                    stale.append("\(p.id) \(path(u)): bundled copy differs from live (\(old) vs \(g.body.count) bytes)")
                }
            }
        }
        list("BUNDLE", "shown pages whose bundled copy is not today's live page", stale)

        // MARK: 4. Every file every page loads (PageAssets, as the store learns them), on the live and bundled pages.
        var pageList: [(id: String, url: URL)] = []
        for p in shown {
            pageList.append((id: p.id, url: p.url))
            if let c = p.companion { pageList.append((id: p.id + " companion", url: c.url)) }
        }
        for r in router.readerPages.sorted() { pageList.append((id: r, url: site.appendingPathComponent(r))) }
        var assetsOf: [String: [URL]] = [:]   // page key -> files (live)
        var cssURLs = Set<URL>()
        for (_, u) in pageList {
            guard let h = liveHTML(u) else { continue }
            let a = PageAssets.fromHTML(h, page: u)
            assetsOf[SiteURL.key(u)] = a
            for x in a where x.pathExtension.lowercased() == "css" { cssURLs.insert(x) }
        }
        for css in cssURLs {
            let g = await net.get(css)
            if g.ok { assetsOf[SiteURL.key(css)] = PageAssets.fromCSS(g.text, sheet: css) }
        }
        var allAssets = Set<URL>()
        for (_, v) in assetsOf { allAssets.formUnion(v) }
        let assetHeads = await withTaskGroup(of: (URL, LiveGot).self) { g in
            for u in allAssets { g.addTask { (u, u.pathExtension.lowercased() == "css" ? await net.get(u) : await net.head(u)) } }
            var out: [URL: LiveGot] = [:]
            for await (u, r) in g { out[u] = r }
            return out
        }
        say("ASSETS", "PageAssets on \(pageList.count) live pages and \(cssURLs.count) style sheets: \(allAssets.count) files")
        var broken: [String] = []
        for (pk, files) in assetsOf.sorted(by: { $0.key < $1.key }) {
            for f in files where !(assetHeads[f]?.ok ?? false) {
                broken.append("\(path(URL(string: pk)!)) loads \(path(f)): status \(assetHeads[f]?.status ?? 0)")
            }
        }
        list("SITE-DATA", "files a live page loads that the site does not serve", broken)

        // The bundled pages: every file they load (PageAssets and a broader reading) must be in Pages/, or a first
        // open with no connection, or any open of a page the app serves from the bundle, shows a hole.
        var bundleHoles: [String] = []
        var broadHoles: [String] = []
        var bundledCSS: [(URL, String)] = []
        for (_, b) in bundled where b.url.pathExtension.lowercased() == "css" {
            if let d = try? Data(contentsOf: b.file) { bundledCSS.append((b.url, String(decoding: d, as: UTF8.self))) }
        }
        var broadCandidates: [(page: URL, file: URL)] = []
        for (_, u) in pageList {
            guard let h = bundledHTML(u) else { continue }
            for f in PageAssets.fromHTML(h, page: u) where bundled[SiteURL.key(f)] == nil {
                bundleHoles.append("\(path(u)) loads \(path(f)) (PageAssets finds it), not in Pages/")
            }
            let found = Set(PageAssets.fromHTML(h, page: u).map { SiteURL.key($0) })
            for r in LiveHTML.broadRefs(h) {
                guard let f = LiveHTML.resolve(r, u), SiteURL.isOwn(f), f.scheme == "https" else { continue }
                let fb = bare(f)
                let ext = fb.pathExtension.lowercased()
                if ext == "html" || ext.isEmpty { continue }
                let k = SiteURL.key(fb)
                if found.contains(k) || bundled[k] != nil { continue }
                broadCandidates.append((u, fb))
            }
        }
        for (sheet, css) in bundledCSS {
            for f in PageAssets.fromCSS(css, sheet: sheet) where bundled[SiteURL.key(f)] == nil {
                bundleHoles.append("\(path(sheet)) loads \(path(f)), not in Pages/")
            }
        }
        var seenBroad = Set<String>()
        broadCandidates = broadCandidates.filter { seenBroad.insert(SiteURL.key($0.page) + " " + SiteURL.key($0.file)).inserted }
        let broadGot = await withTaskGroup(of: (URL, LiveGot).self) { g in
            for u in Set(broadCandidates.map { $0.file }) { g.addTask { (u, await net.head(u)) } }
            var out: [URL: LiveGot] = [:]
            for await (u, r) in g { out[u] = r }
            return out
        }
        for c in broadCandidates where broadGot[c.file]?.ok == true {
            broadHoles.append("\(path(c.page)) names \(path(c.file)) (live 200, \(broadGot[c.file]?.length ?? 0) bytes): PageAssets misses it and Pages/ lacks it")
        }
        list("BUNDLE", "files a bundled page or style sheet loads that Pages/ lacks", bundleHoles.sorted())
        list("APP", "files named in a bundled page (script strings, other attributes) that exist on the site but neither PageAssets nor Pages/ has", broadHoles.sorted(), max: 60)

        // MARK: 5. Every link in every page, through LinkRouter.
        struct LinkCase { var page: String; var href: String; var route: Route; var target: URL }
        var cases: [LinkCase] = []
        var linkPages: [(piece: Piece?, url: URL, html: String, source: String)] = []
        for (_, u) in pageList {
            let piece = shown.first { SiteURL.key($0.url) == SiteURL.key(u) }
            // The gallery's pages are never shown in a web view (the gallery is the app's own tab).
            if piece?.kind == .gallery || index.pieces.contains(where: { $0.companion.map { SiteURL.key($0.url) } == SiteURL.key(u) }) { continue }
            if let h = liveHTML(u) { linkPages.append((piece: piece, url: u, html: h, source: "live")) }
            if let h = bundledHTML(u), h != liveHTML(u) { linkPages.append((piece: piece, url: u, html: h, source: "bundled")) }
        }
        var schemeMismatch: [String] = []
        for lp in linkPages {
            for href in LiveHTML.links(lp.html) {
                guard let u = LiveHTML.resolve(href, lp.url) else { continue }
                let r = router.route(u, current: lp.piece)
                // The app loads pages under amsite://; a relative link resolves there. Same route either way?
                if let schemeBase = SiteURL.toScheme(lp.url), let su = LiveHTML.resolve(href, schemeBase), SiteURL.isOwn(u) {
                    let r2 = router.route(su, current: lp.piece)
                    if "\(r2)" != "\(r)" { schemeMismatch.append("\(path(lp.url)) \(href): https \(r) vs amsite \(r2)") }
                }
                cases.append(LinkCase(page: "\(path(lp.url)) (\(lp.source))", href: href, route: r, target: u))
            }
        }
        say("LINKS", "\(cases.count) links on \(linkPages.count) page copies")
        var byRoute: [String: Int] = [:]
        for c in cases {
            let name: String
            switch c.route {
            case .home: name = "home"
            case .latest: name = "latest"
            case .gallery: name = "gallery"
            case .experiments: name = "experiments"
            case .search: name = "search"
            case .reader: name = "reader"
            case .experiment: name = "experiment"
            case .picture: name = "picture"
            case .sitePage: name = "sitePage"
            case .samePage: name = "samePage"
            case .withdrawn: name = "withdrawn"
            case .outside(let u): name = SiteURL.isOwn(u) ? "outside(own site)" : "outside"
            case .ignore: name = "ignore"
            }
            byRoute[name, default: 0] += 1
        }
        say("LINKS", "routes: \(byRoute.sorted { $0.key < $1.key }.map { "\($0.key) \($0.value)" }.joined(separator: ", "))")
        list("APP", "links whose https and amsite forms route differently", Array(Set(schemeMismatch)).sorted())

        // Own-site targets: do they load?
        var ownTargets = Set<URL>()
        for c in cases where SiteURL.isOwn(c.target) { ownTargets.insert(bare(SiteURL.canonical(c.target))) }
        let targetGot = await withTaskGroup(of: (URL, LiveGot).self) { g in
            for u in ownTargets {
                let ext = u.pathExtension.lowercased()
                g.addTask { (u, (ext == "html" || ext.isEmpty) ? await net.get(u) : await net.head(u)) }
            }
            var out: [URL: LiveGot] = [:]
            for await (u, r) in g { out[u] = r }
            return out
        }
        var dead: [String] = [], toSafari: [String] = [], lostFragments: [String] = [], missingAnchors: [String] = []
        func idsAt(_ u: URL, preferBundled: Bool) -> Set<String>? {
            let key = SiteURL.key(u)
            if preferBundled, let h = bundledHTML(u) { return LiveHTML.ids(h) }
            if let g = pageGot[key], g.ok { return LiveHTML.ids(g.text) }
            if let g = targetGot[bare(SiteURL.canonical(u))], g.ok { return LiveHTML.ids(g.text) }
            return nil
        }
        func checkFragment(_ f: String, at u: URL, _ c: LinkCase) {
            let frag = f.removingPercentEncoding ?? f
            if frag.isEmpty || frag.contains(":~:") || frag == "top" { return }
            guard let ids = idsAt(u, preferBundled: c.page.hasSuffix("(bundled)")) else { return }
            if !ids.contains(frag) { missingAnchors.append("\(c.page): \(c.href) -> no id \"\(frag)\" on \(path(u))") }
        }
        for c in cases {
            if SiteURL.isOwn(c.target) {
                let t = bare(SiteURL.canonical(c.target))
                if let g = targetGot[t], !g.ok { dead.append("\(c.page): \(c.href) -> \(g.status) [\(c.route)]") }
            }
            switch c.route {
            case .outside(let u) where SiteURL.isOwn(u):
                toSafari.append("\(c.page): \(c.href)")
            case .reader(let id, let f?):
                if let p = index.pieces.first(where: { $0.id == id }) { checkFragment(f, at: p.url, c) }
            case .samePage(let f):
                if let base = linkPages.first(where: { c.page.hasPrefix(path($0.url) + " ") })?.url { checkFragment(f, at: base, c) }
            case .sitePage(let u):
                if let f = u.fragment { checkFragment(f, at: bare(u), c) }
            case .experiment(let id):
                if let f = c.target.fragment, !f.isEmpty { lostFragments.append("\(c.page): \(c.href) -> experiment \(id), the place #\(f) is dropped") }
            case .gallery:
                if let f = c.target.fragment, !f.isEmpty { lostFragments.append("\(c.page): \(c.href) -> the gallery tab; #\(f) names no picture the app knows") }
            case .home:
                if let f = c.target.fragment, !f.isEmpty, path(c.target) != "404.html" { lostFragments.append("\(c.page): \(c.href) -> Home; #\(f) dropped") }
            default: break
            }
        }
        list("SITE-DATA", "links to own-site addresses that do not load (live status)", Array(Set(dead)).sorted())
        list("APP", "links to the site's own addresses that the app sends to Safari", Array(Set(toSafari)).sorted(), max: 60)
        list("APP", "links whose place on the page is lost by the route", Array(Set(lostFragments)).sorted())
        list("SITE-DATA", "links to a place (#id) that the target page does not have", Array(Set(missingAnchors)).sorted(), max: 60)

        // MARK: 6. Chapters, experiments, search anchors.
        var chapterHoles: [String] = []
        for p in shown {
            for ch in p.chapters + p.appendix {
                for (src, html) in [("live", liveHTML(p.url)), ("bundled", bundledHTML(p.url))] {
                    guard let html else { continue }
                    if !LiveHTML.ids(html).contains(ch.id) { chapterHoles.append("\(p.id) (\(src)): Contents entry \"\(ch.title)\" #\(ch.id) not on the page") }
                }
            }
            for e in p.experiments where !shown.contains(where: { $0.id == e }) { chapterHoles.append("\(p.id): experiments names \"\(e)\", no shown piece") }
        }
        list("SITE-DATA", "Contents and experiment entries that point nowhere", chapterHoles)

        let starterSearchData = try Data(contentsOf: Self.root.appendingPathComponent("Starter/search-index.json"))
        let liveSearchGot = await net.get(site.appendingPathComponent("search-index.json"))
        say("SEARCH", "live search-index.json: status \(liveSearchGot.status) bytes \(liveSearchGot.body.count) sha \(SHA256Hex.hash(liveSearchGot.body).prefix(8)); bundled sha \(SHA256Hex.hash(starterSearchData).prefix(8)) bytes \(starterSearchData.count); same: \(liveSearchGot.body == starterSearchData)")
        let starterSearch = try SearchIndex.decode(starterSearchData)
        var liveSearch: SearchIndex?
        do { liveSearch = try SearchIndex.decode(liveSearchGot.body) } catch { say("SEARCH", "live search index REFUSED: \(error)") }
        if let ls = liveSearch {
            let a = Set(starterSearch.pages.map(\.id)), b = Set(ls.pages.map(\.id))
            say("SEARCH", "pages: bundled \(a.count), live \(b.count); only live \(b.subtracting(a).sorted()); only bundled \(a.subtracting(b).sorted())")
            for p in ls.pages {
                if let o = starterSearch.pages.first(where: { $0.id == p.id }), o.sentences.count != p.sentences.count || o.headings.count != p.headings.count {
                    say("SEARCH", "  \(p.id): sentences \(o.sentences.count) -> \(p.sentences.count), headings \(o.headings.count) -> \(p.headings.count)")
                }
            }
        }
        var searchHoles: [String] = []
        var searchRoutes: [String] = []
        for (label, si) in [("bundled", starterSearch)] + (liveSearch.map { [("live", $0)] } ?? []) {
            for p in si.pages {
                let r = router.route(p.url)
                switch r {
                case .outside, .ignore: searchRoutes.append("\(label) \(p.id) \(p.path): a result opens as \(r)")
                default: break
                }
                let html = label == "bundled" ? (bundledHTML(p.url) ?? liveHTML(p.url)) : liveHTML(p.url)
                var htmlText = html
                if htmlText == nil {
                    let g = await net.get(p.url)
                    htmlText = g.ok ? g.text : nil
                    if !g.ok { searchHoles.append("\(label) \(p.id): page \(p.path) status \(g.status)") }
                }
                guard let h = htmlText else { continue }
                let ids = LiveHTML.ids(h)
                var wanted: [String] = p.anchors.filter { !$0.isEmpty && !$0.contains(":~:") }
                wanted += p.headings.map(\.anchor).filter { !$0.isEmpty && !$0.contains(":~:") }
                for s in p.sentences {
                    switch s.landing {
                    case .literal(let x)?: if let id = x.components(separatedBy: ":~:").first, !id.isEmpty { wanted.append(id) }
                    case .range(let id, _, _, _)?: if !id.isEmpty { wanted.append(id) }
                    default: break
                    }
                }
                let missing = Set(wanted.map { $0.removingPercentEncoding ?? $0 }).filter { !ids.contains($0) }
                if p.kind == "pictures" {
                    let unknown = missing.filter { router.picture(fragment: $0) == nil }
                    if !unknown.isEmpty { searchHoles.append("\(label) \(p.id): \(unknown.count) anchors neither on the page nor a picture: \(unknown.sorted().prefix(6))") }
                } else if !missing.isEmpty {
                    searchHoles.append("\(label) \(p.id): \(missing.count) of \(Set(wanted).count) anchors not on the \(label == "bundled" ? "bundled" : "live") page: \(missing.sorted().prefix(6))")
                }
            }
        }
        list("APP", "search pages that open outside the app", searchRoutes)
        list("SITE-DATA", "search landings whose id is not on the page", searchHoles)

        // MARK: 7. Gallery: live data.js against the index's pictures; every picture file.
        var galleryNotes: [String] = []
        if let d = index.gallery?.data, let g = pageGot[SiteURL.key(d)], g.ok {
            let t = g.text
            if let a = t.range(of: "window.GALLERY = "), let e = t.range(of: "];", range: a.upperBound..<t.endIndex),
               let arr = try? JSONSerialization.jsonObject(with: Data(t[a.upperBound..<e.upperBound].dropLast().utf8)) as? [[String: Any]] {
                let liveIDs = arr.compactMap { $0["id"] as? String }
                let appIDs = index.pictures.map(\.id)
                say("GALLERY", "data.js \(liveIDs.count) pictures, index \(appIDs.count); same order: \(liveIDs == appIDs)")
                galleryNotes += Set(liveIDs).subtracting(appIDs).sorted().map { "on the site, not in the app's index: \($0)" }
                galleryNotes += Set(appIDs).subtracting(liveIDs).sorted().map { "in the app's index, gone from the site: \($0)" }
                for o in arr {
                    guard let id = o["id"] as? String, let pic = index.pictures.first(where: { $0.id == id }) else { continue }
                    var diffs: [String] = []
                    if (o["title"] as? String) != pic.title { diffs.append("title") }
                    if (o["artist"] as? String) != pic.maker { diffs.append("maker") }
                    if (o["note"] as? String) != pic.note { diffs.append("note") }
                    let ow = (o["w"] as? Int) ?? -1, oh = (o["h"] as? Int) ?? -1
                    if ow != pic.width || oh != pic.height { diffs.append("size \(ow)x\(oh) vs \(pic.width)x\(pic.height)") }
                    if let src = o["src"] as? String, let u = LiveHTML.resolve(src, d), SiteURL.key(u) != SiteURL.key(pic.file) { diffs.append("file \(src)") }
                    if (o["lc"] as? String) != pic.colour { diffs.append("colour") }
                    let widths = (o["widths"] as? [String: String] ?? [:]).compactMap { k, v in Int(k).flatMap { w in LiveHTML.resolve(v, d).map { (w, SiteURL.key($0)) } } }
                    if Dictionary(widths, uniquingKeysWith: { a, _ in a }) != pic.sizes.mapValues({ SiteURL.key($0) }) { diffs.append("sizes") }
                    if !diffs.isEmpty { galleryNotes.append("\(id): differs in \(diffs.joined(separator: ", "))") }
                }
                if t.contains("GALLERY_RETIRED = [];") == false { galleryNotes.append("GALLERY_RETIRED is not empty on the site") }
            } else { galleryNotes.append("data.js could not be read as window.GALLERY = [JSON]") }
        }
        list("BUNDLE", "gallery: live data.js vs the app's pictures", galleryNotes)
        var picURLs = Set<URL>()
        for p in index.pictures { picURLs.insert(p.file); for (_, u) in p.sizes { picURLs.insert(u) } }
        let picGot = await withTaskGroup(of: (URL, LiveGot).self) { g in
            for u in picURLs { g.addTask { (u, await net.head(u)) } }
            var out: [URL: LiveGot] = [:]
            for await (u, r) in g { out[u] = r }
            return out
        }
        var picHoles: [String] = []
        var galleryFull = 0, gallerySmall = 0
        for p in index.pictures {
            for u in [p.file] + p.sizes.keys.sorted().map({ p.sizes[$0]! }) {
                let g = picGot[u]
                if g?.ok != true { picHoles.append("\(p.id): \(path(u)) status \(g?.status ?? 0)") }
                else if let t = g?.type, !t.hasPrefix("image/") { picHoles.append("\(p.id): \(path(u)) served as \(t)") }
            }
            galleryFull += picGot[p.file]?.length ?? 0
            gallerySmall += picGot[p.smallFile]?.length ?? 0
            if p.sizes.isEmpty { picHoles.append("\(p.id): no smaller copies listed; grid and widget load the full file") }
        }
        list("SITE-DATA", "gallery files that do not load", picHoles)
        say("GALLERY", "full files \(galleryFull) bytes, small copies \(gallerySmall) bytes (HEAD content-length)")

        // MARK: 8. Today's picture: 730 days, many time zones, three times of day; the widget's timeline.
        let zones = ["UTC", "Pacific/Kiritimati", "Pacific/Pago_Pago", "Pacific/Chatham", "Asia/Kolkata", "Asia/Kathmandu",
                     "America/Los_Angeles", "America/New_York", "America/St_Johns", "America/Santiago", "America/Asuncion",
                     "America/Havana", "Asia/Beirut", "Asia/Tehran", "Australia/Lord_Howe", "Europe/London", "Africa/Cairo"]
        var todayNotes: [String] = []
        var todayIDs = Set<String>()
        let now0 = Date()
        for z in zones {
            guard let tz = TimeZone(identifier: z) else { todayNotes.append("\(z): no such zone here"); continue }
            var cal = Calendar(identifier: .gregorian)
            cal.timeZone = tz
            let start = cal.startOfDay(for: now0)
            var prevDay: Int?
            var badTimeline = 0, nilDays = 0, repeats = 0
            var prevID: String?
            for d in 0..<730 {
                guard let dayStart = cal.date(byAdding: .day, value: d, to: start).map({ cal.startOfDay(for: $0) }) else { continue }
                for offset in [1.0, 43_200.0, 86_398.0] {
                    let now = dayStart.addingTimeInterval(offset)
                    let day = TodaysPicture.localDay(now, calendar: cal)
                    guard TodaysPicture.dayNumber(day) == TodaysPicture.dayNumber(TodaysPicture.localDay(dayStart, calendar: cal)) else { continue }
                    guard let pic = TodaysPicture.today(index: index, now: now, calendar: cal) else { nilDays += 1; continue }
                    todayIDs.insert(pic.id)
                    if offset == 1.0 {
                        let n = TodaysPicture.dayNumber(day)
                        if let p = prevDay, n != p + 1 { todayNotes.append("\(z): day after \(p) is \(n)") }
                        prevDay = n
                        if pic.id == prevID { repeats += 1 }
                        prevID = pic.id
                    }
                    if offset == 43_200.0 { continue }
                    let tl = TodaysPicture.timeline(index: index, from: now, count: 7, calendar: cal)
                    var ok = tl.count == 7 && tl.first?.pictureID == pic.id
                    for i in 1..<tl.count {
                        if !(tl[i].date > tl[i - 1].date) || TodaysPicture.dayNumber(tl[i].day) != TodaysPicture.dayNumber(tl[i - 1].day) + 1 { ok = false }
                        if d < 60, TodaysPicture.today(index: index, now: tl[i].date, calendar: cal)?.id != tl[i].pictureID { ok = false }
                    }
                    if !ok {
                        badTimeline += 1
                        if badTimeline <= 3 { todayNotes.append("\(z): widget timeline wrong from \(now) (\(day)): \(tl.map { "\($0.day) \($0.date)" }.joined(separator: "; "))") }
                    }
                }
            }
            say("TODAY", "\(z): no picture on \(nilDays) checks, bad timelines \(badTimeline), same picture two days running \(repeats)")
        }
        say("TODAY", "\(todayIDs.count) different pictures over 730 days; index has \(index.pictures.count)")
        for id in todayIDs.sorted() {
            guard let p = index.pictures.first(where: { $0.id == id }) else { continue }
            if picGot[p.file]?.ok != true || picGot[p.smallFile]?.ok != true { todayNotes.append("today's picture \(id): file or small copy does not load") }
            if starterFiles[SiteURL.key(p.smallFile)] == nil { todayNotes.append("today's picture \(id): small copy not in Starter/files (first launch offline shows the tint)") }
        }
        list("TODAY", "today's picture findings", todayNotes)

        // MARK: 9. The offline plan and Settings' sizes.
        var ledger = Ledger()
        for (k, v) in assetsOf { ledger.assets[k] = v }
        let plan0 = OfflinePolicy.plan(index: index, ledger: ledger, stored: [])
        ledger.keep = [.essaysAndExperiments, .galleryPictures]
        let plan1 = OfflinePolicy.plan(index: index, ledger: ledger, stored: [])
        let wantURLs = Set((plan0.retain + plan1.retain).map(\.url))
        let wantGot = await withTaskGroup(of: (URL, LiveGot).self) { g in
            for u in wantURLs { g.addTask { (u, await net.head(u)) } }
            var out: [URL: LiveGot] = [:]
            for await (u, r) in g { out[u] = r }
            return out
        }
        func sizeOf(_ w: Want) -> Int {
            let ext = w.url.pathExtension.lowercased()
            if ext == "html" || ext == "css" || ext == "js" || ext == "json" || ext.isEmpty {
                if let g = pageGot[SiteURL.key(w.url)], g.ok { return g.body.count }
            }
            return wantGot[w.url]?.length ?? 0
        }
        for (name, plan) in [("nothing kept", plan0), ("both sets kept", plan1)] {
            var by: [Want.Reason: (Int, Int)] = [:]
            for w in plan.retain { let s = sizeOf(w); by[w.reason, default: (0, 0)].0 += 1; by[w.reason, default: (0, 0)].1 += s }
            say("OFFLINE", "\(name): retain \(plan.retain.count), prefetch \(plan.prefetch.count); " + by.sorted { $0.key.rawValue < $1.key.rawValue }.map { "\($0.key.rawValue) \($0.value.0) files \($0.value.1) bytes" }.joined(separator: ", "))
            let notInBundle = plan.prefetch.filter { w in
                let b = bundled[SiteURL.key(w.url)]
                return b == nil || (w.hash != nil && b!.hash != w.hash)
            }
            say("OFFLINE", "\(name): prefetch not carried in Pages/ (fetched from the network): \(notInBundle.count), \(notInBundle.map(sizeOf).reduce(0, +)) bytes")
        }
        let wantHoles = wantURLs.filter { wantGot[$0]?.ok != true }.map { "\(path($0)): status \(wantGot[$0]?.status ?? 0)" }
        list("SITE-DATA", "files the keep plan wants that the site does not serve", wantHoles.sorted())
        var newestLine: [String] = []
        for p in OfflinePolicy.newest(index) { newestLine.append(p.id + " " + (p.date?.description ?? "-") + " " + String(p.bytes ?? 0)) }
        say("OFFLINE", "newest three: \(newestLine)")
        let galleryKeys = Set(index.pictures.flatMap { [SiteURL.key($0.file)] + $0.sizes.values.map { SiteURL.key($0) } })
        let keptEssays = plan1.retain.filter { ($0.reason == .kept || $0.reason == .newest) && !galleryKeys.contains(SiteURL.key($0.url)) }
        let essaysLive = Set(keptEssays.map { SiteURL.key($0.url) }).count
        let essaysBytes = Dictionary(keptEssays.map { (SiteURL.key($0.url), sizeOf($0)) }, uniquingKeysWith: { a, _ in a }).values.reduce(0, +)
        let measured = OfflinePolicy.measuredSizes((try? Data(contentsOf: Self.root.appendingPathComponent("Starter/keep-sizes.json"))) ?? Data())
        say("OFFLINE", "Settings shows essays \(OfflinePolicy.size(of: .essaysAndExperiments, index: index, measured: measured) ?? -1) bytes, gallery \(OfflinePolicy.size(of: .galleryPictures, index: index, measured: measured) ?? -1); the index alone says essays \(OfflinePolicy.size(of: .essaysAndExperiments, index: index) ?? -1)")
        say("OFFLINE", "live measure: essays and experiments with their files \(essaysBytes) bytes in \(essaysLive) files; gallery full files \(galleryFull) bytes")

        // MARK: 10. Starter files and Home: the first launch with no connection.
        let starterGot = await withTaskGroup(of: (String, LiveGot).self) { g in
            for (k, f) in starterFiles { g.addTask { (k, await net.get(f.url)) } }
            var out: [String: LiveGot] = [:]
            for await (k, r) in g { out[k] = r }
            return out
        }
        var starterNotes: [String] = []
        for (k, f) in starterFiles.sorted(by: { $0.key < $1.key }) {
            guard let d = try? Data(contentsOf: f.file) else { starterNotes.append("\(path(f.url)): file missing in Starter/files"); continue }
            guard let g = starterGot[k] else { continue }
            if !g.ok { starterNotes.append("\(path(f.url)): live status \(g.status)") }
            else if SHA256Hex.hash(g.body) != SHA256Hex.hash(d) { starterNotes.append("\(path(f.url)): bundled \(d.count) bytes differs from live \(g.body.count)") }
        }
        list("BUNDLE", "Starter/files that differ from the live site", starterNotes)
        // Pages/ against live, every file.
        let bundledGot = await withTaskGroup(of: (String, LiveGot).self) { g in
            for (k, b) in bundled { g.addTask { (k, await net.get(b.url)) } }
            var out: [String: LiveGot] = [:]
            for await (k, r) in g { out[k] = r }
            return out
        }
        var bundleDiff: [String] = []
        for (k, b) in bundled.sorted(by: { $0.key < $1.key }) {
            guard let g = bundledGot[k] else { continue }
            if !g.ok { bundleDiff.append("\(path(b.url)): live status \(g.status)") }
            else if SHA256Hex.hash(g.body) != b.hash { bundleDiff.append("\(path(b.url)): live differs from bundled") }
        }
        list("BUNDLE", "Pages/ files that differ from or are gone from the live site", bundleDiff, max: 60)

        // Home: live home page order and the bundled home art.
        if let homeHTML = pageGot[SiteURL.key(site)].flatMap({ $0.ok ? $0.text : nil }) {
            var order: [String] = []
            var outsideHome: [String] = []
            for href in LiveHTML.links(homeHTML) {
                guard let u = LiveHTML.resolve(href, site) else { continue }
                switch router.route(u) {
                case .reader(let id, _), .experiment(let id): if !order.contains(id) { order.append(id) }
                case .gallery: if !order.contains("gallery") { order.append("gallery") }
                case .outside(let x) where SiteURL.isOwn(x): outsideHome.append(path(x))
                default: break
                }
            }
            say("HOME", "live home links pieces in this order: \(order)")
            say("HOME", "index order (shown, not parts): \(shown.filter { PartOf.resolve($0, in: index) == nil }.map(\.id))")
            list("HOME", "own-site links on the live home page that the app would send to Safari", Array(Set(outsideHome)).sorted())
        }
        let art = (try? Data(contentsOf: Self.root.appendingPathComponent("Starter/home-art.json"))).flatMap { try? HomeArt.decode($0) } ?? HomeArt()
        var artNotes: [String] = []
        for c in art.cards {
            if router.piece(forKey: SiteURL.key(c.address)) == nil { artNotes.append("card \(c.number) \(path(c.address)): no piece in the index") }
            for pic in c.pics {
                let g = await net.head(pic.url)
                if !g.ok { artNotes.append("card \(c.number) picture \(path(pic.url)): live status \(g.status)") }
                if starterFiles[SiteURL.key(pic.url)] == nil && bundled[SiteURL.key(pic.url)] == nil { artNotes.append("card \(c.number) picture \(path(pic.url)): not bundled (blank offline on first launch)") }
            }
        }
        for p in shown where PartOf.resolve(p, in: index) == nil && art.card(for: p.url) == nil {
            artNotes.append("piece \(p.id) has no Home card art")
        }
        for p in shown {
            if let c = p.card?.url, starterFiles[SiteURL.key(c)] == nil && bundled[SiteURL.key(c)] == nil { artNotes.append("piece \(p.id) card picture \(path(c)) not bundled") }
            if let c = p.card?.url { let g = await net.head(c); if !g.ok { artNotes.append("piece \(p.id) card picture \(path(c)): live status \(g.status)") } }
            if let c = p.image?.url { let g = await net.head(c); if !g.ok { artNotes.append("piece \(p.id) share picture \(path(c)): live status \(g.status)") } }
        }
        list("BUNDLE", "Home art and card pictures", artNotes)
        // Covers: every picture the reader's cover names.
        if let covers = try? String(contentsOf: Self.root.appendingPathComponent("Starter/covers.json"), encoding: .utf8) {
            let srcs = Set(LiveHTML.all(#""src"\s*:\s*"([^"]+)""#, in: covers))
            var coverNotes: [String] = []
            for s in srcs.sorted() {
                guard let u = URL(string: s) else { continue }
                let g = await net.head(u)
                if !g.ok { coverNotes.append("\(path(u)): live status \(g.status)") }
                if bundled[SiteURL.key(u)] == nil && starterFiles[SiteURL.key(u)] == nil { coverNotes.append("\(path(u)): not bundled") }
            }
            say("COVERS", "\(srcs.count) cover pictures")
            list("BUNDLE", "cover pictures", coverNotes)
        }

        // MARK: 11. Universal links file and the site map.
        let aasa = await net.get(site.appendingPathComponent(".well-known/apple-app-site-association"))
        say("AASA", "status \(aasa.status) type \(aasa.type ?? "-") bytes \(aasa.body.count)")
        if aasa.ok, let o = try? JSONSerialization.jsonObject(with: aasa.body) as? [String: Any] {
            let details = ((o["applinks"] as? [String: Any])?["details"] as? [[String: Any]]) ?? []
            let ids = details.flatMap { ($0["appIDs"] as? [String]) ?? (($0["appID"] as? String).map { [$0] } ?? []) }
            say("AASA", "appIDs \(ids); app is R4UBQGZ5K9.org.artificial-minds.app: \(ids.contains("R4UBQGZ5K9.org.artificial-minds.app"))")
            let comps = details.flatMap { ($0["components"] as? [[String: Any]]) ?? [] }
            func matches(_ pattern: String, _ p: String) -> Bool {
                if pattern == "*" { return true }
                if pattern.hasSuffix("*") { return p.hasPrefix(String(pattern.dropLast())) }
                return p == pattern
            }
            func opensApp(_ u: URL) -> Bool {
                let p = "/" + path(u)
                for c in comps {
                    guard let pat = c["/"] as? String, matches(pat, p) else { continue }
                    return (c["exclude"] as? Bool) != true
                }
                return false
            }
            var notCovered: [String] = []
            for p in shown where !opensApp(p.url) { notCovered.append("\(p.id) \(path(p.url))") }
            for r in router.readerPages.sorted() where !opensApp(site.appendingPathComponent(r)) { notCovered.append("reader page \(r)") }
            if let g = index.gallery, !opensApp(g.url) { notCovered.append("gallery \(path(g.url))") }
            list("SITE-DATA", "addresses the app opens that the universal-links file does not send to the app", notCovered)
            var coveredOutside: [String] = []
            for c in cases {
                if case .outside(let u) = c.route, SiteURL.isOwn(u), opensApp(u) { coveredOutside.append(path(u)) }
            }
            list("APP", "addresses the links file sends to the app that the app then sends to Safari (possible loop)", Array(Set(coveredOutside)).sorted())
        } else if aasa.ok { say("AASA", "not JSON") }
        let sitemap = await net.get(site.appendingPathComponent("sitemap.xml"))
        say("SITEMAP", "sitemap.xml status \(sitemap.status)")
        if sitemap.ok {
            var smNotes: [String] = []
            for loc in LiveHTML.all(#"<loc>\s*([^<\s]+)\s*</loc>"#, in: sitemap.text) {
                guard let u = URL(string: loc) else { continue }
                let r = router.route(u)
                switch r {
                case .outside, .ignore: smNotes.append("\(loc): \(r)")
                default: break
                }
                if case .reader(let id, _) = r, let p = index.pieces.first(where: { $0.id == id }), !p.status.isShown { smNotes.append("\(loc): piece \(id) is \(p.status)") }
            }
            list("APP", "site-map pages the app does not open itself", smNotes)
        }

        let (n, b) = await net.stats()
        say("DONE", "\(n) requests, \(b) bytes, \(Int(Date().timeIntervalSince(started))) s")
    }
}
