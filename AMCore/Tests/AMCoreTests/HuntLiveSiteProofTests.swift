import XCTest
import Foundation
@testable import AMCore

/// Proofs, with no network, of what the live-site hunt found (tests/hunt-live-site). Each test FAILS on e4c40d9 on
/// purpose and names the finding; it passes once the finding is fixed.
final class HuntLiveSiteProofTests: XCTestCase {
    static let root = LiveSiteTests.root
    let page = URL(string: "https://artificial-minds.org/can-artificial-minds-feel/c09-stitched-movie.html")!

    /// live-site-1: an SVG <image href> is a picture the page loads (c09's room, essay 9's 27 figures, 6a's chair).
    func testPageAssetsFindsSVGImageHref() {
        let html = #"<svg viewBox="0 0 10 10"><image href="room-base.jpg" x="0" y="0"/><image xlink:href="room-top-row.jpg"/></svg>"#
        let found = PageAssets.fromHTML(html, page: page).map { $0.lastPathComponent }
        XCTAssertTrue(found.contains("room-base.jpg"), "PageAssets misses <image href>: \(found)")
        XCTAssertTrue(found.contains("room-top-row.jpg"), "PageAssets misses <image xlink:href>: \(found)")
    }

    /// live-site-1: every <image href> in the bundled pages is carried in Pages/.
    func testBundledPagesCarryEverySVGImage() throws {
        let dir = Self.root.appendingPathComponent("Pages")
        let m = try JSONSerialization.jsonObject(with: Data(contentsOf: dir.appendingPathComponent("manifest.json"))) as! [String: Any]
        let pages = m["pages"] as! [String: [String: String]]
        let keys = Set(pages.keys.compactMap { URL(string: $0).map(SiteURL.key) })
        var missing: [String] = []
        for (addr, v) in pages where addr.hasSuffix(".html") {
            let html = String(decoding: try Data(contentsOf: dir.appendingPathComponent(v["name"]!)), as: UTF8.self)
            let base = URL(string: addr)!
            for ref in LiveHTML.all(#"<image\b[^>]*?\s(?:xlink:)?href\s*=\s*["']([^"'#]+)["']"#, in: html) {
                guard let u = LiveHTML.resolve(ref, base), SiteURL.isOwn(u) else { continue }
                if !keys.contains(SiteURL.key(u)) { missing.append("\(base.lastPathComponent) -> \(SiteURL.relativePath(u))") }
            }
        }
        XCTAssertEqual(missing.count, 0, "pictures bundled pages draw in SVG but Pages/ lacks (blank offline):\n" + missing.sorted().joined(separator: "\n"))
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

    /// live-site-3: the bundled index's picture sizes match the files the app shows (Starter/files' small copies).
    func testStarterPictureSizesMatchTheFiles() throws {
        let starter = Self.root.appendingPathComponent("Starter")
        let index = try IndexDecoder.decode(Data(contentsOf: starter.appendingPathComponent("app.json")))
        let m = try JSONSerialization.jsonObject(with: Data(contentsOf: starter.appendingPathComponent("files/manifest.json"))) as! [String: Any]
        let files = m["files"] as! [String: String]
        var wrong: [String] = []
        for p in index.pictures {
            guard let name = files[p.smallFile.absoluteString],
                  let d = try? Data(contentsOf: starter.appendingPathComponent("files/" + name)),
                  let (w, h) = Self.jpegSize(d) else { continue }
            let file = Double(w) / Double(h)
            if abs(file - p.aspect) / file > 0.01 {
                wrong.append("\(p.id): index \(p.width)x\(p.height), file \(w)x\(h)")
            }
        }
        XCTAssertEqual(wrong.count, 0, "pictures drawn at the wrong shape (cropped in the grid, banded in the viewer):\n" + wrong.joined(separator: "\n"))
    }

    static func jpegSize(_ d: Data) -> (Int, Int)? {
        let b = [UInt8](d)
        guard b.count > 4, b[0] == 0xFF, b[1] == 0xD8 else { return nil }
        var i = 2
        while i + 9 < b.count {
            guard b[i] == 0xFF else { i += 1; continue }
            let marker = b[i + 1]
            if marker == 0xC0 || marker == 0xC1 || marker == 0xC2 {
                return (Int(b[i + 7]) << 8 | Int(b[i + 8]), Int(b[i + 5]) << 8 | Int(b[i + 6]))
            }
            let len = Int(b[i + 2]) << 8 | Int(b[i + 3])
            i += 2 + len
        }
        return nil
    }
}
