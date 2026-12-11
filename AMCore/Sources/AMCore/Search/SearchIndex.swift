import Foundation

/// The website's search index, `search-index.json`, format 2:
/// `{"v":2,"stems":{stem:[words]},"pieces":[{id, t, u, k, n?, of?, l?, b?, a:[ids], h:[[words, anchor, chapter, near]],
///  s:[[words, heading, k, id, prefix?]]}]}`. Unknown fields are ignored; a malformed heading or sentence is skipped.
public struct SearchIndex: Sendable, Equatable {
    public static let supportedVersion = 2

    public struct Heading: Sendable, Equatable {
        public var text: String
        /// An element id, or a `:~:text=` directive when the heading has no id.
        public var anchor: String
        /// A chapter the site map lists.
        public var isChapter: Bool
        /// Index into `anchors` of the nearest id above, or -1.
        public var near: Int
        /// The link the index tool worked out (`xh`, index of 11 December 2026); nil in older indexes.
        public var landing: Landing? = nil
    }

    /// A link as the index tool works it out (`x` and `xh`): a finished link, or an element id with a range text link
    /// made of the text's first and last words and the words before it (search.js `landing`).
    public enum Landing: Sendable, Equatable {
        case literal(String)
        case range(id: String, prefix: String, first: Int, last: Int)

        static func from(_ v: JSONValue?) -> Landing? {
            guard let v else { return nil }
            if let s = v.string { return .literal(s) }
            guard let a = v.array else { return nil }
            if a.isEmpty { return .literal("") }
            return .range(id: a[0].string ?? "", prefix: a.count > 1 ? (a[1].string ?? "") : "",
                          first: a.count > 2 ? (a[2].int ?? 0) : 0, last: a.count > 3 ? (a[3].int ?? 0) : 0)
        }

        /// search.js `landing(x, words)`.
        public func link(_ words: String) -> String {
            switch self {
            case .literal(let s): return s
            case let .range(id, prefix, first, last):
                let w = words.components(separatedBy: " ")
                var out = id + ":~:text=" + (prefix.isEmpty ? "" : SearchText.enc(prefix) + "-,")
                out += SearchText.enc(w.prefix(max(0, first)).joined(separator: " "))
                if last > 0 { out += "," + SearchText.enc(w.suffix(min(last, w.count)).joined(separator: " ")) }
                return out
            }
        }
    }

    public struct Sentence: Sendable, Equatable {
        public var text: String
        /// Index into `headings`, or -1.
        public var heading: Int
        /// How many first words make the text link (0: the id or heading; below 0: from the second word).
        public var linkWords: Int
        /// Index into `anchors` of the nearest id above, or -1.
        public var anchor: Int
        /// Up to three words before the sentence, for the text link.
        public var prefix: String
        /// The link the index tool worked out (`x`); nil in older indexes.
        public var landing: Landing? = nil
    }

    public struct Page: Sendable, Equatable {
        public var id: String
        public var title: String
        public var url: URL
        /// essay, experiment, page, home or pictures.
        public var kind: String
        public var path: String
        public var number: String?
        public var parent: String?
        public var label: String?
        /// The card line.
        public var card: String?
        public var anchors: [String]
        public var headings: [Heading]
        public var sentences: [Sentence]
    }

    public var version: Int
    public var stems: [String: [String]]
    public var pages: [Page]

    public enum Failure: Error, Equatable { case notJSON, unsupportedVersion(Int), empty }

    public static func decode(_ data: Data, site: URL = SiteURL.root) throws -> SearchIndex {
        guard let top = try? JSONDecoder().decode(JSONValue.self, from: data) else { throw Failure.notJSON }
        let v = top["v"]?.int ?? 0
        guard v == supportedVersion else { throw Failure.unsupportedVersion(v) }
        var stems: [String: [String]] = [:]
        for (k, list) in top["stems"]?.object ?? [:] { stems[k] = (list.array ?? []).compactMap(\.string) }
        var pages: [Page] = []
        for p in top["pieces"]?.array ?? [] {
            guard let id = p["id"]?.text, let t = p["t"]?.string, let u = p["u"]?.string,
                  let url = URL(string: u, relativeTo: site)?.absoluteURL else { continue }
            let xh = p["xh"]?.array, xs = p["x"]?.array
            let heads: [Heading] = (p["h"]?.array ?? []).enumerated().compactMap { i, h in
                guard let a = h.array, a.count >= 2, let text = a[0].string else { return nil }
                return Heading(text: text, anchor: a[1].string ?? "", isChapter: a.count > 2 && a[2].int == 1,
                               near: a.count > 3 ? (a[3].int ?? -1) : -1,
                               landing: xh.flatMap { i < $0.count ? Landing.from($0[i]) : .literal("") })
            }
            let sents: [Sentence] = (p["s"]?.array ?? []).enumerated().compactMap { i, s in
                guard let a = s.array, a.count >= 2, let text = a[0].string else { return nil }
                return Sentence(text: text, heading: a[1].int ?? -1, linkWords: a.count > 2 ? (a[2].int ?? 0) : 0,
                                anchor: a.count > 3 ? (a[3].int ?? -1) : -1, prefix: a.count > 4 ? (a[4].string ?? "") : "",
                                landing: xs.flatMap { i < $0.count ? Landing.from($0[i]) : .literal("") })
            }
            pages.append(Page(id: id, title: t, url: url, kind: p["k"]?.string ?? "essay", path: u, number: p["n"]?.text,
                              parent: p["of"]?.text, label: p["l"]?.string, card: p["b"]?.string,
                              anchors: (p["a"]?.array ?? []).map { $0.string ?? "" }, headings: heads, sentences: sents))
        }
        guard !pages.isEmpty else { throw Failure.empty }
        return SearchIndex(version: v, stems: stems, pages: pages)
    }
}
