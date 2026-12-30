import XCTest
import Foundation
@testable import AMCore

/// The PageAssets half of the live-site hunt (tests/hunt-live-site, HuntLiveSiteProofTests): live-site-1 (SVG
/// pictures are files the page loads) and live-site-2 (a url( in a script or an @supports test is not). The two
/// data proofs of that hunt (bundled pages carrying every SVG picture, Starter picture sizes) belong with the
/// bundled data, not here.
final class HuntLiveSiteAssetsTests: XCTestCase {
    let page = URL(string: "https://artificial-minds.org/can-artificial-minds-feel/c09-stitched-movie.html")!
    static let repo = StarterTests.starter.deletingLastPathComponent()

    /// live-site-1: an SVG <image href> is a picture the page loads (c09's room, essay 9's 27 figures, 6a's chair).
    func testPageAssetsFindsSVGImageHref() {
        let html = #"<svg viewBox="0 0 10 10"><image href="room-base.jpg" x="0" y="0"/><image xlink:href="room-top-row.jpg"/></svg>"#
        let found = PageAssets.fromHTML(html, page: page).map { $0.lastPathComponent }
        XCTAssertTrue(found.contains("room-base.jpg"), "PageAssets misses <image href>: \(found)")
        XCTAssertTrue(found.contains("room-top-row.jpg"), "PageAssets misses <image xlink:href>: \(found)")
    }

    /// live-site-1: <feImage href> and a <use> of a symbol in another file load that file; a <use> of a symbol on
    /// the same page loads nothing.
    func testPageAssetsFindsFeImageAndExternalUse() {
        let html = """
        <svg><filter><feImage href="img/chair.webp" result="c"/></filter>
        <use href="sprites.svg#star"/><use xlink:href='/icons/set.svg#a'/><use href="#chair-img" x="3"/><use xlink:href="#b"/></svg>
        """
        let found = Set(PageAssets.fromHTML(html, page: page).map { SiteURL.relativePath($0) })
        XCTAssertEqual(found, ["can-artificial-minds-feel/img/chair.webp", "can-artificial-minds-feel/sprites.svg", "icons/set.svg"])
    }

    /// live-site-2: url( inside a CSS feature query or a script function is not a file the page loads.
    func testPageAssetsIgnoresNonLoads() {
        let html = """
        <style>@supports not ((mask: url(a.png)) or (-webkit-mask: url(a.png))) { .note::after { display: none } }</style>
        <script>function url(attr, suffix) { return fig.getAttribute(attr) || src }</script>
        """
        let found = PageAssets.fromHTML(html, page: page).map { SiteURL.relativePath($0) }
        XCTAssertEqual(found, [], "PageAssets takes non-loads as files (each 404s on the site): \(found)")
    }

    /// live-site-2: CSS still counts where the page has CSS: <style> blocks (an @supports block's own rules
    /// included), style="" attributes (also with &quot; quotes), and style sheets the Fetcher reads.
    func testCSSUrlsStillFoundWhereThePageHasCSS() {
        let html = """
        <STYLE media="screen">.a{background:url(bg.webp)}
        @supports (mask: url(m.png)) { .b { mask: url("mask.webp") } }</STYLE>
        <div style="background-image:url(&quot;inline.webp&quot;)"></div>
        <p>Text that says url(not-a-file.png) loads nothing.</p>
        <script>el.style.background = "url(" + x + ")"; const s = `url(js.png)`;</script>
        """
        let found = Set(PageAssets.fromHTML(html, page: page).map { SiteURL.relativePath($0) })
        XCTAssertEqual(found, Set(["bg.webp", "mask.webp", "inline.webp"].map { "can-artificial-minds-feel/" + $0 }))
        let sheet = URL(string: "https://artificial-minds.org/design/x.css")!
        let css = "@supports (mask: url(a.png)) and (display: grid) { .m { mask-image: url(real-mask.webp) } } .f{src:url(f.woff2)}"
        XCTAssertEqual(PageAssets.fromCSS(css, sheet: sheet).map { SiteURL.relativePath($0) }, ["design/real-mask.webp", "design/f.woff2"])
    }

