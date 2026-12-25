import Foundation
import XCTest
@testable import AMCore
import struct AMCore.Picture

// MARK: - A generator of valid app.json documents, with the index the app should read from each

/// An address as the index may write it, and the https address the app should read from it.
struct DeepAddr {
    var json: String
    var want: URL

    static let root = "https://artificial-minds.org/"

    static func path(_ r: inout DeepRNG) -> String {
        let alphabet = Array("abcdefghijklmnopqrstuvwxyzABCXYZ0123456789-_")
        var segs: [String] = []
        for _ in 0..<r.int(1...3) {
            var s = String((0..<r.int(1...10)).map { _ in alphabet[r.int(0...(alphabet.count - 1))] })
            if r.chance(0.1) { s += r.pick(["%20", "%C3%A9", "%2B", "~x", ".v2"]) }
            segs.append(s)
        }
        return segs.joined(separator: "/") + r.pick([".html", ".html", ".webp", ".jpg", ".js", ""])
    }

    static func make(_ r: inout DeepRNG, path: String? = nil, suffix: String = "") -> DeepAddr {
        let p = (path ?? self.path(&r)) + suffix
        let forms = [root + p, "https://www.artificial-minds.org/" + p, "http://Artificial-Minds.ORG/" + p, "/" + p, p,
                     "amsite://artificial-minds.org/" + p, "https://artificial-minds.org:443/" + p, "HTTPS://WWW.ARTIFICIAL-MINDS.ORG/" + p]
        return DeepAddr(json: r.pick(forms), want: URL(string: root + p)!)
    }
}

/// One generated piece: its fields as the index writes them, and the Piece the app should read.
struct DeepGenPiece {
    var fields: [(String, DeepJ)] = []
    var want: Piece
    /// The optional keys present, each with what removing it changes in the piece the app reads.
    var optional: [String: (inout Piece) -> Void] = [:]

    var json: DeepJ { .obj(fields) }
}

enum DeepGen {
    static func text(_ r: inout DeepRNG, nonEmpty: Bool = false) -> String {
        let s = r.string(deepTextParts, 0...8)
        return nonEmpty && s.isEmpty ? "T" : s
    }

    /// A date as the website writes it, and what it means.
    static func date(_ r: inout DeepRNG, dayOnly: Bool = false) -> (String, PieceDate) {
        let y = r.int(1000...2999), m = r.int(1...12), d = r.int(1...28)
        let ys = String(y), ms = m < 10 ? "0\(m)" : "\(m)", ds = d < 10 ? "0\(d)" : "\(d)"
        switch dayOnly ? 2 : r.int(0...3) {
        case 0: return (ys, PieceDate(year: y, month: 1, day: 1, precision: .year))
        case 1: return ("\(ys)-\(ms)", PieceDate(year: y, month: m, day: 1, precision: .month))
        case 2: return ("\(ys)-\(ms)-\(ds)", PieceDate(year: y, month: m, day: d, precision: .day))
        default: return ("\(ys)-\(ms)-\(ds)T07:34:26Z", PieceDate(year: y, month: m, day: d, precision: .day))
        }
    }

    /// A whole number written as a number or as digits in a string.
    static func whole(_ r: inout DeepRNG, _ range: ClosedRange<Int>) -> (DeepJ, Int) {
        let n = r.int(range)
        return (r.chance(0.7) ? .int(n) : .str(String(n)), n)
    }

    static func hash(_ r: inout DeepRNG) -> (DeepJ, String) {
        let h = r.hex(64, upper: r.chance(0.3))
        return (.str(h), h.lowercased())
    }

    static func image(_ r: inout DeepRNG) -> (DeepJ, ImageRef) {
        let a = DeepAddr.make(&r)
        var f: [(String, DeepJ)] = [("url", .str(a.json))]
        var want = ImageRef(url: a.want)
        if r.chance(0.7) { let (j, n) = whole(&r, 1...5000); f.append(("width", j)); want.width = n }
        if r.chance(0.7) { let (j, n) = whole(&r, 1...5000); f.append(("height", j)); want.height = n }
        if r.chance(0.6) { let t = text(&r); f.append(("alt", .str(t))); want.alt = t }
        if r.chance(0.4) { let t = text(&r); f.append(("line", .str(t))); want.line = t }
        return (.obj(f), want)
    }

    static func chapters(_ r: inout DeepRNG) -> (DeepJ, [Chapter]) {
        var list: [DeepJ] = [], want: [Chapter] = []
        for i in 0..<r.int(0...5) {
            let id = "ch\(i)" + (r.chance(0.2) ? text(&r) : ""), title = text(&r)
            var f: [(String, DeepJ)] = [("title", .str(title)), ("id", .str(id))]
            var num: String?
            if r.chance(0.5) { num = r.pick(["1", "II", "\(i)", "A.1", ""]); f.insert(("num", .str(num!)), at: 0) }
            list.append(.obj(f.shuffled(using: &r)))
            want.append(Chapter(num: num, title: title, id: id))
        }
        return (.arr(list), want)
    }

    static func fileRef(_ r: inout DeepRNG) -> (DeepJ, FileRef) {
        let a = DeepAddr.make(&r)
        if r.chance(0.3) { return (.str(a.json), FileRef(url: a.want, hash: nil, bytes: nil)) }
        var f: [(String, DeepJ)] = [("url", .str(a.json))]
        var want = FileRef(url: a.want, hash: nil, bytes: nil)
        if r.chance(0.6) { let (j, h) = hash(&r); f.append(("hash", j)); want.hash = h }
        if r.chance(0.6) { let (j, n) = whole(&r, 0...50_000_000); f.append(("bytes", j)); want.bytes = n }
        return (.obj(f), want)
    }

