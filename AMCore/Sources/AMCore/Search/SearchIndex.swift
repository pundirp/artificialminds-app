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
            let heads: [Heading] = (p["h"]?.array ?? []).compactMap { h in
                guard let a = h.array, a.count >= 2, let text = a[0].string else { return nil }
                return Heading(text: text, anchor: a[1].string ?? "", isChapter: a.count > 2 && a[2].int == 1,
                               near: a.count > 3 ? (a[3].int ?? -1) : -1)
            }
            let sents: [Sentence] = (p["s"]?.array ?? []).compactMap { s in
                guard let a = s.array, a.count >= 2, let text = a[0].string else { return nil }
                return Sentence(text: text, heading: a[1].int ?? -1, linkWords: a.count > 2 ? (a[2].int ?? 0) : 0,
                                anchor: a.count > 3 ? (a[3].int ?? -1) : -1, prefix: a.count > 4 ? (a[4].string ?? "") : "")
            }
            pages.append(Page(id: id, title: t, url: url, kind: p["k"]?.string ?? "essay", path: u, number: p["n"]?.text,
                              parent: p["of"]?.text, label: p["l"]?.string, card: p["b"]?.string,
                              anchors: (p["a"]?.array ?? []).map { $0.string ?? "" }, headings: heads, sentences: sents))
        }
        guard !pages.isEmpty else { throw Failure.empty }
        return SearchIndex(version: v, stems: stems, pages: pages)
    }
}
