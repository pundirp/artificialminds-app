import Foundation

/// One line a result can show: a heading or a sentence of a page.
public struct SearchLine: Sendable, Equatable {
    public var text: String
    public var folded: [Unicode.Scalar]
    public var isHeading: Bool
    /// The chapter heading above it, for the small capitals over the result.
    public var chapter: String?
    /// The fragment to open the page at: an element id or a `:~:text=` directive (as the website).
    public var fragment: String
    /// The heading's id when there is one, for the app's `goto` (the reader finds the sentence
    /// by its words through the bridge's `find`, so it does not depend on text fragments).
    public var headingID: String?
    var order: Double
}

public struct SearchPage: Sendable, Equatable {
    public var id: String
    public var title: String
    public var url: URL
    public var kind: String
    /// "Experiment 3 · Can Artificial Minds Feel? Search Me." for an experiment.
    public var context: String
    public var order: Int
    public var lines: [SearchLine]
    var foldedTitle: [Unicode.Scalar]
    var foldedName: [Unicode.Scalar]
}

public struct SearchHit: Sendable, Equatable {
    public var line: SearchLine
    public var spans: [MatchSpan]
}

public struct SearchGroup: Sendable, Equatable {
    public var page: SearchPage
    public var hits: [SearchHit]
    /// Spans of the query in the page's title, for marking it.
    public var titleSpans: [MatchSpan]
    /// The page's title or context matches every word.
    public var named: Bool
}

public struct SearchResults: Sendable, Equatable {
    public var groups: [SearchGroup]
    /// What the count line says: every hit, and one for a page found by its name alone.
    public var total: Int
    public static let empty = SearchResults(groups: [], total: 0)

    /// "1 result", "73 results", or the no-match line (placeholders awaiting the owner, s1 notes).
    public var countLine: String {
        switch total {
        case 0: return "Nothing on Artificial Minds has this word."
        case 1: return "1 result"
        default:
            let f = NumberFormatter()
            f.numberStyle = .decimal
            f.locale = Locale(identifier: "en_GB")
            return "\(f.string(from: NSNumber(value: total)) ?? String(total)) results"
        }
    }
}

/// Search over the website's index, in memory, per keystroke (technical design, section 9).
public struct SearchEngine: Sendable {
    /// The rules in force. See the SEARCH RULES SEAM in SearchRules.swift.
    public static let defaultRules: any SearchRules = WebsiteRulesV1()

    public let rules: any SearchRules
    public let pages: [SearchPage]

    public init(index: SearchIndex, rules: any SearchRules = SearchEngine.defaultRules) {
        self.rules = rules
        let byID = Dictionary(index.pages.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        var pages: [SearchPage] = []
        for (order, p) in index.pages.enumerated() {
            let parent = p.parent.flatMap { byID[$0] }
            let context = parent.map { (p.label.map { $0 + " \u{00b7} " } ?? "") + $0.title } ?? ""
            var chapterOf: [Int?] = []
            var cur: Int?
            for (i, h) in p.headings.enumerated() { if h.isChapter { cur = i }; chapterOf.append(cur) }
            var lines: [SearchLine] = []
            for (i, h) in p.headings.enumerated() {
                let ch = h.isChapter ? nil : chapterOf[i].map { p.headings[$0].text }
                lines.append(SearchLine(text: h.text, folded: rules.fold(h.text), isHeading: true, chapter: ch,
                                        fragment: h.anchor, headingID: Self.idAnchor(h.anchor), order: Double(i)))
            }
            for (i, s) in p.sentences.enumerated() {
                let h = s.heading >= 0 && s.heading < p.headings.count ? p.headings[s.heading] : nil
                let idAnchor = h.flatMap { Self.idAnchor($0.anchor) } ?? ""
                var frag = ""
                if p.kind == "pictures", let h { frag = h.anchor }
                else if s.linkWords > 0 { frag = idAnchor + Self.directive(s.text, s.linkWords) }
                else if let h { frag = h.anchor }
                let ch = h != nil ? chapterOf[s.heading].map { p.headings[$0].text } : nil
                lines.append(SearchLine(text: s.text, folded: rules.fold(s.text), isHeading: false, chapter: ch,
                                        fragment: frag, headingID: h.flatMap { Self.idAnchor($0.anchor) },
                                        order: Double(s.heading) + 0.5 + Double(i) / 1e6))
            }
            lines.sort { $0.order < $1.order }
            pages.append(SearchPage(id: p.id, title: p.title, url: p.url, kind: p.kind, context: context, order: order,
                                    lines: lines, foldedTitle: rules.fold(p.title),
                                    foldedName: rules.fold(p.title + " \u{00b7} " + context)))
        }
        self.pages = pages
    }

    public func search(_ query: String) -> SearchResults {
        let f = rules.fold(query)
        let nonSpace = f.filter { !$0.properties.isWhitespace }.count
        guard nonSpace >= rules.minimumCharacters else { return .empty }
        let words = rules.parse(query)
        guard !words.isEmpty else { return .empty }
        var groups: [SearchGroup] = []
        var total = 0
        for p in pages {
            var hits: [SearchHit] = []
            for l in p.lines { if let sp = rules.spans(l.folded, words, any: false) { hits.append(SearchHit(line: l, spans: sp)) } }
            let named = rules.spans(p.foldedName, words, any: false) != nil
            if hits.isEmpty && !named { continue }
            total += hits.isEmpty ? 1 : hits.count
            groups.append(SearchGroup(page: p, hits: hits, titleSpans: rules.spans(p.foldedTitle, words, any: true) ?? [], named: named))
        }
        return SearchResults(groups: rules.rank(groups), total: total)
    }

    static func idAnchor(_ a: String) -> String? { a.isEmpty || a.hasPrefix(":~:") ? nil : a }

    /// search.js `directive`: `:~:text=` with the first k words, hyphens escaped.
    static func directive(_ words: String, _ k: Int) -> String {
        let first = words.split(separator: " ", omittingEmptySubsequences: false).prefix(k).joined(separator: " ")
        return ":~:text=" + encodeURIComponent(first).replacingOccurrences(of: "-", with: "%2D")
    }

    static func encodeURIComponent(_ s: String) -> String {
        var allowed = CharacterSet.alphanumerics.intersection(CharacterSet(charactersIn: Unicode.Scalar(0)...Unicode.Scalar(127)))
        allowed.insert(charactersIn: "-_.!~*'()")
        return s.addingPercentEncoding(withAllowedCharacters: allowed) ?? s
    }
}