    /// A text field that may be an integer ("project": 2 or "2").
    static func idText(_ r: inout DeepRNG, _ s: String) -> DeepJ {
        if let n = Int(s), !s.hasPrefix("0") || s == "0", !s.hasPrefix("+"), !s.hasPrefix("-"), r.chance(0.5) { return .int(n) }
        return .str(s)
    }

    static func piece(_ r: inout DeepRNG, id: String, live: Bool) -> DeepGenPiece {
        let a = DeepAddr.make(&r)
        let kind = r.pick(["essay", "essay", "experiment", "gallery", "podcast", "Essay", " essay"])
        let title = text(&r, nonEmpty: true)
        var g = DeepGenPiece(want: Piece(id: id, kind: PieceKind(kind), url: a.want, title: title))
        g.fields = [("id", idText(&r, id)), ("kind", .str(kind)), ("url", .str(a.json)), ("title", .str(title))]
        func opt(_ key: String, _ value: DeepJ, _ undo: @escaping (inout Piece) -> Void) {
            g.fields.append((key, value)); g.optional[key] = undo
        }
        if r.chance(0.8) { let (s, d) = date(&r); g.want.date = d; opt("date", .str(s)) { $0.date = nil } }
        if r.chance(0.5) { let (s, d) = date(&r); g.want.modified = d; opt("modified", .str(s)) { $0.modified = nil } }
        if r.chance(0.6) { let t = text(&r); g.want.description = t; opt("description", .str(t)) { $0.description = nil } }
        if r.chance(0.5) { let t = text(&r); g.want.subtitle = t; opt("subtitle", .str(t)) { $0.subtitle = nil } }
        if r.chance(0.6) { let (j, v) = image(&r); g.want.card = v; opt("card", j) { $0.card = nil } }
        if r.chance(0.6) { let (j, v) = image(&r); g.want.image = v; opt("image", j) { $0.image = nil } }
        if r.chance(0.7) { let p = r.pick(["1", "2", "3", "10", "x", "0"]); g.want.project = p; opt("project", idText(&r, p)) { $0.project = nil } }
        if r.chance(0.4) { let p = r.pick(["1", "2", "2a", "p0", "zz"]); g.want.partOf = p; opt("partOf", idText(&r, p)) { $0.partOf = nil } }
        if r.chance(0.3) { let t = text(&r); g.want.label = t; opt("label", .str(t)) { $0.label = nil } }
        let status: String? = live ? r.pick([nil, "live"] as [String?]) : r.pick([nil, "live", "held", "withdrawn", "draft", "LIVE", ""] as [String?])
        if let s = status { g.want.status = PieceStatus(s); opt("status", .str(s)) { $0.status = .live } }
        if r.chance(0.4) { let t = r.pick(["en", "en-GB", "de", ""]); g.want.lang = t; opt("lang", .str(t)) { $0.lang = nil } }
        if r.chance(0.7) { let (j, h) = hash(&r); g.want.hash = h; opt("hash", j) { $0.hash = nil } }
        if r.chance(0.7) { let (j, n) = whole(&r, 0...900_000_000); g.want.bytes = n; opt("bytes", j) { $0.bytes = nil } }
        if r.chance(0.5) { let (j, c) = chapters(&r); g.want.chapters = c; opt("chapters", j) { $0.chapters = [] } }
        if r.chance(0.3) { let (j, c) = chapters(&r); g.want.appendix = c; opt("appendix", j) { $0.appendix = [] } }
        if r.chance(0.3) {
            let e = (0..<r.int(0...5)).map { _ in text(&r) }
            g.want.experiments = e; opt("experiments", .arr(e.map { .str($0) })) { $0.experiments = [] }
        }
        if r.chance(0.4) {
            if r.chance(0.5) {
                let w = DeepAddr.make(&r); g.want.was = [w.want]; opt("was", .str(w.json)) { $0.was = [] }
            } else {
                let ws = (0..<r.int(0...3)).map { _ in DeepAddr.make(&r) }
                g.want.was = ws.map(\.want); opt("was", .arr(ws.map { .str($0.json) })) { $0.was = [] }
            }
        }
        if r.chance(0.3) {
            let c = DeepAddr.make(&r)
            var f: [(String, DeepJ)] = [("url", .str(c.json))]
            var comp = Piece.Companion(url: c.want, title: nil, hash: nil, bytes: nil)
            if r.chance(0.5) { let t = text(&r); f.append(("title", .str(t))); comp.title = t }
            if r.chance(0.5) { let (j, h) = hash(&r); f.append(("hash", j)); comp.hash = h }
            if r.chance(0.5) { let (j, n) = whole(&r, 0...9_000_000); f.append(("bytes", j)); comp.bytes = n }
            g.want.companion = comp; opt("gallery", .obj(f)) { $0.companion = nil }
        }
        if r.chance(0.4) {
            let fs = (0..<r.int(0...4)).map { _ in fileRef(&r) }
            g.want.files = fs.map(\.1); opt("files", .arr(fs.map(\.0))) { $0.files = [] }
        }
        if r.chance(0.3) { let (j, f) = fileRef(&r); g.want.text = f; opt("text", j) { $0.text = nil } }
        if r.chance(0.4) {
            let t = Double(r.int(50...250)) / 100
            g.want.textMax = min(2, max(1, t)); opt("textMax", .num(t)) { $0.textMax = nil }
        }
        // Fields the app does not know are ignored.
        if r.chance(0.3) { g.fields.append(("motion" + String(r.int(0...9)), DeepJSONValueTests.value(&r, depth: 3))) }
        g.fields.shuffle(using: &r)
        return g
    }

