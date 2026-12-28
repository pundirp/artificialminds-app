import Foundation

/// The site map as Search and an article's Contents draw it: each article with its number, and under it its chapters,
/// experiments and appendix. Built from the site's index alone.
public struct SiteOutline: Sendable, Equatable {
    public enum Part: Int, Sendable, CaseIterable {
        case pages, chapters, experiments, appendix

        /// The site map's own labels.
        public var label: String {
            switch self {
            case .pages: "Pages"
            case .chapters: "Chapters"
            case .experiments: "Experiments"
            case .appendix: "Appendix"
            }
        }
    }

    public struct Row: Sendable, Equatable, Identifiable {
        /// Unique in its article: an element id for a chapter, a piece id for an experiment.
        public var id: String
        public var part: Part
        /// "II", "3" or "A", without a point; empty when the site gives none.
        public var number: String
        public var title: String
        public var url: URL
        /// One of article 11's twelve networks, or a numbered section: it belongs to the chapter before it.
        public var nested = false
        /// A numbered section of its chapter ("2.1"). It stands one step in.
        public var section = false
        /// The row's name in the search index.
        var key: String
    }

    public struct Article: Sendable, Equatable, Identifiable {
        public var id: String
        public var number: String
        public var title: String
        public var url: URL
        public var rows: [Row]
    }

    public var articles: [Article]

    static let story = "stillpoint-story", collection = "stillpoint-collection"

    public init(index: ContentIndex) {
        articles = HomeList.cards(index).map { card in
            Article(id: card.piece.id, number: card.number, title: card.piece.title, url: card.piece.url,
                    rows: Self.rows(of: card.piece, in: index))
        }
        for (id, title, path) in [("about", "About Artificial Minds", "about/about.html"),
                                  ("privacy", "Privacy Policy", "privacy/privacy.html")] {
            articles.append(Article(id: "page-" + id, number: "", title: title,
                                    url: SiteURL.root.appendingPathComponent(path), rows: []))
        }
    }

    /// The article's number on Home, in the menu and here; empty for a piece that has none.
    public static func number(of piece: Piece, in index: ContentIndex) -> String {
        HomeList.cards(index).first { $0.piece.id == piece.id }?.number ?? ""
    }

    /// `sections`: with the numbered sections under their chapters, as the article's own Contents has them. The site map leaves them out.
    public static func rows(of piece: Piece, in index: ContentIndex, sections: Bool = false) -> [Row] {
        if piece.kind == .gallery {
            var rows = [Row(id: story, part: .pages, number: "", title: "The story behind it", url: piece.url, key: "")]
            if let url = piece.companion?.url ?? index.gallery?.url {
                rows.append(Row(id: collection, part: .pages, number: "", title: "The Collection", url: url, key: ""))
            }
            return rows
        }
        var rows: [Row] = []
        var seen = Set<String>()
        for c in piece.chapters {
            let title = c.title.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !title.isEmpty, !c.id.isEmpty, seen.insert(c.id).inserted else { continue }
            var number = c.num?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            // The index does not say which chapters stand inside another. The twelve networks have no number of their own
            // and the ids n1 to n12.
            var nested = false
            if number.isEmpty, !rows.isEmpty, c.id.first == "n", let n = Int(c.id.dropFirst()), n > 0 {
                nested = true
                number = String(n)
            }
            rows.append(Row(id: c.id, part: .chapters, number: number, title: title, url: place(c.id, on: piece.url),
                            nested: nested, key: fold(title)))
            for s in sections ? c.sections : [] {
                let title = s.title.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !title.isEmpty, seen.insert(s.id).inserted else { continue }
                rows.append(Row(id: s.id, part: .chapters, number: s.num?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "", title: title,
                                url: place(s.id, on: piece.url), nested: true, section: true, key: fold(title)))
            }
        }
        let shown = index.pieces.filter { $0.status.isShown && $0.kind == .experiment }
        var experiments = piece.experiments.compactMap { id in shown.first { $0.id == id } }
        experiments += shown.filter { x in
            !experiments.contains { $0.id == x.id } && PartOf.parentPiece(of: x, in: index)?.id == piece.id
        }
        for (i, x) in experiments.enumerated() {
            let digits = String((x.label ?? "").drop { !$0.isNumber }.prefix { $0.isNumber })
            rows.append(Row(id: x.id, part: .experiments, number: digits.isEmpty ? String(i + 1) : digits, title: x.title,
                            url: x.url, key: ""))
        }
        // The appendix's own heading is the label over its rows, and it can carry the id of its first row.
        seen = Set(rows.map(\.id))
        for c in piece.appendix where fold(c.title) != "appendix" && !c.id.isEmpty && seen.insert(c.id).inserted {
            let (letter, title) = lettered(c.title.trimmingCharacters(in: .whitespacesAndNewlines))
            guard !title.isEmpty else { continue }
            rows.append(Row(id: c.id, part: .appendix, number: letter, title: title, url: place(c.id, on: piece.url),
                            key: fold(c.title)))
        }
        return rows
    }

