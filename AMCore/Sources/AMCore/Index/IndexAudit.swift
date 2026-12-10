import Foundation

/// What `partOf` names. The index uses it two ways today (NOTES findings 2): a project number on the second piece
/// of a project ("2" on 2b, "6" on 6b) and a piece id on the experiments ("2a"). Ids and project numbers can be
/// the same string (piece "3" is in project "3"), so the app reads it by one rule, in this order:
/// 1. the piece's own project number: the project;
/// 2. the id of another shown piece: that piece;
/// 3. a project number some shown piece carries: that project;
/// 4. anything else: unknown (the piece is shown on its own).
public enum PartOf: Equatable, Sendable {
    case project(String)
    case piece(String)
    case unknown(String)

    public static func resolve(_ p: Piece, in index: ContentIndex) -> PartOf? {
        guard let v = p.partOf?.trimmingCharacters(in: .whitespaces), !v.isEmpty else { return nil }
        if v == p.project { return .project(v) }
        let shown = index.pieces.filter { $0.status.isShown }
        if v != p.id, shown.contains(where: { $0.id == v }) { return .piece(v) }
        if shown.contains(where: { $0.project == v }) { return .project(v) }
        return .unknown(v)
    }

    /// The piece a part belongs under: the named piece, or the project's first piece that is not itself a part.
    public static func parentPiece(of p: Piece, in index: ContentIndex) -> Piece? {
        let shown = index.pieces.filter { $0.status.isShown }
        switch resolve(p, in: index) {
        case .piece(let id): return shown.first { $0.id == id }
        case .project(let n): return shown.first { $0.project == n && $0.id != p.id && $0.partOf == nil }
        case .unknown, .none: return nil
        }
    }
}

/// Checks a website's index against its pages, as the website's publish step could run it before going live
/// (NOTES findings 1 and 2). Pure: give it the index and the pages' bytes by address.
public enum IndexAudit {
    public enum Issue: Equatable, Sendable, CustomStringConvertible {
        /// The page's bytes do not hash to the index's hash: the page changed after the index was built.
        case staleHash(id: String, url: URL, listed: String, actual: String)
        case staleBytes(id: String, listed: Int, actual: Int)
        /// `partOf` names neither a project nor a piece.
        case partOfUnknown(id: String, value: String)
        /// `partOf` holds a project number where a piece id is the contract's form (proposal, NOTES sitting 5).
        case partOfNamesProject(id: String, value: String)

        public var description: String {
            switch self {
            case .staleHash(let id, let url, _, _): return "\(id): \(url.lastPathComponent) changed after app.json was built"
            case .staleBytes(let id, let l, let a): return "\(id): bytes \(l) listed, \(a) actual"
            case .partOfUnknown(let id, let v): return "\(id): partOf \"\(v)\" names nothing"
            case .partOfNamesProject(let id, let v): return "\(id): partOf \"\(v)\" is a project number, not a piece id"
            }
        }
    }

    public static func check(_ index: ContentIndex, pages: [URL: Data]) -> [Issue] {
        var out: [Issue] = []
        let byKey = Dictionary(pages.map { (SiteURL.key($0.key), $0.value) }, uniquingKeysWith: { a, _ in a })
        for p in index.pieces where p.status.isShown {
            if let d = byKey[SiteURL.key(p.url)] {
                let h = SHA256Hex.hash(d)
                if let listed = p.hash, listed != h { out.append(.staleHash(id: p.id, url: p.url, listed: listed, actual: h)) }
                if let b = p.bytes, b != d.count { out.append(.staleBytes(id: p.id, listed: b, actual: d.count)) }
            }
            switch PartOf.resolve(p, in: index) {
            case .unknown(let v): out.append(.partOfUnknown(id: p.id, value: v))
            case .project(let v): out.append(.partOfNamesProject(id: p.id, value: v))
            default: break
            }
        }
        return out
    }
}