    static func picture(_ r: inout DeepRNG, id: String) -> (DeepJ, Picture) {
        let file = DeepAddr.make(&r), title = text(&r)
        var f: [(String, DeepJ)] = [("id", idText(&r, id)), ("title", .str(title)), ("file", .str(file.json))]
        var p = Picture(id: id, title: title, file: file.want, width: 0, height: 0)
        if r.chance(0.6) { let t = text(&r); f.append(("maker", .str(t))); p.maker = t }
        if r.chance(0.6) { let t = text(&r); f.append(("note", .str(t))); p.note = t }
        if r.chance(0.8) { let (j, n) = whole(&r, 1...9000); f.append(("width", j)); p.width = n }
        if r.chance(0.8) { let (j, n) = whole(&r, 1...9000); f.append(("height", j)); p.height = n }
        if r.chance(0.7) {
            var sizes: [(String, DeepJ)] = []
            for w in [300, 600, 1200, 2400] {
                guard r.chance(0.5) else { continue }
                let a = DeepAddr.make(&r); sizes.append((String(w), .str(a.json))); p.sizes[w] = a.want
            }
            f.append(("sizes", .obj(sizes)))
        }
        if r.chance(0.5) { let c = "#" + r.hex(6); f.append((r.pick(["avg", "colour"]), .str(c))); p.colour = c }
        if r.chance(0.6) {
            let a = DeepAddr.make(&r, path: "stillpoint/collection.html", suffix: "#" + id.addingPercentEncoding(withAllowedCharacters: .alphanumerics)!)
            f.append(("url", .str(a.json))); p.url = a.want
        }
        if r.chance(0.3) {
            let w = (0..<r.int(1...3)).map { "old-\(id)-\($0)" }
            f.append(("was", w.count == 1 && r.chance(0.5) ? .str(w[0]) : .arr(w.map { .str($0) }))); p.was = w
        }
        if r.chance(0.4) {
            let x = Double(r.int(0...100)) / 100, y = Double(r.int(0...100)) / 100
            f.append(("focus", .obj([("x", .num(x)), ("y", .num(y))]))); p.focus = .init(x: x, y: y)
        }
        if r.chance(0.4) { let (s, d) = date(&r); f.append(("added", .str(s))); p.added = d }
        if r.chance(0.2) { let (s, d) = date(&r); f.append(("retired", .str(s))); p.retired = d }
        return (.obj(f.shuffled(using: &r)), p)
    }

    /// A whole valid index: its document, the index the app should read, and the generated pieces.
    static func index(_ r: inout DeepRNG) -> (DeepJ, ContentIndex, [DeepGenPiece]) {
        var top: [(String, DeepJ)] = []
        top.append(("schema", r.pick([DeepJ.int(1), .num(1.0), .str("1"), .str("1.3"), .num(1.25), .str("1.0.7")])))
        var generated: String?
        if r.chance(0.7) { generated = date(&r, dayOnly: true).0 + "T07:34:26Z"; top.append(("generated", .str(generated!))) }
        if r.chance(0.6) { top.append(("site", .str(r.pick(["https://artificial-minds.org/", "https://artificial-minds.org", "https://ARTIFICIAL-MINDS.ORG/"])))) }
        let idForms = ["\(0)", "p", "2a", "x-", "\u{E9}", "3"]
        var pieces: [DeepGenPiece] = []
        for i in 0..<r.int(1...8) {
            let id = r.pick(idForms) + String(i)
            pieces.append(piece(&r, id: id == "00" ? "0" : id, live: i == 0))
        }
        top.append(("pieces", .arr(pieces.map(\.json))))
        var pictures: [(DeepJ, Picture)] = []
        for i in 0..<r.int(0...6) { pictures.append(picture(&r, id: r.pick(["pic", "", "\u{1F600}", "a b"]) + String(i))) }
        if !pictures.isEmpty || r.chance(0.5) { top.append(("pictures", .arr(pictures.map(\.0)))) }
        var moved: [Move] = []
        if r.chance(0.5) {
            var list: [DeepJ] = []
            for _ in 0..<r.int(0...4) {
                let a = DeepAddr.make(&r), b = DeepAddr.make(&r)
                list.append(.obj([("old", .str(a.json)), ("new", .str(b.json))])); moved.append(Move(old: a.want, new: b.want))
            }
            top.append(("moved", .arr(list)))
        }
        var retired: [RetiredPicture] = []
        if r.chance(0.5) {
            var list: [DeepJ] = []
            for i in 0..<r.int(0...4) {
                let id = "gone\(i)"
                switch r.int(0...3) {
                case 0: list.append(.str(id)); retired.append(.init(id: id, date: nil))
                case 1: let (s, d) = date(&r); list.append(.obj([("id", .str(id)), ("retired", .str(s))])); retired.append(.init(id: id, date: d))
                case 2: let (s, d) = date(&r); list.append(.obj([("date", .str(s)), ("id", .str(id))])); retired.append(.init(id: id, date: d))
                default: list.append(.obj([("id", .str(id))])); retired.append(.init(id: id, date: nil))
                }
            }
            top.append(("retired", .arr(list)))
        }
        var gallery: GalleryData?
        if r.chance(0.6) {
            let u = DeepAddr.make(&r)
            var f: [(String, DeepJ)] = [("url", .str(u.json))]
            gallery = GalleryData(url: u.want, data: nil, hash: nil, bytes: nil)
            if r.chance(0.6) { let d = DeepAddr.make(&r); f.append(("data", .str(d.json))); gallery!.data = d.want }
            if r.chance(0.6) { let (j, h) = hash(&r); f.append(("hash", j)); gallery!.hash = h }
            if r.chance(0.6) { let (j, n) = whole(&r, 0...9_000_000); f.append(("bytes", j)); gallery!.bytes = n }
            top.append(("gallery", .obj(f.shuffled(using: &r))))
        }
        var rotation: Rotation?
        if !pictures.isEmpty, r.chance(0.5) {
            let (s, d) = date(&r, dayOnly: true)
            let ids = (0..<r.int(1...8)).map { _ in r.pick(pictures).1.id }
            top.append(("rotation", .obj([("start", .str(s)), ("ids", .arr(ids.map { .str($0) }))])))
            rotation = Rotation(start: d, ids: ids)
        }
        var home: HomeCopy?
        if r.chance(0.4) {
            let h = text(&r), intro = (0..<r.int(0...3)).map { _ in text(&r) }
            top.append(("home", .obj([("heading", .str(h)), ("intro", .arr(intro.map { .str($0) }))])))
            home = HomeCopy(heading: h, intro: intro)
        }
        if r.chance(0.3) { top.append(("somethingNew", DeepJSONValueTests.value(&r, depth: 4))) }
        top.shuffle(using: &r)
        let want = ContentIndex(schema: 1, generated: generated, site: URL(string: DeepAddr.root)!, pieces: pieces.map(\.want),
                                moved: moved, gallery: gallery, pictures: pictures.map(\.1), retired: retired,
                                rotation: rotation, home: home, warnings: [])
        return (.obj(top), want, pieces)
    }
}