    static func fold(_ s: String) -> String { SearchLayout.trimmedFold(s) }

    /// "B. Sources" is the letter B and the title "Sources".
    static func lettered(_ title: String) -> (letter: String, title: String) {
        let c = Array(title)
        guard c.count > 3, c[0].isASCII, c[0].isUppercase, c[1] == ".", c[2].isWhitespace else { return ("", title) }
        return (String(c[0]), String(c[2...]).trimmingCharacters(in: .whitespaces))
    }

    static func place(_ fragment: String, on url: URL) -> URL {
        guard !fragment.isEmpty, var c = URLComponents(url: url, resolvingAgainstBaseURL: true) else { return url }
        var ok = CharacterSet.urlFragmentAllowed
        ok.insert("%")
        if fragment.unicodeScalars.allSatisfy({ ok.contains($0) }) { c.percentEncodedFragment = fragment } else { c.fragment = fragment }
        return c.url ?? url
    }
}

/// One line of the list in Search. The list is the whole site map, or the same rows with only those that match and the
/// matching sentences under them.
public struct OutlineItem: Sendable, Equatable, Identifiable {
    /// `rule`: what parts two articles, a space since 25 December 2026.
    public enum Kind: Sendable, Equatable { case rule, article, label, section, sentence, more }
    public var id: String
    public var kind: Kind
    public var articleID: String
    public var number = ""
    public var text = ""
    public var spans: [MatchSpan] = []
    /// One of article 11's twelve networks, or a sentence under one.
    public var nested = false
    /// The first section of its group: no line parts it from what stands over it.
    public var first = false
    /// The line straight under an article's card.
    public var underCard = false
    /// Where an article or a section leads.
    public var url: URL? = nil
    /// The row is the gallery's story, which opens the gallery at its introduction.
    public var isStory = false
    /// What a sentence leads to.
    public var page: SearchPage? = nil
    public var line: SearchLine? = nil
}

public enum OutlineLayout {
    /// An article with this many matches or fewer shows them all; one with more shows its best three.
    public static let whole = 4, best = 3

    /// Before typing, and when nothing matches: the whole map.
    public static func map(_ outline: SiteOutline) -> [OutlineItem] {
        var out: [OutlineItem] = []
        for a in outline.articles {
            begin(a, [], &out)
            for part in SiteOutline.Part.allCases {
                let rows = a.rows.filter { $0.part == part }
                if !rows.isEmpty { out.append(label(part, a.id, [])) }
                out += rows.map { section($0, a.id, []) }
            }
        }
        return placed(out)
    }

    /// Each line with what it needs to know of those over it.
    private static func placed(_ items: [OutlineItem]) -> [OutlineItem] {
        var out = items, open = false
        for i in out.indices {
            out[i].underCard = i > 0 && out[i - 1].kind == .article
            switch out[i].kind {
            case .article, .label: open = false
            case .section: out[i].first = !open; open = true
            default: break
            }
        }
        return out
    }

    private struct Sentence { var hit: SearchHit; var page: SearchPage; var row: String?; var order: Int }
    private struct Found {
        var article: SiteOutline.Article
        var titleSpans: [MatchSpan] = []
        /// Rows shown for themselves (their own name matched, or their page was found), with the matched words.
        var rows: [String: [MatchSpan]] = [:]
        var appendix: [MatchSpan]?
        var sentences: [Sentence] = []
    }
    private static let appendixIntro = "appendix"

