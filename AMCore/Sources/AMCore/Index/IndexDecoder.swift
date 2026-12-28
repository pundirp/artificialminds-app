import Foundation

public enum IndexError: Error, Equatable, Sendable {
    case notJSON
    case missingSchema
    /// The file says it is a newer major schema than this build reads (a breaking change was
    /// published at the wrong address). The last good copy stays.
    case unsupportedSchema(Int)
    case wrongSite(String)
    case noLivePieces
    case duplicatePieceID(String)
    /// The file would take away more than half of the pieces the app shows now (left out, held or withdrawn at
    /// once): a half-built file, not an edit. The last good copy stays. Pieces are removed a few at a time.
    case tooManyRemoved(Int)
}

/// Reads `app.json` strictly where safety needs it and leniently everywhere else.
public enum IndexDecoder {
    public static func decode(_ data: Data) throws -> ContentIndex {
        let top: JSONValue
        do { top = try JSONDecoder().decode(JSONValue.self, from: data) } catch { throw IndexError.notJSON }
        guard top.object != nil else { throw IndexError.notJSON }
        return try decode(top)
    }

    static func decode(_ top: JSONValue) throws -> ContentIndex {
        var warnings: [String] = []

        // schema: 1, "1" or a minor step such as "1.2" or 1.2 are all read as major 1.
        let major: Int
        switch top["schema"] {
        case .number(let n)? where n.isFinite && n >= 0:
            // A number too large for Int (1e19, Double(Int.max)) is refused, never converted (that traps).
            guard let m = Int(exactly: n.rounded(.down)) else { throw IndexError.missingSchema }
            major = m
        case .string(let s)?:
            guard let m = Int(s.split(separator: ".").first ?? "") else { throw IndexError.missingSchema }
            major = m
        default:
            throw IndexError.missingSchema
        }
        guard major == ContentIndex.supportedSchema else { throw IndexError.unsupportedSchema(major) }

        let siteText = top["site"]?.string ?? "https://\(ContentIndex.siteHost)/"
        guard let site = URL(string: siteText), SiteURL.isOwn(site) else {
            throw IndexError.wrongSite(siteText)
        }

        var pieces: [Piece] = []
        var seen = Set<String>()
        for (i, item) in (top["pieces"]?.array ?? []).enumerated() {
            guard item.object != nil else { warnings.append("piece \(i): not an object"); continue }
            switch piece(item, site: site) {
            case .success(let p):
                guard !seen.contains(p.id) else { throw IndexError.duplicatePieceID(p.id) }
                seen.insert(p.id)
                pieces.append(p)
            case .failure(let why):
                warnings.append("piece \(i): \(why.text)")
            }
        }
        guard pieces.contains(where: { $0.status.isShown }) else { throw IndexError.noLivePieces }

        var pictures: [Picture] = []
        var picIDs = Set<String>()
        for (i, item) in (top["pictures"]?.array ?? []).enumerated() {
            guard let p = picture(item, site: site) else { warnings.append("picture \(i): skipped"); continue }
            guard !picIDs.contains(p.id) else { warnings.append("picture \(p.id): repeated, later copy skipped"); continue }
            picIDs.insert(p.id)
            pictures.append(p)
        }

        let moved: [Move] = (top["moved"]?.array ?? []).compactMap { o in
            guard let a = onSite(o["old"], site), let b = onSite(o["new"], site) else { return nil }
            return Move(old: a, new: b)
        }
        let retired: [RetiredPicture] = (top["retired"]?.array ?? []).compactMap { item in
            if let s = item.string { return RetiredPicture(id: s, date: nil) }
            if let id = item["id"]?.string {
                return RetiredPicture(id: id, date: (item["retired"]?.string ?? item["date"]?.string).flatMap(PieceDate.init))
            }
            return nil
        }
        var gallery: GalleryData?
        if let g = top["gallery"], let u = onSite(g["url"], site) {
            gallery = GalleryData(url: u, data: onSite(g["data"], site), hash: hex(g["hash"]), bytes: size(g["bytes"]))
        }
        var rotation: Rotation?
        if let r = top["rotation"], let s = r["start"]?.string.flatMap(PieceDate.init), s.precision == .day,
           let ids = r["ids"]?.array?.compactMap({ $0.string }), !ids.isEmpty {
            let unknown = ids.filter { !picIDs.contains($0) }.count
            if unknown > 0 { warnings.append("rotation: \(unknown) ids name no picture") }
            rotation = Rotation(start: s, ids: ids)
        }
        var home: HomeCopy?
        if let h = top["home"], let heading = h["heading"]?.string {
            home = HomeCopy(heading: heading, intro: h["intro"]?.array?.compactMap { $0.string } ?? [])
        }

        // Schema 1.1: other files with their hashes (About, the privacy policy, pictures, fonts.css).
        let files = (top["files"]?.array ?? []).compactMap { fileRef($0, site: site) }

        return ContentIndex(schema: major, generated: top["generated"]?.string, site: site, pieces: pieces,
                            moved: moved, gallery: gallery, pictures: pictures, retired: retired,
                            rotation: rotation, home: home, files: files, warnings: warnings)
    }

    struct Skip: Error { let text: String }