/// Compares a read index with the one wanted; returns the first difference, or nil.
func deepIndexDifference(_ got: ContentIndex, _ want: ContentIndex) -> String? {
    if got.pieces.count != want.pieces.count { return "pieces: got \(got.pieces.map(\.id)) want \(want.pieces.map(\.id))" }
    for (a, b) in zip(got.pieces, want.pieces) where a != b {
        // URLs compare by their text: the same address read two ways is the same address.
        var a2 = a, b2 = b
        a2.url = URL(string: a.url.absoluteString)!; b2.url = URL(string: b.url.absoluteString)!
        if a2 != b2 { return "piece \(b.id): " + deepDiff(a, b) }
    }
    if got.pictures != want.pictures {
        for (a, b) in zip(got.pictures, want.pictures) where a != b { return "picture \(b.id): " + deepDiff(a, b) }
        return "pictures: got \(got.pictures.map(\.id)) want \(want.pictures.map(\.id))"
    }
    if got.moved != want.moved { return "moved: got \(got.moved) want \(want.moved)" }
    if got.retired != want.retired { return "retired: got \(got.retired) want \(want.retired)" }
    if got.gallery != want.gallery { return "gallery: got \(String(describing: got.gallery)) want \(String(describing: want.gallery))" }
    if got.rotation != want.rotation { return "rotation: got \(String(describing: got.rotation)) want \(String(describing: want.rotation))" }
    if got.home != want.home { return "home: got \(String(describing: got.home)) want \(String(describing: want.home))" }
    if got.generated != want.generated { return "generated: got \(String(describing: got.generated))" }
    if got.schema != want.schema { return "schema: got \(got.schema)" }
    if got.site.absoluteString.lowercased().trimmingCharacters(in: CharacterSet(charactersIn: "/")) != "https://artificial-minds.org" {
        return "site: got \(got.site)"
    }
    if got.warnings != want.warnings { return "warnings: \(got.warnings)" }
    return nil
}

// MARK: - Round trips

final class DeepIndexRoundTripTests: XCTestCase {
    /// Every field of every generated valid index survives the reading: pieces, pictures, moves, retired pictures,
    /// the gallery, rotation and Home's words, in the order written, whatever the key order and unknown fields.
    func testGeneratedIndexesRoundTripEveryField() {
        var r = DeepRNG(20_261_212)
        var failures = 0
        for i in 0..<400 {
            let (doc, want, _) = DeepGen.index(&r)
            do {
                let got = try IndexDecoder.decode(doc.data)
                if let d = deepIndexDifference(got, want) {
                    failures += 1
                    if failures == 1 { print("DEEP round trip \(i): \(d)") }
                }
            } catch {
                failures += 1
                if failures == 1 { print("DEEP round trip \(i) refused: \(error) \(doc.json.prefix(250))") }
            }
        }
        XCTAssertEqual(failures, 0)
    }

    /// Taking out any one optional field of a piece keeps the piece, with only that field gone.
    func testRemovingAnyOptionalFieldKeepsThePiece() throws {
        var r = DeepRNG(77)
        var failures = 0
        for _ in 0..<60 {
            let (doc, want, pieces) = DeepGen.index(&r)
            for (pi, gp) in pieces.enumerated() {
                for (key, undo) in gp.optional {
                    let changed = gp.json.removing(key)
                    var list = pieces.map(\.json)
                    list[pi] = changed
                    let d = doc.setting("pieces", .arr(list))
                    var w = want
                    undo(&w.pieces[pi])
                    guard let got = try? IndexDecoder.decode(d.data) else {
                        failures += 1; print("DEEP without \(key) on piece \(gp.want.id): refused"); continue
                    }
                    if let diff = deepIndexDifference(got, w) {
                        failures += 1
                        if failures == 1 { print("DEEP without \(key) on piece \(gp.want.id): \(diff)") }
                    }
                }
            }
        }
        XCTAssertEqual(failures, 0)
    }

