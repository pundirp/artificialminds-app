import Foundation

/// What the app puts in Spotlight (outside/NOTES.md, decisions 19 to 24): essays, chapters,
/// experiments, pictures and the gallery. Identifier: the lasting address. Domain: the kind.
public struct SpotlightEntry: Sendable, Equatable, Identifiable {
    public enum Domain: String, Sendable, CaseIterable {
        case essay = "org.artificial-minds.essay"
        case chapter = "org.artificial-minds.chapter"
        case experiment = "org.artificial-minds.experiment"
        case picture = "org.artificial-minds.picture"
        case gallery = "org.artificial-minds.gallery"
    }

    public var id: String
    public var domain: Domain
    public var title: String
    public var line: String
    /// Searched but not shown: a picture's note, an essay's description.
    public var hiddenText: String?
    public var thumbnail: URL?
    /// Where a tap goes (the same address the router reads).
    public var url: URL
    /// The picture's focus point, for cutting it square.
    public var focus: Picture.Focus?
}

public enum SpotlightCatalog {
    public static func entries(_ index: ContentIndex) -> [SpotlightEntry] {
        var out: [SpotlightEntry] = []
        let shown = index.pieces.filter { $0.status.isShown }
        for p in shown {
            switch p.kind {
            case .gallery:
                // Only the first sentence of the gallery's line: the rest is a count that goes stale.
                let line = firstSentence(p.card?.line ?? p.subtitle ?? "")
                out.append(SpotlightEntry(id: SiteURL.key(p.url), domain: .gallery, title: p.title, line: line,
                                          hiddenText: nil, thumbnail: p.card?.url, url: p.url))
            case .experiment:
                out.append(SpotlightEntry(id: SiteURL.key(p.url), domain: .experiment, title: p.title,
                                          line: p.subtitle ?? p.card?.line ?? "", hiddenText: p.description,
                                          thumbnail: p.card?.url, url: p.url))
            case .essay, .unknown:
                out.append(SpotlightEntry(id: SiteURL.key(p.url), domain: .essay, title: p.title,
                                          line: p.card?.line ?? p.subtitle ?? p.description ?? "",
                                          hiddenText: p.description, thumbnail: p.listPicture?.url, url: p.url))
                for ch in p.chapters {
                    guard var c = URLComponents(url: p.url, resolvingAgainstBaseURL: true) else { continue }
                    c.fragment = ch.id
                    guard let u = c.url else { continue }
                    out.append(SpotlightEntry(id: u.absoluteString, domain: .chapter, title: ch.title, line: p.title,
                                              hiddenText: nil, thumbnail: p.listPicture?.url, url: u))
                }
            }
        }
        // Retired by its own date or named in the index's top-level `retired` list: taken out of the gallery.
        for pic in index.pictures where TodaysPicture.isShown(pic, in: index) {
            let u = pic.url ?? pic.file
            out.append(SpotlightEntry(id: u.absoluteString, domain: .picture, title: pic.title, line: "Still Point Gallery",
                                      hiddenText: pic.note, thumbnail: pic.smallFile, url: u, focus: pic.focus))
        }
        return out
    }

    /// Identifiers to delete after a new index: everything indexed before that is no longer listed.
    public static func deletions(old: [SpotlightEntry], new: [SpotlightEntry]) -> [String] {
        let keep = Set(new.map(\.id))
        return old.map(\.id).filter { !keep.contains($0) }
    }

    static func firstSentence(_ s: String) -> String {
        guard let r = s.range(of: #"[.?!](\s|$)"#, options: .regularExpression) else { return s }
        return String(s[..<s.index(after: r.lowerBound)])
    }
}