    /// The rows for what was found, in the site map's order. `expanded`: the articles whose "Show N more" was tapped.
    public static func matches(_ outline: SiteOutline, _ results: SearchResults, expanded: Set<String> = []) -> [OutlineItem] {
        var found: [String: Found] = [:]
        var order = outline.articles.map(\.id)
        // A page of its own that is a row here: an experiment, the gallery's two pages.
        var homes: [String: (article: SiteOutline.Article, row: String?)] = [:]
        for a in outline.articles {
            homes[SiteURL.key(a.url)] = (a, nil)
            for r in a.rows where r.part == .experiments || r.part == .pages { homes[SiteURL.key(r.url)] = (a, r.id) }
        }
        for g in results.groups {
            let home = homes[SiteURL.key(g.page.url)]
            let article = home?.article ?? SiteOutline.Article(id: "other-" + g.page.id, number: "", title: g.page.title,
                                                               url: g.page.url, rows: [])
            if found[article.id] == nil {
                found[article.id] = Found(article: article)
                if home == nil { order.append(article.id) }
            }
            lay(g, on: home?.row, &found[article.id]!)
        }
        var out: [OutlineItem] = []
        for id in order { if let f = found[id] { draw(f, all: expanded.contains(id), &out) } }
        return placed(out)
    }

    private static func lay(_ g: SearchGroup, on row: String?, _ f: inout Found) {
        func add(_ hit: SearchHit, _ row: String?) {
            f.sentences.append(Sentence(hit: hit, page: g.page, row: row, order: f.sentences.count))
        }
        if let row {
            // The gallery's first page has the article's own title.
            if row == SiteOutline.story { f.titleSpans = g.titleSpans }
            else if !g.titleSpans.isEmpty || g.hits.isEmpty { f.rows[row] = g.titleSpans }
            let title = SiteOutline.fold(g.page.title)
            for hit in g.hits {
                if row != SiteOutline.story, hit.line.isHeading, SiteOutline.fold(hit.line.text) == title {
                    if f.rows[row] == nil { f.rows[row] = hit.spans }
                } else { add(hit, row) }
            }
            return
        }
        f.titleSpans = g.titleSpans
        let title = SiteOutline.fold(g.page.title)
        let chapters = Set(g.hits.compactMap { $0.line.chapter.map(SiteOutline.fold) })
        /// The row of this chapter; one the map lacks is added after the chapters it has.
        func find(_ name: String, _ fragment: String, adding: Bool) -> String? {
            let key = SiteOutline.fold(name)
            if let r = f.article.rows.first(where: { $0.key == key }) { return r.id }
            guard adding else { return nil }
            let (letter, plain) = SiteOutline.lettered(name)
            f.article.rows.append(.init(id: "found-" + key, part: letter.isEmpty ? .chapters : .appendix, number: letter,
                                        title: plain, url: SiteOutline.place(fragment, on: g.page.url), key: key))
            return "found-" + key
        }
        for hit in g.hits {
            let l = hit.line, text = SiteOutline.fold(l.text)
            if l.isHeading && l.chapter == nil {
                if text == title { if f.titleSpans.isEmpty { f.titleSpans = hit.spans } }
                else if text == "appendix" { f.appendix = hit.spans }
                else if let r = find(l.text, l.fragment, adding: chapters.contains(text)) { f.rows[r] = hit.spans }
                else { add(hit, nil) }
            } else if let ch = l.chapter {
                if SiteOutline.fold(ch) == "appendix" { add(hit, appendixIntro); continue }
                let r = find(ch, l.chapterFragment ?? "", adding: true)!
                if SiteOutline.fold(ch) == text { if f.rows[r] == nil { f.rows[r] = [] } } else { add(hit, r) }
            } else { add(hit, nil) }
        }
    }