    /// Taking out a field a piece cannot be shown without (id, kind, url, title) skips that piece alone, with one
    /// warning that names its place in the list; the index is refused only when no live piece is left.
    func testRemovingARequiredFieldSkipsOnlyThatPiece() {
        var r = DeepRNG(78)
        for _ in 0..<80 {
            let (doc, want, pieces) = DeepGen.index(&r)
            let pi = r.int(0...(pieces.count - 1))
            let key = r.pick(["id", "kind", "url", "title"])
            let mangled = r.chance(0.5) ? pieces[pi].json.removing(key)
                : pieces[pi].json.setting(key, r.pick([DeepJ.str(""), .null, .arr([]), .bool(true), .str("https://evil.example/x.html")]))
            // A replaced id or title that is still usable text is not a removal; skip those cases.
            if (key == "id" || key == "kind" || key == "title"), case .str(let s)? = mangled[key], !s.isEmpty { continue }
            var list = pieces.map(\.json)
            list[pi] = mangled
            let d = doc.setting("pieces", .arr(list))
            var w = want
            w.pieces.remove(at: pi)
            if !w.pieces.contains(where: { $0.status.isShown }) {
                XCTAssertThrowsError(try IndexDecoder.decode(d.data)) { XCTAssertEqual($0 as? IndexError, .noLivePieces) }
                continue
            }
            guard let got = try? IndexDecoder.decode(d.data) else { XCTFail("refused without \(key) on piece \(pi)"); continue }
            XCTAssertEqual(got.warnings.count, 1, "\(key): \(got.warnings)")
            XCTAssertTrue(got.warnings.first?.hasPrefix("piece \(pi): ") ?? false, "\(got.warnings)")
            w.warnings = got.warnings
            if let diff = deepIndexDifference(got, w) { XCTFail("without \(key): \(diff)") }
        }
    }

    /// Reading the same file twice, or from many threads at once, gives the same index.
    func testConcurrentReadsAgree() {
        var r = DeepRNG(5)
        let docs = (0..<24).map { _ in DeepGen.index(&r).0.data } + [Fixture.appJSON]
        let serial = docs.map { try? IndexDecoder.decode($0) }
        let box = DeepBox<[ContentIndex?]>(Array(repeating: nil, count: docs.count * 4))
        DispatchQueue.concurrentPerform(iterations: docs.count * 4) { i in
            let v = try? IndexDecoder.decode(docs[i % docs.count])
            box.update { $0[i] = v }
        }
        for (i, v) in box.value.enumerated() { XCTAssertEqual(v, serial[i % docs.count], "document \(i % docs.count)") }
    }
}

// MARK: - The schema, the site and single fields at their edges

final class DeepIndexFieldTests: XCTestCase {
    func decode(_ change: (inout [String: Any]) -> Void) throws -> ContentIndex { try IndexDecoder.decode(Fixture.appJSON(change)) }

    /// Schema values on both sides of the supported major: read as major 1, or refused with the major they name.
    func testSchemaValuesAcrossTheBoundary() {
        let one: [Any] = [1, 1.0, 1.5, 1.999999, "1", "1.0", "1.9", "1.2.3", "01"]
        for s in one {
            XCTAssertEqual((try? decode { $0["schema"] = s })?.schema, 1, "schema \(s) should read as 1")
        }
        let majors: [(Any, Int)] = [(2, 2), (2.0, 2), (2.5, 2), ("2", 2), ("2.0", 2), ("3.1", 3), (0, 0), (0.999, 0), ("0", 0),
                                    ("0.9", 0), (1e14, 100_000_000_000_000), (1e-300, 0)]
        for (s, m) in majors {
            XCTAssertThrowsError(try decode { $0["schema"] = s }, "schema \(s)") {
                XCTAssertEqual($0 as? IndexError, .unsupportedSchema(m), "schema \(s)")
            }
        }
        let missing: [Any] = [NSNull(), true, false, [1], ["major": 1], "", "one", "v1", "1e0", "\u{FF11}", -1, -0.5, 1e19, 9.3e18, Double(Int.max), 1e300, "99999999999999999999"]
        for s in missing {
            XCTAssertThrowsError(try decode { $0["schema"] = s }, "schema \(s)")
        }
    }

    /// The site field names the site in any spelling the app calls its own: the host in capitals, "www.", http, or no
    /// trailing slash. Today "https://www.artificial-minds.org/" refuses the whole index (IndexDecoder.swift:42 compares
    /// the host to the bare name), though SiteURL.isOwn calls that same address the site's own.
    func testSiteFieldAcceptsEverySpellingOfTheSite() {
        for s in ["https://artificial-minds.org/", "https://artificial-minds.org", "https://ARTIFICIAL-MINDS.ORG/",
                  "http://artificial-minds.org/", "https://www.artificial-minds.org/", "https://WWW.Artificial-Minds.org"] {
            XCTAssertTrue(SiteURL.isOwn(URL(string: s)!), s)
            do {
                let i = try decode { $0["site"] = s }
                XCTAssertEqual(i.pieces.count, 17, s)
                XCTAssertTrue(i.pieces.allSatisfy { $0.url.absoluteString.hasPrefix("https://artificial-minds.org/") }, s)
            } catch {
                print("DEEP site \"\(s)\" refused the whole index: \(error)")
                XCTFail("site \(s) refused: \(error)")
            }
        }
        for s in ["https://example.com/", "https://artificial-minds.org.evil.example/", "https://evil.example/artificial-minds.org/"] {
            XCTAssertThrowsError(try decode { $0["site"] = s }, s)
        }
    }

