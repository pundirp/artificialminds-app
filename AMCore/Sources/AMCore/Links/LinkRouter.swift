import Foundation

/// Where a link goes. One table for links inside essays, universal links, Spotlight, the widget
/// and Handoff (technical design, section 5).
public enum Route: Sendable, Equatable {
    case home
    case latest
    case gallery
    case experiments
    case search(query: String?)
    /// An essay (or a piece of a kind this build does not know) in the reader, at a fragment
    /// (an element id or a `:~:text=` directive) when given.
    case reader(pieceID: String, fragment: String?)
    case experiment(pieceID: String)
    case picture(id: String)
    /// A page of the site that is not a piece but opens in the reader (About, the privacy page).
    case sitePage(URL)
    /// A link to a place on the page already open.
    case samePage(fragment: String)
    /// A piece taken down: the app's own one-line screen.
    case withdrawn(title: String?)
    /// Opened by the system: Safari for web addresses, Mail for mailto.
    case outside(URL)
    /// Nothing happens (javascript:, data:, blob:, about:blank and the like).
    case ignore
}

public struct LinkRouter: Sendable {
    public var index: ContentIndex
    /// Own pages that open in the reader though they are not pieces.
    public var readerPages: Set<String> = ["about/about.html", "privacy/privacy.html"]

    public init(index: ContentIndex) { self.index = index }

    /// - Parameters:
    ///   - url: the link, absolute (resolve relative links against the page first).
    ///   - current: the piece open in the reader, if any, for same-page links.
    public func route(_ url: URL, current: Piece? = nil) -> Route {
        guard let scheme = url.scheme?.lowercased() else { return .ignore }
        switch scheme {
        case "javascript", "data", "blob", "about", "file":
            return .ignore
        case "mailto", "tel", "sms":
            return .outside(url)
        case "http", "https", SiteURL.scheme:
            break
        default:
            return .outside(url)
        }
        guard SiteURL.isOwn(url) else {
            return scheme == SiteURL.scheme ? .ignore : .outside(Self.plainShop(url))
        }

        let web = SiteURL.canonical(url)
        let key = SiteURL.key(web)
        let path = SiteURL.relativePath(web)
        let fragment = web.fragment.flatMap { $0.isEmpty ? nil : $0 }
            ?? url.absoluteString.components(separatedBy: "#").dropFirst().first.flatMap { $0.isEmpty ? nil : $0 }

        // The page already open: a place on it, or (no fragment, or "#") nothing at all, never a second copy of it
        // (review R-16: page 7's href="#" link).
        // An old address of the open page (its `was`, or a listed move that leads to it) is the same page.
        if let current, SiteURL.key(current.url) == key || current.was.contains(where: { SiteURL.key($0) == key })
            || piece(forKey: key)?.id == current.id {
            return .samePage(fragment: fragment ?? "")
        }
        // The site's "not found" page is in its search index; it has nothing to read, so it goes Home (review R-24).
        if path.isEmpty || path == "index.html" || path == "404.html" { return .home }
        if path == "site-map/site-map.html" {
            // ?q= (older addresses) or #q= (the website's form since sitting 8).
            // Both are form-encoded: "+" is a space and a literal plus arrives as %2B, so "+" is turned into a
            // space before the percent escapes are decoded (a broken escape keeps the words as sent).
            // Read as site-map/search.js reads them: #q= wins over ?q= (an old ?q= address that already carries
            // #q= keeps the #q= words), and the #q= words end at the first "&", as in a query string.
            func words(_ raw: Substring) -> String {
                let spaced = raw.replacingOccurrences(of: "+", with: " ")
                return spaced.removingPercentEncoding ?? spaced
            }
            if let f = fragment, f.hasPrefix("q=") {
                return .search(query: words(f.dropFirst(2).prefix { $0 != "&" }))
            }
            let q = URLComponents(url: web, resolvingAgainstBaseURL: true)?.percentEncodedQueryItems?
                .first { $0.name == "q" }?.value.map { words(Substring($0)) }
            return .search(query: q)
        }

        // The gallery: its page opens the tab, a picture's lasting address opens the viewer.
        if let collection = galleryPageKey, key == collection {
            if let f = fragment, let pic = picture(fragment: f) { return .picture(id: pic) }
            return .gallery
        }

        if let piece = piece(forKey: key) {
            return route(for: piece, fragment: fragment)
        }
        // About's message form cannot post from the app and is hidden there; a link to it (Privacy has three) opens it
        // in Safari, as Settings' "Send a message" does (sweep D2-11).
        if path == "about/about.html", fragment == "write-h" { return .outside(web) }
        if readerPages.contains(path) { return .sitePage(web) }
        return .outside(web)
    }