    static func piece(_ o: JSONValue, site: URL) -> Result<Piece, Skip> {
        guard let id = o["id"]?.text, !id.isEmpty else { return .failure(Skip(text: "no id")) }
        guard let kindRaw = o["kind"]?.string, !kindRaw.isEmpty else { return .failure(Skip(text: "\(id): no kind")) }
        guard let url = onSite(o["url"], site) else { return .failure(Skip(text: "\(id): address missing or not on the site")) }
        guard let title = o["title"]?.string, !title.isEmpty else { return .failure(Skip(text: "\(id): no title")) }

        var p = Piece(id: id, kind: PieceKind(kindRaw), url: url, title: title)
        p.date = o["date"]?.string.flatMap(PieceDate.init)
        p.modified = o["modified"]?.string.flatMap(PieceDate.init)
        p.description = o["description"]?.string
        p.subtitle = o["subtitle"]?.string
        p.card = image(o["card"], site: site)
        p.image = image(o["image"], site: site)
        p.project = o["project"]?.text
        p.partOf = o["partOf"]?.text
        p.label = o["label"]?.string
        p.status = PieceStatus(o["status"]?.string)
        p.lang = o["lang"]?.string
        p.hash = hex(o["hash"])
        p.bytes = size(o["bytes"])
        p.chapters = chapters(o["chapters"])
        p.appendix = chapters(o["appendix"])
        p.experiments = o["experiments"]?.array?.compactMap { $0.string } ?? []
        switch o["was"] {
        case .string? : p.was = onSite(o["was"], site).map { [$0] } ?? []
        case .array(let a)?: p.was = a.compactMap { onSite($0, site) }
        default: break
        }
        if let g = o["gallery"], let u = onSite(g["url"], site) {
            p.companion = .init(url: u, title: g["title"]?.string, hash: hex(g["hash"]), bytes: size(g["bytes"]))
        }
        p.files = o["files"]?.array?.compactMap { fileRef($0, site: site) } ?? []
        p.text = o["text"].flatMap { fileRef($0, site: site) }
        if let t = o["textMax"]?.double, t.isFinite { p.textMax = min(2.0, max(1.0, t)) }
        if let m = o["minutes"]?.double, m.isFinite, (1...600).contains(m.rounded()) { p.minutes = Int(m.rounded()) }
        return .success(p)
    }

    static func picture(_ o: JSONValue, site: URL) -> Picture? {
        guard let id = o["id"]?.text, !id.isEmpty, let title = o["title"]?.string,
              let file = onSite(o["file"], site) else { return nil }
        var sizes: [Int: URL] = [:]
        for (k, v) in o["sizes"]?.object ?? [:] { if let w = Int(k), let u = onSite(v, site) { sizes[w] = u } }
        var focus: Picture.Focus?
        if let x = o["focus"]?["x"]?.double, let y = o["focus"]?["y"]?.double, (0...1).contains(x), (0...1).contains(y) {
            focus = .init(x: x, y: y)
        }
        let was: [String] = o["was"]?.string.map { [$0] } ?? o["was"]?.array?.compactMap { $0.string } ?? []
        return Picture(id: id, title: title, maker: o["maker"]?.string, note: o["note"]?.string, file: file,
                       width: o["width"]?.int ?? 0, height: o["height"]?.int ?? 0, sizes: sizes,
                       colour: o["avg"]?.string ?? o["colour"]?.string, url: onSite(o["url"], site), was: was,
                       focus: focus, added: o["added"]?.string.flatMap(PieceDate.init),
                       retired: o["retired"]?.string.flatMap(PieceDate.init))
    }

    static func image(_ o: JSONValue?, site: URL) -> ImageRef? {
        guard let o, let u = onSite(o["url"], site) else { return nil }
        return ImageRef(url: u, width: o["width"]?.int, height: o["height"]?.int, alt: o["alt"]?.string ?? "",
                        line: o["line"]?.string)
    }

    static func chapters(_ any: JSONValue?) -> [Chapter] {
        (any?.array ?? []).compactMap { o in
            guard let t = o["title"]?.string, let id = o["id"]?.string, !id.isEmpty else { return nil }
            // One level: the sections of a section are not read.
            let sections = (o["sections"]?.array ?? []).compactMap { s -> Chapter? in
                guard let t = s["title"]?.string, let id = s["id"]?.string, !id.isEmpty else { return nil }
                return Chapter(num: s["num"]?.string, title: t, id: id)
            }
            return Chapter(num: o["num"]?.string, title: t, id: id, sections: sections)
        }
    }

    static func fileRef(_ o: JSONValue, site: URL) -> FileRef? {
        if o.string != nil { return onSite(o, site).map { FileRef(url: $0, hash: nil, bytes: nil) } }
        guard let u = onSite(o["url"], site) else { return nil }
        return FileRef(url: u, hash: hex(o["hash"]), bytes: size(o["bytes"]))
    }

    /// An absolute or site-relative address on the site's own host, as https. Anything else is nil.
    static func onSite(_ v: JSONValue?, _ site: URL) -> URL? {
        guard let s = v?.string, !s.isEmpty, let u = URL(string: s, relativeTo: site)?.absoluteURL else { return nil }
        guard SiteURL.isOwn(u) else { return nil }
        return SiteURL.canonical(u)
    }

    /// 64 ASCII hex digits, lower-cased. (Character.isHexDigit also says yes to fullwidth digits and letters.)
    static func hex(_ v: JSONValue?) -> String? {
        guard let s = v?.string, s.utf8.count == 64,
              s.utf8.allSatisfy({ (48...57).contains($0) || (65...70).contains($0) || (97...102).contains($0) }) else { return nil }
        return s.lowercased()
    }

    /// A size in bytes: a whole number, never negative (a negative size is treated as missing).
    static func size(_ v: JSONValue?) -> Int? {
        guard let n = v?.int, n >= 0 else { return nil }
        return n
    }
}