    /// A hash is 64 lower-case ASCII hex digits (as SHA256Hex writes them and FileStore names files). Anything else is
    /// dropped. Swift's isHexDigit also says yes to fullwidth digits and letters, so 64 of those pass today, and the
    /// store and fetcher then compare every download against a hash no file can have.
    func testHashesAreASCIIHexOnly() throws {
        let good = String(repeating: "ab", count: 32)
        let cases: [(String, String?)] = [
            (good, good), (good.uppercased(), good), (String(repeating: "0", count: 64), String(repeating: "0", count: 64)),
            (String(good.dropLast()), nil), (good + "0", nil), (String(repeating: "g", count: 64), nil), (" " + String(good.dropFirst()), nil),
            (String(repeating: "\u{FF41}", count: 64), nil),               // fullwidth a
            (String(repeating: "\u{FF10}", count: 64), nil),               // fullwidth 0
            (String(repeating: "\u{FF21}", count: 64), nil),               // fullwidth A
            (String(repeating: "a\u{301}", count: 64), nil),
            (String(repeating: "\u{661}", count: 64), nil),                // Arabic-Indic one
        ]
        var bad: [String] = []
        for (h, want) in cases {
            let got = IndexDecoder.hex(.string(h))
            if got != want { bad.append(deepShow(String(h.prefix(2))) + "x\(h.count)") }
            let idx = try decode { top in Fixture.piece(&top, "10") { $0["hash"] = h } }
            let p = idx.pieces.first { $0.id == "10" }!
            if let ph = p.hash {
                XCTAssertTrue(ph.utf8.count == 64 && ph.utf8.allSatisfy { (48...57).contains($0) || (97...102).contains($0) },
                              "piece hash \(deepShow(String(ph.prefix(4))))... is not lower-case ASCII hex")
            }
        }
        if let b = bad.first { print("DEEP IndexDecoder.hex accepts \(b) (64 fullwidth hex digits)") }
        XCTAssertEqual(bad, [])
    }

    /// The date parser reads only what it shows: a date it accepts prints back as the text it read
    /// ("2026", "2026-09", "2026-09-15", the day of a longer ISO time). Today "+026" is read as the year 26 and
    /// "2026-+1" as January.
    func testPieceDatesReadOnlyWhatTheyShow() {
        var r = DeepRNG(31)
        var smallest: String?
        let parts = ["2", "0", "1", "6", "9", "-", "-", "+", " ", "T", "Z", ":", "1", "3", "\u{663}", "x"]
        var inputs: [String] = ["+026", "-001", "2026-+1", "2026-1-01", "2026-01-1", "02026", " 2026"]
        for _ in 0..<50_000 { inputs.append(r.string(parts, 1...14)) }
        for s in inputs {
            guard let d = PieceDate(s) else { continue }
            let fails = { (t: String) -> Bool in
                guard let e = PieceDate(t) else { return false }
                return !t.hasPrefix(e.description)
            }
            if fails(s) {
                let m = deepShrink(s, fails)
                if smallest == nil || m.count < smallest!.count { smallest = m }
            }
            XCTAssertTrue((1...12).contains(d.month) && (1...31).contains(d.day), s)
        }
        if let s = smallest { print("DEEP PieceDate(\(deepShow(s))) reads as \(PieceDate(s)!), which is not what the text says") }
        XCTAssertNil(smallest)
    }

    /// Valid dates of each precision print back as written and order as the calendar does, the shorter date first
    /// on the same day.
    func testPieceDatesRoundTripAndOrder() {
        var r = DeepRNG(32)
        var dates: [(String, PieceDate)] = []
        for _ in 0..<3000 { dates.append(DeepGen.date(&r)) }
        for (s, want) in dates {
            XCTAssertEqual(PieceDate(s), want, s)
            XCTAssertEqual(PieceDate(want.description), want, s)
            XCTAssertTrue(s.hasPrefix(want.description), s)
        }
        for _ in 0..<3000 {
            let a = r.pick(dates).1, b = r.pick(dates).1
            XCTAssertEqual(a < b, (a.year, a.month, a.day) < (b.year, b.month, b.day))
            XCTAssertFalse(a < b && b < a)
        }
        XCTAssertNil(PieceDate(""))
        XCTAssertNil(PieceDate("2026-00"))
        XCTAssertNil(PieceDate("2026-12-32"))
        XCTAssertNil(PieceDate("2026-12-00"))
        XCTAssertNil(PieceDate("\u{FF12}\u{FF10}\u{FF12}\u{FF16}"))
    }

    /// The contract (ContentIndex): fields are only ever added and the app ignores every field it does not know. A new
    /// field holding a number too large for a Double (a big integer from a generator, 1e400) must not cost the whole
    /// index; the same in an optional field the app does know costs only that field.
    func testAnUnknownFieldWithAHugeNumberIsIgnored() {
        let text = String(decoding: Fixture.appJSON, as: UTF8.self)
        guard let brace = text.firstIndex(of: "{") else { return XCTFail() }
        for big in ["1e400", "-1e400", String(repeating: "9", count: 400), "1" + String(repeating: "0", count: 309)] {
            var t = text
            t.insert(contentsOf: "\"somethingNew\": \(big), ", at: t.index(after: brace))
            do {
                let i = try IndexDecoder.decode(Data(t.utf8))
                XCTAssertEqual(i.pieces.count, 17)
            } catch {
                print("DEEP an unknown field \"somethingNew\": \(big.prefix(12))... refuses the whole index (\(error))")
                XCTFail("\(big.prefix(12)): \(error)")
            }
        }
    }

    /// The same key twice in the index, or in a piece, never crashes, and the index read is the same every time.
    func testDuplicateKeysNeverCrash() {
        let text = String(decoding: Fixture.appJSON, as: UTF8.self)
        guard let brace = text.firstIndex(of: "{") else { return XCTFail() }
        var t = text
        t.insert(contentsOf: "\"schema\": 1, \"pieces\": [], ", at: t.index(after: brace))
        let a = try? IndexDecoder.decode(Data(t.utf8))
        for _ in 0..<3 { XCTAssertEqual(try? IndexDecoder.decode(Data(t.utf8)), a) }
        let dupID = text.replacingOccurrences(of: "\"id\": \"10\",", with: "\"id\": \"10\", \"id\": \"10\",")
        let b = try? IndexDecoder.decode(Data(dupID.utf8))
        XCTAssertEqual(try? IndexDecoder.decode(Data(dupID.utf8)), b)
    }