    /// An address of Amazon without the part that names an affiliate: the app sends none out (the owner, 28 December 2026).
    /// The same page opens. Every other address stays as it is. `plainShop` in Contract/reader.js does the same to the links
    /// on a page, and both are held against Fixtures/shop-links.json.
    static func plainShop(_ url: URL) -> URL {
        let any: String.CompareOptions = [.regularExpression, .caseInsensitive]
        guard var c = URLComponents(url: url, resolvingAgainstBaseURL: true), let host = c.host,
              host.range(of: #"(^|\.)(amazon|amzn)\.(com?\.)?[a-z]{2,3}$"#, options: any) != nil,
              host.range(of: #"(^|\.)aws\."#, options: any) == nil else { return url }
        let parts = c.percentEncodedQuery?.components(separatedBy: "&") ?? []
        let kept = parts.filter { part in
            let raw = String(part.prefix { $0 != "=" })
            return (raw.removingPercentEncoding ?? raw).range(
                of: "^(tag|ref_?|link_?code|linkid|ascsubtag|asc_.*|creative|creativeasin|camp|subscriptionid|maas)$", options: any) == nil
        }
        let path = c.percentEncodedPath.replacingOccurrences(of: "/ref=[^/]*", with: "", options: any)
        guard kept.count < parts.count || path != c.percentEncodedPath else { return url }
        c.percentEncodedPath = path
        c.percentEncodedQuery = kept.isEmpty ? nil : kept.joined(separator: "&")
        return c.url ?? url
    }

    func route(for piece: Piece, fragment: String?) -> Route {
        switch piece.status {
        case .withdrawn:
            return .withdrawn(title: piece.title)
        case .held, .unknown:
            return .outside(piece.url)
        case .live:
            switch piece.kind {
            case .gallery: return .gallery
            case .experiment: return .experiment(pieceID: piece.id)
            case .essay, .unknown: return .reader(pieceID: piece.id, fragment: fragment)
            }
        }
    }

    /// A piece by its address, its old addresses (`was`) or the site's list of moves.
    public func piece(forKey key: String) -> Piece? {
        if let p = pieceAt(key) { return p }
        var seen = Set<String>()
        var k = key
        while let m = index.moved.first(where: { SiteURL.key($0.old) == k }), !seen.contains(k) {
            seen.insert(k)
            k = SiteURL.key(m.new)
            // A chain of moves may end at a piece's old address (`was`) as well as at its address.
            if let p = pieceAt(k) { return p }
        }
        return nil
    }

    /// A piece whose address, or else one of whose old addresses, has this key.
    func pieceAt(_ key: String) -> Piece? {
        if let p = index.pieces.first(where: { SiteURL.key($0.url) == key }) { return p }
        return index.pieces.first(where: { $0.was.contains { SiteURL.key($0) == key } })
    }

    var galleryPageKey: String? {
        if let g = index.gallery { return SiteURL.key(g.url) }
        if let p = index.pieces.first(where: { $0.kind == .gallery }), let c = p.companion { return SiteURL.key(c.url) }
        return nil
    }

    /// A picture id for a fragment of the collection page, following old ids (`was`).
    public func picture(fragment: String) -> String? {
        let f = fragment.removingPercentEncoding ?? fragment
        if index.pictures.contains(where: { $0.id == f }) { return f }
        return index.pictures.first(where: { $0.was.contains(f) })?.id
    }
}
