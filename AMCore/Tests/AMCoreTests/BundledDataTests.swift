import XCTest
import Foundation
@testable import AMCore

/// The data bundled with the app (Pages/ and Starter/) against what its own pages and index ask for, with no network:
/// what a first launch with no connection shows. From the live-site hunt (tests/hunt-live-site, 14 December 2026).
final class BundledDataTests: XCTestCase {
    static let root = StarterTests.starter.deletingLastPathComponent()

    private func manifest(_ path: String, _ key: String) throws -> [String: Any] {
        let d = try Data(contentsOf: Self.root.appendingPathComponent(path))
        let o = try XCTUnwrap(JSONSerialization.jsonObject(with: d) as? [String: Any])
        return try XCTUnwrap(o[key] as? [String: Any], "\(path) has no \(key)")
    }

    /// Every own-site address the app carries, as SiteURL keys: Pages/ and Starter/files.
    private func bundledKeys() throws -> Set<String> {
        var keys = Set<String>()
        for a in try manifest("Pages/manifest.json", "pages").keys { if let u = URL(string: a) { keys.insert(SiteURL.key(u)) } }
        for a in try manifest("Starter/files/manifest.json", "files").keys { if let u = URL(string: a) { keys.insert(SiteURL.key(u)) } }
        return keys
    }

    /// live-site-1: every picture a bundled page draws with an SVG `<image href>` or `xlink:href` is in Pages/ (c09's
    /// room and header drawing, essay 9's 27 figures, 6a's chair, 6b's layer-3 zoom); before the WebKit crawl of
    /// tools/bundle-pages.py these 32 were missing, so they were blank offline. The script-loaded files the hunt named
    /// (About's globe, 8's hero motion) are checked by name.
    func testBundledPagesCarryEverySVGImage() throws {
        let dir = Self.root.appendingPathComponent("Pages")
        let pages = try manifest("Pages/manifest.json", "pages")
        let keys = try bundledKeys()
        let image = try NSRegularExpression(pattern: #"<image\b[^>]*?\s(?:xlink:)?href\s*=\s*["']([^"'#]+)["']"#,
                                            options: [.caseInsensitive, .dotMatchesLineSeparators])
        var missing: [String] = [], seen = 0
        for (addr, v) in pages where addr.hasSuffix(".html") {
            guard let name = (v as? [String: String])?["name"], let base = URL(string: addr) else { continue }
            let html = String(decoding: try Data(contentsOf: dir.appendingPathComponent(name)), as: UTF8.self)
            let ns = html as NSString
            for m in image.matches(in: html, range: NSRange(location: 0, length: ns.length)) {
                let ref = ns.substring(with: m.range(at: 1)).trimmingCharacters(in: .whitespaces)
                guard !ref.hasPrefix("data:"),
                      let u = URL(string: ref, relativeTo: base)?.absoluteURL
                        ?? URL(string: ref.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? "", relativeTo: base)?.absoluteURL,
                      SiteURL.isOwn(u) else { continue }
                seen += 1
                if !keys.contains(SiteURL.key(u)) { missing.append("\(base.lastPathComponent) -> \(SiteURL.relativePath(u))") }
            }
        }
        XCTAssertGreaterThan(seen, 30, "the bundled pages draw SVG pictures (c09, essay 9, 6a, 6b)")
        XCTAssertEqual(missing.count, 0, "pictures bundled pages draw in SVG but Pages/ lacks (blank offline):\n"
                       + Array(Set(missing)).sorted().joined(separator: "\n"))
        let all = Array(keys)
        for part in ["about/globe-", "01-hero-truck-weights", "00-hero-weights", "folding-art/fig-step-4", "room-top-row"] {
            XCTAssertTrue(all.contains { $0.contains(part) }, "Pages/ carries the script-loaded \(part)…")
        }
    }

    /// live-site-3: the bundled index's picture sizes are the shapes of the files the app shows (Starter/files' small
    /// copies). On 9 December's records 9 pictures were drawn at the wrong shape (cropped in the grid, banded in the
    /// viewer); tools/gallery-from-site.py rebuilds them from the website's stillpoint/data.js.
    func testStarterPictureSizesMatchTheFiles() throws {
        let starter = StarterTests.starter
        let index = try IndexDecoder.decode(Data(contentsOf: starter.appendingPathComponent("app.json")))
        let files = try manifest("Starter/files/manifest.json", "files")
        var wrong: [String] = [], checked = 0
        for p in index.pictures {
            guard let name = files[p.smallFile.absoluteString] as? String,
                  let d = try? Data(contentsOf: starter.appendingPathComponent("files/" + name)),
                  let (w, h) = Self.jpegSize(d) else { continue }
            checked += 1
            let file = Double(w) / Double(h)
            if abs(file - p.aspect) / file > 0.01 { wrong.append("\(p.id): index \(p.width)x\(p.height), file \(w)x\(h)") }
        }
        XCTAssertEqual(checked, index.pictures.count, "every picture's small copy is bundled and readable")
        XCTAssertEqual(wrong.count, 0, "pictures drawn at the wrong shape:\n" + wrong.joined(separator: "\n"))
    }