    /// A deep tree in an unknown field is ignored when it is of a sensible depth, and never crashes when it is not.
    func testDeepNestingInsideAnUnknownField() {
        for (depth, mustRead) in [(50, true), (100, true), (20_000, false)] {
            let nest = String(repeating: "{\"a\":[", count: depth) + "1" + String(repeating: "]}", count: depth)
            let data = Fixture.appJSON { _ in }
            var t = String(decoding: data, as: UTF8.self)
            t.insert(contentsOf: "\"deep\": \(nest), ", at: t.index(after: t.firstIndex(of: "{")!))
            let i = try? IndexDecoder.decode(Data(t.utf8))
            if mustRead { XCTAssertEqual(i?.pieces.count, 17, "depth \(depth)") }
        }
    }

    /// The ids "3" and 3 name the same piece: two such pieces are a duplicate, refused as every duplicate is.
    func testANumberIDAndAStringIDAreTheSameID() {
        XCTAssertThrowsError(try decode { top in Fixture.piece(&top, "3") { $0["id"] = 4 } }) {
            XCTAssertEqual($0 as? IndexError, .duplicatePieceID("4"))
        }
        let i = try? decode { top in Fixture.piece(&top, "3") { $0["id"] = 3.0 } }
        XCTAssertNotNil(i?.pieces.first { $0.id == "3" })
        // A fractional or huge number is no id: the piece is skipped with a warning, not read as "3" or crashed.
        for bad: Any in [3.5, 1e300, -1e300, true] {
            let j = try? decode { top in Fixture.piece(&top, "3") { $0["id"] = bad } }
            XCTAssertNil(j?.pieces.first { $0.title == "Who Learns Faster, a Toddler or a Chatbot?" }, "id \(bad)")
            XCTAssertEqual(j?.warnings.count, 1, "id \(bad)")
        }
    }

    /// Picture.file(atLeast:) gives the smallest published copy at least that wide, else the full file; smallFile is
    /// the smallest copy.
    func testPictureCopiesBySize() {
        var r = DeepRNG(8)
        let base = URL(string: "https://artificial-minds.org/p.jpg")!
        for _ in 0..<2000 {
            var sizes: [Int: URL] = [:]
            for w in [300, 600, 1200, 2400] { if r.chance(0.5) { sizes[w] = URL(string: "https://artificial-minds.org/p-\(w).jpg")! } }
            let p = Picture(id: "p", title: "", file: base, width: 2400, height: 1600, sizes: sizes)
            let want = r.int(-10...3000)
            let got = p.file(atLeast: want)
            if let best = sizes.keys.filter({ $0 >= want }).min() { XCTAssertEqual(got, sizes[best]) } else { XCTAssertEqual(got, base) }
            XCTAssertEqual(p.smallFile, sizes.keys.min().map { sizes[$0]! } ?? base)
        }
    }
}

/// A damaged index must never crash the app. A size given as digits in a string has no upper limit today, so
/// "bytes": "9223372036854775807" is read as Int.max and the Settings row's sum (OfflinePolicy.size) overflows and traps.
final class DeepIndexHostileNumberTests: XCTestCase {
    /// Every size the reader keeps is a real size: not negative, below a quadrillion bytes (the limit the number form
    /// already has), whether the index writes it as a number or as a string.
    func testSizesReadFromStringsStayInRange() throws {
        for s: Any in ["9223372036854775807", "-9223372036854775808", "1000000000000000", 1e300, "99999999999999999999", Int64.max] {
            let i = try IndexDecoder.decode(Fixture.appJSON { top in
                Fixture.piece(&top, "10") { $0["bytes"] = s; $0["files"] = [["url": "lora-fine-tuning/x.webp", "bytes": s]] }
            })
            let p = i.pieces.first { $0.id == "10" }!
            for b in [p.bytes, p.files.first?.bytes] {
                if let b, !(0..<1_000_000_000_000_000).contains(b) {
                    print("DEEP \"bytes\": \(s) is read as \(b)")
                    XCTFail("bytes \(s) read as \(b)")
                }
            }
        }
    }

    /// The Settings row's size of "All essays and experiments", from an index with one size written as a huge string.
    /// This traps (arithmetic overflow) today, which stops this test process.
    func testSettingsSizeSurvivesAHugeSizeString() throws {
        let i = try IndexDecoder.decode(Fixture.appJSON { top in
            var pieces = top["pieces"] as! [[String: Any]]
            for k in pieces.indices { pieces[k]["files"] = [["url": "f\(k).webp", "bytes": 10]]; pieces[k]["bytes"] = 1000 }
            top["pieces"] = pieces
            Fixture.piece(&top, "10") { $0["bytes"] = "9223372036854775807" }
        })
        print("DEEP computing the Settings size with \"bytes\": \"9223372036854775807\" (a trap here is the bug)")
        let size = OfflinePolicy.size(of: .essaysAndExperiments, index: i)
        XCTAssertTrue(size == nil || size! >= 0, "\(String(describing: size))")
    }
}

// MARK: - IndexAudit and partOf

final class DeepIndexAuditTests: XCTestCase {
    static let site = URL(string: "https://artificial-minds.org/")!