    /// Files the bundled pages load that Pages/ does not carry yet: the SVG pictures of live-site-1, which the page
    /// bundler (tools/bundle-pages.py, not in this repo) has to add. Once it does, they drop out of `missing` and
    /// this list only allows them.
    static let liveOnly: Set<String> = Set([
        "A-Salon-of-Witnesses/img/99e946c2f758cada.webp",
        "A-Salon-of-Witnesses/img/da4ec9912bb67ea3.webp",
    ]).union(["arm-red", "arm", "cam", "dog-big", "dog-small", "dog", "earth-red", "earth", "eye", "fold-red", "ink-photo",
             "ink-red", "noise-red", "noise", "run-0", "run-1", "run-2", "run-3", "scan", "scene-noisy", "scene", "scroll",
             "step-0", "step-1", "step-2", "step-3", "step-4"].map { "folding-a-protein-folding-a-shirt/folding-art/fig-\($0).webp" })

    /// Files Pages/ carries that no page names in its HTML or CSS: the site's icons, its web app
    /// manifest (a <link rel="manifest">, which WebKit asks for with the page), and files a script loads by
    /// building the address (About's globe, 8's hero weights; live-site-1). PageAssets reads no script (live-site-2:
    /// a url( in a script is not a load), so each of these is named here with the reason.
    static func loadedOtherwise(_ path: String) -> Bool {
        ["favicon-brain.ico", "icon-brain-192.png", "manifest.json"].contains(path) || path.hasPrefix("about/globe-")
            || path.hasPrefix("img/menu/p")   // the app's own cards; the site's menu builds their addresses in its script
            || path.contains("hero-truck-weights") || path.hasSuffix("00-hero-weights.webp")
            || scriptBuilt.contains(path)
    }

    /// Hero layers whose addresses the page's own script builds at run time, so no HTML or CSS names them:
    /// - The AI-Future Canon's hero (the foot and the lamp): `fileFor(name)` puts the layer's name into the address of
    ///   the hero size WebKit picked from the <picture>'s srcset (768, 1024, 1536 or 1774), so all four sizes of each
    ///   layer can load.
    /// - Same Camera, New Lens's hero greeting: `url(attr, suffix)` turns the hero's src "lora-art/hero.webp" into
    ///   hero-cap, hero-cap-patch, hero-spec and hero-spec-patch.
    static let scriptBuilt: Set<String> = Set(
        ["cuff", "foot", "lamp", "patch"].flatMap { layer in
            ["768", "1024", "1536", "1774"].map { "AI-future-canon/hero/ai-future-canon-reader-\(layer)-\($0).webp" }
        } + ["cap", "cap-patch", "spec", "spec-patch"].map { "lora-fine-tuning/lora-art/hero-\($0).webp" })

    /// Another size of a picture set one of whose sizes a page names: tools/bundle-pages.py bundles every size of such
    /// a set (which size WebKit picks depends on the screen), e.g. img/home/24-toddler-boy-and-robot-1400.webp beside
    /// the -700 a page's srcset names. `found` is every file the pages and style sheets name.
    static func otherSizeOfAFoundSet(_ path: String, found: Set<String>) -> Bool {
        guard let stem = sizeStem(path) else { return false }
        return found.contains { $0 != path && sizeStem($0) == stem }
    }