    private static func draw(_ f: Found, all: Bool, _ out: inout [OutlineItem]) {
        let a = f.article
        var shown = f.sentences
        if !all && shown.count > whole {
            shown = Array(shown.sorted { x, y in
                if x.hit.whole != y.hit.whole { return x.hit.whole }
                if x.hit.score != y.hit.score { return x.hit.score > y.hit.score }
                return x.order < y.order
            }.prefix(best))
        }
        func lines(_ row: String?, nested: Bool = false) -> [OutlineItem] {
            shown.filter { $0.row == row }.sorted { $0.hit.line.place < $1.hit.line.place }.map { s in
                let cut = SearchLayout.snippet(s.hit.line.text, s.hit.spans)
                return OutlineItem(id: "\(a.id)|\(s.page.id)|\(s.hit.line.place)", kind: .sentence, articleID: a.id, text: cut.text,
                                   spans: cut.spans, nested: nested, page: s.page, line: s.hit.line)
            }
        }
        begin(a, f.titleSpans, &out)
        out += lines(nil)
        var parts = SiteOutline.Part.allCases
        let named = { (r: SiteOutline.Row) in r.part == .experiments && !(f.rows[r.id] ?? []).isEmpty }
        // An experiment whose title has the word stands before everything else under its article.
        if a.rows.contains(where: named) { parts.removeAll { $0 == .experiments }; parts.insert(.experiments, at: 0) }
        for part in parts {
            var rows = a.rows.filter { $0.part == part }
            let wholePart = part == .appendix && f.appendix != nil
            var visible = Set(rows.filter { r in wholePart || f.rows[r.id] != nil || shown.contains { $0.row == r.id } }.map(\.id))
            var parent: String?
            for r in rows {
                if !r.nested { parent = r.id } else if visible.contains(r.id), let parent { visible.insert(parent) }
            }
            rows = rows.filter { visible.contains($0.id) }
            if part == .experiments { rows = rows.filter(named) + rows.filter { !named($0) } }
            let intro = part == .appendix ? lines(appendixIntro) : []
            if rows.isEmpty && intro.isEmpty && !wholePart { continue }
            // Chapters stand under their card with no word over them, unless another group stands there already.
            if part != .chapters || out.last(where: { $0.kind == .label || $0.kind == .article })?.kind == .label {
                out.append(label(part, a.id, wholePart ? f.appendix! : []))
            }
            out += intro
            for r in rows {
                out.append(section(r, a.id, f.rows[r.id] ?? []))
                out += lines(r.id, nested: r.nested)
            }
        }
        let hidden = f.sentences.count - shown.count
        if hidden > 0 {
            out.append(OutlineItem(id: a.id + "|more", kind: .more, articleID: a.id, text: SearchWords.more(hidden)))
        }
    }

    private static func begin(_ a: SiteOutline.Article, _ spans: [MatchSpan], _ out: inout [OutlineItem]) {
        if !out.isEmpty { out.append(OutlineItem(id: a.id + "|rule", kind: .rule, articleID: a.id)) }
        out.append(OutlineItem(id: a.id, kind: .article, articleID: a.id, number: a.number, text: a.title, spans: spans, url: a.url))
    }

    private static func label(_ part: SiteOutline.Part, _ article: String, _ spans: [MatchSpan]) -> OutlineItem {
        OutlineItem(id: "\(article)|part\(part.rawValue)", kind: .label, articleID: article, text: part.label, spans: spans)
    }

    private static func section(_ r: SiteOutline.Row, _ article: String, _ spans: [MatchSpan]) -> OutlineItem {
        // The marks count from the start of "B. Sources"; the row shows "Sources".
        let cut = r.part == .appendix && !r.number.isEmpty ? r.number.count + 2 : 0
        let end = r.title.unicodeScalars.count
        let moved = spans.compactMap { s -> MatchSpan? in
            let from = max(0, s.start - cut), to = min(end, s.end - cut)
            return to > from ? MatchSpan(start: from, end: to) : nil
        }
        return OutlineItem(id: "\(article)|row|\(r.id)", kind: .section, articleID: article, number: r.number, text: r.title,
                           spans: moved, nested: r.nested, url: r.url, isStory: r.id == SiteOutline.story)
    }
}