    /// A generated index of pieces whose ids, projects and partOf values collide often, with pages for some of them.
    static func world(_ r: inout DeepRNG) -> (ContentIndex, [URL: Data], [String: Data]) {
        var pieces: [Piece] = []
        var pages: [URL: Data] = [:]
        var byID: [String: Data] = [:]
        let names = ["1", "2", "2a", "2b", "3", "x"]
        for i in 0..<r.int(1...9) {
            let id = names[i % names.count] + (i >= names.count ? "-\(i)" : "")
            let url = URL(string: "https://artificial-minds.org/d\(i)/page-\(i).html")!
            var p = Piece(id: id, kind: r.pick([PieceKind.essay, .experiment, .gallery, .unknown("x")]), url: url, title: "T\(i)")
            p.status = r.pick([PieceStatus.live, .live, .live, .held, .withdrawn, .unknown("draft")])
            if r.chance(0.7) { p.project = r.pick(["1", "2", "3", "2a", " 2"]) }
            if r.chance(0.6) { p.partOf = r.pick(["1", "2", "2a", "3", "x", " 2 ", "", "  ", "zz", id]) }
            let body = Data((0..<r.int(0...300)).map { _ in UInt8(r.int(0...255)) })
            if r.chance(0.7) {
                // The page under some spelling of its address.
                let spelled = r.pick([url.absoluteString, url.absoluteString.replacingOccurrences(of: "https://", with: "https://www."),
                                      url.absoluteString.replacingOccurrences(of: "https://", with: "amsite://"),
                                      url.absoluteString.replacingOccurrences(of: "https://", with: "http://"),
                                      url.absoluteString + "?v=2", url.absoluteString + "#top"])
                pages[URL(string: spelled)!] = body
                byID[id] = body
            }
            switch r.int(0...3) {
            case 0: p.hash = SHA256Hex.hash(body)
            case 1: p.hash = r.hex(64)
            default: break
            }
            switch r.int(0...3) {
            case 0: p.bytes = body.count
            case 1: p.bytes = body.count + r.pick([-1, 1, 1000])
            default: break
            }
            pieces.append(p)
        }
        // A page the index does not list is ignored.
        pages[URL(string: "https://artificial-minds.org/not/listed.html")!] = Data("x".utf8)
        return (ContentIndex(site: site, pieces: pieces), pages, byID)
    }

    /// The four rules of PartOf, written out from its comment.
    static func rule(_ p: Piece, _ index: ContentIndex) -> PartOf? {
        guard let raw = p.partOf else { return nil }
        let v = raw.trimmingCharacters(in: .whitespaces)
        if v.isEmpty { return nil }
        let shown = index.pieces.filter { $0.status == .live }
        if v == p.project { return .project(v) }
        if v != p.id, shown.contains(where: { $0.id == v }) { return .piece(v) }
        if shown.contains(where: { $0.project == v }) { return .project(v) }
        return .unknown(v)
    }

    /// For generated indexes and pages: a stale hash or size is found exactly for the shown pieces whose page is given
    /// (under any spelling of its address) and differs; partOf findings follow the four rules; nothing else is found.
    func testAuditFindingsOnGeneratedIndexes() {
        var r = DeepRNG(404)
        for n in 0..<1500 {
            let (index, pages, byID) = Self.world(&r)
            var want: [IndexAudit.Issue] = []
            // Ids repeat only by construction suffixes, so each id names one piece.
            for p in index.pieces where p.status.isShown {
                if let d = byID[p.id] {
                    let h = SHA256Hex.hash(d)
                    if let l = p.hash, l != h { want.append(.staleHash(id: p.id, url: p.url, listed: l, actual: h)) }
                    if let b = p.bytes, b != d.count { want.append(.staleBytes(id: p.id, listed: b, actual: d.count)) }
                }
                switch Self.rule(p, index) {
                case .unknown(let v)?: want.append(.partOfUnknown(id: p.id, value: v))
                case .project(let v)?: want.append(.partOfNamesProject(id: p.id, value: v))
                default: break
                }
            }
            let got = IndexAudit.check(index, pages: pages)
            if got != want {
                print("DEEP audit world \(n): got \(got) want \(want)")
                XCTFail("world \(n)")
                return
            }
            for i in got { XCTAssertFalse(i.description.isEmpty) }
        }
    }

    /// The piece a part belongs under is shown, is not the part itself, and is the one the rules name: the named
    /// piece, or the project's first shown piece that is not itself a part.
    func testParentPieceFollowsTheRules() {
        var r = DeepRNG(405)
        for _ in 0..<1500 {
            let (index, _, _) = Self.world(&r)
            for p in index.pieces {
                let parent = PartOf.parentPiece(of: p, in: index)
                let shown = index.pieces.filter { $0.status.isShown }
                XCTAssertEqual(PartOf.resolve(p, in: index), Self.rule(p, index), p.id)
                switch Self.rule(p, index) {
                case .piece(let id)?:
                    XCTAssertEqual(parent?.id, id)
                case .project(let n)?:
                    XCTAssertEqual(parent?.id, shown.first { $0.project == n && $0.id != p.id && $0.partOf == nil }?.id)
                default:
                    XCTAssertNil(parent)
                }
                if let parent { XCTAssertTrue(parent.status.isShown); XCTAssertNotEqual(parent.id, p.id) }
            }
        }
    }

    /// The real index: every page the fixtures hold under its real address, its amsite twin and its www spelling gives
    /// the same findings.
    func testAuditOfTheRealIndexIgnoresTheSpellingOfAPageAddress() {
        let i = Fixture.index
        let root = "https://artificial-minds.org/"
        let page = Fixture.data("pages/same-camera-new-lens.html"), still = Fixture.data("pages/stillpoint.html")
        let base = IndexAudit.check(i, pages: [URL(string: root + "lora-fine-tuning/same-camera-new-lens.html")!: page,
                                               URL(string: root + "stillpoint/stillpoint.html")!: still])
        for prefix in ["amsite://artificial-minds.org/", "https://www.artificial-minds.org/", "http://ARTIFICIAL-MINDS.ORG:80/"] {
            let got = IndexAudit.check(i, pages: [URL(string: prefix + "lora-fine-tuning/same-camera-new-lens.html?x=1#y")!: page,
                                                  URL(string: prefix + "stillpoint/stillpoint.html")!: still])
            XCTAssertEqual(got, base, prefix)
        }
        XCTAssertEqual(IndexAudit.check(i, pages: [:]).count, base.filter { if case .staleHash = $0 { return false }; if case .staleBytes = $0 { return false }; return true }.count)
    }
}