    /// live-site-3: what-the-small-bell-kept listed a -1200w copy the site does not have (404); every size the index
    /// names follows the site's own naming, and the name colours of gallery-marks.json are the index's colours.
    func testStarterPictureRecordsAgreeWithTheirMarks() throws {
        let starter = StarterTests.starter
        let index = try IndexDecoder.decode(Data(contentsOf: starter.appendingPathComponent("app.json")))
        let marks = try manifest("Starter/gallery-marks.json", "marks")
        let bell = try XCTUnwrap(index.pictures.first { $0.id == "what-the-small-bell-kept" })
        XCTAssertNil(bell.sizes[1200], "the site has no 1200w copy of what-the-small-bell-kept")
        for p in index.pictures {
            for (w, u) in p.sizes { XCTAssertTrue(u.lastPathComponent.hasSuffix("-\(w)w.jpg"), "\(p.id) \(w): \(u.lastPathComponent)") }
            let m = try XCTUnwrap(marks[p.id] as? [String: String], "\(p.id) has a name colour")
            XCTAssertEqual(m["mark"], p.colour, "\(p.id): the name's colour is the picture's colour (data.js lc)")
            XCTAssertTrue(m["lbl"] == "d" || m["lbl"] == "l", p.id)
        }
        XCTAssertEqual(marks["empty-all-three"] as? [String: String], ["mark": "#a7acaf", "lbl": "d"])
        XCTAssertEqual(marks["the-bay-was-once-a-tree"] as? [String: String], ["mark": "#adafa7", "lbl": "d"])
    }

    /// live-site-5: every shown piece's card picture (Latest's rows, Spotlight) is carried, so a first launch with no
    /// connection draws it. Piece 4's img/home/11-writing-ink-hands-700.webp was in neither Starter/files nor Pages/.
    func testEveryCardPictureIsBundled() throws {
        let index = try IndexDecoder.decode(Data(contentsOf: StarterTests.starter.appendingPathComponent("app.json")))
        let keys = try bundledKeys()
        var missing: [String] = []
        for p in index.pieces where p.status.isShown {
            guard let u = p.listPicture?.url, SiteURL.isOwn(u) else { continue }
            if !keys.contains(SiteURL.key(u)) { missing.append("\(p.id): \(SiteURL.relativePath(u))") }
        }
        XCTAssertEqual(missing, [], "card pictures a first launch offline cannot draw")
    }

    /// The app asks for an essay's drawing by the piece's id, and the site has named them by the article's number since
    /// 22 December 2026 (its p3 is Law, the app's p3 the toddler). Both bundles hold each under the app's address, with
    /// the same bytes, and the site's own p2, p6, p11 and p12 are the drawings of pieces 2a, 5, 9 and 10.
    func testEveryEssayHasItsOwnDrawing() throws {
        let index = try IndexDecoder.decode(Data(contentsOf: StarterTests.starter.appendingPathComponent("app.json")))
        let pages = try manifest("Pages/manifest.json", "pages"), files = try manifest("Starter/files/manifest.json", "files")
        func page(_ name: String) throws -> Data {
            let e = try XCTUnwrap(pages["https://artificial-minds.org/img/menu/p\(name).webp"] as? [String: String], name)
            return try Data(contentsOf: Self.root.appendingPathComponent("Pages/" + XCTUnwrap(e["name"])))
        }
        var seen = Set<Data>()
        for id in index.pieces.filter({ $0.kind == .essay }).map(\.id) {
            let file = try XCTUnwrap(files["https://artificial-minds.org/img/menu/p\(id).webp"] as? String, id)
            let drawing = try page(id)
            XCTAssertEqual(drawing, try Data(contentsOf: StarterTests.starter.appendingPathComponent("files/" + file)), id)
            XCTAssertTrue(seen.insert(drawing).inserted, "\(id) has another piece's drawing")
        }
        XCTAssertEqual(seen.count, 11)
        for (number, id) in [("2", "2a"), ("6", "5"), ("11", "9"), ("12", "10")] { XCTAssertEqual(try page(number), try page(id), id) }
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