    /// "folder/name" of "folder/name-700.webp" (the bundler's own pattern: 2 to 4 digits, an optional w).
    static func sizeStem(_ path: String) -> String? {
        guard let r = path.range(of: #"-[0-9]{2,4}w?\.(webp|jpg|jpeg|png|avif)$"#, options: .regularExpression) else { return nil }
        return String(path[..<r.lowerBound])
    }

    /// Every bundled page (Pages/ and the Starter essay): each file PageAssets finds is one the bundle carries or
    /// a listed live-only file, so the reading invents nothing that 404s (live-site-2: A-Salon-of-Witnesses/a.png,
    /// lora-fine-tuning/attr, suffix). And every file Pages/ carries is still found by some page or style sheet, so
    /// reading url() only from CSS lost no real file.
    func testBundledPagesYieldOnlyRealFiles() throws {
        let pagesDir = Self.repo.appendingPathComponent("Pages"), starterDir = StarterTests.starter.appendingPathComponent("files")
        let pm = try JSONSerialization.jsonObject(with: Data(contentsOf: pagesDir.appendingPathComponent("manifest.json"))) as! [String: Any]
        let sm = try JSONSerialization.jsonObject(with: Data(contentsOf: starterDir.appendingPathComponent("manifest.json"))) as! [String: Any]
        var files: [(URL, URL)] = []   // (address, file on disk)
        for (addr, v) in pm["pages"] as! [String: [String: String]] { files.append((URL(string: addr)!, pagesDir.appendingPathComponent(v["name"]!))) }
        for (addr, name) in sm["files"] as! [String: String] { files.append((URL(string: addr)!, starterDir.appendingPathComponent(name))) }
        let bundled = Set(files.map { SiteURL.key($0.0) })

        var found = Set<String>(), missing = Set<String>(), pages = 0
        for (addr, file) in files {
            let mime = MIME.type(for: addr)
            guard mime == "text/html" || mime == "text/css" else { continue }
            let text = String(decoding: try Data(contentsOf: file), as: UTF8.self)
            let urls = mime == "text/html" ? PageAssets.fromHTML(text, page: addr) : PageAssets.fromCSS(text, sheet: addr)
            if mime == "text/html" { pages += 1 }
            for u in urls {
                found.insert(SiteURL.key(u))
                if !bundled.contains(SiteURL.key(u)), !Self.liveOnly.contains(SiteURL.relativePath(u)) {
                    missing.insert("\(addr.lastPathComponent) -> \(SiteURL.relativePath(u))")
                }
            }
        }
        let foundPaths: Set<String> = Set(found.compactMap { URL(string: $0) }.map { SiteURL.relativePath($0) })
        let nowBundled = Self.liveOnly.subtracting(foundPaths).count
        print("DEEP bundled pages: \(pages) pages, \(found.count) files found; \(nowBundled) listed live-only files not found")
        XCTAssertGreaterThan(pages, 10)
        XCTAssertEqual(missing.sorted(), [], "files PageAssets finds that the bundle lacks and that are not listed live-only (a 404 or a new gap)")

        // Three experiments put the names of their pictures together in a script: "c08-" and "01-adult" and ".webp", some with "-small" or "-1500" before
        // the point. Such a picture counts when a page of its folder begins an address with those letters and has the name in the middle, in quotes.
        // The three strips of The Stitched Movie stand whole in a data-src, which its script reads.
        var scripts = ""
        for (addr, file) in files where MIME.type(for: addr) == "text/html" && SiteURL.relativePath(addr).hasPrefix("can-artificial-minds-feel/c") {
            scripts += String(decoding: try Data(contentsOf: file), as: UTF8.self)
        }
        func quoted(_ s: String, _ after: String = "") -> Bool { ["'", "\""].contains { scripts.contains($0 + s + $0 + after) || (!after.isEmpty && scripts.contains(s + $0 + after)) } }
        func putTogether(_ path: String) -> Bool {
            guard let r = path.range(of: #"^can-artificial-minds-feel/c\d\d-"#, options: .regularExpression), path.hasSuffix(".webp") else { return false }
            if scripts.contains("data-src=\"" + path.dropFirst("can-artificial-minds-feel/".count) + "\"") { return true }
            let first = String(path[r].suffix(4)), name = String(path[r.upperBound...].dropLast(5))
            let middles = [name] + ["-small", "-1500"].filter(name.hasSuffix).map { String(name.dropLast($0.count)) }
            return quoted(first, "+") && middles.contains { quoted($0) }
        }
        var unfound: [String] = []
        for (addr, _) in pm["pages"] as! [String: [String: String]] {
            let u = URL(string: addr)!
            let path = SiteURL.relativePath(u)
            if MIME.type(for: u) == "text/html" || found.contains(SiteURL.key(u)) || Self.loadedOtherwise(path)
                || Self.otherSizeOfAFoundSet(path, found: foundPaths) || putTogether(path) { continue }
            unfound.append(path)
        }
        XCTAssertEqual(unfound.sorted(), [], "files Pages/ carries that no bundled page or style sheet names any more")
    }
}
